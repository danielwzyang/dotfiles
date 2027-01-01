#!/bin/bash
# `rice` gets the newest desktop and restarts it, `rice test` takes pictures of every menu
main() {
    set -euo pipefail
    cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
    mkdir -p ~/.local/bin
    ln -sfn "$PWD/rice.sh" ~/.local/bin/rice
    if [ "${1:-}" = test ]; then exec ./test.sh; fi

    git pull --ff-only

    # only asks for the password when there is something new to install
    local want
    want="$(sha256sum < desktop.sh)"
    if [ "$(cat ~/.local/state/rice-installed 2>/dev/null)" != "$want" ]; then
        ./desktop.sh
        mkdir -p ~/.local/state
        echo "$want" > ~/.local/state/rice-installed
    fi

    hyprctl reload
    pkill -x noctalia || true
    pkill -x 'qs|quickshell' || true
    sleep 1
    setsid noctalia >/dev/null 2>&1 &
    setsid qs -c rice >/dev/null 2>&1 &
}

main "$@"; exit # read whole before the pull can change this file
