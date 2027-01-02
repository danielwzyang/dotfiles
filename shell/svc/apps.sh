#!/bin/bash
# takes an app off the laptop: apps.sh remove ID. a terminal shows what goes and asks first
id="$2"
for at in ~/.local/share/flatpak/exports/share /var/lib/flatpak/exports/share ~/.local/share /usr/local/share /usr/share; do
    file="$at/applications/$id.desktop"
    [ -e "$file" ] && break
done
[ -e "$file" ] || exit 1
run='"$@"; echo; read -rp "Enter closes this"'
case "$file" in
*/flatpak/*) set -- flatpak uninstall "$id" ;;
/usr/share/*) package="$(rpm -qf --qf '%{NAME}\n' "$file")" || exit 1; set -- sudo dnf remove "$package" ;;
*) exec xdg-open "$(dirname "$(readlink -f "$file")")" ;; # put there by hand, so that folder is all there is to know
esac
command -v ghostty >/dev/null && exec ghostty -e bash -c "$run" bash "$@"
command -v ptyxis >/dev/null && exec ptyxis --new-window -- bash -c "$run" bash "$@"
exec gnome-terminal -- bash -c "$run" bash "$@"
