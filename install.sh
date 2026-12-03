#!/usr/bin/env bash
# myDotfiles-QS installer — symlinks Quickshell config into ~/.config/quickshell

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$REPO_DIR/.config/quickshell/oreo"
DEST_DIR="$HOME/.config/quickshell/oreo"

echo "Installing Quickshell 'oreo' config..."
echo "  Source: $SRC_DIR"
echo "  Dest:   $DEST_DIR"

# Create parent dir
mkdir -p "$HOME/.config/quickshell"

# Remove existing (file, dir, or symlink)
if [[ -e "$DEST_DIR" || -L "$DEST_DIR" ]]; then
    echo "  Removing existing $DEST_DIR"
    rm -rf "$DEST_DIR"
fi

# Symlink
ln -sfn "$SRC_DIR" "$DEST_DIR"
echo "  Symlinked ✓"

# Verify
if [[ -L "$DEST_DIR" && -d "$DEST_DIR" ]]; then
    echo "  Verified: $DEST_DIR -> $(readlink -f "$DEST_DIR")"
else
    echo "  ERROR: Symlink verification failed" >&2
    exit 1
fi

echo ""
echo "Done! To start the bar:"
echo "  qs -n -c oreo"
echo ""
echo "To autostart with Hyprland, add to your autostart.lua:"
echo '  hl.on("hyprland.start", function() hl.dsp.exec("qs -n -c oreo") end)'