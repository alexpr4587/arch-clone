#!/bin/bash
# Focused window title.
#   event-driven via `i3-msg -t subscribe '[ "window" ]'`
#   + 2s self-correct tick (i3 can report the tree before focus settles,
#     and switching to an empty workspace emits no window event at all)
# JSON is parsed with jq.
# Emits plain text for `(label :text ...)`.

render() {
  i3-msg -t get_tree 2>/dev/null | jq -r '
    def walk: ., (.nodes[]?, .floating_nodes[]? | walk);
    [ .nodes[]? | walk | select(.focused == true) ][0] as $n
    | (($n.window_properties.title // $n.window_properties.class) // "")
    | gsub("\\s+";" ") | sub("^ +";"") | sub(" +$;"")
  ' 2>/dev/null | head -1 | { IFS= read -r t; [ -z "$t" ] && t="Desktop"; printf '%s\n' "$t"; }
}

render

# self-correct in case an event is missed, or read before i3 applied the
# focus change
( while true; do sleep 2; render; done ) &

# event stream; short debounce so i3 has applied the focus change
while true; do
  stdbuf -oL i3-msg -t subscribe '[ "window" ]' 2>/dev/null |
    while IFS= read -r _; do sleep 0.2; render; done
  sleep 5
  render
done
