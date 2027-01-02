#!/bin/bash
# what the date, account and about pages ask: every answer is NAME TAB VALUE
me=/org/freedesktop/Accounts/User$(id -u)
account() { busctl --system get-property org.freedesktop.Accounts "$me" org.freedesktop.Accounts.User "$1" 2>/dev/null | sed 's/^s "\(.*\)"$/\1/'; }
say() { printf '%s\t%s\n' "$1" "$2"; }
case "$1" in
date) say zone "$(timedatectl show -P Timezone)"; say auto "$(timedatectl show -P NTP)" ;;
zones) timedatectl list-timezones ;;
account)
    say name "$(account RealName)"; say user "$USER"
    lang="$(account Language)"; say language "${lang:-$LANG}"
    ;;
languages) localectl list-locales | grep -i utf ;;
set-name) busctl --system call org.freedesktop.Accounts "$me" org.freedesktop.Accounts.User SetRealName s "$2" ;;
set-language) busctl --system call org.freedesktop.Accounts "$me" org.freedesktop.Accounts.User SetLanguage s "$2" ;;
password) LC_ALL=C timeout 20 passwd >/dev/null 2>&1 ;; # old, new and new again through stdin
about)
    . /etc/os-release
    say host "$(hostnamectl hostname)"
    say system "$PRETTY_NAME"
    say kernel "$(uname -r)"
    say model "$(cat /sys/class/dmi/id/sys_vendor /sys/class/dmi/id/product_name 2>/dev/null | paste -sd' ')"
    say processor "$(sed -n 's/^model name.*: //p' /proc/cpuinfo | head -1 | sed 's/([RTM]*)//g')"
    say memory "$(awk '/^MemTotal/ { printf "%.0f GB", $2 / 1000000 }' /proc/meminfo)"
    df -B1 --output=used,size "$HOME" | awk 'NR == 2 { printf "used\t%s\nsize\t%s\n", $1, $2 }'
    say hyprland "$(hyprctl version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)"
    say shell "$(git -C "$(dirname "$(readlink -f "$0")")" log -1 --format=%cd --date=short 2>/dev/null)"
    ;;
updates) # how many, dnf says 100 when there are some
    got="$(dnf -q check-upgrade 2>/dev/null)"; code=$?
    [ $code = 0 ] || [ $code = 100 ] || exit 1
    printf '%s\n' "$got" | grep -cE '^[^[:space:]]+\.(x86_64|noarch|i686|aarch64)[[:space:]]'
    exit 0
    ;;
upgrade)
    run='sudo dnf upgrade; echo; read -rp "Enter closes this"'
    command -v ghostty >/dev/null && exec ghostty -e bash -c "$run"
    command -v ptyxis >/dev/null && exec ptyxis --new-window -- bash -c "$run"
    exec gnome-terminal -- bash -c "$run"
    ;;
pictures) # for the wallpaper: yours, the newest first, then what fedora came with
    { find "$HOME/Pictures" "$HOME/Downloads" -maxdepth 3 -not -path '*/.*' -not -path '*/Screenshots/*' -type f -size +60k \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) -printf '%T@\t%p\n' 2>/dev/null | sort -rn | head -60 | cut -f2-
      find /usr/share/backgrounds -type f \( -iname '*.jpg' -o -iname '*.png' -o -iname '*.webp' \) 2>/dev/null | sort | head -24; }
    ;;
esac
