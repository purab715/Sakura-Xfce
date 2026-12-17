#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────────────
#  Sakura Xfce — installer
#  Turns a stock Xubuntu / Xfce session into the Sakura desktop:
#    • sakura-sunrise wallpaper
#    • Colloid (pink, light) GTK + window theme, Papirus icons
#    • Plank dock: fully transparent, macOS-style zoom
#    • Xfce panel: transparent, auto-hiding sidebar on the left
#    • Conky: pixel clock / date / weather (top right) + system stats (bottom right)
#
#  Usage:  bash install.sh [--yes] [--fix-apt] [--skip-packages] [--skip-theme] [--help]
#    --yes            don't ask for confirmation
#    --fix-apt        auto-disable broken/unsigned apt repos that block `apt-get update`
#    --skip-packages  don't run apt at all
#    --skip-theme     keep your current GTK/icon/window theme
#    --no-prompt      don't touch your bash prompt (~/.bashrc)
#    --no-switcher    keep xfwm4's built-in Alt-Tab (skip the 3D switcher)
#    --no-cursor      keep your current mouse cursor theme
#    --force-themes   rebuild Colloid / WhiteSur / Win11 even if already installed
# ──────────────────────────────────────────────────────────────────────────────
set -Eeuo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE_DIR="$HOME/.local/share/sakura-xfce"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
XFCONF_DIR="$CONFIG_DIR/xfce4/xfconf/xfce-perchannel-xml"
CONKY_DIR="$CONFIG_DIR/conky/sakura"
PLANK_CFG="$CONFIG_DIR/plank/dock1"
AUTOSTART="$CONFIG_DIR/autostart"
WALL_DIR="$HOME/.local/share/backgrounds/sakura-xfce"
FONT_DIR="$HOME/.local/share/fonts/sakura-xfce"
PLANK_THEMES="$HOME/.local/share/plank/themes"

ASSUME_YES=0; SKIP_PKGS=0; SKIP_THEME=0; FIX_APT=0; NO_PROMPT=0; NO_SWITCHER=0; NO_CURSOR=0; FORCE_THEMES=0
APT_SOURCES_DIR="${APT_SOURCES_DIR:-/etc/apt/sources.list.d}"

c_pink=$'\e[38;5;211m'; c_dim=$'\e[2m'; c_red=$'\e[31m'; c_off=$'\e[0m'
trap 'printf "\n\033[31m✗  Installer stopped at line %s while running: %s\033[0m\n   Nothing is half-applied that ./uninstall.sh cannot undo. Send this message when asking for help.\n" "$LINENO" "$BASH_COMMAND" >&2' ERR

log()  { printf '%s🌸 %s%s\n' "$c_pink" "$*" "$c_off"; }
info() { printf '%s   %s%s\n' "$c_dim" "$*" "$c_off"; }
warn() { printf '%s⚠  %s%s\n' "$c_red" "$*" "$c_off" >&2; }
die()  { printf '%s✗  %s%s\n' "$c_red" "$*" "$c_off" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

# Set KEY=VALUE inside [SECTION] of an ini file (created if needed):  ini_set FILE SECTION KEY VALUE
ini_set() {
  local f="$1" sec="$2" key="$3" val="$4" hdr
  hdr="^\\[${sec}\\]"
  mkdir -p "$(dirname "$f")"; touch "$f"
  if ! grep -q "$hdr" "$f"; then
    printf '\n[%s]\n%s=%s\n' "$sec" "$key" "$val" >> "$f"
  elif sed -n "/${hdr}/,/^\\[/p" "$f" | grep -q "^${key}[[:space:]]*="; then
    sed -i "/${hdr}/,/^\\[/ s|^${key}[[:space:]]*=.*|${key}=${val}|" "$f"
  else
    sed -i "/${hdr}/a ${key}=${val}" "$f"
  fi
}

# Idempotently (re)write a marked block at the end of a file:  write_block FILE BEGIN END < body
write_block() {
  local f="$1" b="$2" e="$3" body tmp
  body="$(cat)"
  mkdir -p "$(dirname "$f")"; touch "$f"
  tmp="$(mktemp)"
  awk -v b="$b" -v e="$e" '$0==b{skip=1} !skip{print} $0==e{skip=0}' "$f" > "$tmp" && cat "$tmp" > "$f"
  rm -f "$tmp"
  { printf '\n%s\n' "$b"; printf '%s\n' "$body"; printf '%s\n' "$e"; } >> "$f"
}

usage() { sed -n '2,25p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,2\}//'; exit 0; }

for arg in "$@"; do
  case "$arg" in
    -y|--yes)         ASSUME_YES=1 ;;
    --fix-apt)        FIX_APT=1 ;;
    --skip-packages)  SKIP_PKGS=1 ;;
    --skip-theme)     SKIP_THEME=1 ;;
    --no-prompt)      NO_PROMPT=1 ;;
    --no-switcher)    NO_SWITCHER=1 ;;
    --no-cursor)      NO_CURSOR=1 ;;
    --force-themes)   FORCE_THEMES=1 ;;
    -h|--help)        usage ;;
    *) die "Unknown option: $arg (try --help)" ;;
  esac
