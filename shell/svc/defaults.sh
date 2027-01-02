#!/bin/bash
# which app opens what: defaults.sh list | set KIND APP
declare -A types=(
    [web]="x-scheme-handler/https x-scheme-handler/http text/html"
    [mail]="x-scheme-handler/mailto"
    [folders]="inode/directory"
    [pdf]="application/pdf"
    [pictures]="image/png image/jpeg image/webp image/gif image/bmp image/svg+xml"
    [videos]="video/mp4 video/x-matroska video/webm video/quicktime"
    [music]="audio/mpeg audio/flac audio/x-wav audio/mp4 audio/ogg"
    [text]="text/plain text/markdown text/x-csrc text/x-python"
)
case "$1" in
list) # kind TAB app now TAB the others
    for kind in web mail folders pdf pictures videos music text; do
        set -- ${types[$kind]}
        said="$(LC_ALL=C gio mime "$1" 2>/dev/null)"
        now="$(sed -n '1s/^Default application for .*: //p' <<<"$said")"
        all="$(grep -oE '[^[:space:]]+\.desktop' <<<"$said" | sort -u | tr '\n' ' ')"
        printf '%s\t%s\t%s\n' "$kind" "${now%.desktop}" "${all//.desktop/}"
    done
    ;;
set)
    for type in ${types[$2]}; do gio mime "$type" "$3.desktop" >/dev/null || bad=1; done
    exit ${bad:-0}
    ;;
esac
