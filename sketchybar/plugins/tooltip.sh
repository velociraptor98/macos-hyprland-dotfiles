#!/usr/bin/env bash
# Fills and opens one hover tooltip. Started (detached) by tip.sh once the mouse
# has rested on an item; PARENT = the item whose popup is the tooltip, KIND = what
# to show, NONCE = the hover that asked for it. Everything is read on demand, here:
# nothing runs for tooltips until something is hovered.
#
#   cpu         CPU % + temperature, top 3 processes by CPU
#   memory      used / total, top 3 processes by memory
#   network     connection type, adapter, IP (and the standby / underlying link)
#   battery     charge, power source, time remaining
#   caffeinate  keep-awake state
#   layout      focused container layout + what the clicks do
#   title       app + the full, untruncated window title
#   ws.<name>   the windows on that workspace
#   calendar    the month calendar (same popup a click pins)

export LC_ALL=en_US.UTF-8   # so ${#s} and ${s:0:n} count characters, not bytes
source "$CONFIG_DIR/style.sh"   # colors, popup styles, tip_size
source "$CONFIG_DIR/icons.sh"
source "$CONFIG_DIR/plugins/popup.sh"
source "$CONFIG_DIR/plugins/tip.sh"
set -f
umask 077

# A click menu is open on this island: don't draw a tooltip on top of it.
if [ -n "$ISLAND" ] && [ "$ISLAND" != "$PARENT" ] && popup_is_open "$ISLAND"; then exit 0; fi

n=0
args=()
row() { # icon label [icon colour]   (no icon: the label starts at the edge padding)
  local r="tip.$PARENT.$n"
  if [ -n "$1" ]; then
    args+=(--set "$r" drawing=on icon.drawing=on icon="$1" label.padding_left=0 label="$2")
  else
    args+=(--set "$r" drawing=on icon.drawing=off label.padding_left=12 label="$2")
  fi
  [ -n "$3" ] && args+=(icon.color="$3")
  n=$((n + 1))
}
trunc() { # text max -> $T
  T="$1"
  [ "${#T}" -gt "$2" ] && T="${T:0:$(($2 - 1))}…"
}
num() { case "$1" in '' | *[!0-9]*) return 1 ;; esac; }
kb_human() { # KB -> $H ("1.2 GB" / "340 MB")
  if [ "$1" -ge 1048576 ]; then
    H="$(($1 / 1048576)).$(( ($1 % 1048576) * 10 / 1048576 )) GB"
  else
    H="$(($1 / 1024)) MB"
  fi
}

case "$KIND" in
  calendar)
    "$CONFIG_DIR/plugins/calendar.sh" hover || exit 0
    : > "$TIP_DIR/tipopen.$PARENT"
    tip_token "$PARENT"
    case "$TOKEN" in exit.*) [ -e "$TIP_DIR/pinned.$PARENT" ] || tip_close "$PARENT" ;; esac
    exit 0
    ;;

  cpu)
    c=- t=- m=-
    [ -f "$TIP_DIR/stats.last" ] && read -r c t m < "$TIP_DIR/stats.last"
    head="CPU ${c}%"; num "$t" && head="$head  ·  ${t}°C"
    row "$ICON_CPU" "$head" "$ACCENT"
    while read -r pc path; do
      [ -z "$path" ] && continue
      printf -v pc '%.0f%%' "$pc"
      trunc "${path##*/}" 32
      row "$pc" "$T"
    done <<EOF
$(ps -Aeo pcpu=,comm= -r | head -3)
EOF
    ;;

  memory)
    c=- t=- m=-
    [ -f "$TIP_DIR/stats.last" ] && read -r c t m < "$TIP_DIR/stats.last"
    total="$(sysctl -n hw.memsize)"
    gib=1073741824
    if num "$m" && num "$total"; then
      used10=$(( m * total / 100 * 10 / gib ))
      row "$ICON_MEMORY" "Memory ${m}%  ·  $((used10 / 10)).$((used10 % 10)) of $((total / gib)) GB" "$ACCENT"
    else
      row "$ICON_MEMORY" "Memory" "$ACCENT"
    fi
    while read -r kb path; do
      num "$kb" || continue
      kb_human "$kb"
      trunc "${path##*/}" 32
      row "$H" "$T"
    done <<EOF
