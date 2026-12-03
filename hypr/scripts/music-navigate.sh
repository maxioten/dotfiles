#!/usr/bin/env bash
# Cambia de canción en MPD sin que se detenga al llegar a los extremos.
# Uso: music-navigate.sh next|prev
set -euo pipefail

direction="${1:-}"
case "$direction" in
    next|prev) ;;
    *)
        echo "Uso: $(basename "$0") next|prev" >&2
        exit 1
        ;;
esac

# Sincronizar la cola con la biblioteca: agrega canciones nuevas de ~/Music
# sin borrar la cola actual ni la canción que está sonando.
mapfile -t queue < <(mpc playlist -f '%file%' 2>/dev/null || true)
declare -A in_queue=()
for file in "${queue[@]}"; do
    [[ -n "$file" ]] && in_queue["$file"]=1
done

mapfile -t library < <(mpc listall -f '%file%' 2>/dev/null || true)
for file in "${library[@]}"; do
    [[ -z "$file" ]] && continue
    if [[ -z "${in_queue[$file]:-}" ]]; then
        mpc add "$file" >/dev/null 2>&1 || true
        in_queue["$file"]=1
    fi
done

# Si no hay nada en la cola, no hay a dónde ir.
if ! mpc playlist 2>/dev/null | grep -q .; then
    exit 0
fi

# Activar repeat solo para que next/prev den la vuelta en los extremos.
# Después se restaura el modo que tenía el usuario.
repeat_before="$(mpc status '%repeat%' 2>/dev/null || echo off)"
[[ -n "$repeat_before" ]] || repeat_before=off
mpc repeat on >/dev/null 2>&1 || true

mpc "$direction" >/dev/null 2>&1 || true
mpc play >/dev/null 2>&1 || true

if [[ "$repeat_before" == "off" ]]; then
    mpc repeat off >/dev/null 2>&1 || true
fi
