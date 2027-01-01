<p align="center"><img src="assets/banner-ascii.svg" alt="Kryptonium" width="100%"></p>

<p align="center">
<img height="26" alt="HYPRLAND" src="https://img.shields.io/badge/-HYPRLAND-2c3a44?style=for-the-badge&logo=hyprland&logoColor=white&labelColor=1e2a32">
<img height="26" alt="NIRI" src="https://img.shields.io/badge/-NIRI-2c3a44?style=for-the-badge&logo=niri&logoColor=white&labelColor=1e2a32">
<img height="26" alt="MANGOWC" src="https://img.shields.io/badge/-MANGOWC-2c3a44?style=for-the-badge&logo=wayland&logoColor=white&labelColor=1e2a32">
</p>

<p align="center">
<img height="26" alt="last-commit" src="https://img.shields.io/github/last-commit/vbibiv414-hue/Kryptonium-Shell?style=for-the-badge&logo=git&logoColor=white&labelColor=1e2a32&color=2c3a44">
<img height="26" alt="stars" src="https://img.shields.io/github/stars/vbibiv414-hue/Kryptonium-Shell?style=for-the-badge&logo=github&logoColor=white&labelColor=1e2a32&color=2c3a44">
<img height="26" alt="repo-size" src="https://img.shields.io/github/repo-size/vbibiv414-hue/Kryptonium-Shell?style=for-the-badge&logo=github&logoColor=white&labelColor=1e2a32&color=2c3a44">
<img height="26" alt="license" src="https://img.shields.io/github/license/vbibiv414-hue/Kryptonium-Shell?style=for-the-badge&logo=opensourceinitiative&logoColor=white&labelColor=1e2a32&color=2c3a44">
</p>

A small Quickshell shell for Wayland that runs the same config on Hyprland, Niri and MangoWC. It ships a bar, dock, launcher, control panel, notifications, wallpaper manager, desktop widgets, a custom lock screen and a settings app, with six UI languages (English, Vietnamese, Chinese, Russian, Spanish, Japanese).

## Install

One command. It opens a small terminal installer: language, desktop, extras, packages, then it installs everything.

```sh
curl -fsSL https://raw.githubusercontent.com/vbibiv414-hue/Kryptonium-Shell/main/install.sh | bash
```

Or from a clone:

```sh
git clone https://github.com/vbibiv414-hue/Kryptonium-Shell
cd Kryptonium-Shell
./install.sh
```

Then start it with `kryptonium` (a small wrapper for `qs -c kryptonium`; it also takes `kryptonium ipc call launcher toggle`). The installer copies `kryptonium/` to `~/.config/quickshell/kryptonium`, adds the `kryptonium` command to `/usr/local/bin`, moves any previous install to a `.bak` folder, and prints the autostart line for each compositor when it finishes. You need one of Hyprland, Niri or MangoWC.

Flags: `-y` runs without the interface, `--dry-run` shows what would happen, `--no-deps` copies files only, `--sddm` also installs the login theme.

## Liquid glass

| ![App launcher](assets/shots/glass-launcher.jpg) | ![Control panel](assets/shots/glass-control.jpg) |
|---|---|
| ![Weather tab](assets/shots/glass-weather.jpg) | ![Dock menu](assets/shots/glass-dock.jpg) |

Turn it on or off in Settings > Bar, under Transparency. Panels blur the windows behind them on Hyprland and on niri 26.04 or newer. On MangoWC they blur the wallpaper.

## Supported distros

| Distro | Status | Dependencies |
|---|---|---|
| <img height="24" alt="Arch Linux" src="https://img.shields.io/badge/Arch%20Linux-1793D1?style=for-the-badge&logo=archlinux&logoColor=white"> <img height="24" alt="CachyOS" src="https://img.shields.io/badge/CachyOS-00AA88?style=for-the-badge&logo=cachyos&logoColor=white"> <img height="24" alt="EndeavourOS" src="https://img.shields.io/badge/EndeavourOS-7F7FFF?style=for-the-badge&logo=endeavouros&logoColor=white"> <img height="24" alt="Manjaro" src="https://img.shields.io/badge/Manjaro-35BFA4?style=for-the-badge&logo=manjaro&logoColor=white"> <img height="24" alt="Artix" src="https://img.shields.io/badge/Artix-10A0CC?style=for-the-badge&logo=artixlinux&logoColor=white"> | 🟢 Stable | Installed for you by `install.sh` (pacman, then paru or yay for the AUR) |
| <img height="24" alt="Fedora" src="https://img.shields.io/badge/Fedora-51A2DA?style=for-the-badge&logo=fedora&logoColor=white"> | 🟢 Stable, manual | Commands below |
| <img height="24" alt="Gentoo" src="https://img.shields.io/badge/Gentoo-54487A?style=for-the-badge&logo=gentoo&logoColor=white"> | 🔴 Under maintenance | Not supported yet |
| <img height="24" alt="Void Linux" src="https://img.shields.io/badge/Void%20Linux-478061?style=for-the-badge&logo=voidlinux&logoColor=white"> | 🔴 Under maintenance | Not supported yet |
| <img height="24" alt="Debian" src="https://img.shields.io/badge/Debian-A81D33?style=for-the-badge&logo=debian&logoColor=white"> <img height="24" alt="Ubuntu" src="https://img.shields.io/badge/Ubuntu-E95420?style=for-the-badge&logo=ubuntu&logoColor=white"> <img height="24" alt="openSUSE" src="https://img.shields.io/badge/openSUSE-73BA25?style=for-the-badge&logo=opensuse&logoColor=white"> <img height="24" alt="NixOS" src="https://img.shields.io/badge/NixOS-5277C3?style=for-the-badge&logo=nixos&logoColor=white"> <img height="24" alt="Alpine" src="https://img.shields.io/badge/Alpine-0D597F?style=for-the-badge&logo=alpinelinux&logoColor=white"> | 🔴 Under maintenance | Not supported yet |