done

# Some systems carry abandoned third-party repos (e.g. old PPAs) that are unsigned or have no
# Release file for the current Ubuntu version. apt then says "...can't be done securely, and is
# therefore disabled by default" and `apt-get update` exits non-zero. This finds the source files
# responsible and (with consent, or --fix-apt) renames them to *.sakura-disabled.
apt_update_with_repair() {
  local log; log="$(mktemp)"
  if sudo apt-get update 2>&1 | tee "$log"; then rm -f "$log"; return 0; fi

  local -a urls=() files=()
  mapfile -t urls < <(grep -E "does not have a Release file|is not signed|no longer has a Release file|GPG error" "$log" \
                        | grep -oE 'https?://[^ ]+' | sed -E 's#^https?://##; s#/$##' | sort -u)
  rm -f "$log"

  local u f
  for u in "${urls[@]}"; do
    case "$u" in *archive.ubuntu.com*|*security.ubuntu.com*|*ports.ubuntu.com*) continue ;; esac  # never touch official mirrors
    while IFS= read -r f; do
      case "$f" in *.list|*.sources) files+=("$f") ;; esac
    done < <(grep -rlF -- "$u" "$APT_SOURCES_DIR" 2>/dev/null || true)
  done
  mapfile -t files < <(printf '%s\n' "${files[@]}" | sort -u | sed '/^$/d')

  if [ "${#files[@]}" -eq 0 ]; then
    warn "apt-get update reported errors, but I couldn't identify a broken repo file. Continuing with existing package lists."
    return 0
  fi

  warn "These apt sources are broken (unsigned / no Release file) and block 'apt-get update':"
  printf '     %s\n' "${files[@]}" >&2
  local do_fix=0
  if [ "$FIX_APT" -eq 1 ]; then do_fix=1
  elif [ "$ASSUME_YES" -eq 0 ]; then
    read -r -p "   Disable them now? (renamed to *.sakura-disabled, easy to undo) [y/N] " ans
    [[ "$ans" =~ ^[Yy]$ ]] && do_fix=1
  fi

  if [ "$do_fix" -eq 1 ]; then
    mkdir -p "$STATE_DIR"
    for f in "${files[@]}"; do
      sudo mv -- "$f" "$f.sakura-disabled" && echo "$f" >> "$STATE_DIR/disabled-apt-sources"
      info "disabled $f   (undo: sudo mv '$f.sakura-disabled' '$f')"
    done
    sudo apt-get update || warn "apt-get update still reports errors; continuing."
  else
    warn "Leaving them alone. Re-run with --fix-apt to disable them automatically. Continuing anyway."
  fi
}

# ── 0. sanity checks ──────────────────────────────────────────────────────────
[ "$(id -u)" -ne 0 ] || die "Run as your normal user, not root (sudo is requested only when needed)."
[ -n "${DISPLAY:-}" ] || die "No graphical session found. Run this from a terminal inside your Xfce desktop."
have apt-get || die "This installer targets Debian/Ubuntu based systems (apt)."
case "${XDG_CURRENT_DESKTOP:-}" in
  *XFCE*|*Xfce*) ;;
  *) warn "XDG_CURRENT_DESKTOP is '${XDG_CURRENT_DESKTOP:-unset}', not XFCE. Continuing anyway." ;;
esac

if [ "$ASSUME_YES" -eq 0 ]; then
  echo
  echo "This will restyle your Xfce desktop (panel, dock, theme, wallpaper, conky)."
  echo "Your current settings are backed up first, and ./uninstall.sh restores them."
  read -r -p "Continue? [y/N] " ans
  [[ "$ans" =~ ^[Yy]$ ]] || die "Aborted."
