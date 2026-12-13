-- Sakura Xfce :: dot-matrix pixel clock (drawn with cairo, see pixel.lua)
-- Big 7x12 pixel digits + a pixel-font date / weather block. Scaled from scale.lua.
local HOME  = os.getenv("HOME")
local SCALE = dofile(HOME .. "/.config/conky/sakura/scale.lua")
local P     = dofile(HOME .. "/.config/conky/sakura/pixel.lua")
local CACHE = HOME .. "/.cache/sakura-xfce/weather"

local DAYS   = { "SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT" }
local MONTHS = { "JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC" }

-- weather (written by weather.sh, started from conky's texeci)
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

function conky_draw_clock()
  local cr, cs = P.begin()
  if not cr then return end

  local U = math.max(3, math.floor(8 * SCALE + 0.5))   -- big pixel size
  local u = math.max(2, math.floor(7 * SCALE + 0.5))   -- small pixel size
  local t = os.date("*t")
  local hh, mm = string.format("%02d", t.hour), string.format("%02d", t.min)

  -- HH : MM   (columns: 0, 9 | colon 19 | 24, 33)
  local cols = { 0, 9, 24, 33 }
  local digits = { hh:sub(1, 1), hh:sub(2, 2), mm:sub(1, 1), mm:sub(2, 2) }
  for i = 1, 4 do P.bitmap(cr, P.BIG[digits[i]], cols[i] * U, 0, U, P.NAVY, 1.0) end
  local blink = (t.sec % 2 == 0) and 1.0 or 0.35
  P.bitmap(cr, { "11", "11" }, 19 * U, 3 * U, U, P.PINK, blink)
  P.bitmap(cr, { "11", "11" }, 19 * U, 7 * U, U, P.PINK, blink)

  -- weekday letters (vertical) | date, month, temperature
  local y0, pitch, col2 = 15 * U, 8 * u, 9 * u
  local day = DAYS[t.wday]
  local rows = {
    { string.format("%02d", t.day), P.PINK },
    { MONTHS[t.month],              P.SLATE },
    { read_temp(),                  P.ORANGE },
  }
  for i = 1, 3 do
    local y = y0 + (i - 1) * pitch
    P.text(cr, day:sub(i, i), 0, y, u, P.PINK, 1.0)
    P.text(cr, rows[i][1], col2, y, u, rows[i][2], 1.0)
  end

  P.finish(cr, cs)
end
