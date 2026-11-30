# Dotfiles — Hyprland

Configuración completa del entorno Hyprland: window manager, barra, launcher, lock, terminal, audio y utilidades.

## Contenido

| Ruta | Qué es |
|------|--------|
| `hypr/` | `hyprland.lua` (Hyprland 0.57+), `hyprpaper.conf`, `hyprlock*.conf`, `hypridle.conf`, scripts (keybinds, media, lock, `mpd_init.sh`, etc.) |
| `waybar/` | `config`, `style.css`, scripts (mpd, taskbar) |
| `wofi/` | `config`, `style.css` (launcher y menú de keybinds) |
| `wlogout/` | `layout`, `style.css` |
| `kitty/` | `kitty.conf` |
| `fastfetch/` | `config.jsonc` |
| `btop/` | `btop.conf` |
| `mpd/` | `mpd.conf` |
| `.config/` | `mimeapps.list`, `gtkrc`, `gtkrc-2.0`, `user-dirs.dirs` |
| `.local/bin/bateria.sh` | Aviso de batería baja (usado por `exec-once`) |
| `.local/share/applications/` | `.desktop` de Seanime y Helium |
| `assets/anime2.jpg` | Wallpaper usado por hyprpaper |
| `pkglist.txt` / `pkglist-aur.txt` / `flatpak-list.txt` | Paquetes instalados (pacman, AUR y Flatpak) |

## Uso

```bash
# Restaurar configs + paquetes base
./install.sh

# Restaurar también TODOS los paquetes y flatpaks
./install.sh --all

# Actualizar este repo desde la máquina actual
./backup.sh
```

`install.sh` reemplaza `/home/maxioten` por tu `$HOME` en los archivos de configuración y crea `~/Music` si no existe.

## MPD

`~/.config/mpd/mpd.conf` apunta a `~/Music` con rutas absolutas. El script `hypr/scripts/mpd_init.sh` se ejecuta al iniciar Hyprland: crea `~/Music`, etiqueta con `mid3v2` los `.mp3` que no tengan título/autor (saca `Título - Autor` del nombre de archivo), levanta el servicio usuario de MPD y corre `mpc update`. `auto_update "yes"` ya está activado.

Waybar muestra `artista - título` en el módulo `mpd` (antes mostraba `N/A` cuando el archivo no tenía tags). Requiere `mid3v2` (paquete `python-mutagen`).

## Super + H

Abre **Seanime** (`~/Applications/Seanime/Seanime.AppImage`). El menú de keybinds (`SUPER + K` / `SUPER + F1`) muestra `SUPER + H → Seanime`.

## A mano

Los AppImages grandes no se versionan. Necesitás:

- `~/Applications/Seanime/Seanime.AppImage`
- `~/Downloads/helium.AppImage` (o el `.desktop` apuntando a tu ruta)
- WhatsApp Desktop vía Flatpak: `io.github.mimbrero.WhatsAppDesktop`

Revisá también que `hyprpaper.conf` apunte a tu wallpaper real.
