#!/bin/bash
# blue.sh DEVICE: pairs a bluetooth device if it is new, and connects it. paired alone has no sound yet
device() { busctl --timeout=40 "$1" org.bluez "$path" org.bluez.Device1 "${@:2}"; }
path="$1"

[ "$(device get-property Paired)" = "b true" ] || device call Pair || exit 1
device set-property Trusted b true # so it comes back by itself
for _ in 1 2 3; do
    device call Connect && exit
    sleep 1 # right after pairing it can still be busy
done
exit 1
