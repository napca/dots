#!/bin/sh
# Clipboard history picker (bound to $mod+b).
# Shows cliphist text and image entries in rofi with a preview pane; the
# preview handler decodes the selected entry, so images render instead of a
# "[Image] NxM ..." placeholder line.
#
# Enter     -> copy to CLIPBOARD and PRIMARY
# Alt+Enter -> copy to CLIPBOARD only
# Alt+v     -> paste the selected entry into rofi's search box
command -v cliphist >/dev/null || exit 0
command -v rofi >/dev/null || exit 0

here=$(cd -- "$(dirname -- "$0")" && pwd)

listing=$(mktemp) || exit 1
cliphist list > "$listing" || { rm -f "$listing"; exit 0; }

# Toggle wrapper if present, so Super+B also closes an open picker.
if command -v rofitoggle >/dev/null 2>&1; then
    rofi_cmd=rofitoggle
else
    rofi_cmd=rofi
fi

rofi_out=$($rofi_cmd -dmenu \
    -p "󰅌" \
    -show-icons \
    -multi-select \
    -separator-style none \
    -display-columns 1 \
    -format i \
    -kb-custom-1 Alt+Return \
    -preview-cmd "sh '$here/clipboard-preview.sh'" \
    -preview-window "right:45%" < "$listing")
status=$?
# Only accept output that is nothing but ordinals.
entries=$(printf '%s\n' "$rofi_out" | grep -E '^[0-9]+([[:space:]]+[0-9]+)*$')

case $status in
    1) rm -f "$listing"; exit 0 ;;   # cancelled
esac
[ -n "$entries" ] || { rm -f "$listing"; exit 0; }

copied=$(mktemp) || { rm -f "$listing"; exit 1; }
for entry in $entries; do
    case $entry in
        ''|*[!0-9]*) continue ;;
    esac
    sed -n "$((entry + 1))p" "$listing" | cliphist decode >> "$copied"
done

if [ -s "$copied" ]; then
    # CLIPBOARD first (Ctrl+V / Shift+Insert / Ctrl+Shift+V).
    wl-copy < "$copied"
    # PRIMARY as well, so middle-click selection paste works. Alt+Enter
    # (custom-1, exit status 10) leaves PRIMARY alone.
    [ "$status" = 10 ] || wl-copy --primary < "$copied"
fi

rm -f "$copied" "$listing"
