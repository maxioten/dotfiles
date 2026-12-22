#!/usr/bin/env bash
# Cambia entre los temas de Waybar/Quickshell/pinxie y aplica fondo + bordes.
# Uso: theme-switch.sh {0|1|2|3|4|5|6|7|8|9}
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"

# Serializa los cambios de tema (evita carreras si se aprietan varios atajos seguidos).
if [[ -z "${THEME_SWITCH_LOCKED:-}" ]]; then
    export THEME_SWITCH_LOCKED=1
    exec flock -o -w 30 "${XDG_RUNTIME_DIR:-/tmp}/theme-switch.lock" "$0" "$@"
fi

WAYBAR_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/waybar"
THEMES_DIR="$WAYBAR_DIR/themes"
STATE_FILE="$WAYBAR_DIR/.current-theme"
WALL_SCRIPT="$HOME/.config/hypr/scripts/theme-wallpaper.sh"
COLORS_SCRIPT="$HOME/.config/hypr/scripts/theme-colors.sh"
START_BAR="$HOME/.config/hypr/scripts/start-bar.sh"
PIXNIE_SESSION="$HOME/.config/hypr/scripts/pinxie-session.sh"
LOG_FILE="${XDG_RUNTIME_DIR:-/tmp}/waybar-theme.log"

case "${1:-}" in
    0|pinxie|pixel|pixelroom|pixel-room) theme="pinxie" ;;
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
        echo "Uso: $(basename "$0") {0|1|2|3|4|5|6|7|8|9}" >&2
        exit 1
        ;;
esac

if [[ "$theme" != "aero" && "$theme" != "pinxie" ]]; then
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

# Equalizer global (cute-eq): disponible en todos los temas. Si no esta, se arranca en segundo plano.
setsid -f "$HOME/.config/hypr/scripts/music-eq.sh" >/dev/null 2>&1 || true

# Mismo tema: no hacer nada si su barra ya está activa.
if [[ "$current" == "$theme" ]]; then
    if [[ "$theme" == "aero" ]]; then
        # Aero activo = su taskbar de quickshell (no cuenta el shell de musica)
        if pgrep -f "quickshell-aero" >/dev/null 2>&1; then
            (( waybar_running )) && pkill -x waybar 2>/dev/null || true
            "$HOME/.config/hypr/scripts/music-shell.sh" start >>"$LOG_FILE" 2>&1 || true
            exit 0
        fi
    elif [[ "$theme" == "pinxie" ]]; then
        # pinxie: activo si su barra (overview) responde
        if qs -c overview ipc call bar status >/dev/null 2>&1; then
            (( waybar_running )) && pkill -x waybar 2>/dev/null || true
            exit 0
        fi
    else
        # Waybar activo (el shell de musica tambien es quickshell: no matarlo)
        if (( waybar_running )); then
            "$HOME/.config/hypr/scripts/music-shell.sh" start >>"$LOG_FILE" 2>&1 || true
            exit 0
        fi
    fi
fi

# Salir de pinxie: apagar sus helpers/servicios (solo viven en el Tema 0).
if [[ "$current" == "pinxie" && "$theme" != "pinxie" ]]; then
    [[ -x "$PIXNIE_SESSION" ]] && "$PIXNIE_SESSION" stop || true
fi

# Aplicar fondo y colores solo cuando el tema realmente cambia.
if [[ "$current" != "$theme" ]]; then
    [[ -x "$WALL_SCRIPT" ]] && "$WALL_SCRIPT" "$theme" || true
    [[ -x "$COLORS_SCRIPT" ]] && "$COLORS_SCRIPT" "$theme" || true
fi

printf '%s\n' "$theme" > "$STATE_FILE"

if [[ "$theme" != "aero" && "$theme" != "pinxie" ]]; then
    ln -sfn "themes/$theme/config" "$WAYBAR_DIR/config"
    ln -sfn "themes/$theme/style.css" "$WAYBAR_DIR/style.css"
fi

# Al entrar o salir de pinxie cambia la config de Hyprland activa (ver hyprland.lua): recargar.
if [[ "$theme" == "pinxie" || "$current" == "pinxie" ]]; then
    hyprctl reload >/dev/null 2>&1 || true
fi

# Deja una sola barra: Waybar para 1-6/8/9, Quickshell Aero para el 7, pinxie para el 0.
"$START_BAR" >>"$LOG_FILE" 2>&1
