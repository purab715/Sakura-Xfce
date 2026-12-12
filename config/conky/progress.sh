#!/usr/bin/env bash
# Prints how far through the current year / month we are, as an integer percent.
case "${1:-year}" in
  year)
    d=$(date +%-j); y=$(date +%Y); total=365
    if (( (y % 4 == 0 && y % 100 != 0) || y % 400 == 0 )); then total=366; fi
    echo $(( d * 100 / total ))
    ;;
  month)
    d=$(date +%-d); m=$(date +%-m); y=$(date +%Y)
    total=$(date -d "$y-$m-01 +1 month -1 day" +%-d)
    echo $(( d * 100 / total ))
    ;;
  *) echo 0 ;;
esac
