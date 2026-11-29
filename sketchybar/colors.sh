#!/usr/bin/env bash
# Tokyo Night palette (https://github.com/folke/tokyonight.nvim) as 0xAARRGGBB

export BLACK=0xff15161e
export BG=0xd91a1b26          # bar islands (85% opaque)
export BG_HOVER=0xe6292e42    # island under the mouse
export BG_FLASH=0xd9414868    # brief flash when an island is clicked
export BG_POPUP=0xd91a1b26    # popups (85%, frosted by popup.blur_radius)
export BG_SOLID=0xff1a1b26
export BG_HIGHLIGHT=0xff292e42
export BORDER=0xff414868
export COMMENT=0xff565f89
export FG=0xffc0caf5
export FG_DARK=0xffa9b1d6

export BLUE=0xff7aa2f7
export CYAN=0xff7dcfff
export TEAL=0xff73daca
export GREEN=0xff9ece6a
export YELLOW=0xffe0af68
export ORANGE=0xffff9e64
export RED=0xfff7768e
export MAGENTA=0xffbb9af7
export PURPLE=0xff9d7cd8

export TRANSPARENT=0x00000000

# Glass look: hairline light edge + soft shadow (islands and popups)
export EDGE=0x14c0caf5        # FG at 8%: barely-there rim
export EDGE_HOVER=0x40c0caf5  # FG at 25%
export SHADOW=0x66000000      # black at 40%
export DIVIDER=0x1fc0caf5     # FG at 12%: separators inside an island
export ALERT_EDGE=0xccf7768e  # RED at 80%: status island edge while something is critical

# Semantic
export ACCENT=$BLUE
# Workspace dots
export WS_ACTIVE_BG=$BLUE         # focused: stretched into a pill
export WS_VISIBLE_BG=$FG_DARK     # on screen on the other monitor
export WS_INACTIVE_BG=$COMMENT    # occupied, not on screen
export WS_HOVER_BG=$FG
export WS_SPECIAL_BG=0x99bb9af7   # the S (scratchpad) workspace: MAGENTA at 60%
export WS_SPECIAL_VISIBLE_BG=$MAGENTA
# App icons next to the dots
export WS_ICON_ACTIVE=$FG
export WS_ICON_VISIBLE=$FG_DARK
export WS_ICON_INACTIVE=0x99a9b1d6   # FG_DARK at 60%

# Status icons are monochrome; colour only means something (warning, charging, muted).
export ICON_DIM=$FG_DARK
export AWAKE=$YELLOW              # keep-awake (idle inhibitor) is on
