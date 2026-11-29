#!/usr/bin/env bash
# Shared item styles. Sourced by sketchybarrc and plugins/aerospace.sh
# (which rebuilds the workspace bracket when a new workspace name appears).

source "$CONFIG_DIR/colors.sh"

# Fonts that need no detection (sketchybarrc picks the Nerd Font).
TEXT_FONT="${TEXT_FONT:-SF Pro}"
APP_FONT="${APP_FONT:-sketchybar-app-font}"

# A floating module group ("island"): translucent glass capsule with a hairline edge
# and a soft shadow underneath (shadow.angle=90 = straight down). It brightens on
# hover (plugins/hover.sh); the status island's edge turns red on alerts (alert.sh).
island=(
  background.drawing=on
  background.color=$BG
  background.border_color=$EDGE
  background.border_width=1
  background.corner_radius=14
  background.height=28
  background.shadow.drawing=on
  background.shadow.color=$SHADOW
  background.shadow.angle=90
  background.shadow.distance=4
)

# Popup panel (calendar, battery, volume, power menu, mode hints).
# Add popup.align=left|center|right per item.
popup=(
  popup.background.color=$BG_POPUP
  popup.background.border_color=$EDGE
  popup.background.border_width=1
  popup.background.corner_radius=16
  popup.background.shadow.drawing=on
  popup.background.shadow.color=$SHADOW
  popup.background.shadow.angle=90
  popup.background.shadow.distance=4
  popup.y_offset=2               # 8px below the islands (the bar window has 6px spare below them)
  popup.blur_radius=20
)

# One row inside a popup. Clickable rows also get script=popup_row.sh for hover.
popup_row=(
  icon.padding_left=12
  icon.padding_right=8
  label.padding_right=14
  background.color=$TRANSPARENT
  background.corner_radius=10
  background.height=28
)

# ── Hover tooltips (plugins/tip.sh shows/hides them, plugins/tooltip.sh fills them)
# A tooltip is the popup of the item it explains, with a fixed number of rows:
# row 0 is a bold heading, the rest are popup_row-style lines hidden when unused.
tip_size() { # parent -> $TIP_N rows
  case "$1" in
    workspaces)    TIP_N=8 ;;   # heading + 6 windows + "+N more"
    cpu | memory)  TIP_N=4 ;;   # heading + top 3 processes
    wifi | layout) TIP_N=3 ;;
    *)             TIP_N=2 ;;
  esac
}

tooltip() { # parent align [extra props for the non-heading rows...]
  local parent="$1" align="$2" i args
  shift 2
  tip_size "$parent"
  args=(--set "$parent" "${popup[@]}" popup.align="$align")
  for ((i = 0; i < TIP_N; i++)); do
    args+=(--add item "tip.$parent.$i" "popup.$parent"
           --set "tip.$parent.$i" "${popup_row[@]}" drawing=off)
    if [ "$i" = 0 ]; then
      args+=(label.font="$TEXT_FONT:Bold:13.0" label.color=$FG)
    else
      args+=(label.font="$TEXT_FONT:Semibold:12.0" label.color=$FG_DARK icon.color=$ICON_DIM
             background.height=24 "$@")
    fi
  done
  sketchybar "${args[@]}"
}

# Rebuild the bracket that draws the island behind the workspace dots.
# Bracket members are fixed at creation, so new workspace items need this.
# Its popup is the workspace tooltip (window list of the hovered dot).
workspaces_bracket() {
  sketchybar --remove workspaces 2>/dev/null
  sketchybar --remove '/tip\.workspaces\..*/' >/dev/null 2>&1
  sketchybar --add bracket workspaces ws_pad_l '/workspace\..*/' ws_pad_r \
             --set workspaces "${island[@]}"
  tooltip workspaces left icon.font="$APP_FONT:Regular:14.0" icon.color=$FG_DARK
}
