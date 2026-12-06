#!/usr/bin/env bash
# Pause all media players & close notification center before locking
playerctl -a pause 2>/dev/null || true
mpc pause >/dev/null 2>&1 || true
swaync-client -cp 2>/dev/null || true

# Trigger niri screen transition and launch gtklock if not already active
niri msg action do-screen-transition
pgrep -x gtklock >/dev/null || gtklock -d
