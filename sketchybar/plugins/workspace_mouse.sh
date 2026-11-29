#!/usr/bin/env bash
# Per-workspace-dot mouse handling: hover highlight + window-list tooltip, and
# scroll to cycle the workspaces on that pill's monitor (Hyprland's
# `workspace, e+1` on mouse wheel). The tooltip is the popup of the `workspaces`
# bracket; moving from dot to dot swaps its content at once (see tip.sh).

source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/plugins/tip.sh"

ws="${NAME#workspace.}"

case "$SENDER" in
  mouse.entered)
    tip_enter workspaces "ws.$ws"
    [ "$ws" = "$(aerospace list-workspaces --focused)" ] && exit 0
    sketchybar --animate tanh 10 --set "$NAME" icon.background.color=$WS_HOVER_BG label.color=$WS_HOVER_BG
    ;;
  mouse.exited)
    tip_exit workspaces
    # Let the controller restore the right style (inactive vs. visible-on-other-monitor).
    # Drop its "nothing changed" cache first: the hover changed the pill behind its back.
    rm -f "$(getconf DARWIN_USER_TEMP_DIR)sketchybar/controller.last"
    sketchybar --trigger aerospace_refresh
    ;;
  mouse.scrolled)
    tip_hide workspaces
    # Focus the monitor under the pill first, so the wheel cycles *its* workspaces.
    # (monitor-id is the left-to-right sequence number focus-monitor accepts.)
    mon="$(aerospace list-workspaces --all --format '%{workspace}|%{monitor-id}' |
      awk -F'|' -v w="$ws" '$1 == w { print $2; exit }')"
    [ -n "$mon" ] && aerospace focus-monitor "$mon"
    if [ "${SCROLL_DELTA:-0}" -gt 0 ]; then
      aerospace workspace --wrap-around prev
    else
      aerospace workspace --wrap-around next
    fi
    ;;
esac
