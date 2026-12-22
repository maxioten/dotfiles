---@diagnostic disable: undefined-global
local mainMod = _G.mainMod or "SUPER"
local terminal = _G.terminal or "kitty"

-- How the keys are laid out (each modifier means one thing, everywhere):
--   Super        = the desktop: windows, workspaces, panels
--   + Shift      = carry: take the window along (move it, send it to a workspace)
--   + Ctrl       = size / amount: resize, volume, brightness, "and then edit"
--   + Alt        = the alternative way of doing the same thing (maximize instead of fullscreen, whole screen instead of a part...)
-- Mouse with Super held: drag = move · right drag = resize · middle click = close · Alt + click = float / tile
--   wheel = workspaces · Shift + wheel = carry the window there · Alt + wheel = volume · Ctrl + wheel = brightness
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind(mainMod .. " + mouse:274", hl.dsp.window.close())                                   -- middle click: close
hl.bind(mainMod .. " + ALT + mouse:272", hl.dsp.window.float({ action = "toggle" }))        -- the alternative click: float / tile

hl.bind(mainMod .. " + CTRL + Left", hl.dsp.window.resize({ x = -50, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + CTRL + Right", hl.dsp.window.resize({ x = 50, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + CTRL + Up", hl.dsp.window.resize({ x = 0, y = -50, relative = true }), { repeating = true })
hl.bind(mainMod .. " + CTRL + Down", hl.dsp.window.resize({ x = 0, y = 50, relative = true }), { repeating = true })

hl.bind(mainMod .. " + SHIFT + Left", hl.dsp.window.move({ direction = "l" }))
hl.bind(mainMod .. " + SHIFT + Right", hl.dsp.window.move({ direction = "r" }))
hl.bind(mainMod .. " + SHIFT + Up", hl.dsp.window.move({ direction = "u" }))
hl.bind(mainMod .. " + SHIFT + Down", hl.dsp.window.move({ direction = "d" }))

hl.bind(mainMod .. " + Left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + Right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + Up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + Down", hl.dsp.focus({ direction = "down" }))

hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + G", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))      -- full screen, hides the bar
hl.bind(mainMod .. " + ALT + G", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))  -- the alternative: big, keeps the bar
hl.bind(mainMod .. " + SPACE", hl.dsp.window.float({ action = "toggle" }))                            -- float / tile

-- Screenshots: one key. Fn+F6 on the G14 sends Super+Shift+S by itself, so hold Ctrl / Alt with it for the other kinds:
--   Fn+F6 = a part or a window · Ctrl = and then edit · Alt = the whole screen · Ctrl+Alt = whole screen, then edit
local cam = os.getenv("HOME") .. "/.local/bin/cute-cam "
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd(cam .. "photo"), { locked = true })
hl.bind(mainMod .. " + CTRL + SHIFT + S", hl.dsp.exec_cmd(cam .. "edit"), { locked = true })
hl.bind(mainMod .. " + ALT + SHIFT + S", hl.dsp.exec_cmd(cam .. "full"), { locked = true })
hl.bind(mainMod .. " + CTRL + ALT + SHIFT + S", hl.dsp.exec_cmd(cam .. "full-edit"), { locked = true })

-- Super+R: showcase mode, for recording (R = record): make-believe notes/clipboard/pins/calendar, quiet pop-ups and
-- the keys I press on screen. It also goes on by itself while OBS records (cute-showcase.service).
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/cute-showcase toggle"))

hl.bind("XF86PowerOff", hl.dsp.exec_cmd("~/.local/bin/cute-lock"), { locked = true })
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("~/.local/bin/cute-lock"), { locked = true })

hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
-- Alt + Space: play-pause · Alt + Shift + Left/Right: seek 5 s · Alt + Shift + Up/Down: previous/next song
hl.bind("ALT + SPACE", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("ALT + SHIFT + Left", hl.dsp.exec_cmd("playerctl position 5-"), { locked = true, repeating = true })
hl.bind("ALT + SHIFT + Right", hl.dsp.exec_cmd("playerctl position 5+"), { locked = true, repeating = true })
hl.bind("ALT + SHIFT + Up", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
hl.bind("ALT + SHIFT + Down", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-; qs -c overview ipc call osd sound volume"), { repeating = true, locked = true })
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+; qs -c overview ipc call osd sound volume"), { repeating = true, locked = true })

hl.bind(mainMod .. " + F", hl.dsp.exec_cmd("zen-browser"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd("~/.local/bin/burrow"))  -- Burrow, my pixel file manager (~/.config/quickshell/burrow); also the "choose a file" window for other apps
hl.bind(mainMod .. " + SHIFT + E", hl.dsp.exec_cmd("qs -c overview ipc call mood toggle"))  -- how was today? → a new Emotion Logbook entry (also asks once each evening from 20:30)
hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd(terminal))

hl.bind(mainMod .. " + CTRL + ALT + R", hl.dsp.exec_cmd("~/.local/bin/cute-shell-restart"))  -- emergency: restart my shell (hard to press by accident; a key, because the panels are gone when it's needed)
hl.bind(mainMod .. " + C", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/cute-clip toggle"))
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("qs -c overview ipc call launcher toggle"))
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("qs -c overview ipc call panel toggle music"))
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd("qs -c overview ipc call panel toggle system"))
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd("~/.local/bin/cute-wall pick"))
hl.bind(mainMod .. " + S", hl.dsp.exec_cmd("qs -c overview ipc call panel toggle calendar"))
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("qs -c overview ipc call panel toggle network"))
hl.bind(mainMod .. " + O", hl.dsp.exec_cmd("qs -c overview ipc call bar quiet"))  -- do not disturb on/off
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd("qs -c overview ipc call panel toggle volume"))
hl.bind(mainMod .. " + comma", hl.dsp.exec_cmd("qs -c overview ipc call workshop toggle ''"))  -- my settings workshop (Super + , like "settings" in most apps)
hl.bind(mainMod .. " + ALT + B", hl.dsp.exec_cmd("qs -c overview ipc call bar autohide"))  -- the bar: hide by itself or stay

for i = 1, 10 do
	local ws = tostring(i)
	local key = tostring(i % 10)
	hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = ws }))
	hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = ws }))
end

-- Brightness: Fn + F7 lower, Fn + F8 raise
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/cute-light down"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/cute-light up"), { locked = true, repeating = true })
-- Caps lock still works as usual, this only shows the pop-up
hl.bind("Caps_Lock", hl.dsp.exec_cmd("qs -c overview ipc call osd caps"), { non_consuming = true, release = true, locked = true })

-- Hidden (special) workspaces, used all day (A = Discord, Z = WhatsApp, X = Spotify), so only two keys:
-- Alt + A / Z / X shows or hides one · Super + Alt + A / Z / X tucks the focused window into it
for _, key in ipairs({ "A", "Z", "X" }) do
	local name = key:lower()
	hl.bind("ALT + " .. key, hl.dsp.workspace.toggle_special(name))
	hl.bind(mainMod .. " + ALT + " .. key, hl.dsp.window.move({ workspace = "special:" .. name }))
end

-- Super+Alt+T: toggle the focused window between solid and translucent
local solid_classes = {}
hl.bind(mainMod .. " + ALT + T", function()
	local w = hl.get_active_window()
	if not w then return end
	local c = w.class
	solid_classes[c] = not solid_classes[c]
	hl.dispatch(hl.dsp.window.set_prop({
		prop = "opaque",
		value = solid_classes[c] and "1" or "0",
	}))
end)

-- SUPER + T: toggle pink theme between soft dark and soft light
hl.bind(mainMod .. " + T", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/theme-toggle"))

-- Super+Shift+W: the next screenshare shows the picker (window/region) instead of sharing the screen
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd("touch \"$XDG_RUNTIME_DIR/share-picker-ask\" && notify-send -a Screenshare \"Next screenshare: pick a window\" \"The share picker will ask (60 s)\""))

-- Super+Tab: workspace overview (~/.config/quickshell/overview)
hl.bind(mainMod .. " + TAB", hl.dsp.exec_cmd("qs -c overview ipc call overview toggle"))

-- Super+/: shortcut list (~/.config/quickshell/overview/Cheatsheet.qml)
hl.bind(mainMod .. " + slash", hl.dsp.exec_cmd("qs -c overview ipc call keys toggle"))

