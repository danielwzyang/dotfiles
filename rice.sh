#!/bin/bash
# `rice` gets the newest desktop and restarts it, `rice test` takes pictures of every menu
main() {
    set -euo pipefail
    cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
    if [ "${1:-}" = test ]; then exec ./test.sh; fi

    git pull --ff-only

    # only asks for the password when there is something new to install
    local want
    want="$(cat desktop.sh icons/index.theme icons/places/*.svg hypr/buttons/icons/*.svg | sha256sum)"
    if [ "$(cat ~/.local/state/rice-installed 2>/dev/null)" != "$want" ]; then
        ./desktop.sh
        mkdir -p ~/.local/state
        echo "$want" > ~/.local/state/rice-installed
    fi

    ./buttons.sh || echo "the window buttons did not build, send claude what it says above"

    hyprctl reload
    hyprctl setcursor Bibata-Modern-Ice 24
    pkill -x noctalia || true
    pkill -x 'qs|quickshell' || true
    sleep 1
    setsid noctalia >/dev/null 2>&1 &
    setsid qs -c rice >/dev/null 2>&1 &
}

main "$@"; exit # read whole before the pull can change this file
