#!/bin/bash
# Battery chip for the eww sysinfo pill.
#   event-driven via `upower --monitor` (fires on state/percentage changes)
#   `upower -i` is the source of truth; /sys/class/power_supply is only a
#   fallback for when upower is missing or does not know the device.
# Emits an eww `literal` payload (yuck code, not HTML).

B=/sys/class/power_supply/BAT0
LOW=20                    # below this while NOT charging -> "low" (red)
UPDEV=/org/freedesktop/UPower/devices/battery_BAT0

# echo "<state> <percentage>"
read_battery() {
  local st="" cap=""

  if command -v upower >/dev/null 2>&1; then
    local info
    info=$(upower -i "$UPDEV" 2>/dev/null)
    if [ -n "$info" ]; then
      st=$(printf '%s\n' "$info" | awk -F': *' '/^[[:space:]]*state:/ {print $2; exit}')
      cap=$(printf '%s\n' "$info" | awk -F': *' '/^[[:space:]]*percentage:/ {print $2; exit}' | tr -dc '0-9')
    fi
  fi

  if [ -z "$st" ] && [ -r "$B/status" ]; then
    case "$(cat "$B/status" 2>/dev/null)" in
      Charging)    st="charging" ;;
      Discharging) st="discharging" ;;
      Full)        st="full" ;;
      *)           st="$(cat "$B/status" 2>/dev/null)" ;;
    esac
  fi
  [ -z "$cap" ] && cap=$(cat "$B/capacity" 2>/dev/null)
  [ -z "$cap" ] && cap=0

  printf '%s %s' "${st:-unknown}" "$cap"
}

render() {
  read -r st cap <<<"$(read_battery)"

  if [ "$st" = "unknown" ] && [ ! -r "$B/capacity" ]; then
    printf '(box :class "stat dim" :space-evenly false :spacing 5 (label :class "icon" :text "󰂄") (label :class "value" :text "no bat"))\n'
    return
  fi

  case "$st" in
    charging|full)
      cls="stat charging"; icon="󰚣"; txt="$cap% ⚡"
      ;;
    discharging)
      if [ "$cap" -lt "$LOW" ]; then
        cls="stat low"; icon="󰁺"; txt="$cap%"
      else
        cls="stat charging"
        if   [ "$cap" -ge 90 ]; then icon="󰁹"
        elif [ "$cap" -ge 75 ]; then icon="󰁾"
        elif [ "$cap" -ge 50 ]; then icon="󰁿"
        elif [ "$cap" -ge 25 ]; then icon="󰁽"
        else icon="󰁺"; fi
        txt="$cap%"
      fi
      ;;
    *)
      cls="stat"; icon="󰁺"; txt="$cap%"
      ;;
  esac

  printf '(box :class "%s" :space-evenly false :spacing 5 (label :class "icon" :text "%s") (label :class "value" :text "%s"))\n' \
    "$cls" "$icon" "$txt"
}

render

# event stream: re-render on every event. the outer loop re-establishes the
# stream if upower drops it.
while true; do
  if command -v upower >/dev/null 2>&1; then
    upower --monitor 2>/dev/null | while IFS= read -r _; do render; done
  else
    while true; do sleep 20; render; done
  fi
  sleep 5
  render
done
