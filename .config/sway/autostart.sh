#!/usr/bin/env bash
# ============================================================================
# Sway Session Autostart (aligned with ~/.config/niri/autostart.sh)
# ============================================================================

# Polkit authentication agent & notification center
/lib/polkit-gnome/polkit-gnome-authentication-agent-1 &
swaync &

# Desktop ID. Portals are routed via
# ~/.config/xdg-desktop-portal/sway-portals.conf (RemoteDesktop →
# hypr-kdeconnect), and KDE Connect needs "sway" in its desktop allow-list or
# it falls back to the broken XTest plugin for remote input.
export XDG_CURRENT_DESKTOP=Sway
export XDG_DESKTOP_PORTAL_DIR="$HOME/.config/xdg-desktop-portal"
export KDE_CONNECT_ALLOWED_DESKTOPS=KDE,GNOME,Hyprland,sway,niri

# Status bar (Adwaita Dark GTK theme)
(
    sleep 0.6
    waybar
) &

# Desktop portal & tray applets
systemctl --user stop xdg-desktop-portal.service 2>/dev/null || true
/lib/xdg-desktop-portal-wlr -r &
systemctl --user restart xdg-desktop-portal.service xdg-desktop-portal-wlr.service 2>/dev/null &
sleep 1.2
kdeconnect-indicator &
nm-applet &
blueman-applet &
syncthingtray &
gnome-keyring-daemon -r -d &
gnome-calendar --gapplication-service &
gnome-clocks --gapplication-service &

# Music Player Daemon (MPD) + MPRIS bridge
sleep 1
(
    killall mpd 2>/dev/null || true
    mpd
    mpc clear
    mpc load all
    mpc random
    mpc repeat
    mpc shuffle
    mpd-mpris
) &
playerctld daemon &

# GTK / Cursor / Icon theme settings
gsettings set org.gnome.desktop.interface icon-theme 'Papirus' &
gsettings set org.gnome.desktop.interface cursor-theme 'elementary' &
gtk-theme-watcher &
import-gsettings &
/lib/kdeconnectd &

# OSD & Clipboard history
swayosd-server --top-margin=0.145 &
command -v cliphist >/dev/null && wl-paste --watch cliphist store &

# Per-window keyboard layout & idle management
swaykbdd &
sway-audio-idle-inhibit &
pkill -x swayidle 2>/dev/null || true
swayidle -w \
    timeout 1200 'pgrep -x gtklock >/dev/null || pgrep -x swaylock >/dev/null || ~/.config/sway/lock.sh' \
    timeout 1210 'if pgrep -x gtklock >/dev/null || pgrep -x swaylock >/dev/null; then swaymsg "output * power off"; fi' \
    resume 'swaymsg "output * power on"' \
    before-sleep '~/.config/sway/lock.sh' \
    lock '~/.config/sway/lock.sh' &
