#!/bin/sh
# Clipboard history picker (bound to $mod+b): cliphist + rofi.
# Text entries wrap their full text across their cell; image entries show a
# large centered cached thumbnail.
# Search uses rofi's fuzzy matching.
#
# Enter     -> copy to CLIPBOARD and PRIMARY
# Alt+Enter -> copy to CLIPBOARD only
command -v cliphist >/dev/null 2>&1 || exit 0
rofi_bin="$HOME/.local/bin/rofi"
[ -x "$rofi_bin" ] || rofi_bin=$(command -v rofi) || exit 0

# Toggle: pressing the shortcut again while the picker is open closes it.
if pkill -x rofi 2>/dev/null; then
    exit 0
fi

theme="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/themes/adwaita-dark-clipboard.rasi"
thumb_dir="${XDG_CACHE_HOME:-$HOME/.cache}/cliphist/thumbs-512"
mkdir -p "$thumb_dir" || exit 1

list_file=$(mktemp) || exit 1
entries=$(mktemp) || { rm -f "$list_file"; exit 1; }
ids_file=$(mktemp) || { rm -f "$list_file" "$entries"; exit 1; }
thumb_names=$(mktemp) || { rm -f "$list_file" "$entries" "$ids_file"; exit 1; }
cleanup() { rm -f "$list_file" "$entries" "$ids_file" "$thumb_names" ${data:+"$data"}; }
trap cleanup EXIT

cliphist list > "$list_file" 2>/dev/null || exit 0

# Drop thumbnails for entries that are no longer in cliphist.
for thumb in "$thumb_dir"/*; do
    [ -e "$thumb" ] || continue
    printf '%s\n' "$thumb"
done | awk -F '\t' '
    FILENAME == ARGV[1] { active[$1] = 1; next }
    {
        name = $0
        sub(/.*\//, "", name)
        id = name
        sub(/\..*/, "", id)
        if (id !~ /^[0-9]+$/ || !(id in active)) print $0
    }
' "$list_file" - | while IFS= read -r stale; do
    rm -f "$stale"
done

# Generate thumbnails only for new clipboard images; cached ones are reused.
awk '
    {
        tab = index($0, "\t")
        if (tab == 0) next
        id = substr($0, 1, tab - 1)
        preview = substr($0, tab + 1)
        if (preview !~ /\[\[ binary data/) next
        ext = "png"
        if (index(preview, "webp") > 0) ext = "webp"
        else if (index(preview, "jpeg") > 0 || index(preview, "jpg") > 0) ext = "jpg"
        print id "\t" ext
    }
' "$list_file" | while IFS="$(printf '\t')" read -r id ext; do
    case $id in ''|*[!0-9]*) continue ;; esac
    thumb="$thumb_dir/$id.$ext"
    [ -s "$thumb" ] && continue
    tmp="$thumb.tmp"
    if cliphist decode "$id" > "$tmp" 2>/dev/null && [ -s "$tmp" ]; then
        converted=0
        if command -v magick >/dev/null 2>&1; then
            magick "$tmp" -thumbnail '512x512>' "$tmp.thumb.$ext" 2>/dev/null && converted=1
        elif command -v convert >/dev/null 2>&1; then
            convert "$tmp" -thumbnail '512x512>' "$tmp.thumb.$ext" 2>/dev/null && converted=1
        fi
        if [ "$converted" = 1 ] && [ -s "$tmp.thumb.$ext" ]; then
            mv -f "$tmp.thumb.$ext" "$thumb"
        else
            mv -f "$tmp" "$thumb"
        fi
    fi
    rm -f "$tmp" "$tmp.thumb.$ext"
done

ls -1 "$thumb_dir" > "$thumb_names" 2>/dev/null || :

# Build rofi's dmenu input and the parallel id list in one pass. Text rows
# have no icon, carry the "active" state (so the theme hides the icon widget),
# and are shortened only by cliphist's preview when possible; truncated
# previews are decoded so the whole text can wrap. Image rows get rofi's icon
# extra pointing at a cached thumbnail. Rofi's dmenu extras syntax is:
# text NUL key US value.
awk -v out_e="$entries" -v out_ids="$ids_file" -v thumb_dir="$thumb_dir" '
    function clean(s) {
        gsub(/[\t\r\n]/, " ", s)
        gsub(/[[:cntrl:]]/, " ", s)
        gsub(/[[:space:]]+/, " ", s)
        sub(/^ /, "", s)
        sub(/ $/, "", s)
        return s
    }
    function fulltext(id,    cmd, line, out) {
        cmd = "cliphist decode " id " 2>/dev/null | head -c 4096"
        out = ""
        while ((cmd | getline line) > 0) {
            out = out " " line
        }
        close(cmd)
        return clean(out)
    }
    FILENAME == ARGV[1] { thumbs[$0] = 1; next }
    {
        tab = index($0, "\t")
        if (tab == 0) next
        id = substr($0, 1, tab - 1)
        if (id !~ /^[0-9]+$/) next
        preview = substr($0, tab + 1)
        if (preview ~ /\[\[ binary data/) {
            ext = "png"
            if (index(preview, "webp") > 0) ext = "webp"
            else if (index(preview, "jpeg") > 0 || index(preview, "jpg") > 0) ext = "jpg"
            name = id "." ext
            if (name in thumbs) {
                line = preview
                sub(/^\[\[ binary data[[:space:]]*/, "", line)
                sub(/[[:space:]]*\]\]$/, "", line)
                line = clean(line)
                if (length(line) > 60) line = substr(line, 1, 60)
                printf "%s%cicon%c%s\n", line, 0, 31, thumb_dir "/" name > out_e
                print id > out_ids
                next
            }
        }
        line = clean(preview)
        if (line ~ /…$/ || length(line) >= 90) {
            decoded = fulltext(id)
            if (decoded != "") line = decoded
        }
        if (line == "") next
        printf "%s%cactive%ctrue\n", line, 0, 31 > out_e
        print id > out_ids
    }
' "$thumb_names" "$list_file"

[ -s "$entries" ] || exit 0

rofi_args="-dmenu -p 󰅌 -show-icons -i -no-custom -format i -kb-custom-1 Alt+Return"
if [ -r "$theme" ]; then
    rofi_out=$("$rofi_bin" $rofi_args -theme "$theme" < "$entries")
else
    rofi_out=$("$rofi_bin" $rofi_args < "$entries")
fi
status=$?
case $status in
    1) exit 0 ;;
    0|10) ;;
    *) exit 0 ;;
esac

choice=$rofi_out
case $choice in ''|*[!0-9]*) exit 0 ;; esac

# Rofi's -format i returns the 0-based input line, so the id is read from
# the parallel list built while creating the entries.
id=$(awk -v n="$choice" 'NR == n + 1 { print; exit }' "$ids_file")
case $id in ''|*[!0-9]*) exit 0 ;; esac

data=$(mktemp) || exit 1
if cliphist decode "$id" > "$data" 2>/dev/null && [ -s "$data" ]; then
    # CLIPBOARD first (Ctrl+V / Shift+Insert / Ctrl+Shift+V).
    wl-copy < "$data"
    # PRIMARY as well, so middle-click paste works. Alt+Enter leaves PRIMARY alone.
    [ "$status" = 10 ] || wl-copy --primary < "$data"
fi
