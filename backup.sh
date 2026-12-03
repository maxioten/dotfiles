#!/usr/bin/env bash
# Copia la configuración actual de Hyprland desde $HOME hacia este repo.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p "$ROOT/.config" "$ROOT/assets"

CONFIG_DIRS=(hypr waybar quickshell quickshell-aero wofi wlogout kitty fastfetch btop mpd)
CONFIG_FILES=(mimeapps.list gtkrc gtkrc-2.0 user-dirs.dirs)

echo "📂 Copiando configs..."
for cfg in "${CONFIG_DIRS[@]}"; do
    if [[ -d "$HOME/.config/$cfg" ]]; then
        mkdir -p "$ROOT/$cfg"
        cp -a "$HOME/.config/$cfg/." "$ROOT/$cfg/"
    else
        echo "  ⚠️  No existe ~/.config/$cfg, se omitió"
    fi
done

for file in "${CONFIG_FILES[@]}"; do
    [[ -f "$HOME/.config/$file" ]] && cp -a "$HOME/.config/$file" "$ROOT/.config/$file"
done

mkdir -p "$ROOT/.local/bin" "$ROOT/.local/share/applications"
[[ -f "$HOME/.bashrc" ]] && cp -a "$HOME/.bashrc" "$ROOT/.bashrc"
[[ -f "$HOME/.local/bin/bateria.sh" ]] && cp -a "$HOME/.local/bin/bateria.sh" "$ROOT/.local/bin/bateria.sh"

for desktop in seanime.desktop helium.desktop; do
    [[ -f "$HOME/.local/share/applications/$desktop" ]] && \
        cp -a "$HOME/.local/share/applications/$desktop" "$ROOT/.local/share/applications/$desktop"
done

[[ -f "$HOME/Downloads/anime2.jpg" ]] && cp -a "$HOME/Downloads/anime2.jpg" "$ROOT/assets/anime2.jpg"

if [[ -d "$HOME/temas" ]]; then
    mkdir -p "$ROOT/temas"
    cp -a "$HOME/temas/." "$ROOT/temas/"
fi

if [[ -d "$HOME/Music" ]]; then
    mkdir -p "$ROOT/musica"
    cp -a "$HOME/Music/." "$ROOT/musica/"
fi

echo "📦 Guardando listas de paquetes..."
pacman -Qqe > "$ROOT/pkglist.txt"
pacman -Qqem > "$ROOT/pkglist-aur.txt"
flatpak list --app --columns=application > "$ROOT/flatpak-list.txt" 2>/dev/null || true

echo "✅ Backup listo en $ROOT"
