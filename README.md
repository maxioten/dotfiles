# Dotfiles — Hyprland

Configuración completa del entorno Hyprland: window manager, barra, launcher, lock, terminal, audio y utilidades.

## Contenido

| Ruta | Qué es |
|------|--------|
| `hypr/` | `hyprland.lua` (enrutador de tema: pinxie o `hyprland-user.lua`), `hyprland-user.lua` (tu config Hyprland 0.57+), `keybinds-user.lua` (atajos, los mismos en todos los temas), `hyprpaper.conf`, `hyprlock*.conf`, `hypridle.conf`, `scripts/` (temas, música, pinxie, `mpd_init.sh`, etc.) |
| `waybar/` | `config`, `style.css`, `themes/` (naranja, cyan, blanco, Berserk, Sertraline, Madoka, Black Souls y Re:Zero), scripts (mpd, taskbar) |
| `quickshell/` | Shells de pinxie (`overview`, `meter`, `wall`, `idle`, `focus`, `burrow`, `cutelock`, `askpass`, `scripts`), la ventana de música para todos los temas (`music/`) y la barra Quickshell alternativa (`bar/`) |
| `quickshell-aero/` | Barra inferior estilo Windows 7 Aero para el Tema 7: taskbar de cristal, menú Inicio, MPD y bandeja |
| `cute/` | Tema de pinxie: paleta (`colors.json`), `theme.json`, hud/OSD, `daynight/` (efecto día/noche + máscaras), sonidos y `place.json` (Montevideo) |
| `pinxie/` | Config de Hyprland de pinxie (`hypr/`), kitty con paleta propia (`kitty/`) y `README.md` de la integración |
| `systemd/` | Units de usuario de pinxie (`cute-showcase`, `cute-romaji`, `kbd-palette`); se activan solo en el tema 0 |
| `fonts/MapleMono-NF/` | Fuente Maple Mono NF (para pinxie y la ventana de música) |
| `wallpapers/` | `wallpaper-wallsflow-com.mp4`: sala pixelada animada del tema 0 (Wallsflow, arte de Caen) |
| `wofi/` | `config`, `style.css` (launcher y menú de keybinds) |
| `wlogout/` | `layout`, `style.css` |
| `kitty/` | `kitty.conf` |
| `fastfetch/` | `config.jsonc` |
| `btop/` | `btop.conf` |
| `mpd/` | `mpd.conf` |
| `.config/` | `mimeapps.list`, `gtkrc`, `gtkrc-2.0`, `user-dirs.dirs` |
| `.local/bin/` | `bateria.sh`, scripts de pinxie (`cute-*`, `burrow`, `dropterm`, `focus-mode`, `theme-toggle`, `sudo-askpass`, ...) y el wrapper `qs` |
| `.local/share/cute-cam`, `.local/share/cute-paint` | Cámara/pintura de pinxie (capturas y `satty` propio) |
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

`install.sh` reemplaza `/home/maxioten` por tu `$HOME` en los archivos de configuración, crea `~/Music` y copia la música versionada sin sobrescribir la que ya exista. También instala las fuentes (`fonts/`), el fondo del tema 0 (`wallpapers/` → `~/Pictures/Wallpapers/`), los scripts de `.local/bin`, las units de `systemd/` y crea el `.venv` de `~/.config/quickshell` (`pykakasi cutlet unidic-lite numpy pillow`) para las letras con romaji y las máscaras del fondo.

## Temas

- `ALT + 0` → **Tema 0: pinxie (Pixel Room)** — ver abajo.
- `ALT + 1` → tema cálido naranja (bordes de ventana naranjas, barra clásica).
- `ALT + 2` → tema cyberpunk azul (barra y bordes de ventana azules, con CPU, RAM, teclado y brillo).
- `ALT + 3` → tema blanco tinta (barra clara tipo papel, reloj serif, workspace activo rojo).
- `ALT + 4` → tema Berserk (barra roja/negra, Marca del Sacrificio como logo y fondo del Eclipse).
- `ALT + 5` → tema Sertraline (basado en Sirelliaxd/SertralineDots: islas translúcidas, círculos de workspaces, fuente Caskaydia y fondo teal).
- `ALT + 6` → tema Madoka y Homura (barra rosa/morada, corazón partido y fondo 4K de las dos).
- `ALT + 7` → tema Windows 7 Aero: fondo de Nanami Madobe, taskbar inferior de cristal en Quickshell, menú Inicio, MPD y bordes azules.
- `ALT + 8` → tema Black Souls: barra negra/sangre, Alice y fondo de Wonderland.
- `ALT + 9` → tema Re:Zero: barra naranja/azul, Subaru y Rem con fondo 4K.

