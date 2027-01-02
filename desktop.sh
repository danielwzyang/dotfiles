#!/bin/bash
set -euo pipefail # end on fail

# hyprland with our own shell next to gnome, pick hyprland with the gear on the login screen
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

sudo dnf copr enable -y sdegler/hyprland # fedora dropped hyprland from its own repos
sudo dnf install -y hyprland xdg-desktop-portal-hyprland xdg-desktop-portal-gtk noctalia vercel-geist-fonts \
    quickshell qt6-qtsvg brightnessctl grim
sudo dnf install -y hyprland-devel gcc-c++ || echo "no hyprland-devel, so the window buttons stay as they are"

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

# keeps a downloaded theme at one version, `get name version` runs the rest only when it changed
icons=~/.local/share/icons
mkdir -p "$icons"
have() { [ "$(cat "$icons/$1.version" 2>/dev/null)" = "$2" ]; }

# windows 11 icons, github.com/yeyushengfan258/Win11-icon-theme (gpl-3)
win11=a5b460a407da143b32f19a503d7fcebb3edf2371
if ! have Win11 $win11; then
    tmp="$(mktemp -d)"
    curl -fL "https://github.com/yeyushengfan258/Win11-icon-theme/archive/$win11.tar.gz" | tar xz -C "$tmp" --strip-components=1
    bash "$tmp/install.sh" -d "$icons"
    # its okular is outlook's picture, so that one is papirus' (gpl-3)
    curl -fL "https://raw.githubusercontent.com/PapirusDevelopmentTeam/papirus-icon-theme/e37bfc3183379430e26bf46769c7e8cd715a8c10/Papirus/64x64/apps/okular.svg" -o "$icons/Win11/apps/scalable/okular.svg"
    # one square and two squares, easier to tell apart than its own
    cp "$dir"/hypr/buttons/icons/*.svg "$icons/Win11-dark/actions/symbolic/"
    echo $win11 > "$icons/Win11.version"
    rm -rf "$tmp"
fi
gsettings set org.gnome.desktop.interface icon-theme Win11-dark

# a white rounded pointer, github.com/ful1e5/Bibata_Cursor (gpl-3)
bibata=v2.0.7
if ! have Bibata $bibata; then
    curl -fL "https://github.com/ful1e5/Bibata_Cursor/releases/download/$bibata/Bibata-Modern-Ice.tar.xz" | tar xJ -C "$icons"
    echo $bibata > "$icons/Bibata.version"
fi
gsettings set org.gnome.desktop.interface cursor-theme Bibata-Modern-Ice
gsettings set org.gnome.desktop.interface cursor-size 24

# files and other newer apps don't read the two above outside gnome
for version in 3.0 4.0; do
    ini=~/.config/gtk-$version/settings.ini
    mkdir -p "$(dirname "$ini")"
    grep -qs '^\[Settings\]' "$ini" || echo '[Settings]' >> "$ini"
    sed -i --follow-symlinks -e '/^gtk-icon-theme-name/d' -e '/^gtk-cursor-theme-name/d' \
        -e '/^\[Settings\]/a gtk-icon-theme-name=Win11-dark\ngtk-cursor-theme-name=Bibata-Modern-Ice' "$ini"
done

# gnome terminal only draws its title bar in gnome unless told to
if gsettings list-schemas | grep -qx org.gnome.Terminal.Legacy.Settings; then
    gsettings set org.gnome.Terminal.Legacy.Settings headerbar '@mb true'
fi
# alt is for alt+tab, not for firefox's menu bar
for prefs in ~/.mozilla/firefox/*/prefs.js ~/.config/mozilla/firefox/*/prefs.js; do
    [ -e "$prefs" ] || continue
    user="$(dirname "$prefs")/user.js"
    grep -qs menuAccessKeyFocuses "$user" || echo 'user_pref("ui.key.menuAccessKeyFocuses", false);' >> "$user"
done

noctalia config validate
echo "done, if you're in gnome: log out and pick Hyprland with the gear on the login screen"
