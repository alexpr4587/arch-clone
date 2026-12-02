#!/bin/bash
# Backlight OSD for the i3 brightness keys.
#
#   brightness.sh up | down | show
#
# WHY THIS IS A SCRIPT: `brightnessctl` with no arguments prints the whole
# multi-line report (device class, current, max, ...), so the old binding's
# `$(brightnessctl | grep -oP '\d+')` produced SEVERAL numbers, word-split into
# several arguments, and dunstify bailed out with "Too many arguments!" once per
# number. `brightnessctl get` prints only the raw level; the percentage is
# derived here against max_brightness because the OSD bar hint wants 0-100.

STEP=5
DEV=${BACKLIGHT_DEVICE:-}

current() {
  if [ -n "$DEV" ]; then brightnessctl -d "$DEV" get; else brightnessctl get; fi
}
maximum() {
  if [ -n "$DEV" ]; then brightnessctl -d "$DEV" max; else brightnessctl max; fi
}

case "${1:-show}" in
  up)   brightnessctl set "+${STEP}%" ;;
  down) brightnessctl set "${STEP}%-" ;;
  show) ;;
  *)
    echo "usage: ${0##*/} up|down|show" >&2
    exit 2
    ;;
esac

CUR=$(current 2>/dev/null)
MAX=$(maximum 2>/dev/null)
[ -n "$CUR" ] || CUR=0
[ -n "$MAX" ] && [ "$MAX" -gt 0 ] 2>/dev/null || MAX=100
PCT=$(( CUR * 100 / MAX ))
[ "$PCT" -gt 100 ] && PCT=100

if   [ "$PCT" -le 10 ]; then ICON="󰃞"
elif [ "$PCT" -le 50 ]; then ICON="󰃠"
elif [ "$PCT" -le 80 ]; then ICON="󰃡"
else                         ICON="󰃢"; fi

dunstify -t 1500 \
  -h "int:value:$PCT" \
  -h string:x-dunst-stack-tag:brightness \
  "$ICON  $PCT%"
