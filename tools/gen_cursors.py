#!/usr/bin/env python3
"""Generates the "Sakura-Outline" cursor theme (an original design in the spirit of thin outline cursors).

Draws every cursor with pycairo at several sizes and writes real Xcursor files (no xcursorgen needed).
Output: <out>/cursors/<name> (canonical files), <out>/aliases.txt ("alias target" lines), <out>/index.theme,
        <out>/preview.png

    python3 tools/gen_cursors.py config/cursors/Sakura-Outline
"""
import math
import os
import struct
import sys

import cairo

SIZES = [24, 32, 48, 64]
SPINNER_FRAMES = 12
SPINNER_DELAY = 70           # ms per frame

BLACK = (0.08, 0.08, 0.10)
WHITE = (1.0, 1.0, 1.0)
CYAN, PURPLE = (0.30, 0.76, 1.0), (0.64, 0.42, 0.94)
YELLOW, RED, GREY = (1.0, 0.78, 0.24), (1.0, 0.36, 0.36), (0.78, 0.79, 0.84)

STROKE = 1.9                 # outline width in a 32x32 design grid
HALO = 1.5                   # extra white halo on each side so the outline reads on dark backgrounds


# ── drawing helpers (everything is designed on a 32 x 32 grid and scaled) ─────────────────────────
def rrect(c, x, y, w, h, r):
    c.new_sub_path()
    c.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    c.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    c.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    c.arc(x + r, y + r, r, math.pi, 1.5 * math.pi)
    c.close_path()


def poly(c, pts, close=True):
    c.move_to(*pts[0])
    for p in pts[1:]:
        c.line_to(*p)
    if close:
        c.close_path()


def outline(c, path_fn, fill=WHITE, fill_alpha=0.96, width=STROKE, halo=True):
    """Halo + black outline + light fill for one (or a union of) closed shape(s)."""
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    if halo:
        path_fn(c)
        c.set_source_rgba(1, 1, 1, 0.85)
        c.set_line_width(width + 2 * HALO)
        c.stroke()
    path_fn(c)
    c.set_source_rgb(*BLACK)
    c.set_line_width(width)
    c.stroke()
    if fill is not None:                      # fill last: hides inner overlaps of a union, like a silhouette
        path_fn(c)
        c.set_source_rgba(*fill, fill_alpha)
        c.fill()
        path_fn(c)
        c.set_source_rgb(*BLACK)
        c.set_line_width(width)
        c.stroke()


def line_art(c, path_fn, width=STROKE, halo=True):
    """Open strokes (chevrons, plus signs): halo + black line, no fill."""
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    if halo:
        path_fn(c)
        c.set_source_rgba(1, 1, 1, 0.85)
        c.set_line_width(width + 2 * HALO)
        c.stroke()
    path_fn(c)
    c.set_source_rgb(*BLACK)
    c.set_line_width(width)
    c.stroke()


def arrow_path(c):
    poly(c, [(4.5, 3.5), (4.5, 25.5), (10.2, 20.2), (14.2, 28.2), (18.0, 26.4), (14.0, 18.6), (21.8, 18.6)])


def badge_circle(c, cx, cy, r, color):
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    c.arc(cx, cy, r + HALO * 0.6, 0, 2 * math.pi)
    c.set_source_rgba(1, 1, 1, 0.9)
    c.fill()
    c.arc(cx, cy, r, 0, 2 * math.pi)
    c.set_source_rgb(*color)
    c.fill_preserve()
    c.set_source_rgb(*BLACK)
    c.set_line_width(1.5)
    c.stroke()


def ring(c, cx, cy, r, width, phase):
    """Gradient spinner ring: grey track + a 270 degree cyan->purple arc starting at `phase`."""
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.arc(cx, cy, r, 0, 2 * math.pi)
    c.set_source_rgba(0.55, 0.55, 0.62, 0.35)
    c.set_line_width(width)
    c.stroke()
    steps = 27
    for i in range(steps):
        a0 = phase + i * (1.5 * math.pi / steps)
        a1 = a0 + 1.5 * math.pi / steps + 0.02
        t = i / (steps - 1)
        c.arc(cx, cy, r, a0, a1)
        c.set_source_rgb(CYAN[0] * (1 - t) + PURPLE[0] * t, CYAN[1] * (1 - t) + PURPLE[1] * t,
                         CYAN[2] * (1 - t) + PURPLE[2] * t)
        c.set_line_width(width)
        c.stroke()


