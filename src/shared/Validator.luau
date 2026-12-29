--[=[
	Vexora Roblox Toolkit - Validator
	Composable runtime type checks for untrusted remote arguments.
	Every check is a function (value) -> boolean.
]=]
local Validator = {}

export type Check = (value: any) -> boolean

local function isFinite(value: any): boolean
	-- value == value rejects NaN
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function Validator.boolean(value: any): boolean
	return type(value) == "boolean"
end

function Validator.number(min: number?, max: number?): Check
	return function(value)
		return isFinite(value) and (min == nil or value >= min) and (max == nil or value <= max)
	end
end

function Validator.integer(min: number?, max: number?): Check
	local inRange = Validator.number(min, max)
	return function(value)
		return inRange(value) and value % 1 == 0
	end
end

-- maxBytes is required so clients cannot send huge strings.
function Validator.string(maxBytes: number): Check
	return function(value)
		return type(value) == "string" and #value <= maxBytes and utf8.len(value) ~= nil
	end
end

function Validator.oneOf(options: { any }): Check
	return function(value)
		return value ~= nil and table.find(options, value) ~= nil
	end
end

function Validator.optional(check: Check): Check
	return function(value)
		return value == nil or check(value)
	end
end

function Validator.instanceOf(className: string): Check
	return function(value)
		return typeof(value) == "Instance" and value:IsA(className)
	end
end

-- args must come from table.pack(...). Extra or missing arguments are rejected.
function Validator.checkArgs(schema: { Check }, args: { n: number, [number]: any }): (boolean, string?)
	if args.n > #schema then
		return false, "too many arguments"
	end
	for index, check in schema do
		if not check(args[index]) then
			return false, "invalid argument #" .. index
		end
	end
	return true, nil
end

return Validator
