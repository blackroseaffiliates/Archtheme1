"""Local desktop stats; SIGTERM is explicit and restricted to verified web children."""
import json
import os
import re
import shutil
import signal
import subprocess
import sys
from pathlib import Path
import time


def read(name):
    return Path(name).read_text().splitlines()


def counters():
    ticks = [int(v) for v in read("/proc/stat")[0].split()[1:9]]
    physical_ifaces = {p.name for p in Path("/sys/class/net").iterdir() if (p / "device").exists()}
    rx = tx = 0
    for line in read("/proc/net/dev")[2:]:
        iface, _, data = line.partition(":")
        if iface.strip() in physical_ifaces:
            values = data.split()
            rx += int(values[0])
            tx += int(values[8])
    return sum(ticks), sum(ticks[3:5]), rx, tx


def parse_process(line):
    values = line.rsplit(")", 1)[1].split()
    return int(values[1]), int(values[11]) + int(values[12]), int(values[19]), int(values[21])


def process_sample():
    uid = os.getuid()
    own = os.getpid()
    results = {}
    for path in Path("/proc").iterdir():
        if not path.name.isascii() or not path.name.isdecimal():
            continue
        try:
            pid = int(path.name)
            if pid != own and path.stat().st_uid == uid:
                results[pid] = parse_process((path / "stat").read_text(errors="replace"))
        except (OSError, ValueError, IndexError):
            continue
    return results


def app_owners(apps, sample):
    owners = {pid: (key, pid) for key, pid in apps if pid in sample}
    for pid in sample:
        parent, chain = pid, []
        while parent not in owners and parent in sample and len(chain) <= 128:
            chain.append(parent)
            parent = sample[parent][0]
        owner = owners.get(parent)
        for member in chain:
            owners[member] = owner
    return owners


def process_role(comm, command):
    # Electron can rewrite argv as one title. Parse role flags only; don't return
    # argv, tab titles, URLs, or environment variables to the shell.
    role = re.search(rb"(?:^|[\s\x00])--type=([a-z-]+)(?=[\s\x00]|$)", command)
    if role:
        match = role[1]
        return {
            b"renderer": ("Web renderer", True), b"gpu-process": ("Graphics (GPU)", False),
            b"utility": ("App service", False), b"zygote": ("Process launcher", False),
            b"broker": ("Sandbox broker", False)
        }.get(match, ("Browser helper", False))
    name = comm.lower()
    if name.startswith(("web content", "isolated web")) and b"\x00-contentproc\x00" in command:
        return ("Web content", True)
    if name in ("codex", "codex-code-mode", "node_repl", "mcp-engine"):
        return ({"codex": "Codex agent", "codex-code-mode": "Codex tools",
                 "node_repl": "JavaScript session", "mcp-engine": "MCP helper"}[name], False)
    return (comm or "App helper", False)


def read_role(pid):
    path = Path("/proc") / str(pid)
    try:
        return process_role((path / "comm").read_text(errors="replace").strip(),
                            (path / "cmdline").read_bytes()[:16384])
    except OSError:
        return ("App helper", False)


def same_executable(pid, root):
    try:
        return os.path.samefile(f"/proc/{pid}/exe", f"/proc/{root}/exe")
    except OSError:
        return False


def proportional_bytes(pid):
    try:
        for line in read(f"/proc/{pid}/smaps_rollup"):
            if line.startswith("Pss:"):
                return int(line.split()[1]) * 1024
    except (OSError, ValueError, IndexError):
        pass
    return None


def stoppable_renderer(pid, born, owners, sample, key, renderer, same_binary):
    owner = owners.get(pid)
    stat = sample.get(pid)
    return bool(owner and stat and owner[0] == key and owner[1] != pid
                and stat[2] == born and renderer and same_binary)


def stop_renderer(key, pid, born):
    if pid <= 1 or born <= 0:
        return False
    # Open the handle first so even an exit and PID reuse cannot redirect SIGTERM.
    try:
        fd = os.pidfd_open(pid)
        try:
            sample = process_sample()
            owners = app_owners(mapped_apps(), sample)
            owner = owners.get(pid)
            if not owner:
                return False
            _, renderer = read_role(pid)
            if not stoppable_renderer(pid, born, owners, sample, key,
                                      renderer, same_executable(pid, owner[1])):
                return False
            signal.pidfd_send_signal(fd, signal.SIGTERM)
            return True
        finally:
            os.close(fd)
    except OSError:
        return False


