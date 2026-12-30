#!/usr/bin/env bash
# scripts/install-gtk-settings.sh
set -euo pipefail

if ! command -v gsettings &>/dev/null; then
  echo "gsettings not found, skipping GTK settings." >&2
  exit 0
fi

echo "Applying GTK interface settings..."

gsettings set org.gnome.desktop.interface font-name 'Go Sans 11'
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark'
gsettings set org.gnome.desktop.interface icon-theme 'Noctalia Plus'
gsettings set org.gnome.desktop.interface cursor-theme 'macOS-White'

echo "GTK settings applied."
