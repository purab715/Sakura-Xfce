-- Sakura Xfce :: dot-matrix pixel clock (drawn with cairo)
-- Big 7x12 pixel digits with a faint "ghost" grid, plus a pixel-font date / weather block.
-- Layout is computed from the screen scale (see scale.lua).
pcall(require, 'cairo')
pcall(require, 'cairo_xlib')

local HOME  = os.getenv("HOME")
local SCALE = dofile(HOME .. "/.config/conky/sakura/scale.lua")
local CACHE = HOME .. "/.cache/sakura-xfce/weather"

local BIG = {
  ["0"] = { "0111110", "1111111", "1100011", "1100011", "1100011", "1100011", "1100011", "1100011", "1100011", "1100011", "1111111", "0111110" },
  ["1"] = { "0000000", "0001111", "0000111", "0000011", "0000011", "0000011", "0000011", "0000011", "0000011", "0000011", "0000011", "0000000" },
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

-- colors (r, g, b)
local NAVY   = { 0.169, 0.227, 0.361 }
local PINK   = { 0.851, 0.341, 0.478 }
local ORANGE = { 0.878, 0.471, 0.169 }
local SLATE  = { 0.357, 0.420, 0.549 }

local DAYS   = { "SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT" }
local MONTHS = { "JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC" }

-- ── drawing helpers ──────────────────────────────────────────────────────────
local function rrect(cr, x, y, w, h, r)
  cairo_new_sub_path(cr)
  cairo_arc(cr, x + w - r, y + r,     r, -math.pi / 2, 0)
  cairo_arc(cr, x + w - r, y + h - r, r, 0,            math.pi / 2)
  cairo_arc(cr, x + r,     y + h - r, r, math.pi / 2,  math.pi)
  cairo_arc(cr, x + r,     y + r,     r, math.pi,      3 * math.pi / 2)
  cairo_close_path(cr)
end

local function cell(cr, x, y, s, c, a)
  cairo_set_source_rgba(cr, c[1], c[2], c[3], a)
  rrect(cr, x, y, s, s, s * 0.24)
  cairo_fill(cr)
end

-- draw a bitmap (table of "0101" strings); returns its pixel width
local function bitmap(cr, rows, x, y, u, color, alpha, ghost)
  local gap = math.max(1, math.floor(u * 0.14 + 0.5))
  local s = u - gap
  for r, line in ipairs(rows) do
    for c = 1, #line do
      local on = line:sub(c, c) == "1"
      if on then
        cell(cr, x + (c - 1) * u, y + (r - 1) * u, s, color, alpha)
      elseif ghost then
        cell(cr, x + (c - 1) * u, y + (r - 1) * u, s, color, ghost)
      end
    end
  end
  return #rows[1] * u
end

local function text(cr, str, x, y, u, color, alpha)
  for i = 1, #str do
    local ch = str:sub(i, i)
    local g = SMALL[ch]
    if g then
      x = x + bitmap(cr, g, x, y, u, color, alpha) + u
    else
      x = x + 3 * u
    end
  end
  return x
end

-- ── weather (written by weather.sh, started from conky's texeci) ─────────────
local temp, temp_checked = "--^C", 0
local function read_temp()
  local now = os.time()
  if now - temp_checked < 10 then return temp end
  temp_checked = now
  local f = io.open(CACHE, "r")
  if f then
    local t = f:read("*l")
    f:close()
    if t and #t > 0 then
      t = t:gsub("°", "^")
      t = t:gsub("[%s+]", "")
      temp = t:upper()
    end
  end
  return temp
end

-- ── main hook ────────────────────────────────────────────────────────────────
function conky_draw_clock()
  if conky_window == nil then return end
  local cs = cairo_xlib_surface_create(conky_window.display, conky_window.drawable,
                                       conky_window.visual, conky_window.width, conky_window.height)
  local cr = cairo_create(cs)

  local U  = math.max(3, math.floor(8 * SCALE + 0.5))   -- big pixel size
  local u  = math.max(2, math.floor(7 * SCALE + 0.5))   -- small pixel size
  local t  = os.date("*t")
  local hh = string.format("%02d", t.hour)
  local mm = string.format("%02d", t.min)

  -- big clock: HH : MM   (columns: 0, 9 | colon 19 | 24, 33)
  local cols = { 0, 9, 24, 33 }
  local digits = { hh:sub(1, 1), hh:sub(2, 2), mm:sub(1, 1), mm:sub(2, 2) }
  for i = 1, 4 do
    bitmap(cr, BIG[digits[i]], cols[i] * U, 0, U, NAVY, 1.0, 0.07)
  end
  local blink = (t.sec % 2 == 0) and 1.0 or 0.35
  local colon = { "11", "11" }
  bitmap(cr, colon, 19 * U, 3 * U, U, PINK, blink)
  bitmap(cr, colon, 19 * U, 7 * U, U, PINK, blink)

  -- info block: weekday letters (vertical) | date, month, temperature
  local y0   = 15 * U
  local pitch = 8 * u
  local col2 = 9 * u
  local day  = DAYS[t.wday]
  local mon  = MONTHS[t.month]
  local rows = {
    { string.format("%02d", t.day), PINK },
    { mon,                          SLATE },
    { read_temp(),                  ORANGE },
  }
  for i = 1, 3 do
    local y = y0 + (i - 1) * pitch
    text(cr, day:sub(i, i), 0, y, u, PINK, 1.0)
    text(cr, rows[i][1], col2, y, u, rows[i][2], 1.0)
  end

  cairo_destroy(cr)
  cairo_surface_destroy(cs)
end