$(ps -Aeo rss=,comm= -m | head -3)
EOF
    ;;

  network)
    dev="${WIFI_DEV:-en0}"
    iface="$(route -n get default 2>/dev/null | awk '/interface:/ { print $2; exit }')"
    port_of() { # device -> hardware port name ("Wi-Fi", "AX88179B", …)
      networksetup -listallhardwareports |
        awk -v d="$1" '/^Hardware Port:/ { sub(/^Hardware Port: /, ""); p = $0 } $1 == "Device:" && $2 == d { print p; exit }'
    }
    wifi_ip="$(ipconfig getifaddr "$dev" 2>/dev/null)"
    case "$iface" in
      "")
        row "$ICON_WIFI_OFF" "Offline" "$RED"
        row "" "No network connection"
        ;;
      "$dev")
        row "$ICON_WIFI" "Wi-Fi" "$ACCENT"
        row "" "IP  $wifi_ip"
        ;;
      en* | bridge*)
        port="$(port_of "$iface")"
        row "$ICON_ETHERNET" "Ethernet  ·  ${port:-$iface}" "$ACCENT"
        row "" "IP  $(ipconfig getifaddr "$iface" 2>/dev/null)"
        [ -n "$wifi_ip" ] && row "" "Wi-Fi also connected  ·  $wifi_ip"
        ;;
      *)
        row "$ICON_LOCK" "VPN  ·  $iface" "$ACCENT"
        if [ -n "$wifi_ip" ]; then row "" "via Wi-Fi  ·  $wifi_ip"; else row "" "via a wired connection"; fi
        ;;
    esac
    ;;

  battery)
    source "$CONFIG_DIR/plugins/battery_info.sh"
    battery_info
    [ -n "$BATT_PCT" ] || exit 0
    if [ "$BATT_AC" = true ]; then
      row "$ICON_BAT_CHARGING" "Power adapter  ·  ${BATT_PCT}%" "$GREEN"
    else
      row "$ICON_BAT_50" "Battery  ·  ${BATT_PCT}%" "$ACCENT"
    fi
    row "" "$BATT_STATUS"
    ;;

  caffeinate)
    source "$CONFIG_DIR/plugins/caffeinate.sh"
    if awake_running; then
      row "$ICON_COFFEE" "Keeping awake" "$AWAKE"
      row "" "Since ${AWAKE_SINCE:-?}  ·  click to allow sleep"
    else
      row "$ICON_COFFEE_OFF" "Sleep allowed" "$ICON_DIM"
      row "" "Click to keep the Mac and display awake"
    fi
    ;;

  layout)
    l="$(aerospace list-windows --focused --format '%{window-layout}' 2>/dev/null)"
    [ -z "$l" ] && l="$(aerospace list-workspaces --focused --format '%{workspace-root-container-layout}' 2>/dev/null)"
    case "$l" in
      h_tiles)     name="Tiles  ·  side by side" ;;
      v_tiles)     name="Tiles  ·  stacked" ;;
      h_accordion) name="Accordion  ·  horizontal" ;;
      v_accordion) name="Accordion  ·  vertical" ;;
      floating)    name="Floating" ;;
      *)           name="Layout" ;;
    esac
    row "" "$name"
    row "" "Click  ·  flip horizontal / vertical"
    row "" "Right-click  ·  accordion / tiles"
    ;;

  title)
    line="$(aerospace list-windows --focused --format '%{app-name}|%{window-title}' 2>/dev/null)"
    [ -n "$line" ] || exit 0
    app="${line%%|*}"; title="${line#*|}"
    title="${title% — $app}"; title="${title% - $app}"   # the heading already says it
    row "" "$app"
    if [ -n "$title" ]; then trunc "$title" 90; row "" "$T"; fi
    ;;

  ws.*)
    source "$CONFIG_DIR/plugins/icon_map.sh"
    ws="${KIND#ws.}"
    list="$(aerospace list-windows --workspace "$ws" --format '%{app-name}|%{window-title}' 2>/dev/null)"
    count=0
    [ -n "$list" ] && count="$(printf '%s\n' "$list" | wc -l | tr -d ' ')"
    name="Workspace $ws"; [ "$ws" = S ] && name="Scratchpad"
    case "$count" in
      0) row "" "$name  ·  empty" ;;
      1) row "" "$name  ·  1 window" ;;
      *) row "" "$name  ·  $count windows" ;;
    esac
    shown=0
    while IFS='|' read -r app title; do
      [ -z "$app" ] && continue
      if [ "$shown" -ge 6 ]; then row "" "+$((count - shown)) more"; break; fi
      text="$app"; [ -n "$title" ] && [ "$title" != "$app" ] && text="$app  ·  $title"
      trunc "$text" 56
      if [ "$APP_ICONS" = "on" ]; then icon_map "$app"; row "$APP_ICON" "$T"; else row "" "$T"; fi
      shown=$((shown + 1))
    done <<EOF
$list
EOF
    ;;

  *) exit 0 ;;
esac

# Hide the rows this tooltip didn't use.
tip_size "$PARENT"
for ((i = n; i < TIP_N; i++)); do args+=(--set "tip.$PARENT.$i" drawing=off); done

# Only draw if this is still the latest hover (dot → dot: a newer run takes over).
tip_token "$PARENT"
[ "$TOKEN" = "$NONCE" ] || exit 0
sketchybar "${args[@]}" --set "$PARENT" popup.drawing=on
: > "$TIP_DIR/tipopen.$PARENT"

# The mouse left while we were drawing: hide again.
tip_token "$PARENT"
case "$TOKEN" in exit.*) tip_close "$PARENT" ;; esac
exit 0
