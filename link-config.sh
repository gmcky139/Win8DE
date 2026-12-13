#!/usr/bin/env bash
set -eu
src="$(cd "$(dirname "$0")" && pwd)/assets/labwc3"
dest="$HOME/.config/labwc3"
test -r "$src/rc.xml"
mkdir -p "$HOME/.config"
if [[ -L "$dest" && "$dest" -ef "$src" ]]; then
    exit 0
fi
if [[ -e "$dest" || -L "$dest" ]]; then
    echo "Keeping existing $dest. Move it aside to link this checkout." >&2
    exit 0
fi
ln -sT "$src" "$dest"
