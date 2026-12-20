#!/bin/sh
set -e

here="$(cd "$(dirname "$0")" && pwd)"
dst="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/kryptonium"
yes=0
sddm=0
deps=1
dry=0

for a in "$@"; do
    if [ "$a" = "-y" ]; then yes=1
    elif [ "$a" = "--sddm" ]; then sddm=1
    elif [ "$a" = "--no-deps" ]; then deps=0
    elif [ "$a" = "--dry-run" ]; then dry=1
    else
        echo "usage: ./install.sh [-y] [--sddm] [--no-deps] [--dry-run]"
        exit 2
    fi
done

required="quickshell qt6-5compat qt6-svg python curl pipewire wireplumber libpulse networkmanager bluez util-linux brightnessctl power-profiles-daemon grim slurp wl-clipboard wf-recorder wlr-randr fastfetch cava ttf-jetbrains-mono-nerd python-pillow cliphist satty libnotify zenity qt6-multimedia"
optional="wlopm wtype noto-fonts-cjk tesseract tesseract-data-eng xdg-utils"

run() {
    if [ "$dry" -eq 1 ]; then echo "+ $*"; else "$@"; fi
}

confirm() {
    [ "$yes" -eq 1 ] && return 0
    printf '%s [y/N] ' "$1"
    read -r ans
    [ "$ans" = "y" ] || [ "$ans" = "Y" ]
}

install_arch() {
    official=""
    aur=""
    missing=""
    for p in $required $optional; do
        pacman -Qq "$p" >/dev/null 2>&1 && continue
        if pacman -Si "$p" >/dev/null 2>&1; then official="$official $p"
        else aur="$aur $p"
        fi
    done

    helper=""
    command -v paru >/dev/null 2>&1 && helper=paru
    [ -z "$helper" ] && command -v yay >/dev/null 2>&1 && helper=yay

    if [ -n "$aur" ] && [ -z "$helper" ]; then
        for p in $aur; do
            case " $optional " in
                *" $p "*) ;;
                *) missing="$missing $p" ;;
            esac
        done
        echo "not in the official repos and no AUR helper found:$aur"
        if [ -n "$missing" ]; then
            echo "required, install them first (paru or yay will do):$missing"
            exit 1
        fi
        echo "these are optional, continuing without them"
        aur=""
    fi

    echo "official:${official:- none}"
    echo "aur:     ${aur:- none}"
    confirm "install these packages?" || { echo "cancelled"; exit 1; }

    [ -n "$official" ] && run sudo pacman -S --needed --noconfirm $official
    [ -n "$aur" ] && run "$helper" -S --needed --noconfirm $aur
    return 0
}

if [ "$deps" -eq 1 ]; then
    if command -v pacman >/dev/null 2>&1; then
        install_arch
    else
        echo "no pacman found, install these yourself (Arch package names):"
        echo "  $required"
        echo "  optional: $optional"
    fi
fi

if [ "$dry" -eq 1 ]; then
    echo "+ copy $here/kryptonium to $dst"
else
    if [ -d "$dst" ]; then
        mv "$dst" "$dst.bak.$(date +%s)"
        echo "previous install moved to $dst.bak.*"
    fi
    mkdir -p "$dst"
    cp -r "$here/kryptonium/." "$dst/"
    echo "installed: $dst"
fi

[ "$sddm" -eq 1 ] && run sh "$here/sddm/install.sh"

found=""
for c in Hyprland niri mango; do
    command -v "$c" >/dev/null 2>&1 && found="$found $c"
done
[ -z "$found" ] && echo "warning: no supported compositor found (Hyprland, niri or mango)"

echo
echo "start it with: qs -c kryptonium"
echo "autostart:"
echo "  Hyprland  exec-once = qs -c kryptonium"
echo "  niri      spawn-at-startup \"qs\" \"-c\" \"kryptonium\""
echo "  mango     exec_once=qs -c kryptonium"
