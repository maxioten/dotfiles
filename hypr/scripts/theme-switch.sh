#!/usr/bin/env bash
# Cambia entre los temas de Waybar/Quickshell y aplica fondo + bordes.
# Uso: theme-switch.sh {1|2|3|4|5|6|7|8|9}
set -euo pipefail

WAYBAR_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/waybar"
THEMES_DIR="$WAYBAR_DIR/themes"
STATE_FILE="$WAYBAR_DIR/.current-theme"
WALL_SCRIPT="$HOME/.config/hypr/scripts/theme-wallpaper.sh"
COLORS_SCRIPT="$HOME/.config/hypr/scripts/theme-colors.sh"
START_BAR="$HOME/.config/hypr/scripts/start-bar.sh"
LOG_FILE="${XDG_RUNTIME_DIR:-/tmp}/waybar-theme.log"

case "${1:-}" in
    1|orange|naranja)    theme="orange" ;;
    2|cyan|celeste)      theme="cyan" ;;
    3|white|blanco)      theme="white" ;;
    4|red|berserk)       theme="red" ;;
    5|sertraline|stella) theme="sertraline" ;;
    6|madoka|madokamagica|homura) theme="madoka" ;;
    7|aero|windows7|win7) theme="aero" ;;
    8|blacksouls|black-souls|redhood) theme="blacksouls" ;;
    9|rezero|zero|rem|subaru) theme="rezero" ;;
    *)
        echo "Uso: $(basename "$0") {1|2|3|4|5|6|7|8|9}" >&2
        exit 1
        ;;
esac

if [[ "$theme" != "aero" ]]; then
    if [[ ! -f "$THEMES_DIR/$theme/config" || ! -f "$THEMES_DIR/$theme/style.css" ]]; then
        notify-send -a "Temas" "Error al cambiar de tema" "No existe el tema '$theme'." 2>/dev/null || true
        exit 1
    fi
fi

current="$(cat "$STATE_FILE" 2>/dev/null || echo orange)"
qs_running=0
waybar_running=0
pgrep -x quickshell >/dev/null 2>&1 && qs_running=1
pgrep -x waybar >/dev/null 2>&1 && waybar_running=1

# Mismo tema: no hacer nada si su barra ya está activa.
if [[ "$current" == "$theme" ]]; then
    if [[ "$theme" == "aero" ]]; then
        if (( qs_running )); then
            (( waybar_running )) && pkill -x waybar 2>/dev/null || true
            exit 0
        fi
    else
        if (( waybar_running )); then
            (( qs_running )) && pkill -x quickshell 2>/dev/null || true
            exit 0
        fi
        (( qs_running )) && exit 0
    fi
fi

# Aplicar fondo y colores solo cuando el tema realmente cambia.
if [[ "$current" != "$theme" ]]; then
    [[ -x "$WALL_SCRIPT" ]] && "$WALL_SCRIPT" "$theme" || true
    [[ -x "$COLORS_SCRIPT" ]] && "$COLORS_SCRIPT" "$theme" || true
fi

printf '%s\n' "$theme" > "$STATE_FILE"

if [[ "$theme" != "aero" ]]; then
    ln -sfn "themes/$theme/config" "$WAYBAR_DIR/config"
    ln -sfn "themes/$theme/style.css" "$WAYBAR_DIR/style.css"
fi

# Deja una sola barra: Waybar para 1-5, Quickshell Aero para el 7.
nohup "$START_BAR" >>"$LOG_FILE" 2>&1 &
