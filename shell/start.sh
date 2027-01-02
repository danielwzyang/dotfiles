#!/bin/bash
# starts the shell, and again if it crashes. quickshell crashes right at the start when there are two hidden workspaces
# with windows (the terminal from super+` and a minimized one), so they share one until it's up
lua() { timeout 2 hyprctl eval "$1" >/dev/null 2>&1; }
crashes=0
while :; do
    began=$SECONDS
    lua 'shell_gather()'
    qs -c rice >/dev/null 2>&1 &
    shell=$!
    for _ in $(seq 50); do
        kill -0 $shell 2>/dev/null || break
        timeout 2 qs -c rice ipc call panel open >/dev/null 2>&1 && break
        sleep 0.2
    done
    sleep 0.5
    lua 'shell_scatter()'
    wait $shell
    code=$?
    # 139 and the like are crashes, 143 is `rice` stopping it
    [ $code -ge 128 ] && [ $code -ne 143 ] && [ $code -ne 130 ] && [ $code -ne 137 ] || exit 0
    [ $((SECONDS - began)) -gt 60 ] && crashes=0
    [ $((++crashes)) -le 5 ] || exit 1
    sleep 1
done
