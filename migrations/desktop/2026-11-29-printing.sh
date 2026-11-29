#!/bin/bash
# Printing: CUPS, network printer discovery, and a GUI to manage them.
# Fresh installs get the same from desktop-packages.sh. See the Printing
# section of docs/desktop-notes.md.
set -euo pipefail

sudo apt update
sudo apt install -y cups cups-client avahi-daemon system-config-printer
sudo usermod -aG lpadmin "$USER"

echo "printing installed. Log out and back in to pick up the lpadmin group."
