#!/usr/bin/env bash
# Network (Waybar's network module), icon-only: macOS redacts the SSID for
# non-entitled processes. Follows the interface macOS actually routes through:
#   Wi-Fi → wifi icon   wired (Ethernet, USB/dock adapter) → ethernet icon
#   no default route → red "off" icon
# A VPN owns the default route (utun…), so then the icon falls back to whether
# Wi-Fi has an address. Click opens the matching settings pane.
# Polled every 30s as well as on wifi_change: plugging in a cable fires no event.

source "$CONFIG_DIR/plugins/hover.sh"   # mouse enter/leave: highlight island, exit
[ "$SENDER" = "mouse.clicked" ] && exit 0   # flash done; click_script opens the pane

source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"

dev="${WIFI_DEV:-$(networksetup -listallhardwareports | awk '/Wi-Fi/ { getline; print $2; exit }')}"   # passed in by sketchybarrc
dev="${dev:-en0}"
iface="$(route -n get default 2>/dev/null | awk '/interface:/ { print $2; exit }')"

WIFI_PANE="open 'x-apple.systempreferences:com.apple.wifi-settings-extension'"
NET_PANE="open 'x-apple.systempreferences:com.apple.Network-Settings.extension'"

case "$iface" in
  "")         kind=off ;;
  "$dev")     kind=wifi ;;
  en* | bridge*) kind=wired ;;
  *)          if [ -n "$(ipconfig getifaddr "$dev" 2>/dev/null)" ]; then kind=wifi; else kind=wired; fi ;;
esac

case "$kind" in
  wifi)  sketchybar --set "$NAME" icon="$ICON_WIFI"     icon.color=$ICON_DIM click_script="$WIFI_PANE" ;;
  wired) sketchybar --set "$NAME" icon="$ICON_ETHERNET" icon.color=$ICON_DIM click_script="$NET_PANE" ;;
  *)     sketchybar --set "$NAME" icon="$ICON_WIFI_OFF" icon.color=$RED      click_script="$WIFI_PANE" ;;
esac
