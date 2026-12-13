<div align="center">

# 🌸 Sakura Xfce

**A clean, calm Xubuntu desktop: watercolor sakura wallpaper, a compact transparent zooming dock, a rounded translucent sidebar on the right and a dot-matrix pixel clock.**

`Xfce 4.16+` · `Xubuntu 22.04 / 24.04` · `Plank` · `Conky` · `Colloid` · `Papirus`

<!-- Add your screenshot here once installed:
<img src="docs/screenshots/desktop.png" width="900" alt="Sakura Xfce desktop">
-->

</div>

## What you get

| Piece | What it does |
|---|---|
| **Wallpaper** | Watercolor sunrise with cherry blossoms (`wallpapers/sakura-sunrise.jpg`) |
| **Clock** | Dot-matrix **pixel clock at the top left**: 7×12-pixel digits on a faint ghost grid, blinking colon, vertical weekday, date, month and live temperature, all drawn in pixel art with cairo |
| **Stats** | CPU / RAM, **battery** (laptops) and year / month progress, bottom right, always visible |
| **Dock** | [Plank](https://launchpad.net/plank): compact (36px icons), fully transparent background, bounce + zoom on hover, centered at the bottom |
| **Sidebar** | Auto-hiding panel on the **right edge**: translucent pinkish tint with rounded corners (no solid overlay). Menu, tray, volume, **battery with percentage (always shown)**, clock, session buttons |
| **Window buttons** | Clean macOS-style traffic lights (close / minimize / maximize) on the left of the title bar, from [WhiteSur](https://github.com/vinceliuice/WhiteSur-gtk-theme) |
| **Terminal** | Xfce Terminal: no menubar or scrollbar, translucent ink-navy background, JetBrains Mono, soft sakura palette, and a minimal pink prompt |
| **File manager** | Thunar: no menubar or status bar, sidebar + path buttons, Colloid pink-light styling |
| **Theme & icons** | [Colloid](https://github.com/vinceliuice/Colloid-gtk-theme) pink-light GTK theme (rimless), [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme) icons with pink folders |

## Install

```bash
git clone https://github.com/<your-username>/sakura-xfce.git
cd sakura-xfce
./install.sh
```

That's it. The installer asks once for confirmation, installs the packages it needs (sudo), backs up your current settings, applies everything and restarts the panel, dock and widgets. If something looks off, log out and back in once.

Options: `--yes` (no prompt), `--fix-apt` (auto-disable broken apt repos), `--skip-packages`, `--skip-theme`, `--no-prompt` (leave your bash prompt alone), `--help`.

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

Icon size and zoom: `icon-size` (default 36) and `zoom-percent` (default 175) under the same dconf path, or `plank --preferences`.

**Sidebar.** Layout lives in `config/xfce4/xfce4-panel.xml` (edit before installing, or use *Panel Preferences* afterwards); the pink translucent rounded look lives in `config/gtk/sakura.css` (installed into `~/.config/gtk-3.0/gtk.css`).

- Tint strength: the `0.20` in `background-color: rgba(244, 167, 185, 0.20)` (0 = fully clear)
- Corner roundness: `border-radius`
- Always visible instead of auto-hide: `autohide-behavior` → `0`
- Other edge: `position` `p=` → `3` right · `7` left · `11` top · `12` bottom (for top/bottom also set `mode` → `0`; for the left edge flip `border-radius` to `0 22px 22px 0` and `border-right-width` to `border-left-width` in the CSS)

**Window buttons.** On the left by default. To move them to the right: `xfconf-query -c xfwm4 -p /general/button_layout -s "|HMC"`.

**Prompt.** Added as a clearly marked block at the end of `~/.bashrc` (between `# >>> sakura-xfce >>>` markers). Delete the block or install with `--no-prompt` to skip it.

## Troubleshooting

- **`apt` says a repository "does not have a Release file" / "is not signed" / "can't be done securely, and is therefore disabled by default"** (typical for abandoned PPAs such as `teejee2008`): the installer detects the offending source files and asks to disable them (renamed to `*.sakura-disabled`). Use `bash install.sh --fix-apt` to do it without asking. Undo with `sudo mv /etc/apt/sources.list.d/<file>.sakura-disabled /etc/apt/sources.list.d/<file>`. If it couldn't identify the repo, run `sudo apt-get update 2>&1 | grep -E "^(E|W):"` to see it and remove it manually; the installer continues either way.
- **Conky shows a solid box or nothing:** make sure the compositor is on (*Settings → Window Manager Tweaks → Compositor*). If it still misbehaves, change `own_window_type = 'desktop'` to `'normal'` in both `.conf` files.
- **The pixel clock doesn't appear:** run `conky -c ~/.config/conky/sakura/clock.conf` in a terminal and read the error. The clock needs the `conky-all` package (the cairo build), not `conky-std`.
- **Dock icons have no zoom / the dock has a dark box:** the compositor must be on (*Window Manager Tweaks → Compositor*). Restart the dock with `pkill plank; plank &`.
- **Sidebar isn't pink / rounded:** check that `~/.config/gtk-3.0/gtk.css` contains the `sakura-xfce` block, then restart the panel: `xfce4-panel -r`.
- **No battery in the sidebar:** on desktops without a battery it is hidden on purpose.
- **Weather shows `--°C`:** no internet, or wttr.in is rate limiting you; the last good value is cached.
- **Panel didn't change:** log out and in; the installer swaps `xfce4-panel.xml` while the panel is stopped, which some setups need a fresh login to pick up.
- **Colloid failed to download:** re-run `./install.sh` when online, or pass `--skip-theme` and pick any theme yourself.

## Repo layout

```
install.sh / uninstall.sh      entry points
config/conky/                  clock.conf + clock.lua (dot-matrix clock), stats.conf, scale.lua, weather.sh, progress.sh
config/plank/                  Sakura + Sakura-Glass dock themes, dock defaults
config/xfce4/                  panel layout (xfce4-panel.xml), whisker menu
config/gtk/                    sakura.css (rounded translucent sidebar, terminal padding)
config/terminal/               terminalrc (Xfce Terminal)
fonts/                         Silkscreen (OFL)
wallpapers/                    sakura-sunrise.jpg
```

## Credits & licenses

- Scripts and configs in this repo: **MIT** (see `LICENSE`).
- [Silkscreen](https://github.com/googlefonts/silkscreen): SIL OFL 1.1 (`fonts/OFL.txt`).
- [Colloid GTK theme](https://github.com/vinceliuice/Colloid-gtk-theme) and [WhiteSur GTK theme](https://github.com/vinceliuice/WhiteSur-gtk-theme) (window buttons) by vinceliuice, and [Papirus icons](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme): GPL-3.0. They are downloaded at install time, not redistributed here.
- Plank, Conky, Xfce: their respective upstream licenses.
- **Wallpaper:** `wallpapers/sakura-sunrise.jpg`. Add the author/source/license here before publishing, or replace it with an image you have rights to.
- Inspired by the Conky pixel-clock desktop style that's popular in the Linux rice community.

## Contributing

Issues and PRs welcome. Run `shellcheck install.sh uninstall.sh config/conky/*.sh` before submitting. CI does it too.