fi

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

# ── 1. packages ───────────────────────────────────────────────────────────────
if [ "$SKIP_PKGS" -eq 0 ]; then
  log "Installing packages (sudo required)"
  PKGS=(plank conky-all papirus-icon-theme
        xfce4-whiskermenu-plugin xfce4-pulseaudio-plugin xfce4-power-manager-plugins xfce4-notifyd
        git curl fontconfig dconf-cli x11-xserver-utils
        sassc libglib2.0-dev-bin gtk2-engines-murrine gnome-themes-extra
        python3-gi python3-gi-cairo python3-cairo python3-pil gir1.2-gtk-3.0 gir1.2-wnck-3.0 librsvg2-common xdotool)
  apt_update_with_repair
  sudo apt-get install -y "${PKGS[@]}" \
    || die "Package install failed. Fix the apt error above (see README → Troubleshooting) or install the packages manually and re-run with --skip-packages."
  for pkg in fonts-jetbrains-mono breeze-icon-theme; do   # optional extras, one by one so a missing one can't block the others
    sudo apt-get install -y "$pkg" >/dev/null 2>&1 || info "$pkg not available (optional); using system fallbacks"
  done
else
  info "Skipping package installation (--skip-packages)"
fi
for bin in plank conky xfconf-query dconf curl; do
  have "$bin" || die "Missing required command: $bin (re-run without --skip-packages)"
done

# ── 2. backup ─────────────────────────────────────────────────────────────────
# The FIRST snapshot is kept as "original" and re-running the installer never replaces it, so
# ./uninstall.sh always returns you to how things were before Sakura Xfce.
BACKUP_ROOT="$STATE_DIR/backup"
BACKUP="$BACKUP_ROOT/original"
mkdir -p "$BACKUP_ROOT"
if [ -d "$BACKUP" ]; then
  info "Keeping your original backup ($BACKUP)"
else
  oldest=""
  for d in "$BACKUP_ROOT"/[0-9]*-[0-9]*; do     # timestamped snapshots from older installer versions (oldest first)
    [ -d "$d" ] && { oldest="$(basename "$d")"; break; }
  done
  if [ -n "$oldest" ]; then          # an earlier installer version: its oldest snapshot is the closest to your original
    log "Keeping your earliest backup as the original"
    mv "$BACKUP_ROOT/$oldest" "$BACKUP"
  else
    log "Backing up your current configuration"
    mkdir -p "$BACKUP"
    [ -d "$XFCONF_DIR" ]                && cp -a "$XFCONF_DIR" "$BACKUP/xfconf"
    [ -d "$CONFIG_DIR/plank" ]          && cp -a "$CONFIG_DIR/plank" "$BACKUP/plank"
    [ -d "$CONFIG_DIR/conky" ]          && cp -a "$CONFIG_DIR/conky" "$BACKUP/conky"
    [ -d "$CONFIG_DIR/xfce4/panel" ]    && cp -a "$CONFIG_DIR/xfce4/panel" "$BACKUP/panel"
    [ -d "$CONFIG_DIR/xfce4/terminal" ] && cp -a "$CONFIG_DIR/xfce4/terminal" "$BACKUP/terminal"
    [ -f "$CONFIG_DIR/gtk-3.0/gtk.css" ] && cp -a "$CONFIG_DIR/gtk-3.0/gtk.css" "$BACKUP/gtk.css"
    [ -f "$HOME/.bashrc" ]              && cp -a "$HOME/.bashrc" "$BACKUP/bashrc"
    [ -f "$CONFIG_DIR/gtk-3.0/settings.ini" ] && cp -a "$CONFIG_DIR/gtk-3.0/settings.ini" "$BACKUP/gtk3-settings.ini"
    [ -f "$HOME/.icons/default/index.theme" ] && cp -a "$HOME/.icons/default/index.theme" "$BACKUP/icons-default-index.theme"
    dconf dump /net/launchpad/plank/ > "$BACKUP/plank.dconf" 2>/dev/null || true
    info "Backup saved to $BACKUP"
  fi
fi
echo "$BACKUP" > "$STATE_DIR/last-backup"

