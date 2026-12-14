-- Sakura Xfce :: shared pixel-art drawing helpers (used by clock.lua and stats.lua)
pcall(require, 'cairo')
pcall(require, 'cairo_xlib')

local P = {}

local BIG = {
  ["0"] = { "0111110", "1111111", "1100011", "1100011", "1100011", "1100011", "1100011", "1100011", "1100011", "1100011", "1111111", "0111110" },
  ["1"] = { "0001100", "0011100", "0111100", "0001100", "0001100", "0001100", "0001100", "0001100", "0001100", "0001100", "1111111", "1111111" },
  ["2"] = { "0111110", "0111111", "0000011", "0000011", "0000011", "0111110", "0111110", "1100000", "1100000", "1100000", "1111110", "0111110" },
  ["3"] = { "0111110", "0111111", "0000011", "0000011", "0000011", "0111111", "0111111", "0000011", "0000011", "0000011", "0111111", "0111110" },
  ["4"] = { "0000000", "1100011", "1100011", "1100011", "1100011", "0111111", "0111111", "0000011", "0000011", "0000011", "0000011", "0000000" },
  ["5"] = { "0111110", "1111110", "1100000", "1100000", "1100000", "0111110", "0111110", "0000011", "0000011", "0000011", "0111111", "0111110" },
  ["6"] = { "0111110", "1111110", "1100000", "1100000", "1100000", "1111110", "1111110", "1100011", "1100011", "1100011", "1111111", "0111110" },
  ["7"] = { "0111110", "0111111", "0000011", "0000011", "0000011", "0000011", "0000011", "0000011", "0000011", "0000011", "0000011", "0000000" },
  ["8"] = { "0111110", "1111111", "1100011", "1100011", "1100011", "1111111", "1111111", "1100011", "1100011", "1100011", "1111111", "0111110" },
  ["9"] = { "0111110", "1111111", "1100011", "1100011", "1100011", "0111111", "0111111", "0000011", "0000011", "0000011", "0111111", "0111110" },
}

local SMALL = {
  ["A"] = { "0110", "1001", "1111", "1001", "1001" },
  ["B"] = { "1110", "1001", "1111", "1001", "1110" },
  ["C"] = { "0110", "1001", "1000", "1001", "0110" },
  ["D"] = { "1110", "1001", "1001", "1001", "1110" },
  ["E"] = { "111", "100", "111", "100", "111" },
  ["F"] = { "111", "100", "111", "100", "100" },
  ["G"] = { "0111", "1000", "1011", "1001", "0110" },
  ["H"] = { "1001", "1001", "1111", "1001", "1001" },
  ["I"] = { "1", "1", "1", "1", "1" },
  ["J"] = { "0001", "0001", "0001", "1001", "0110" },
  ["K"] = { "1001", "1010", "1100", "1010", "1001" },
  ["L"] = { "100", "100", "100", "100", "111" },
  ["M"] = { "10001", "11011", "10101", "10001", "10001" },
  ["N"] = { "10001", "11001", "10101", "10011", "10001" },
  ["O"] = { "0110", "1001", "1001", "1001", "0110" },
  ["P"] = { "1110", "1001", "1110", "1000", "1000" },
  ["Q"] = { "0110", "1001", "1001", "1001", "0110" },
  ["R"] = { "1110", "1001", "1110", "1010", "1001" },
  ["S"] = { "0111", "1000", "0110", "0001", "1110" },
  ["T"] = { "111", "010", "010", "010", "010" },
  ["U"] = { "1001", "1001", "1001", "1001", "0110" },
  ["V"] = { "10001", "10001", "01010", "01010", "00100" },
  ["W"] = { "10001", "10101", "10101", "10101", "01010" },
  ["X"] = { "10001", "01010", "00100", "01010", "10001" },
  ["Y"] = { "10001", "01010", "00100", "00100", "00100" },
  ["Z"] = { "111", "001", "010", "100", "111" },
  ["0"] = { "0110", "1001", "1001", "1001", "0110" },
  ["1"] = { "110", "010", "010", "010", "111" },
  ["2"] = { "1110", "0001", "0110", "1000", "1111" },
  ["3"] = { "1110", "0001", "0110", "0001", "1110" },
  ["4"] = { "1010", "1010", "1111", "0010", "0010" },
  ["5"] = { "1111", "1000", "1110", "0001", "1110" },
  ["6"] = { "0110", "1000", "1110", "1001", "0110" },
  ["7"] = { "1111", "0001", "0010", "0100", "0100" },
  ["8"] = { "0110", "1001", "0110", "1001", "0110" },
  ["9"] = { "0110", "1001", "0111", "0001", "0110" },
  ["^"] = { "010", "101", "010", "000", "000" },
  ["-"] = { "000", "000", "111", "000", "000" },
  ["%"] = { "11010", "11010", "00100", "01011", "01011" },
}

