#!/bin/bash
# usb sticks and sd cards, through udisks: drives.sh list | watch | open PARTITION | eject DISK
case "$1" in
list) lsblk -Jbpo NAME,LABEL,SIZE,FSTYPE,TYPE,TRAN,RM,HOTPLUG,MOUNTPOINT,VENDOR,MODEL,PARTTYPENAME ;;
watch) exec udisksctl monitor ;;
open)
    at() { lsblk -no MOUNTPOINT "$1" | grep -m1 .; }
    case "$(lsblk -dno FSTYPE "$2")" in crypto_LUKS|BitLocker) exec nautilus other-locations:/// ;; esac # files asks for the password
    where="$(at "$2")" || { udisksctl mount -b "$2" >/dev/null && where="$(at "$2")"; } || exit 1
    exec xdg-open "$where"
    ;;
eject)
    # unmounting waits until everything is written
    while read -r name kind where; do
        [ -z "$where" ] || udisksctl unmount -b "$name" >/dev/null || exit 1
    done < <(lsblk -nrpo NAME,TYPE,MOUNTPOINT "$2")
    lsblk -nrpo NAME,TYPE,PKNAME "$2" | while read -r name kind parent; do
        [ "$kind" != crypt ] || udisksctl lock -b "$parent" >/dev/null
    done
    udisksctl power-off -b "$2" >/dev/null 2>&1 # a card reader stays on, the card is fine to take
    exit 0
    ;;
esac
