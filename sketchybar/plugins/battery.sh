#!/usr/bin/env bash
# Battery: icon + %, a hover tooltip (tooltip.sh) and a click popup with power
# source and time remaining.

source "$CONFIG_DIR/plugins/hover.sh"   # mouse enter/leave: highlight island, tooltip, exit

source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"
source "$CONFIG_DIR/plugins/popup.sh"
source "$CONFIG_DIR/plugins/alert.sh"
source "$CONFIG_DIR/plugins/battery_info.sh"

if [ "$SENDER" = "mouse.exited.global" ]; then
  island_popup_close status_island
  exit 0
fi

battery_info
pct="$BATT_PCT"

if [ -z "$pct" ]; then
  sketchybar --set "$NAME" drawing=off
  island_alert battery off
  exit 0
fi

case "$pct" in
  9[0-9] | 100) icon=$ICON_BAT_100; color=$ICON_DIM ;;
  [6-8][0-9])   icon=$ICON_BAT_75;  color=$ICON_DIM ;;
  [3-5][0-9])   icon=$ICON_BAT_50;  color=$ICON_DIM ;;
  [1-2][0-9])   icon=$ICON_BAT_25;  color=$YELLOW ;;
  *)            icon=$ICON_BAT_0;   color=$RED ;;
esac

if [ "$BATT_AC" = true ]; then
  icon=$ICON_BAT_CHARGING
  color=$GREEN
fi

sketchybar --set "$NAME" drawing=on icon="$icon" icon.color=$color label="${pct}%"
# Below 20% and not on the charger: red island edge.
if [ "$BATT_AC" = false ] && [ "$pct" -lt 20 ]; then island_alert battery on; else island_alert battery off; fi

[ "$SENDER" = "mouse.clicked" ] || exit 0

# ── Popup (click only) ───────────────────────────────────────────────────────
if [ "$BATT_AC" = true ]; then source_label="Power adapter · ${pct}%"; else source_label="Battery · ${pct}%"; fi

sketchybar --set battery.source label="$source_label" \
           --set battery.time label="$BATT_STATUS"
island_popup_toggle status_island "battery.source battery.time battery.settings" "volume.slider volume.settings"
