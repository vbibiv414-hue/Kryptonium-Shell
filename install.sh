#!/bin/sh
set -e
here="$(cd "$(dirname "$0")" && pwd)"
dst="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/kryptonium"
mkdir -p "$dst"
cp -r "$here/kryptonium/." "$dst/"
echo "installed: $dst"
echo "start:     qs -c kryptonium"
if [ "$1" = "--sddm" ]; then sh "$here/sddm/install.sh"; fi
