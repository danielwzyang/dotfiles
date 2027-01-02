#!/bin/bash
# opens every menu on the real desktop and sends pictures of them to patel, where claude looks
# it moves to an empty workspace first: of your own windows only alt+tab's small previews are in the pictures
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
out="$(mktemp -d)/rice-test"
mkdir -p "$out"
ipc() { qs -c rice ipc call "$@"; }
shot() { sleep "${2:-0.5}"; grim "$out/$1.png"; }

{
    rpm -q hyprland quickshell noctalia
    hyprctl monitors
    echo "== config errors"; hyprctl configerrors
    echo "== windows"; hyprctl clients | grep -vE "title|initialTitle" # not what is open, only where
    echo "== keyboards"; hyprctl devices | sed -n '/Keyboards/,/Tablets/p'
} > "$out/info.txt" 2>&1

before="$(hyprctl activeworkspace -j | grep -oE '"id": *-?[0-9]+' | head -1 | grep -oE '\-?[0-9]+$')"
empty() { hyprctl dispatch 'hl.dsp.focus({ workspace = 9 })' >/dev/null; }

ipc clipboard test true || exit 1
trap 'ipc clipboard test false' EXIT
ipc switch next; shot switch; ipc switch stop

empty; shot bar
ipc overview sample; shot overview; ipc overview close
ipc clipboard sample; shot clipboard; ipc clipboard close
ipc meter sample; shot meter; sleep 1.1
ipc battery sample; shot battery; ipc battery close
for panel in search wifi quick calendar; do
    ipc panel toggle "$panel"; shot "$panel" 0.8
    ipc panel toggle "$panel"; sleep 0.2
done
for page in wifi bluetooth sound display battery touchpad keys; do
    ipc settings page "$page"; shot "settings-$page" 0.8
done
ipc settings close

# super and alt+tab by themselves, the way the keys ask for them. what the real keys did lately is in key_notes
press() { hyprctl dispatch "hl.dsp.global(\"quickshell:$1\")" >/dev/null; sleep 0.4; }
press search
if [ "$(ipc panel open)" = search ]; then super=yes; else super=no; fi
press search
echo "super opened search: $super" | tee -a "$out/info.txt"

hyprctl dispatch "hl.dsp.focus({ workspace = ${before:-1} })" >/dev/null
sleep 0.3
press switch-next
if [ -n "$(ipc switch open)" ]; then seen=yes; else seen=no; fi
press switch-stop
if [ -z "$(ipc switch open)" ]; then gone=yes; else gone=no; fi
echo "alt+tab opened: $seen, closed: $gone" | tee -a "$out/info.txt"
hyprctl eval 'error(key_notes())' >> "$out/info.txt"

{ systemctl --user --no-pager status graphical-session.target hyprland-session.target "xdg-desktop-portal*"; journalctl --user -b --no-pager -n 60 -u "xdg-desktop-portal*"; } > "$out/portal.txt" 2>&1 || true
for part in desktop/input-sources desktop/peripherals desktop/interface desktop/wm settings-daemon/plugins/media-keys settings-daemon/plugins/power mutter shell/keybindings; do
    echo "== $part"; dconf dump "/org/gnome/$part/" || true
done > "$out/gnome.txt"
qs -c rice log > "$out/shell.log" 2>&1

zip="$(dirname "$out")/rice-test.zip"
(cd "$(dirname "$out")" && python3 -m zipfile -c "$zip" rice-test)
if python3 "$here/drop.py" "$zip"; then
    echo "sent, tell claude it's there"
else
    echo "the pictures are in $zip, you can also drag that into the chat"
fi
