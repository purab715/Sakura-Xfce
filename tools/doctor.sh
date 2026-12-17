#!/usr/bin/env bash
# Sakura Xfce — "what is actually going on?" report. Run it in a terminal inside your Xfce session and
# paste the output when asking for help:   bash tools/doctor.sh
have() { command -v "$1" >/dev/null 2>&1; }
x() { xfconf-query -c "$1" -p "$2" 2>/dev/null || echo "(not set)"; }
ok() { printf '  [ok]   %s\n' "$*"; }
no() { printf '  [FAIL] %s\n' "$*"; }
hd() { printf '\n== %s\n' "$*"; }

hd "Session"
echo "  desktop=${XDG_CURRENT_DESKTOP:-?} display=${DISPLAY:-?}"
for p in xfwm4 xfsettingsd xfce4-panel plank xfdesktop; do
  if pgrep -x "$p" >/dev/null; then ok "$p running"; else no "$p NOT running"; fi
done
echo "  xfwm4 $(xfwm4 --version 2>/dev/null | head -n1 | sed 's/.*xfwm4/xfwm4/')   thunar $(thunar --version 2>/dev/null | head -n1)"

hd "Window buttons (title bars drawn by xfwm4: Thunar, Terminal, most apps)"
echo "  xfwm4 theme          : $(x xfwm4 /general/theme)"
echo "  xfwm4 button_layout  : $(x xfwm4 /general/button_layout)   (expected |OHMC)"
T="$HOME/.themes/Sakura-Win11/xfwm4"
if [ -d "$T" ]; then
  n=$(find "$T" -maxdepth 1 -name '*-active.png' \( -name 'close*' -o -name 'hide*' -o -name 'maximize*' -o -name 'menu*' \) | wc -l)
  if [ "$n" -ge 5 ]; then ok "theme folder present with $n active button images"; else no "theme folder is missing button images ($n)"; fi
  if have python3 && python3 -c 'import PIL' 2>/dev/null; then
    python3 - "$T" <<'PY'
import sys, glob
from PIL import Image
bad = []
for f in sorted(glob.glob(sys.argv[1] + "/*.png")):
    n = f.rsplit("/", 1)[1]
    if n.split("-")[0] in ("close", "hide", "maximize", "menu"):
        im = Image.open(f)
        if im.mode in ("RGBA", "LA", "P") and im.convert("RGBA").getchannel("A").getextrema()[0] < 255:
            bad.append(n)
print("  [ok]   all button images are fully opaque (xfwm4 needs that)" if not bad else
      "  [FAIL] translucent button images (xfwm4 will not draw them): " + ", ".join(bad[:6]))
PY
  fi
else
  no "$T does not exist (the window theme was not built; re-run ./install.sh --force-themes)"
fi

hd "Title bars drawn by apps themselves (client-side decorations)"
echo "  xsettings Gtk/DecorationLayout : $(x xsettings /Gtk/DecorationLayout)   (expected :minimize,maximize,close)"
echo "  gtk-3.0/settings.ini           : $(grep -h decoration "$HOME/.config/gtk-3.0/settings.ini" 2>/dev/null || echo '(none)')"
if grep -q "sakura-xfce" "$HOME/.config/gtk-3.0/gtk.css" 2>/dev/null; then ok "gtk.css has the Sakura block"; else no "gtk.css has no Sakura block"; fi

hd "Cursor"
echo "  xsettings Gtk/CursorThemeName  : $(x xsettings /Gtk/CursorThemeName)   size: $(x xsettings /Gtk/CursorThemeSize)"
if have xrdb; then echo "  X resources (xrdb)             : $(xrdb -query 2>/dev/null | grep -i '^xcursor' | tr '\n' ' ' || true)"; fi
echo "  ~/.icons/default/index.theme   : $(tr '\n' ' ' < "$HOME/.icons/default/index.theme" 2>/dev/null || echo '(none)')"
for d in "$HOME/.icons/Sakura-Outline" "$HOME/.local/share/icons/Sakura-Outline" /usr/share/icons/Sakura-Outline; do
  [ -d "$d/cursors" ] && ok "theme folder: $d ($(find "$d/cursors" -type f -o -type l | wc -l) entries)"
done
if have python3; then
  python3 - <<'PY' 2>/dev/null
try:
    import gi
    gi.require_version("Gtk", "3.0")
    from gi.repository import Gtk, Gdk
    s = Gtk.Settings.get_default()
    c = Gdk.Cursor.new_from_name(Gdk.Display.get_default(), "left_ptr")
    img = c.get_image() if c else None
    print("  GTK sees: cursor-theme=%r size=%r | left_ptr image: %s | decoration-layout=%r" % (
        s.get_property("gtk-cursor-theme-name"), s.get_property("gtk-cursor-theme-size"),
        ("%dx%d" % (img.get_width(), img.get_height())) if img else "NOT LOADED",
        s.get_property("gtk-decoration-layout")))
except Exception as e:
    print("  (GTK check skipped: %s)" % e)
PY
fi
echo "  NOTE: programs that were already open keep the old cursor; log out and back in once."

hd "Alt+Tab switcher"
echo "  Alt+Tab command: $(x xfce4-keyboard-shortcuts '/commands/custom/<Alt>Tab')"
if [ -x "$HOME/.local/bin/sakura-switcher" ]; then ok "switcher installed"; else no "switcher not installed"; fi
echo
