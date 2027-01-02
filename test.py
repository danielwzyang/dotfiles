#!/usr/bin/env python3
"""tries the real desktop, and sends pictures and what failed to patel, where claude looks. after `rice` only what changed
since the last test that worked (see WHAT), with `rice test` everything

it works on an empty workspace with two windows of its own, so nothing of yours is in the pictures except
the wifi and bluetooth names, and puts back what it changes. first everything without animations, which is quick,
then the animations by themselves, as rows of small pictures.
not tried: the lock screen, wifi and bluetooth off, really sleeping, turning the vpn off, a usb stick, a second screen
"""
import ast, json, os, re, shutil, signal, socket, struct, subprocess, sys, tempfile, time, zipfile, zlib
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.realpath(__file__))
WORKSPACE, NEXT = 9, 8 # no key goes there, so they are empty
runtime = os.environ.get("XDG_RUNTIME_DIR", "")
results, films = [], {}
began = time.time()


def run(*command, data=None, timeout=10):
    try:
        return subprocess.run(command, input=data, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=timeout).stdout
    except (OSError, subprocess.TimeoutExpired):
        return b""


def say(*command): return run(*command).decode(errors="replace").strip()


# --- hyprland and the shell, both asked through their sockets, starting a program for every question is slow

def hypr(ask):
    with socket.socket(socket.AF_UNIX) as line:
        line.settimeout(5)
        line.connect(f"{runtime}/hypr/{os.environ['HYPRLAND_INSTANCE_SIGNATURE']}/.socket.sock")
        line.sendall(ask.encode())
        got = b""
        while part := line.recv(65536):
            got += part
    return got.decode(errors="replace")


def lua(code): return hypr("/eval " + code)
def do(code): return hypr("/dispatch " + code)
def ask(what): return json.loads(hypr("j/" + what))
def press(name): do(f'hl.dsp.global("quickshell:{name}")')
def clients(): return ask("clients")
def focused(): return ask("activewindow").get("address")
def workspace(): return ask("activeworkspace")["id"]
def screen(): return next(m for m in ask("monitors") if m["focused"])


class Shell:
    """shell.panel() and so on, see shell/Test.qml"""
    def __init__(self):
        path = f"{runtime}/rice-test"
        if os.path.exists(path):
            os.remove(path)
        door = socket.socket(socket.AF_UNIX)
        door.bind(path)
        door.listen(1)
        door.settimeout(1)
        said = subprocess.run(["qs", "-c", "rice", "ipc", "call", "test", "begin"], capture_output=True, timeout=5)
        if said.returncode:
            sys.exit("the shell doesn't answer, run `rice` first")
        self.file = None
        try:
            self.line = door.accept()[0]
            self.line.settimeout(5)
            self.file = self.line.makefile("rw")
        except OSError:
            pass
        door.close()
        os.remove(path)

    def __getattr__(self, name):
        def call(*words):
            asked = json.dumps([name, *words])
            if self.file:
                self.file.write(asked + "\n")
                self.file.flush()
                said = json.loads(self.file.readline())
            else:
                said = json.loads(say("qs", "-c", "rice", "ipc", "call", "test", "ask", " " + asked)) # the space, or it reads the brackets as a list
            if "wrong" in said:
                raise RuntimeError(f"{name}: {said['wrong']}")
            return said["got"]
        return call


def until(true, seconds=2.0):
    """waits only as long as it takes"""
    end = time.time() + seconds
    while True:
        try:
            got = true()
        except (ValueError, KeyError, StopIteration, IndexError, RuntimeError):
            got = None
        if got or time.time() > end:
            return got
        time.sleep(0.008)


def check(name, good, note=""):
    results.append((name, bool(good), str(note)))
    if not good:
        print(f"  didn't work: {name}  {note}")


def part(work, *words):
    """one thing that breaks doesn't stop the rest"""
    start, had = time.time(), len(results)
    try:
        work(*words)
    except Exception as error:
        check(work.__name__.replace("_", " "), False, f"{type(error).__name__}: {error}")
    if work.__name__ != "clipboard" and not all(good for _, good, _ in results[had:]):
        broken.add(work.__name__)
    steps.append(f"{work.__name__} {time.time() - start:.2f}")


steps, broken = [], set()


# --- pictures. grim hands out plain pixels, packing them into a png happens on the side

def pixels(ppm):
    head = re.match(rb"P6\s+(\d+)\s+(\d+)\s+255\s", ppm)
    return int(head[1]), int(head[2]), ppm[head.end():]


