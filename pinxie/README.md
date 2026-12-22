# Tema 0 — pinxie (Pixel Room)

Basado en [chiezuru/pinxie](https://github.com/chiezuru/pinxie) (`pixel-room`), agregado como **tema 0**
del sistema de temas (`ALT + 0`). Todo lo de pinxie vive aislado: se prende al entrar al tema 0 y se
apaga al salir. Los temas 1-9 (Waybar, Aero y quickshell-bar) siguen funcionando igual que antes.

## Cómo se usa

- `ALT + 0` → Tema 0 (pinxie). El atajo está en `hyprland-user.lua` y en la config de pinxie.
- `ALT + 1..9` → resto de los temas (esos atajos también están activos dentro de pinxie para poder salir).
- `theme-switch.sh 0|pinxie` es el mismo camino que usan los atajos.

Cosas de pinxie (solo activas en el tema 0):
- Barra superior (`CuteBar`), widgets del escritorio (`meter`), fondo (`wall`), idle/lock (`idle`, `cutelock`).
- **Atajos: los mismos que en el resto de los temas.** El tema 0 carga `~/.config/hypr/keybinds-user.lua`
  (el mismo archivo que usan los temas 1-9); los atajos propios de pinxie (`config/keybinds.lua`) no se cargan.
  `SUPER+D` Discord, `SUPER+E` Dolphin, etc. Las teclas de música (`SUPER+M/O/X/SPACE/LEFT/RIGHT`)
  pasan por `music-key.sh`: si está sonando música de internet (navegador: Helium, Firefox, ...) controlan
  ESA música (`playerctl`); si no, MPD como siempre (y recuerda lo último pausado para reanudarlo).
- **Ventana de música**: se abre **clickeando el pill de la barra** (el título con ♪; click izquierdo = panel,
  derecho = play/pausa, al pasar el mouse salen los botones). Trae carátula, controles, letras y ecualizador.
  El pill muestra primero la fuente (el nombre MPRIS del reproductor: `Helium`, `Firefox`, `MPD`, ...) y
  después el tema; los chips de abajo muestran lo mismo. El reproductor elegido es el que está sonando
  (si nada suena, MPD vía `mpd-mpris`); "play my music" corre `mpc play`.
- Notificaciones: las dibuja CuteNotes (el shell). Mientras el tema 0 está activo, `mako` se para;
  al salir del tema 0 se vuelve a levantar.

## Ventana de música y pill en todos los temas (1-9)

La misma ventana de música de pinxie (carátula, controles, letras con romaji, chips de reproductor) está
disponible en los temas 1-9, **tematizada con la paleta de cada tema**:

- `~/.config/quickshell/music/` es una copia de `overview/` con un shell mínimo (`shell.qml` solo abre
  `MusicPanel`). `Cute.qml` lee `~/.config/waybar/.current-theme` y aplica la paleta de ese tema
  (`themeColors`: orange, cyan, white claro, red, sertraline, madoka, aero, blacksouls, rezero).
- **El chip "equalizer" está en todos los temas** y funciona en todos: el ecualizador de pinxie (`cute-eq`)
  ahora es global. `music-eq.sh` (llamado por `start-bar.sh`, `theme-switch.sh`, `bar-restart.sh` y
  `bar-toggle.sh`) se asegura de que `cute-eq` esté corriendo y de que el filtro se aplique dentro de cada
  salida real (parlantes/Bluetooth): no crea un sink virtual ni cambia la salida por defecto.
  `pinxie-session.sh` ya no lo apaga ni restaura el sink al salir del tema 0.
  `qs -c music ipc call music equalizer` abre la ventana directo en la página del ecualizador.
- **Orden fijo de los chips**: navegador (`Helium`, `Firefox`…) → `MPD` → `equalizer`
  (`MusicPanel.orderedPlayers`).
- `music-shell.sh start|stop|restart` la lanza/apaga (`qs -c music -d`). La llaman `start-bar.sh`,
  `bar-restart.sh` y `bar-toggle.sh`; en el tema 0 no hace nada (pinxie ya trae su panel).
- **Pill de música**: `music-pill.sh` muestra `♪ <fuente> · <tema>` (fuente = nombre MPRIS del reproductor:
  `Helium`, `Firefox`, `MPD`, `Spotify`...) con la nota alternando ♪/♫ y la clase `playing`
  (las CSS de Waybar hacen latir el color). Click izquierdo abre la ventana, derecho play/pausa,
  medio siguiente, rueda anterior/siguiente.
  - Waybar (temas 1-6, 8, 9): el módulo `custom/mpd` ejecuta `music-pill.sh` en modo JSON (`interval 0.5`,
    `return-type: json`).
  - Aero (tema 7): el recuadro de música del taskbar usa `music-pill.sh --plain`, la nota salta con un Timer
    y el click izquierdo abre la ventana.
  - Barra Quickshell alternativa (bar-toggle): su módulo de música también usa `--plain` y abre la ventana.
- `bar-toggle.sh`, `bar-restart.sh` y la rama "mismo tema" de `theme-switch.sh` ahora distinguen la barra
  Quickshell real (`pgrep -f "quickshell/bar"`) y Aero (`pgrep -f "quickshell-aero"`) del shell de música
  (que también es un proceso `quickshell`), para no matarlo ni confundirlo con la barra.

## Cómo está aislado

- `~/.config/hypr/hyprland.lua` es un enrutador: si `~/.config/waybar/.current-theme` es `pinxie`
  carga `~/.config/pinxie/hypr/hyprland.lua`; si no, `~/.config/hypr/hyprland-user.lua` (tu config de siempre).
  Al cambiar entre tema 0 y el resto, `theme-switch.sh` hace `hyprctl reload` para que cambien ajustes y atajos.
- `~/.config/hypr/scripts/pinxie-session.sh start|stop`: prende/apaga todo lo de pinxie
  (quickshell overview+meter+wall+idle, equalizer, servicios `cute-showcase`/`cute-romaji`, night light,
  restaura el sink por defecto y `mako` al salir).
- `theme-wallpaper.sh 0` y `theme-colors.sh 0` tienen su caso propio.
- Los `.qml` de pinxie quedaron en `~/.config/quickshell/{overview,meter,wall,idle,focus,burrow,cutelock,askpass,scripts}`
  y el `shell.qml` propio tuyo (barra Quickshell de los temas 1-5) se movió a `~/.config/quickshell/bar/`
  (se lanza con `-p ~/.config/quickshell/bar` desde `bar-toggle.sh` / `bar-restart.sh`). Ese cambio es
  porque quickshell, si existe `~/.config/quickshell/shell.qml`, ignora los subdirectorios y `-c overview` no anda.
- El wrapper `~/.local/bin/qs` ahora hace `exec -a qs ...` para que los `pgrep -f "qs -c ..."` de pinxie funcionen.
- PATH: los atajos de Hyprland no traen `~/.local/bin`, asi que los scripts de temas lo exportan al inicio y
  `~/.config/pinxie/hypr/config/env.lua` lo agrega con `hl.env("PATH", ...)`. Sin eso, al cambiar de tema desde
  el teclado fallaba `qs`/`jq` (el tema 0 no terminaba de arrancar).
- Arranque del tema 0: primero se lanzan las shells (barra/widgets) y el fondo, despues el equalizer/idle/servicios;
  el `cute-start` de pinxie se reemplazo por los mismos pasos sin el `sleep 1`, para que el cambio sea mas rapido.
- `~/.config/quickshell/.venv`: `pykakasi cutlet unidic-lite` para las letras con romaji.

## Fondo del tema 0 (sala pixelada animada)

- `~/Pictures/Wallpapers/wallpaper-wallsflow-com.mp4` = "Cat-Eared Girl in a Dusk Bedroom" (Wallsflow, 4000×2250,
  16 s, 25 fps, arte de Caen). Es la sala pixelada de pinxie con la chica en el escritorio.
- `theme-wallpaper.sh 0` busca primero `~/temas/tema 0.*`, después `~/Pictures/Wallpapers/wallpaper-wallsflow-com.*`
  y por último cualquier imagen de `~/Pictures/Wallpapers/`.
- `qs -c wall` lo reproduce en bucle y `DayNight.qml` le aplica la luz real del sol (amanecer/atardecer/noche),
  el clima de `~/.cache/cute/weather.json` (lluvia/nubes) y el reloj del escritorio con la hora real.
  Para el efecto día/noche:
  - `~/.config/cute/daynight/assets/dn-mask.png`, `dn-light.png` (generados con
    `build/dn-masks.py` desde el video) y `dn-focus.png` (`tools/make-focus-pose.py`), usando el `.venv`
    (tiene `numpy` y `pillow`).
  - `~/.config/quickshell/wall/DayNight.qml`: lat/lon cambiadas a Montevideo (-34.9011, -56.1645); el original
    apuntaba a Surabaya.
- Para forzar una hora/luz (por ejemplo el atardecer de las capturas del repo): crear
  `~/.config/cute/daynight/daynight.json` con `{"elev": 2, "hour": 17}` (o `"weather": "clear"`); `"off": true` apaga el efecto.

## Ajustes respecto del repo original (para esta máquina)

- Monitor a `scale = 1` (el original es 2880x1800 escala 2) y `Meters` movido a `y = 656` para que entre en 1366x768.
- `kb_layout = "es"` y sin `natural_scroll` forzado (se mantiene tu preferencia de input).
- Sin `power-hz.sh` (especifico de un ASUS 120Hz), sin cursor RedLoto2 (no instalado) y sin `qt6ct` (no instalado).
- `cute-eq`: aplica el filtro dentro de cada salida real (parlantes o Bluetooth) en vez de crear un sink virtual o forzar `alsa_output`; no aparece como dispositivo y no pisa los auriculares como salida por defecto.
- `MusicPanel.qml`: elige el reproductor que está sonando (si nada suena, MPD); botón "play my music" (`mpc play`)
  en lugar de abrir Spotify; los chips muestran la fuente (`MPD` / `música de internet`).
- Terminar en pinxie usa `kitty --config ~/.config/pinxie/kitty/kitty.conf` con una paleta `themes/cute.conf` propia
  (el repo no trae `themes/cute.conf`).
- `~/.config/cute/place.json` = Montevideo (-34.9011, -56.1645) para el clima y el sol del fondo.
- Fuentes: se instaló `Maple Mono NF` (incluida en el repo). `Pixelon UI` no viene en el repo y no está instalada
  (se usa la fuente de reemplazo).

## Dependencias instaladas localmente (sin root)

- `~/.local/bin/jq` (binario estático 1.8.2) y `~/.local/bin/cliphist` (paquete Arch extraído), porque pinxie los usa.

## Para volver atrás

- `~/.local/state/pinxie-theme-backup/<fecha>/` tiene los archivos originales que se tocaron
  (hyprland.lua, scripts de temas, kitty.conf) y el wrapper `qs` viejo.
- Para salir del tema 0: `ALT + 1` (o `~/.config/hypr/scripts/theme-switch.sh 1`).
