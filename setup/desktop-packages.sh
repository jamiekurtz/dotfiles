#!/bin/bash
# Everything that needs a display. Desktop profile only.
set -euo pipefail

sudo apt update

# --- sway session --------------------------------------------------------
sudo apt install -y \
  sway swayidle swaylock swaybg foot \
  i3status wmenu wofi xwayland dex mako-notifier \
  pipewire pipewire-pulse wireplumber pulseaudio-utils \
  xdg-desktop-portal xdg-desktop-portal-wlr xdg-desktop-portal-gtk \
  grim slurp swappy wl-clipboard brightnessctl pulsemixer \
  network-manager network-manager-gnome mate-polkit \
  thermald fonts-dejavu fonts-noto-color-emoji firefox-esr

# some other misc desktop tools
sudo apt install -y \
  gsimplecal thunar thunar-archive-plugin file-roller \
  kdiff3 tmux geany pwgen qalculate-qt

# needed for bin/swaycwd
sudo apt install -y jq gron

# core dumps for sway crashes (coredumpctl); see docs/desktop-notes.md
sudo apt install -y systemd-coredump

# --- printing ------------------------------------------------------------
# CUPS plus avahi for driverless network printers; system-config-printer is
# the GUI. Existing machines got this via migrations/desktop/2026-11-29-printing.sh.
sudo apt install -y cups cups-client avahi-daemon system-config-printer
sudo usermod -aG lpadmin "$USER"

# --- JetBrains Mono Nerd Font --------------------------------------------
# Fonts belong on the machine that draws the pixels, which is this one.
# The EC2 box never needs them: neovim there emits the codepoints and this
# terminal resolves the glyphs.
mkdir -p "$HOME/.local/share/fonts/JetBrainsMonoNF"
(
  cd "$HOME/.local/share/fonts/JetBrainsMonoNF"
  wget -q https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip
  unzip -oq JetBrainsMono.zip
  rm JetBrainsMono.zip
)
fc-cache -f
fc-match "JetBrainsMono Nerd Font Mono"

# --- 1password -----------------------------------------------------------
curl -sS https://downloads.1password.com/linux/keys/1password.asc |
  sudo gpg --dearmor --yes --output /usr/share/keyrings/1password-archive-keyring.gpg
echo 'deb [arch=amd64 signed-by=/usr/share/keyrings/1password-archive-keyring.gpg] https://downloads.1password.com/linux/debian/amd64 stable main' |
  sudo tee /etc/apt/sources.list.d/1password.list
sudo mkdir -p /etc/debsig/policies/AC2D62742012EA22/
curl -sS https://downloads.1password.com/linux/debian/debsig/1password.pol |
  sudo tee /etc/debsig/policies/AC2D62742012EA22/1password.pol >/dev/null
sudo mkdir -p /usr/share/debsig/keyrings/AC2D62742012EA22
curl -sS https://downloads.1password.com/linux/keys/1password.asc |
  sudo gpg --dearmor --yes --output /usr/share/debsig/keyrings/AC2D62742012EA22/debsig.gpg
sudo apt update
sudo apt install -y 1password

# --- resilio sync --------------------------------------------------------
mkdir -p "$HOME/Downloads" "$HOME/MyApps/resilio-sync"
wget -qO "$HOME/Downloads/resilio-sync_x64.tar.gz" \
  https://download-cdn.resilio.com/stable/linux/x64/0/resilio-sync_x64.tar.gz
tar -xzf "$HOME/Downloads/resilio-sync_x64.tar.gz" -C "$HOME/MyApps/resilio-sync/"
rm "$HOME/Downloads/resilio-sync_x64.tar.gz"

# --- aws vpn client ------------------------------------------------------
# NOTE: the original script doubled the filename here, so the dpkg below could
# never find the file.
curl -fsSL https://d20adtppz83p9s.cloudfront.net/GTK/latest/awsvpnclient_amd64.deb \
  -o "$HOME/Downloads/awsvpnclient_amd64.deb"
sudo dpkg -i "$HOME/Downloads/awsvpnclient_amd64.deb" || sudo apt install -yf
sudo systemctl --now enable awsvpnclient

# --- p14 laptop firmware -------------------------------------------------
if [ "$(hostname)" = "shadowlt" ]; then
  sudo apt install -y firmware-atheros firmware-misc-nonfree
  echo "firmware installed -- reboot when convenient."
fi

# --- media viewing -------------------------------------------------
# ristretto is the default image viewer: toolbar with prev/next, zoom,
# rotate, fullscreen and slideshow, plus a thumbnail bar. imv stays installed
# for keyboard-only viewing (`imv <files>`).
sudo apt install -y zathura zathura-pdf-poppler ristretto imv mpv
xdg-mime default org.pwmt.zathura.desktop application/pdf
xdg-mime default org.xfce.ristretto.desktop image/png image/jpeg image/gif \
  image/webp image/bmp image/tiff image/svg+xml
xdg-mime default mpv.desktop video/mp4 video/x-matroska

echo
echo "desktop packages installed. See docs/desktop-notes.md for the"
echo "AWS Client VPN DNS fix, power management, and Slack screen sharing."
