#!/usr/bin/env bash
# Arranca la barra correspondiente al tema activo, dejando una sola.
set -euo pipefail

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
else
    nohup waybar \
        -c "$CONFIG_DIR/waybar/config" \
        -s "$CONFIG_DIR/waybar/style.css" \
        >>"$LOG_FILE" 2>&1 &
fi
