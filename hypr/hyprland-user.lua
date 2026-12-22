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

dofile(os.getenv("HOME") .. "/.config/hypr/keybinds-user.lua")

-- Reaplicar el color de borde del tema al recargar la config.
hl.on("config.reloaded", function()
    hl.exec_cmd("~/.config/hypr/scripts/theme-colors.sh")
end)
