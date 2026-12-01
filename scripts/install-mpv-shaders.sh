#!/usr/bin/env bash
# scripts/install-mpv-shaders.sh
set -euo pipefail

SHADERS_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/mpv/shaders"
mkdir -p "$SHADERS_DIR"

echo "Installing Anime4K v4.0.1 shaders..."
tmp_zip=$(mktemp)
curl -fsSL "https://github.com/bloc97/Anime4K/releases/download/v4.0.1/Anime4K_v4.0.zip" -o "$tmp_zip"
unzip -oq "$tmp_zip" '*.glsl' -d "$SHADERS_DIR"
rm -f "$tmp_zip"

echo "Installing ArtCNN_C4F16..."
curl -fsSL "https://raw.githubusercontent.com/Artoriuz/ArtCNN/main/GLSL/ArtCNN_C4F16.glsl" \
  -o "$SHADERS_DIR/ArtCNN_C4F16.glsl"

echo "Installing SSimDownscaler..."
curl -fsSL "https://raw.githubusercontent.com/classicjazz/mpv-config/master/shaders/SSimDownscaler.glsl" \
  -o "$SHADERS_DIR/SSimDownscaler.glsl"

echo "MPV shaders installed successfully at: $SHADERS_DIR"
