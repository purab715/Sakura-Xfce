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
| **Clock** | High-resolution dot-matrix **pixel clock at the top left**: 10×16-pixel digits drawn from smooth strokes (diagonals and curves, no LED-segment look), blinking colon, and bold 7-row pixel text for the weekday, date, month and live temperature, all flush on one left edge |
| **Stats** | Compact pixel-art **CPU / RAM / battery** with pixel numbers and segmented bars, plus year / month progress, **bottom right** on a small frosted card so it stays readable over the mountains. Bars turn pink when CPU/RAM is high or the battery is low |
| **Dock** | [Plank](https://launchpad.net/plank): compact (36px icons), fully transparent background, bounce + zoom on hover, centered at the bottom |
| **Sidebar** | Auto-hiding panel on the **right edge**: nearly clear, with a thin dark outline so it stays visible, and rounded corners. Menu, tray, volume, **battery with percentage (always shown)**, clock, session buttons |
| **Window buttons** | Thin Windows 11 glyphs (menu chevron, minimize, maximize / restore, close) on the right of the title bar, with a round highlight on hover (red for close). Apps that draw their own title bar (Settings, Files, Software…) get the **same icons, larger**, via `sakura.css` |
| **Alt-Tab** | **3D flip switcher**: live window thumbnails fanned out in perspective over a blurred backdrop, cyan outline and title on the selected window. Hold Alt and tap Tab (Shift+Tab / arrows go back), release Alt to switch, Esc cancels, or click a window. Starts on demand and quits when idle, so it uses **no CPU and no RAM** while you're not switching |
| **File icons** | [Win11 icon theme](https://github.com/yeyushengfan258/Win11-icon-theme): Windows-style folders, file types and apps (falls back to Papirus for anything missing) |
| **Terminal** | Xfce Terminal: no menubar or scrollbar, translucent ink-navy background, JetBrains Mono, soft palette, minimal prompt |
| **File manager** | Thunar: no menubar or status bar, sidebar + path buttons |
| **Cursor** | **Sakura-Outline**: an original set of thin rounded outline cursors (arrow, hand, text, resize, move, help, not-allowed, and an animated gradient busy ring), readable on light and dark backgrounds. Want the real *Outlier* pack? See "Cursors" below |
| **Theme** | [Colloid](https://github.com/vinceliuice/Colloid-gtk-theme) light GTK theme (rimless) |

## Install

```bash
git clone https://github.com/purab715/sakura-xfce.git
cd sakura-xfce
./install.sh
```

That's it. The installer asks once for confirmation, installs the packages it needs (sudo), backs up your current settings, applies everything and restarts the panel, dock and widgets. If something looks off, log out and back in once.

Options: `--yes` (no prompt), `--fix-apt` (auto-disable broken apt repos), `--skip-packages`, `--skip-theme`, `--no-prompt` (leave your bash prompt alone), `--no-switcher` (keep xfwm4's Alt-Tab), `--no-cursor` (keep your cursor theme), `--help`.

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

**Stats position, size and card.** The stats live bottom right in `~/.config/conky/sakura/stats.conf` (`alignment`, `gap_x`, `gap_y`). At the top of `stats.lua`, `ZOOM` resizes the whole widget (`0.8` = 20% smaller) and `CARD = false` drops the frosted card for bare pixels (the card is there because dark mountains would swallow navy pixels). After editing, `pkill conky` and start the two widgets again with the commands in `~/.config/autostart/sakura-conky.desktop`.

**Sidebar.** Layout lives in `config/xfce4/xfce4-panel.xml` (edit before installing, or use *Panel Preferences* afterwards); the thin-outline rounded look lives in `config/gtk/sakura.css` (installed into `~/.config/gtk-3.0/gtk.css`).

- Outline strength: the `0.55` in `border: 1px solid rgba(0, 0, 0, 0.55)` (raise it for a bolder outline, `0` for none). Fill: `background-color: rgba(0, 0, 0, 0.05)` is almost clear; use e.g. `rgba(255, 255, 255, 0.25)` for a frosted look or `rgba(244, 167, 185, 0.2)` for a sakura tint
- Corner roundness: `border-radius`
- Always visible instead of auto-hide: `autohide-behavior` → `0`
- Other edge: `position` `p=` → `3` right · `7` left · `11` top · `12` bottom (for top/bottom also set `mode` → `0`; for the left edge flip `border-radius` to `0 22px 22px 0` and `border-right-width` to `border-left-width` in the CSS)

**Window buttons.** Windows order on the right (`|OHMC`: menu chevron, minimize, maximize, close). To drop the chevron: `xfconf-query -c xfwm4 -p /general/button_layout -s "|HMC"`; for macOS order on the left: `"CHM|"`. The title-bar images come from `tools/gen_win11_buttons.py` into `config/xfwm4/buttons/`. They are fully opaque on purpose (xfwm4 draws a pixel or nothing, so soft edges would vanish): the title-bar colour is baked in, and the installer re-bakes them against the real theme. Apps with their own title bar use the SVGs in `config/gtk/titlebuttons/` (from `tools/gen_csd_buttons.py`) through the "window controls" rules in `config/gtk/sakura.css`; change `min-width` / `min-height` there to resize them. Already-open apps pick the change up when restarted.

**Alt-Tab (3D switcher).** `bin/sakura-switcher` is a small Python program (GTK + libwnck + Pillow) that the Alt+Tab shortcut starts on demand; it quits by itself after 45 idle seconds. The installer rebinds Alt+Tab and Alt+Shift+Tab to it (and releases xfwm4's own binding). Tweak the stack in the `Look` class at the top of the script (`dx`, `dy`, `dz` = how the windows fan out, `yaw` = tilt, `dist` = perspective strength, `unit` = size), then `pkill -f "sakura-switcher --daemon"`; it restarts on the next Alt+Tab. Notes:

- It needs the compositor (to be translucent) and takes a live picture of each window; minimized windows show an icon card instead.
- To keep xfwm4's built-in switcher instead, install with `--no-switcher` (it is still styled by the `#xfwm-tabwin` rules in `config/gtk/sakura.css`).
- To hand Alt+Tab back by hand: `xfconf-query -c xfce4-keyboard-shortcuts -p '/commands/custom/<Alt>Tab' -r` and `xfconf-query -c xfce4-keyboard-shortcuts -p '/xfwm4/custom/<Alt>Tab' --create -t string -s cycle_windows_key`, or just run `./uninstall.sh`.

**Cursors.** The installer sets `Sakura-Outline` at size 32 (installed to `~/.icons`, plus the X resources, GTK settings and `~/.icons/default` so every kind of program agrees; log out and back in once so already-open programs pick it up) (change the size in *Settings → Mouse and Touchpad → Theme*). The set is drawn by `tools/gen_cursors.py`; edit a shape there and re-run it to regenerate `config/cursors/Sakura-Outline/`. It's an original design in the spirit of thin outline cursors, not a copy of any pack.

![Sakura-Outline cursors](docs/cursors.png)

To use the real **Outlier** pack (or any Windows `.cur`/`.ani` pack) instead: download and unzip it yourself from vsthemes.org (it isn't redistributable here), then run `tools/import-windows-cursors.sh ~/Downloads/Outlier`. It converts the files with [win2xcur](https://github.com/quantum5/win2xcur) in a private virtualenv, maps the Windows roles to X cursors (using the pack's `.inf` when present), installs the result as `Outlier` and applies it.

**Memory.** The Alt-Tab switcher is a GTK program (~40 MB as soon as it runs), so it is started on demand and exits after 45 idle seconds; the first Alt+Tab after a pause takes a fraction of a second longer. To keep it always loaded, set `SAKURA_SWITCHER_IDLE=0` in the environment of `~/.local/bin/sakura-switcher-trigger`, or edit `IDLE_EXIT_SECONDS` in `bin/sakura-switcher`. Conky (2 small processes, ~10 MB each) and Plank are the other residents.

**Prompt.** Added as a clearly marked block at the end of `~/.bashrc` (between `# >>> sakura-xfce >>>` markers). Delete the block or install with `--no-prompt` to skip it.

## Troubleshooting

- **First, run the diagnostic** and read the `[FAIL]` lines (or paste the output when asking for help): `bash tools/doctor.sh`
- **The cursor didn't change:** the installer sets it for GTK apps, the window manager, the desktop and X11 apps, and restarts xfwm4, so new windows and the title bars switch immediately. **Programs that were already open keep their old cursor** (that is how X11 works), so log out and back in once, or restart those programs. `bash tools/doctor.sh` shows whether the theme, `~/.icons/default`, the X resources and GTK all agree.
- **A window has no minimize / maximize buttons (or only a close button):** re-run `./install.sh` (it rebuilds the window theme and restarts xfwm4). xfwm4 only supports 1-bit transparency in button images, so any translucent or anti-aliased image silently disappears; the buttons shipped here are fully opaque with the title-bar colour baked in, and `doctor.sh` checks that.
- **`apt` says a repository "does not have a Release file" / "is not signed" / "can't be done securely, and is therefore disabled by default"** (typical for abandoned PPAs such as `teejee2008`): the installer detects the offending source files and asks to disable them (renamed to `*.sakura-disabled`). Use `bash install.sh --fix-apt` to do it without asking. Undo with `sudo mv /etc/apt/sources.list.d/<file>.sakura-disabled /etc/apt/sources.list.d/<file>`. If it couldn't identify the repo, run `sudo apt-get update 2>&1 | grep -E "^(E|W):"` to see it and remove it manually; the installer continues either way.
- **Conky shows a solid box or nothing:** make sure the compositor is on (*Settings → Window Manager Tweaks → Compositor*). If it still misbehaves, change `own_window_type = 'desktop'` to `'normal'` in both `.conf` files.
- **Alt+Tab feels slow:** it should only use CPU for a split second per step. If it doesn't, lower the stack's cost by shrinking `unit` in the `Look` class, and check that the compositor is not set to software mode with huge shadows.
- **Alt+Tab does nothing / looks wrong:** run `~/.local/bin/sakura-switcher --daemon` in a terminal and read the error (it needs `python3-gi`, `gir1.2-wnck-3.0`, `python3-pil`; the installer adds them). Make sure the compositor is on. `pkill -f "sakura-switcher --daemon"` restarts it, and `./install.sh --no-switcher` goes back to xfwm4's switcher.
- **A window has no minimize / maximize buttons:** app-drawn title bars get `:minimize,maximize,close` from `/Gtk/DecorationLayout` (set by the installer; apps need a restart). Terminal windows keep their title bar (`MiscBordersDefault=TRUE` in `config/terminal/terminalrc`).
- **The pixel clock doesn't appear:** run `conky -c ~/.config/conky/sakura/clock.conf` in a terminal and read the error. The clock needs the `conky-all` package (the cairo build), not `conky-std`.
- **Dock icons have no zoom / the dock has a dark box:** the compositor must be on (*Window Manager Tweaks → Compositor*). Restart the dock with `pkill plank; plank &`.
- **Sidebar has no outline / isn't rounded:** check that `~/.config/gtk-3.0/gtk.css` contains the `sakura-xfce` block, then restart the panel: `xfce4-panel -r`.
- **No battery in the sidebar:** on desktops without a battery it is hidden on purpose.
- **Weather shows `--°C`:** no internet, or wttr.in is rate limiting you; the last good value is cached.
- **Panel didn't change:** log out and in; the installer swaps `xfce4-panel.xml` while the panel is stopped, which some setups need a fresh login to pick up.
- **Colloid failed to download:** re-run `./install.sh` when online, or pass `--skip-theme` and pick any theme yourself.

## Repo layout

```
install.sh / uninstall.sh      entry points
config/conky/                  clock + stats widgets (.conf + .lua), pixel.lua (shared pixel-art drawing), scale.lua, weather.sh
config/plank/                  Sakura + Sakura-Glass dock themes, dock defaults
config/xfce4/                  panel layout (xfce4-panel.xml), whisker menu
config/xfwm4/buttons/          Windows 11 style window buttons (PNG)
bin/                           sakura-switcher (3D Alt-Tab daemon) + sakura-switcher-trigger (what the shortcut runs)
tools/                         doctor.sh (diagnostic report), gen_win11_buttons.py / gen_csd_buttons.py / gen_cursors.py (regenerate the images), import-windows-cursors.sh
config/cursors/Sakura-Outline/    the cursor theme (Xcursor files + aliases.txt)
config/gtk/                    sakura.css (outlined sidebar, Alt-Tab, app title-bar buttons, terminal padding) + titlebuttons/ (SVG glyphs)
config/terminal/               terminalrc (Xfce Terminal)
fonts/                         Silkscreen (OFL)
wallpapers/                    sakura-sunrise.jpg
```

## Credits & licenses

- Scripts and configs in this repo: **MIT** (see `LICENSE`).
- [Silkscreen](https://github.com/googlefonts/silkscreen): SIL OFL 1.1 (`fonts/OFL.txt`).
- [Colloid GTK theme](https://github.com/vinceliuice/Colloid-gtk-theme) and [WhiteSur GTK theme](https://github.com/vinceliuice/WhiteSur-gtk-theme) (window buttons) by vinceliuice, [Win11 icon theme](https://github.com/yeyushengfan258/Win11-icon-theme) by yeyushengfan258, and [Papirus icons](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme) (fallback): GPL-3.0. They are downloaded at install time, not redistributed here.
- Plank, Conky, Xfce: their respective upstream licenses.
- **Wallpaper:** `wallpapers/sakura-sunrise.jpg`. Add the author/source/license here before publishing, or replace it with an image you have rights to.
- Inspired by the Conky pixel-clock desktop style that's popular in the Linux rice community.

## Contributing

Maintained by [@purab715](https://github.com/purab715). Issues and PRs: <https://github.com/purab715/sakura-xfce/issues>.

Issues and PRs welcome. Run `shellcheck install.sh uninstall.sh config/conky/*.sh` before submitting. CI does it too.
