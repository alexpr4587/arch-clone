#!/bin/bash
while true; do
    if [ "$(cat /sys/class/power_supply/AC/online 2>/dev/null)" = "1" ]; then
        systemctl --user restart syncthing 2>/dev/null
    else
        systemctl --user stop syncthing 2>/dev/null
    fi
    sleep 60
done
