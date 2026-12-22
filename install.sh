#!/usr/bin/env bash
# Restaura la configuración de Hyprland en una máquina nueva.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIRS=(hypr waybar quickshell quickshell-aero cute pinxie systemd wofi wlogout kitty fastfetch btop mpd)

echo "🚀 Instalando dotfiles de Hyprland..."

mkdir -p "$HOME/.config" "$HOME/.local/bin" "$HOME/.local/share/applications" \
         "$HOME/.local/share/fonts" "$HOME/Downloads" "$HOME/Music" "$HOME/Pictures/Wallpapers"

echo "📂 Copiando configs..."
for cfg in "${CONFIG_DIRS[@]}"; do
    if [[ -d "$ROOT/$cfg" ]]; then
        mkdir -p "$HOME/.config/$cfg"
        cp -a "$ROOT/$cfg/." "$HOME/.config/$cfg/"
    fi
done
for file in mimeapps.list gtkrc gtkrc-2.0 user-dirs.dirs; do
    cp -a "$ROOT/.config/$file" "$HOME/.config/$file"
done
cp -a "$ROOT/.bashrc" "$HOME/.bashrc"

echo "🔧 Scripts y helpers (.local)..."
cp -a "$ROOT/.local/bin/." "$HOME/.local/bin/"
for d in cute-cam cute-paint; do
    if [[ -d "$ROOT/.local/share/$d" ]]; then
        mkdir -p "$HOME/.local/share/$d"
        cp -a "$ROOT/.local/share/$d/." "$HOME/.local/share/$d/"
    fi
done
for desktop in seanime.desktop helium.desktop; do
    cp -a "$ROOT/.local/share/applications/$desktop" "$HOME/.local/share/applications/$desktop"
done
cp -a "$ROOT/assets/anime2.jpg" "$HOME/Downloads/anime2.jpg"

echo "🔤 Fuentes (Maple Mono NF)..."
if [[ -d "$ROOT/fonts" ]]; then
    cp -a "$ROOT/fonts/." "$HOME/.local/share/fonts/"
    fc-cache -f >/dev/null 2>&1 || true
fi

echo "🖼️  Fondo del tema 0 (sala pixelada animada)..."
if [[ -d "$ROOT/wallpapers" ]]; then
    mkdir -p "$HOME/Pictures/Wallpapers"
    cp -an "$ROOT/wallpapers/." "$HOME/Pictures/Wallpapers/" 2>/dev/null || true
fi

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
echo "🩹 Ajustando rutas..."
PATHS=()
for cfg in "${CONFIG_DIRS[@]}"; do
    [[ -d "$HOME/.config/$cfg" ]] && PATHS+=("$HOME/.config/$cfg")
done
[[ -d "$HOME/.local/share/cute-cam" ]] && PATHS+=("$HOME/.local/share/cute-cam")
[[ -d "$HOME/.local/share/cute-paint" ]] && PATHS+=("$HOME/.local/share/cute-paint")
grep -rIl '/home/maxioten' "${PATHS[@]}" 2>/dev/null | xargs -r sed -i "s|/home/maxioten|$HOME|g" || true

chmod +x "$HOME/.config/hypr/"*.sh \
         "$HOME/.config/hypr/scripts/"*.sh \
         "$HOME/.config/waybar/"*.sh \
         "$HOME/.config/waybar/scripts/"*.sh \
         "$HOME/.local/bin/"* \
         "$HOME/.local/share/cute-cam/shot.sh" \
         "$HOME/.local/share/cute-paint/satty" 2>/dev/null || true

echo "📦 Instalando paquetes base..."
sudo pacman -S --needed \
    hyprland hyprlock hypridle hyprpaper awww quickshell hyprshade \
    kitty waybar wofi wlogout fastfetch btop \
    dunst mako swayosd grim slurp wl-clipboard cliphist \
    mpd mpc ncmpcpp pipewire wireplumber pipewire-pulse \
    playerctl jq ffmpeg imagemagick libnotify \
    qt6-multimedia-ffmpeg qt6-shadertools qt6-5compat qt6-svg qt6-wayland \
    python python-pip python-gobject python-mutagen \
    xdg-desktop-portal-hyprland qpwgraph \
    dolphin discord flatpak ttf-jetbrains-mono-nerd ttf-cascadia-code-nerd

if command -v yay &>/dev/null; then
    echo "📦 Instalando paquetes AUR..."
    yay -S --needed pamixer
else
    echo "⚠️  yay no está instalado; instalamos pamixer desde AUR manualmente"
fi

echo "🎵 Entorno Python (letras/romaji, máscaras del fondo)..."
VENV="$HOME/.config/quickshell/.venv"
if [[ ! -x "$VENV/bin/python" ]]; then
    python -m venv "$VENV"
fi
if ! "$VENV/bin/python" -c "import pykakasi, cutlet, numpy, PIL" >/dev/null 2>&1; then
    mkdir -p "$HOME/.cache/pip-tmp"
    TMPDIR="$HOME/.cache/pip-tmp" "$VENV/bin/pip" install -q pykakasi cutlet unidic-lite numpy pillow
fi

echo "🎨 systemd (units de pinxie: se activan solo en el tema 0)..."
systemctl --user daemon-reload >/dev/null 2>&1 || true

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
