#!/usr/bin/env bash
# Pill de musica para todas las barras (waybar / quickshell-aero / barra quickshell):
# nota animada + titulo + fuente ("MPD" o "música de internet").
#   music-pill.sh            -> JSON para waybar: {"text","class","tooltip"}
#   music-pill.sh --plain    -> texto plano "Titulo · Fuente" (o "sin música")
#   music-pill.sh --toggle   -> play/pausa del reproductor elegido
#   music-pill.sh --next|--prev
#   music-pill.sh --player   -> id del reproductor elegido (o "none")
set -uo pipefail
export PATH="$HOME/.local/bin:$PATH"

pick_player() {
    local players p last=""
    players="$(playerctl -l 2>/dev/null || true)"
    [[ -z "$players" ]] && return 0
    # 1) musica de internet (navegador) sonando: prioridad
    while IFS= read -r p; do
        [[ -z "$p" || "$p" == "mpd" ]] && continue
        if [[ "$(playerctl -p "$p" status 2>/dev/null || true)" == "Playing" ]]; then echo "$p"; return 0; fi
    done <<< "$players"
    # 2) MPD si esta sonando
    if [[ "$(playerctl -p mpd status 2>/dev/null || true)" == "Playing" ]]; then echo mpd; return 0; fi
    # 3) lo ultimo controlado con las teclas (para mostrar lo pausado)
    [[ -f "${XDG_CACHE_HOME:-$HOME/.cache}/music-key-last" ]] && last="$(cat "${XDG_CACHE_HOME:-$HOME/.cache}/music-key-last" 2>/dev/null || true)"
    if [[ -n "$last" && "$last" != "mpd" ]] && grep -Fxq -- "$last" <<< "$players" \
        && [[ "$(playerctl -p "$last" status 2>/dev/null || true)" == "Paused" ]]; then echo "$last"; return 0; fi
    if [[ "$last" == "mpd" && "$(playerctl -p mpd status 2>/dev/null || true)" == "Paused" ]]; then echo mpd; return 0; fi
    # 4) MPD si tiene algo (pausado/detenido con pista)
    if [[ -n "$(playerctl -p mpd metadata title 2>/dev/null || true)" ]]; then echo mpd; return 0; fi
    # 5) el primero con titulo
    while IFS= read -r p; do
        [[ -z "$p" ]] && continue
        if [[ -n "$(playerctl -p "$p" metadata title 2>/dev/null || true)" ]]; then echo "$p"; return 0; fi
    done <<< "$players"
}

source_name() {
    local p="$1" id
    # la identidad MPRIS es el nombre lindo: "Helium", "MPD", "Firefox", "Spotify"...
    id="$(busctl --user get-property "org.mpris.MediaPlayer2.$p" /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2 Identity 2>/dev/null | sed -n 's/^s "\(.*\)"$/\1/p')"
    if [[ -n "$id" ]]; then printf '%s' "$id"; return; fi
    case "$p" in
        mpd) echo "MPD" ;;
        *chrom*|*chrome*|*helium*|*firefox*|*brave*|*zen*|*vivaldi*|*edge*|*opera*|*browser*) echo "navegador" ;;
        *) echo "${p%%.*}" ;;
    esac
}

player="${MUSIC_PLAYER:-$(pick_player)}"

case "${1:-}" in
    --player) echo "${player:-none}"; exit 0 ;;
    --toggle) [[ -n "$player" ]] && playerctl -p "$player" play-pause 2>/dev/null; exit 0 ;;
    --next)   [[ -n "$player" ]] && playerctl -p "$player" next 2>/dev/null; exit 0 ;;
    --prev)   [[ -n "$player" ]] && playerctl -p "$player" previous 2>/dev/null; exit 0 ;;
esac

if [[ -z "$player" ]]; then
    if [[ "${1:-}" == "--plain" ]]; then
        printf 'sin música\n'
    else
        printf '{"text":"♪ sin música","class":"stopped","tooltip":"sin música"}\n'
    fi
    exit 0
fi

st="$(playerctl -p "$player" status 2>/dev/null || true)"
title="$(playerctl -p "$player" metadata title 2>/dev/null || true)"
artist="$(playerctl -p "$player" metadata artist 2>/dev/null || true)"
src="$(source_name "$player")"

short() { local s="$1" n="$2"; if (( ${#s} > n )); then printf '%s…' "${s:0:n-1}"; else printf '%s' "$s"; fi; }

if [[ "${1:-}" == "--plain" ]]; then
    if [[ -n "$title" ]]; then printf '%s · %s\n' "$src" "$(short "$title" 34)"; else printf 'sin música\n'; fi
    exit 0
fi

klass="stopped"; note="♪"
if [[ "$st" == "Playing" ]]; then
    klass="playing"
    # la nota "salta": alterna figura cada medio segundo (waybar ejecuta el script en cada intervalo)
    if (( $(date +%s) % 2 )); then note="♪"; else note="♫"; fi
elif [[ "$st" == "Paused" ]]; then
    klass="paused"
fi

text="$note"
# la fuente primero ("música de internet" / "MPD") para que no la recorte un titulo largo
[[ -n "$title" ]] && text="$note $src · $(short "$title" 28)"
tooltip="sin música"
if [[ -n "$title" ]]; then
    tooltip="$title"
    [[ -n "$artist" ]] && tooltip="$title — $artist"
    tooltip="$tooltip · $src"
fi

jq -cn --arg text "$text" --arg class "$klass" --arg tooltip "$tooltip" '{text: $text, class: $class, tooltip: $tooltip}'
