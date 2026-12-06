#!/bin/sh
# ============================================================================
# Re-apply layer_effects blocks from fx.conf to the running compositor.
# ============================================================================
# `layer_effects` blocks are config-only, so a `sway reload` does not resend
# them. `swaymsg layer_effects "<ns>" "<effect>"` takes one namespace plus one
# effect and IPC rejects multi-line commands, so this script flattens every
# block in fx.conf and sends each effect as its own call. Invoked from
# `exec_always` in conf.d/startup.conf. No-op under vanilla sway.
#
# Respects the caller's SWAYSOCK.
# ============================================================================

FX=${1:-$HOME/.config/sway/fx.conf}
[ -r "$FX" ] || exit 0

command -v swaymsg >/dev/null 2>&1 || exit 0

awk '
    /^layer_effects "/ {
        inb = 1
        ns = $0
        sub(/^layer_effects "/, "", ns)
        sub(/".*/, "", ns)
        next
    }
    inb && /^}/ { inb = 0; next }
    inb {
        effect = $0
        sub(/^[ \t]+/, "", effect)
        sub(/;[ \t]*$/, "", effect)
        if (effect == "") next
        printf "layer_effects \"%s\" %s\n", ns, effect
    }
' "$FX" |
    while IFS= read -r cmd; do
        swaymsg -q "$cmd" >/dev/null 2>&1
    done

exit 0