# ── 3. fonts + wallpaper ──────────────────────────────────────────────────────
log "Installing pixel font and wallpaper"
mkdir -p "$FONT_DIR" "$WALL_DIR"
cp -f "$REPO_DIR"/fonts/*.ttf "$REPO_DIR"/fonts/OFL.txt "$FONT_DIR/"
fc-cache -f "$FONT_DIR" >/dev/null 2>&1 || true
WALLPAPER="$WALL_DIR/sakura-sunrise.jpg"
cp -f "$REPO_DIR/wallpapers/sakura-sunrise.jpg" "$WALLPAPER"

# ── 4. GTK / window theme + icons ─────────────────────────────────────────────
GTK_THEME="Adwaita"; ICON_THEME="Papirus"; WM_THEME=""
ICON_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
if [ "$SKIP_THEME" -eq 0 ]; then
  mkdir -p "$HOME/.themes" "$ICON_DIR"

  log "Installing Colloid GTK theme (light, neutral)"
  if [ "$FORCE_THEMES" -eq 0 ] && [ -d "$HOME/.themes/Colloid-Light/gtk-3.0" ]; then
    info "Colloid-Light is already installed (use --force-themes to rebuild)"
  elif git clone --depth=1 https://github.com/vinceliuice/Colloid-gtk-theme "$TMP/colloid" >/dev/null 2>&1; then
    ( cd "$TMP/colloid" \
      && { ./install.sh -d "$HOME/.themes" -c light --tweaks rimless >/dev/null 2>&1 \
           || ./install.sh -d "$HOME/.themes" -c light >/dev/null 2>&1; } ) \
      || warn "Colloid install script failed"
  else
    warn "Could not download Colloid-gtk-theme (offline?)"
  fi
  if [ -d "$HOME/.themes/Colloid-Light/gtk-3.0" ]; then
    GTK_THEME="Colloid-Light"
  else
    warn "Falling back to Adwaita GTK theme"
  fi

  # Window frame comes from WhiteSur; the buttons are replaced with Windows-11-style circular ones
  log "Building the window theme (Windows 11 style circular buttons)"
  if [ "$FORCE_THEMES" -eq 0 ] && [ -d "$HOME/.themes/WhiteSur-Light/xfwm4" ]; then
    info "WhiteSur-Light is already installed (use --force-themes to rebuild)"
  elif git clone --depth=1 https://github.com/vinceliuice/WhiteSur-gtk-theme "$TMP/whitesur" >/dev/null 2>&1; then
    ( cd "$TMP/whitesur" && ./install.sh -d "$HOME/.themes" -c light -o normal >/dev/null 2>&1 ) \
      || warn "WhiteSur install script failed"
  else
    warn "Could not download WhiteSur-gtk-theme (offline?)"
  fi
  if [ -d "$HOME/.themes/WhiteSur-Light/xfwm4" ]; then
    rm -rf "$HOME/.themes/Sakura-Win11"
    mkdir -p "$HOME/.themes/Sakura-Win11/xfwm4"
    cp -a "$HOME/.themes/WhiteSur-Light/xfwm4/." "$HOME/.themes/Sakura-Win11/xfwm4/"
    cp -f "$REPO_DIR"/config/xfwm4/buttons/*.png "$HOME/.themes/Sakura-Win11/xfwm4/"
    # xfwm4 only supports 1-bit transparency in button images, so they are opaque with the title bar colour
    # baked in. Re-bake them against this theme's real title bar (falls back to the shipped pre-rendered files).
    python3 "$REPO_DIR/tools/gen_win11_buttons.py" "$HOME/.themes/Sakura-Win11/xfwm4" \
        --bg-from "$HOME/.themes/Sakura-Win11/xfwm4" >/dev/null 2>&1 \
      || info "using the pre-rendered window buttons"
    # darker title text, a little air between the round buttons
    sed -i -e 's/^active_text_color=.*/active_text_color=#2b2b2b/' \
           -e 's/^inactive_text_color=.*/inactive_text_color=#8c8c8c/' \
           -e 's/^button_spacing=.*/button_spacing=2/' "$HOME/.themes/Sakura-Win11/xfwm4/themerc"
    WM_THEME="Sakura-Win11"
  elif [ -d "$HOME/.themes/$GTK_THEME/xfwm4" ]; then
    warn "Using the $GTK_THEME window frame (no circular Windows 11 buttons)"
    WM_THEME="$GTK_THEME"
  fi

  log "Installing Windows 11 icons (files, folders, apps)"
  if [ "$FORCE_THEMES" -eq 0 ] && [ -d "$ICON_DIR/Win11" ]; then
    info "Win11 icons are already installed (use --force-themes to rebuild)"
  elif git clone --depth=1 https://github.com/yeyushengfan258/Win11-icon-theme "$TMP/win11" >/dev/null 2>&1; then
    ( cd "$TMP/win11" && ./install.sh -d "$ICON_DIR" -t default >/dev/null 2>&1 ) \
      || warn "Win11 icon install script failed"
  else
    warn "Could not download Win11-icon-theme (offline?)"
  fi
  if [ -d "$ICON_DIR/Win11" ]; then
    ICON_THEME="Win11"
    # fall back to Papirus for any app icon Win11 doesn't ship
    fallback="Papirus"; [ -d /usr/share/icons/Papirus-Light ] && fallback="Papirus-Light"
    sed -i "s/^Inherits=.*/Inherits=hicolor,breeze,$fallback/" "$ICON_DIR/Win11/index.theme" || true
    gtk-update-icon-cache -q -f -t "$ICON_DIR/Win11" >/dev/null 2>&1 || true
  else
    warn "Falling back to Papirus icons"
    [ -d /usr/share/icons/Papirus-Light ] && ICON_THEME="Papirus-Light"
  fi
