#!/usr/bin/env bash
# Hover tooltips (Waybar-style). Sourced by hover.sh and workspace_mouse.sh.
#
#   tip_enter <parent> <kind>   mouse entered: show <parent>'s tooltip after a short
#                               delay (at once if it is already open, e.g. dot → dot)
#   tip_exit  <parent>          mouse left: hide it shortly after, unless the mouse
#                               re-entered something with the same tooltip
#   tip_hide  <parent>          hide now (a click opens a menu or an app instead)
#
# Each parent has a token file; every enter/exit writes a new token, and a delayed
# job only acts if the token is still the one it was started with. So passing
# across the bar never opens anything, and moving between items that share a
# tooltip (cpu → graph → temp, date → clock) keeps it open without flicker.
# Tokens start with "enter." or "exit." so tooltip.sh can tell, after drawing,
# whether the mouse left while it was working (then it hides again).
# A "pinned.<parent>" file (calendar opened by a click) keeps exits from hiding it.

TIP_DIR="${SKETCHYBAR_RUNDIR:-$(getconf DARWIN_USER_TEMP_DIR)sketchybar}"
TIP_DELAY=0.4

tip_token() { # parent -> $TOKEN
  TOKEN=""
  [ -f "$TIP_DIR/tip.$1" ] && IFS= read -r TOKEN < "$TIP_DIR/tip.$1"
}

tip_enter() {
  local parent="$1" kind="$2" nonce="enter.$$.$RANDOM" delay=$TIP_DELAY
  mkdir -m 700 -p "$TIP_DIR"
  printf '%s\n' "$nonce" > "$TIP_DIR/tip.$parent"
  [ -e "$TIP_DIR/tipopen.$parent" ] && delay=0
  (
    [ "$delay" = 0 ] || sleep "$delay"
    tip_token "$parent"
    [ "$TOKEN" = "$nonce" ] || exit 0
    PARENT="$parent" KIND="$kind" NONCE="$nonce" exec "$CONFIG_DIR/plugins/tooltip.sh"
  ) >/dev/null 2>&1 &
}

tip_exit() {
  local parent="$1" nonce="exit.$$.$RANDOM"
  mkdir -m 700 -p "$TIP_DIR"
  printf '%s\n' "$nonce" > "$TIP_DIR/tip.$parent"   # also cancels a pending show
  [ -e "$TIP_DIR/tipopen.$parent" ] || return 0
  (
    sleep 0.15
    tip_token "$parent"
    [ "$TOKEN" = "$nonce" ] || exit 0
    [ -e "$TIP_DIR/pinned.$parent" ] && exit 0
    tip_close "$parent"
  ) >/dev/null 2>&1 &
}

tip_hide() {
  printf '%s\n' "exit.$$.$RANDOM" > "$TIP_DIR/tip.$1" 2>/dev/null
  [ -e "$TIP_DIR/tipopen.$1" ] && tip_close "$1"
}

tip_close() {
  rm -f "$TIP_DIR/tipopen.$1" "$TIP_DIR/pinned.$1"
  sketchybar --set "$1" popup.drawing=off
}
