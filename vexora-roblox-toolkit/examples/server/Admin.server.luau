-- Vexora Roblox Toolkit example: admin commands plus a custom command.
local ServerScriptService = game:GetService("ServerScriptService")
local Server = ServerScriptService:WaitForChild("VRTServer")

local AdminService = require(Server.AdminService)
local Permissions = require(Server.Permissions)
local RemoteGuard = require(Server.RemoteGuard)

local commands = AdminService.start()

-- /vrt announce Server restarting soon
commands:register({
	name = "announce",
	rank = Permissions.Ranks.Admin,
	usage = "announce <message>",
	target = "none",
	run = function(actor, _, args)
		local text = string.sub(table.concat(args, " "), 1, 150)
		if text == "" then
			return "Nothing to announce."
		end
		local ok, filtered = pcall(function()
			return game:GetService("TextService")
				:FilterStringAsync(text, actor.UserId)
				:GetNonChatStringForBroadcastAsync()
		end)
		if not ok then
			return "Could not filter the message."
		end
		for _, player in game:GetService("Players"):GetPlayers() do
			RemoteGuard.notify(player, filtered)
		end
		return "Announced."
	end,
})
