#!/usr/bin/env bash
# battery_info: one `pmset -g batt` call -> $BATT_PCT (empty if no battery),
# $BATT_AC (true/false), $BATT_STATUS ("3:41 remaining", "Fully charged", …).
# Shared by battery.sh (bar + click popup) and tooltip.sh (hover).
#   e.g. "80%; AC attached; not charging present: true"
#        "62%; discharging; 3:41 remaining present: true"
#        "45%; charging; (no estimate) present: true"

battery_info() {
  local batt info state eta
  batt="$(pmset -g batt)"
  BATT_PCT="$(printf '%s' "$batt" | grep -Eo '[0-9]+%' | head -1 | tr -d '%')"
  BATT_AC=false
  case "$batt" in *"AC Power"*) BATT_AC=true ;; esac

  info="$(printf '%s\n' "$batt" | sed -n 2p | cut -f2)"
  state="$(printf '%s' "$info" | cut -d';' -f2 | sed 's/^ *//')"
  eta="$(printf '%s' "$info" | grep -Eo '[0-9]+:[0-9]+' | head -1)"
  case "$state" in
    discharging)        BATT_STATUS="${eta:+$eta remaining}" ;;
    charging)           BATT_STATUS="${eta:+$eta until full}" ;;
    charged)            BATT_STATUS="Fully charged" ;;
    "finishing charge") BATT_STATUS="Finishing charge" ;;
    *)                  BATT_STATUS="Not charging" ;;
  esac
  [ -z "$BATT_STATUS" ] && BATT_STATUS="Estimating…"
}
