-- light mode: windows solid (a see-through light window picks up the dark wallpaper and looks grey); theme-toggle sets it live too
local lightMode = false
do
	local f = io.open(os.getenv("HOME") .. "/.config/cute/theme.json", "r")
	if f then
		lightMode = f:read("*a"):find('"mode"%s*:%s*"light"') ~= nil
		f:close()
	end
end
local winOpacity = lightMode and 1.0 or 0.9

hl.config({
	general = {
		border_size = 0,
		gaps_in = 4,
		gaps_out = 6,
		float_gaps = 6,
		resize_on_border = true,
		extend_border_grab_area = 30,
		snap = {
			enabled = true,
			window_gap = 12,
			monitor_gap = 12,
			respect_gaps = true,
		},
	},

	decoration = {
		rounding = 0,
		active_opacity = winOpacity,
		inactive_opacity = winOpacity,
		dim_special = 0.3,
		blur = {
			enabled = true,
			size = 6,
			passes = 2,
			new_optimizations = true,
			xray = true,
			special = true,
			ignore_opacity = false,
		},
		shadow = {
			enabled = false,
		},
	},

	input = {
		kb_layout = "es",
		accel_profile = "flat",
		touchpad = {
			disable_while_typing = false,
		},
	},

	misc = {
		focus_on_activate = false,
		font_family = "JetBrains Mono",
		disable_hyprland_logo = true,
		disable_splash_rendering = true,
		vrr = 1,
		allow_session_lock_restore = true,   -- if my lock screen (cute-lock) ever crashes, a new one can take over
	},
})



-- Independent width (left/right) and height (top/bottom) for all special workspaces
hl.workspace_rule({
	workspace = "s[true]",
	gaps_out = {
		top = 75,
		right = 225,
		bottom = 75,
		left = 225,
	},
})



-- Cute bouncy animations








hl.curve("smooth", { type = "bezier", points = { { 0.22, 1.0 }, { 0.36, 1.0 } } })

-- My own window animations (no plugin): windows pop in with a little bounce like a game menu.
-- Closing: the window fades out fast and turns to water, drawn by the overview shell
-- (~/.config/quickshell/overview/DripLayer.qml): it runs down, drips, splashes and puddles.
-- "pop" is a spring: lower dampening = more bounce.
hl.curve("pop", { type = "spring", mass = 1, stiffness = 170, dampening = 13 })
hl.curve("nudge", { type = "spring", mass = 1, stiffness = 210, dampening = 20 })
hl.curve("drip", { type = "bezier", points = { { 0.3, 0.0 }, { 0.7, 0.6 } } })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4, spring = "pop", style = "popin 15%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.4, bezier = "drip", style = "popin 97%" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 4.5, bezier = "drip" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.4, bezier = "drip" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4, spring = "nudge" })
hl.animation({ leaf = "layers", enabled = true, speed = 3.5, bezier = "smooth", style = "fade" })
hl.animation({ leaf = "fade", enabled = true, speed = 3.5, bezier = "smooth" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "smooth", style = "slide" })
hl.animation({ leaf = "specialWorkspaceIn", enabled = true, speed = 4, bezier = "smooth", style = "slide bottom" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 4, bezier = "smooth", style = "slide bottom" })

-- (hyprimate, the liquid window plugin, was removed 2026-12-16: its close drip landed mid-window; see animations above)
