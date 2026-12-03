#!/usr/bin/env bash
# Reinicia la barra activa (Waybar, Quickshell del tema, o Aero del Tema 7).
set -euo pipefail

CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
LOG_FILE="${XDG_RUNTIME_DIR:-/tmp}/bar-restart.log"
STATE_FILE="$CONFIG_DIR/waybar/.current-theme"
QS_BIN="$(command -v qs 2>/dev/null || command -v quickshell 2>/dev/null || true)"
[[ -z "$QS_BIN" && -x "$HOME/.local/bin/qs" ]] && QS_BIN="$HOME/.local/bin/qs"
AERO_CONFIG="$CONFIG_DIR/quickshell-aero"
theme="$(cat "$STATE_FILE" 2>/dev/null || echo orange)"

target="waybar"
if [[ "$theme" == "aero" ]]; then
    target="aero"
elif pgrep -x quickshell >/dev/null 2>&1; then
    target="quickshell"
fi

pkill -x quickshell 2>/dev/null || true
pkill -x waybar 2>/dev/null || true
sleep 0.3

case "$target" in
    aero)
        if [[ -n "$QS_BIN" && -f "$AERO_CONFIG/shell.qml" ]]; then
            QS_THEME=aero nohup "$QS_BIN" -p "$AERO_CONFIG" >>"$LOG_FILE" 2>&1 &
        fi
        ;;
    quickshell)
        if [[ -n "$QS_BIN" ]]; then
            QS_THEME="$theme" nohup "$QS_BIN" -p "$CONFIG_DIR/quickshell" >>"$LOG_FILE" 2>&1 &
        fi
        ;;
    *)
        nohup waybar \
            -c "$CONFIG_DIR/waybar/config" \
            -s "$CONFIG_DIR/waybar/style.css" \
            >>"$LOG_FILE" 2>&1 &
        ;;
esac
