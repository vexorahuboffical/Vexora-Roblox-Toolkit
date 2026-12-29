local T = require("./TestKit")
local DataManager = require("../src/server/DataManager")
local MockDataStore = require("../src/server/MockDataStore")

local nextId = 0
local function manager(store, extra)
	local options = {
		store = store,
		template = { coins = 0, settings = { music = true } },
		sessionId = function()
			nextId += 1
			return "s" .. nextId
		end,
		wait = function() end,
		clock = function()
			return 1000
		end,
	}
	for key, value in extra or {} do
		options[key] = value
	end
	return DataManager.new(options)
end

T.test("save, release and reload", function()
	local store = MockDataStore.new()
	local a = manager(store)
	local data = a:load(1)
	data.coins = 50
	T.equal(a:release(1), true)
	T.equal(store.values.player_1.lock, nil)
	T.equal(manager(store):load(1).coins, 50)
end)

T.test("second server is locked out", function()
	local store = MockDataStore.new()
	manager(store):load(1)
	local data, reason = manager(store):load(1)
	T.equal(data, nil)
	T.equal(reason, "locked")
end)

T.test("stale lock is taken over and old server cannot overwrite", function()
	local store = MockDataStore.new()
	local old = manager(store)
	old:load(1).coins = 1
	local new = manager(store, {
		clock = function()
			return 5000
		end,
	})
	new:load(1).coins = 2
	local ok, reason = old:save(1)
	T.equal(ok, false)
	T.equal(reason, "lock_lost")
	T.equal(new:release(1), true)
	T.equal(store.values.player_1.data.coins, 2)
end)

T.test("retries transient failures, refuses to save unloaded data", function()
	local store = MockDataStore.new()
	store.failures = 2
	local a = manager(store)
	T.equal(a:load(1) ~= nil, true)
	store.failures = 99
	local b = manager(store)
	local data, reason = b:load(2)
	T.equal(data, nil)
	T.equal(reason, "store_error")
	T.equal(b:save(2), false)
	T.equal(store.values.player_2, nil)
end)

T.test("corrupt and newer records are left untouched", function()
	local store = MockDataStore.new()
	store.values.player_1 = "garbage"
	store.values.player_2 = { version = 9, data = {} }
	local _, first = manager(store):load(1)
	local _, second = manager(store):load(2)
	T.equal(first, "corrupt")
	T.equal(second, "newer_version")
	T.equal(store.values.player_1, "garbage")
	T.equal(store.values.player_2.version, 9)
end)

T.test("migrates and reconciles", function()
	local store = MockDataStore.new()
	store.values.player_1 = { version = 1, data = { money = 7, settings = {} } }
	local a = manager(store, {
		version = 2,
		migrations = {
			[1] = function(data)
				data.coins, data.money = data.money, nil
				return data
			end,
		},
	})
	local data = a:load(1)
	T.equal(data.coins, 7)
	T.equal(data.settings.music, true)
end)

return nil
