#!/bin/bash
set -euo pipefail # end on fail

# hyprland with our own shell next to gnome, pick hyprland with the gear on the login screen
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

sudo dnf copr enable -y sdegler/hyprland # fedora dropped hyprland from its own repos
sudo dnf install -y hyprland xdg-desktop-portal-hyprland xdg-desktop-portal-gtk noctalia vercel-geist-fonts \
    quickshell qt6-qtsvg udisks2 brightnessctl grim wl-clipboard cliphist ImageMagick python3-gobject gtk3
sudo dnf install -y wf-recorder wtype tesseract tesseract-langpack-chi_sim google-noto-color-emoji-fonts || echo "something for recording, emoji or reading text is missing"
sudo dnf install -y --allowerasing openh264 || echo "no openh264, recordings use another format" # fedora comes with an empty stand-in
sudo dnf install -y cups cups-client cups-ipptool NetworkManager-openvpn || echo "something for printers or vpns is missing"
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
if command -v ghostty >/dev/null; then mkdir -p ~/.config/ghostty; link "$dir/ghostty/config" ~/.config/ghostty/config; fi
sudo ln -sfn "$dir/rice.sh" /usr/local/bin/rice # zsh doesn't look in ~/.local/bin

# without it portals don't start: no screen sharing, and apps pick files the old way
if [ ! -e /usr/lib/systemd/user/hyprland-session.target ]; then
    mkdir -p ~/.config/systemd/user
    cp "$dir/hypr/session/hyprland-session.target" ~/.config/systemd/user/
    systemctl --user daemon-reload
fi
# "set as background" in files and other apps: nobody answers that outside gnome, so ../shell/svc/portal.py does
printf '[portal]\nDBusName=org.freedesktop.impl.portal.desktop.rice\nInterfaces=org.freedesktop.impl.portal.Wallpaper\nUseIn=Hyprland\n' \
    | sudo tee /usr/share/xdg-desktop-portal/portals/rice.portal >/dev/null
mkdir -p ~/.local/share/dbus-1/services ~/.config/xdg-desktop-portal
printf '[D-BUS Service]\nName=org.freedesktop.impl.portal.desktop.rice\nExec=/usr/bin/python3 %s/shell/svc/portal.py\n' "$dir" > ~/.local/share/dbus-1/services/org.freedesktop.impl.portal.desktop.rice.service
printf '[preferred]\ndefault=hyprland;gtk\norg.freedesktop.impl.portal.Wallpaper=rice\n' > ~/.config/xdg-desktop-portal/hyprland-portals.conf
busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus ReloadConfig >/dev/null || true
systemctl --user try-restart xdg-desktop-portal.service || true
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then systemctl --user start hyprland-session.target; fi

# the vpn switch in the menu turns v2raya on and off without asking for the password. only that one service, and only
# whoever sits at the laptop
if systemctl cat v2raya.service >/dev/null 2>&1; then
    sudo tee /etc/polkit-1/rules.d/50-rice-v2raya.rules >/dev/null <<'EOF'
polkit.addRule(function(action, subject) {
    if (action.id === "org.freedesktop.systemd1.manage-units" && action.lookup("unit") === "v2raya.service"
        && ["start", "stop"].indexOf(action.lookup("verb")) >= 0
        && subject.local && subject.active && subject.isInGroup("wheel")) return polkit.Result.YES;
});
EOF
    # older ones think the vpn crashed when it's stopped, and then don't connect by themselves the next time
    sudo mkdir -p /etc/systemd/system/v2raya.service.d
    printf '[Service]\nKillMode=mixed\n' | sudo tee /etc/systemd/system/v2raya.service.d/rice.conf >/dev/null
    sudo systemctl daemon-reload
fi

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
# the packs from before
rm -rf "$icons"/{Patel,Colloid,Colloid-Dark,Colloid-Light,Colloid-dark,Colloid-light,Bibata-Modern-Ice} "$icons"/{Colloid,Bibata}.version

# same colors too. what was there before is kept as gtk.css.before
mkdir -p ~/.config/gtk-4.0
css=~/.config/gtk-4.0/gtk.css
if { [ -e "$css" ] || [ -L "$css" ]; } && [ "$(readlink "$css")" != "$dir/gtk/gtk.css" ]; then mv "$css" "$css.before"; fi
ln -sfn "$dir/gtk/gtk.css" "$css"

# as warm as in gnome, settings changes it from there
warm="$(gsettings get org.gnome.settings-daemon.plugins.color night-light-temperature 2>/dev/null | grep -oE '[0-9]+$' || true)"
if [ -n "$warm" ] && [ ! -e ~/.config/noctalia/night.toml ]; then printf '[nightlight]\ntemperature_night = %s\n' "$warm" > ~/.config/noctalia/night.toml; fi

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
    cat >> "$user" <<'EOF'
user_pref("ui.key.menuAccessKeyFocuses", false);
EOF
done

noctalia config validate
echo "done, if you're in gnome: log out and pick Hyprland with the gear on the login screen"
