import json
import pathlib
import re
import selectors
import shutil
import os
import subprocess
import sys
import time

def status():
    fields = []
    devices = pathlib.Path('/proc/net/wireless').read_text().splitlines()[2:]
    fields.append('Wi-Fi' if any(':' in line for line in devices) else 'Network')
    for battery in sorted(pathlib.Path('/sys/class/power_supply').glob('BAT*')):
        try:
            percent = int((battery / 'capacity').read_text())
            if not 0 <= percent <= 100:
                continue
            charging = (battery / 'status').read_text().strip() == 'Charging'
            fields.append(('Charging ' if charging else 'Battery ') + str(percent) + '%')
            break
        except (OSError, ValueError):
            pass
    return '  ·  '.join(fields)

def executable(name):
    direct = shutil.which(name)
    if direct:
        return direct
    home = pathlib.Path.home()
    for folder in (".local/bin", ".npm-global/bin", ".local/share/npm/bin", ".bun/bin"):
        candidate = home / folder / name
        if candidate.is_file() and os.access(candidate, os.X_OK):
            return str(candidate)
    return None


def antigravity_weekly():
    binary = executable("agy")
    if binary is None:
        return {"state": "missing"}
    try:
        result = subprocess.run([binary, "usage", "--json"], stdin=subprocess.DEVNULL,
                                capture_output=True, text=True, timeout=12,
                                cwd=pathlib.Path.home())
        if result.returncode or len(result.stdout) > 1048576:
            return {"state": "unavailable"}
        data = json.loads(result.stdout)["command"]["data"]
        groups = data.get("groups", [])
        for group in groups:
            if group.get("name") != "Gemini Models":
                continue
            for bucket in group.get("buckets", []):
                left = bucket.get("remaining_fraction")
                if bucket.get("window") == "weekly" and type(left) in (int, float) and 0 <= left <= 1:
                    reset = bucket.get("reset_time")
                    return {"state": "ready", "left": round(left * 100), "reset": reset if isinstance(reset, str) else None}
    except (OSError, subprocess.TimeoutExpired, KeyError, TypeError, ValueError, AttributeError):
        pass
    return {"state": "unavailable"}


def quota():
    binary = executable("codex")
    if binary is None:
        return []
    p = subprocess.Popen([binary, 'app-server', '--listen', 'stdio://'],
                         cwd=pathlib.Path.home(), stdin=subprocess.PIPE,
                         stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    try:
        def send(data):
            p.stdin.write(json.dumps(data).encode() + b'\n')
            p.stdin.flush()
        with selectors.DefaultSelector() as selector:
            selector.register(p.stdout, selectors.EVENT_READ)
            pending = b''
            deadline = time.monotonic() + 9
            def read_response(number):
                nonlocal pending
                while time.monotonic() < deadline:
                    while b'\n' in pending:
                        line, pending = pending.split(b'\n', 1)
                        try:
                            data = json.loads(line)
                        except ValueError:
                            continue
                        if isinstance(data, dict) and data.get('id') == number:
                            return data.get('result')
                    if not selector.select(max(0, deadline - time.monotonic())):
                        break
                    buf = p.stdout.read1(65536)
                    if not buf:
                        break
                    pending += buf
                    if len(pending) > 1048576:
                        break
                return None
            send({'id': 1, 'method': 'initialize', 'params': {'clientInfo': {
                'name': 'local_quickshell_usage', 'version': '1.0.0'}}})
            if read_response(1) is None:
                return []
            send({'method': 'initialized'})
            send({'id': 2, 'method': 'account/rateLimits/read'})
            data = read_response(2)
            if not isinstance(data, dict):
                return []
            buckets = data.get('rateLimitsByLimitId') or {}
            if isinstance(buckets, dict) and 'codex' in buckets:
                snap = buckets['codex']
            else:
                snap = data.get('rateLimits', {})
            if not isinstance(snap, dict):
                return []
            rows = []
            for field in ('primary', 'secondary'):
                window = snap.get(field)
                if not isinstance(window, dict):
                    continue
                used = window.get('usedPercent')
                if not isinstance(used, (int, float)) or not (0 <= used <= 100):
                    continue
                minutes = window.get('windowDurationMins')
                label = {300: '5-hour', 10080: 'Weekly'}.get(minutes) if isinstance(minutes, int) else None
                reset = window.get('resetsAt')
                rows.append({'label': label or (str(minutes) + '-minute' if isinstance(minutes, int) and minutes > 0 else 'Current limit'),
                             'left': round(100 - used), 'reset': reset if isinstance(reset, int) and 0 < reset < 4102444800 else None})
            return rows
    finally:
        p.terminate()
        try:
            p.wait(timeout=1)
        except subprocess.TimeoutExpired:
            p.kill()
            p.wait()

if __name__ == '__main__':
    if sys.argv[1:] == ['status']:
        try:
            print(status())
        except OSError:
            print('Status unavailable')
    elif sys.argv[1:] == ['antigravity']:
        print(json.dumps(antigravity_weekly()))
    else:
        try:
            print(json.dumps(quota()))
        except (OSError, ValueError, TypeError):
            print('[]')
