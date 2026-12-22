-- Enrutador de configuracion segun el tema activo (~/.config/waybar/.current-theme).
-- Tema 0 (pinxie): ~/.config/pinxie/hypr  |  Resto de temas: ~/.config/hypr/hyprland-user.lua
local home = os.getenv("HOME")

local function current_theme()
    local f = io.open(home .. "/.config/waybar/.current-theme", "r")
    if not f then return "" end
    local t = f:read("*l") or ""
    f:close()
    return t
end

if current_theme() == "pinxie" then
    package.path = home .. "/.config/pinxie/hypr/?.lua;"
        .. home .. "/.config/pinxie/hypr/?/init.lua;"
        .. package.path
    dofile(home .. "/.config/pinxie/hypr/hyprland.lua")
else
    dofile(home .. "/.config/hypr/hyprland-user.lua")
end
