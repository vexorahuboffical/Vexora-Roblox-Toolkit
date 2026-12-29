--[=[
	Vexora Roblox Toolkit - RemoteGuard
	The only way the toolkit exposes client -> server remotes. Each one has a
	rate limit and an argument schema, and handler errors never reach the client.

	Validation of types is not authorization: handlers must still check that the
	player is allowed to do the thing (ownership, distance, cost, cooldown).
]=]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("VRT")
local Net = require(Shared.Net)
local RateLimiter = require(Shared.RateLimiter)
local Validator = require(Shared.Validator)

local RemoteGuard = {}

local limiters = {}

local folder = ReplicatedStorage:FindFirstChild(Net.Folder)
if not folder then
	folder = Instance.new("Folder")
	folder.Name = Net.Folder
	folder.Parent = ReplicatedStorage
end

local function getRemote(className: string, name: string): any
	local remote = folder:FindFirstChild(name)
	if not remote then
		remote = Instance.new(className)
		remote.Name = name
		remote.Parent = folder
	end
	assert(remote.ClassName == className, "remote exists with another class: " .. name)
	return remote
end

export type Options = {
	schema: { (any) -> boolean },
	burst: number?,
	perSecond: number?,
}

local function wrap(name: string, options: Options, handler: (Player, ...any) -> ...any)
	local limiter = RateLimiter.new(options.burst or 5, options.perSecond or 2)
	table.insert(limiters, limiter)

	return function(player: Player, ...: any): ...any
		if not limiter:allow(player) then
			return nil
		end
		local args = table.pack(...)
		local valid, problem = Validator.checkArgs(options.schema, args)
		if not valid then
			warn(`[VRT] rejected {name} from {player.UserId}: {problem}`)
			return nil
		end
		local results = table.pack(pcall(handler, player, table.unpack(args, 1, args.n)))
		if not results[1] then
			warn(`[VRT] handler {name} failed: {results[2]}`)
			return nil
		end
		return table.unpack(results, 2, results.n)
	end
end

function RemoteGuard.event(name: string, options: Options, handler: (Player, ...any) -> ())
	getRemote("RemoteEvent", name).OnServerEvent:Connect(wrap(name, options, handler))
end

function RemoteGuard.func(name: string, options: Options, handler: (Player, ...any) -> ...any)
	getRemote("RemoteFunction", name).OnServerInvoke = wrap(name, options, handler)
end

function RemoteGuard.notify(player: Player, message: string, kind: string?)
	getRemote("RemoteEvent", Net.Notify):FireClient(player, message, kind or "info")
end

function RemoteGuard.playEffect(effectName: string, position: Vector3)
	getRemote("RemoteEvent", Net.PlayEffect):FireAllClients(effectName, position)
end

-- Create server -> client remotes up front so clients can find them.
getRemote("RemoteEvent", Net.Notify)
getRemote("RemoteEvent", Net.PlayEffect)

Players.PlayerRemoving:Connect(function(player)
	for _, limiter in limiters do
		limiter:remove(player)
	end
end)

return RemoteGuard
