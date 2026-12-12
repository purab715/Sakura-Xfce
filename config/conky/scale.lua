-- Sakura Xfce :: shared scaling helper for the conky widgets.
-- Everything is designed for a 1920px-wide screen and scaled from there.
-- Override with:  SAKURA_SCALE=1.5 conky -c ~/.config/conky/sakura/clock.conf
local env = tonumber(os.getenv("SAKURA_SCALE") or "")
if env then return env end

local width = 1920
local p = io.popen([[xrandr --current 2>/dev/null | grep -oE ' connected( primary)? [0-9]+x[0-9]+' | sort -r | head -n1 | grep -oE '[0-9]+x' | tr -d x]])
if p then
  local w = tonumber(p:read("*l") or "")
  p:close()
  if w then width = w end
end

local s = width / 1920
if s < 0.6 then s = 0.6 elseif s > 2.2 then s = 2.2 end
return s
