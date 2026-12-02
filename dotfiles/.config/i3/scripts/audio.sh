#!/bin/bash
# Volume / mute OSD for the i3 media keys.
#
#   audio.sh up | down | toggle-mute | mute | unmute | set <0-100> | show
#
# WHY THIS IS A SCRIPT AND NOT A `bindsym ... exec` ONE-LINER
# ---------------------------------------------------------
# i3's config parser ends a command at the first `;` it sees, EVEN WHEN THAT
# `;` SITS INSIDE A QUOTED STRING. So the original binding
#
#     bindsym XF86AudioMute exec pamixer -t && pamixer --get-mute | xargs -I {} \
#       sh -c 'if [ "{}" = "true" ]; then dunstify "Muted"; else ...; fi'
#
# was cut at the `;` inside the single-quoted `sh -c` script. i3 handed the
# truncated text (which now ends mid-quote) to /bin/sh -c, bash refused to
# parse it:
#
#     /bin/sh: -c: line 1: unexpected EOF while looking for matching `''
#
# and NOTHING RAN -- not even the leading `pamixer -t`, because the shell fails
# at parse time, before it executes any part of the line. That is why Fn+F1
# "didn't work" while printing an error: the key was a silent no-op.
#
# Keeping each binding down to ONE plain token with no shell metacharacters
# (`;` `|` `&` `$(` `"` `'`) sidesteps the parser entirely. Minimal repro:
# `exec sh -c 'echo a; echo b'` fails under i3, `exec sh -c 'echo a b'` works.

STEP=5
case "${1:-show}" in
  up)          pamixer --increase "$STEP" ;;
  down)        pamixer --decrease "$STEP" ;;
  toggle-mute) pamixer --toggle-mute ;;
  mute)        pamixer --mute ;;
  unmute)      pamixer --unmute ;;
  set)         pamixer --set-volume "${2:-50}" ;;
  show)        ;;
  *)
    echo "usage: ${0##*/} up|down|toggle-mute|mute|unmute|set <0-100>|show" >&2
    exit 2
    ;;
esac

# --- OSD --------------------------------------------------------------------
# Notification replacement is handled by dunst's `x-dunst-stack-tag` hint (as
# in the original bindings), so the OSD updates in place instead of stacking.
# dunstrc has `format = "<b>%s</b>%n%b"`, markup = full, and a Nerd Font as the
# notification font, so the glyph goes straight into the summary as text -- no
# icon_path lookup needed.
MUTE=$(pamixer --get-mute 2>/dev/null)
VOL=$(pamixer --get-volume 2>/dev/null)
VOL=${VOL:-0}

if [ "$MUTE" = "true" ]; then
  dunstify -t 1500 -h string:x-dunst-stack-tag:volume "󰝟  Muted"
  exit 0
fi

# Same Nerd Font ramp the eww bar chip uses.
if   [ "$VOL" -ge 60 ]; then ICON="󰕾"
elif [ "$VOL" -ge 30 ]; then ICON="󰖀"
else                         ICON="󰕿"; fi

dunstify -t 1500 \
  -h "int:value:$(( VOL / STEP ))" \
  -h string:x-dunst-stack-tag:volume \
  "$ICON  $VOL%"
