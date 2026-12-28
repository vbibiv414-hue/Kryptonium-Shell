# Kryptonium

A small Quickshell shell for Wayland that runs the same config on Hyprland, Niri and MangoWC. It ships a bar, dock, launcher, control panel, notifications, wallpaper manager, desktop widgets, a custom lock screen and a settings app, with six UI languages (English, Vietnamese, Chinese, Russian, Spanish, Japanese).

![Overview](assets/overview.jpg)

| | |
|---|---|
| ![Control panel](assets/control.jpg) | ![Desktop pet](assets/pet.jpg) |
| ![Teal wallpaper theme](assets/teal.jpg) | ![Fastfetch widget on a forest wallpaper](assets/forest.jpg) |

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

Then start it with `qs -c kryptonium`. The installer copies `kryptonium/` to `~/.config/quickshell/kryptonium`, moves any previous install to a `.bak` folder, and prints the autostart line for each compositor when it finishes. You need one of Hyprland, Niri or MangoWC.

Flags: `-y` runs without the interface, `--dry-run` shows what would happen, `--no-deps` copies files only, `--sddm` also installs the login theme.

## Supported distros

| Distro | Status | Dependencies |
|---|---|---|
| Arch, CachyOS, EndeavourOS, Manjaro, Artix | Stable | Installed for you by `install.sh` (pacman, then paru or yay for the AUR) |
| Fedora | Stable, manual | Commands below |
| Gentoo | Unstable | Not for daily use yet |
| Void | Unstable | Not for daily use yet |
| Debian, Ubuntu, openSUSE, NixOS, Alpine and others | Unstable | Not for daily use yet |

### Arch and Arch-based

`install.sh` does everything. To install the packages by hand:

```sh
sudo pacman -S --needed quickshell qt6-5compat qt6-svg qt6-multimedia python python-pillow curl pipewire wireplumber libpulse networkmanager bluez util-linux brightnessctl power-profiles-daemon grim slurp wl-clipboard wf-recorder wlr-randr fastfetch cava ttf-jetbrains-mono-nerd cliphist satty libnotify zenity
paru -S --needed wlopm wtype noto-fonts-cjk tesseract tesseract-data-eng xdg-utils
```

### Fedora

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

### Unstable distros

Gentoo, Void, and every other distro are not stable. **Do not install Kryptonium on them yet.** The dependency names, the Quickshell build and the compositor packages have not been checked there, and the installer cannot set them up. The dev will fix them and mark each distro stable here once it works. Until then you can read the Arch package list above and map it yourself, but expect things to break.

## Compositor support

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

`sddm/kryptonium-saturn` is a Qt 6 SDDM theme with a parallax Saturn background and glass panels, in dark, light and black tones. Set `mode=` in its `theme.conf`. It needs SDDM 0.21 or newer, and blur needs Qt 6.5 or newer (older versions get a tinted panel).

```sh
./install.sh --no-deps --sddm
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/kryptonium-saturn
```

If `/etc/sddm.conf` sets `Current=`, it overrides the theme. Edit or remove that line.

## Status

Built on Artix (runit) and now CachyOS, with fish, and Hyprland is the most tested target. If something breaks on Niri or Mango, open an issue with your compositor version.

## Credits and license

MIT. The login theme bundles Inter under the SIL Open Font License (`sddm/kryptonium-saturn/fonts/LICENSE-Inter.txt`). The Saturn photo comes from pixnio.com.
