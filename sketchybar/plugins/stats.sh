#!/usr/bin/env bash
# CPU %, CPU sparkline, CPU temperature and memory, drawn by one hidden `stats`
# item from one helpers/stats run (compiled by sketchybarrc) and one sketchybar
# call. The visible items only handle hover/click (hover.sh + click_script).
#
# Without the helper (no Xcode CLT to build it): CPU falls back to ps (a decaying
# average, so it lags), memory to sysctl, and the temperature stays hidden.

source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/plugins/alert.sh"

RUNDIR="${SKETCHYBAR_RUNDIR:-$(getconf DARWIN_USER_TEMP_DIR)sketchybar}"
HELPER="$CONFIG_DIR/helpers/stats"
umask 077

cpu="" temp="" mem=""
[ -x "$HELPER" ] && read -r cpu temp mem <<EOF
$("$HELPER" "$RUNDIR/cpu.ticks" 2>/dev/null)
EOF

num() { case "$1" in '' | *[!0-9]*) return 1 ;; esac; }

if ! num "$cpu"; then
  ncpu="${NCPU:-$(sysctl -n hw.ncpu)}"   # passed in by sketchybarrc
  cpu="$(ps -A -o %cpu= | awk -v n="$ncpu" '{ s += $1 } END { v = s / n; if (v > 100) v = 100; printf "%d", v }')"
fi
if ! num "$mem"; then
  free="$(sysctl -n kern.memorystatus_level 2>/dev/null)"
  num "$free" && mem=$((100 - free))
fi

level() { # value warn crit -> $color
  if [ "$1" -ge "$3" ]; then color=$RED
  elif [ "$1" -ge "$2" ]; then color=$YELLOW
  else color=$ICON_DIM
  fi
}

args=()

# CPU + sparkline (the graph takes 0-1; the line is accent-blue unless loaded)
if num "$cpu"; then
  level "$cpu" 50 80
  graph=$color; [ "$color" = "$ICON_DIM" ] && graph=$ACCENT
  printf -v frac '%d.%02d' $((cpu / 100)) $((cpu % 100))
  args+=(--set cpu icon.color=$color label="${cpu}%"
         --set cpu.graph graph.color=$graph graph.fill_color="0x33${graph#0xff}"
         --push cpu.graph "$frac")
fi

# Temperature (hidden if the sensors can't be read)
if num "$temp"; then
  level "$temp" 70 85
  args+=(--set cpu_temp drawing=on icon.color=$color label="${temp}°C")
else
  args+=(--set cpu_temp drawing=off)
fi

# Memory
if num "$mem"; then
  level "$mem" 70 85
  args+=(--set memory icon.color=$color label="${mem}%")
fi

[ "${#args[@]}" -gt 0 ] && sketchybar "${args[@]}"
printf '%s %s %s\n' "${cpu:--}" "${temp:--}" "${mem:--}" > "$RUNDIR/stats.last"   # for the hover tooltips

# Red status-island edge while something is critical (alert.sh only calls
# sketchybar when the island's state flips).
if num "$temp" && [ "$temp" -ge 85 ]; then island_alert temp on; else island_alert temp off; fi
if num "$mem" && [ "$mem" -ge 85 ]; then island_alert memory on; else island_alert memory off; fi