`ALTER + 0` y `ALT + 1..9` cambian de tema con `hypr/scripts/theme-switch.sh 0|1|…|9` (los mismos atajos
están activos dentro de cualquier tema, incluido pinxie). Los temas 1-6/8/9 viven en `waybar/themes/`;
`config` y `style.css` son symlinks al tema activo. El Tema 7 no usa Waybar: `theme-switch.sh` levanta
`quickshell-aero` y deja Waybar apagada. El cambio de tema aplica el fondo (`theme-wallpaper.sh`), los
colores de borde de Hyprland (`theme-colors.sh`) y deja una sola barra (`start-bar.sh`), con un lock
(`flock`) para que no se pisen cambios seguidos.

## Tema 0 — pinxie (Pixel Room)

Integración aislada de [chiezuru/pinxie](https://github.com/chiezuru/pinxie). Se prende al entrar al tema
(`ALT + 0`) y se apaga al salir; los temas 1-9 siguen igual. La nota completa está en
`pinxie/README.md`. En resumen:

- `hypr/hyprland.lua` es un enrutador: si `~/.config/waybar/.current-theme` es `pinxie` carga
  `~/.config/pinxie/hypr/hyprland.lua`; si no, `hypr/hyprland-user.lua`. Al entrar/salir del tema 0 se hace
  `hyprctl reload` (cambian ajustes y atajos; los atajos son los mismos de siempre: `keybinds-user.lua`).
- `hypr/scripts/pinxie-session.sh start|stop` prende/apaga lo de pinxie: shell `qs -c overview` (barra
  CuteBar, panel de música, notificaciones CuteNotes, lanzador...), `qs -c meter` (widgets del escritorio),
  `qs -c wall` (fondo), `qs -c idle`, los servicios `cute-showcase`/`cute-romaji`, `mako` ↔ CuteNotes,
  `swayosd-server`, y los helpers (`cute-start`: ecualizador, idle, night light, clima).
- El fondo es `~/Pictures/Wallpapers/wallpaper-wallsflow-com.mp4` (sala pixelada "Cat-Eared Girl in a Dusk
  Bedroom", 4000×2250) reproducido por `qs -c wall` con el efecto día/noche de `cute/daynight` (luz real
  del sol para Montevideo, clima real y reloj del escritorio). Las máscaras están en
  `cute/daynight/assets/` y se regeneran con `cute/daynight/build/dn-masks.py` y
  `cute/daynight/tools/make-focus-pose.py` (necesitan el video y el `.venv` con numpy/pillow).
  `theme-wallpaper.sh 0` prefiere `~/temas/tema 0.*` y si no, ese video.
- `cute/place.json` = Montevideo (-34.9011, -56.1645) para el clima y el sol.

## Ventana de música, pill y ecualizador (todos los temas)

- **Ventana de música** (estilo pinxie, tematizada con la paleta de cada tema): en el tema 0 vive en el
  shell `overview`; en los temas 1-9 la levanta `music-shell.sh` (`qs -c music -d`, desde `start-bar.sh`,
  `bar-restart.sh` y `bar-toggle.sh`). En `quickshell/music/` está la copia con `Cute.qml` que lee
  `.current-theme` y aplica `themeColors` (orange, cyan, white claro, red, sertraline, madoka, aero,
  blacksouls, rezero). Se abre/cierra con `qs -c music ipc call music toggle` o
  `ipc call music equalizer` para la página del ecualizador.
- **Pill de música** (`hypr/scripts/music-pill.sh`): muestra `♪ <fuente> · <tema>` — la fuente es la
  identidad MPRIS del reproductor (`Helium`, `Firefox`, `MPD`, `Spotify`...) — con la nota alternando
  ♪/♫ y la clase `playing` (CSS de Waybar con latido de color). Click izquierdo abre la ventana, derecho
  play/pausa, medio siguiente, rueda anterior/siguiente. Lo usan: `custom/mpd` de Waybar (JSON, `interval 0.5`),
  el recuadro de música de `quickshell-aero` (Aero, con la nota saltando) y la barra `quickshell/bar`.
- **Orden fijo de chips** en la ventana: navegador (Helium…) → MPD → equalizer.
- **Ecualizador global**: `cute-eq` (10 bandas, filtro interno de cada salida real de PipeWire, sin sink
  virtual) corre en todos los temas; `hypr/scripts/music-eq.sh` se asegura de que esté activo y aplicado
  a parlantes/Bluetooth sin cambiar la salida por defecto ni aparecer como dispositivo («My equalizer»).
  El chip *equalizer* de la ventana funciona en todos los temas, no solo en pinxie.
- **Teclas de música** (`hypr/scripts/music-key.sh`, atajos en `keybinds-user.lua`): si está sonando
  música de internet (navegador) las teclas la controlan a ella y si no, a MPD:
  `SUPER + SPACE` pausa/reanuda, `SUPER + LEFT/RIGHT` anterior/siguiente, `SUPER + X` pausa/stop,
  `SUPER + O` / `SUPER + M` inician MPD como siempre (no interrumpen si el navegador está sonando).
  Recuerda lo último pausado en `~/.cache/music-key-last` para que `SUPER+SPACE` reanude eso mismo.

## Quickshell

Configuraciones:

- `quickshell/bar/shell.qml`: barra superior con los 8 temas, alternativa a Waybar (se lanza con
  `-p ~/.config/quickshell/bar`; antes vivía en la raíz de `quickshell/`, se movió para que quickshell
  reconozca los configs con nombre `-c overview`, `-c music`, etc.).
- `quickshell-aero/shell.qml`: taskbar inferior estilo Windows 7 Aero del Tema 7
  (cristal con blur, orbe de Inicio, botones de ventanas, MPD, bandeja, reloj y menú Inicio con buscador).
- `quickshell/overview`, `meter`, `wall`, `idle`, `focus`, `burrow`, `cutelock`, `askpass`: shells de pinxie
  (solo activos en el tema 0).
- `quickshell/music/shell.qml`: ventana de música tematizada para los temas 1-9.

Siempre queda **una barra** por tema. `SUPER + SHIFT + W` reinicia la barra activa y
`SUPER + SHIFT + B` alterna Waybar/Quickshell en los temas 1-6/8/9 (en Aero y pinxie solo reinicia su barra).
`bar-toggle.sh`, `bar-restart.sh` y `theme-switch.sh` distinguen la barra Quickshell real
(`pgrep -f "quickshell/bar"`) y Aero (`pgrep -f "quickshell-aero"`) del shell de música (que también es un
proceso `quickshell`). El lanzamiento al iniciar sesión lo decide `hypr/scripts/start-bar.sh` según
`waybar/.current-theme`.

Quickshell se instala con el paquete `extra/quickshell` (incluido en `install.sh`).
En esta máquina quedó una copia de prueba en `~/.local` con el wrapper `~/.local/bin/qs` (versionado:
usa la copia local si existe y si no `quickshell` del sistema; hace `exec -a qs` para que los
`pgrep -f "qs -c ..."` de pinxie funcionen).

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

El módulo `custom/mpd` de Waybar ahora corre `hypr/scripts/music-pill.sh` (ver "Ventana de música, pill y
ecualizador"): muestra `♪ <fuente> · <tema>` (fuente = `Helium`, `MPD`, ...), la nota animada y el estado
`playing` (latido por CSS). Click izquierdo abre la ventana de música, derecho play/pausa, medio siguiente,
rueda anterior/siguiente. El Tema 7 usa el mismo script en su taskbar. Requiere `playerctl` y `jq`.

`SUPER + LEFT/RIGHT` pasan por `hypr/scripts/music-key.sh`: si está sonando música de internet controlan el
navegador (`playerctl next/previous`); si no, usan `hypr/scripts/music-navigate.sh` sobre MPD (sincroniza la
cola con `~/Music`, da la vuelta al llegar al final/principio y evita que MPD se detenga).

## Super + H

Abre **Seanime** (`~/Applications/Seanime/Seanime.AppImage`). El menú de keybinds (`SUPER + K` / `SUPER + F1`) muestra `SUPER + H → Seanime`.

## A mano

Los AppImages grandes no se versionan. Necesitás:

- `~/Applications/Seanime/Seanime.AppImage`
- `~/Downloads/helium.AppImage` (o el `.desktop` apuntando a tu ruta)
- WhatsApp Desktop vía Flatpak: `io.github.mimbrero.WhatsAppDesktop`

Revisá también que `hyprpaper.conf` apunte a tu wallpaper real.

## Dependencias nuevas (tema 0, música y ecualizador)

- `playerctl` (teclas y pill de música), `jq` y `cliphist` (pinxie: scripts y portapapeles).
- Paquetes Qt de Quickshell: `qt6-multimedia-ffmpeg qt6-shadertools qt6-5compat qt6-svg qt6-wayland`.
- `python`, `python-pip`, `python-gobject`, `python-mutagen`; el `.venv` de `~/.config/quickshell` se crea en
  `install.sh` con `pykakasi cutlet unidic-lite numpy pillow`.
- `ffmpeg` e `imagemagick` (fotograma del fondo y capturas de `cute-cam`).
- `libnotify` (`notify-send`), `swayosd`/`pamixer` (volumen), `ffmpeg` para `cute-cam`.
- Las units `systemd/user/cute-showcase.service`, `cute-romaji.service` y `kbd-palette.service` se copian a
  `~/.config/systemd/user/` y `install.sh` hace `systemctl --user daemon-reload`; `pinxie-session.sh` las
  habilita/inicia solo mientras el tema 0 está activo (y las deshabilita al salir).
- El fondo `wallpapers/wallpaper-wallsflow-com.mp4` es arte de terceros de Wallsflow ("Cat-Eared Girl in a
  Dusk Bedroom" de Caen), para uso personal no comercial.
