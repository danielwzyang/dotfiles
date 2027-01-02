#!/bin/bash
# v2raya and the vpns in networkmanager (openvpn, wireguard):
# vpn.sh list | up ID | down ID | files | add FILE | login ID NAME, with the password through stdin | remove ID
unit=v2raya.service

# the service alone is only its web page, the vpn is the program it starts
core() {
    local group p n
    group="$(systemctl show -P ControlGroup "$unit")"
    [ "$group" ] || return 1
    while read -r p; do
        read -r n < "/proc/$p/comm" || continue
        case "$n" in v2raya) ;; *ray*) return 0 ;; esac
    done 2>/dev/null < "/sys/fs/cgroup$group/cgroup.procs"
    return 1
}

case "$1" in
list)
    if systemctl cat "$unit" >/dev/null 2>&1; then
        core && on=1 || on=0
        printf '%s\t%s\t%s\n' v2raya "$on" v2rayA
    fi
    nmcli -t -f UUID,TYPE,ACTIVE,NAME connection show 2>/dev/null | while IFS=: read -r id kind on name; do
        case "$kind" in vpn|wireguard) ;; *) continue ;; esac
        [ "$on" = yes ] && on=1 || on=0
        name="${name//\\:/:}"
        printf '%s\t%s\t%s\n' "$id" "$on" "${name//\\\\/\\}"
    done
    ;;
up)
    [ "$2" = v2raya ] || exec nmcli -w 30 connection up uuid "$2"
    if ! systemctl -q is-active "$unit"; then
        systemctl start "$unit" || exit 1
        for _ in {1..24}; do sleep 0.5; core && exit 0; done
    fi
    # it runs but isn't connected, that's done on its page
    xdg-open http://127.0.0.1:2017
    exit 2
    ;;
down)
    [ "$2" = v2raya ] || exec nmcli -w 15 connection down uuid "$2"
    systemctl stop "$unit"
    ;;
files) find "$HOME" -maxdepth 4 -not -path '*/.*' -type f \( -iname '*.ovpn' -o -iname 'wg*.conf' \) 2>/dev/null | head -12 ;;
add)
    case "$2" in *.ovpn) kind=openvpn ;; *) kind=wireguard ;; esac
    said="$(LC_ALL=C nmcli connection import type "$kind" file "$2")" || exit 1
    # wireguard ones turn on by themselves otherwise
    nmcli connection modify uuid "$(grep -oE '[0-9a-f-]{36}' <<< "$said")" connection.autoconnect no
    ;;
login)
    IFS= read -r secret
    nmcli connection modify uuid "$2" vpn.user-name "$3" +vpn.data password-flags=0 vpn.secrets "password=$secret" && exec nmcli -w 30 connection up uuid "$2"
    ;;
remove) nmcli connection delete uuid "$2" ;;
esac