### Arch Linux

`install.sh` does everything. To install the packages by hand:

```sh
sudo pacman -S --needed quickshell qt6-5compat qt6-svg qt6-multimedia python python-pillow curl pipewire wireplumber libpulse networkmanager bluez util-linux brightnessctl power-profiles-daemon grim slurp wl-clipboard wf-recorder wlr-randr fastfetch cava ttf-jetbrains-mono-nerd cliphist satty libnotify zenity
paru -S --needed wlopm wtype noto-fonts-cjk tesseract tesseract-data-eng xdg-utils
```

### Arch-based (CachyOS, EndeavourOS, Manjaro)

Same installer and same packages as Arch. Screenshots are from CachyOS.

| | |
|---|---|
| ![Hyprland with fastfetch](assets/shots/hypr-1.jpg) | ![Niri with lyrics and player](assets/shots/niri-2.jpg) |
| ![Niri with the music island](assets/shots/niri-3.jpg) | ![MangoWC](assets/shots/mango.jpg) |

### Artix

Same installer and same packages as Arch (runit, no systemd needed). Screenshots are from Artix.

![Overview](assets/overview.jpg)

| | |
|---|---|
| ![Control panel](assets/control.jpg) | ![Desktop pet](assets/pet.jpg) |
| ![Teal wallpaper theme](assets/teal.jpg) | ![Fastfetch widget on a forest wallpaper](assets/forest.jpg) |

### Fedora

Screenshots are from Fedora KDE with Hyprland.

| | | |
|---|---|---|
| ![Fedora, satellite wallpaper](assets/shots/fedora-1.jpg) | ![Fedora, eclipse wallpaper](assets/shots/fedora-2.jpg) | ![Fedora, Concorde wallpaper](assets/shots/fedora-3.jpg) |

`install.sh` copies the files but does not install packages on Fedora. Install them yourself first:

```sh
sudo dnf copr enable errornointernet/quickshell
sudo dnf install quickshell qt6-qt5compat qt6-qtsvg qt6-qtmultimedia python3 python3-pillow curl pipewire wireplumber pipewire-pulseaudio NetworkManager bluez util-linux brightnessctl power-profiles-daemon grim slurp wl-clipboard wf-recorder wlr-randr fastfetch cava libnotify zenity xdg-utils wtype tesseract tesseract-langpack-eng google-noto-sans-cjk-fonts
```

Not in the Fedora repos, so get them separately:

```sh
go install github.com/sentriz/cliphist@latest
cargo install satty
mkdir -p ~/.local/share/fonts && curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz | tar -xJ -C ~/.local/share/fonts && fc-cache -f
```

Then run `./install.sh --no-deps`. Fedora package names change between releases. If one is missing, open an issue.

### Gentoo, Void and others

🚧 **Under maintenance.** These distros have no install section and no screenshots because they do not work yet. **Do not install Kryptonium on them.** The dev is fixing the dependency names, the Quickshell build and the compositor packages, and will add a section here once a distro is stable.

## Compositor support

### Hyprland

The most tested target. Full blur, shadows and rounded corners.

| | |
|---|---|
| ![Hyprland on CachyOS](assets/shots/hypr-1.jpg) | ![Hyprland on Fedora](assets/shots/fedora-1.jpg) |

### Niri

Scrolling columns, with the shell's bar and widgets on the overview.

| | |
|---|---|
| ![Niri](assets/shots/niri-2.jpg) | ![Niri overview](assets/shots/niri-1.jpg) |

### MangoWC

![MangoWC](assets/shots/mango.jpg)

### Feature table

| | Hyprland | Niri | MangoWC |
|---|---|---|---|
| Workspaces and previews | yes | yes | yes |
| Cursor theme sync | yes | yes | yes |
| Blur, shadows, rounded corners | yes | borders and corners | only with scenefx builds |
| Pet follows the pointer | yes | no | yes |

Mango settings are checked with `mango -p` and keys your build rejects are dropped, so a build without scenefx will not show config errors.

## Lock screen

Turn it on in Settings. It has full, floating and stack layouts, draggable widgets, four password indicators, and separate effects for typing and for a wrong password.

## Login theme

Two Qt 6 SDDM themes. Both need SDDM 0.21 or newer.

- `kryptonium-mono`: black or white, a stacked clock, and shutdown, restart and sleep that you hold down. The screen fills with the opposite color from the button, and the action runs when it is full. Let go early and it shrinks back. The moon button switches black and white, and `mode=black` or `mode=white` in its `theme.conf` sets the default.
- `kryptonium-saturn`: a parallax Saturn background with glass panels, in dark, light and black tones. Blur needs Qt 6.5 or newer (older versions get a tinted panel).

| ![kryptonium-mono](assets/shots/sddm-mono.jpg) | ![kryptonium-saturn](assets/shots/sddm-saturn.jpg) |
|---|---|
| `kryptonium-mono` | `kryptonium-saturn` |

```sh
sh sddm/install.sh kryptonium-mono
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/kryptonium-mono
```

Leave out the name to install `kryptonium-saturn`. If `/etc/sddm.conf` sets `Current=`, it overrides the theme. Edit or remove that line.

## Status

Built on Artix (runit) and now CachyOS, with fish, and Hyprland is the most tested target. If something breaks on Niri or Mango, open an issue with your compositor version.

## Credits and license

MIT. The login theme bundles Inter under the SIL Open Font License (`sddm/kryptonium-saturn/fonts/LICENSE-Inter.txt`). The Saturn photo comes from pixnio.com.