else
  info "Skipping GTK/icon/window theme (--skip-theme)"
  ICON_THEME="$(xfconf-query -c xsettings -p /Net/IconThemeName 2>/dev/null || echo Papirus)"
  GTK_THEME="$(xfconf-query -c xsettings -p /Net/ThemeName 2>/dev/null || echo Adwaita)"
fi
info "GTK theme: $GTK_THEME   Window buttons: ${WM_THEME:-unchanged}   Icons: $ICON_THEME"

# ── 4b. cursor theme ──────────────────────────────────────────────────────────
# Cursors are read from several places: GTK apps follow the GTK settings, but the window manager, the
# desktop and non-GTK apps use X resources and ~/.icons. So every one of them is set below.
CURSOR_THEME=""
if [ "$NO_CURSOR" -eq 0 ]; then
  log "Installing the Sakura-Outline cursor theme"
  CUR_SRC="$REPO_DIR/config/cursors/Sakura-Outline"
  CUR_DST="$HOME/.icons/Sakura-Outline"             # the classic path every toolkit searches
  rm -rf "$CUR_DST" "$ICON_DIR/Sakura-Outline"      # (an older version of this installer used ~/.local/share/icons)
  mkdir -p "$CUR_DST/cursors"
  cp -f "$CUR_SRC"/cursors/* "$CUR_DST/cursors/"
  cp -f "$CUR_SRC/index.theme" "$CUR_DST/"
  while read -r alias target; do                    # alias -> canonical cursor (default, pointer, wait, ...)
    [ -n "$alias" ] && ln -sf "$target" "$CUR_DST/cursors/$alias"
  done < "$CUR_SRC/aliases.txt"
  mkdir -p "$HOME/.icons/default"                   # the "default" theme X11 apps fall back to
  printf '[Icon Theme]\nName=Default\nInherits=Sakura-Outline\n' > "$HOME/.icons/default/index.theme"
  write_block "$HOME/.Xresources" "! >>> sakura-xfce >>>" "! <<< sakura-xfce <<<" <<'XRES'
Xcursor.theme: Sakura-Outline
Xcursor.size: 32
XRES
  CURSOR_THEME="Sakura-Outline"
else
  info "Keeping your current cursor theme (--no-cursor)"
fi

# ── 5. conky ──────────────────────────────────────────────────────────────────
log "Installing conky widgets"
mkdir -p "$CONKY_DIR" "$AUTOSTART"
cp -f "$REPO_DIR"/config/conky/{clock.conf,clock.lua,stats.conf,stats.lua,pixel.lua,scale.lua,weather.sh} "$CONKY_DIR/"
chmod +x "$CONKY_DIR"/weather.sh
[ -f "$CONKY_DIR/weather.conf" ] || cp "$REPO_DIR/config/conky/weather.conf.example" "$CONKY_DIR/weather.conf"

cat > "$AUTOSTART/sakura-conky.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=Sakura Conky
Comment=Pixel clock and stats widgets
Exec=sh -c "sleep 5; conky -c $CONKY_DIR/clock.conf & conky -c $CONKY_DIR/stats.conf"
X-GNOME-Autostart-enabled=true
DESK

# ── 6. plank dock ─────────────────────────────────────────────────────────────
log "Configuring Plank dock"
mkdir -p "$PLANK_THEMES" "$PLANK_CFG/launchers"
cp -rf "$REPO_DIR"/config/plank/Sakura "$REPO_DIR"/config/plank/Sakura-Glass "$PLANK_THEMES/"

find_desktop() {   # find_desktop file1.desktop file2.desktop ... -> prints first existing path
  local n d
  for n in "$@"; do
    for d in /usr/share/applications /var/lib/snapd/desktop/applications \
             /var/lib/flatpak/exports/share/applications "$HOME/.local/share/applications"; do
      [ -f "$d/$n" ] && { printf '%s' "$d/$n"; return 0; }
    done
  done
  return 1
}

rm -f "$PLANK_CFG"/launchers/*.dockitem
items=(); i=0
add_launcher() {   # add_launcher <label> <desktop files...>
  local label="$1"; shift
  local path; path="$(find_desktop "$@")" || return 0
  i=$((i + 1)); local name; name="$(printf '%02d-%s.dockitem' "$i" "$label")"
  printf '[PlankDockItemPreferences]\nLauncher=file://%s\n' "$path" > "$PLANK_CFG/launchers/$name"
  items+=("'$name'")
}
add_launcher files     thunar.desktop
add_launcher firefox   firefox.desktop firefox_firefox.desktop org.mozilla.firefox.desktop
add_launcher terminal  xfce4-terminal.desktop
add_launcher editor    org.xfce.mousepad.desktop mousepad.desktop
add_launcher software  org.gnome.Software.desktop snap-store_snap-store.desktop
add_launcher settings  xfce-settings-manager.desktop

{ cat "$REPO_DIR/config/plank/dock.dconf"
  printf "dock-items=[%s]\n" "$(IFS=,; echo "${items[*]}")"; } | dconf load /net/launchpad/plank/docks/dock1/

cat > "$AUTOSTART/plank.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=Plank
Comment=Sakura dock
Exec=plank
X-GNOME-Autostart-enabled=true
DESK

# ── 7. xfce panel (rounded translucent sidebar, right edge, auto-hide) ──────────────────────────────
log "Applying Xfce panel layout"
xfce4-panel --quit >/dev/null 2>&1 || true
pkill -x xfconfd >/dev/null 2>&1 || true
sleep 1
mkdir -p "$XFCONF_DIR" "$CONFIG_DIR/xfce4/panel"
install -m 644 "$REPO_DIR/config/xfce4/xfce4-panel.xml" "$XFCONF_DIR/xfce4-panel.xml"
install -m 644 "$REPO_DIR/config/xfce4/whiskermenu-1.rc" "$CONFIG_DIR/xfce4/panel/whiskermenu-1.rc"
# window buttons drawn by apps themselves (GTK headerbars) use these SVGs; the CSS needs their absolute path
ASSETS_DIR="$STATE_DIR/titlebuttons"
mkdir -p "$ASSETS_DIR"
cp -f "$REPO_DIR"/config/gtk/titlebuttons/*.svg "$ASSETS_DIR/"
sed "s|@ASSETS@|file://$ASSETS_DIR|g" "$REPO_DIR/config/gtk/sakura.css" \
  | write_block "$CONFIG_DIR/gtk-3.0/gtk.css" "/* >>> sakura-xfce >>> */" "/* <<< sakura-xfce <<< */"

