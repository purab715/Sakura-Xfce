#!/usr/bin/env python3
"""Generates thin Windows-11-style glyphs on circular hover highlights for an xfwm4 theme.
Output: 24x28 px PNGs (close, hide, maximize, maximize-toggled, menu) x (active, inactive, prelight, pressed).

IMPORTANT: xfwm4 only supports 1-bit transparency in button images: a pixel is either fully opaque or not
drawn at all, so anti-aliased edges and thin 1px lines would simply vanish. The images are therefore fully
OPAQUE, with the title bar's own background baked in (so the edges are still smooth).

    gen_win11_buttons.py OUTDIR [--bg-from THEME_XFWM4_DIR]

--bg-from reads the real title-bar colours from <dir>/title-3-active.png (default: WhiteSur-Light's:
a gray top line, then white).
"""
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

# title bar background behind the buttons (28 rows): WhiteSur-Light = 1 gray line + 27 white rows
DEFAULT_BG = [(147, 147, 147)] + [(255, 255, 255)] * (H - 1)


def bg_column(theme_dir=None):
    """The 28 title-bar colours the buttons sit on."""
    if theme_dir:
        f = os.path.join(theme_dir, "title-3-active.png")
        try:
            im = Image.open(f).convert("RGB")
            if im.size[1] == H:
                return [im.getpixel((im.size[0] // 2, y)) for y in range(H)]
        except OSError:
            pass
    return DEFAULT_BG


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


def render(kind, state, bg):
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
    glyph_layer = img.resize((W, H), Image.LANCZOS)
    base = Image.new("RGB", (W, H))
    for y in range(H):                                   # bake the title bar background in -> fully opaque
        for x in range(W):
            base.putpixel((x, y), bg[y])
    base.paste(glyph_layer, (0, 0), glyph_layer)
    return base


if __name__ == "__main__":
    args = sys.argv[1:]
    theme = None
    if "--bg-from" in args:
        k = args.index("--bg-from")
        theme = args[k + 1]
        del args[k:k + 2]
    out = args[0] if args else "buttons"
    os.makedirs(out, exist_ok=True)
    bg = bg_column(theme)
    names = {"close": "close", "hide": "hide", "max": "maximize", "restore": "maximize-toggled", "menu": "menu"}
    for kind, base in names.items():
        for state in ("active", "inactive", "prelight", "pressed"):
            render(kind, state, bg).save(os.path.join(out, f"{base}-{state}.png"))
    print("wrote", len(names) * 4, "files to", out)
