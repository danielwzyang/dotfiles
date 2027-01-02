#!/usr/bin/env python3
"""windows 11's own icons and pointers as a linux theme: windows.py FOLDER

nothing of microsoft's is in this repo, it's fetched: explorer's icons and the pointers from
github.com/bartekl1/windows-ui-assets, the terminal from microsoft/terminal (mit).
other apps keep their own logo, like they do on windows
"""
import os, struct, sys, urllib.parse, urllib.request, zlib
from concurrent.futures import ThreadPoolExecutor

RAW = "https://raw.githubusercontent.com/"
ASSETS = RAW + "bartekl1/windows-ui-assets/21970f48b8f66b4d44742cb30388c1454512d681/"
TERMINAL = RAW + "microsoft/terminal/e5ad526812ff26ea0edbdf9693ca4b444b82ea5e/res/terminal/"

# folder: {number in imageres.dll, or s + number in shell32.dll: names}
ICONS = {
    "places": {
        3: "folder inode-directory folder-templates gtk-directory", 1023: "folder-open",
        112: "folder-documents", 184: "folder-download folder-downloads", 108: "folder-music", 113: "folder-pictures",
        189: "folder-videos", 183: "user-desktop folder-desktop desktop", 178: "folder-publicshare folder-shared",
        18: "folder-saved-search", 1040: "folder-cloud folder-onedrive", "s51380": "user-home go-home folder-home",
        "s37219": "folder-recent document-open-recent", 115: "folder-favorites", 24: "user-bookmarks starred",
        55: "user-trash", 54: "user-trash-full", 25: "network-workgroup network-server folder-remote",
    },
    "devices": {
        109: "computer video-display", 36: "drive-harddisk-system", 32: "drive-harddisk drive-harddisk-solidstate",
        35: "drive-removable-media drive-harddisk-usb media-removable", 61: "media-optical drive-optical", 57: "camera-photo camera-web",
        51: "printer", 93: "phone", 182: "input-keyboard", 60: "media-flash",
    },
    "apps": {
        5325: "org.gnome.Nautilus system-file-manager nautilus file-manager",
        "s16826": "preferences-system org.gnome.Settings gnome-control-center systemsettings",
        "s51586": "org.gnome.Loupe org.gnome.eog eog image-viewer",
        150: "org.gnome.SystemMonitor gnome-system-monitor utilities-system-monitor net.nokyan.Resources",
        5350: "org.gnome.TextEditor accessories-text-editor org.gnome.gedit",
        57: "org.gnome.Snapshot org.gnome.Cheese", 32: "org.gnome.DiskUtility", 129: "org.gnome.font-viewer preferences-desktop-font",
        27: "org.gnome.tweaks gnome-tweaks",
    },
    "mimetypes": {
        2: "unknown application-octet-stream text-x-preview empty", 19: "text-plain text-x-generic text-x-log text-markdown x-office-document",
        72: "image-x-generic", 131: "audio-x-generic", 133: "video-x-generic", 15: "application-x-executable application-x-ms-dos-executable",
        67: "application-x-shellscript text-x-script text-x-makefile", 69: "application-json text-x-generic-template application-x-yaml application-toml",
        174: "package-x-generic application-zip application-x-zip application-x-compressed-tar application-x-tar application-gzip application-x-7z-compressed application-vnd.rar application-x-xz application-x-rpm",
        160: "font-x-generic font-ttf font-otf application-x-font-ttf", 61: "application-x-cd-image application-x-iso9660-image",
        8302: "application-msword application-vnd.openxmlformats-officedocument.wordprocessingml.document application-vnd.oasis.opendocument.text",
        8320: "application-vnd.ms-excel application-vnd.openxmlformats-officedocument.spreadsheetml.sheet application-vnd.oasis.opendocument.spreadsheet x-office-spreadsheet text-csv",
        8312: "application-vnd.ms-powerpoint application-vnd.openxmlformats-officedocument.presentationml.presentation application-vnd.oasis.opendocument.presentation x-office-presentation",
    },
    "status": {
        84: "dialog-warning", 98: "dialog-error", 81: "dialog-information", 99: "dialog-question", 82: "dialog-password", 78: "security-high",
    },
}

