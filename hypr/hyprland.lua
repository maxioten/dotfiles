-- hyprland.lua
-- Migrado desde hyprland.conf para Hyprland 0.57 (Lua).
-- La config vieja queda en hyprland.conf como respaldo.

------------------
---- MONITOR ----
------------------

hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})

---------------------
---- ENVIRONMENT ----
---------------------

hl.env("LOG_ICONS", "1")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("SDL_VIDEODRIVER", "wayland")
hl.env("CLUTTER_BACKEND", "wayland")
hl.env("VAAPI_DRIVER", "intel-media-driver")
hl.env("LIBVA_DRIVER_NAME", "iHD")
hl.env("XDG_MENU_PREFIX", "arch-")

-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("/usr/bin/gnome-keyring-daemon --start --components=secrets")
    hl.exec_cmd("dunst")
    hl.exec_cmd("mako")
    hl.exec_cmd("bash -c 'while true; do ~/.local/bin/bateria.sh; sleep 60; done'")
    hl.exec_cmd("~/.config/hypr/scripts/start-bar.sh")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("~/.config/hypr/scripts/mpd_init.sh")
    hl.exec_cmd("~/.config/hypr/scripts/theme-colors.sh")
    hl.exec_cmd("sleep 0.5 && ~/.config/hypr/scripts/theme-wallpaper.sh")
    hl.exec_cmd("swayosd-server")
    hl.exec_cmd("~/.config/hypr/scripts/fix_audio.sh")
end)

----------------------
---- LOOK & FEEL ----
----------------------

-- Cristal Aero para la barra de tareas del Tema 7 (Quickshell)
hl.layer_rule({
    name = "aero-glass",
    match = { namespace = "^quickshell-aero$" },
    blur = true,
    ignore_alpha = 0.12,
    no_anim = true,
})
hl.layer_rule({
    name = "aero-menu-glass",
    match = { namespace = "^quickshell-aero-menu$" },
    blur = true,
    ignore_alpha = 0.12,
    no_anim = true,
})

hl.config({
    general = {
        gaps_in     = 10,
        border_size = 2,
    },

    decoration = {
        rounding = 5,
        blur = {
            enabled           = true,
            size              = 8,
            passes            = 2,
            new_optimizations = true,
        },
    },

    input = {
        kb_layout = "es",
        touchpad = {
            disable_while_typing = false,
        },
    },

    animations = {
        enabled = true,
    },
})

hl.curve("smooth", {
    type   = "bezier",
    points = { {0.25, 0.1}, {0.25, 1.0} },
})

hl.animation({ leaf = "windows",    enabled = true, speed = 7, bezier = "smooth" })
hl.animation({ leaf = "fade",       enabled = true, speed = 7, bezier = "smooth" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 6, bezier = "smooth", style = "slidevert" })
-- Capas rápidas: Wofi y menús abren en ~100 ms.
hl.animation({ leaf = "layersIn",   enabled = true, speed = 1, bezier = "smooth", style = "fade" })
hl.animation({ leaf = "layersOut",  enabled = true, speed = 1, bezier = "smooth", style = "fade" })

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

-- Música (mpc)
hl.bind("SUPER + M",     hl.dsp.exec_cmd("mpc clear && mpc add / && mpc play"))
hl.bind("SUPER + O",     hl.dsp.exec_cmd("mpc playlist | grep -q . || mpc add /; mpc play"))
hl.bind("SUPER + X",     hl.dsp.exec_cmd("mpc stop"))
hl.bind("SUPER + SPACE", hl.dsp.exec_cmd("mpc toggle"))
hl.bind("SUPER + RIGHT", hl.dsp.exec_cmd("~/.config/hypr/scripts/music-navigate.sh next"))
hl.bind("SUPER + LEFT",  hl.dsp.exec_cmd("~/.config/hypr/scripts/music-navigate.sh prev"))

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

-- Reaplicar el color de borde del tema al recargar la config.
hl.on("config.reloaded", function()
    hl.exec_cmd("~/.config/hypr/scripts/theme-colors.sh")
end)
