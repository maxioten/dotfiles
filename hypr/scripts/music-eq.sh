#!/usr/bin/env bash
# Asegura el equalizer global (cute-eq) para todos los temas:
# lo arranca si no está corriendo y enruta el audio por cute_eq (si no lo está ya).
set -uo pipefail
export PATH="$HOME/.local/bin:$PATH"

LOCK="${XDG_RUNTIME_DIR:-/tmp}/cute-eq-ensure.lock"
if [[ -z "${MUSIC_EQ_LOCKED:-}" ]]; then
    export MUSIC_EQ_LOCKED=1
    exec flock -o -w 20 "$LOCK" "$0" "$@"
fi

if [[ "$(pactl get-default-sink 2>/dev/null || true)" != "cute_eq" ]] \
    || ! pgrep -f "pipewire -c ${XDG_RUNTIME_DIR:-/tmp}/cute-eq.conf" >/dev/null 2>&1; then
    "$HOME/.local/bin/cute-eq" start >/dev/null 2>&1 || true
    "$HOME/.local/bin/cute-eq" use   >/dev/null 2>&1 || true
fi
exit 0
