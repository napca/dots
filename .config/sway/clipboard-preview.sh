#!/bin/sh
# Rofi preview handler for the clipboard history (Super+B).
# Receives the selected entry's ordinal (0-based) and re-renders just that
# line of cliphist, so image entries are shown as the actual image.
line=$(cliphist list | sed -n "$(( $1 + 1 ))p")
[ -n "$line" ] || exit 0
printf '%s\n' "$line" | cliphist decode
