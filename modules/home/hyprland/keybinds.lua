---------------------
---- KEYBINDINGS ----
---------------------
-- See https://wiki.hypr.land/Configuring/Binds/ for more.
-- hl.BindOptions flags used below:
--   locked    -> still works while an input inhibitor (lockscreen) is active
--   repeating -> repeats while held
--   mouse     -> mouse drag bind

local mainMod = "SUPER"

hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd("kitty"))
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
-- hl.bind(mainMod .. " + M", hl.dsp.exit())
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("pkill rofi || rofi -show drun -modes drun"))
hl.bind(mainMod .. " + Tab", hl.dsp.exec_cmd("qs ipc call switcher next"))

hl.bind(mainMod .. " + Escape", hl.dsp.exec_cmd("power-menu"))
hl.bind(mainMod .. " + CTRL + L", hl.dsp.exec_cmd("loginctl lock-session"))
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd("open-project --rofi"))
hl.bind(mainMod .. " + T", hl.dsp.exec_cmd("thunar"))
hl.bind(mainMod .. " + O", hl.dsp.exec_cmd("kitty --title obsidian --directory ~/Documents/obsidian -e nvim"))
hl.bind(mainMod .. " + period", hl.dsp.exec_cmd("emoji-picker"))

-- pkill would kill itself (its args contain "clipse-app"), so just spawn it.
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd("kitty --class clipse-app -e clipse"))
hl.bind(mainMod .. " + S", hl.dsp.exec_cmd("bw-pass"))

-- Native cursor zoom
hl.config({ binds = { scroll_event_delay = 0 } })

local function zoomBy(factor)
	local current = hl.get_config("cursor.zoom_factor") or 1
	hl.config({ cursor = { zoom_factor = math.max(1, math.min(10, current * factor)) } })
end

hl.bind(mainMod .. " + mouse_up", function()
	zoomBy(1.2)
end, { description = "Zoom in" })
hl.bind(mainMod .. " + mouse_down", function()
	zoomBy(1 / 1.2)
end, { description = "Zoom out" })
hl.gesture({
	fingers = 3,
	direction = "vertical",
	-- mods = mainMod,
	action = {
		update = function(e)
			zoomBy(math.exp(-e.delta.y * 0.02))
		end,
	},
})

-- Move focus
hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))

-- Move window
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.move({ direction = "down" }))
hl.bind(mainMod .. " + SHIFT + K", hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + L", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + left", hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + down", hl.dsp.window.move({ direction = "down" }))
hl.bind(mainMod .. " + SHIFT + up", hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + I", hl.dsp.layout("swapsplit"))

hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ action = "toggle", mode = "fullscreen" }))
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.window.pin())

-- Kiosk mode: hides the bar and lets Firefox fake-fullscreen (chrome hidden) on this workspace.
local kioskDecoupleFirefoxFullscreen = hl.window_rule({
	name = "kiosk-decouple-firefox-fullscreen",
	match = { class = "^(firefox)$" },
	sync_fullscreen = false,
	enabled = false,
})

local kioskWorkspaces = {}

local function applyKioskBar(workspaceId)
	kioskDecoupleFirefoxFullscreen:set_enabled(kioskWorkspaces[workspaceId] == true)
end

-- Re-apply whenever the focused workspace changes, so returning to a
-- workspace always shows its own kiosk state, not whatever was last toggled.
hl.on("workspace.active", function(ws)
	applyKioskBar(ws.id)
end)

hl.bind(mainMod .. " + B", function()
	local ws = hl.get_active_workspace()
	if not ws then
		return
	end

	kioskWorkspaces[ws.id] = not kioskWorkspaces[ws.id]
	applyKioskBar(ws.id)

	hl.exec_cmd("qs ipc call bar setKiosk " .. ws.id .. " " .. tostring(kioskWorkspaces[ws.id]))
end)

-- Gaps/border/rounding
local gapsHidden = false

hl.bind(mainMod .. " + minus", function()
	gapsHidden = not gapsHidden

	if gapsHidden then
		hl.config({
			general = { gaps_in = 0, gaps_out = 0, border_size = 0 },
			decoration = { rounding = 0 },
		})
	else
		hl.config({
			general = { gaps_in = DEFAULT_GAPS_IN, gaps_out = DEFAULT_GAPS_OUT, border_size = DEFAULT_BORDER_SIZE },
			decoration = { rounding = DEFAULT_ROUNDING },
		})
	end
end)

-- Switch / move-to workspaces with mainMod (+ SHIFT) + [1-0]
for i = 1, 10 do
	local key = i % 10 -- 10 maps to key 0
	hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
	hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Workspaces 11 and 12 (Swiss-FR keyboard symbols)
hl.bind(mainMod .. " + apostrophe", hl.dsp.focus({ workspace = 11 }))
hl.bind(mainMod .. " + dead_circumflex", hl.dsp.focus({ workspace = 12 }))
hl.bind(mainMod .. " + SHIFT + apostrophe", hl.dsp.window.move({ workspace = 11 }))
hl.bind(mainMod .. " + SHIFT + dead_circumflex", hl.dsp.window.move({ workspace = 12 }))

-- Example special workspace (scratchpad)
-- hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"))
-- hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Screenshot
hl.bind("Print", hl.dsp.exec_cmd("screenshot"))

-- Screenshot for claude: file in `/tmp/claude-inbox`, path copied to the clipboard
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("screenshot --claude"))

-- Screenshot current screen with 5 seconds delay + cursor
hl.bind(mainMod .. " + Print", hl.dsp.exec_cmd("screenshot --delay"))

-- Screenshot for claude with 5 seconds delay: file in `/tmp/claude-inbox`, path copied to the clipboard
hl.bind(mainMod .. " + SHIFT + Print", hl.dsp.exec_cmd("screenshot --delay --claude"))

-- Move / resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Volume controls
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
	{ locked = true, repeating = true }
)
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })

-- Microphone mute
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("F20", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true }) -- Keychron K8 Pro custom binding

-- Brightness controls
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"), { locked = true, repeating = true })

-- Media controls
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

------------------------
---- Resize submap  ----
------------------------
hl.bind(mainMod .. " + R", hl.dsp.submap("resize"))

hl.define_submap("resize", function()
	hl.bind("l", hl.dsp.window.resize({ x = 20, y = 0, relative = true }), { repeating = true })
	hl.bind("h", hl.dsp.window.resize({ x = -20, y = 0, relative = true }), { repeating = true })
	hl.bind("k", hl.dsp.window.resize({ x = 0, y = -20, relative = true }), { repeating = true })
	hl.bind("j", hl.dsp.window.resize({ x = 0, y = 20, relative = true }), { repeating = true })

	-- Back to the global submap
	hl.bind("escape", hl.dsp.submap("reset"))
end)
