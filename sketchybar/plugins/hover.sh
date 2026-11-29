#!/usr/bin/env bash
# Island hover: brighten the island under the mouse; flash it briefly on click.
# Sourced at the top of each island item's plugin (it exits there on mouse
# enter/leave, so the real update doesn't rerun; clicks fall through to the
# plugin), or used as the script itself for items without one.
# ISLAND names the bracket to light up (default: the item).
# TIP names the item's hover tooltip kind (see tooltip.sh); TIP_PARENT the item
# whose popup shows it (default: the item). A click hides the tooltip, except the
# calendar's, which a click pins instead.

case "$SENDER" in
  mouse.entered | mouse.exited)
    source "$CONFIG_DIR/colors.sh"
    if [ "$SENDER" = "mouse.entered" ]; then bg=$BG_HOVER; edge=$EDGE_HOVER; else bg=$BG; edge=$EDGE; fi
    # A critical reading keeps the status island's edge red (see alert.sh).
    if [ "$ISLAND" = "status_island" ] &&
       [ -e "${SKETCHYBAR_RUNDIR:-$(getconf DARWIN_USER_TEMP_DIR)sketchybar}/alert_state.on" ]; then
      edge=$ALERT_EDGE
    fi
    sketchybar --animate tanh 10 --set "${ISLAND:-$NAME}" background.color=$bg background.border_color=$edge
    if [ -n "$TIP" ]; then
      source "$CONFIG_DIR/plugins/tip.sh"
      if [ "$SENDER" = "mouse.entered" ]; then tip_enter "${TIP_PARENT:-$NAME}" "$TIP"
      else tip_exit "${TIP_PARENT:-$NAME}"
      fi
    fi
    exit 0
    ;;
  mouse.clicked)
    source "$CONFIG_DIR/colors.sh"
    # Flash, then settle back on the hover colour (the mouse is still over it).
    sketchybar --animate tanh 6 --set "${ISLAND:-$NAME}" background.color=$BG_FLASH background.color=$BG_HOVER &
    if [ -n "$TIP" ] && [ "$TIP" != calendar ]; then
      source "$CONFIG_DIR/plugins/tip.sh"
      tip_hide "${TIP_PARENT:-$NAME}"
    fi
    ;;
esac
