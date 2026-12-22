require("config/variables")
require("config/env")
require("config/autostart")
require("config/monitors")
require("config/settings")
-- Atajos: los mismos que el resto de los temas (no se carga config/keybinds.lua de pinxie)
dofile(os.getenv("HOME") .. "/.config/hypr/keybinds-user.lua")

-- keep browser, chat and music apps fully opaque
hl.window_rule({
	name = "opaque-apps",
	match = { class = "^(zen|vesktop|com\\.rtosta\\.zapzap|Spotify)$" },
	opaque = true,
})

-- chat apps live in their special workspaces: ZapZap on ALT+Z, Vesktop on ALT+A
hl.window_rule({ name = "zapzap-special", match = { class = "^(com\\.rtosta\\.zapzap|zapzap)$" }, workspace = "special:z" })
hl.window_rule({ name = "vesktop-special", match = { class = "^vesktop$" }, workspace = "special:a" })

-- sddm-theme / Ctrl-P live preview: open the test login screen floating & centered
-- (tiled, it gets squeezed into a tile and glitches on hover)
hl.window_rule({
	name = "sddm-greeter-preview",
	match = { class = "^sddm-greeter-qt6$" },
	float = true,
	center = true,
	opaque = true, -- windows are 90% opaque by default; the terminal behind bled through
})

-- Burrow's "choose a file" / "save as" windows (for other apps): float in the middle, like a dialog
hl.window_rule({
	name = "burrow-picker",
	match = { title = "^Burrow · .*" },
	float = true,
	center = true,
	size = "1000 680",
})

-- grub-theme / Ctrl-P live preview: GRUB boots in a QEMU window (grub2-theme-preview);
-- float it centered, big enough to see the 1440x900 boot screen
hl.window_rule({
	name = "grub-preview-qemu",
	match = { class = "^qemu$" },
	float = true,
	center = true,
	size = "1200 780",
})

-- workspace overview: blur what's behind it (only while it's open)
hl.layer_rule({ name = "overview-blur", match = { namespace = "^overview$" }, blur = true, ignore_alpha = 0.2 })

-- Super+X drop-down terminal: slides down from the top edge (and back up), soft blur behind it
hl.layer_rule({ name = "dropterm", match = { namespace = "^kitty-quick-access$" }, animation = "slide top", blur = true, ignore_alpha = 0.2 })
