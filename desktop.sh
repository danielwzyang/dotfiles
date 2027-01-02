#!/bin/bash
set -euo pipefail # end on fail

# hyprland with our own shell next to gnome, pick hyprland with the gear on the login screen
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

sudo dnf copr enable -y sdegler/hyprland # fedora dropped hyprland from its own repos
sudo dnf install -y hyprland xdg-desktop-portal-hyprland xdg-desktop-portal-gtk noctalia vercel-geist-fonts \
    quickshell qt6-qtsvg brightnessctl grim wl-clipboard cliphist ImageMagick
sudo dnf install -y wf-recorder wtype tesseract tesseract-langpack-chi_sim google-noto-color-emoji-fonts || echo "something for recording, emoji or reading text is missing"
sudo dnf install -y --allowerasing openh264 || echo "no openh264, recordings use another format" # fedora comes with an empty stand-in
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

# without it portals don't start: no screen sharing, and apps pick files the old way
if [ ! -e /usr/lib/systemd/user/hyprland-session.target ]; then
    mkdir -p ~/.config/systemd/user
    cp "$dir/hypr/session/hyprland-session.target" ~/.config/systemd/user/
    systemctl --user daemon-reload
fi
if [ ! -e /usr/share/xdg-desktop-portal/hyprland-portals.conf ]; then
    mkdir -p ~/.config/xdg-desktop-portal
    printf '[preferred]\ndefault=hyprland;gtk\n' > ~/.config/xdg-desktop-portal/hyprland-portals.conf
fi
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then systemctl --user start hyprland-session.target; fi

# left from the old bar
rm -f ~/.config/noctalia/pinned.toml
if [ -L ~/.config/noctalia/plugins ]; then rm ~/.config/noctalia/plugins; fi

# windows 11's own icons and pointers, other apps keep their logo. made again only when windows.py changes
icons=~/.local/share/icons
mkdir -p "$icons"
want="$(cat "$dir/icons/windows.py" "$dir"/hypr/buttons/icons/*.svg | sha256sum)"
if [ "$(cat "$icons/Windows/made-by" 2>/dev/null)" != "$want" ]; then
    tmp="$(mktemp -d)"
    python3 "$dir/icons/windows.py" "$tmp/Windows" || { echo "couldn't get the icons from github, check the internet or vpn and run rice again"; exit 1; }
    cp -r "$dir/hypr/buttons/icons" "$tmp/Windows/actions" # our window buttons
    echo "$want" > "$tmp/Windows/made-by"
    rm -rf "$icons/Windows"
    mv "$tmp/Windows" "$icons/Windows"
    rm -rf "$tmp"
fi
gsettings set org.gnome.desktop.interface icon-theme Windows
gsettings set org.gnome.desktop.interface cursor-theme Windows
gsettings set org.gnome.desktop.interface cursor-size 24
# the packs from before
rm -rf "$icons"/{Patel,Colloid,Colloid-Dark,Colloid-Light,Colloid-dark,Colloid-light,Bibata-Modern-Ice} "$icons"/{Colloid,Bibata}.version

# same colors too. what was there before is kept as gtk.css.before
mkdir -p ~/.config/gtk-4.0
css=~/.config/gtk-4.0/gtk.css
if { [ -e "$css" ] || [ -L "$css" ]; } && [ "$(readlink "$css")" != "$dir/gtk/gtk.css" ]; then mv "$css" "$css.before"; fi
ln -sfn "$dir/gtk/gtk.css" "$css"

# as warm as in gnome
warm="$(gsettings get org.gnome.settings-daemon.plugins.color night-light-temperature 2>/dev/null | grep -oE '[0-9]+$' || true)"
if [ -n "$warm" ]; then printf '[nightlight]\ntemperature_night = %s\n' "$warm" > ~/.config/noctalia/night.toml; fi

# same font as the bar and menus
gsettings set org.gnome.desktop.interface font-name 'Geist 11'

# files and other newer apps don't always read the ones above outside gnome
for version in 3.0 4.0; do
    ini=~/.config/gtk-$version/settings.ini
    mkdir -p "$(dirname "$ini")"
    grep -qs '^\[Settings\]' "$ini" || echo '[Settings]' >> "$ini"
    sed -i --follow-symlinks -e '/^gtk-icon-theme-name/d' -e '/^gtk-cursor-theme-name/d' -e '/^gtk-font-name/d' \
        -e '/^\[Settings\]/a gtk-icon-theme-name=Windows\ngtk-cursor-theme-name=Windows\ngtk-font-name=Geist 11' "$ini"
done

# gnome terminal only draws its title bar in gnome unless told to
if gsettings list-schemas | grep -qx org.gnome.Terminal.Legacy.Settings; then
    gsettings set org.gnome.Terminal.Legacy.Settings headerbar '@mb true'
fi
# firefox: alt is for alt+tab and not for its menu bar
for prefs in ~/.mozilla/firefox/*/prefs.js ~/.config/mozilla/firefox/*/prefs.js; do
    [ -e "$prefs" ] || continue
    user="$(dirname "$prefs")/user.js"
    touch "$user"
    sed -i --follow-symlinks '/"ui\.key\.menuAccessKeyFocuses"\|"ui\.accentcolor\|"ui\.-moz-nativehyperlinktext"/d' "$user"
    # and our softer blue instead of gnome's, for links in the address bar, checkboxes and so on
    cat >> "$user" <<'EOF'
user_pref("ui.key.menuAccessKeyFocuses", false);
user_pref("ui.accentcolor", "#82b1f0");
user_pref("ui.accentcolortext", "#141311");
user_pref("ui.-moz-nativehyperlinktext", "#82b1f0");
EOF
done

noctalia config validate
echo "done, if you're in gnome: log out and pick Hyprland with the gear on the login screen"
