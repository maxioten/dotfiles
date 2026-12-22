#!/bin/bash

echo -e "
󰆍  APPS Y SISTEMA
SUPER + A → Abrir Wofi
SUPER + T → Terminal (Kitty)
SUPER + E → Dolphin
SUPER + D → Discord
SUPER + W → WhatsApp
SUPER + B → Helium
SUPER + Y → Youtube
SUPER + U → Eva Undelar
SUPER + S → WhatsApp
SUPER + H → Seanime

󰍹  VENTANAS
SUPER + Q → Cerrar ventana
SUPER + F → Fullscreen
SUPER + Mouse1 → Mover ventana
SUPER + Mouse2 → Redimensionar ventana

󰖲  WORKSPACES
SUPER + 1-9 → Cambiar workspace
SUPER + SHIFT + 1-9 → Mover ventana al workspace
SUPER + ALT + 1-9 → Mover silenciosamente
SUPER + SHIFT + Scroll → Cambiar ventana de workspace

󰕾  MUSICA Y AUDIO
SUPER + O → Play música
SUPER + X → Stop música
SUPER + SPACE → Pausar/Reanudar (navegador si suena; si no MPD)
SUPER + LEFT → Canción anterior (navegador si suena; si no MPD)
SUPER + RIGHT → Siguiente canción (navegador si suena; si no MPD)
SUPER + N → Reproducir toda la carpeta

SUPER + UP → Subir volumen
SUPER + DOWN → Bajar volumen
SUPER + M → Mutear

󰄀  UTILIDADES
SUPER + P → Screenshot selección
SUPER + SHIFT + W → Reiniciar barra activa
SUPER + SHIFT + B → Alternar Waybar / Quickshell

󰏘  TEMAS
ALT + 1 → Tema 1 (cálido naranja + fondo)
ALT + 2 → Tema 2 (cyberpunk azul + fondo)
ALT + 3 → Tema 3 (blanco tinta + fondo)
ALT + 4 → Tema 4 (Berserk rojo + fondo)
ALT + 5 → Tema 5 (Sertraline + fondo)
ALT + 6 → Tema 6 (Madoka y Homura + fondo)
ALT + 7 → Tema 7 (Windows 7 Aero + Quickshell)
ALT + 8 → Tema 8 (Black Souls + fondo)
ALT + 9 → Tema 9 (Re:Zero, Subaru y Rem + fondo)
ALT + 0 → Tema 0 (pinxie Pixel Room + fondo)
Fondos: ~/temas/tema 0.*, tema 1.*, tema 2.*, tema 3.*, tema 4.*, tema 5.*, tema 6.*, tema 7.*, tema 8.* y tema 9.*

󰩈  SESION
SUPER + SHIFT + M → Salir de Hyprland
" | wofi --dmenu \
    --width 850 \
    --height 700 \
    --prompt "Hyprland Keybinds"
