#!/usr/bin/env bash
# Volume (Waybar's pulseaudio module).
#   left click  = slider popup     right click = mute
#   scroll      = +/- 5%           mouse leaves the bar = close popup

source "$CONFIG_DIR/plugins/hover.sh"   # mouse enter/leave: highlight island, exit

source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"
source "$CONFIG_DIR/plugins/popup.sh"

case "$SENDER" in
  mouse.exited.global)
    island_popup_close status_island
    exit 0
    ;;
  mouse.clicked)
    if [ "$BUTTON" = "right" ]; then
      # HDMI/DisplayPort outputs have no mute or volume ("missing value"): do nothing.
      osascript -e 'set m to output muted of (get volume settings)' \
                -e 'if m is not missing value then set volume output muted (not m)'
    else
      island_popup_toggle status_island "volume.slider volume.settings" "battery.source battery.time battery.settings"
    fi
    ;;
  mouse.scrolled)
    # Only set it: the volume_change event that follows redraws the item, so
    # reading the volume back here would be a second ~100ms osascript per notch.
    if [ "${SCROLL_DELTA:-0}" -gt 0 ]; then step=5; else step=-5; fi
    osascript -e 'set v to output volume of (get volume settings)' \
              -e "if v is not missing value then set volume output volume (v + $step)"
    exit 0
    ;;
esac

settings="$(osascript -e 'get volume settings')"
vol="$(printf '%s' "$settings" | sed -E 's/.*output volume:([0-9]+|missing value).*/\1/')"
muted="$(printf '%s' "$settings" | sed -E 's/.*output muted:([a-z ]+).*/\1/')"

# Some outputs (e.g. HDMI/DisplayPort audio) don't expose a volume.
case "$vol" in
  '' | *[!0-9]*) vol="--" ;;
esac

if [ "$muted" = "true" ] || [ "$vol" = "0" ]; then
  icon=$ICON_VOL_MUTE; color=$COMMENT
elif [ "$vol" = "--" ]; then
  icon=$ICON_VOL_HIGH; color=$ICON_DIM
elif [ "$vol" -ge 60 ]; then
  icon=$ICON_VOL_HIGH; color=$ICON_DIM
elif [ "$vol" -ge 30 ]; then
  icon=$ICON_VOL_MED; color=$ICON_DIM
else
  icon=$ICON_VOL_LOW; color=$ICON_DIM
fi

label="${vol}%"
[ "$vol" = "--" ] && label="--"

args=(--set "$NAME" icon="$icon" icon.color=$color label="$label")
if [ "$vol" != "--" ]; then
  slider_color=$ACCENT
  [ "$muted" = "true" ] && slider_color=$COMMENT
  args+=(--set volume.slider slider.percentage="$vol" slider.highlight_color=$slider_color)
fi
sketchybar "${args[@]}"
