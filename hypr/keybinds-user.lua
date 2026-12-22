-- Atajos de teclado del usuario (los mismos en todos los temas, incluido el tema 0 / pinxie).
-- Se carga desde hyprland-user.lua y desde ~/.config/pinxie/hypr/hyprland.lua.
---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"

-- Waybar
hl.bind("SUPER + SHIFT + W", hl.dsp.exec_cmd("~/.config/hypr/scripts/bar-restart.sh"))
hl.bind("SUPER + SHIFT + B", hl.dsp.exec_cmd("~/.config/hypr/scripts/bar-toggle.sh"))

-- Audio (pamixer + swayosd)
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("pamixer -i 5"), { repeating = true, locked = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("pamixer -d 5"), { repeating = true, locked = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("pamixer -t"),   { locked = true })

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("swayosd-client --output-volume raise"), { locked = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("swayosd-client --output-volume lower"), { locked = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("swayosd-client --output-volume mute-toggle"), { locked = true })

-- Brillo
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("swayosd-client --brightness lower"), { repeating = true, locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("swayosd-client --brightness raise"), { repeating = true, locked = true })

-- Launchers
hl.bind("SUPER + A",  hl.dsp.exec_cmd("pkill wofi || wofi --show drun"))
hl.bind("SUPER + K",  hl.dsp.exec_cmd("pkill wofi || ~/.config/hypr/scripts/keybinds.sh"))
hl.bind("SUPER + F1", hl.dsp.exec_cmd("pkill wofi || ~/.config/hypr/scripts/keybinds.sh"))
hl.bind("SUPER + T",  hl.dsp.exec_cmd("kitty"))
hl.bind("SUPER + E",  hl.dsp.exec_cmd("dolphin"))
hl.bind("SUPER + S",  hl.dsp.exec_cmd("qpwgraph"))
hl.bind("SUPER + D",  hl.dsp.exec_cmd("discord"))
hl.bind("SUPER + B",  hl.dsp.exec_cmd("gtk-launch helium"))
hl.bind("SUPER + Y",  hl.dsp.exec_cmd("gtk-launch helium https://youtube.com"))
hl.bind("SUPER + U",  hl.dsp.exec_cmd("gtk-launch helium https://eva.interior.udelar.edu.uy/"))
hl.bind("SUPER + H",  hl.dsp.exec_cmd("~/Applications/Seanime/Seanime.AppImage --gtk-version=3"))
hl.bind("SUPER + W",  hl.dsp.exec_cmd("flatpak run io.github.mimbrero.WhatsAppDesktop"))

-- Ventanas / sesión
hl.bind("SUPER + Q",       hl.dsp.window.close())
hl.bind("SUPER + SHIFT + M", hl.dsp.exit())
hl.bind("SUPER + F",       hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
hl.bind("SUPER + N",       hl.dsp.exec_cmd("hyprshade toggle blue-light-filter"))

-- Captura
hl.bind("SUPER + P", hl.dsp.exec_cmd("grim -g \"$(slurp)\" - | wl-copy"))

-- Música: si está sonando música de internet (navegador) las teclas controlan esa; si no, MPD
hl.bind("SUPER + M",     hl.dsp.exec_cmd("~/.config/hypr/scripts/music-key.sh play-all"))
hl.bind("SUPER + O",     hl.dsp.exec_cmd("~/.config/hypr/scripts/music-key.sh play"))
hl.bind("SUPER + X",     hl.dsp.exec_cmd("~/.config/hypr/scripts/music-key.sh stop"))
hl.bind("SUPER + SPACE", hl.dsp.exec_cmd("~/.config/hypr/scripts/music-key.sh toggle"))
hl.bind("SUPER + RIGHT", hl.dsp.exec_cmd("~/.config/hypr/scripts/music-key.sh next"))
hl.bind("SUPER + LEFT",  hl.dsp.exec_cmd("~/.config/hypr/scripts/music-key.sh prev"))

-- Volumen con teclas de flecha
hl.bind("SUPER + UP",   hl.dsp.exec_cmd("pactl set-sink-volume @DEFAULT_SINK@ +5% && swayosd-client --output-volume raise"))
hl.bind("SUPER + DOWN", hl.dsp.exec_cmd("pactl set-sink-volume @DEFAULT_SINK@ -5% && swayosd-client --output-volume lower"))

-- Mute con SUPER + M (igual que antes: convive con el bind de mpc;
-- Hyprland ejecuta el primero que coincide, así que el de mpc gana).
hl.bind("SUPER + M", hl.dsp.exec_cmd("swayosd-client --output-volume mute-toggle"))

-- Workspaces
for i = 1, 9 do
    hl.bind("SUPER + " .. i,         hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
    hl.bind("SUPER + ALT + " .. i,   hl.dsp.window.move({ workspace = i, follow = false }))
end

-- Scroll de workspaces
hl.bind("SUPER + SHIFT + mouse_down", hl.dsp.window.move({ workspace = "e+1" }))
hl.bind("SUPER + SHIFT + mouse_up",   hl.dsp.window.move({ workspace = "e-1" }))

-- Mover / redimensionar con el mouse
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Temas de Waybar
hl.bind("ALT + 1", hl.dsp.exec_cmd("~/.config/hypr/scripts/theme-switch.sh 1"))
hl.bind("ALT + 2", hl.dsp.exec_cmd("~/.config/hypr/scripts/theme-switch.sh 2"))
hl.bind("ALT + 3", hl.dsp.exec_cmd("~/.config/hypr/scripts/theme-switch.sh 3"))
hl.bind("ALT + 4", hl.dsp.exec_cmd("~/.config/hypr/scripts/theme-switch.sh 4"))
hl.bind("ALT + 5", hl.dsp.exec_cmd("~/.config/hypr/scripts/theme-switch.sh 5"))
hl.bind("ALT + 6", hl.dsp.exec_cmd("~/.config/hypr/scripts/theme-switch.sh 6"))
hl.bind("ALT + 7", hl.dsp.exec_cmd("~/.config/hypr/scripts/theme-switch.sh 7"))
hl.bind("ALT + 8", hl.dsp.exec_cmd("~/.config/hypr/scripts/theme-switch.sh 8"))
hl.bind("ALT + 9", hl.dsp.exec_cmd("~/.config/hypr/scripts/theme-switch.sh 9"))
hl.bind("ALT + 0", hl.dsp.exec_cmd("~/.config/hypr/scripts/theme-switch.sh 0"))

