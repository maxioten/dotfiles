#!/usr/bin/env bash
# Alterna entre Waybar y Quickshell (siempre deja una sola barra).
# El Tema 7 (aero) es exclusivo de Quickshell.
set -euo pipefail

CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
LOG_FILE="${XDG_RUNTIME_DIR:-/tmp}/bar-toggle.log"
STATE_FILE="$CONFIG_DIR/waybar/.current-theme"
QS_BIN="$(command -v qs 2>/dev/null || command -v quickshell 2>/dev/null || true)"
[[ -z "$QS_BIN" && -x "$HOME/.local/bin/qs" ]] && QS_BIN="$HOME/.local/bin/qs"
AERO_CONFIG="$CONFIG_DIR/quickshell-aero"
theme="$(cat "$STATE_FILE" 2>/dev/null || echo orange)"

start_waybar() {
    nohup waybar \
        -c "$CONFIG_DIR/waybar/config" \
        -s "$CONFIG_DIR/waybar/style.css" \
        >>"$LOG_FILE" 2>&1 &
}

start_quickshell() {
    if [[ -z "$QS_BIN" ]]; then
        echo "No se encontró qs/quickshell." >>"$LOG_FILE"
        return 1
    fi
    if [[ "$theme" == "aero" ]]; then
        QS_THEME=aero nohup "$QS_BIN" -p "$AERO_CONFIG" >>"$LOG_FILE" 2>&1 &
    else
        QS_THEME="$theme" nohup "$QS_BIN" -p "$CONFIG_DIR/quickshell" >>"$LOG_FILE" 2>&1 &
    fi
}

# El Tema 7 no tiene Waybar: el atajo solo reinicia su barra.
if [[ "$theme" == "aero" ]]; then
    pkill -x waybar 2>/dev/null || true
    pkill -x quickshell 2>/dev/null || true
    sleep 0.3
    start_quickshell
    exit 0
fi

if pgrep -x quickshell >/dev/null 2>&1; then
    pkill -x quickshell 2>/dev/null || true
    pkill -x waybar 2>/dev/null || true
    sleep 0.3
    start_waybar
else
    pkill -x quickshell 2>/dev/null || true
    pkill -x waybar 2>/dev/null || true
    sleep 0.3
    start_quickshell
fi
