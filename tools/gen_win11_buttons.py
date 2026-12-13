#!/usr/bin/env python3
"""Generates Windows-11-style glyphs on circular buttons for an xfwm4 theme (24x28 px PNGs)."""
import sys, os
from PIL import Image, ImageDraw
SS = 8                     # supersampling
W, H = 24, 28
CX, CY = 12, 14
R = 10                     # circle radius
INK, GREY, WHITE = (27, 27, 27), (150, 150, 150), (255, 255, 255)
RED, RED_DOWN = (196, 43, 28), (170, 35, 22)

def canvas(): return Image.new("RGBA", (W*SS, H*SS), (0, 0, 0, 0))
def s(v): return int(round(v*SS))
def circle(d, fill):
    d.ellipse([s(CX-R), s(CY-R), s(CX+R), s(CY+R)], fill=fill)
def line(d, p, q, col, w=1.4):
    d.line([ (s(p[0]), s(p[1])), (s(q[0]), s(q[1])) ], fill=col, width=s(w))
    for x, y in (p, q):
        r = w/2; d.ellipse([s(x-r), s(y-r), s(x+r), s(y+r)], fill=col)
def glyph(d, kind, col):
    if kind == "hide":
        line(d, (8.3, CY), (15.7, CY), col)
    elif kind == "max":
        d.rounded_rectangle([s(8.3), s(10.3), s(15.7), s(17.7)], radius=s(1.4), outline=col, width=s(1.3))
    elif kind == "restore":
        d.rounded_rectangle([s(9.8), s(9.2), s(16.2), s(15.6)], radius=s(1.3), outline=col, width=s(1.2))   # back
        d.rounded_rectangle([s(7.8), s(11.6), s(14.2), s(18.0)], radius=s(1.3), outline=col, width=s(1.2), fill=None)
    elif kind == "close":
        line(d, (8.8, 10.8), (15.2, 17.2), col); line(d, (15.2, 10.8), (8.8, 17.2), col)

def render(kind, state):
    img = canvas(); d = ImageDraw.Draw(img)
    close = kind == "close"
    if state == "active":
        circle(d, (0, 0, 0, 14)); glyph(d, kind, INK)
    elif state == "inactive":
        glyph(d, kind, GREY)
    elif state == "prelight":
        if close: circle(d, RED + (255,)); glyph(d, kind, WHITE)
        else:     circle(d, (0, 0, 0, 34)); glyph(d, kind, INK)
    elif state == "pressed":
        if close: circle(d, RED_DOWN + (255,)); glyph(d, kind, WHITE)
        else:     circle(d, (0, 0, 0, 56)); glyph(d, kind, INK)
    return img.resize((W, H), Image.LANCZOS)

out = sys.argv[1] if len(sys.argv) > 1 else "buttons"
os.makedirs(out, exist_ok=True)
names = {"close": "close", "hide": "hide", "max": "maximize", "restore": "maximize-toggled"}
for kind, base in names.items():
    for state in ("active", "inactive", "prelight", "pressed"):
        render(kind, state).save(os.path.join(out, f"{base}-{state}.png"))
print("wrote", len(os.listdir(out)), "files to", out)
