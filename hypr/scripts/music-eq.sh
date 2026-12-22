#!/usr/bin/env bash
# Asegura el ecualizador (cute-eq) activo en todos los temas.
# Ahora aplica el filtro dentro de cada salida real de PipeWire (sin sink virtual).
set -uo pipefail
export PATH="$HOME/.local/bin:$PATH"

LOCK="${XDG_RUNTIME_DIR:-/tmp}/cute-eq-ensure.lock"
if [[ -z "${MUSIC_EQ_LOCKED:-}" ]]; then
    export MUSIC_EQ_LOCKED=1
    exec flock -o -w 20 "$LOCK" "$0" "$@"
fi

"$HOME/.local/bin/cute-eq" start >/dev/null 2>&1 || true
exit 0
