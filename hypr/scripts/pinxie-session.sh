#!/usr/bin/env bash
# Arranca / apaga todo lo que vive solo en el Tema 0 (pinxie):
# equalizer, idle/lock propio, barra + widgets + fondo (quickshell), servicios y helpers.
# Uso: pinxie-session.sh start|stop
set -uo pipefail
export PATH="$HOME/.local/bin:$PATH"

CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/pinxie-theme"
LOG_FILE="${XDG_RUNTIME_DIR:-/tmp}/pinxie-session.log"
EGL_ENV="MALLOC_CONF=background_thread:true,dirty_decay_ms:1000,muzzy_decay_ms:0,narenas:2"
MESA_ENV="__EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json"
QS="$HOME/.local/bin/qs"

mkdir -p "$STATE_DIR"

start_pinxie() {
    # 0) las notificaciones del tema 0 las dibuja el shell (CuteNotes), no mako
    pkill -x mako 2>/dev/null || true

    # 1) primero las shells: la barra y los widgets aparecen enseguida
    if ! pgrep -xf "qs -c meter -d" >/dev/null; then
        setsid -f env $EGL_ENV $MESA_ENV "$QS" -c meter -d >>"$LOG_FILE" 2>&1
    fi
    if ! pgrep -xf "qs -c overview -d" >/dev/null; then
        setsid -f env $EGL_ENV $MESA_ENV "$QS" -c overview -d >>"$LOG_FILE" 2>&1
    fi

    # 3) fondo (shell propio, directo y sin esperar a que daemonice)
    if [[ -f "$HOME/.config/quickshell/wall/wall.json" ]] && ! pgrep -xf "qs -c wall -d" >/dev/null; then
        setsid -f env $EGL_ENV $MESA_ENV "$QS" -c wall -d >>"$LOG_FILE" 2>&1
    fi

    # 4) helpers de pinxie. El equalizer es global (sirve en todos los temas): lo asegura music-eq.sh.
    [[ -x "$CONFIG_DIR/hypr/scripts/music-eq.sh" ]] && "$CONFIG_DIR/hypr/scripts/music-eq.sh" >/dev/null 2>&1 || true
    if ! pgrep -f "^qs -c idle" >/dev/null; then
        setsid -f env $EGL_ENV $MESA_ENV "$QS" -c idle -d >>"$LOG_FILE" 2>&1
    fi
    [[ -x "$HOME/.local/bin/cute-night" ]] && "$HOME/.local/bin/cute-night" apply >/dev/null 2>&1 || true
    [[ -x "$HOME/.local/bin/cute-weather" ]] && setsid -f "$HOME/.local/bin/cute-weather" >/dev/null 2>&1 || true

    # OSD de volumen/brillo que usan los atajos del usuario (como en los demas temas)
    pgrep -x swayosd-server >/dev/null 2>&1 || setsid -f swayosd-server >/dev/null 2>&1 || true

    # 5) servicios de usuario propios de pinxie (encolado: no frena el cambio de tema)
    systemctl --user enable --now --no-block cute-showcase.service cute-romaji.service >/dev/null 2>&1 || true
    echo "pinxie: start ok" >>"$LOG_FILE"
}

stop_pinxie() {
    # 1) salir de focus mode si quedo activo (restaura dnd/awake/widgets)
    if [[ -f "${XDG_STATE_HOME:-$HOME/.local/state}/focus-mode" ]] || pgrep -f "qs -c focus" >/dev/null 2>&1; then
        [[ -x "$HOME/.local/bin/focus-mode" ]] && "$HOME/.local/bin/focus-mode" off >/dev/null 2>&1 || true
    fi

    # 2) watchers de clipboard (solo existen con el tema en uso)
    pkill -f "cute-clip [s]tore" 2>/dev/null || true

    # 3) shells y helpers de quickshell
    pkill -x quickshell 2>/dev/null || true

    # 4) servicios de usuario
    systemctl --user disable --now --no-block cute-showcase.service cute-romaji.service >/dev/null 2>&1 || true

    # 5) night light
    pkill -x hyprsunset 2>/dev/null || true

    # El equalizer (cute-eq) ya no se apaga al salir: es global y lo usan todos los temas.

    # 6) devolver las notificaciones del sistema (mako) a los demas temas
    pgrep -x mako >/dev/null 2>&1 || setsid -f mako >/dev/null 2>&1

    echo "pinxie: stop ok" >>"$LOG_FILE"
}

case "${1:-}" in
    start) start_pinxie ;;
    stop)  stop_pinxie ;;
    *) echo "Uso: $(basename "$0") start|stop" >&2; exit 2 ;;
esac
