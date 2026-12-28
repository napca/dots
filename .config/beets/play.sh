#!/bin/sh
# Play the contents of a beets-generated m3u playlist with mornye.
playlist="$1"
[ -n "$playlist" ] && [ -f "$playlist" ] || exit 1

playlist_dir=$(dirname "$playlist")
music_dir="$HOME/mus"

set --
while IFS= read -r line || [ -n "$line" ]; do
    # Strip CR and surrounding whitespace.
    line=$(printf '%s' "$line" | tr -d '\r')
    line=${line#"${line%%[![:space:]]*}"}
    line=${line%"${line##*[![:space:]]}"}

    # Skip blank lines and m3u directives/comments.
    case "$line" in
        ''|\#*) continue ;;
    esac

    # Handle file:// URIs.
    case "$line" in
        file://*) line=${line#file://} ;;
    esac

    # Resolve relative entries against the playlist directory (or the music dir).
    case "$line" in
        /*) ;;
        *)
            if [ -f "$playlist_dir/$line" ]; then
                line="$playlist_dir/$line"
            elif [ -f "$music_dir/$line" ]; then
                line="$music_dir/$line"
            else
                continue
            fi
            ;;
    esac

    [ -f "$line" ] || continue

    # Only pass audio formats; skip video and anything else.
    ext=$(printf '%s' "${line##*.}" | tr '[:upper:]' '[:lower:]')
    case "$ext" in
        mp3|flac|ogg|oga|opus|m4a|aac|wav|wma|aiff|aif|alac|ape|mka|mp2|ac3|dsf|dff)
            set -- "$@" "$line"
            ;;
    esac
done < "$playlist"

[ "$#" -gt 0 ] || exit 0

mornye "$@" >/dev/null 2>&1 &

# Clean up temporary playlists created by beets' play plugin.
rm -f /tmp/beets/beetsplug_play/*.m3u
