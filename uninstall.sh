#!/usr/bin/env bash
# Sakura Xfce — uninstaller. Restores the backup made by install.sh.
set -Eeuo pipefail

STATE_DIR="$HOME/.local/share/sakura-xfce"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
XFCONF_DIR="$CONFIG_DIR/xfce4/xfconf/xfce-perchannel-xml"

[ "$(id -u)" -ne 0 ] || { echo "Run as your normal user, not root." >&2; exit 1; }
BACKUP="$(cat "$STATE_DIR/last-backup" 2>/dev/null || true)"

echo "🌸 Stopping widgets"
pkill -f 'sakura-switcher --daemon' >/dev/null 2>&1 || true
pkill -x conky >/dev/null 2>&1 || true
pkill -x plank >/dev/null 2>&1 || true

echo "🌸 Removing Sakura files"
# give Alt+Tab back to xfwm4
KS=xfce4-keyboard-shortcuts
for k in '<Alt>Tab' '<Shift><Alt>Tab' '<Alt><Shift>Tab'; do
  xfconf-query -c "$KS" -p "/commands/custom/$k" -r >/dev/null 2>&1 || true
done
xfconf-query -c "$KS" -p '/xfwm4/custom/<Alt>Tab' --create -t string -s cycle_windows_key >/dev/null 2>&1 || true
xfconf-query -c "$KS" -p '/xfwm4/custom/<Shift><Alt>Tab' --create -t string -s cycle_reverse_windows_key >/dev/null 2>&1 || true
rm -f  "$HOME/.local/bin/sakura-switcher" "$HOME/.local/bin/sakura-switcher-trigger" "$CONFIG_DIR/autostart/sakura-switcher.desktop"
rm -f  "$CONFIG_DIR/autostart/sakura-conky.desktop" "$CONFIG_DIR/autostart/plank.desktop"
rm -rf "$CONFIG_DIR/conky/sakura"
rm -rf "$HOME/.local/share/plank/themes/Sakura" "$HOME/.local/share/plank/themes/Sakura-Glass"
rm -rf "$STATE_DIR/titlebuttons" "$HOME/.themes/Sakura-Win11" "$HOME/.icons/Sakura-Outline" "${XDG_DATA_HOME:-$HOME/.local/share}/icons/Sakura-Outline"
if command -v gsettings >/dev/null 2>&1; then
  gsettings reset org.gnome.desktop.interface cursor-theme >/dev/null 2>&1 || true
  gsettings reset org.gnome.desktop.interface cursor-size >/dev/null 2>&1 || true
fi
rm -rf "$HOME/.local/share/backgrounds/sakura-xfce" "$HOME/.local/share/fonts/sakura-xfce"
rm -f  "$CONFIG_DIR/xfce4/panel/whiskermenu-1.rc"

# remove only our marked blocks (never overwrite files you may have edited since)
strip_block() {  # strip_block FILE BEGIN END
  [ -f "$1" ] || return 0
  local tmp; tmp="$(mktemp)"
  awk -v b="$2" -v e="$3" '$0==b{skip=1} !skip{print} $0==e{skip=0}' "$1" > "$tmp" && cat "$tmp" > "$1"
  rm -f "$tmp"
}
strip_block "$CONFIG_DIR/gtk-3.0/gtk.css" "/* >>> sakura-xfce >>> */" "/* <<< sakura-xfce <<< */"
strip_block "$HOME/.bashrc" "# >>> sakura-xfce >>>" "# <<< sakura-xfce <<<"
strip_block "$HOME/.Xresources" "! >>> sakura-xfce >>>" "! <<< sakura-xfce <<<"
dconf reset -f /net/launchpad/plank/docks/dock1/ >/dev/null 2>&1 || true
rm -rf "$CONFIG_DIR/plank/dock1/launchers"

if [ -n "$BACKUP" ] && [ -d "$BACKUP" ]; then
  echo "🌸 Restoring backup from $BACKUP"
  xfce4-panel --quit >/dev/null 2>&1 || true
  pkill -x xfconfd >/dev/null 2>&1 || true
  sleep 1
  [ -d "$BACKUP/xfconf" ] && cp -a "$BACKUP/xfconf/." "$XFCONF_DIR/"
  [ -d "$BACKUP/panel" ]  && cp -a "$BACKUP/panel/." "$CONFIG_DIR/xfce4/panel/"
  [ -d "$BACKUP/plank" ]  && cp -a "$BACKUP/plank/." "$CONFIG_DIR/plank/"
  [ -d "$BACKUP/conky" ]  && cp -a "$BACKUP/conky/." "$CONFIG_DIR/conky/"
  if [ -d "$BACKUP/terminal" ]; then
    mkdir -p "$CONFIG_DIR/xfce4/terminal"; cp -a "$BACKUP/terminal/." "$CONFIG_DIR/xfce4/terminal/"
  else
    rm -f "$CONFIG_DIR/xfce4/terminal/terminalrc"
  fi
  if [ -f "$BACKUP/icons-default-index.theme" ]; then
    cp -a "$BACKUP/icons-default-index.theme" "$HOME/.icons/default/index.theme"
  elif grep -q "Sakura-Outline" "$HOME/.icons/default/index.theme" 2>/dev/null; then
    rm -f "$HOME/.icons/default/index.theme"
  fi
  [ -f "$BACKUP/gtk3-settings.ini" ] && cp -a "$BACKUP/gtk3-settings.ini" "$CONFIG_DIR/gtk-3.0/settings.ini"
  [ -s "$BACKUP/plank.dconf" ] && dconf load /net/launchpad/plank/ < "$BACKUP/plank.dconf" || true
  ( setsid xfce4-panel >/dev/null 2>&1 & )
  xfdesktop --reload >/dev/null 2>&1 || true
  if command -v xfwm4 >/dev/null 2>&1; then ( setsid xfwm4 --replace >/dev/null 2>&1 & ); fi
  # the snapshot is consumed: the next install will take a fresh one
  mv "$BACKUP" "$(dirname "$BACKUP")/restored-$(date +%Y%m%d-%H%M%S)"
  rm -f "$STATE_DIR/last-backup"
else
  echo "⚠  No backup found; only Sakura files were removed. Reset the theme in Settings → Appearance."
fi

echo "🌸 Done. Installed packages (plank, conky, papirus, …) were left in place; remove with apt if you like."
echo "   Themes/icons (if you want them gone):  rm -rf ~/.themes/Colloid-* ~/.themes/WhiteSur-* ~/.local/share/icons/Win11*"
