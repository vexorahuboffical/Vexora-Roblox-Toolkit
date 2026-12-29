local T = require("./TestKit")
local Permissions = require("../src/server/Permissions")
local Commands = require("../src/server/Commands")

local owner = { UserId = 1, Name = "Owner" }
local mod = { UserId = 2, Name = "Moddy" }
local bob = { UserId = 3, Name = "Bob" }
local bobby = { UserId = 4, Name = "Bobby" }

local function setup()
	local permissions = Permissions.new({ [1] = "Owner", [2] = "Moderator" })
	local commands = Commands.new(permissions, function()
		return { owner, mod, bob, bobby }
	end)
	local hit = {}
	for name, target in { kick = "one", freeze = "many", ban = "userId" } do
		commands:register({
			name = name,
			rank = if name == "ban" then 2 else 1,
			usage = name,
			target = target,
			run = function(_, targets)
				hit.targets = targets
				return nil
			end,
		})
	end
	return commands, hit, permissions
end

T.test("guests and low ranks are refused", function()
	local commands = setup()
	T.equal(commands:execute(bob, "kick moddy"), false)
	T.equal(commands:execute(mod, "ban bob"), false)
end)

T.test("cannot act on higher rank or yourself", function()
	local commands = setup()
	T.equal(commands:execute(mod, "kick owner"), false)
	T.equal(commands:execute(mod, "kick me"), false)
	T.equal(commands:execute(owner, "ban 1"), false)
end)

T.test("exact names win; ambiguous prefixes match nothing", function()
	local commands, hit = setup()
	T.equal(commands:execute(mod, "kick bo"), false)
	T.equal(commands:execute(mod, "KICK bob"), true)
	T.equal(hit.targets[1], bob)
end)

T.test("all skips protected players; kick is single target", function()
	local commands, hit = setup()
	T.equal(commands:execute(mod, "freeze all"), true)
	T.equal(#hit.targets, 2)
	T.equal(commands:execute(owner, "kick all"), false)
	T.equal(commands:execute(owner, "kick others"), false)
end)

T.test("offline ban by id, and grant never lowers", function()
	local commands, hit, permissions = setup()
	T.equal(commands:execute(owner, "ban 999"), true)
	T.equal(hit.targets[1].UserId, 999)
	T.equal(commands:execute(owner, "ban -5"), false)
	permissions.grant(1, "Moderator")
	T.equal(permissions.getRank(1), 3)
end)

T.test("a failing command is contained", function()
	local commands = setup()
	commands:register({
		name = "boom",
		rank = 1,
		usage = "boom",
		target = "none",
		run = function(): string?
			error("boom")
		end,
	})
	T.equal(commands:execute(mod, "boom"), false)
end)

return nil
