#!/bin/sh
set -e
[ "$(id -u)" -eq 0 ] || exec sudo sh "$0" "$@"
name="${1:-kryptonium-saturn}"
src="$(cd "$(dirname "$0")" && pwd)/$name"
dst=/usr/share/sddm/themes/$name
[ -f "$src/Main.qml" ] || { echo "missing $src/Main.qml"; exit 1; }
rm -rf "$dst"
mkdir -p /usr/share/sddm/themes /etc/sddm.conf.d
cp -r "$src" "$dst"
rm -f /etc/sddm.conf.d/10-kryptonium-saturn.conf
printf '[Theme]\nCurrent=%s\n' "$name" > /etc/sddm.conf.d/10-kryptonium.conf
if [ -f /etc/sddm.conf ] && grep -q '^ *Current=' /etc/sddm.conf; then
    echo "warning: /etc/sddm.conf sets Current= and overrides this theme, edit or remove that line"
fi
echo "installed: $dst"
echo "preview:   sddm-greeter-qt6 --test-mode --theme $dst"
