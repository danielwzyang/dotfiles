#!/bin/bash
# builds the window buttons (hypr/buttons) for the hyprland that is installed, hyprland.lua loads them
set -euo pipefail
cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"

version="$(pkg-config --modversion hyprland)" || exit 0 # no hyprland-devel
out=~/.local/state/rice-buttons
want="$(rpm -q hyprland hyprland-devel 2>/dev/null) $(sha256sum < hypr/buttons/main.cpp)"
if [ -e "$out/$version.so" ] && [ "$(cat "$out/made-for" 2>/dev/null)" = "$want" ]; then exit; fi

echo "building the window buttons, a few seconds"
mkdir -p "$out"
# shellcheck disable=SC2046
g++ -shared -fPIC -std=c++26 -O1 $(pkg-config --cflags hyprland pixman-1 libdrm) hypr/buttons/main.cpp -o "$out/new.so"
mv "$out/new.so" "$out/$version.so"
echo "$want" > "$out/made-for"
