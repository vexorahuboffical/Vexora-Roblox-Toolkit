--[=[
	Vexora Roblox Toolkit - DataManager
	Session-locked player data on top of any object with UpdateAsync (a DataStore).

	Safety rules:
	  * Data is never saved unless it loaded successfully.
	  * A session lock stops two servers writing the same profile.
	  * Every write uses UpdateAsync and re-checks lock ownership.

	Stored record: { version = number, data = table, lock = { id, time }? }
]=]
-- `warn` only exists inside Roblox; tests run on plain Luau.
local log = warn or print

local DataManager = {}
DataManager.__index = DataManager

export type Options = {
	store: any,
	template: { [any]: any },
	sessionId: () -> string, -- unique per load
	version: number?,
	migrations: { [number]: (data: any) -> any }?, -- [n] upgrades version n to n + 1
	lockTimeout: number?, -- seconds before an abandoned lock can be taken
	retries: number?,
	clock: (() -> number)?, -- must agree across servers (os.time)
	wait: ((seconds: number) -> ())?,
}

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, child in value do
		copy[key] = deepCopy(child)
	end
	return copy
end

-- Adds keys that exist in the template but not yet in the saved data.
local function reconcile(data: any, template: any)
	for key, default in template do
		if data[key] == nil then
			data[key] = deepCopy(default)
		elseif type(default) == "table" and type(data[key]) == "table" then
			reconcile(data[key], default)
		end
	end
end

function DataManager.new(options: Options)
	return setmetatable({
		_store = options.store,
		_template = options.template,
		_sessionId = options.sessionId,
		_version = options.version or 1,
		_migrations = options.migrations or {},
		_lockTimeout = options.lockTimeout or 600,
		_retries = options.retries or 4,
		_clock = options.clock or os.time,
		_wait = options.wait or task.wait,
		_sessions = {},
		_loading = {},
	}, DataManager)
end

function DataManager:_update(userId: number, transform: (any) -> any): (boolean, any)
	local lastError
	for attempt = 1, self._retries do
		local ok, result = pcall(function()
			return self._store:UpdateAsync("player_" .. userId, function(old)
				local record = transform(old)
				if record == nil then
					return nil -- cancels the write
				end
				return record, { userId } -- tags the key for data deletion requests
			end)
		end)
		if ok then
			return true, result
		end
		lastError = result
		if attempt < self._retries then
			self._wait(2 ^ (attempt - 1))
		end
	end
	return false, lastError
end

function DataManager:_migrate(record: any): (boolean, any)
	local data = record.data
	for version = record.version, self._version - 1 do
		local migrate = self._migrations[version]
		if migrate then
			local ok, result = pcall(migrate, data)
			if not ok or type(result) ~= "table" then
				return false, nil
			end
			data = result
		end
	end
	return true, data
end

-- Returns (data, nil) or (nil, "busy" | "locked" | "corrupt" | "newer_version" | "store_error").
function DataManager:load(userId: number): (any, string?)
	if self._loading[userId] then
		return nil, "busy"
	end
	self._loading[userId] = true

	-- A quick rejoin can arrive while the previous session is still saving.
	while self._sessions[userId] and self._sessions[userId].closing do
		self._wait(0.1)
	end
	if self._sessions[userId] then
		self._loading[userId] = nil
		return nil, "busy"
	end

	local lockId = self._sessionId()
	local reason, data = nil, nil

	local ok, err = self:_update(userId, function(old)
		reason, data = nil, nil -- UpdateAsync may run this more than once
		if old ~= nil and (type(old) ~= "table" or type(old.data) ~= "table" or type(old.version) ~= "number") then
			reason = "corrupt"
			return nil
		end
		local record = if old then deepCopy(old) else { version = self._version, data = {} }
		local lock = record.lock
		if lock and lock.id ~= lockId and self._clock() - lock.time < self._lockTimeout then
			reason = "locked"
			return nil
		end
		if record.version > self._version then
			reason = "newer_version"
			return nil
		end
		local migrated, result = self:_migrate(record)
		if not migrated then
			reason = "corrupt"
			return nil
		end
		reconcile(result, self._template)
		record.version = self._version
		record.data = result
		record.lock = { id = lockId, time = self._clock() }
		data = deepCopy(result)
		return record
	end)

	self._loading[userId] = nil
	if not ok then
		log("[VRT] load failed for " .. userId .. ": " .. tostring(err))
		return nil, "store_error"
	end
	if reason then
		return nil, reason
	end

	self._sessions[userId] = { data = data, lockId = lockId, busy = false, closing = false }
	return data, nil
end

-- The live table for a loaded player. Mutate it directly on the server.
function DataManager:get(userId: number): any
	local session = self._sessions[userId]
	return if session and not session.closing then session.data else nil
end

function DataManager:_write(userId: number, session: any, release: boolean): (boolean, string?)
	while session.busy do
		self._wait(0.1)
	end
	if self._sessions[userId] ~= session then
		return false, "not_loaded"
	end
	session.busy = true

	local lost = false
	local snapshot = deepCopy(session.data)
	local ok, err = self:_update(userId, function(old)
		lost = false
		local lock = old and old.lock
		if old and (not lock or lock.id ~= session.lockId) then
			lost = true
			return nil
		end
		return {
			version = self._version,
			data = snapshot,
			lock = if release then nil else { id = session.lockId, time = self._clock() },
		}
	end)

	session.busy = false
	if lost then
		self._sessions[userId] = nil
		return false, "lock_lost"
	end
	if not ok then
		log("[VRT] save failed for " .. userId .. ": " .. tostring(err))
		return false, "store_error"
	end
	return true, nil
end

function DataManager:save(userId: number): (boolean, string?)
	local session = self._sessions[userId]
	if not session or session.closing then
		return false, "not_loaded"
	end
	return self:_write(userId, session, false)
end

-- Final save and unlock. Safe to call twice (PlayerRemoving and BindToClose).
function DataManager:release(userId: number): (boolean, string?)
	local session = self._sessions[userId]
	if not session then
		return false, "not_loaded"
	end
	if session.closing then
		while self._sessions[userId] == session do
			self._wait(0.1)
		end
		return session.saved == true, nil
	end
	session.closing = true
	local ok, reason = self:_write(userId, session, true)
	session.saved = ok
	if self._sessions[userId] == session then
		self._sessions[userId] = nil
	end
	return ok, reason
end

function DataManager:loadedIds(): { number }
	local ids = {}
	for userId in self._sessions do
		table.insert(ids, userId)
	end
	return ids
end

return DataManager
