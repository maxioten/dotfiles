#!/usr/bin/env bash
# Copia la configuración actual de Hyprland desde $HOME hacia este repo.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p "$ROOT/.config" "$ROOT/assets"

CONFIG_DIRS=(hypr waybar quickshell quickshell-aero cute pinxie wofi wlogout kitty fastfetch btop mpd)
CONFIG_FILES=(mimeapps.list gtkrc gtkrc-2.0 user-dirs.dirs)

echo "📂 Copiando configs..."
for cfg in "${CONFIG_DIRS[@]}"; do
    if [[ -d "$HOME/.config/$cfg" ]]; then
        mkdir -p "$ROOT/$cfg"
        if [[ "$cfg" == "quickshell" ]]; then
            # sin el .venv (se recrea con install.sh)
            tar -C "$HOME/.config/quickshell" --exclude=.venv -cf - . | tar -C "$ROOT/$cfg" -xf -
        else
            cp -a "$HOME/.config/$cfg/." "$ROOT/$cfg/"
        fi
    else
        echo "  ⚠️  No existe ~/.config/$cfg, se omitió"
    fi
done

for file in "${CONFIG_FILES[@]}"; do
    [[ -f "$HOME/.config/$file" ]] && cp -a "$HOME/.config/$file" "$ROOT/.config/$file"
done

echo "🔧 systemd (units de pinxie)..."
mkdir -p "$ROOT/systemd/user"
for u in cute-romaji.service cute-showcase.service kbd-palette.service; do
    [[ -f "$HOME/.config/systemd/user/$u" ]] && cp -a "$HOME/.config/systemd/user/$u" "$ROOT/systemd/user/$u"
done

echo "🔧 .local..."
mkdir -p "$ROOT/.local/bin" "$ROOT/.local/share/applications"
[[ -f "$HOME/.bashrc" ]] && cp -a "$HOME/.bashrc" "$ROOT/.bashrc"
for f in "$HOME/.local/bin/"*; do
    n="$(basename "$f")"
    case "$n" in
        awww|awww-daemon|helium.AppImage|jq|cliphist|claude|codex|engram|gentle-ai|gga|codegraph|npm|npx|run-important|run-low|sudo-askpass.sh) continue ;;
    esac
    [[ -f "$f" ]] && cp -a "$f" "$ROOT/.local/bin/$n"
done
for d in cute-cam cute-paint; do
    [[ -d "$HOME/.local/share/$d" ]] && { mkdir -p "$ROOT/.local/share/$d"; cp -a "$HOME/.local/share/$d/." "$ROOT/.local/share/$d/"; }
done
for desktop in seanime.desktop helium.desktop; do
    [[ -f "$HOME/.local/share/applications/$desktop" ]] && \
        cp -a "$HOME/.local/share/applications/$desktop" "$ROOT/.local/share/applications/$desktop"
done

echo "🔤 Fuentes y fondo del tema 0..."
if [[ -d "$HOME/.local/share/fonts/MapleMono-NF" ]]; then
    mkdir -p "$ROOT/fonts"
    cp -a "$HOME/.local/share/fonts/MapleMono-NF" "$ROOT/fonts/"
fi
if [[ -f "$HOME/Pictures/Wallpapers/wallpaper-wallsflow-com.mp4" ]]; then
    mkdir -p "$ROOT/wallpapers"
    cp -a "$HOME/Pictures/Wallpapers/wallpaper-wallsflow-com.mp4" "$ROOT/wallpapers/"
fi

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
