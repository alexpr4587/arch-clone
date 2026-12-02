#!/bin/bash
# ============================================================================
# eww full reload — kills the known deflisten scripts, then relaunches the
# daemon and all four pill windows.
#
# WHEN IS THIS NEEDED?
#
#   `eww reload`  (bound to $mod+Shift+b) is ENOUGH for:
#     - edits to eww.scss (colors, padding, radii, fonts)
#     - adding/removing windows or rearranging geometry  ... actually NO:
#       see below.
#   Pure CSS/SCSS changes and pure `defpoll` interval tweaks are handled
#   fine by `eww reload`.
#
#   THIS SCRIPT is required for:
#     - any structural change in eww.yuck: new/removed/renamed deflisten,
#       new windows, changed geometry, changing a script's output shape
#     - any edit inside ~/.config/eww/scripts/*.sh
#     - the orphan/stale-value problem: `eww reload` does NOT reliably
#       terminate the previous deflisten child processes, so they keep
#       writing to a dead pipe and new instances pile up. Values then go
#       stale (frozen title, frozen clock-ish stats, duplicated updaters).
#     - after an i3 config reload that re-runs the eww autostart lines
#
# Usage: ~/.config/eww/reload.sh        (bound to $mod+Shift+p)
# ============================================================================
set -u

SCRIPTS_DIR="$HOME/.config/eww/scripts"
WINDOWS=(bar)

# Known deflisten backends. Matched on the full script path so we never
# `pkill eww` (that would race with the daemon we are about to start).
SCRIPTS=(ws.sh title.sh battery.sh volume.sh mic.sh bluetooth.sh network.sh)

log() { printf '[eww-reload] %s\n' "$*"; }

# --- 1. stop known deflisten children (and their subs/subshells) ------------
for s in "${SCRIPTS[@]}"; do
  # Match both the absolute form eww uses now (~/.config/eww/scripts/ws.sh 1)
  # and the relative form older daemons were started with (./ws.sh 1) — the
  # latter is exactly what used to survive reloads as orphans.
  # Deliberately no bare "$s" pattern: it would also match this script's own
  # cmdline. reload.sh itself never contains a script name, so this is safe.
  pkill -f "(\./|/)$s" 2>/dev/null && log "killed $s"
done

# pipes left behind by the killed scripts (stdbuf/awk/pactl children)
pkill -f 'stdbuf -oL i3-msg' 2>/dev/null
pkill -f 'pactl subscribe' 2>/dev/null
pkill -f 'upower --monitor' 2>/dev/null
pkill -f 'dbus-monitor --system' 2>/dev/null

# give them a moment to actually die so the ports/pipes are released
sleep 0.4

# --- 2. restart the daemon --------------------------------------------------
eww kill 2>/dev/null
sleep 0.5
# MUST be backgrounded with its output detached. `eww daemon` in the foreground
# keeps the inherited stdout open forever, so any caller that pipes this script
# (`reload.sh | grep ...`) never sees EOF and hangs until timeout. Redirect to
# the eww log so the daemon survives the parent shell exiting.
eww daemon >/dev/null 2>&1 &
disown 2>/dev/null
sleep 1.5

# --- 3. reopen the pills ----------------------------------------------------
for w in "${WINDOWS[@]}"; do
  eww open "$w"
done

log "done: daemon + ${#WINDOWS[@]} window(s)"
