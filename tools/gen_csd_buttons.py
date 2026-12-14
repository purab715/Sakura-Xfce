#!/usr/bin/env python3
"""Generates the SVG glyphs used for window buttons that apps draw themselves (GTK headerbars).
Same shapes as the xfwm4 buttons (tools/gen_win11_buttons.py) but larger: a 36x36 canvas, ~13px glyphs."""
import os
import sys

INK, GREY, WHITE = "#1f1f1f", "#9a9a9a", "#ffffff"
SW = 1.25


def svg(body, color):
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="36" height="36" viewBox="0 0 36 36" fill="none" '
            f'stroke="{color}" stroke-width="{SW}" stroke-linecap="round" stroke-linejoin="round">{body}</svg>\n')


GLYPHS = {
    "minimize": '<line x1="11.5" y1="18" x2="24.5" y2="18"/>',
    "maximize": '<rect x="11.5" y="11.5" width="13" height="13" rx="2"/>',
    "restore":  '<path d="M14.5 13.5V12a2 2 0 0 1 2-2H24a2 2 0 0 1 2 2v7.5a2 2 0 0 1-2 2h-1.5"/>'
                '<rect x="10" y="14.5" width="11.5" height="11.5" rx="2"/>',
    "close":    '<line x1="11.5" y1="11.5" x2="24.5" y2="24.5"/><line x1="24.5" y1="11.5" x2="11.5" y2="24.5"/>',
}

out = sys.argv[1] if len(sys.argv) > 1 else "titlebuttons"
os.makedirs(out, exist_ok=True)
for name, body in GLYPHS.items():
    open(os.path.join(out, f"{name}.svg"), "w").write(svg(body, INK))
    open(os.path.join(out, f"{name}-backdrop.svg"), "w").write(svg(body, GREY))
open(os.path.join(out, "close-hover.svg"), "w").write(svg(GLYPHS["close"], WHITE))
print("wrote", len(os.listdir(out)), "files to", out)
