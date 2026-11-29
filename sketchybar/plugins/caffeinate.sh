#!/usr/bin/env bash
# Keep awake (Waybar's idle_inhibitor). Click toggles a `caffeinate -di` process:
# while it runs, neither the display nor the Mac idle-sleeps. Lock / Sleep from the
# power menu still work. The coffee cup fills in yellow while it's on.
#
# The PID (and start time) live next to the bar's runtime dir, not in it, so a
# bar reload doesn't forget a running caffeinate. Only a PID that is still a
# `caffeinate` process is ever killed.
# Also sourced by tooltip.sh for awake_running.

AWAKE_FILE="$(getconf DARWIN_USER_TEMP_DIR)sketchybar.caffeinate"

awake_running() { # -> status, $AWAKE_PID, $AWAKE_SINCE
  AWAKE_PID="" AWAKE_SINCE=""
  [ -f "$AWAKE_FILE" ] || return 1
  { IFS= read -r AWAKE_PID; IFS= read -r AWAKE_SINCE; } < "$AWAKE_FILE"
  case "$AWAKE_PID" in '' | *[!0-9]*) return 1 ;; esac
  case "$(ps -p "$AWAKE_PID" -o comm= 2>/dev/null)" in
    */caffeinate | caffeinate) return 0 ;;
  esac
  return 1
}

[ "${BASH_SOURCE[0]}" = "$0" ] || return 0   # sourced: just the function

source "$CONFIG_DIR/plugins/hover.sh"   # mouse enter/leave: highlight island, tooltip, exit
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"
umask 077

if [ "$SENDER" = "mouse.clicked" ]; then
  if awake_running; then
    kill "$AWAKE_PID" 2>/dev/null
    rm -f "$AWAKE_FILE"
  else
    nohup /usr/bin/caffeinate -di >/dev/null 2>&1 &
    printf '%s\n%s\n' "$!" "$(date +%H:%M)" > "$AWAKE_FILE"
  fi
fi

if awake_running; then
  sketchybar --set "$NAME" icon="$ICON_COFFEE" icon.color=$AWAKE
else
  rm -f "$AWAKE_FILE"
  sketchybar --set "$NAME" icon="$ICON_COFFEE_OFF" icon.color=$ICON_DIM
fi
