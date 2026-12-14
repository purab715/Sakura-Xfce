-- Sakura Xfce :: pixel-art system stats (drawn with cairo, see pixel.lua)
-- CPU / RAM / battery with segmented pixel bars and 7x12 pixel numbers, plus year / month progress,
-- on a soft frosted card so it stays readable over any part of the wallpaper.
local HOME  = os.getenv("HOME")
local SCALE = dofile(HOME .. "/.config/conky/sakura/scale.lua")
local P     = dofile(HOME .. "/.config/conky/sakura/pixel.lua")

local CARD = true          -- set to false for bare pixels without the frosted card
local ZOOM = 1.0           -- size of the whole stats widget (0.8 = 20% smaller, 1.2 = 20% bigger)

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

  local S  = SCALE * ZOOM
  local uN = 2.8 * S                                    -- pixel size of the big numbers (10 x 16)
  local uL = 2.6 * S                                    -- pixel size of the labels (7 rows)
  local uB = 3.6 * S                                    -- pixel size of the bars
  local BAR_COLS = 20
  local rowH   = P.BIG_H * uN
  local rowGap = 4 * uN
  local labelH = P.SMALL_H * uL
  local xBar   = 41 * uL                                -- bar starts after the label column (fits "MONTH")
  local xNum   = xBar + BAR_COLS * uB + 4 * uB
  local nrows  = BAT and 3 or 2

  -- layout: content size -> card size -> origin (card sits in the bottom-right of the window)
  local pad      = 18 * S
  local contentW = xNum + P.number_width("100", uN, 1) + 18 * uL
  local contentH = nrows * (rowH + rowGap) + uN + 11 * uL + labelH
  local cardW, cardH = contentW + 2 * pad, contentH + 2 * pad
  local ox = conky_window.width  - cardW
  local oy = conky_window.height - cardH

  if CARD then
    local r = 16 * S
    cairo_set_source_rgba(cr, 1, 1, 1, 0.66)
    P.rrect(cr, ox, oy, cardW, cardH, r)
    cairo_fill(cr)
    cairo_set_source_rgba(cr, 1, 1, 1, 0.80)
    cairo_set_line_width(cr, 1.5)
    P.rrect(cr, ox + 0.75, oy + 0.75, cardW - 1.5, cardH - 1.5, r)
    cairo_stroke(cr)
  end
  cairo_translate(cr, ox + pad, oy + pad)

  -- alert: CPU/RAM turn pink when high, battery turns pink when low
  local function metric(i, label, pct, color, extra, low_is_bad)
    local y = (i - 1) * (rowH + rowGap)
    local bad = low_is_bad and (pct <= 15) or (not low_is_bad and pct >= 85)
    local alert = bad and P.PINK or color
    P.text(cr, label, 0, y + (rowH - labelH) / 2, uL, P.SLATE, 1.0)
    P.bar(cr, xBar, y + (rowH - 3 * uB) / 2 - uB / 2, BAR_COLS, 3, uB, pct / 100, alert)
    local x = P.number(cr, string.format("%d", math.min(pct, 100)), xNum, y, uN, P.NAVY, 1.0, 1)
    P.text(cr, "%", x + uN, y + rowH - labelH, uL, P.SLATE, 1.0)
    if extra then P.text(cr, extra, x + uN + 10 * uL, y + rowH - labelH, uL, P.PINK, 1.0) end
  end

  local row = 1
  metric(row, "CPU", num("${cpu cpu0}"), P.NAVY); row = row + 1
  metric(row, "RAM", num("${memperc}"),  P.NAVY); row = row + 1
  if BAT then
    local status = conky_parse("${battery_status " .. BAT .. "}"):lower()
    local charging = status:find("charg") ~= nil and not status:find("dischar")
    metric(row, "BAT", num("${battery_percent " .. BAT .. "}"), P.ORANGE, charging and "+" or nil, true)
    row = row + 1
  end

  -- year / month progress (compact, pixel text + thin bars)
  local t = os.date("*t")
  local year_pct  = math.floor(t.yday / (days_in_month(t.year, 2) == 29 and 366 or 365) * 100)
  local month_pct = math.floor(t.day / days_in_month(t.year, t.month) * 100)
  local y = (row - 1) * (rowH + rowGap) + uN
  local function small(label, pct, yy, color)
    P.text(cr, label, 0, yy, uL, P.SLATE, 1.0)
    P.bar(cr, xBar, yy + (labelH - uB) / 2, BAR_COLS, 1, uB, pct / 100, color)
    local x = P.text(cr, string.format("%d", pct), xNum, yy, uL, color, 1.0)
    P.text(cr, "%", x, yy, uL, P.SLATE, 1.0)
  end
  small("YEAR",  year_pct,  y, P.PINK)
  small("MONTH", month_pct, y + 11 * uL, P.SLATE)

  P.finish(cr, cs)
end
