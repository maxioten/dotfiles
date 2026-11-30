#!/usr/bin/env bash
# Prepara MPD: crea ~/Music, etiqueta archivos sin título/autor y actualiza la DB.
set -euo pipefail

MUSIC_DIR="$HOME/Music"
MPD_STATE_DIR="$HOME/.local/share/mpd"

mkdir -p "$MUSIC_DIR" "$MPD_STATE_DIR/playlists"

# Si el archivo no tiene TIT2/TPE1, lo sacamos del nombre:
# "Título - Autor [extra].mp3" -> título="Título", autor="Autor".
if command -v mid3v2 >/dev/null 2>&1; then
    while IFS= read -r -d '' file; do
        tags="$(mid3v2 -l "$file" 2>/dev/null || true)"
        if grep -q '^TIT2=' <<<"$tags" && grep -q '^TPE1=' <<<"$tags"; then
            continue
        fi

        base="$(basename "$file")"
        base="${base%.*}"
        if [[ "$base" == *" - "* ]]; then
            title="${base%% - *}"
            rest="${base#* - }"
            artist="${rest%% [*}"
        else
            title="$base"
            artist="Desconocido"
        fi
        mid3v2 -t "$title" -a "$artist" "$file" >/dev/null 2>&1 || true
    done < <(find "$MUSIC_DIR" -type f -iname '*.mp3' -print0 2>/dev/null)
fi

if ! systemctl --user is-active --quiet mpd; then
    systemctl --user enable --now mpd
fi

for _ in $(seq 1 20); do
    mpc status >/dev/null 2>&1 && break
    sleep 0.5
done

mpc update >/dev/null 2>&1 || true

# Si la cola está vacía, cargar toda la biblioteca para que SUPER+O
# tenga algo para reproducir.
if ! mpc playlist 2>/dev/null | grep -q .; then
    mpc add / >/dev/null 2>&1 || true
fi
