--[=[
	Vexora Roblox Toolkit - Commands
	Command registry, parsing, target resolution and permission checks.
	Has no Roblox dependencies so it can be unit tested.

	A "user" is anything with UserId and Name (a Player in game).
]=]
-- `warn` only exists inside Roblox; tests run on plain Luau.
local log = warn or print

local Commands = {}
Commands.__index = Commands

export type Command = {
	name: string,
	rank: number,
	usage: string,
	-- "none": no target. "one": exactly one player. "many": allows all/others.
	-- "userId": a numeric id or an online player (for bans).
	target: string,
	allowSelf: boolean?,
	run: (actor: any, targets: { any }, args: { string }) -> string?,
}

function Commands.new(permissions: any, getPlayers: () -> { any })
	return setmetatable({ _permissions = permissions, _getPlayers = getPlayers, _commands = {} }, Commands)
end

function Commands:register(command: Command)
	local name = string.lower(command.name)
	assert(not self._commands[name], "duplicate command: " .. name)
	self._commands[name] = command
end

function Commands:listFor(userId: number): { string }
	local rank = self._permissions.getRank(userId)
	local usages = {}
	for _, command in self._commands do
		if rank >= command.rank then
			table.insert(usages, command.usage)
		end
	end
	table.sort(usages)
	return usages
end

-- Returns matching players. An ambiguous name prefix matches nobody.
function Commands:findPlayers(actor: any, query: string): { any }
	local lowered = string.lower(query)
	local players = self._getPlayers()
	if lowered == "me" then
		return { actor }
	elseif lowered == "all" then
		return players
	end

	local others, matches = {}, {}
	for _, player in players do
		if player.UserId ~= actor.UserId then
			table.insert(others, player)
		end
		local name = string.lower(player.Name)
		if name == lowered then
			return { player }
		elseif string.sub(name, 1, #lowered) == lowered then
			table.insert(matches, player)
		end
	end
	if lowered == "others" then
		return others
	end
	return if #matches == 1 then matches else {}
end

local function resolveTargets(self: any, actor: any, command: Command, query: string): ({ any }?, string?)
	if command.target == "userId" then
		local userId = tonumber(query)
		if userId then
			if userId < 1 or userId % 1 ~= 0 then
				return nil, "invalid user id"
			end
			return { { UserId = userId, Name = tostring(userId) } }, nil
		end
	end

	local lowered = string.lower(query)
	if command.target ~= "many" and (lowered == "all" or lowered == "others") then
		return nil, "this command takes a single target"
	end

	local found = self:findPlayers(actor, query)
	if #found == 0 then
		return nil, "no unique player matches '" .. query .. "'"
	end
	return found, nil
end

-- text is everything after the prefix, e.g. "kick bob being rude". Returns (ok, message).
function Commands:execute(actor: any, text: string): (boolean, string)
	local args = {}
	for word in string.gmatch(string.sub(text, 1, 300), "%S+") do
		table.insert(args, word)
	end

	local name = table.remove(args, 1)
	local command = name and self._commands[string.lower(name)]
	local rank = self._permissions.getRank(actor.UserId)

	-- Same message for unknown and forbidden commands, so commands cannot be probed.
	if not command or rank < command.rank then
		return false, "Unknown command or insufficient permission."
	end

	local targets = {}
	if command.target ~= "none" then
		local query = table.remove(args, 1)
		if not query then
			return false, "Usage: " .. command.usage
		end
		local found, problem = resolveTargets(self, actor, command, query)
		if not found then
			return false, problem :: string
		end
		for _, target in found do
			if self._permissions.canTarget(actor.UserId, target.UserId, command.allowSelf) then
				table.insert(targets, target)
			end
		end
		if #targets == 0 then
			return false, "You cannot target that player."
		end
	end

	local ok, result = pcall(command.run, actor, targets, args)
	if not ok then
		log("[VRT] command failed: " .. tostring(result))
		return false, "Command failed. Check the server log."
	end
	return true, result or "Done."
end

return Commands
