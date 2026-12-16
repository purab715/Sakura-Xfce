#!/usr/bin/env bash
# Convert a Windows cursor pack (.cur / .ani, e.g. "Outlier" from vsthemes.org) into an Xcursor theme
# and switch to it. The pack is NOT shipped with this repo (its license is the author's), so download
# it yourself, unzip it, then:
#
#   tools/import-windows-cursors.sh ~/Downloads/Outlier  [ThemeName]
#
# Roles are taken from the pack's .inf file when there is one, otherwise guessed from the file names.
set -Eeuo pipefail

SRC="${1:-}"; NAME="${2:-Outlier}"
[ -d "$SRC" ] || { echo "usage: $0 <folder with .cur/.ani files> [ThemeName]" >&2; exit 1; }
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ALIASES="$REPO_DIR/config/cursors/Sakura-Outline/aliases.txt"
ICON_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
DEST="$ICON_DIR/$NAME"

# ── win2xcur (in a private venv, so nothing is installed system-wide) ──
VENV="${XDG_CACHE_HOME:-$HOME/.cache}/sakura-xfce/venv"
if ! command -v win2xcur >/dev/null 2>&1; then
  [ -x "$VENV/bin/win2xcur" ] || { python3 -m venv "$VENV" && "$VENV/bin/pip" install -q win2xcur; }
  export PATH="$VENV/bin:$PATH"
fi

# role -> X11 cursor name
declare -A X=( [pointer]=left_ptr [help]=question_arrow [work]=left_ptr_watch [busy]=watch [cross]=crosshair
               [text]=xterm [hand]=pencil [unavailable]=crossed_circle [vert]=sb_v_double_arrow
               [horz]=sb_h_double_arrow [dgn1]=bd_double_arrow [dgn2]=fd_double_arrow [move]=fleur
               [alternate]=center_ptr [link]=hand2 )

declare -A FILE
# 1) from the .inf ([Strings] section: key = "File.cur")
inf="$(find "$SRC" -maxdepth 2 -iname '*.inf' | head -n1 || true)"
if [ -n "$inf" ]; then
  while IFS= read -r line; do
    line="${line%$'\r'}"
    key="$(echo "${line%%=*}" | tr -d ' "' | tr '[:upper:]' '[:lower:]')"
    val="$(echo "${line#*=}" | sed -E 's/^[[:space:]]*"?//; s/"?[[:space:]]*$//')"
    case "$val" in *.cur|*.CUR|*.ani|*.ANI) [ -n "${X[$key]:-}" ] && FILE[$key]="$val" ;; esac
  done < "$inf"
fi
# 2) fall back to guessing from file names
guess() {
  local f="$1" b; b="$(basename "$f" | tr '[:upper:]' '[:lower:]')"
  case "$b" in
    *normal*|*arrow*|*pointer*|*select.cur|default*) echo pointer;;
    *help*)                                          echo help;;
    *background*|*working*|*work*)                   echo work;;
    *busy*|*wait*)                                   echo busy;;
    *precision*|*cross*)                             echo cross;;
    *text*|*beam*)                                   echo text;;
    *link*|*hand*select*)                            echo link;;
    *handwriting*|*pen*|*hand*)                      echo hand;;
    *unavailable*|*forbidden*|*notallowed*|no.cur)                  echo unavailable;;
    *vertical*|*vert*|*ns*)                          echo vert;;
    *horizontal*|*horz*|*ew*)                        echo horz;;
    *diagonal*1*|*dgn1*|*nwse*)                      echo dgn1;;
    *diagonal*2*|*dgn2*|*nesw*)                      echo dgn2;;
    *move*)                                          echo move;;
    *alternate*|*up*)                                echo alternate;;
  esac
}
while IFS= read -r -d '' f; do
  role="$(guess "$f")"
  [ -n "$role" ] && [ -z "${FILE[$role]:-}" ] && FILE[$role]="$(basename "$f")"
done < <(find "$SRC" -type f \( -iname '*.cur' -o -iname '*.ani' \) -print0)

rm -rf "$DEST"; mkdir -p "$DEST/cursors"
n=0
for role in "${!FILE[@]}"; do
  f="$(find "$SRC" -type f -iname "${FILE[$role]}" | head -n1)"
  [ -n "$f" ] || continue
  tmp="$(mktemp -d)"
  if win2xcur "$f" -o "$tmp" >/dev/null 2>&1; then
    cp "$tmp"/* "$DEST/cursors/${X[$role]}" && n=$((n + 1)) && echo "  ${FILE[$role]} -> ${X[$role]}"
  else
    echo "  (could not convert ${FILE[$role]})" >&2
  fi
  rm -rf "$tmp"
done
[ "$n" -gt 0 ] || { echo "No cursors converted. Is $SRC the unzipped pack?" >&2; exit 1; }

# standard aliases (default, pointer, text, wait, ...) from the same table the built-in theme uses
while read -r alias target; do
  [ -n "$alias" ] && [ -e "$DEST/cursors/$target" ] && ln -sf "$target" "$DEST/cursors/$alias"
done < "$ALIASES"
for miss in grab grabbing; do [ -e "$DEST/cursors/hand2" ] && ln -sf hand2 "$DEST/cursors/$miss"; done
printf '[Icon Theme]\nName=%s\nComment=Converted from a Windows cursor pack\n' "$NAME" > "$DEST/index.theme"

echo "Installed $n cursors as '$NAME' in $DEST"
if command -v xfconf-query >/dev/null 2>&1; then
  xfconf-query -c xsettings -p /Gtk/CursorThemeName --create -t string -s "$NAME" || true
  mkdir -p "$HOME/.icons/default"
  printf '[Icon Theme]\nName=Default\nInherits=%s\n' "$NAME" > "$HOME/.icons/default/index.theme"
  echo "Applied. Log out and back in if some windows keep the old cursor."
fi
