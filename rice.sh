#!/bin/bash
# get the newest desktop and restart it, run it from hyprland as `rice`
main() {
    set -euo pipefail
    cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
    mkdir -p ~/.local/bin
    ln -sfn "$PWD/rice.sh" ~/.local/bin/rice

    local before
    before="$(git rev-parse HEAD)"
    git pull --ff-only

    # only asks for the password when there is something new to install
    if ! git diff --quiet "$before" HEAD -- desktop.sh; then
        ./desktop.sh
    fi

    hyprctl reload
    pkill -x noctalia || true
    sleep 1
    setsid noctalia >/dev/null 2>&1 &
}

main "$@"; exit # read whole before the pull can change this file
