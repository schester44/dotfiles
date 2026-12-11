local colors = require("config.colors")
local notch_widget = require("utils.notch_widget")

-- Now playing (Spotify desktop). Visible while a track is loaded; paused dims
-- the icon. Pointing at it (or ⌥S, via Karabiner) drops the now-playing panel
-- out of the notch: artwork, progress, controls (panels/spotify.json,
-- helpers/spotify_panel.py, PANELS.md). Clicking it plays / pauses.
-- Right of the notch on notched displays, a pill by the clock elsewhere (utils/notch_chip.lua).

local DIM = 0x99ffffff
local EVENT = "spotify_change"

sbar.add("event", EVENT, "com.spotify.client.PlaybackStateChanged")

local spotify = notch_widget.new("spotify", {
	side = "right",
	update_freq = 10,
	icon = { string = "󰓇", color = colors.green },
	label = { color = colors.white },
	open_on = "hover",
	on_click = function()
		sbar.exec([[osascript -e 'tell application "Spotify" to playpause']])
	end,
})

-- Only query Spotify if it is already running (tell would otherwise launch it)
local QUERY = [[pgrep -x Spotify >/dev/null && osascript -e 'tell application "Spotify" to if player state is not stopped then return (player state as string) & "|" & (artist of current track) & " - " & (name of current track)' 2>/dev/null]]

local function update()
	sbar.exec(QUERY, function(out)
		local text = type(out) == "string" and out:gsub("%s+$", "") or ""
		local state, track = text:match("^(%a+)|(.+)$")
		if track then
			local playing = state == "playing"
			spotify:set({
				drawing = true,
				icon = { color = playing and colors.green or DIM },
			})
		else
			spotify:set({ drawing = false })
		end
	end)
end

spotify:subscribe({ EVENT, "routine", "forced", "system_woke" }, update)
-- Icon only: the panel replaces the name sliding out on hover
spotify:set_collapsed(true)

update()
