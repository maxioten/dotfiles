#!/usr/bin/env bash
# Arranca la barra correspondiente al tema activo, dejando una sola.
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"

CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE_FILE="$CONFIG_DIR/waybar/.current-theme"
LOG_FILE="${XDG_RUNTIME_DIR:-/tmp}/bar-start.log"
QS_BIN="$(command -v qs 2>/dev/null || command -v quickshell 2>/dev/null || true)"
[[ -z "$QS_BIN" && -x "$HOME/.local/bin/qs" ]] && QS_BIN="$HOME/.local/bin/qs"
AERO_CONFIG="$CONFIG_DIR/quickshell-aero"

theme="$(cat "$STATE_FILE" 2>/dev/null || echo orange)"

stop_bars() {
    pkill -x quickshell 2>/dev/null || true
    pkill -x waybar 2>/dev/null || true
    sleep 0.25
    pkill -9 -x quickshell 2>/dev/null || true
    pkill -9 -x waybar 2>/dev/null || true
}

stop_bars

if [[ "$theme" == "aero" ]]; then
    if [[ -z "$QS_BIN" || ! -f "$AERO_CONFIG/shell.qml" ]]; then
        echo "No se encontró Quickshell o $AERO_CONFIG/shell.qml" >>"$LOG_FILE"
        exit 1
    fi
    QS_THEME=aero nohup "$QS_BIN" -p "$AERO_CONFIG" >>"$LOG_FILE" 2>&1 &
elif [[ "$theme" == "pinxie" ]]; then
    # Tema 0: barra + widgets + fondo + helpers de pinxie (solo mientras el tema está activo).
    "$CONFIG_DIR/hypr/scripts/pinxie-session.sh" start >>"$LOG_FILE" 2>&1
else
    nohup waybar \
        -c "$CONFIG_DIR/waybar/config" \
        -s "$CONFIG_DIR/waybar/style.css" \
        >>"$LOG_FILE" 2>&1 &
fi

# Ventana de musica tematizada (temas 1-9; en pinxie el script no hace nada).
"$CONFIG_DIR/hypr/scripts/music-shell.sh" start >>"$LOG_FILE" 2>&1 || true

# Equalizer global (cute-eq): disponible en todos los temas (en pinxie tambien lo asegura pinxie-session).
setsid -f "$CONFIG_DIR/hypr/scripts/music-eq.sh" >/dev/null 2>&1 || true