# windows' file: the names linux asks for
POINTERS = {
    "aero_arrow.cur": "default left_ptr arrow top_left_arrow",
    "aero_link.cur": "pointer hand hand1 hand2 pointing_hand",
    "aero_helpsel.cur": "help question_arrow whats_this context-menu",
    "aero_working.ani": "progress left_ptr_watch half-busy",
    "aero_busy.ani": "wait watch",
    "aero_move.cur": "move fleur all-scroll size_all grabbing closedhand dnd-move grab openhand",
    "aero_unavail.cur": "not-allowed no-drop crossed_circle forbidden circle dnd-none",
    "aero_ew.cur": "ew-resize e-resize w-resize col-resize sb_h_double_arrow left_side right_side size_hor split_h h_double_arrow",
    "aero_ns.cur": "ns-resize n-resize s-resize row-resize sb_v_double_arrow top_side bottom_side size_ver split_v v_double_arrow",
    "aero_nwse.cur": "nwse-resize nw-resize se-resize top_left_corner bottom_right_corner size_fdiag bd_double_arrow",
    "aero_nesw.cur": "nesw-resize ne-resize sw-resize top_right_corner bottom_left_corner size_bdiag fd_double_arrow",
    "aero_pen.cur": "pencil draft", "aero_up.cur": "up_arrow center_ptr",
    "beam_r.cur": "text xterm ibeam vertical-text", "cross_r.cur": "crosshair cross tcross cell",
}


