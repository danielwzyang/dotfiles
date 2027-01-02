#!/usr/bin/env python3
"""pick.py TITLE: the normal window to choose a picture, prints where it is"""
import os, sys
import gi
from gi.repository import Gio, GLib

bus = Gio.bus_get_sync(Gio.BusType.SESSION)
loop = GLib.MainLoop()
token = f"pashell{os.getpid()}"
path = f"/org/freedesktop/portal/desktop/request/{bus.get_unique_name()[1:].replace('.', '_')}/{token}"


def answered(_bus, _from, _path, _interface, _signal, said):
    code, got = said.unpack()
    if code == 0 and got.get("uris"):
        print(Gio.File.new_for_uri(got["uris"][0]).get_path() or "")
    loop.quit()


bus.signal_subscribe("org.freedesktop.portal.Desktop", "org.freedesktop.portal.Request", "Response", path, None, Gio.DBusSignalFlags.NONE, answered)
kinds = [(1, f"image/{kind}") for kind in ("jpeg", "png", "webp", "heic", "avif", "jxl", "gif", "bmp", "svg+xml")]
options = {"handle_token": GLib.Variant("s", token), "filters": GLib.Variant("a(sa(us))", [("Pictures", kinds)])}
pictures = GLib.get_user_special_dir(GLib.UserDirectory.DIRECTORY_PICTURES)
if pictures:
    options["current_folder"] = GLib.Variant("ay", os.fsencode(pictures) + b"\0")
bus.call_sync("org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop", "org.freedesktop.portal.FileChooser", "OpenFile",
              GLib.Variant("(ssa{sv})", ("", sys.argv[1], options)), None, Gio.DBusCallFlags.NONE, -1, None)
loop.run()
