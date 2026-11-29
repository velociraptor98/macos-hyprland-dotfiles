#!/usr/bin/env bash
# Drives both clock items: `date` (Wed 25 Nov) and `clock` (14:32), with one
# `date` call and one sketchybar call. Each run re-arms the clock's update_freq
# to the seconds left until the next minute, so the time flips on the minute
# (within sketchybar's 1s tick) instead of polling. Woken by system_woke too.
# Hovering the island shows the calendar (tooltip); clicking pins it (calendar.sh).

source "$CONFIG_DIR/plugins/hover.sh"   # mouse enter/leave: highlight island, tooltip, exit

case "$SENDER" in
  mouse.clicked)
    exec "$CONFIG_DIR/plugins/calendar.sh" click
    ;;
  mouse.exited.global)
    source "$CONFIG_DIR/plugins/tip.sh"
    tip_hide clock_island
    tip_close clock_island   # also unpins
    exit 0
    ;;
esac

read -r sec time day <<EOT
$(date '+%S %H:%M %a %d %b')
EOT
next=$((60 - 10#$sec))   # 1-60; a tick that lands just before :00 re-runs 1s later

sketchybar --set clock label="$time" update_freq="$next" \
           --set date label="$day"
