# Dotfiles — Hyprland

Configuración completa del entorno Hyprland: window manager, barra, launcher, lock, terminal, audio y utilidades.

## Contenido

| Ruta | Qué es |
|------|--------|
| `hypr/` | `hyprland.lua` (Hyprland 0.57+), `hyprpaper.conf`, `hyprlock*.conf`, `hypridle.conf`, scripts (keybinds, media, lock, `mpd_init.sh`, etc.) |
| `waybar/` | `config`, `style.css`, `themes/` (naranja, cyan, blanco, Berserk, Sertraline, Madoka, Black Souls y Re:Zero), scripts (mpd, taskbar) |
| `quickshell/` | Barra Quickshell en QML con los 8 temas (en paralelo a Waybar) |
| `quickshell-aero/` | Barra inferior estilo Windows 7 Aero para el Tema 7: taskbar de cristal, menú Inicio, MPD y bandeja |
| `wofi/` | `config`, `style.css` (launcher y menú de keybinds) |
| `wlogout/` | `layout`, `style.css` |
| `kitty/` | `kitty.conf` |
| `fastfetch/` | `config.jsonc` |
| `btop/` | `btop.conf` |
| `mpd/` | `mpd.conf` |
| `.config/` | `mimeapps.list`, `gtkrc`, `gtkrc-2.0`, `user-dirs.dirs` |
| `.local/bin/bateria.sh` | Aviso de batería baja (usado por `exec-once`) |
| `.local/share/applications/` | `.desktop` de Seanime y Helium |
| `temas/` | Fondos de los 9 temas (`tema 1.*` … `tema 9.*`) y `LEEME.txt` |
| `musica/` | Copia de los `.mp3` de `~/Music` (MPD) |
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

`install.sh` reemplaza `/home/maxioten` por tu `$HOME` en los archivos de configuración, crea `~/Music` y copia la música versionada sin sobrescribir la que ya exista.

## Temas de Waybar

- `ALT + 1` → tema cálido naranja (bordes de ventana naranjas, barra clásica).
- `ALT + 2` → tema cyberpunk azul (barra y bordes de ventana azules, con CPU, RAM, teclado y brillo).
- `ALT + 3` → tema blanco tinta (barra clara tipo papel, reloj serif, workspace activo rojo).
- `ALT + 4` → tema Berserk (barra roja/negra, Marca del Sacrificio como logo y fondo del Eclipse).
- `ALT + 5` → tema Sertraline (basado en Sirelliaxd/SertralineDots: islas translúcidas, círculos de workspaces, fuente Caskaydia y fondo teal).
- `ALT + 6` → tema Madoka y Homura (barra rosa/morada, corazón partido y fondo 4K de las dos).
- `ALT + 7` → tema Windows 7 Aero: fondo de Nanami Madobe, taskbar inferior de cristal en Quickshell, menú Inicio, MPD y bordes azules.
- `ALT + 8` → tema Black Souls: barra negra/sangre, Alice y fondo de Wonderland.
- `ALT + 9` → tema Re:Zero: barra naranja/azul, Subaru y Rem con fondo 4K.

Los temas viven en `waybar/themes/` y se cambian con
`hypr/scripts/theme-switch.sh 1|2|3|4|5|6|7|8|9`. `config` y `style.css` son symlinks al tema activo.
El Tema 7 no usa Waybar: `theme-switch.sh` levanta `quickshell-aero` y deja Waybar apagada.
El cambio de tema aplica el fondo de pantalla, los colores de borde de Hyprland
(`hypr/scripts/theme-colors.sh`) y hace un fade de la barra, sin notificaciones.

## Quickshell

Hay dos configuraciones:

- `quickshell/shell.qml`: barra superior con los 8 temas, alternativa a Waybar.
- `quickshell-aero/shell.qml`: taskbar inferior estilo Windows 7 Aero del Tema 7
  (cristal con blur, orbe de Inicio, botones de ventanas, MPD, bandeja, reloj y menú
  Inicio con buscador).