-- Super+P: pin the window: it floats and stays put on screen, following you to every workspace (press again to unpin)
-- pinned windows get a pink→lavender border and a soft bloop (borders are off everywhere else)
hl.bind(mainMod .. " + P", function()
	local w = hl.get_active_window()
	if not w then return end
	local pinning = not w.pinned
	if pinning and not w.floating then hl.dispatch(hl.dsp.window.float({ action = "enable" })) end
	hl.dispatch(hl.dsp.window.pin({ action = "toggle" }))
	local kit = os.getenv("HOME") .. "/.config/cute/sounds/kit/reusables/"
	if pinning then
		hl.dispatch(hl.dsp.window.set_prop({ prop = "border_size", value = "3" }))
		-- (the first gradient colour gets dropped, so pink is listed twice)
		hl.dispatch(hl.dsp.window.set_prop({ prop = "active_border_color", value = "rgba(ff8fb1ff) rgba(ff8fb1ff) rgba(c9a0ffff) 45deg" }))
		hl.dispatch(hl.dsp.window.set_prop({ prop = "inactive_border_color", value = "rgba(ff8fb1aa) rgba(ff8fb1aa) rgba(c9a0ffaa) 45deg" }))
		hl.dispatch(hl.dsp.exec_cmd("pw-play --volume=0.35 " .. kit .. "toggle/sfx.wav; notify-send -a Hyprland -t 1500 'Pinned ♡' 'follows you to every workspace'"))
	else
		hl.dispatch(hl.dsp.window.set_prop({ prop = "border_size", value = "unset" }))
		hl.dispatch(hl.dsp.window.set_prop({ prop = "active_border_color", value = "unset" }))
		hl.dispatch(hl.dsp.window.set_prop({ prop = "inactive_border_color", value = "unset" }))
		hl.dispatch(hl.dsp.exec_cmd("pw-play --volume=0.3 " .. kit .. "dropdown/click.wav; notify-send -a Hyprland -t 1500 'Unpinned' 'stays on this workspace now'"))
	end
end)

-- Super+Shift+C: pick a colour from the screen (copied) · Super+Shift+T: select an area, copy its text (English, Indonesian, Japanese)
hl.bind(mainMod .. " + SHIFT + C", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/cute-cam color"))   -- the chameleon (falls back to Serpantinum's picker)
hl.bind(mainMod .. " + SHIFT + T", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/cute-cam ocr"))
-- Super+Shift+Q: select an area, scan its QR code
hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/cute-cam qr"))

-- Super+Z: focus mode on/off (do not disturb, widgets hidden, stays awake, bunny timer)
hl.bind(mainMod .. " + Z", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/focus-mode"))

-- Super+J: quick note into the Notes panel · Super+. : emoji / kaomoji picker (both live in the overview shell)
hl.bind(mainMod .. " + J", hl.dsp.exec_cmd("qs -c overview ipc call note toggle"))
hl.bind(mainMod .. " + period", hl.dsp.exec_cmd("qs -c overview ipc call emoji toggle"))
-- Super+X: drop-down terminal (~/.config/kitty/quick-access-terminal.conf) · Super+G: real fullscreen, covers the bar
hl.bind(mainMod .. " + X", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/dropterm"))

-- Super+K: calculator (used often: two keys) · Super+Shift+J: all notes (Super+J jots one, Shift = the bigger version)
-- Super+Shift+Z / M / D: timer (focus's cousin), system monitor, draw (overview/Toolbox.qml; if that shell is down: Serpantinum's, cute/CuteTools.qml)
for key, tool in pairs({ ["SHIFT + J"] = "notes", K = "calculator", ["SHIFT + Z"] = "timer", ["SHIFT + M"] = "system", ["SHIFT + D"] = "draw" }) do
	hl.bind(mainMod .. " + " .. key, hl.dsp.exec_cmd("qs -c overview ipc call tools toggle " .. tool))
end

-- Workspaces without numbers: Super + [ / ] or the mouse wheel = previous / next; add Shift to carry the window along.
-- Super + ` (the ~ key, left of 1) = back to the workspace you were just on.
for _, k in ipairs({ { "bracketleft", "mouse_up", "-1" }, { "bracketright", "mouse_down", "+1" } }) do
	hl.bind(mainMod .. " + " .. k[1], hl.dsp.focus({ workspace = "e" .. k[3] }))
	hl.bind(mainMod .. " + " .. k[2], hl.dsp.focus({ workspace = "e" .. k[3] }))
	hl.bind(mainMod .. " + SHIFT + " .. k[1], hl.dsp.window.move({ workspace = "e" .. k[3] }))
	hl.bind(mainMod .. " + SHIFT + " .. k[2], hl.dsp.window.move({ workspace = "e" .. k[3] }))
end
hl.bind(mainMod .. " + grave", hl.dsp.focus({ workspace = "previous" }))
-- Super + Alt + wheel = volume, Super + Ctrl + wheel = brightness (with the same pop-ups as the keys)
hl.bind(mainMod .. " + ALT + mouse_up", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+; qs -c overview ipc call osd sound volume"))
hl.bind(mainMod .. " + ALT + mouse_down", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-; qs -c overview ipc call osd sound volume"))
hl.bind(mainMod .. " + CTRL + mouse_up", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/cute-light up"))
hl.bind(mainMod .. " + CTRL + mouse_down", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/cute-light down"))

-- Temas del sistema (integracion del tema 0): ALT+0 = pinxie, ALT+1..9 = resto
for i = 0, 9 do
	hl.bind("ALT + " .. i, hl.dsp.exec_cmd("~/.config/hypr/scripts/theme-switch.sh " .. i))
end
