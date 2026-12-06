#!/usr/bin/env bash
/lib/polkit-gnome/polkit-gnome-authentication-agent-1 &
swaync &
(
    sleep 0.6
    waybar
) &
sleep 1.2
kdeconnect-indicator &
nm-applet &
blueman-applet &
syncthingtray &
gnome-keyring-daemon -r -d &
gnome-calendar --gapplication-service &
gnome-clocks --gapplication-service &
sleep 1
(
    killall mpd
    mpd
    mpc clear
    mpc load all
    mpc random
    mpc repeat
    mpc shuffle
    mpd-mpris
    # mpDris2
) &
playerctld daemon &
#sleep 0.4;(nekoray &
#firefox &
#QT_QPA_PLATFORMTHEME=gtk3 telegram-desktop) &
gsettings set org.gnome.desktop.interface icon-theme 'Papirus' &
gsettings set org.gnome.desktop.interface cursor-theme 'elementary' &
import-gsettings &
/lib/kdeconnectd &
swayosd-server --top-margin=0.05 &
command -v cliphist >/dev/null && wl-paste --watch cliphist store &
hypridle &
