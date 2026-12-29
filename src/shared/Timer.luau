--[=[
	Vexora Roblox Toolkit - Timer
	A pausable countdown. It does not yield: poll getRemaining() from your own loop.
]=]
local Timer = {}
Timer.__index = Timer

function Timer.new(duration: number, clock: (() -> number)?)
	assert(duration >= 0, "duration must be non-negative")
	return setmetatable({
		_duration = duration,
		_clock = clock or os.clock,
		_elapsed = 0,
		_startedAt = nil :: number?,
	}, Timer)
end

function Timer:start()
	if not self._startedAt then
		self._startedAt = self._clock()
	end
end

function Timer:pause()
	if self._startedAt then
		self._elapsed += self._clock() - self._startedAt
		self._startedAt = nil
	end
end

function Timer:reset()
	self._elapsed = 0
	self._startedAt = nil
end

function Timer:getRemaining(): number
	local running = if self._startedAt then self._clock() - self._startedAt else 0
	return math.max(0, self._duration - self._elapsed - running)
end

function Timer:isDone(): boolean
	return self:getRemaining() <= 0
end

-- 125 -> "2:05"
function Timer.format(seconds: number): string
	local whole = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end

return Timer
