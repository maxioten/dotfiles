hl.on("hyprland.start", function()
  -- base del sistema (la config del usuario, necesaria en cualquier tema)
  hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
  hl.exec_cmd("/usr/bin/gnome-keyring-daemon --start --components=secrets")
  hl.exec_cmd("bash -c 'while true; do ~/.local/bin/bateria.sh; sleep 60; done'")
  hl.exec_cmd("~/.config/hypr/scripts/mpd_init.sh")
  hl.exec_cmd("~/.config/hypr/scripts/fix_audio.sh")
  hl.exec_cmd("swayosd-server")
  -- pinxie (tema 0)
  hl.exec_cmd("~/.local/bin/cute-start")  -- equalizer, sleep timers, battery notes, night light, weather
  hl.exec_cmd("env MALLOC_CONF=background_thread:true,dirty_decay_ms:1000,muzzy_decay_ms:0,narenas:2 __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json qs -c meter -d")  -- desktop skins
  hl.exec_cmd("env MALLOC_CONF=background_thread:true,dirty_decay_ms:1000,muzzy_decay_ms:0,narenas:2 __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json qs -c overview -d")  -- bar, panels, overview
  hl.exec_cmd("~/.config/hypr/scripts/theme-wallpaper.sh")  -- fondo del tema 0 (qs -c wall)
  hl.exec_cmd("sleep 10; ~/.local/bin/focus-mode restore")
end)
