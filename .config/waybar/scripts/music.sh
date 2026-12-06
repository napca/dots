#!/usr/bin/env bash
set -u

ensure_playerctld() {
    pgrep -x playerctld >/dev/null 2>&1 || playerctld daemon >/dev/null 2>&1 || true
}

pctl() {
    if pgrep -x playerctld >/dev/null 2>&1; then
        playerctl -p playerctld "$@"
    else
        playerctl "$@"
    fi
}

has_player() {
    pctl status >/dev/null 2>&1
}

player_icon() {
    case "${1:-}" in
        mpd*) echo "󰝚" ;;
        spotify*) echo "" ;;
        firefox*|librewolf*) echo "󰈹" ;;
        chromium*|chrome*|brave*) echo "󰖟" ;;
        mpv*|vlc*) echo "󰕼" ;;
        kdeconnect*) echo "󰄜" ;;
        *) echo "󰎆" ;;
    esac
}

emit_json() {
    local text="$1"
    local cls="${2:-}"
    local tooltip="${3:-}"
    printf '{"text":"%s","class":"%s","tooltip":"%s"}\n' "$text" "$cls" "$tooltip"
}

focus_player() {
    local players active_player name track_title win_id
    players="$(playerctl -l 2>/dev/null || true)"
    [ -n "$players" ] || return 0
    active_player="${players%%$'\n'*}"
    name="${active_player%%.*}"
    name="${name,,}"
    track_title="$(pctl metadata title 2>/dev/null || true)"

    command -v niri >/dev/null 2>&1 || return 0
    win_id="$(
        niri msg -j windows 2>/dev/null | python3 -c '
import json, sys

player = sys.argv[1].lower()
title = sys.argv[2].lower()

try:
    windows = json.load(sys.stdin)
except Exception:
    sys.exit(0)

aliases = {
    "mpd": ["ncmpcpp", "rmpc", "cantata", "mpd"],
    "chrome": ["google-chrome", "chrome"],
}
candidates = aliases.get(player, [player])

def app_matches(win):
    app = (win.get("app_id") or "").lower()
    wtitle = (win.get("title") or "").lower()
    if player == "mpd":
        return any(c in app or c in wtitle for c in candidates)
    return any(c in app for c in candidates)

# 1. Exact player app + track title match (e.g. multiple browser windows)
if title:
    for w in windows:
        if app_matches(w) and title in (w.get("title") or "").lower():
            print(w["id"])
            sys.exit(0)

# 2. Any matching player window
for w in windows:
    if app_matches(w):
        print(w["id"])
        sys.exit(0)

# 3. Fallback: window title contains player name
for w in windows:
    if player in (w.get("title") or "").lower():
        print(w["id"])
        sys.exit(0)
' "$name" "$track_title"
    )"

    if [ -n "$win_id" ]; then
        niri msg action focus-window --id "$win_id" >/dev/null 2>&1 || true
    fi
}

ensure_playerctld

case "${1:-}" in
    player)
        if ! has_player; then
            emit_json ""
            exit 0
        fi
        players="$(playerctl -l 2>/dev/null || true)"
        if [ -z "$players" ]; then
            emit_json ""
            exit 0
        fi
        active_player="${players%%$'\n'*}"
        name="${active_player%%.*}"
        name="${name:-media}"
        count="$(printf '%s\n' "$players" | wc -l)"
        icon="$(player_icon "$name")"
        if [ "$count" -gt 1 ]; then
            emit_json "$icon" "multiple" "Player: $name ($count active — click to switch)"
        else
            emit_json "$icon" "single" "Player: $name"
        fi
        ;;
    prev)
        if has_player; then
            emit_json "󰒮" "active" "Previous track"
        else
            emit_json ""
        fi
        ;;
    next)
        if has_player; then
            emit_json "󰒭" "active" "Next track"
        else
            emit_json ""
        fi
        ;;
    play)
        status="$(pctl status 2>/dev/null || true)"
        case "$status" in
            Playing) emit_json "󰏤" "playing" "Pause" ;;
            Paused|Stopped) emit_json "󰐊" "paused" "Play" ;;
            *) emit_json "" ;;
        esac
        ;;
    shuffle)
        if ! has_player; then
            emit_json ""
            exit 0
        fi
        shuffle="$(pctl shuffle 2>/dev/null || echo "Off")"
        if [ "$shuffle" = "On" ]; then
            emit_json "󰒝" "on" "Shuffle: On"
        else
            emit_json "󰒝" "off" "Shuffle: Off"
        fi
        ;;
    repeat)
        if ! has_player; then
            emit_json ""
            exit 0
        fi
        loop="$(pctl loop 2>/dev/null || echo "None")"
        case "$loop" in
            Playlist) emit_json "󰑖" "playlist" "Repeat: Playlist" ;;
            Track) emit_json "󰑘" "track" "Repeat: Track" ;;
            *) emit_json "󰑖" "none" "Repeat: Off" ;;
        esac
        ;;
    action)
        case "${2:-}" in
            switch-next)
                playerctld shift >/dev/null 2>&1 || true
                ;;
            switch-prev)
                playerctld unshift >/dev/null 2>&1 || true
                ;;
            focus)
                focus_player
                ;;
            previous|next|play-pause)
                pctl "${2}" >/dev/null 2>&1 || true
                ;;
            shuffle)
                pctl shuffle Toggle >/dev/null 2>&1 || true
                ;;
            repeat)
                loop="$(pctl loop 2>/dev/null || echo "None")"
                case "$loop" in
                    None) next_loop="Playlist" ;;
                    Playlist) next_loop="Track" ;;
                    *) next_loop="None" ;;
                esac
                pctl loop "$next_loop" >/dev/null 2>&1 || true
                ;;
        esac
        pkill -RTMIN+8 waybar >/dev/null 2>&1 || true
        ;;
esac
