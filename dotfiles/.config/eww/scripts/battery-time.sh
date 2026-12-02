#!/bin/bash
# Remaining-time string for the battery chip's hover tooltip.
# Prints a single short line, e.g. "1h 24m remaining".
#
# `upower -i` is the source of truth: it averages the energy rate over the last
# few samples and already accounts for the empty threshold, so its
# "time to empty"/"time to charge" is far steadier than anything derived from an
# instantaneous `power_now` reading (which swings by seconds on every sample).
# /sys/class/power_supply/BAT0 is the fallback for when upower is missing, does
# not know the device, or reports the time as unknown.
#
# Polled rather than event-driven: upower only speaks on state/percentage
# changes, but the remaining time shrinks continuously, so a poll is what keeps
# the tooltip honest.

UPDEV=/org/freedesktop/UPower/devices/battery_BAT0
B=/sys/class/power_supply/BAT0

# Humanise a duration in seconds: 1h 24m / 24m / 45s.
fmt() {
  local s=$1
  if   [ "$s" -ge 7200 ]; then printf '%dh %02dm' $(( s / 3600 )) $(( s % 3600 / 60 ))
  elif [ "$s" -ge 120 ];  then printf '%dm' $(( s / 60 ))
  else printf '%ds' "$s"; fi
}

# upower_time <regex matching the upower field> -> seconds on stdout, nothing if
# the field is absent or "unknown".
upower_time() {
  upower -i "$UPDEV" 2>/dev/null | awk -v re="$1" '
    $0 ~ re {
      tot = 0
      for (i = 4; i < NF; i++) {
        if ($i !~ /^[0-9.]+$/) continue
        n = $i + 0
        if      ($(i+1) ~ /^hour/)   tot += n * 3600
        else if ($(i+1) ~ /^minut/)  tot += n * 60
        else if ($(i+1) ~ /^second/) tot += n
      }
      if (tot > 0) { printf "%d", tot; exit }
    }'
}

# Same estimate straight from sysfs, in seconds. energy_now and power_now are
# both in micro-units, so their quotient is already a duration in seconds.
sysfs_time() {
  local en ef pw
  en=$(cat "$B/energy_now" 2>/dev/null)
  ef=$(cat "$B/energy_full" 2>/dev/null)
  pw=$(cat "$B/power_now"  2>/dev/null)
  [ -n "$pw" ] || pw=$(cat "$B/power" 2>/dev/null)
  [ -n "$en" ] && [ -n "$ef" ] && [ -n "$pw" ] || return
  [ "$pw" -gt 0 ] 2>/dev/null || return
  printf '%d' $(( en * 3600 / pw ))
}

upower_state() {
  upower -i "$UPDEV" 2>/dev/null |
    awk '/^[[:space:]]*state:/ { print $2; exit }'
}

status=$(cat "$B/status" 2>/dev/null)
state=$(upower_state)
[ -n "$state" ] || state="$status"

case "$state" in
  discharging)
    secs=$(upower_time '^[[:space:]]*time to empty:')
    [ -n "$secs" ] || secs=$(sysfs_time)
    if [ -n "$secs" ]; then
      printf '%s remaining\n' "$(fmt "$secs")"
    else
      printf 'Time remaining unknown\n'
    fi
    ;;
  charging)
    secs=$(upower_time '^[[:space:]]*time to charge:')
    if [ -n "$secs" ]; then
      printf '%s until charged\n' "$(fmt "$secs")"
    else
      printf 'Charging\n'
    fi
    ;;
  full)
    printf 'Fully charged\n'
    ;;
  "pending-charge"|"Not charging")
    # This machine runs TLP with charge_start=75% / charge_end=80%, so the pack
    # deliberately parks inside that window instead of climbing to 100%. Worth
    # saying out loud, otherwise it looks like a broken charger.
    start=$(cat "$B/charge_control_start_threshold" 2>/dev/null)
    end=$(cat "$B/charge_control_end_threshold"   2>/dev/null)
    if [ -n "$start" ] && [ -n "$end" ]; then
      printf 'On AC · charge held between %s%% and %s%%\n' "$start" "$end"
    else
      printf 'On AC · not charging\n'
    fi
    ;;
  *)
    printf 'Battery status unknown\n'
    ;;
esac