# ── 7b. terminal + prompt ─────────────────────────────────────────────────────
log "Styling the terminal"
if [[ "$(fc-match 'JetBrains Mono' family 2>/dev/null || true)" == *JetBrains* ]]; then TERM_FONT="JetBrains Mono 11"; else TERM_FONT="Monospace 11"; fi
mkdir -p "$CONFIG_DIR/xfce4/terminal"
sed "s|@FONT@|$TERM_FONT|" "$REPO_DIR/config/terminal/terminalrc" > "$CONFIG_DIR/xfce4/terminal/terminalrc"
if [ "$NO_PROMPT" -eq 0 ]; then
  write_block "$HOME/.bashrc" "# >>> sakura-xfce >>>" "# <<< sakura-xfce <<<" <<'EOS'
# Sakura prompt: pink user, blue path, pink arrow
case $- in *i*) PS1='\[\e[38;5;211m\]\u\[\e[0m\] \[\e[38;5;110m\]\w\[\e[0m\] \[\e[38;5;211m\]❯\[\e[0m\] ' ;; esac
EOS
fi

# ── 8. xfconf settings (theme, wallpaper, compositor) ─────────────────────────
log "Applying theme, wallpaper and compositor settings"
xset() {  # xset <channel> <property> <type> <value>   (quiet, returns failure)
  xfconf-query -c "$1" -p "$2" --create -t "$3" -s "$4" >/dev/null 2>&1 \
    || xfconf-query -c "$1" -p "$2" -s "$4" >/dev/null 2>&1
}
xq() { xset "$@" || warn "Could not set $1 $2"; }
xq xsettings /Net/ThemeName     string "$GTK_THEME"
xq xsettings /Net/IconThemeName string "$ICON_THEME"
if [ -n "$WM_THEME" ]; then
  xq xfwm4 /general/theme           string "$WM_THEME"
  xq xfwm4 /general/button_layout   string "|OHMC"    # menu chevron, minimize, maximize, close on the right
  xq xfwm4 /general/title_alignment string left
