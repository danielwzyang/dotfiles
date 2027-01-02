#!/bin/bash
set -euo pipefail
umask 077

save() {
    local dir="$HOME/Pictures/Screenshots" out
    mkdir -p "$dir"
    out="$dir/$(date '+%F %H-%M-%S').png"
    if [ "$2" = screen ]; then
        cp "$1" "$out"
    else
        magick "$1" -crop "$2" +repage "$out"
    fi
    wl-copy --type image/png < "$out"
}

# keep cleanup in the reader: even if the shell dies its pipe closes
exec 3<&0
(
    file="$(mktemp "$XDG_RUNTIME_DIR/rice-XXXXXXXX.png")"
    trap 'rm -f "$file"' EXIT
    grim "$file"
    if [ "$1" = screen ]; then
        save "$file" screen
        exit
    fi
    printf '%s\n' "$file"
    hyprctl -j clients | tr -d '\n'
    printf '\n'
    if read -r crop <&3 && [ "$crop" != cancel ]; then save "$file" "$crop"; fi
) &
wait "$!"