SMALL["+"] = { "00100", "00100", "11111", "00100", "00100" }
P.BIG, P.SMALL = BIG, SMALL

-- colors (r, g, b)
P.NAVY   = { 0.169, 0.227, 0.361 }
P.PINK   = { 0.851, 0.341, 0.478 }
P.ORANGE = { 0.878, 0.471, 0.169 }
P.SLATE  = { 0.357, 0.420, 0.549 }

local function rrect(cr, x, y, w, h, r)
  cairo_new_sub_path(cr)
  cairo_arc(cr, x + w - r, y + r,     r, -math.pi / 2, 0)
  cairo_arc(cr, x + w - r, y + h - r, r, 0,            math.pi / 2)
  cairo_arc(cr, x + r,     y + h - r, r, math.pi / 2,  math.pi)
  cairo_arc(cr, x + r,     y + r,     r, math.pi,      3 * math.pi / 2)
  cairo_close_path(cr)
end

P.rrect = rrect

-- one rounded pixel
function P.cell(cr, x, y, s, c, a)
  cairo_set_source_rgba(cr, c[1], c[2], c[3], a or 1)
  rrect(cr, x, y, s, s, s * 0.24)
  cairo_fill(cr)
end

local function gap_for(u) return math.max(0.6, u * 0.13) end   -- fractional gap keeps small pixels dense

-- draw a bitmap (table of "0101" strings); only lit pixels are drawn; returns its pixel width
function P.bitmap(cr, rows, x, y, u, color, alpha)
  local s = u - gap_for(u)
  for r, line in ipairs(rows) do
    for c = 1, #line do
      if line:sub(c, c) == "1" then
        P.cell(cr, x + (c - 1) * u, y + (r - 1) * u, s, color, alpha)
      end
    end
  end
  return #rows[1] * u
end

-- small 5-row pixel text; returns the x after the last glyph
function P.text(cr, str, x, y, u, color, alpha)
  for i = 1, #str do
    local g = SMALL[str:sub(i, i)]
    if g then x = x + P.bitmap(cr, g, x, y, u, color, alpha) + u else x = x + 3 * u end
  end
  return x
end

function P.text_width(str, u)
  local w = 0
  for i = 1, #str do
    local g = SMALL[str:sub(i, i)]
    w = w + (g and (#g[1] + 1) or 3) * u
  end
  return w
end

-- big 7x12 digits; returns the x after the last digit
function P.number(cr, str, x, y, u, color, alpha, spacing)
  spacing = spacing or 1
  for i = 1, #str do
    local g = BIG[str:sub(i, i)]
    if g then x = x + P.bitmap(cr, g, x, y, u, color, alpha) + spacing * u end
  end
  return x
end

function P.number_width(str, u, spacing)
  return #str * (7 + (spacing or 1)) * u
end

-- segmented pixel bar: `cols` x `rows` pixels, lit up to `frac` (0..1), with a dotted baseline
function P.bar(cr, x, y, cols, rows, u, frac, color)
  frac = math.max(0, math.min(1, frac or 0))
  local lit = math.floor(frac * cols + 0.5)
  local s = u - gap_for(u)
  for c = 0, cols - 1 do
    for r = 0, rows - 1 do
      if c < lit then P.cell(cr, x + c * u, y + r * u, s, color, 1) end
    end
    -- baseline: small dots show the full track without gray blocks
    local d = math.max(1, math.floor(s * 0.45))
    P.cell(cr, x + c * u + (s - d) / 2, y + rows * u + gap_for(u) * 2 + (s - d) / 2, d, color, 0.38)
  end
end

-- cairo setup / teardown around a draw call
function P.begin()
  if conky_window == nil then return nil end
  local cs = cairo_xlib_surface_create(conky_window.display, conky_window.drawable,
                                       conky_window.visual, conky_window.width, conky_window.height)
  return cairo_create(cs), cs
end

function P.finish(cr, cs)
  cairo_destroy(cr)
  cairo_surface_destroy(cs)
end

return P
