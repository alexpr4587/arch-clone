#!/bin/bash
# Volume: event-driven via `pactl subscribe`.
# Emits an eww `literal` payload (yuck code, not HTML).

render() {
  vol=""; mute=""
  if command -v pamixer >/dev/null 2>&1; then
    vol=$(pamixer --get-volume 2>/dev/null | tr -dc '0-9')
    mute=$(pamixer --get-mute 2>/dev/null | tr -dc '0-9a-zA-Z')
  fi
  [ -z "$vol" ]  && vol=$(pactl get-sink-volume @DEFAULT_SINK@ 2>/dev/null | grep -oP '\d+(?=%)' | head -1)
  [ -z "$mute" ] && mute=$(pactl get-sink-mute @DEFAULT_SINK@ 2>/dev/null | grep -oP '(?<=Mute: )\w+')
  vol=${vol:-0}

  if [ "$mute" = "true" ]; then
    printf '(box :class "stat dim" :space-evenly false :spacing 5 (label :class "icon" :text "󰝟") (label :class "value" :text "muted"))\n'
    return
  fi
  if   [ "$vol" -ge 60 ]; then icon="󰕾"
  elif [ "$vol" -ge 30 ]; then icon="󰖀"
  else icon="󰕿"; fi
  printf '(box :class "stat" :space-evenly false :spacing 5 (label :class "icon" :text "%s") (label :class "value" :text "%s%%"))\n' \
    "$icon" "$vol"
}

render
pactl subscribe 2>/dev/null | while read -r l; do
  case "$l" in *Sink*|*sink*) render ;; esac
done
