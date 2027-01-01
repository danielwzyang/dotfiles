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
    echo "== keyboards"; hyprctl devices | sed -n '/Keyboards/,/Tablets/p'
} > "$out/info.txt" 2>&1

before="$(hyprctl activeworkspace -j | grep -oE '"id": *-?[0-9]+' | head -1 | grep -oE '\-?[0-9]+$')"
empty() { hyprctl dispatch 'hl.dsp.focus({ workspace = 9 })' >/dev/null; }

empty; shot bar
for panel in search wifi quick calendar; do
    ipc panel toggle "$panel"; shot "$panel" 0.8
    ipc panel toggle "$panel"; sleep 0.2
done
ipc switch next; shot switch; ipc switch done
empty
for page in wifi bluetooth sound display battery keys; do
    ipc settings page "$page"; shot "settings-$page" 0.8
done
ipc settings close

# the one thing only a real finger can test
echo "press Super once, you have 8 seconds"
super=no
for _ in $(seq 80); do
    if [ "$(ipc panel open)" = search ]; then super=yes; ipc panel toggle search; break; fi
    sleep 0.1
done
echo "super opened search: $super" | tee -a "$out/info.txt"

qs -c rice log > "$out/shell.log" 2>&1
hyprctl dispatch "hl.dsp.focus({ workspace = ${before:-1} })" >/dev/null

zip="$(dirname "$out")/rice-test.zip"
(cd "$(dirname "$out")" && python3 -m zipfile -c "$zip" rice-test)
if python3 "$here/drop.py" "$zip"; then
    echo "sent, tell claude it's there"
else
    echo "the pictures are in $zip, you can also drag that into the chat"
fi
