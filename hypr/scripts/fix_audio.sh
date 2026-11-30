#!/usr/bin/env bash
# Workaround: WirePlumber a veces falla al crear el sink analógico en el boot
# y deja solo "Dummy Output". Si no hay ningún sink real, lo reiniciamos.
set -uo pipefail

sleep 2
sinks="$(pactl list sinks short 2>/dev/null || true)"
if [[ -z "$sinks" ]] || ! grep -qv 'auto_null' <<<"$sinks"; then
    systemctl --user restart wireplumber >/dev/null 2>&1 || true
fi
