# Kryptonium

A small Quickshell shell for Wayland that runs the same config on Hyprland, Niri and MangoWC. It ships a bar, dock, launcher, control panel, notifications, wallpaper manager, desktop widgets, a custom lock screen and a settings app, with six UI languages (English, Vietnamese, Chinese, Russian, Spanish, Japanese).

![Overview](assets/overview.jpg)

| | |
|---|---|
| ![Control panel](assets/control.jpg) | ![Desktop pet](assets/pet.jpg) |
| ![Teal wallpaper theme](assets/teal.jpg) | ![Fastfetch widget on a forest wallpaper](assets/forest.jpg) |

## Install

```sh
git clone https://github.com/vbibiv414-hue/Kryptonium-Shell
cd Kryptonium-Shell
./install.sh
qs -c kryptonium
```

On Arch, Artix and derivatives the script installs every dependency with pacman, and falls back to paru or yay for AUR packages. Elsewhere it prints the package list so you can install it yourself. It then copies `kryptonium/` to `~/.config/quickshell/kryptonium` and moves any previous install to a `.bak` folder.

Flags: `-y` skips the prompt, `--dry-run` shows what would happen, `--no-deps` copies files only, `--sddm` also installs the login theme.

`install.sh` prints the autostart line for each compositor when it finishes. You need one of Hyprland, Niri or MangoWC already installed.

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

## Troubleshooting

No sound on MangoWC: without systemd nothing starts PipeWire for you. Add these lines to `~/.config/mango/config.conf`:

```
exec_once=pipewire
exec_once=wireplumber
exec_once=pipewire-pulse
```

Mango uses `exec_once` with an underscore, and `mango -p` checks the syntax. Do not put them in `kryptonium-session.conf`, which the shell rewrites.

## Status

Built on Artix (runit) with fish, and Hyprland is the most tested target. If something breaks on Niri or Mango, open an issue with your compositor version.

## Credits and license

MIT. The login theme bundles Inter under the SIL Open Font License (`sddm/kryptonium-saturn/fonts/LICENSE-Inter.txt`). The Saturn photo comes from pixnio.com.
