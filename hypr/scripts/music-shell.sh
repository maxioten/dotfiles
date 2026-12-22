#!/usr/bin/env bash
# Shell de la ventana de música (estilo pinxie, tematizada) para los temas 1-9.
# El tema 0 (pinxie) ya la trae dentro de su shell overview.
# Uso: music-shell.sh start|stop|restart
set -uo pipefail
export PATH="$HOME/.local/bin:$PATH"

STATE_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/waybar/.current-theme"
LOG_FILE="${XDG_RUNTIME_DIR:-/tmp}/music-shell.log"
EGL_ENV="MALLOC_CONF=background_thread:true,dirty_decay_ms:1000,muzzy_decay_ms:0,narenas:2"
MESA_ENV="__EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json"
QS="$HOME/.local/bin/qs"

theme="$(cat "$STATE_FILE" 2>/dev/null || echo orange)"

stop_music() { pkill -f "qs -c music" 2>/dev/null || true; }

start_music() {
    [[ "$theme" == "pinxie" ]] && return 0
    pgrep -xf "qs -c music -d" >/dev/null && return 0
    setsid -f env $EGL_ENV $MESA_ENV "$QS" -c music -d >>"$LOG_FILE" 2>&1
}

case "${1:-start}" in
    start)   start_music ;;
    stop)    stop_music ;;
    restart) stop_music; sleep 0.2; start_music ;;
    *) echo "Uso: $(basename "$0") start|stop|restart" >&2; exit 2 ;;
esac
