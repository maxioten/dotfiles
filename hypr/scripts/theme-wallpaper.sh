#!/usr/bin/env bash
# Aplica el fondo de pantalla correspondiente al tema.
# Con argumento hace una transición circular desde el centro (cambio de tema).
# Sin argumento solo aplica el tema activo, sin transición (inicio de sesión).
# Uso: theme-wallpaper.sh [1|2|3|4|5|6|7|8|9|orange|cyan|aero|madoka|blacksouls|rezero]
set -euo pipefail

WALL_DIR="${WALLPAPER_DIR:-$HOME/temas}"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE_FILE="$CONFIG_DIR/waybar/.current-theme"
LOG_FILE="${XDG_RUNTIME_DIR:-/tmp}/theme-wallpaper.log"

animate=0
theme="${1:-}"
if [[ -n "$theme" ]]; then
    animate=1
else
    current="$(cat "$STATE_FILE" 2>/dev/null || echo orange)"
    case "$current" in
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
    1|orange|naranja) num=1 ;;
    2|cyan|celeste)   num=2 ;;
    3|white|blanco)   num=3 ;;
    4|red|berserk)     num=4 ;;
    5|sertraline|stella) num=5 ;;
    6|madoka|madokamagica|homura) num=6 ;;
    7|aero|windows7|win7) num=7 ;;
    8|blacksouls|black-souls|redhood) num=8 ;;
    9|rezero|zero|rem|subaru) num=9 ;;
    *)
        echo "Uso: $(basename "$0") [1|2]" >&2
        exit 1
        ;;
esac

mkdir -p "$WALL_DIR"

# Se acepta "tema N.ext", "tema N", "tema-N.ext" y "tema_N.ext".
# Si hay varias, se elige la más reciente.
wallpaper="$(
    find "$WALL_DIR" -maxdepth 1 -type f \
        \( -iname "tema ${num}.*" -o -iname "tema ${num}" \
           -o -iname "tema-${num}.*" -o -iname "tema_${num}.*" \
           -o -iname "tema${num}.*" -o -iname "tema${num}" \) \
        -printf '%T@ %p\n' 2>/dev/null \
        | sort -nr \
        | head -n1 \
        | cut -d' ' -f2-
)"

if [[ -z "$wallpaper" || ! -f "$wallpaper" ]]; then
    notify-send -a "Temas" "Falta el fondo del Tema $num" \
        "Guardá una imagen en $WALL_DIR que se llame «tema $num» (ej. tema $num.jpg)." \
        2>/dev/null || true
    exit 0
fi

# awww reemplaza a hyprpaper y permite transiciones animadas.
# Se prefiere el binario del sistema y, si no está, el instalado en ~/.local/bin.
AWWW_BIN="$(command -v awww 2>/dev/null || true)"
[[ -z "$AWWW_BIN" && -x "$HOME/.local/bin/awww" ]] && AWWW_BIN="$HOME/.local/bin/awww"
AWWW_DAEMON_BIN="$(command -v awww-daemon 2>/dev/null || true)"
[[ -z "$AWWW_DAEMON_BIN" && -x "$HOME/.local/bin/awww-daemon" ]] && AWWW_DAEMON_BIN="$HOME/.local/bin/awww-daemon"

awww_ready=0
if [[ -n "$AWWW_BIN" && -n "$AWWW_DAEMON_BIN" ]]; then
    if ! pgrep -x awww-daemon >/dev/null 2>&1; then
        nohup "$AWWW_DAEMON_BIN" --quiet >>"$LOG_FILE" 2>&1 &
    fi

    for _ in {1..30}; do
        if "$AWWW_BIN" query >/dev/null 2>&1; then
            awww_ready=1
            break
        fi
        sleep 0.1
    done
fi

if (( awww_ready )); then
    # Evitar que queden dos motores de fondo compitiendo.
    pkill -x hyprpaper 2>/dev/null || true

    if (( animate )); then
        # Círculo que crece desde el centro mostrando la imagen nueva.
        "$AWWW_BIN" img "$wallpaper" \
            --transition-type grow \
            --transition-pos center \
            --transition-duration 1 \
            --transition-fps 60 \
            >>"$LOG_FILE" 2>&1 || true
    else
        "$AWWW_BIN" img "$wallpaper" --transition-type none >>"$LOG_FILE" 2>&1 || true
    fi
else
    # Fallback por si awww no está disponible.
    if ! pgrep -x hyprpaper >/dev/null 2>&1; then
        nohup hyprpaper >>"$LOG_FILE" 2>&1 &
    fi

    for _ in {1..20}; do
        hyprctl hyprpaper listactive >/dev/null 2>&1 && break
        sleep 0.1
    done
    sleep 0.25

    monitor="$(hyprctl monitors 2>/dev/null | awk '/^Monitor / {print $2; exit}')"
    [[ -n "$monitor" ]] || monitor="eDP-1"

    hyprctl hyprpaper wallpaper "${monitor},${wallpaper}" >>"$LOG_FILE" 2>&1 || true
fi

# Referencia estable para otros scripts o configs.
ln -sfn "$wallpaper" "$CONFIG_DIR/hypr/current-wallpaper"
