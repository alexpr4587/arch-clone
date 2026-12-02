#!/bin/bash
# Per-workspace CSS class listener.
# Prints the class for workspace $1, then keeps it up to date.
#
# NOTE: this i3 build emits NO "workspace" event when you jump to another
# workspace (verified: `i3-msg workspace N` produces only the initial "init"),
# so the i3 event stream alone is not enough. We therefore combine:
#   * `i3-msg -t subscribe '["window"]'` -> instant updates on focus/new window
#   * a 1s poll of `i3-msg -t get_workspaces` -> reliable workspace switching
# The poll is pure shell + one jq (no python fork).
#
# Usage: ws.sh <workspace-num>

NUM=${1:-1}

state() {
  local line
  line=$(i3-msg -t get_workspaces 2>/dev/null |
    jq -r --argjson n "$NUM" '
      (.[] | select(.num == $n)) as $w
      | if $w == null then "ws idle"
        elif $w.focused  then "ws active"
        elif $w.urgent   then "ws urgent"
        elif $w.visible  then "ws visible"
        else "ws idle" end
    ' 2>/dev/null)
  [ -z "$line" ] && line="ws idle"
  printf '%s\n' "$line"
}

render() { state; }

render

# instant path: window/focus events
stdbuf -oL i3-msg -t subscribe '["window"]' 2>/dev/null |
  while IFS= read -r _; do sleep 0.1; render; done &

# reliable path: 1s poll
while true; do
  sleep 1
  render
done
