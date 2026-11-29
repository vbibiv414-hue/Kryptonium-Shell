# Kryptonium

A minimal, lightweight [Quickshell](https://quickshell.org) shell for Wayland. One config, three compositors: **Hyprland**, **Niri** and **MangoWC**.

Bar, dock, app launcher, control panel, notifications, OSD, wallpaper manager, desktop widgets, custom lock screen and a settings app. The UI is translated into English, Vietnamese, Chinese, Russian, Spanish and Japanese.

## Install

```sh
git clone https://github.com/<you>/kryptonium
cd kryptonium
./install.sh
qs -c kryptonium
```

`install.sh` copies `kryptonium/` to `~/.config/quickshell/kryptonium`. Add `--sddm` to also install the login theme.

To autostart, run `qs -c kryptonium` from your compositor config.

## Requirements

- Quickshell with the Wayland, Pam and Io modules, Qt 6.5 or newer
- python3
- A compositor: Hyprland, Niri or MangoWC

Optional, each enables one feature: `grim` and `slurp` (screenshots, lock blur), `wf-recorder` (recording), `wl-clipboard`, `brightnessctl`, `pactl`, `nmcli`, `powerprofilesctl`, `playerctl`-compatible MPRIS players, `cava` (visualizer), `fastfetch`, `matugen` (wallpaper colors), `wlr-randr` (monitor modes on Niri and Mango), `wlopm` (screen off on Mango), `kitty`.

## Compositor notes

| | Hyprland | Niri | MangoWC |
|---|---|---|---|
| Workspaces and previews | yes | yes | yes |
| Cursor theme sync | yes | yes | yes |
| Effects (blur, shadows, radius) | yes | border and radius | only on builds with scenefx |
| Desktop pet follows the pointer | yes | no pointer IPC, wanders | yes |

Mango effects are probed with `mango -p` and unsupported keys are removed, so builds without scenefx never show config errors.

## Lock screen

Enable the custom lock screen in Settings. It supports several layouts, drag-and-drop widgets, password indicators (dots, stars, bars, shapes), typing effects and wrong-password effects.

## SDDM theme

`sddm/kryptonium-saturn` is a Qt 6 login theme with a parallax Saturn background, glass panels, and dark, light and black tones. Set `mode=` in its `theme.conf`.

```sh
sudo ./sddm/install.sh
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/kryptonium-saturn
```

Needs SDDM 0.21 or newer. Glass blur needs Qt 6.5 or newer and falls back to a tinted panel otherwise. If `/etc/sddm.conf` sets `Current=`, it overrides the theme, so edit that line.

## Status

Developed on Artix Linux (runit) with fish. Hyprland is the most exercised target; Niri and Mango support is newer, so please open an issue with your compositor version if something is off.

## License

MIT. The login theme bundles the Inter font under the SIL Open Font License (see `sddm/kryptonium-saturn/fonts/LICENSE-Inter.txt`). The Saturn photo is from pixnio.com.