fi
xq xfwm4 /general/use_compositing   bool   true
xq xfwm4 /general/shadow_opacity    int    55
xq xfwm4 /general/show_dock_shadow  bool   false

# window buttons for apps that draw their own title bar (Thunar, Settings, ...): always minimize, maximize, close
xq xsettings /Gtk/DecorationLayout string ":minimize,maximize,close"
ini_set "$CONFIG_DIR/gtk-3.0/settings.ini" Settings gtk-decoration-layout ":minimize,maximize,close"
ini_set "$CONFIG_DIR/gtk-4.0/settings.ini" Settings gtk-decoration-layout ":minimize,maximize,close"
if have gsettings; then
  gsettings set org.gnome.desktop.wm.preferences button-layout ':minimize,maximize,close' >/dev/null 2>&1 || true
fi

# mouse cursor
if [ -n "$CURSOR_THEME" ]; then
  xq xsettings /Gtk/CursorThemeName string "$CURSOR_THEME"
  xq xsettings /Gtk/CursorThemeSize int 32
  for gv in gtk-3.0 gtk-4.0; do
    ini_set "$CONFIG_DIR/$gv/settings.ini" Settings gtk-cursor-theme-name "$CURSOR_THEME"
    ini_set "$CONFIG_DIR/$gv/settings.ini" Settings gtk-cursor-theme-size 32
  done
  if have gsettings; then
    gsettings set org.gnome.desktop.interface cursor-theme "$CURSOR_THEME" >/dev/null 2>&1 || true
    gsettings set org.gnome.desktop.interface cursor-size 32 >/dev/null 2>&1 || true
  fi
  if have xrdb; then                                # for the window manager, desktop and non-GTK apps
    printf 'Xcursor.theme: %s\nXcursor.size: 32\n' "$CURSOR_THEME" | xrdb -merge - >/dev/null 2>&1 || true
  fi
fi

# Alt-Tab: centered icon tiles (styled by sakura.css), live preview of the selected window
xq xfwm4 /general/cycle_tabwin_mode int  0
xq xfwm4 /general/cycle_preview     bool true
xq xfwm4 /general/cycle_draw_frame  bool false
xq xfwm4 /general/cycle_workspaces  bool false
xq xfwm4 /general/cycle_minimum     bool true
xq xfwm4 /general/cycle_hidden      bool true

# battery: always shown in the sidebar, with the percentage next to the icon
xset xfce4-power-manager /xfce4-power-manager/show-tray-icon bool true \
  || xset xfce4-power-manager /xfce4-power-manager/show-tray-icon int 1 || true
xset xfce4-power-manager /xfce4-power-manager/show-panel-label int 1 || true

# file manager: no menubar / statusbar, sidebar + path buttons
xq thunar /last-menubar-visible   bool   false
xq thunar /last-statusbar-visible bool   false
xq thunar /last-side-pane         string ThunarShortcutsPane
xq thunar /last-location-bar      string ThunarLocationButtons
xq thunar /misc-folders-first     bool   true
xq thunar /misc-full-path-in-title bool  false

# ── 8b. 3D Alt-Tab switcher ───────────────────────────────────────────────────
BIN_DIR="$HOME/.local/bin"
SWITCHER_ON=0
if [ "$NO_SWITCHER" -eq 0 ]; then
  log "Installing the 3D Alt-Tab switcher"
  if python3 - >/dev/null 2>&1 <<'PY'
