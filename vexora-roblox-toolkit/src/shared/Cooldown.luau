--[=[
	Vexora Roblox Toolkit - Cooldown
	Per-key action cooldowns. A key is usually a Player, but any non-nil value works.

	Server cooldowns are authoritative. Client cooldowns are only for UI feedback.
]=]
local Cooldown = {}
Cooldown.__index = Cooldown

export type Clock = () -> number

-- clock: optional time source in seconds (defaults to os.clock). Inject one in tests.
function Cooldown.new(clock: Clock?)
	return setmetatable({ _clock = clock or os.clock, _expiry = {} }, Cooldown)
end

function Cooldown:getRemaining(key: any, action: string): number
	local actions = self._expiry[key]
	local expiry = actions and actions[action]
	if not expiry then
		return 0
	end
	return math.max(0, expiry - self._clock())
end

function Cooldown:isReady(key: any, action: string): boolean
	return self:getRemaining(key, action) <= 0
end

function Cooldown:start(key: any, action: string, duration: number)
	assert(type(duration) == "number" and duration >= 0, "duration must be a non-negative number")
	local actions = self._expiry[key]
	if not actions then
		actions = {}
		self._expiry[key] = actions
	end
	actions[action] = self._clock() + duration
end

-- Starts the cooldown if ready. Returns (success, secondsRemaining).
function Cooldown:try(key: any, action: string, duration: number): (boolean, number)
	local remaining = self:getRemaining(key, action)
	if remaining > 0 then
		return false, remaining
	end
	self:start(key, action, duration)
	return true, 0
end

function Cooldown:reset(key: any, action: string)
	local actions = self._expiry[key]
	if actions then
		actions[action] = nil
	end
end

-- Call when a player leaves to free memory.
function Cooldown:clear(key: any)
	self._expiry[key] = nil
end

return Cooldown
