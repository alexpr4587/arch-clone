#!/bin/bash
# Microphone mute: event-driven via `pactl subscribe`.
# Emits an eww `literal` payload (yuck code, not HTML).

render() {
  m=$(pactl get-source-mute @DEFAULT_SOURCE@ 2>/dev/null | grep -oP '(?<=Mute: )\w+')
  if [ "$m" = "yes" ] || [ "$m" = "true" ]; then
    printf '(box :class "stat low" :space-evenly false :spacing 5 (label :class "icon" :text "󰍱") (label :class "value" :text "mic off"))\n'
  else
    printf '(box :class "stat on" :space-evenly false :spacing 5 (label :class "icon" :text "󰍬"))\n'
  fi
}

render
pactl subscribe 2>/dev/null | while read -r l; do
  case "$l" in *Source*|*source*) render ;; esac
done
