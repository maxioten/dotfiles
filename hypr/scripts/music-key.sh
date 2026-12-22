#!/usr/bin/env bash
# Teclas de música (SUPER+ESPACIO, SUPER+IZQ/DER, SUPER+X, SUPER+O, SUPER+M).
# Si está sonando música de internet (navegador: Helium/Chromium, Firefox, ...) las teclas controlan ESA música;
# si no, MPD como siempre. Recuerda el último reproductor controlado para poder reanudar tras pausar.
# Uso: music-key.sh toggle|next|prev|stop|play|play-all|--player
set -uo pipefail
export PATH="$HOME/.local/bin:$PATH"

STATE="${XDG_CACHE_HOME:-$HOME/.cache}/music-key-last"
SCRIPTS="$HOME/.config/hypr/scripts"

players() { playerctl -l 2>/dev/null || true; }
is_playing() { [[ "$(playerctl -p "$1" status 2>/dev/null || true)" == "Playing" ]]; }
is_paused()  { [[ "$(playerctl -p "$1" status 2>/dev/null || true)" == "Paused" ]]; }

# Elige reproductor: 1) navegador sonando · 2) MPD sonando · 3) lo último controlado (pausado)
#                     4) un navegador pausado · 5) MPD
pick() {
    local p list last=""
    list="$(players)"
    [[ -z "$list" ]] && return 1
    [[ -f "$STATE" ]] && last="$(cat "$STATE" 2>/dev/null || true)"
    while IFS= read -r p; do
        [[ -z "$p" || "$p" == "mpd" ]] && continue
        is_playing "$p" && { printf '%s' "$p"; return 0; }
    done <<< "$list"
    is_playing mpd && { printf '%s' "mpd"; return 0; }
    if [[ -n "$last" ]]; then
        if [[ "$last" == "mpd" ]]; then
            is_paused mpd && { printf '%s' "mpd"; return 0; }
        elif grep -Fxq -- "$last" <<< "$list" && is_paused "$last"; then
            printf '%s' "$last"; return 0
        fi
    fi
    if grep -Fxq mpd <<< "$list"; then printf '%s' "mpd"; return 0; fi
    printf '%s' "${list%%$'\n'*}"
}
remember() { [[ -n "${1:-}" ]] && printf '%s\n' "$1" > "$STATE"; }

browser_playing() {
    local p
    while IFS= read -r p; do
        [[ -z "$p" || "$p" == "mpd" ]] && continue
        is_playing "$p" && { printf '%s' "$p"; return 0; }
    done <<< "$(players)"
}

action="${1:-toggle}"

case "$action" in
    --player|--which) p="$(pick || true)"; echo "${p:-none}"; exit 0 ;;
esac

case "$action" in
    play|play-all)
        bp="$(browser_playing || true)"
        if [[ -n "$bp" ]]; then
            # música de internet sonando: las teclas son para ella (no arrancamos MPD encima)
            remember "$bp"; exit 0
        fi
        if [[ "$action" == "play" ]]; then
            mpc playlist 2>/dev/null | grep -q . || mpc add / 2>/dev/null
            mpc play 2>/dev/null
        else
            mpc clear 2>/dev/null && mpc add / 2>/dev/null && mpc play 2>/dev/null
        fi
        remember mpd
        exit 0
        ;;
esac

p="$(pick || true)"

if [[ -z "$p" ]]; then
    case "$action" in
        toggle) mpc toggle 2>/dev/null ;;
        next)   "$SCRIPTS/music-navigate.sh" next ;;
        prev)   "$SCRIPTS/music-navigate.sh" prev ;;
        stop)   mpc stop 2>/dev/null ;;
    esac
    exit 0
fi

remember "$p"

if [[ "$p" == "mpd" ]]; then
    case "$action" in
        toggle) mpc toggle 2>/dev/null ;;
        next)   "$SCRIPTS/music-navigate.sh" next ;;
        prev)   "$SCRIPTS/music-navigate.sh" prev ;;
        stop)   mpc stop 2>/dev/null ;;
    esac
else
    case "$action" in
        toggle) playerctl -p "$p" play-pause 2>/dev/null ;;
        next)   playerctl -p "$p" next 2>/dev/null ;;
        prev)   playerctl -p "$p" previous 2>/dev/null ;;
        stop)   playerctl -p "$p" pause 2>/dev/null ;;
    esac
fi
