#!/usr/bin/env bash
# ============================================================================
# Sway Screen Lock Script (aligned with ~/.config/niri/lock.sh)
# ============================================================================

# Pause all media players & close notification center before locking
playerctl -a pause 2>/dev/null || true
mpc pause >/dev/null 2>&1 || true
swaync-client -cp 2>/dev/null || true

# Launch gtklock if available, otherwise fall back to swaylock
if command -v gtklock >/dev/null 2>&1; then
    pgrep -x gtklock >/dev/null || gtklock -d
else
    pgrep -x swaylock >/dev/null || swaylock -k -c 101010
fi