def frames(data):
    """every picture in an .ico or .cur: (size, x, y, its png or [(r, g, b, a)])"""
    for i in range(struct.unpack_from("<H", data, 4)[0]):
        size, _, _, _, x, y, _, at = struct.unpack_from("<BBBBHHII", data, 6 + 16 * i)
        size = size or 256
        if data[at:at + 4] == b"\x89PNG":
            yield size, x, y, data[at:]
            continue
        head, _, _, _, depth, _, _, _, _, colors, _ = struct.unpack_from("<IiiHHIIiiII", data, at)
        pixels = at + head + (4 * (colors or 1 << depth) if depth <= 8 else 0)
        line = (size * depth + 31) // 32 * 4
        mask, maskline = pixels + line * size, (size + 31) // 32 * 4
        got = []
        for row in range(size - 1, -1, -1):
            for column in range(size):
                hole = data[mask + row * maskline + column // 8] >> (7 - column % 8) & 1
                if depth == 32:
                    b, g, r, a = data[pixels + row * line + column * 4:][:4]
                    got.append((r, g, b, a))
                else: # black and white, and a hole that turns the screen's color around
                    bit = data[pixels + row * line + column // 8] >> (7 - column % 8) & 1
                    got.append((0, 0, 0, 0) if hole and not bit else (255, 0, 255, 255) if hole else (255 * bit,) * 3 + (255,))
        yield size, x, y, outlined(got, size) if depth == 1 else got


def outlined(got, size):
    """linux can't turn colors around, so those parts are black with a thin white line, seen on anything"""
    turn = (255, 0, 255, 255)
    near = [(x, y) for x in (-1, 0, 1) for y in (-1, 0, 1)]
    out = []
    for i, pixel in enumerate(got):
        x, y = i % size, i // size
        if pixel == turn:
            out.append((0, 0, 0, 255))
        elif not pixel[3] and any(0 <= x + a < size and 0 <= y + b < size and got[(y + b) * size + x + a] == turn for a, b in near):
            out.append((255, 255, 255, 255))
        else:
            out.append(pixel)
    return out


def png(pixels, size):
    def part(name, body):
        return struct.pack(">I", len(body)) + name + body + struct.pack(">I", zlib.crc32(name + body))
    rows = b"".join(b"\0" + bytes(v for p in pixels[i:i + size] for v in p) for i in range(0, len(pixels), size))
    return b"\x89PNG\r\n\x1a\n" + part(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0)) + part(b"IDAT", zlib.compress(rows, 9)) + part(b"IEND", b"")


def steps(data):
    """the .cur pictures in an .ani, or the one .cur"""
    if data[:4] != b"RIFF":
        return [data]
    found, at = [], data.find(b"icon")
    while at >= 0:
        length = struct.unpack_from("<I", data, at + 4)[0]
        found.append(data[at + 8:at + 8 + length])
        at = data.find(b"icon", at + 8 + length)
    return found


def xcursor(data):
    each = steps(data)
    wait = 1000 * struct.unpack_from("<I", data, data.find(b"anih") + 36)[0] // 60 if len(each) > 1 else 0
    images = []
    for step in each:
        for size, x, y, pixels in frames(step):
            body = b"".join(struct.pack("<I", a << 24 | r * a // 255 << 16 | g * a // 255 << 8 | b * a // 255) for r, g, b, a in pixels)
            # windows' 32 is what linux calls 24
            images.append((size * 3 // 4, struct.pack("<9I", 36, 0xfffd0002, size * 3 // 4, 1, size, size, x, y, wait) + body))
    images.sort(key=lambda image: image[0])
    at, table, rest = 16 + 12 * len(images), b"", b""
    for size, body in images:
        table += struct.pack("<3I", 0xfffd0002, size, at + len(rest))
        rest += body
    return struct.pack("<4I", 0x72756358, 16, 0x10000, len(images)) + table + rest


def get(url):
    for left in (2, 1, 0):
        try:
            with urllib.request.urlopen(urllib.parse.quote(url, safe=":/"), timeout=30) as answer:
                return answer.read()
        except OSError:
            if not left:
                raise


def put(path, body, names):
    """one file under its first name, links for the others"""
    first, *others = names
    folder, end = os.path.split(path)
    os.makedirs(folder, exist_ok=True)
    with open(f"{folder}/{first}{end}", "wb") as file:
        file.write(body)
    for name in others:
        link = f"{folder}/{name}{end}"
        if not os.path.lexists(link):
            os.symlink(first + end, link)


def main(out):
    def icon(job):
        folder, number, names = job
        dll = "shell32" if str(number)[0] == "s" else "imageres"
        data = get(f"{ASSETS}Icons/Windows 11/ico/{dll}.dll.mun/ICON{str(number).lstrip('s')}_1.ico")
        for size, _, _, body in frames(data):
            body = body if isinstance(body, bytes) else png(body, size)
            put(f"{out}/{folder}/{size}/.png", body, names.split())

    def pointer(job):
        name, names = job
        put(f"{out}/cursors/", xcursor(get(f"{ASSETS}Cursors/Windows 11/{name}")), names.split())

    with ThreadPoolExecutor(8) as pool:
        for work, jobs in ((icon, [(f, n, names) for f, group in ICONS.items() for n, names in group.items()]), (pointer, POINTERS.items())):
            list(pool.map(work, jobs))
    put(f"{out}/apps/scalable/.svg", get(TERMINAL + "Terminal.svg"), "com.mitchellh.ghostty org.gnome.Ptyxis org.gnome.Terminal org.gnome.Console utilities-terminal".split())

    sizes = (16, 20, 24, 32, 40, 48, 64)
    parts = []
    for folder in ICONS:
        for size in sizes:
            parts.append((f"{folder}/{size}", f"Size={size}\nType=Fixed"))
            if size <= 32 and size * 2 in sizes: # a sharp one on a screen at 2
                parts.append((f"{folder}/{size}@2", f"Size={size}\nScale=2\nType=Fixed"))
                os.symlink(str(size * 2), f"{out}/{folder}/{size}@2")
        parts.append((f"{folder}/256", "Size=256\nMinSize=33\nMaxSize=512\nType=Scalable"))
    parts += [("apps/scalable", "Size=64\nMinSize=16\nMaxSize=512\nType=Scalable"), ("actions", "Size=16\nMinSize=8\nMaxSize=512\nType=Scalable\nContext=Actions")]
    with open(f"{out}/index.theme", "w") as file:
        file.write("[Icon Theme]\nName=Windows\nComment=windows 11's own, made by dotfiles/icons/windows.py\nInherits=Adwaita,hicolor\n"
                   f"Directories={','.join(name for name, _ in parts)}\n" + "".join(f"\n[{name}]\n{body}\n" for name, body in parts))


main(sys.argv[1])
