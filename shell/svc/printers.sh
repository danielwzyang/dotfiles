#!/bin/bash
# printers.sh list | found | add NAME ADDRESS | remove NAME | default NAME | test NAME | clear NAME
export LC_ALL=C
case "$1" in
list) # printer TAB name TAB default TAB how it is TAB waiting papers
    main="$(lpstat -d 2>/dev/null | sed -n 's/^system default destination: //p')"
    lpstat -p 2>/dev/null | sed -n 's/^printer \([^ ]*\) \(.*\)/\1\t\2/p' | while IFS=$'\t' read -r name how; do
        case "$how" in *"now printing"*) how=Printing ;; disabled*) how=Stopped ;; *) how=Ready ;; esac
        printf '%s\t%s\t%s\t%s\n' "$name" "$([ "$name" = "$main" ] && echo 1 || echo 0)" "$how" "$(lpstat -o "$name" 2>/dev/null | wc -l)"
    done
    ;;
found) # the ones on this network, and usb ones, which fedora shows the same way
    timeout 8 ippfind -T 4 _ipps._tcp _ipp._tcp -x printf '%s\t%s\n' '{service_name}' '{}' \; 2>/dev/null | sort -u -t$'\t' -k1,1
    ;;
add)
    name="$(printf %s "$2" | tr -cs 'A-Za-z0-9_-' '_' | sed 's/^_*//; s/_*$//')"
    pkexec lpadmin -p "${name:-Printer}" -E -v "$3" -m everywhere -o printer-is-shared=false
    ;;
remove) pkexec lpadmin -x "$2" ;;
default) pkexec lpadmin -d "$2" ;;
test)
    for page in /usr/share/cups/data/default-testpage.pdf /usr/share/cups/data/testprint; do [ -e "$page" ] && exec lp -d "$2" "$page"; done
    echo "It works" | lp -d "$2"
    ;;
clear) cancel -a "$2" ;;
esac
