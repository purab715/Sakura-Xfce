#!/usr/bin/env python3
"""Generates thin Windows-11-style glyphs on circular hover highlights for an xfwm4 theme.
Output: 24x28 px PNGs (close, hide, maximize, maximize-toggled, menu) x (active, inactive, prelight, pressed)."""
import os
import sys

from PIL import Image, ImageDraw

SS = 8                      # supersampling
W, H = 24, 28
CX, CY = 12, 14
R = 10                      # radius of the round hover highlight
INK, GREY, WHITE = (32, 32, 32), (156, 156, 156), (255, 255, 255)
RED, RED_DOWN = (196, 43, 28), (172, 36, 24)
STROKE = 1.0                # crisp 1px lines, like the Windows 11 caption buttons


def s(v):
    return int(round(v * SS))


def line(d, pts, col, w=STROKE):
    pts = [(s(x), s(y)) for x, y in pts]
    d.line(pts, fill=col, width=s(w), joint="curve")
    for x, y in (pts[0], pts[-1]):                     # round caps
        r = s(w) / 2
        d.ellipse([x - r, y - r, x + r, y + r], fill=col)


def rect(d, x0, y0, x1, y1, col, radius=1.2, w=STROKE):
    d.rounded_rectangle([s(x0), s(y0), s(x1), s(y1)], radius=s(radius), outline=col, width=s(w))


def glyph(d, kind, col):
    if kind == "hide":                                   # minimize: a single line
        line(d, [(7, 14.5), (17, 14.5)], col)
    elif kind == "max":                                  # maximize: a rounded square
        rect(d, 7.5, 9.5, 16.5, 18.5, col)
    elif kind == "restore":                              # restore: two overlapping squares
        line(d, [(10, 11.0), (10, 9.5), (17.0, 9.5), (17.0, 16.5), (15.6, 16.5)], col)
        rect(d, 7.0, 11.5, 14.5, 19.0, col)
    elif kind == "close":                                # close: a thin X
        line(d, [(7.6, 9.6), (16.4, 18.4)], col, 1.1)
        line(d, [(16.4, 9.6), (7.6, 18.4)], col, 1.1)
    elif kind == "menu":                                 # window menu: a small chevron
        line(d, [(8.5, 12.5), (12, 16.0), (15.5, 12.5)], col)


def render(kind, state):
    img = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def circle(fill):
        d.ellipse([s(CX - R), s(CY - R), s(CX + R), s(CY + R)], fill=fill)

    if state == "active":                                # idle: just the glyph, no background
        glyph(d, kind, INK)
    elif state == "inactive":
        glyph(d, kind, GREY)
    elif state == "prelight":                            # hover: round highlight
        if kind == "close":
            circle(RED + (255,)); glyph(d, kind, WHITE)
        else:
            circle((0, 0, 0, 22)); glyph(d, kind, INK)
    elif state == "pressed":
        if kind == "close":
            circle(RED_DOWN + (255,)); glyph(d, kind, WHITE)
        else:
            circle((0, 0, 0, 40)); glyph(d, kind, INK)
    return img.resize((W, H), Image.LANCZOS)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "buttons"
    os.makedirs(out, exist_ok=True)
    names = {"close": "close", "hide": "hide", "max": "maximize", "restore": "maximize-toggled", "menu": "menu"}
    for kind, base in names.items():
        for state in ("active", "inactive", "prelight", "pressed"):
            render(kind, state).save(os.path.join(out, f"{base}-{state}.png"))
    print("wrote", len(os.listdir(out)), "files to", out)