def app_loads(apps, first, last, elapsed, *, ticks_per_second, page_bytes, details=False,
              total_ticks=None, busy_ticks=None):
    denominator = max(1, total_ticks if total_ticks is not None else ticks_per_second * elapsed)
    capacity = min(denominator, max(0, busy_ticks)) if busy_ticks is not None else denominator

    def cpu_share(ticks):
        return round(min(ticks, capacity) * 100 / denominator, 1)

    roots = {pid: key for key, pid in apps if pid in last}
    totals = {key: [0, 0] for key in roots.values()}
    owners = app_owners(apps, last)
    children = {key: [] for key in totals}
    for pid, (_, ticks, born, pages) in last.items():
        owner = owners.get(pid)
        if owner is None:
            continue
        key, root = owner
        rss = max(0, pages) * page_bytes
        before = first.get(pid)
        tick_delta = max(0, ticks - before[1]) if before and before[2] == born else 0
        measured = proportional_bytes(pid) if details and rss else None
        memory = measured if measured is not None else rss
        totals[key][0] += tick_delta
        totals[key][1] += memory
        if details and (rss or tick_delta):
            role, renderer = ("Main app", False) if pid == root else read_role(pid)
            children[key].append({"pid": pid, "born": born, "role": role, "rss": memory,
                                  "approximate": measured is None and bool(rss),
                                  "cpu": cpu_share(tick_delta),
                                  "stoppable": renderer and same_executable(pid, root)})
    rows = []
    for key, (ticks, memory) in totals.items():
        row = {"key": key, "cpu": cpu_share(ticks), "rss": memory}
        if details:
            row["processes"] = sorted(children[key], key=lambda p: (-p["rss"], -p["cpu"], p["pid"]))
            row["approximate"] = any(p["approximate"] for p in row["processes"])
        rows.append(row)
    return rows


def pair(used, total):
    return f"{used / 2**30:.1f} / {total / 2**30:.1f} GiB" if total else "Off"


def speed(delta, elapsed):
    rate = max(0, delta) / elapsed / 1024
    return f"{rate / 1024:.1f} MiB/s" if rate >= 1024 else f"{rate:.0f} KiB/s"


def mapped_apps():
    try:
        result = subprocess.run(["/usr/bin/hyprctl", "-j", "clients"], capture_output=True,
                                text=True, check=True, timeout=0.8)
        windows = json.loads(result.stdout)
        apps = []
        for window in windows:
            key = (window.get("initialClass") or window.get("class") or "").strip().lower()
            pid = window.get("pid")
            if window.get("mapped") and key and type(pid) is int and pid > 0:
                apps.append([key, pid])
        return apps
    except (OSError, subprocess.SubprocessError, ValueError):
        return []


def stats(apps=()):
    first = counters()
    first_processes = process_sample() if apps else {}
    started = time.monotonic()
    time.sleep(0.3)
    last = counters()
    last_processes = process_sample() if apps else {}
    dt = time.monotonic() - started
    delta = [b - a for a, b in zip(first, last)]
    total = max(1, delta[0])
    busy = max(0, min(total, total - delta[1]))
    m = {k.rstrip(":"): int(parts[0]) * 1024 for k, *parts in map(str.split, read("/proc/meminfo"))}
    disk = shutil.disk_usage("/")
    return {
        "cpu": f"{round(100 * busy / total)}%",
        "ram": pair(m["MemTotal"] - m["MemAvailable"], m["MemTotal"]),
        "swap": pair(m["SwapTotal"] - m["SwapFree"], m["SwapTotal"]),
        "storage": pair(disk.used, disk.total),
        "download": speed(delta[2], dt),
        "upload": speed(delta[3], dt),
        "apps": app_loads(apps, first_processes, last_processes, dt,
                          ticks_per_second=os.sysconf("SC_CLK_TCK"), page_bytes=os.sysconf("SC_PAGE_SIZE"), details=True, total_ticks=total, busy_ticks=busy),
    }


if __name__ == "__main__":
    try:
        if len(sys.argv) == 5 and sys.argv[1] == "--stop-renderer":
            print(json.dumps({"sent": stop_renderer(sys.argv[2], int(sys.argv[3]), int(sys.argv[4]))}))
        else:
            print(json.dumps(stats(mapped_apps() if "--windows" in sys.argv[1:] else ())))
    except (OSError, ValueError, KeyError, IndexError):
        print("{}")
