-- Sakura Xfce :: pixel-art system stats (drawn with cairo, see pixel.lua)
-- CPU / RAM / battery with segmented pixel bars and 7x12 pixel numbers, plus year / month progress.
local HOME  = os.getenv("HOME")
local SCALE = dofile(HOME .. "/.config/conky/sakura/scale.lua")
local P     = dofile(HOME .. "/.config/conky/sakura/pixel.lua")

-- battery (laptops only)
local BAT
do
  local p = io.popen("ls /sys/class/power_supply 2>/dev/null | grep -m1 '^BAT'")
  if p then BAT = p:read("*l"); p:close() end
  if BAT and #BAT == 0 then BAT = nil end
end

local function num(expr)
  return tonumber(conky_parse(expr):match("%d+")) or 0
end

local function days_in_month(y, m)
  return os.date("*t", os.time({ year = y, month = m + 1, day = 0, hour = 12 })).day
end

function conky_draw_stats()
  local cr, cs = P.begin()
  if not cr then return end

  local uN = math.max(2, math.floor(5 * SCALE + 0.5))   -- pixel size of the big numbers (7x12)
  local uL = math.max(2, math.floor(5 * SCALE + 0.5))   -- pixel size of labels (5 rows)
  local uB = math.max(2, math.floor(6 * SCALE + 0.5))   -- pixel size of the bars
  local BAR_COLS = 18
  local rowH  = 12 * uN
  local xBar  = 31 * uL                                 -- bar starts after the label column (fits "MONTH")
  local xNum  = xBar + BAR_COLS * uB + 4 * uB

  -- alert: CPU/RAM turn pink when high, battery turns pink when low
  local function metric(i, label, pct, color, extra, low_is_bad)
    local y = (i - 1) * (rowH + 4 * uN)
    local bad = low_is_bad and (pct <= 15) or (not low_is_bad and pct >= 85)
    local alert = bad and P.PINK or color
    P.text(cr, label, 0, y + (rowH - 5 * uL) / 2, uL, P.SLATE, 1.0)
    P.bar(cr, xBar, y + (rowH - 3 * uB) / 2 - uB / 2, BAR_COLS, 3, uB, pct / 100, alert)
    local s = string.format("%d", math.min(pct, 100))
    local x = P.number(cr, s, xNum, y, uN, P.NAVY, 1.0, 1)
    P.text(cr, "%", x + uN, y + rowH - 5 * uL, uL, P.SLATE, 1.0)
    if extra then P.text(cr, extra, x + uN + 8 * uL, y + rowH - 5 * uL, uL, P.PINK, 1.0) end
  end

  local row = 1
  metric(row, "CPU", num("${cpu cpu0}"), P.NAVY); row = row + 1
  metric(row, "RAM", num("${memperc}"),  P.NAVY); row = row + 1
  if BAT then
    local charging = conky_parse("${battery_status " .. BAT .. "}"):lower():find("charg") ~= nil
      and not conky_parse("${battery_status " .. BAT .. "}"):lower():find("dischar")
    metric(row, "BAT", num("${battery_percent " .. BAT .. "}"), P.ORANGE, charging and "+" or nil, true); row = row + 1
  end

  -- year / month progress (compact, pixel text + thin bars)
  local t = os.date("*t")
  local year_pct  = math.floor(t.yday / (days_in_month(t.year, 2) == 29 and 366 or 365) * 100)
  local month_pct = math.floor(t.day / days_in_month(t.year, t.month) * 100)
  local y = (row - 1) * (rowH + 4 * uN) + uN
  local function small(label, pct, yy, color)
    P.text(cr, label, 0, yy, uL, P.SLATE, 1.0)
    P.bar(cr, xBar, yy, BAR_COLS, 1, uB, pct / 100, color)
    local s = string.format("%d", pct)
    local x = P.text(cr, s, xNum, yy, uL, color, 1.0)
    P.text(cr, "%", x, yy, uL, P.SLATE, 1.0)
  end
  small("YEAR",  year_pct,  y, P.PINK)
  small("MONTH", month_pct, y + 5 * uL + 3 * uL, P.SLATE)

  P.finish(cr, cs)
end
