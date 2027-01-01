#!/bin/bash
set -euo pipefail # end on fail

# hyprland + noctalia next to gnome, pick hyprland with the gear on the login screen
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

sudo dnf copr enable -y sdegler/hyprland # fedora dropped hyprland from its own repos
sudo dnf install -y hyprland xdg-desktop-portal-hyprland noctalia vercel-geist-fonts

# symlink, moving any real file or folder out of the way first
link() {
    if [ -e "$2" ] && [ ! -L "$2" ]; then
        mv "$2" "$2.bak.$(date +%s)"
    fi
    ln -sfn "$1" "$2"
}

mkdir -p ~/.config/noctalia
link "$dir/hypr" ~/.config/hypr
link "$dir/noctalia/config.toml" ~/.config/noctalia/config.toml
link "$dir/noctalia/palettes" ~/.config/noctalia/palettes
link "$dir/noctalia/plugins" ~/.config/noctalia/plugins

# pin the same apps as gnome's bar
if [ ! -e ~/.config/noctalia/pinned.toml ]; then
    apps="$(gsettings get org.gnome.shell favorite-apps | sed "s/^@as //; s/'/\"/g; s/\.desktop//g")"
    printf '[widget.taskbar]\npinned = %s\n' "$apps" > ~/.config/noctalia/pinned.toml
fi

noctalia config validate
echo "done, log out and pick Hyprland with the gear on the login screen"
