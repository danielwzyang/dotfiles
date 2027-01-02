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

copy() {
    if [ "$2" = screen ]; then
        wl-copy --type image/png < "$1"
    else
        magick "$1" -crop "$2" +repage "$1.part.png"
        wl-copy --type image/png < "$1.part.png"
    fi
}

# keep cleanup in the reader: even if the shell dies its pipe closes
exec 3<&0
(
    file="$(mktemp "$XDG_RUNTIME_DIR/rice-XXXXXXXX.png")"
    trap 'rm -f "$file" "$file.part.png"' EXIT
    if [ "$1" = screen ]; then
        grim "$file"
        save "$file" screen
        exit
    fi
    grim -l 1 "$file" # quick, it is only kept until you picked
    printf '%s\n' "$file"
    hyprctl -j clients | tr -d '\n'
    printf '\n'
    read -r what crop <&3 || exit 0
    case "$what" in
        copy) copy "$file" "$crop" ;;
        save) save "$file" "$crop" ;;
    esac
) &
wait "$!"
