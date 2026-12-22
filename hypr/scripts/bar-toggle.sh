#!/usr/bin/env bash
# Alterna entre Waybar y Quickshell (siempre deja una sola barra).
# El Tema 7 (aero) es exclusivo de Quickshell.
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"

# Serializa con los cambios de tema/barras.
if [[ -z "${THEME_SWITCH_LOCKED:-}" ]]; then
    export THEME_SWITCH_LOCKED=1
    exec flock -o -w 30 "${XDG_RUNTIME_DIR:-/tmp}/theme-switch.lock" "$0" "$@"
fi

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
        QS_THEME="$theme" nohup "$QS_BIN" -p "$CONFIG_DIR/quickshell/bar" >>"$LOG_FILE" 2>&1 &
    fi
}

# El Tema 0 (pinxie) no tiene barra alternativa: el atajo reinicia su barra y widgets.
if [[ "$theme" == "pinxie" ]]; then
    pkill -x waybar 2>/dev/null || true
    pkill -x quickshell 2>/dev/null || true
    sleep 0.3
    "$CONFIG_DIR/hypr/scripts/pinxie-session.sh" start >>"$LOG_FILE" 2>&1
    exit 0
fi

# El Tema 7 no tiene Waybar: el atajo solo reinicia su barra.
if [[ "$theme" == "aero" ]]; then
    pkill -x waybar 2>/dev/null || true
    pkill -x quickshell 2>/dev/null || true
    sleep 0.3
    start_quickshell
    "$CONFIG_DIR/hypr/scripts/music-shell.sh" start >>"$LOG_FILE" 2>&1 || true
setsid -f "$CONFIG_DIR/hypr/scripts/music-eq.sh" >/dev/null 2>&1 || true
    exit 0
fi

if pgrep -f "quickshell/bar" >/dev/null 2>&1; then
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

# Ventana de musica tematizada (temas 1-9)
"$CONFIG_DIR/hypr/scripts/music-shell.sh" start >>"$LOG_FILE" 2>&1 || true
