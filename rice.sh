#!/bin/bash
# `rice` gets the newest desktop, restarts it, tries everything and sends the result. `rice test` only does the last part
main() {
    set -euo pipefail
    cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
    if [ "${1:-}" = test ]; then exec python3 ./test.py; fi

    # go on with what was pulled, this may be an older rice.sh
    if [ "${1:-}" != pulled ]; then
        git pull --ff-only
        exec ./rice.sh pulled
    fi

    # only asks for the password when there is something new to install
    local want
    want="$({ command -v ghostty || true; cat desktop.sh icons/windows.py hypr/buttons/icons/*.svg; } | sha256sum)"
    if [ "$(cat ~/.local/state/rice-installed 2>/dev/null)" != "$want" ]; then
        ./desktop.sh
        mkdir -p ~/.local/state
        echo "$want" > ~/.local/state/rice-installed
    fi

    local made=~/.local/state/rice-buttons/made-for before tries=0
    before="$(cat "$made" 2>/dev/null || true)"
    ./buttons.sh || echo "the window buttons did not build, send claude what it says above"

    hyprctl reload
    pkill -x noctalia || true
    pkill -x 'qs|quickshell' || true
    sleep 1
    setsid noctalia >/dev/null 2>&1 &
    setsid ./shell/start.sh >/dev/null 2>&1 &

    # everything above is there at once, only a new hyprland or new window buttons need a new session
    if [ "$(cat "$made" 2>/dev/null || true)" = "$before" ]; then
        echo "done, no need to log out. now the test"
        until qs -c rice ipc call panel open >/dev/null 2>&1 || [ $((++tries)) -ge 50 ]; do sleep 0.2; done
        sleep 1 # the bar moves in first
        exec python3 ./test.py
    elif read -rp "this one needs a log out, which closes your windows. Enter to do it now, n for later: " answer && [ -z "$answer" ]; then
        hyprctl dispatch 'hl.dsp.exit()'
    else
        echo "log out whenever you like"
    fi
}

main "$@"; exit # read whole before the pull can change this file
