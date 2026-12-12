<div align="center">

# 🌸 Sakura Xfce

**A clean, calm Xubuntu desktop: watercolor sakura wallpaper, a transparent zooming dock, an auto-hiding sidebar and a pixel-art conky clock.**

`Xfce 4.16+` · `Xubuntu 22.04 / 24.04` · `Plank` · `Conky` · `Colloid` · `Papirus`

<!-- Add your screenshot here once installed:
<img src="docs/screenshots/desktop.png" width="900" alt="Sakura Xfce desktop">
-->

</div>

## What you get

| Piece | What it does |
|---|---|
| **Wallpaper** | Watercolor sunrise with cherry blossoms (`wallpapers/sakura-sunrise.jpg`) |
| **Dock** | [Plank](https://launchpad.net/plank): fully transparent background, bounce + macOS-style zoom on hover, centered at the bottom |
| **Panel** | The old top bar becomes a **transparent, auto-hiding sidebar on the left**. Push the mouse to the left edge to reveal it |
| **Clock** | [Conky](https://github.com/brndnmtthws/conky) pixel clock (Silkscreen font) at the **right**: time, vertical weekday, date, live temperature |
| **Stats** | CPU / RAM and year / month progress, bottom right |
| **Theme** | [Colloid](https://github.com/vinceliuice/Colloid-gtk-theme) pink-light GTK + window theme, rimless |
| **Icons** | [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme) with pink folders |

## Install

```bash
git clone https://github.com/<your-username>/sakura-xfce.git
cd sakura-xfce
./install.sh
```

That's it. The installer asks once for confirmation, installs the packages it needs (sudo), backs up your current settings, applies everything and restarts the panel, dock and widgets. If something looks off, log out and back in once.

Options: `--yes` (no prompt), `--fix-apt` (auto-disable broken apt repos), `--skip-packages`, `--skip-theme`, `--help`.

> Got *"permission denied"*? Run it as `bash install.sh`, or `chmod +x install.sh uninstall.sh` first (extracting from some zips / drives drops the executable bit).

**Requirements:** Xubuntu (or any Debian/Ubuntu-based Xfce session) with the compositor available. Run it from a terminal *inside* the Xfce session, not over SSH or a TTY.

## Uninstall

```bash
./uninstall.sh
```

Restores the backup that `install.sh` made (`~/.local/share/sakura-xfce/backup/`) and removes the Sakura files.

## Customize

**Clock size / screen resolution.** Everything is designed for 1920px width and auto-scales from the primary monitor. Force a value with:

```bash
# in ~/.config/conky/sakura/ -- test quickly
SAKURA_SCALE=1.5 conky -c ~/.config/conky/sakura/clock.conf
```

To make it permanent, edit the first lines of `~/.config/conky/sakura/scale.lua`. Position, colors and font sizes live at the top of `clock.conf` and `stats.conf`.

**Weather.** Defaults to your IP location in °C via [wttr.in](https://wttr.in). Edit `~/.config/conky/sakura/weather.conf`:

```bash
LOCATION="Kathmandu"
UNITS="m"      # m = Celsius, u = Fahrenheit
```

**Dock look.** Two themes ship: `Sakura` (invisible background) and `Sakura-Glass` (faint frosted pill). Switch with:

```bash
dconf write /net/launchpad/plank/docks/dock1/theme "'Sakura-Glass'"
```

Zoom strength and icon size: `zoom-percent` and `icon-size` in the same dconf path (or `plank --preferences`).

**Panel.** Edit `config/xfce4/xfce4-panel.xml` before installing, or use *Panel Preferences* afterwards:

- Always visible instead of auto-hide: `autohide-behavior` → `0`
- A faint background: last value of `background-rgba` (alpha) → e.g. `0.3`
- Other edge: `position` `p=` → `5` left · `1` right · `11` top · `12` bottom (for top/bottom also set `mode` → `0`)

## Troubleshooting

- **`apt` says a repository "does not have a Release file" / "is not signed" / "can't be done securely, and is therefore disabled by default"** (typical for abandoned PPAs such as `teejee2008`): the installer detects the offending source files and asks to disable them (renamed to `*.sakura-disabled`). Use `bash install.sh --fix-apt` to do it without asking. Undo with `sudo mv /etc/apt/sources.list.d/<file>.sakura-disabled /etc/apt/sources.list.d/<file>`. If it couldn't identify the repo, run `sudo apt-get update 2>&1 | grep -E "^(E|W):"` to see it and remove it manually; the installer continues either way.
- **Conky shows a solid box or nothing:** make sure the compositor is on (*Settings → Window Manager Tweaks → Compositor*). If it still misbehaves, change `own_window_type = 'desktop'` to `'normal'` in both `.conf` files.
- **Dock icons have no zoom:** zoom needs the compositor too.
- **Weather shows `--°C`:** no internet, or wttr.in is rate limiting you; the last good value is cached.
- **Panel didn't change:** log out and in; the installer swaps `xfce4-panel.xml` while the panel is stopped, which some setups need a fresh login to pick up.
- **Colloid failed to download:** re-run `./install.sh` when online, or pass `--skip-theme` and pick any theme yourself.

## Repo layout

```
install.sh / uninstall.sh      entry points
config/conky/                  clock.conf, stats.conf, scale.lua, weather.sh, progress.sh
config/plank/                  Sakura + Sakura-Glass dock themes, dock defaults
config/xfce4/                  panel layout (xfce4-panel.xml), whisker menu
fonts/                         Silkscreen (OFL)
wallpapers/                    sakura-sunrise.jpg
```

## Credits & licenses

- Scripts and configs in this repo: **MIT** (see `LICENSE`).
- [Silkscreen](https://github.com/googlefonts/silkscreen): SIL OFL 1.1 (`fonts/OFL.txt`).
- [Colloid GTK theme](https://github.com/vinceliuice/Colloid-gtk-theme) by vinceliuice and [Papirus icons](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme): GPL-3.0. They are downloaded at install time, not redistributed here.
- Plank, Conky, Xfce: their respective upstream licenses.
- **Wallpaper:** `wallpapers/sakura-sunrise.jpg`. Add the author/source/license here before publishing, or replace it with an image you have rights to.
- Inspired by the Conky pixel-clock desktop style that's popular in the Linux rice community.

## Contributing

Issues and PRs welcome. Run `shellcheck install.sh uninstall.sh config/conky/*.sh` before submitting. CI does it too.