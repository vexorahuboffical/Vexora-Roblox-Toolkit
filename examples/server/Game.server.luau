-- Vexora Roblox Toolkit example: data, inventory, cooldowns and secure remotes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("VRT")
local Server = ServerScriptService:WaitForChild("VRTServer")

local Cooldown = require(Shared.Cooldown)
local Inventory = require(Shared.Inventory)
local Validator = require(Shared.Validator)
local DataService = require(Server.DataService)
local PlayerUtil = require(Server.PlayerUtil)
local RemoteGuard = require(Server.RemoteGuard)

local ITEMS = {
	Potion = { name = "Healing Potion", maxStack = 10 },
}

local cooldowns = Cooldown.new()
local inventories: { [Player]: any } = {}

local data = DataService.start({
	storeName = "VRTExample_v1",
	template = { inventory = {} },
	onLoaded = function(player, profile)
		inventories[player] = Inventory.new(ITEMS, 5, profile.inventory)
		RemoteGuard.notify(player, "Welcome to the Vexora Roblox Toolkit demo!")
	end,
})

local function commit(player: Player)
	local profile = data.get(player)
	if profile then
		profile.inventory = inventories[player]:serialize()
	end
end

RemoteGuard.event("ClaimGift", { schema = {}, burst = 3, perSecond = 1 }, function(player)
	local inventory = inventories[player]
	if not inventory or not data.get(player) then
		return
	end
	local ready, remaining = cooldowns:try(player, "gift", 30)
	if not ready then
		RemoteGuard.notify(player, `Gift ready in {math.ceil(remaining)}s`, "error")
		return
	end
	local added, problem = inventory:add("Potion", 2)
	if not added then
		cooldowns:reset(player, "gift")
		RemoteGuard.notify(player, problem, "error")
		return
	end
	commit(player)
	RemoteGuard.notify(player, `+2 Potions (you have {inventory:count("Potion")})`, "success")
	local _, _, root = PlayerUtil.getAlive(player)
	if root then
		RemoteGuard.playEffect("Burst", root.Position)
	end
end)

RemoteGuard.event("UseItem", { schema = { Validator.oneOf({ "Potion" }) } }, function(player, itemId)
	local inventory = inventories[player]
	local _, humanoid, root = PlayerUtil.getAlive(player)
	if not inventory or not data.get(player) or not humanoid or not root then
		return
	end
	if not cooldowns:try(player, "use", 2) then
		return
	end
	if not inventory:remove(itemId, 1) then
		RemoteGuard.notify(player, "You have none left.", "error")
		return
	end
	commit(player)
	humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + 25)
	RemoteGuard.playEffect("Ring", root.Position - Vector3.new(0, 2.5, 0))
end)

game:GetService("Players").PlayerRemoving:Connect(function(player)
	inventories[player] = nil
	cooldowns:clear(player)
end)
