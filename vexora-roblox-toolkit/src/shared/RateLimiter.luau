--[=[
	Vexora Roblox Toolkit - RateLimiter
	Token bucket: allows short bursts up to `capacity`, refilling `refillPerSecond`.
]=]
local RateLimiter = {}
RateLimiter.__index = RateLimiter

function RateLimiter.new(capacity: number, refillPerSecond: number, clock: (() -> number)?)
	assert(capacity > 0, "capacity must be positive")
	assert(refillPerSecond > 0, "refillPerSecond must be positive")
	return setmetatable({
		_capacity = capacity,
		_refill = refillPerSecond,
		_clock = clock or os.clock,
		_buckets = {},
	}, RateLimiter)
end

function RateLimiter:allow(key: any, cost: number?): boolean
	local amount = cost or 1
	local now = self._clock()
	local bucket = self._buckets[key]
	if not bucket then
		bucket = { tokens = self._capacity, last = now }
		self._buckets[key] = bucket
	end

	bucket.tokens = math.min(self._capacity, bucket.tokens + (now - bucket.last) * self._refill)
	bucket.last = now

	if bucket.tokens < amount then
		return false
	end
	bucket.tokens -= amount
	return true
end

function RateLimiter:remove(key: any)
	self._buckets[key] = nil
end

return RateLimiter
