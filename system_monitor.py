"""Read-only, short-lived local desktop stats. No network requests or file writes."""
import json
from pathlib import Path
import time


def read(name):
    return Path(name).read_text().splitlines()


def counters():
    ticks = [int(v) for v in read("/proc/stat")[0].split()[1:9]]
    physical_ifaces = {p.name for p in Path("/sys/class/net").iterdir() if (p / "device").exists()}
    physical_disks = {p.name for p in Path("/sys/block").iterdir() if (p / "device").exists()}
    rx = tx = disk_read = disk_write = 0
    for line in read("/proc/net/dev")[2:]:
        iface, _, data = line.partition(":")
        if iface.strip() in physical_ifaces:
            values = data.split()
            rx += int(values[0])
            tx += int(values[8])
    for line in read("/proc/diskstats"):
        values = line.split()
        if values[2] in physical_disks:
            disk_read += int(values[5]) * 512
            disk_write += int(values[9]) * 512
    return sum(ticks), sum(ticks[3:5]), rx, tx, disk_read, disk_write


def pair(used, total):
    return f"{used / 2**30:.1f} / {total / 2**30:.1f} GiB" if total else "Off"


def speed(delta, elapsed):
    rate = max(0, delta) / elapsed / 1024
    return f"{rate / 1024:.1f} MiB/s" if rate >= 1024 else f"{rate:.0f} KiB/s"


def stats():
    first = counters()
    started = time.monotonic()
    time.sleep(0.3)
    last = counters()
    dt = time.monotonic() - started
    delta = [b - a for a, b in zip(first, last)]
    m = {k.rstrip(":"): int(parts[0]) * 1024 for k, *parts in map(str.split, read("/proc/meminfo"))}
    import shutil
    disk = shutil.disk_usage("/")
    return {
        "cpu": f"{max(0, min(100, round(100 * (1 - delta[1] / max(1, delta[0])))))}%",
        "ram": pair(m["MemTotal"] - m["MemAvailable"], m["MemTotal"]),
        "swap": pair(m["SwapTotal"] - m["SwapFree"], m["SwapTotal"]),
        "storage": pair(disk.used, disk.total),
        "download": speed(delta[2], dt),
        "upload": speed(delta[3], dt),
        "read": speed(delta[4], dt),
        "write": speed(delta[5], dt),
    }


if __name__ == "__main__":
    try:
        print(json.dumps(stats()))
    except (OSError, ValueError, KeyError, IndexError):
        print("{}")
