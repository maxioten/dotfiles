#!/usr/bin/env bash
# Aplica los colores de borde de las ventanas de Hyprland según el tema.
# Uso: theme-colors.sh [1|2|orange|cyan]
# Sin argumento lee el tema activo desde ~/.config/waybar/.current-theme.
set -euo pipefail

CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE_FILE="$CONFIG_DIR/waybar/.current-theme"

theme="${1:-}"
if [[ -z "$theme" ]]; then
    current="$(cat "$STATE_FILE" 2>/dev/null || echo orange)"
    case "$current" in
        pinxie|0|pixel|pixelroom|pixel-room) theme=0 ;;
        cyan|2) theme=2 ;;
        white|3) theme=3 ;;
        red|4) theme=4 ;;
        sertraline|5|stella) theme=5 ;;
        madoka|6|madokamagica|homura) theme=6 ;;
        aero|7|windows7|win7) theme=7 ;;
        blacksouls|8|black-souls|redhood) theme=8 ;;
        rezero|9|zero|rem|subaru) theme=9 ;;
        *) theme=1 ;;
    esac
fi

case "$theme" in
    0|pinxie|pixel|pixelroom|pixel-room)
        # pinxie: los bordes van apagados (border_size = 0 en su config); color solo por si se usan.
        active='{ colors = {"rgba(ff8fb1ff)", "rgba(c9a0ffff)"}, angle = 45 }'
        inactive='rgba(5a3646aa)'
        ;;
    1|orange|naranja)
        active='{ colors = {"rgba(ffb86cff)", "rgba(d3815bff)"}, angle = 45 }'
        inactive='rgba(8a5a44aa)'
        ;;
    2|cyan|celeste)
        active='{ colors = {"rgba(00e5ffff)", "rgba(0066ffff)"}, angle = 45 }'
        inactive='rgba(003b55aa)'
        ;;
    3|white|blanco)
        active='{ colors = {"rgba(f5f5f5ff)", "rgba(101010ff)"}, angle = 45 }'
        inactive='rgba(787878aa)'
        ;;
    4|red|berserk)
        active='{ colors = {"rgba(ff1a1aff)", "rgba(300000ff)"}, angle = 45 }'
        inactive='rgba(600000aa)'
        ;;
    5|sertraline|stella)
        active='{ colors = {"rgba(c2c1ffff)", "rgba(7171acff)"}, angle = 45 }'
        inactive='rgba(47464faa)'
        ;;
    6|madoka|madokamagica|homura)
        active='{ colors = {"rgba(ff8fd0ff)", "rgba(9b6cffff)"}, angle = 45 }'
        inactive='rgba(5a2a5faa)'
        ;;
    7|aero|windows7|win7)
        active='{ colors = {"rgba(9fdcffff)", "rgba(1e6fb8ff)"}, angle = 45 }'
        inactive='rgba(2e4f6daa)'
        ;;
    8|blacksouls|black-souls|redhood)
        active='{ colors = {"rgba(d33a4fff)", "rgba(5a0a12ff)"}, angle = 45 }'
        inactive='rgba(4a1018aa)'
        ;;
    9|rezero|zero|rem|subaru)
        active='{ colors = {"rgba(8cc8ffff)", "rgba(f2a35cff)"}, angle = 45 }'
        inactive='rgba(1e3350aa)'
        ;;
    *)
        echo "Uso: $(basename "$0") [1|2]" >&2
        exit 1
        ;;
esac

code="$(
    cat <<EOF
hl.config({
    general = {
        col = {
            active_border = $active,
            inactive_border = "$inactive",
        },
    },
})
EOF
)"

hyprctl eval "$code" >/dev/null 2>&1 || true
