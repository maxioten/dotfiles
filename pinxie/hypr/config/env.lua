hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
-- Ajustes para esta maquina (el original usa qt6ct, RedLoto2 y un monitor 2880x1800 a escala 2).

-- PATH para los comandos que lanza Hyprland (qs, jq, cute-* viven en ~/.local/bin)
local home = os.getenv("HOME") or ""
local path = os.getenv("PATH") or "/usr/local/bin:/usr/bin:/bin"
if home ~= "" and not string.find(path, home .. "/.local/bin", 1, true) then
	hl.env("PATH", home .. "/.local/bin:" .. path)
end
