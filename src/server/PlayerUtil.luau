--[=[
	Vexora Roblox Toolkit - PlayerUtil
]=]
local Players = game:GetService("Players")

local PlayerUtil = {}

-- Runs callback for current and future players. Returns the connection.
function PlayerUtil.onPlayer(callback: (Player) -> ()): RBXScriptConnection
	local connection = Players.PlayerAdded:Connect(callback)
	for _, player in Players:GetPlayers() do
		task.spawn(callback, player)
	end
	return connection
end

-- Returns (character, humanoid, rootPart) only when the player is alive.
function PlayerUtil.getAlive(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return character, humanoid, root
	end
	return nil, nil, nil
end

return PlayerUtil
