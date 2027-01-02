#!/bin/bash
# what the wifi page asks: net.sh details WIFI | password WIFI | hidden WIFI | hotspot | share on|off. passwords come through stdin
export LC_ALL=C
case "$1" in
details) nmcli -g IP4.ADDRESS,IP4.GATEWAY connection show id "$2" 2>/dev/null | sed 's/ |.*//; s/\/.*//' ;; # mine, and the router's
password) nmcli -s -g 802-11-wireless-security.psk connection show id "$2" ;;
hidden)
    IFS= read -r secret
    nmcli -w 30 device wifi connect "$2" ${secret:+password "$secret"} hidden yes
    ;;
hotspot) # on or off TAB its name TAB its password
    on=off; nmcli -t -f NAME connection show --active | grep -qx pashell-hotspot && on=on
    printf '%s\t%s\t%s\n' "$on" "$(nmcli -g 802-11-wireless.ssid connection show pashell-hotspot 2>/dev/null)" "$(nmcli -s -g 802-11-wireless-security.psk connection show pashell-hotspot 2>/dev/null)"
    ;;
share)
    if [ "$2" = off ]; then exec nmcli connection down pashell-hotspot; fi
    if nmcli connection show pashell-hotspot >/dev/null 2>&1; then exec nmcli -w 20 connection up pashell-hotspot; fi
    word="$(tr -dc 'a-hjkmnp-z2-9' </dev/urandom | head -c 10)"
    nmcli -w 20 device wifi hotspot con-name pashell-hotspot ssid "$(hostnamectl hostname)" password "$word" || { nmcli connection delete pashell-hotspot; exit 1; }
    ;;
esac