def save(name, width, height, data):
    def piece(kind, body): return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))
    rows = b"".join(b"\0" + data[y * width * 3:(y + 1) * width * 3] for y in range(height))
    with open(f"{out}/{name}.png", "wb") as file:
        file.write(b"\x89PNG\r\n\x1a\n" + piece(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
                   + piece(b"IDAT", zlib.compress(rows, 1)) + piece(b"IEND", b""))


# only the part that matters, the whole screen takes longer
def middle(w, h): return lambda x, y, full, tall: (x + (full - w) // 2, y + (tall - h) // 2, w, h)
def bottom(w, h): return lambda x, y, full, tall: (x + (full - w) // 2, y + tall - h, w, h)
def corner(w, h): return lambda x, y, full, tall: (x + full - w, y + tall - h, w, h)


def place(part):
    m = screen()
    full = (m["x"], m["y"], round(m["width"] / m["scale"]), round(m["height"] / m["scale"]))
    x, y, w, h = part(*full) if part else full
    return max(1, round(w * m["scale"] / 400)), ["grim", "-g", f"{x},{y} {w}x{h}", "-s", str(m["scale"]), "-t", "ppm", "-"] # full size, making it smaller is what takes grim long


def picture(name, wait=0.05, part=None):
    time.sleep(wait)
    ppm = run(*place(part)[1])
    packing.append(side.submit(lambda: save(name, *pixels(ppm))))


def film(name, start, part=None, seconds=0.6):
    """what an animation looks like, three times as slow: small pictures of it, left to right and then down"""
    step, command = place(part)
    start()
    end, taken = time.time() + seconds, []
    while time.time() < end: # one at a time, more would make it stutter
        taken.append(run(*command))
    while len(taken) > 16:
        del taken[1:-1:2]
    films[name] = step, taken


def smaller(width, height, data, step):
    w, rows = len(range(0, width, step)), bytearray()
    for y in range(0, height, step):
        row, line = data[y * width * 3:(y + 1) * width * 3], bytearray(w * 3)
        for color in range(3):
            line[color::3] = row[color::3 * step]
        rows += line
    return w, len(range(0, height, step)), bytes(rows)


def sheet(name, step, taken):
    frames = [smaller(*pixels(one), step) for one in taken if one]
    w, h, _ = frames[0]
    columns, blank, rows = 4, b"\x60" * 3, []
    for first in range(0, len(frames), columns):
        row = frames[first:first + columns]
        for y in range(h):
            rows.append(b"".join((row[i][2][y * w * 3:(y + 1) * w * 3] if i < len(row) else blank * w) + blank * 4 for i in range(columns)))
        rows.append(blank * (columns * (w + 4) * 4))
    save(f"film-{name}", columns * (w + 4), (h + 4) * -(-len(frames) // columns), b"".join(rows))


# --- windows

ours = []


def window(address): return next(w for w in clients() if w["address"] == address)


def area():
    m = screen()
    left, up, right, down = m["reserved"]
    return m["x"] + left, m["y"] + up, round(m["width"] / m["scale"]) - left - right, round(m["height"] / m["scale"]) - up - down


def at(address, x, y, w, h):
    got = window(address)
    return all(abs(a - b) <= 2 for a, b in zip(got["at"] + got["size"], (x, y, w, h)))


def key(name): lua(f"require('windows').{name}()") # what the super key with an arrow does


def start_windows():
    for name in ("one", "two"):
        os.mkdir(f"{top}/rice test {name}")
        subprocess.Popen(["nautilus", "--new-window", f"{top}/rice test {name}"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)


def open_windows():
    for name in ("one", "two"):
        found = until(lambda: [w["address"] for w in clients() if f"rice test {name}" in w["title"]], 8)
        if not found:
            check("a window opens", False, name)
            continue
        ours.append(found[0])
        check(f"window {name} fills the screen", until(lambda: at(found[0], *area())), window(found[0])["size"])


def move_windows():
    until(lambda: focused() in ours)
    two = focused()
    one = next(a for a in ours if a != two)
    ours[:] = [one, two]
    x, y, w, h = area()
    half = w // 2
    key("left")
    check("super+left, two side by side", until(lambda: at(two, x, y, half, h) and at(one, x + half, y, w - half, h)), (window(one)["at"], window(two)["at"]))
    picture("side-by-side")
    key("right")
    check("super+right", until(lambda: at(two, x + half, y, w - half, h) and at(one, x, y, half, h)))
    key("up")
    check("super+up fills again", until(lambda: at(two, x, y, w, h) and at(one, x, y, w, h)))
    key("down")
    check("super+down makes it small", until(lambda: window(two)["size"][0] < w * 0.9), window(two)["size"])
    picture("small-window")
    key("down")
    check("super+down again minimizes", until(lambda: window(two)["workspace"]["name"] == f"special:min{WORKSPACE}"))
    lua(f'window_press("{two}", "show")')
    check("comes back from the taskbar", until(lambda: window(two)["workspace"]["id"] == WORKSPACE and focused() == two))
    key("up")
    until(lambda: at(two, x, y, w, h))
    lua(f'window_press("{one}", "minimize")')
    until(lambda: window(one)["workspace"]["name"] == f"special:min{WORKSPACE}")
    lua(f'window_press("{two}", "show")')
    until(lambda: focused() == two)
    key("left")
    check("side by side asks what goes there", until(lambda: shell.beside() == 1), shell.beside())
    picture("beside", 0.2)
    shell.pickBeside(0)
    check("and puts it there", until(lambda: at(two, x, y, half, h) and at(one, x + half, y, w - half, h)), (window(one)["at"], window(two)["at"]))
    key("up")
    until(lambda: at(two, x, y, w, h))
    key("desktop")
    check("show the desktop", until(lambda: all(window(a)["workspace"]["name"] == f"special:min{WORKSPACE}" for a in ours)))
    key("desktop")
    check("and everything back", until(lambda: all(window(a)["workspace"]["id"] == WORKSPACE for a in ours)))


def alt_tab():
    until(lambda: focused() in ours)
    was = focused()
    press("switch-next")
    check("alt+tab opens", until(lambda: shell.switching() == 2), shell.switching())
    picture("switch", 0.15)
    time.sleep(0.07) # the shell takes a let go this soon after a tab for a quick alt+tab
    press("switch-done")
    check("alt+tab switches", until(lambda: focused() in ours and focused() != was))
    check("alt+tab closes", until(lambda: not shell.switching()))
    time.sleep(0.07)
    press("switch-next")
    until(shell.switching)
    press("switch-stop")
    check("alt+esc closes it", until(lambda: not shell.switching()))


def overview():
    two = ours[1]
    lua(f'window_to("{two}", 4)')
    check("a window goes to another workspace", until(lambda: window(two)["workspace"]["id"] == 4))
    mine = [w for w in clients() if w["mapped"] and (1 <= w["workspace"].get("id", 0) <= 4 or re.fullmatch("special:min[1-4]", w["workspace"]["name"]))]
    press("overview")
    until(lambda: (told := shell.overview())["open"] == 1 and told["pictures"] >= len(mine))
    told = shell.overview()
    check("overview opens", told["open"] == 1, told["open"])
    check("overview shows every window", len(told["windows"]) == len(mine), f"{len(told['windows'])} of {len(mine)}")
    check("overview has their pictures", told["pictures"] >= len(mine), f"{told['pictures']} of {len(mine)}")
    check("no window covers another there", not told["over"])
    shell.go(4)
    check("overview goes to a workspace", until(lambda: workspace() == 4))
    check("overview closes", until(lambda: not shell.panel()))
    do(f"hl.dsp.focus({{ workspace = {WORKSPACE} }})")
    until(lambda: workspace() == WORKSPACE)
    do(f'hl.dsp.window.move({{ workspace = {WORKSPACE}, follow = false, window = "address:{two}" }})')
    until(lambda: window(two)["workspace"]["id"] == WORKSPACE)
    time.sleep(0.05)
    shell.sample("overview")
    until(lambda: shell.overview()["open"] == 1, 0.5)
    picture("overview", 0.15)
    shell.rest()
    time.sleep(0.1)


# --- menus

def search():
    def find(text):
        shell.type(text)
        return shell.found
    press("search")
    check("super opens search", until(lambda: shell.panel() == "search"))
    check("search lists apps", until(lambda: len(shell.found()) == 7), len(shell.found()))
    picture("search", part=bottom(760, 620))
    for what, text, name in (("an app", "files", "Files"), ("sums", "(2+3)*4", "20"), ("a setting", "bluetooth", "Bluetooth"), ("a file", "rice test " + mark, os.path.basename(made))):
        names = find(text)
        check("search finds " + what, until(lambda: name in names(), 4), len(names()))
    picture("search-file", part=bottom(760, 620))
    names = find("zzqqxx")
    check("search says when there is nothing", until(lambda: not names()))
    press("search")
    check("super closes search", until(lambda: not shell.panel()))


def menus():
    for name in ("wifi", "quick", "calendar"):
        shell.menu(name)
        picture(name, 0.08, corner(480, 760))
        if name == "quick":
            shell.devices()
            picture("quick-bluetooth", part=corner(480, 760))
            shell.power()
            picture("quick-power", part=corner(480, 760))
        if name == "calendar":
            shell.month(1)
            picture("calendar-next", part=corner(480, 760))
    shell.appMenu("org.gnome.Nautilus")
    picture("app-menu", part=bottom(700, 400))
    shell.rest()
    for name in ("clipboard", "meter", "battery"):
        shell.sample(name)
        picture(name, part={"clipboard": middle(700, 500), "meter": bottom(600, 200), "battery": corner(600, 200)}[name])
        shell.rest()
    time.sleep(0.05)


def settings(pages):
    def there(): return [w for w in clients() if w["class"] == "org.quickshell" and w["title"] == "Settings"]
    for page in pages:
        shell.page(page)
        if page == pages[0]:
            check("settings opens", until(there))
        if page == "battery":
            until(lambda: shell.battery()["points"], 3)
            check("the day's battery", shell.battery()["points"] > 1, shell.battery())
        picture(f"settings-{page}", 1 if page in ("defaults", "display") else 0.35 if page in ("date", "account", "about", "vpn", "printers") else 0.08, middle(900, 760))
    shell.closeSettings()
    check("settings closes", until(lambda: not there()))


def power():
    """idle for a second instead of 15 minutes, and without really sleeping"""
    shell.nap(True)
    check("sleeps when nobody is there", until(shell.napped, 4))
    shell.nap(False)
    check("the power button is ours", "pashell" in say("systemd-inhibit", "--list"))
    check("files can set the wallpaper", "org.freedesktop.portal.Wallpaper" in say("busctl", "--user", "introspect", "org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop"))
    check("usb sticks are looked for", shell.drives()["known"] and say("pgrep", "-f", "udisksctl monitor"), shell.drives())
    there = subprocess.run(["systemctl", "cat", "v2raya.service"], capture_output=True).returncode == 0
    shell.menu("quick")
    check("the vpn switch knows v2raya", not there or until(lambda: any(v["name"] == "v2raya" for v in shell.vpns())), shell.vpns())
    shell.rest()


def changes():
    now = shell.state()
    check("the taskbar has apps", now["bar"] > 0)
    check("there is wifi around", now["networks"] > 0)
    check("bluetooth is there", now["bluetooth"])
    check("the battery is there", now["battery"] and 0 < now["charge"] <= 1, now["charge"])

    def option(name): return ask(f"getoption {name}")
    old = now["settings"]
    new = {"mspeed": "0.25" if old["mspeed"] != "0.25" else "0.30", "mscroll": "2" if old["mscroll"] != "2" else "1", "hold": "fast" if old["hold"] != "fast" else "slow",
           "natural": "0" if old["natural"] == "1" else "1", "caps": "normal" if old["caps"] == "escape" else "escape"}
    try:
        shell.settings(new)
        check("mouse speed", until(lambda: abs(option("input:sensitivity")["float"] - float(new["mspeed"])) < 0.01))
        check("scroll speed", until(lambda: abs(option("input:scroll_factor")["float"] - float(new["mscroll"])) < 0.01))
        check("how fast a key repeats", until(lambda: option("input:repeat_rate")["int"] == {"fast": 45, "slow": 20}[new["hold"]]))
        check("caps lock", until(lambda: ("caps:escape" in option("input:kb_options").get("str", "")) == (new["caps"] == "escape")))
        check("touchpad scrolling", until(lambda: bool(next(v for k, v in option("input:touchpad:natural_scroll").items() if k in ("int", "bool"))) == (new["natural"] == "1")))
    finally:
        shell.settings({k: old[k] for k in new})
    check("and the settings back", until(lambda: abs(option("input:sensitivity")["float"] - float(old["mspeed"])) < 0.01 and ("caps:escape" in option("input:kb_options").get("str", "")) == (old["caps"] == "escape")))

    if now["sound"]:
        try:
            # quieter first, a full volume can't go up
            press("volume-down")
            check("volume down", until(lambda: shell.state()["volume"] < now["volume"] - 0.01 or now["volume"] < 0.01))
            low = shell.state()["volume"]
            press("volume-up")
            check("volume up", until(lambda: shell.state()["volume"] > low + 0.01))
            muted = shell.state()["muted"]
            if not muted:
                press("volume-mute")
                check("mute", until(lambda: shell.state()["muted"]))
        finally:
            shell.volume(now["volume"], now["muted"])
    if now["mic"] and not now["micMuted"]: # never the other way round
        press("mic-mute")
        check("mute the microphone", until(lambda: shell.state()["micMuted"]))
        press("mic-mute")
        check("microphone back on", until(lambda: not shell.state()["micMuted"]))

    def light():
        got = re.search(r",(\d+)%,", say("brightnessctl", "-m", "-c", "backlight"))
        return int(got[1]) if got else None
    bright = light()
    if bright:
        try:
            press("brightness-down" if bright > 50 else "brightness-up")
            check("brightness", until(lambda: abs(light() - bright) >= 3), light())
        finally:
            shell.brightness(bright / 100)
        check("and the brightness back", until(lambda: abs(light() - bright) <= 1), light())
    shell.eyes()
    check("eye comfort", shell.state()["eyes"] != now["eyes"])
    time.sleep(0.05)
    shell.eyes()


# --- screenshots and clipboard

SHOTS = os.path.expanduser("~/Pictures/Screenshots")


def shots(): return set(os.listdir(SHOTS)) if os.path.isdir(SHOTS) else set()
def size(png): return tuple(int.from_bytes(png[i:i + 4], "big") for i in (16, 20)) if png[:4] == b"\x89PNG" else None


def copy(data, kind):
    # wl-copy stays behind to hand it out, so it must not hold our output
    subprocess.run(["wl-copy", "-t", kind], input=data, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=5)


def clipboard(parts):
    """everything that copies something. what was in there comes back after"""
    types = say("wl-paste", "--list-types").split()
    if any("password" in t.lower() for t in types):
        return check(f"a password is copied, so not tried: {', '.join(parts)}", True)
    kind = next((t for t in ("image/png", "text/plain;charset=utf-8", "text/plain", "UTF8_STRING") if t in types), None)
    kept = run("wl-paste", "-n", "-t", kind) if kind else b""

    def history(): return say("cliphist", "list").splitlines()
    def number(line): return int(line.split("\t")[0])
    newest = max(map(number, history()), default=0)
    try:
        for one in parts:
            part(globals()[one])
    finally:
        if kept:
            copy(kept, kind)
        else:
            run("wl-copy", "--clear")
        time.sleep(0.15)
        for line in history():
            if number(line) > newest and not (kept and kind != "image/png" and line.split("\t", 1)[1][:40] == " ".join(kept.decode(errors="replace").split())[:40]):
                run("cliphist", "delete", data=(line + "\n").encode())


def copied():
    copy(f"rice test {mark}".encode(), "text/plain;charset=utf-8")
    check("the clipboard remembers", until(lambda: any(f"rice test {mark}" in line for line in say("cliphist", "list").splitlines())))
    press("clipboard")
    check("super+v lists it", until(lambda: shell.clips() > 0), shell.clips())
    press("clipboard")
    until(lambda: not shell.panel())


def screenshots():
    want = (round(100 * screen()["scale"]), round(80 * screen()["scale"]))

    def snip(what):
        press("screenshot")
        check(f"screenshot, {what}", until(lambda: shell.snip(what, 200, 200, 100, 80), 4))

    def clean(names):
        for name in names:
            if re.fullmatch(r"\d{4}-\d\d-\d\d \d\d-\d\d-\d\d\.png", name):
                os.remove(f"{SHOTS}/{name}")
    before = shots()
    snip("copy")
    check("ctrl+c copies the picture", until(lambda: size(run("wl-paste", "-t", "image/png")) == want, 4), f"{size(run('wl-paste', '-t', 'image/png'))} for {want}, has {say('wl-paste', '--list-types')}")
    check("ctrl+c saves no file", shots() == before)
    for what, go in (("ctrl+s saves a file", lambda: snip("save")), ("shift+print saves the screen", lambda: press("screen"))):
        before = shots()
        go()
        new = until(lambda: {n for n in shots() - before if os.path.getsize(f"{SHOTS}/{n}")}, 4) or set()
        check(what, len(new) == 1)
        check(what.split()[0] + " also copies it", until(lambda: size(run("wl-paste", "-t", "image/png"))), say("wl-paste", "--list-types"))
        until(lambda: not subprocess.run(["pgrep", "-f", "svc/shot.sh"], stdout=subprocess.DEVNULL).returncode == 0)
        clean(new)


def drawing():
    press("screenshot")
    until(lambda: shell.choose(0, 40, 500, 400), 4)
    for tool, points in (("pen", [[250 + 3 * i, 200 + 8 * (i % 7)] for i in range(40)]), ("highlight", [[40, 160], [200, 160]]), ("arrow", [[420, 300], [300, 260]]),
                         ("square", [[240, 60], [440, 140]]), ("blur", [[10, 50], [180, 120]])):
        shell.draw(tool, points)
    picture("drawing", 0.3)
    shell.snip("copy", 0, 40, 500, 400)
    time.sleep(0.3)
    def drawn():
        got = subprocess.run(["wl-paste", "--type", "image/png"], capture_output=True).stdout
        return got if got[16:24] == (1000).to_bytes(4, "big") + (800).to_bytes(4, "big") else None
    got = until(drawn, 4)
    check("copies what you drew on a screenshot", got)
    if got:
        with open(f"{out}/drawn.png", "wb") as file:
            file.write(got)


def reading():
    press("screenshot")
    until(lambda: shell.snip("text", 0, 40, 220, 300), 4)
    check("copies the text in a picture", until(lambda: shell.recording()["note"], 6) == "Text copied" and "Documents" in say("wl-paste", "-n"), shell.recording()["note"])


VIDEOS = os.path.expanduser("~/Videos/Recordings")


def recording():
    before = set(os.listdir(VIDEOS)) if os.path.isdir(VIDEOS) else set()
    press("screenshot")
    until(lambda: shell.snip("record", 200, 200, 400, 300), 4)
    began = until(lambda: shell.recording()["seconds"] >= 0, 9)
    time.sleep(0.4)
    press("record")
    ended = until(lambda: not shell.recording()["running"], 4)
    said = shell.recording()
    check("records the screen", began and ended and said["file"] and os.path.getsize(said["file"]) > 1000, said)
    if said["file"].startswith(VIDEOS) and os.path.basename(said["file"]) not in before:
        os.remove(said["file"])


# --- previews, layouts, emoji, on top and the terminal

def previews():
    shell.rested("org.gnome.Nautilus")
    check("resting on an icon shows its windows", until(lambda: shell.preview()["windows"] == 2), shell.preview())
    picture("previews", 0.2, bottom(1000, 280))
    shell.unrested()


def layouts():
    one, two = ours
    x, y, w, h = area()
    press("snap")
    check("super+z shows the layouts", until(shell.snapping))
    picture("layouts")
    shell.snapTo(["0,0,4,12", "4,0,8,12"], 1)
    check("and puts two windows there", until(lambda: {tuple(window(a)["size"]) for a in ours} == {(w * 4 // 12, h), (w - w * 4 // 12, h)}), [window(a)["size"] for a in ours])
    key("up")
    lua(f'window_press("{one}", "show")')
    key("up")


def emoji():
    press("emoji")
    check("super+. shows emoji", until(lambda: "\U0001f355" in shell.emoji("pizza")))
    picture("emoji", 0.3, middle(500, 480))
    check("and it stays open", shell.panel() == "emoji")
    shell.rest()
    check("typing emoji", shutil.which("wtype"), "no wtype")


def on_top():
    one, two = ours
    w = area()[2]
    lua(f'window_top("{two}")')
    lua(f'window_press("{one}", "show")')
    check("a window stays on top", until(lambda: focused() == one and "ontop" in str(window(two)["tags"]) and window(two)["size"][0] < w), (window(two)["tags"], window(two)["size"]))
    picture("on-top", 0.1)
    lua(f'window_press("{two}", "show")')
    until(lambda: focused() == two)
    key("up")
    check("and not once it fills the screen", until(lambda: "ontop" not in str(window(two)["tags"])), window(two)["tags"])


def terminal():
    one, two = ours
    w, h = area()[2:]
    before = {c["address"] for c in clients()}
    lua("terminal_press()")
    there = until(lambda: next((c for c in clients() if c["address"] not in before and c["size"] == [w, h]), None), 8)
    check("super+` opens a terminal", there and there["workspace"]["name"] == str(WORKSPACE), there and (there["at"], there["size"], there["class"]))
    picture("terminal", 0.3)
    if there:
        do(f'hl.dsp.window.close({{ window = "address:{there["address"]}" }})')
        until(lambda: there["address"] not in {c["address"] for c in clients()})
    lua(f'window_press("{one}", "show")')
    lua(f'window_press("{two}", "show")')
    until(lambda: focused() == two)


# --- what only has to be there

def everything_else():
    text = open(f"{HERE}/hypr/keys.lua").read()
    wanted = set(re.findall(r'(?:shell|switch)\("([a-z-]+)"\)', text)) | {"media-toggle", "media-next", "media-previous"}
    there = hypr("/globalshortcuts")
    lost = sorted(n for n in wanted if not re.search(rf"quickshell:{n}\b", there))
    check("every shortcut reaches the shell", not lost, " ".join(lost))
    errors = hypr("/configerrors").strip()
    check("every app has its icon", not shell.icons(), shell.icons())
    check("no config errors", not errors or "no errors" in errors.lower(), errors)
    lost = shell.missing("org.gnome.Nautilus preferences-system folder text-x-generic image-x-generic video-x-generic audio-x-generic application-zip application-msword".split())
    check("icons", not lost, " ".join(lost))
    check("the pointer", os.path.isdir(os.path.expanduser("~/.local/share/icons/Windows/cursors")))
    if any("Connected: yes" in one and "Audio Sink" in one for one in blue.result()):
        check("connected headphones have sound", "bluez_output" in sounds.result(), "no output for them")
    for name, one in programs.items():
        said = one.result()
        good = {"screen sharing": r"u [1-9]\d*", "font": r".*Geist.*", "icon theme": "'Windows'", "noctalia": r"\d[\s\d]*"}[name]
        check(name, re.fullmatch(good, said), said)


# --- animations

def animations():
    # how smooth, before anything takes pictures
    for name, start in (("search opens", lambda: shell.menu("search")), ("quick opens", lambda: shell.menu("quick")), ("power rows", shell.power),
                        ("overview opens", lambda: shell.sample("overview")), ("overview closes", shell.rest), ("search opens again", lambda: shell.menu("search"))):
        shell.time()
        start()
        time.sleep(0.32)
        times = shell.timed()
        smooth.append(f"{name}: {len(times)} frames, the longest took {max(times, default=0)} ms  {times}")
    shell.rest()
    smooth.append(f"finding the first apps takes {shell.finding()} ms")

    shell.pace(3)
    lua("animations(3)")
    film("search-opens", lambda: shell.menu("search"), bottom(800, 620))
    shell.rest()
    film("quick-opens", lambda: shell.menu("quick"), corner(480, 620))
    film("bluetooth", shell.devices, corner(480, 620))
    shell.rest()
    film("settings-opens", lambda: shell.page("display"))
    shell.closeSettings()
    until(lambda: focused() in ours)
    film("side-by-side", lambda: key("left"))
    key("down")
    time.sleep(0.5)
    film("minimize", lambda: key("down"), seconds=1)
    film("back", lambda: lua(f'window_press("{ours[1]}", "show")'), seconds=1.2)
    until(lambda: focused() == ours[1])
    film("workspace", lambda: do(f"hl.dsp.focus({{ workspace = {NEXT} }})"))
    do(f"hl.dsp.focus({{ workspace = {WORKSPACE} }})")
    film("alt-tab", lambda: press("switch-next"), middle(800, 400))
    press("switch-stop")
    film("overview-opens", lambda: shell.sample("overview"), seconds=0.9)
    film("overview-closes", shell.rest, seconds=0.9)


smooth = []


# --- what to try

PAGES = ("wifi", "vpn", "bluetooth", "sound", "display", "battery", "touchpad", "keys", "printers", "defaults", "date", "account", "access", "about")
COPIES = ("copied", "screenshots", "drawing", "reading", "recording")
WINDOWS = ("move_windows", "alt_tab", "overview", "layouts", "on_top", "terminal", "previews", "emoji") # these need two windows, and COPIES too
ALL = (*WINDOWS[:3], "search", "menus", "settings", *WINDOWS[3:], *COPIES, "changes", "power", "animations")
WHAT = ( # a file that changed, and what has to be tried again. "settings:wifi" is only that page
    (r"shell/Lock\.qml|LockCard|shell/start\.sh", ""), # the lock screen isn't tried
    (r"hypr/windows\.lua", "move_windows alt_tab layouts on_top terminal"),
    (r"hypr/hyprland\.lua", "move_windows animations"),
    (r"hypr/keys\.lua", "alt_tab search changes"),
    (r"hypr/look\.lua|svc/(Desk|Sys)\.qml", "changes"),
    (r"shell/(Beside|Fly)\.qml", "move_windows"),
    (r"svc/Apps\.qml", "alt_tab search previews"),
    (r"Switcher|SwitchCard", "alt_tab"),
    (r"Overview|WorkspaceGrid|svc/Scene", "overview"),
    (r"SearchCard|svc/Files|files\.sh|svc/Pages", "search"),
    (r"Clipboard|ClipCard|clip\.sh", "copied"),
    (r"shell/Screenshot|ui/Snip|shot\.sh", "screenshots drawing reading recording"),
    (r"svc/Rec\.qml|record\.sh", "recording"),
    (r"shell/Preview|PreviewCard", "previews"),
    (r"shell/Snap|SnapCard", "layouts"),
    (r"[Ee]moji", "emoji"),
    (r"^ghostty/", "terminal"),
    (r"shell/Nap|svc/Drives|drives\.sh|DriveWindow|svc/Vpn|vpn\.sh|portal\.py|desktop\.sh", "power"),
    (r"QuickCard|WifiCard|WifiList|CalendarCard|Tray|AppMenu|BlueList|Meter|Battery(Window|Card)|VpnList|DriveCard|ui/Bar\.qml|svc/Net\.qml|shell\.qml", "menus"),
    (r"SettingsWindow|svc/(Net\.qml|net\.sh)|WifiList", "settings:wifi"),
    (r"Wallpaper|ui/Paper", "settings:display"),
    (r"system\.sh", "settings:account settings:about settings:date settings:display"),
    (r"svc/Me\.qml|ui/Face", "settings:account"),
    (r"printers\.sh", "settings:printers"),
    (r"(defaults|apps)\.sh", "settings:defaults"),
    (r"svc/Own\.qml", "settings:keys"),
    (r"svc/(Power\.qml|power\.py|Prefs\.qml)|ui/Graph", "settings:battery"),
    (r"ui/(Theme|Label|Press|Ic|Card|Button|Toggle|Tile|Slide|Choice|Row36|Group|Option|Drop|Field|Fold|Scroll)\.qml|ui/icons\.js|svc/Run\.qml", "menus settings:wifi settings:display"),
)
FILES = {"pointer": "touchpad"} # pages whose file has another name
NOTED = os.path.expanduser("~/.local/state/rice-tested")


def git(*command): return run("git", "-C", HERE, *command).decode(errors="replace")


def functions(text):
    try:
        return {f.name: ast.dump(f) for f in ast.parse(text).body if isinstance(f, ast.FunctionDef)}
    except SyntaxError:
        return {}


def needed(files, old_test=""):
    """the parts that go with these files"""
    parts = set()
    for file in files:
        page = re.fullmatch(r"shell/settings/(\w+)Page\.qml", file)
        if page:
            name = page[1].lower()
            parts.add("settings:" + FILES.get(name, name))
            continue
        if file == "test.py": # only the parts that are written differently now
            before = functions(old_test)
            parts |= {name if name != "settings" else "settings:wifi" for name, body in functions(open(f"{HERE}/test.py").read()).items() if name in ALL and name in before and before[name] != body}
            continue
        found = [names for pattern, names in WHAT if re.search(pattern, file)]
        if not found and file.startswith(("shell/", "hypr/")) and file != "shell/Test.qml":
            found = ["menus"]
        for names in found:
            parts |= set(names.split())
    return parts


def plan():
    """everything, or what goes with the files that are new since the last test, and what didn't work then"""
    if "all" in sys.argv[1:]:
        return set(ALL)
    try:
        noted = json.load(open(NOTED))
        since, again = noted["commit"], set(noted["bad"])
    except (OSError, ValueError, KeyError):
        since, again = "HEAD~1", set()
    if run("git", "-C", HERE, "cat-file", "-t", since).strip() != b"commit":
        return set(ALL)
    return needed(git("diff", "--name-only", since).split(), git("show", f"{since}:test.py")) | again


def note(bad):
    os.makedirs(os.path.dirname(NOTED), exist_ok=True)
    with open(NOTED, "w") as file:
        json.dump({"commit": git("rev-parse", "HEAD").strip(), "bad": sorted(bad)}, file)


def write(name, text):
    with open(f"{out}/{name}", "w") as file:
        file.write(text)


def main():
    lua_notes = lua("error(key_notes())") # before this presses anything itself
    home = workspace()
    try:
        shell.pace(0)
        lua("hl.config({ animations = { enabled = false } })")
        do(f"hl.dsp.focus({{ workspace = {WORKSPACE} }})")
        until(lambda: workspace() == WORKSPACE)
        picture("bar", part=bottom(1600, 60))
        part(everything_else)
        if todo & {*WINDOWS, *COPIES, "animations"}:
            start_windows()
            part(open_windows)
        for name in ALL:
            if name in COPIES or name == "animations" or name not in todo | ({"settings"} if pages else set()) or name in WINDOWS and len(ours) < 2:
                continue
            part(globals()[name], *([pages] if name == "settings" else []))
        copies = [name for name in COPIES if name in todo]
        if copies and len(ours) == 2:
            part(clipboard, copies)
        shell.pace(1)
        lua("hl.config({ animations = { enabled = true } })")
        if "animations" in todo and len(ours) == 2:
            part(animations)
    finally:
        for undo in (shell.rest, shell.closeSettings, lambda: shell.pace(1), lambda: lua("animations(1)"), lambda: lua("hl.config({ animations = { enabled = true } })"),
                     lambda: [do(f'hl.dsp.window.close({{ window = "address:{a}" }})') for a in ours],
                     lambda: do(f"hl.dsp.focus({{ workspace = {home if home > 0 else 1} }})"), lambda: os.remove(made)):
            try:
                undo()
            except Exception as error:
                print("  couldn't put something back:", error)

    took = time.time() - began
    bad = [r for r in results if not r[1]]
    for name, taken in films.items():
        packing.append(side.submit(sheet, name, *taken))
    for one in packing:
        try:
            one.result()
        except Exception as error:
            check("a picture", False, error)
    missed = {name for name in todo if name in (*WINDOWS, *COPIES, "animations") and len(ours) < 2}
    note({f"settings:{page}" for page in pages} | broken - {"settings"} if "settings" in broken else {name for name in broken | missed if name in ALL})
    log = say("qs", "-c", "rice", "log")
    warnings = [line for line in log.splitlines() if re.search(r"\.qml\b|ERROR", line)]
    write("results.txt", f"{len(results) - len(bad)} of {len(results)} in {took:.1f} s\ntried: {told}\n\n"
          + "".join(f"{'ok  ' if good else 'BAD '} {name}{'' if good else '  ' + note}\n" for name, good, note in results)
          + "\n" + "\n".join(smooth) + "\n\nseconds: " + ", ".join(steps) + "\n")
    write("shell.log", "\n".join(warnings) + "\n\n" + "\n".join(line for line in log.splitlines() if "textinput" not in line))
    write("bluetooth.txt", without_addresses("\n\n".join((
        say("hostnamectl"), say("bluetoothctl", "show"), *blue.result(), sounds.result(), say("rpm", "-q", "bluez", "pipewire", "wireplumber"),
        say("journalctl", "-b", "-q", "--no-pager", "-o", "cat", "-n", "60", "-u", "bluetooth"), say("journalctl", "-b", "-q", "--no-pager", "-o", "cat", "-n", "40", "--user", "-u", "wireplumber")))))
    write("info.txt", "\n".join((say("rpm", "-q", "hyprland", "quickshell", "noctalia", "qt6-qtbase"),
                                 say("gsettings", "get", "org.gnome.settings-daemon.plugins.color", "night-light-temperature"), say("gsettings", "get", "org.gnome.desktop.interface", "gtk-theme"),
                                 "GTK_THEME=" + os.environ.get("GTK_THEME", ""), say("sh", "-c", "cat ~/.config/noctalia/night.toml; ls -l ~/.config/gtk-4.0 | cut -c1-10,40-; python3 ~/.config/quickshell/rice/svc/power.py show; upower -d | grep -iE 'history|percentage|state'"), hypr("/monitors"), lua_notes,
                                 json.dumps([{k: w[k] for k in ("class", "at", "size", "workspace", "floating", "tags")} for w in clients()], indent=1))))
    print(f"{len(results) - len(bad)} of {len(results)} things work, tried in {took:.0f} seconds")

    path = f"{top}/rice-test.zip"
    with zipfile.ZipFile(path, "w", zipfile.ZIP_STORED) as bundle:
        for name in sorted(os.listdir(out)):
            bundle.write(f"{out}/{name}", f"rice-test/{name}")
    if subprocess.run([sys.executable, f"{HERE}/drop.py", path]).returncode:
        print(f"the pictures are in {path}, you can also drag that into the chat")
    else:
        print("sent, tell claude it's there")
        shutil.rmtree(top)


if "HYPRLAND_INSTANCE_SIGNATURE" not in os.environ:
    sys.exit("this only works in hyprland")
signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))
shell = Shell()
if not shell.file:
    check("the test's own socket", False, "slower without it")
todo = plan()
pages = [page for page in PAGES if "settings" in todo or f"settings:{page}" in todo]
told = "everything" if todo >= set(ALL) else ", ".join([name.replace("_", " ") for name in ALL if name in todo and name != "settings"] + [page + " settings" for page in pages])
if not todo:
    note(())
    print("nothing new to test")
    sys.exit()
print(f"trying {told}. hands off for a few seconds")
side, packing = ThreadPoolExecutor(16), []
top = tempfile.mkdtemp(prefix="rice-")
out = f"{top}/pictures"
os.mkdir(out)
mark = str(os.getpid())
made = os.path.expanduser(f"~/rice test {mark}.txt") # for search to find
open(made, "x").close()


def bluetooth():
    return [say("bluetoothctl", "info", address) for address in re.findall(r"Device (\S+)", say("bluetoothctl", "devices"))]


def without_addresses(text): return re.sub(r"(?:[0-9A-Fa-f]{2}[:_]){5}[0-9A-Fa-f]{2}", "(address)", text)


blue = side.submit(bluetooth)
sounds = side.submit(say, "wpctl", "status", "-n")
programs = {
    "screen sharing": side.submit(say, "busctl", "--user", "get-property", "org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop", "org.freedesktop.portal.ScreenCast", "AvailableSourceTypes"),
    "font": side.submit(say, "gsettings", "get", "org.gnome.desktop.interface", "font-name"),
    "icon theme": side.submit(say, "gsettings", "get", "org.gnome.desktop.interface", "icon-theme"),
    "noctalia": side.submit(say, "pgrep", "-x", "noctalia"),
}
main()
