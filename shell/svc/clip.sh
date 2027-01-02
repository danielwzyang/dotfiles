#!/bin/bash
set -euo pipefail

case "$1" in
    watch)
        # stdin closes on shell exit, even on a crash. reload waits for both readers
        exec 3<&0
        (
            exec 9>"$XDG_RUNTIME_DIR/rice-clipboard"
            flock 9
            wl-paste --type text --watch bash "$0" store &
            text=$!
            wl-paste --type image --watch bash "$0" store &
            image=$!
            read -r <&3 || true
            kill "$text" "$image" 2>/dev/null || true
            wait
        ) &
        wait "$!"
        ;;
    store)
        [ "${CLIPBOARD_STATE:-data}" = data ] || exit 0
        exec cliphist -max-items 200 store
        ;;
    copy) printf '%s\t_\n' "$2" | cliphist decode | wl-copy ;;
    delete) printf '%s\t_\n' "$2" | cliphist delete ;;
    thumb) printf '%s\t_\n' "$2" | cliphist decode | magick - -thumbnail 96x64 png:- | base64 -w0 ;;
esac
