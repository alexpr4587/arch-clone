#!/bin/bash
# Bluetooth radio power state for the eww sysinfo pill.
#   event-driven: watches org.bluez.Adapter1 "Powered" over D-Bus
#   PropertiesChanged (dbus-monitor), which is what bluetoothctl itself
#   subscribes to. No polling while the daemon is healthy.
# Emits an eww `literal` payload (yuck code, not HTML).
#
# Requires bluetooth.service (org.bluez on the system bus). If bluez is not
# running the chip renders as "off" — that is a real state, not a fallback.

ADAPTER=/org/bluez/hci0

powered() {
  local p
  # bluetoothctl is authoritative; fall back to a raw property Get
  if command -v bluetoothctl >/dev/null 2>&1; then
    p=$(bluetoothctl show 2>/dev/null | awk -F': *' '/^[[:space:]]*Powered:/ {print $2; exit}')
    [ "$p" = "yes" ] && return 0 || return 1
  fi
  if command -v gdbus >/dev/null 2>&1; then
    gdbus call --system --dest org.bluez --object-path "$ADAPTER" \
      --method org.freedesktop.DBus.Properties.Get org.bluez.Adapter1 Powered 2>/dev/null |
      grep -q true && return 0 || return 1
  fi
  return 1
}

render() {
  if powered; then
    printf '(box :class "stat on" :space-evenly false :spacing 5 (label :class "icon" :text "󰂯"))\n'
  else
    printf '(box :class "stat dim" :space-evenly false :spacing 5 (label :class "icon" :text "󰂲"))\n'
  fi
}

bluez_alive() {
  # is the daemon actually on the bus?
  if command -v busctl >/dev/null 2>&1; then
    busctl --system --no-pager status org.bluez >/dev/null 2>&1 && return 0
    return 1
  fi
  return 0
}

render

# watch: re-establish on stream death, and re-render if bluez restarts or the
# adapter is hotplugged/unplugged (both produce logind events, so keep a slow
# safety net tick as well).
while true; do
  if bluez_alive && command -v dbus-monitor >/dev/null 2>&1; then
    dbus-monitor --system \
      "type='signal',interface='org.freedesktop.DBus.Properties',path='$ADAPTER'" \
      2>/dev/null | while IFS= read -r line; do
        case "$line" in
          *Powered*|*Adapter1*) render ;;
        esac
      done
  fi
  # stream ended: either bluez went down or dbus-monitor died
  sleep 3
  render
done
