#!/bin/bash
# school.sh WIFI NAME, the password comes through stdin: joins a wifi that wants both, like eduroam
# it doesn't check who the wifi really is, schools tell you which certificate that needs
IFS= read -r secret
id="$(LC_ALL=C nmcli connection add type wifi con-name "$1" ssid "$1" wifi-sec.key-mgmt wpa-eap 802-1x.eap peap 802-1x.phase2-auth mschapv2 \
    802-1x.identity "$2" 802-1x.password "$secret" | grep -oE '[0-9a-f-]{36}')" || exit 1
nmcli -w 30 connection up uuid "$id" || { nmcli connection delete uuid "$id"; exit 1; }
