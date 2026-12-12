#!/usr/bin/env bash
# Prints the current temperature for the conky clock, e.g. "34°C".
# Data comes from https://wttr.in (no API key). Last good value is cached.
#
# Optional overrides in ~/.config/conky/sakura/weather.conf :
#   LOCATION="Kathmandu"   # empty = auto-detect by IP
#   UNITS="m"              # m = Celsius, u = Fahrenheit
set -u
CONF="${XDG_CONFIG_HOME:-$HOME/.config}/conky/sakura/weather.conf"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/sakura-xfce/weather"
LOCATION=""; UNITS="m"
# shellcheck disable=SC1090
[ -f "$CONF" ] && . "$CONF"
mkdir -p "$(dirname "$CACHE")"

loc="${LOCATION// /+}"
out="$(curl -fsS --max-time 8 "https://wttr.in/${loc}?format=%t&${UNITS}" 2>/dev/null | sed 's/^+//' | tr -d '[:space:]')"

# wttr.in answers with an error page / long text when it is unhappy; only accept short values
if [ -n "$out" ] && [ "${#out}" -le 8 ] && [[ "$out" == *°* ]]; then
  printf '%s' "$out" | tee "$CACHE"
elif [ -s "$CACHE" ]; then
  cat "$CACHE"
else
  printf -- '--°C'
fi
