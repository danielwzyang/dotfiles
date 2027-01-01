#!/bin/bash
set -euo pipefail # end on fail

# hyprland with our own shell next to gnome, pick hyprland with the gear on the login screen
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

sudo dnf copr enable -y sdegler/hyprland # fedora dropped hyprland from its own repos
sudo dnf install -y hyprland xdg-desktop-portal-hyprland noctalia vercel-geist-fonts \
    quickshell qt6-qtsvg brightnessctl grim

# symlink, moving any real file or folder out of the way first
link() {
    if [ -e "$2" ] && [ ! -L "$2" ]; then
        mv "$2" "$2.bak.$(date +%s)"
    fi
    ln -sfn "$1" "$2"
}

mkdir -p ~/.config/noctalia ~/.config/quickshell
link "$dir/hypr" ~/.config/hypr
link "$dir/shell" ~/.config/quickshell/rice
link "$dir/noctalia/config.toml" ~/.config/noctalia/config.toml
link "$dir/noctalia/palettes" ~/.config/noctalia/palettes
sudo ln -sfn "$dir/rice.sh" /usr/local/bin/rice # zsh doesn't look in ~/.local/bin

# left from the old bar
rm -f ~/.config/noctalia/pinned.toml
if [ -L ~/.config/noctalia/plugins ]; then rm ~/.config/noctalia/plugins; fi

# windows 11 style icons, github.com/vinceliuice/Fluent-icon-theme (gpl-3)
# `gsettings reset org.gnome.desktop.interface icon-theme` brings the old ones back
fluent=c8a244f571ef8fb47812bdc9dbce76546cedce69
if [ "$(cat ~/.local/share/icons/Fluent.version 2>/dev/null)" != "$fluent" ]; then
    tmp="$(mktemp -d)"
    curl -fL "https://github.com/vinceliuice/Fluent-icon-theme/archive/$fluent.tar.gz" | tar xz -C "$tmp" --strip-components=1
    mkdir -p ~/.local/share/icons
    bash "$tmp/install.sh" -d ~/.local/share/icons
    echo "$fluent" > ~/.local/share/icons/Fluent.version
    rm -rf "$tmp"
fi
gsettings set org.gnome.desktop.interface icon-theme Fluent-dark

noctalia config validate
echo "done, if you're in gnome: log out and pick Hyprland with the gear on the login screen"