Siempre queda **una sola barra**. `ALT + 7` apaga Waybar y levanta Quickshell Aero;
`ALT + 1..5` apaga Quickshell y vuelve a Waybar. `SUPER + SHIFT + W` reinicia la barra
activa y `SUPER + SHIFT + B` alterna Waybar/Quickshell en los temas 1-5 (en el Tema 7
solo reinicia Aero, porque no tiene equivalente en Waybar). El lanzamiento al iniciar
sesión lo decide `hypr/scripts/start-bar.sh` según `waybar/.current-theme`.

Quickshell se instala con el paquete `extra/quickshell` (incluido en `install.sh`).
En esta máquina quedó una copia de prueba en `~/.local` con el wrapper `~/.local/bin/qs`.

## Fondos por tema

Las imágenes de fondo van en `~/temas/` y se versionan en `temas/` del repo.
`install.sh` las copia sin sobrescribir las que ya existan:

- `tema 1.*` → fondo del Tema 1.
- `tema 2.*` → fondo del Tema 2.
- `tema 3.*` → fondo del Tema 3.
- `tema 4.*` → fondo del Tema 4 (Berserk).
- `tema 5.*` → fondo del Tema 5 (Sertraline).
- `tema 6.*` → fondo del Tema 6 (Madoka y Homura).
- `tema 7.*` → fondo del Tema 7 (Windows 7 / Nanami Madobe).
- `tema 8.*` → fondo del Tema 8 (Black Souls / Alice).
- `tema 9.*` → fondo del Tema 9 (Re:Zero / Subaru y Rem).

Se aceptan `.jpg`, `.jpeg`, `.png`, `.webp`, etc. Si hay varias imágenes con el
mismo nombre base, se usa la más reciente. Si falta la imagen de un tema, se
mantiene el fondo actual y se muestra un aviso.

El cambio de fondo usa `awww` (paquete `extra/awww`) con una transición circular
que crece desde el centro (`--transition-type grow`). Si `awww` no está
disponible, se usa `hyprpaper` como respaldo. Presionar el atajo del tema que ya
está activo no hace nada.

## MPD

`~/.config/mpd/mpd.conf` apunta a `~/Music` con rutas absolutas. La música está versionada en `musica/` y se restaura con `install.sh` / se respalda con `backup.sh`. El script `hypr/scripts/mpd_init.sh` se ejecuta al iniciar Hyprland: crea `~/Music`, etiqueta con `mid3v2` los `.mp3` que no tengan título/autor (saca `Título - Autor` del nombre de archivo), levanta el servicio usuario de MPD y corre `mpc update`. `auto_update "yes"` ya está activado.

Waybar muestra únicamente el nombre del archivo `.mp3` en el módulo `custom/mpd` (sin `N/A` aunque falten tags), recortado a 24 caracteres para que no tape la barra; el nombre completo queda en el tooltip. Si MPD está detenido muestra `sin música`. Click izquierdo pausa/reanuda, derecho pasa de tema y central vuelve al anterior. El Tema 7 usa el mismo criterio con ancho fijo en la taskbar. Requiere `mid3v2` (paquete `python-mutagen`).

`SUPER + LEFT/RIGHT` usan `hypr/scripts/music-navigate.sh`: sincronizan la cola con `~/Music`, dan la vuelta al llegar al final/principio y evitan que MPD se detenga.

## Super + H

Abre **Seanime** (`~/Applications/Seanime/Seanime.AppImage`). El menú de keybinds (`SUPER + K` / `SUPER + F1`) muestra `SUPER + H → Seanime`.

## A mano

Los AppImages grandes no se versionan. Necesitás:

- `~/Applications/Seanime/Seanime.AppImage`
- `~/Downloads/helium.AppImage` (o el `.desktop` apuntando a tu ruta)
- WhatsApp Desktop vía Flatpak: `io.github.mimbrero.WhatsAppDesktop`

Revisá también que `hyprpaper.conf` apunte a tu wallpaper real.
