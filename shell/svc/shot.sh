#!/bin/bash
set -euo pipefail
umask 077
export OMP_NUM_THREADS=1 OMP_THREAD_LIMIT=1 MAGICK_OCL_DEVICE=OFF # one thread is quicker here, the others only wait for each other

# the chosen part, with what was drawn on it: parts to blur | the rest in magick's own words, see ../ui/Snip.qml
cut() {
    local args=() blurs lines one size
    if [ "$2" != screen ]; then args=(-crop "$2" +repage); fi
    IFS='|' read -r blurs lines <<< "$3" || true
    for one in ${blurs//,/ }; do
        size="${one%%+*}"
        args+=("(" +clone -crop "$one" +repage -scale 5% -scale "$size!" ")" -geometry "+${one#*+}" -composite)
    done
    if [ -n "$lines" ]; then args+=(-draw "$lines"); fi
    if [ "${#args[@]}" = 0 ]; then cp "$1" "$4"; else magick "$1" "${args[@]}" "$4"; fi
}

save() {
    local dir="$HOME/Pictures/Screenshots" out
    mkdir -p "$dir"
    out="$dir/$(date '+%F %H-%M-%S').png"
    cut "$1" "$2" "$3" "$out"
    wl-copy --type image/png < "$out"
}

copy() {
    cut "$1" "$2" "$3" "$1.part.png"
    wl-copy --type image/png < "$1.part.png"
}

# the words in a picture
text() {
    local words languages=eng part=()
    if tesseract --list-langs 2>/dev/null | grep -qx chi_sim; then languages=eng+chi_sim; fi
    if [ "$2" != screen ]; then part=(-crop "$2" +repage); fi
    words="$(magick "$1" "${part[@]}" -colorspace gray png:- | tesseract stdin stdout -l "$languages" --psm 6 2>/dev/null | sed -e 's/[[:space:]]*$//')" || true
    if [ -z "${words//[[:space:]]/}" ]; then echo "said No text there"; return; fi
    printf '%s' "$words" | wl-copy >/dev/null 2>&1
    echo "said Text copied"
}

# keep cleanup in the reader: even if the shell dies its pipe closes
exec 3<&0
(
    file="$(mktemp "$XDG_RUNTIME_DIR/rice-XXXXXXXX.png")"
    trap 'rm -f "$file" "$file.part.png"' EXIT
    if [ "$1" = screen ]; then
        grim "$file"
        save "$file" screen ""
        exit
    fi
    grim -l 1 "$file" # quick, it is only kept until you picked
    printf '%s\n' "$file"
    hyprctl -j clients | tr -d '\n'
    printf '\n'
    read -r what crop drawing <&3 || exit 0
    case "$what" in
        copy) copy "$file" "$crop" "$drawing" ;;
        save) save "$file" "$crop" "$drawing" ;;
        text) text "$file" "$crop" ;;
    esac
) &
wait "$!"