import gi
gi.require_version("Gtk", "3.0"); gi.require_version("Gdk", "3.0")
gi.require_version("GdkX11", "3.0"); gi.require_version("Wnck", "3.0")
from gi.repository import Gtk, Gdk, GdkX11, Wnck
import cairo, PIL
PY
  then
    mkdir -p "$BIN_DIR" "$AUTOSTART"
    install -m 755 "$REPO_DIR/bin/sakura-switcher" "$REPO_DIR/bin/sakura-switcher-trigger" "$BIN_DIR/"
    rm -f "$AUTOSTART/sakura-switcher.desktop"   # older versions autostarted it; it now starts on demand
    KS=xfce4-keyboard-shortcuts
    # Only take over Alt+Tab when both shortcut sets are already customised (the normal state of a
    # running Xfce session). Otherwise we'd risk wiping the default shortcuts, so we leave Alt+Tab alone.
    if [ "$(xfconf-query -c "$KS" -p /xfwm4/custom/override 2>/dev/null || true)" = "true" ] \
       && [ "$(xfconf-query -c "$KS" -p /commands/custom/override 2>/dev/null || true)" = "true" ]; then
      for k in '<Alt>Tab' '<Alt><Shift>Tab' '<Shift><Alt>Tab'; do
        xfconf-query -c "$KS" -p "/xfwm4/custom/$k" -r >/dev/null 2>&1 || true   # release xfwm4's own Alt+Tab
      done
      xset "$KS" "/commands/custom/<Alt>Tab"         string "$BIN_DIR/sakura-switcher-trigger"
      xset "$KS" "/commands/custom/<Shift><Alt>Tab"  string "$BIN_DIR/sakura-switcher-trigger --prev"
      xset "$KS" "/commands/custom/<Alt><Shift>Tab"  string "$BIN_DIR/sakura-switcher-trigger --prev"
      SWITCHER_ON=1
    else
      warn "Keyboard shortcuts are not customised yet; keeping xfwm4's Alt+Tab. Log in once, then re-run ./install.sh."
    fi
  else
    warn "python3-gi / libwnck / Pillow not importable; skipping the 3D Alt-Tab (xfwm4's switcher stays, styled by sakura.css)."
  fi
else
  info "Skipping the 3D Alt-Tab switcher (--no-switcher)"
fi

# wallpaper: every monitor/workspace entry xfdesktop knows about
mapfile -t wall_props < <(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep -E '/last-image$' || true)
[ "${#wall_props[@]}" -gt 0 ] || wall_props=(/backdrop/screen0/monitor0/workspace0/last-image)
for p in "${wall_props[@]}"; do
  xq xfce4-desktop "$p" string "$WALLPAPER"
  xq xfce4-desktop "${p%last-image}image-style" int 5      # 5 = zoomed
done
xq xfce4-desktop /desktop-icons/style int 0                # hide desktop icons
xfdesktop --reload >/dev/null 2>&1 || true

# ── 9. (re)start everything ───────────────────────────────────────────────────
log "Starting panel, dock and widgets"
( setsid xfce4-panel >/dev/null 2>&1 & )
# restart the window manager: it only reads the window-theme images and the cursor theme at start-up
# (re-selecting the same theme name does not reload it). Open windows stay open.
if have xfwm4; then ( setsid xfwm4 --replace >/dev/null 2>&1 & ); sleep 1; fi
if have xsetroot; then xsetroot -cursor_name left_ptr >/dev/null 2>&1 || true; fi
thunar -q >/dev/null 2>&1 || true
pkill -x plank >/dev/null 2>&1 || true
pkill -x conky >/dev/null 2>&1 || true
sleep 1
( setsid plank >/dev/null 2>&1 & )
( setsid conky -c "$CONKY_DIR/clock.conf" >/dev/null 2>&1 & )
( setsid conky -c "$CONKY_DIR/stats.conf" >/dev/null 2>&1 & )
if [ "$SWITCHER_ON" -eq 1 ]; then
  pkill -f 'sakura-switcher --daemon' >/dev/null 2>&1 || true   # (it starts again on the next Alt+Tab)
fi

echo
log "Done! Sakura Xfce is installed."
info "Push the mouse against the far-right edge to reveal the sidebar."
info "If anything looks off, log out and back in once. Undo everything with ./uninstall.sh"
