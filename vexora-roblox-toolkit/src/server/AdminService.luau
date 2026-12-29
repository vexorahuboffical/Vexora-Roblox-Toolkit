--[=[
	Vexora Roblox Toolkit - AdminService
	Chat commands through TextChatService: "/vrt help"
]=]
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
local TextService = game:GetService("TextService")

local AdminConfig = require(script.Parent.AdminConfig)
local Commands = require(script.Parent.Commands)
local Permissions = require(script.Parent.Permissions)
local PlayerUtil = require(script.Parent.PlayerUtil)
local RemoteGuard = require(script.Parent.RemoteGuard)

local AdminService = {}

-- Text written by one user and shown to another must be filtered.
local function filterReason(text: string, fromUserId: number): string
	if text == "" then
		return "Removed by a moderator."
	end
	local ok, filtered = pcall(function()
		return TextService:FilterStringAsync(text, fromUserId):GetNonChatStringForBroadcastAsync()
	end)
	return if ok then filtered else "Removed by a moderator."
end

local function registerDefaults(commands: any, ranks: any)
	commands:register({
		name = "help",
		rank = ranks.Moderator,
		usage = "help",
		target = "none",
		run = function(actor)
			return table.concat(commands:listFor(actor.UserId), " | ")
		end,
	})

	commands:register({
		name = "kick",
		rank = ranks.Moderator,
		usage = "kick <player> [reason]",
		target = "one",
		run = function(actor, targets, args)
			targets[1]:Kick(filterReason(table.concat(args, " "), actor.UserId))
			return "Kicked " .. targets[1].Name
		end,
	})

	-- tp <player> <destination>
	commands:register({
		name = "tp",
		rank = ranks.Moderator,
		usage = "tp <players> <destination>",
		target = "many",
		allowSelf = true,
		run = function(actor, targets, args)
			local destination = commands:findPlayers(actor, args[1] or "")
			if #destination ~= 1 then
				return "Destination must be one player."
			end
			local _, _, goal = PlayerUtil.getAlive(destination[1])
			if not goal then
				return "Destination has no character."
			end
			local moved = 0
			for _, target in targets do
				local character = PlayerUtil.getAlive(target)
				if character and target ~= destination[1] then
					character:PivotTo(goal.CFrame * CFrame.new(0, 0, 4 + moved * 3))
					moved += 1
				end
			end
			return `Teleported {moved} player(s)`
		end,
	})

	local function setFrozen(targets: { any }, frozen: boolean): string
		for _, target in targets do
			local _, _, root = PlayerUtil.getAlive(target)
			if root then
				root.Anchored = frozen
			end
		end
		return if frozen then "Frozen." else "Unfrozen."
	end

	commands:register({
		name = "freeze",
		rank = ranks.Moderator,
		usage = "freeze <players>",
		target = "many",
		run = function(_, targets)
			return setFrozen(targets, true)
		end,
	})

	commands:register({
		name = "unfreeze",
		rank = ranks.Moderator,
		usage = "unfreeze <players>",
		target = "many",
		allowSelf = true,
		run = function(_, targets)
			return setFrozen(targets, false)
		end,
	})

	commands:register({
		name = "respawn",
		rank = ranks.Moderator,
		usage = "respawn <players>",
		target = "many",
		allowSelf = true,
		run = function(_, targets)
			for _, target in targets do
				task.spawn(target.LoadCharacter, target)
			end
			return "Respawned."
		end,
	})

	commands:register({
		name = "ban",
		rank = ranks.Admin,
		usage = "ban <player|userId> <days, 0 = permanent> [reason]",
		target = "userId",
		run = function(actor, targets, args)
			local days = tonumber(args[1])
			if not days or not (days >= 0 and days <= 3650) then
				return "Give a duration in days (0-3650)."
			end
			local reason = filterReason(table.concat(args, " ", 2), actor.UserId)
			Players:BanAsync({
				UserIds = { targets[1].UserId },
				Duration = if days == 0 then -1 else math.floor(days * 86400),
				DisplayReason = string.sub(reason, 1, 400),
				PrivateReason = "VRT ban by " .. actor.UserId,
				ApplyToUniverse = true,
			})
			return "Banned " .. targets[1].Name
		end,
	})

	commands:register({
		name = "unban",
		rank = ranks.Admin,
		usage = "unban <userId>",
		target = "userId",
		run = function(_, targets)
			Players:UnbanAsync({ UserIds = { targets[1].UserId }, ApplyToUniverse = true })
			return "Unbanned " .. targets[1].UserId
		end,
	})
end

-- Call once. Returns the registry so you can add your own commands.
function AdminService.start()
	local permissions = Permissions.new(AdminConfig.UserRanks)
	local commands = Commands.new(permissions, function()
		return Players:GetPlayers()
	end)
	registerDefaults(commands, Permissions.Ranks)

	if game.CreatorType == Enum.CreatorType.User then
		permissions.grant(game.CreatorId, "Owner")
	else
		task.spawn(function()
			local ok, info = pcall(GroupService.GetGroupInfoAsync, GroupService, game.CreatorId)
			if ok and info.Owner then
				permissions.grant(info.Owner.Id, "Owner")
			end
		end)
	end

	local chatCommand = Instance.new("TextChatCommand")
	chatCommand.Name = "VRTAdmin"
	chatCommand.PrimaryAlias = AdminConfig.Prefix
	chatCommand.Parent = TextChatService
	chatCommand.Triggered:Connect(function(source, message)
		local player = Players:GetPlayerByUserId(source.UserId)
		if not player or permissions.getRank(player.UserId) == Permissions.Ranks.Guest then
			return
		end
		local text = string.sub(message, #AdminConfig.Prefix + 1)
		local ok, reply = commands:execute(player, text)
		print(`[VRT audit] {player.UserId} ran "{text}" ok={ok}`)
		RemoteGuard.notify(player, reply, if ok then "success" else "error")
	end)

	return commands
end

return AdminService
