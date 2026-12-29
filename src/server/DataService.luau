--[=[
	Vexora Roblox Toolkit - DataService
	Connects DataManager to player join/leave, autosave and server shutdown.
]=]
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DataManager = require(script.Parent.DataManager)
local MockDataStore = require(script.Parent.MockDataStore)

local DataService = {}

export type Options = {
	storeName: string,
	template: { [any]: any },
	version: number?,
	migrations: { [number]: (any) -> any }?,
	autosaveInterval: number?,
	onLoaded: ((player: Player, data: any) -> ())?,
	-- Runs before the final save, so you can copy live state into data.
	onReleasing: ((player: Player, data: any) -> ())?,
}

local function openStore(name: string): any
	local ok, result = pcall(function()
		local store = DataStoreService:GetDataStore(name)
		if RunService:IsStudio() then
			store:GetAsync("__vrt_probe") -- errors when Studio API access is off
		end
		return store
	end)
	if ok then
		return result
	end
	if RunService:IsStudio() then
		warn("[VRT] DataStores unavailable in Studio. Using a temporary mock; nothing will persist.")
		return MockDataStore.new()
	end
	error(result)
end

-- Call once from a server Script.
function DataService.start(options: Options)
	local manager = DataManager.new({
		store = openStore(options.storeName),
		template = options.template,
		version = options.version,
		migrations = options.migrations,
		sessionId = function()
			return HttpService:GenerateGUID(false)
		end,
	})
	local players: { [number]: Player } = {}
	local service = {}

	function service.get(player: Player): any
		return manager:get(player.UserId)
	end

	local function onRemoving(player: Player)
		local data = manager:get(player.UserId)
		if not data or players[player.UserId] ~= player then
			return
		end
		if options.onReleasing then
			local ok, err = pcall(options.onReleasing, player, data)
			if not ok then
				warn("[VRT] onReleasing failed: " .. tostring(err))
			end
		end
		manager:release(player.UserId)
		if players[player.UserId] == player then
			players[player.UserId] = nil
		end
	end

	local function onAdded(player: Player)
		local data, reason
		for _ = 1, 5 do
			data, reason = manager:load(player.UserId)
			if data or (reason ~= "locked" and reason ~= "busy") or not player.Parent then
				break
			end
			task.wait(6)
		end

		if not data then
			player:Kick("Your data could not be loaded. Please rejoin shortly. (" .. tostring(reason) .. ")")
			return
		end
		if not player.Parent then
			manager:release(player.UserId) -- left while loading
			return
		end
		players[player.UserId] = player
		if options.onLoaded then
			options.onLoaded(player, data)
		end
	end

	Players.PlayerAdded:Connect(onAdded)
	Players.PlayerRemoving:Connect(onRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onAdded, player)
	end

	task.spawn(function()
		while true do
			task.wait(options.autosaveInterval or 90)
			for userId, player in players do
				task.spawn(function()
					local ok, reason = manager:save(userId)
					if not ok and reason == "lock_lost" then
						player:Kick("Your data session ended. Please rejoin.")
					end
				end)
			end
		end
	end)

	game:BindToClose(function()
		local pending = 0
		for _, player in players do
			pending += 1
			task.spawn(function()
				onRemoving(player)
				pending -= 1
			end)
		end
		-- Also wait for releases that PlayerRemoving already started.
		while pending > 0 or #manager:loadedIds() > 0 do
			task.wait(0.1)
		end
	end)

	return service
end

return DataService