# ── the cursors: each returns (draw(ctx, frame), hotspot(x, y) in the 32 grid, n_frames) ─────────
def c_arrow(c, f=0):
    outline(c, arrow_path)


def c_arrow_watch(c, f=0):
    outline(c, arrow_path)
    ring(c, 23.5, 23.5, 5.2, 2.6, f * (2 * math.pi / SPINNER_FRAMES))


def c_help(c, f=0):
    outline(c, arrow_path)
    badge_circle(c, 23.5, 22.5, 6.3, YELLOW)
    c.set_source_rgb(*BLACK)
    c.select_font_face("DejaVu Sans", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    c.set_font_size(9.5)
    e = c.text_extents("?")
    c.move_to(23.5 - e.width / 2 - e.x_bearing, 22.5 + e.height / 2)
    c.show_text("?")


def c_forbidden(c, f=0):
    outline(c, arrow_path)
    badge_circle(c, 23.5, 22.5, 6.3, RED)
    c.set_source_rgb(1, 1, 1)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.set_line_width(2.4)
    c.move_to(20.4, 22.5)
    c.line_to(26.6, 22.5)
    c.stroke()


def c_up_arrow(c, f=0):
    outline(c, lambda c: poly(c, [(16, 4.5), (25.5, 26.5), (16, 21.2), (6.5, 26.5)]))


def c_spinner(c, f=0):
    ring(c, 16, 16, 10.5, 4.2, f * (2 * math.pi / SPINNER_FRAMES))


def c_text(c, f=0):
    outline(c, lambda c: rrect(c, 12.6, 5.5, 6.8, 21, 3.4), fill=WHITE, fill_alpha=0.55)


def c_crosshair(c, f=0):
    line_art(c, lambda c: (c.move_to(16, 6), c.line_to(16, 26), c.move_to(6, 16), c.line_to(26, 16)), width=1.6)


def c_cross(c, f=0):
    def plus(c):
        rrect(c, 12.2, 4.5, 7.6, 23, 3.8)
        rrect(c, 4.5, 12.2, 23, 7.6, 3.8)
    outline(c, plus, fill=WHITE, fill_alpha=0.55)


def chev(pts):
    return lambda c: (c.move_to(*pts[0]), [c.line_to(*p) for p in pts[1:]])


def c_move(c, f=0):
    for pts in ([(12, 9.5), (16, 5.5), (20, 9.5)], [(22.5, 12), (26.5, 16), (22.5, 20)],
                [(12, 22.5), (16, 26.5), (20, 22.5)], [(9.5, 12), (5.5, 16), (9.5, 20)]):
        line_art(c, chev(pts))


def c_ew(c, f=0):
    line_art(c, chev([(11.5, 9.5), (6.5, 16), (11.5, 22.5)]))
    line_art(c, chev([(20.5, 9.5), (25.5, 16), (20.5, 22.5)]))


def c_ns(c, f=0):
    line_art(c, chev([(9.5, 11.5), (16, 6.5), (22.5, 11.5)]))
    line_art(c, chev([(9.5, 20.5), (16, 25.5), (22.5, 20.5)]))


def c_nwse(c, f=0):
    line_art(c, chev([(6.5, 14.5), (6.5, 6.5), (14.5, 6.5)]))
    line_art(c, chev([(25.5, 17.5), (25.5, 25.5), (17.5, 25.5)]))


def c_nesw(c, f=0):
    line_art(c, chev([(17.5, 6.5), (25.5, 6.5), (25.5, 14.5)]))
    line_art(c, chev([(6.5, 17.5), (6.5, 25.5), (14.5, 25.5)]))


def c_hand(c, f=0):
    def hand(c):
        rrect(c, 11.0, 3.8, 5.0, 14.5, 2.5)          # index finger
        rrect(c, 8.2, 13.5, 15.8, 13.5, 5.0)          # palm
        rrect(c, 15.5, 11.2, 4.4, 9.0, 2.2)           # middle knuckle
        rrect(c, 19.2, 12.6, 4.4, 9.0, 2.2)           # ring knuckle
    outline(c, hand)


def c_grab(c, f=0):
    def hand(c):
        for x, top in ((8.4, 8.5), (12.7, 6.0), (17.0, 6.8), (21.3, 9.2)):
            rrect(c, x, top, 4.0, 13, 2.0)            # four fingers
        rrect(c, 7.4, 14.5, 17.8, 12.5, 5.2)          # palm
        rrect(c, 4.6, 14.2, 7.4, 4.4, 2.2)            # thumb
    outline(c, hand)


def c_grabbing(c, f=0):
    def fist(c):
        rrect(c, 7.0, 11.5, 18.0, 14.5, 5.5)
        for x in (8.4, 12.7, 17.0, 21.0):
            rrect(c, x, 8.8, 3.8, 7.5, 1.9)
    outline(c, fist)


def c_pencil(c, f=0):
    c.save()
    c.translate(16, 16)
    c.rotate(math.radians(45))
    def pen(c):
        poly(c, [(-3.2, -15), (3.2, -15), (3.2, 8), (0, 14.5), (-3.2, 8)])
    outline(c, pen, fill=WHITE, fill_alpha=0.9)
    c.move_to(-3.2, -9.5)
    c.line_to(3.2, -9.5)
    c.set_source_rgb(*BLACK)
    c.set_line_width(1.3)
    c.stroke()
    c.restore()


#            name              draw           hotspot(32 grid)   frames
CURSORS = {
    "left_ptr":       (c_arrow,       (4.5, 3.5),   1),
    "left_ptr_watch": (c_arrow_watch, (4.5, 3.5),   SPINNER_FRAMES),
    "watch":          (c_spinner,     (16, 16),     SPINNER_FRAMES),
    "question_arrow": (c_help,        (4.5, 3.5),   1),
    "crossed_circle": (c_forbidden,   (4.5, 3.5),   1),
    "center_ptr":     (c_up_arrow,    (16, 4.5),    1),
    "xterm":          (c_text,        (16, 16),     1),
    "crosshair":      (c_crosshair,   (16, 16),     1),
    "cross":          (c_cross,       (16, 16),     1),
    "fleur":          (c_move,        (16, 16),     1),
    "sb_h_double_arrow": (c_ew,       (16, 16),     1),
    "sb_v_double_arrow": (c_ns,       (16, 16),     1),
    "bd_double_arrow":   (c_nwse,     (16, 16),     1),
    "fd_double_arrow":   (c_nesw,     (16, 16),     1),
    "hand2":          (c_hand,        (13.5, 4.0),  1),
    "grab":           (c_grab,        (16, 15),     1),
    "grabbing":       (c_grabbing,    (16, 15),     1),
    "pencil":         (c_pencil,      (5.5, 27.5),  1),
}

ALIASES = {
    "left_ptr": ["default", "arrow", "top_left_arrow", "left_arrow", "right_ptr", "context-menu", "copy", "alias",
                 "dnd-copy", "dnd-move", "dnd-link", "dnd-none", "draft_large", "draft_small"],
    "left_ptr_watch": ["progress", "half-busy"],
    "watch": ["wait", "clock"],
    "question_arrow": ["help", "whats_this", "dnd-ask"],
    "crossed_circle": ["not-allowed", "no-drop", "forbidden", "circle", "X_cursor", "dnd-no-drop", "pirate"],
    "center_ptr": ["up-arrow"],
    "xterm": ["text", "ibeam", "vertical-text"],
    "crosshair": ["tcross", "diamond_cross", "zoom-in", "zoom-out", "cell"],
    "cross": ["plus", "cross_reverse"],
    "fleur": ["move", "all-scroll", "size_all", "grab_all"],
    "sb_h_double_arrow": ["ew-resize", "col-resize", "h_double_arrow", "size_hor", "left_side", "right_side",
                          "split_h", "e-resize", "w-resize", "double_arrow"],
    "sb_v_double_arrow": ["ns-resize", "row-resize", "v_double_arrow", "size_ver", "top_side", "bottom_side",
                          "split_v", "n-resize", "s-resize"],
    "bd_double_arrow": ["nwse-resize", "size_fdiag", "top_left_corner", "bottom_right_corner", "nw-resize", "se-resize"],
    "fd_double_arrow": ["nesw-resize", "size_bdiag", "top_right_corner", "bottom_left_corner", "ne-resize", "sw-resize"],
    "hand2": ["pointer", "hand", "pointing_hand", "link"],
    "grab": ["openhand", "hand1", "dnd-grab"],
    "grabbing": ["closedhand", "fist"],
    "pencil": ["draft"],
}


# ── rendering + Xcursor writer ──────────────────────────────────────────────────────────────────────
def render(draw, hot, size, frame):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    c = cairo.Context(surf)
    c.set_antialias(cairo.ANTIALIAS_BEST)
    c.scale(size / 32.0, size / 32.0)
    draw(c, frame)
    surf.flush()
    xh = max(0, min(size - 1, int(round(hot[0] * size / 32.0))))
    yh = max(0, min(size - 1, int(round(hot[1] * size / 32.0))))
    return surf, xh, yh


def write_xcursor(path, images):
    """images: [(nominal_size, w, h, xhot, yhot, delay_ms, argb_bytes)]  (Xcursor image chunks)."""
    ntoc = len(images)
    out_toc, out_chunks = b"", b""
    base = 16 + 12 * ntoc
    for size, w, h, xh, yh, delay, data in images:
        out_toc += struct.pack("<III", 0xFFFD0002, size, base + len(out_chunks))
        out_chunks += struct.pack("<IIIIIIIII", 36, 0xFFFD0002, size, 1, w, h, xh, yh, delay) + data
    with open(path, "wb") as fh:
        fh.write(struct.pack("<4sIII", b"Xcur", 16, 0x10000, ntoc) + out_toc + out_chunks)


def build(out):
    cur_dir = os.path.join(out, "cursors")
    os.makedirs(cur_dir, exist_ok=True)
    sheet = {}
    for name, (draw, hot, frames) in CURSORS.items():
        images = []
        for size in SIZES:
            for f in range(frames):
                surf, xh, yh = render(draw, hot, size, f)
                images.append((size, size, size, xh, yh, SPINNER_DELAY if frames > 1 else 0, bytes(surf.get_data())))
                if size == 48 and f == 0:
                    sheet[name] = surf
        write_xcursor(os.path.join(cur_dir, name), images)
    with open(os.path.join(out, "aliases.txt"), "w") as fh:
        for target, names in ALIASES.items():
            for a in names:
                fh.write(f"{a} {target}\n")
    with open(os.path.join(out, "index.theme"), "w") as fh:
        fh.write("[Icon Theme]\nName=Sakura-Outline\nComment=Thin rounded outline cursors (original design)\n")
    # preview sheet (48px frames on a light and a dark strip)
    names = list(CURSORS)
    cols = 9
    rows = math.ceil(len(names) / cols)
    pad = 12
    W, H = cols * (48 + pad) + pad, rows * (48 + pad) * 2 + pad
    prev = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    pc = cairo.Context(prev)
    for band, bg in enumerate(((0.96, 0.95, 0.93), (0.13, 0.14, 0.18))):
        pc.rectangle(0, band * H / 2, W, H / 2)
        pc.set_source_rgb(*bg)
        pc.fill()
        for i, n in enumerate(names):
            x = pad + (i % cols) * (48 + pad)
            y = band * H / 2 + pad + (i // cols) * (48 + pad)
            pc.set_source_surface(sheet[n], x, y)
            pc.paint()
    prev.write_to_png(os.path.join(out, "preview.png"))
    return len(CURSORS), sum(len(v) for v in ALIASES.values())


if __name__ == "__main__":
    target = sys.argv[1] if len(sys.argv) > 1 else "Sakura-Outline"
    n, a = build(target)
    print(f"wrote {n} cursors + {a} aliases to {target}")
