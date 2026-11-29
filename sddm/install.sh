#!/bin/sh
set -e
[ "$(id -u)" -eq 0 ] || exec sudo sh "$0" "$@"
src="$(cd "$(dirname "$0")" && pwd)/kryptonium-saturn"
dst=/usr/share/sddm/themes/kryptonium-saturn
[ -f "$src/Main.qml" ] || { echo "missing $src/Main.qml"; exit 1; }
rm -rf "$dst"
mkdir -p /usr/share/sddm/themes /etc/sddm.conf.d
cp -r "$src" "$dst"
printf '[Theme]\nCurrent=kryptonium-saturn\n' > /etc/sddm.conf.d/10-kryptonium-saturn.conf
if [ -f /etc/sddm.conf ] && grep -q '^ *Current=' /etc/sddm.conf; then
    echo "warning: /etc/sddm.conf sets Current= and overrides this theme, edit or remove that line"
fi
echo "installed: $dst"
echo "preview:   sddm-greeter-qt6 --test-mode --theme $dst"
