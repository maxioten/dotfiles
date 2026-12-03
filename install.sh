#!/usr/bin/env bash
# Restaura la configuración de Hyprland en una máquina nueva.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIRS=(hypr waybar quickshell quickshell-aero wofi wlogout kitty fastfetch btop mpd)

echo "🚀 Instalando dotfiles de Hyprland..."

mkdir -p "$HOME/.config" "$HOME/.local/bin" "$HOME/.local/share/applications" "$HOME/Downloads" "$HOME/Music"

echo "📂 Copiando configs..."
for cfg in "${CONFIG_DIRS[@]}"; do
    cp -a "$ROOT/$cfg/." "$HOME/.config/$cfg/"
done
for file in mimeapps.list gtkrc gtkrc-2.0 user-dirs.dirs; do
    cp -a "$ROOT/.config/$file" "$HOME/.config/$file"
done
cp -a "$ROOT/.bashrc" "$HOME/.bashrc"
cp -a "$ROOT/.local/bin/bateria.sh" "$HOME/.local/bin/bateria.sh"
for desktop in seanime.desktop helium.desktop; do
    cp -a "$ROOT/.local/share/applications/$desktop" "$HOME/.local/share/applications/$desktop"
done
cp -a "$ROOT/assets/anime2.jpg" "$HOME/Downloads/anime2.jpg"

# Fondos por tema versionados en el repo (sin pisar los existentes).
mkdir -p "$HOME/temas"
if [[ -d "$ROOT/temas" ]]; then
    cp -an "$ROOT/temas/." "$HOME/temas/" 2>/dev/null || true
fi
# Fallback mínimo si el repo no trae fondos.
for n in 1 2; do
    if ! ls "$HOME/temas/tema $n".* >/dev/null 2>&1 && [[ ! -f "$HOME/temas/tema $n" ]]; then
        cp "$ROOT/assets/anime2.jpg" "$HOME/temas/tema $n.jpg"
    fi
done

# Música de MPD (sin pisar la que ya exista).
if [[ -d "$ROOT/musica" ]]; then
    cp -an "$ROOT/musica/." "$HOME/Music/" 2>/dev/null || true
fi

# Ajustar rutas absolutas al usuario actual.
grep -rIl '/home/maxioten' "$HOME/.config/hypr" "$HOME/.config/waybar" \
    "$HOME/.config/quickshell-aero" "$HOME/.config/mpd" "$HOME/.local/share/applications" 2>/dev/null | \
    xargs -r sed -i "s|/home/maxioten|$HOME|g"

chmod +x "$HOME/.config/hypr/"*.sh \
         "$HOME/.config/hypr/scripts/"*.sh \
         "$HOME/.config/waybar/"*.sh \
         "$HOME/.config/waybar/scripts/"*.sh \
         "$HOME/.local/bin/bateria.sh" 2>/dev/null || true

echo "📦 Instalando paquetes base..."
sudo pacman -S --needed \
    hyprland hyprlock hypridle hyprpaper awww quickshell hyprshade \
    kitty waybar wofi wlogout fastfetch btop \
    dunst mako swayosd grim slurp wl-clipboard \
    mpd mpc ncmpcpp pipewire wireplumber pipewire-pulse \
    xdg-desktop-portal-hyprland qpwgraph \
    dolphin discord flatpak ttf-jetbrains-mono-nerd ttf-cascadia-code-nerd python-mutagen

if command -v yay &>/dev/null; then
    echo "📦 Instalando paquetes AUR..."
    yay -S --needed pamixer
else
    echo "⚠️  yay no está instalado; instalamos pamixer desde AUR manualmente"
fi

echo "🎨 Fuentes y Bluetooth..."
sudo systemctl enable --now bluetooth || true

if [[ "${1:-}" == "--all" ]]; then
    echo "📦 Restaurando TODOS los paquetes desde pkglist*.txt..."
    sudo pacman -S --needed - < "$ROOT/pkglist.txt"
    if command -v yay &>/dev/null; then
        yay -S --needed - < "$ROOT/pkglist-aur.txt"
    fi
    while read -r app; do
        [[ -n "$app" ]] && flatpak install -y flathub "$app"
    done < "$ROOT/flatpak-list.txt"
fi

echo "✅ Listo. Cerrá sesión y entrá en Hyprland."
