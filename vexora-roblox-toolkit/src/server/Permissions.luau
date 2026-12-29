--[=[
	Vexora Roblox Toolkit - Permissions
	Admin rank resolution and hierarchy rules. Server only.
]=]
local Permissions = {}

Permissions.Ranks = { Guest = 0, Moderator = 1, Admin = 2, Owner = 3 }

-- userRanks: { [userId] = "Moderator" | "Admin" | "Owner" }
function Permissions.new(userRanks: { [number]: string })
	local lookup = {}
	for userId, rankName in userRanks do
		local rank = Permissions.Ranks[rankName]
		assert(rank, "unknown rank: " .. tostring(rankName))
		lookup[userId] = rank
	end

	local self = {}

	function self.getRank(userId: number): number
		return lookup[userId] or Permissions.Ranks.Guest
	end

	-- Raises a rank at runtime (used for game and group owners). Never lowers one.
	function self.grant(userId: number, rankName: string)
		local rank = assert(Permissions.Ranks[rankName], "unknown rank")
		lookup[userId] = math.max(self.getRank(userId), rank)
	end

	-- Staff may only act on users ranked strictly below them.
	function self.canTarget(actorId: number, targetId: number, allowSelf: boolean?): boolean
		if actorId == targetId then
			return allowSelf == true
		end
		return self.getRank(actorId) > self.getRank(targetId)
	end

	return self
end

return Permissions
