#!/bin/bash
# Network: polled by eww every 15s.
# Emits an eww `literal` payload (yuck code, not HTML).

esc() { printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'; }

render() {
  typ=""; dev=""
  if command -v nmcli >/dev/null 2>&1; then
    line=$(nmcli -t -f TYPE,DEVICE con show --active 2>/dev/null | head -1)
    typ=${line%%:*}; dev=${line#*:}
  fi

  if [ -n "$typ" ] && [ "$typ" != "loopback" ]; then
    case "$typ" in
      802-11-wireless*)
        ssid=$(nmcli -t -f ACTIVE,SIGNAL dev wifi 2>/dev/null | awk -F: '$1=="yes"{print $2}' | head -1)
        sig=$(nmcli -t -f SIGNAL dev wifi 2>/dev/null | awk -F: '$1=="*"{print $2}' | head -1)
        if [ -z "$ssid" ]; then
          icon="󰖪"; txt="offline"; cls="stat dim"
        else
          if   [ -n "$sig" ] && [ "$sig" -ge 70 ]; then icon="󰤨"
          elif [ -n "$sig" ] && [ "$sig" -ge 50 ]; then icon="󰤥"
          elif [ -n "$sig" ] && [ "$sig" -ge 30 ]; then icon="󰤤"
          elif [ -n "$sig" ] && [ "$sig" -ge 10 ]; then icon="󰤢"
          else icon="󰖪"; fi
          txt="$ssid"; cls="stat"
        fi
        ;;
      802-3-ethernet*)
        icon="󰈀"; cls="stat"
        txt=$(ip -4 addr show "$dev" 2>/dev/null | grep -oP '(?<=inet )[\d.]+' | head -1)
        [ -z "$txt" ] && txt="LAN"
        ;;
      *)
        icon="󰈀"; cls="stat"; txt="$dev"
        ;;
    esac
  else
    icon="󰖪"; txt="offline"; cls="stat dim"
  fi

  printf '(box :class "%s" :space-evenly false :spacing 5 (label :class "icon" :text "%s") (label :class "value" :text "%s"))\n' \
    "$cls" "$icon" "$(esc "$txt")"
}

render
