#!/usr/bin/env python3
"""for the battery page. `power.py note` adds up what every app made the processor do since the last time, only
while on battery, `power.py show` prints that and how full the battery was in the last day"""
import fcntl, glob, json, os, re, subprocess, sys, time

STATE = os.path.join(os.environ["XDG_RUNTIME_DIR"], "rice-power")
# what isn't an app but started them
ROOTS = {"systemd", "Hyprland", "start-hyprland", "qs", "quickshell", "gdm-wayland-ses", "sh", "bash", "zsh", "login", "sudo", "setsid"}
OURS = {"Hyprland", "qs", "quickshell", "noctalia", "Xwayland", "pipewire", "wireplumber", "pipewire-pulse"}


def processes():
    found = {}
    for path in glob.glob("/proc/[0-9]*/stat"):
        try:
            with open(path) as file:
                text = file.read()
        except OSError:
            continue
        pid, rest = int(text.split(" ", 1)[0]), text[text.rindex(")") + 2:].split()
        found[pid] = (text[text.index("(") + 1:text.rindex(")")], int(rest[1]), int(rest[11]) + int(rest[12]), rest[19])
    return found


def app(pid, all):
    """the program at the top that it came from"""
    mine, name = os.getuid(), all[pid][0]
    try:
        if os.stat(f"/proc/{pid}").st_uid != mine:
            return "system"
    except OSError:
        return "system"
    while name not in OURS and (up := all[pid][1]) in all and all[up][0] not in ROOTS and up > 2:
        pid, name = up, all[up][0]
    if name in OURS:
        return "desktop"
    try: # the name above is cut after 15 letters
        name = os.path.basename(os.readlink(f"/proc/{pid}/exe").removesuffix(" (deleted)")) or name
    except OSError:
        pass
    return name


def read():
    try:
        with open(STATE) as file:
            return json.load(file)
    except (OSError, ValueError):
        return {"seen": {}, "apps": {}, "since": 0}


def on_battery():
    states = []
    for path in glob.glob("/sys/class/power_supply/BAT*/status"):
        with open(path) as file:
            states.append(file.read().strip())
    return bool(states) and "Discharging" in states


def note():
    lock = open(STATE + ".lock", "w") # two at once would be in each other's way
    fcntl.flock(lock, fcntl.LOCK_EX)
    old, all, battery = read(), processes(), on_battery()
    if battery and not old.get("battery"):
        old["apps"], old["since"] = {}, time.time() # just unplugged
    apps = old["apps"]
    if battery and old.get("battery"):
        for pid, (_, _, used, began) in all.items():
            before = old["seen"].get(f"{pid} {began}", 0)
            if used > before:
                name = app(pid, all)
                apps[name] = apps.get(name, 0) + used - before
    new = {"seen": {f"{pid} {p[3]}": p[2] for pid, p in all.items()}, "apps": apps, "since": old["since"], "battery": battery}
    with open(STATE + ".new", "w") as file:
        json.dump(new, file)
    os.replace(STATE + ".new", STATE)
    return new


def history():
    """upower keeps it anyway: [minutes ago, percent, charging]"""
    def call(*rest):
        return subprocess.run(["busctl", "--system", "--json=short", "call", "org.freedesktop.UPower", *rest], capture_output=True, text=True, timeout=5).stdout
    try:
        devices = json.loads(call("/org/freedesktop/UPower", "org.freedesktop.UPower", "EnumerateDevices"))["data"][0]
        device = next(d for d in devices if re.search(r"/battery_", d))
        points = json.loads(call(device, "org.freedesktop.UPower.Device", "GetHistory", "suu", "charge", "86400", "400"))["data"][0]
    except (ValueError, KeyError, IndexError, StopIteration, subprocess.TimeoutExpired):
        return []
    now = time.time()
    return [[round((now - at) / 60, 1), round(value, 1), state in (1, 4, 5)] for at, value, state in sorted(points) if state and now - at <= 86400]


if sys.argv[1] == "note":
    note()
else:
    got = note()
    print(json.dumps({"points": history(), "since": (time.time() - got["since"]) / 60 if got["battery"] else -1,
                      "apps": sorted(got["apps"].items(), key=lambda a: -a[1])[:12]}))
