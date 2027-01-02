#!/usr/bin/env python3
"""so "Set as Background" in Files and other apps reaches pashell. started by itself when an app asks, ../../desktop.sh sets that up"""
import subprocess
from gi.repository import Gio, GLib

WHAT = """<node><interface name="org.freedesktop.impl.portal.Wallpaper"><method name="SetWallpaperURI">
<arg type="o" direction="in"/><arg type="s" direction="in"/><arg type="s" direction="in"/><arg type="s" direction="in"/>
<arg type="a{sv}" direction="in"/><arg type="u" direction="out"/></method></interface></node>"""
loop = GLib.MainLoop()


def asked(_bus, _from, _path, _interface, _method, words, call):
    picture = Gio.File.new_for_uri(words.unpack()[3]).get_path()
    good = False
    if picture:
        try:
            good = subprocess.run(["qs", "-c", "rice", "ipc", "--any-display", "call", "wallpaper", "set", picture], timeout=5).returncode == 0
        except (OSError, subprocess.TimeoutExpired):
            pass
    call.return_value(GLib.Variant("(u)", (0 if good else 2,)))


def ready(bus, _name):
    bus.register_object("/org/freedesktop/portal/desktop", Gio.DBusNodeInfo.new_for_xml(WHAT).interfaces[0], asked)


Gio.bus_own_name(Gio.BusType.SESSION, "org.freedesktop.impl.portal.desktop.rice", Gio.BusNameOwnerFlags.NONE, ready, None, lambda *_: loop.quit())
GLib.timeout_add_seconds(60, loop.quit) # comes back when it's needed again
loop.run()
