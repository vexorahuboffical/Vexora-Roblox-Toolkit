--[=[
	Vexora Roblox Toolkit - Config
	Merges user overrides onto defaults, failing loudly on typos and wrong types.
]=]
local Config = {}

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

local function merge(defaults: any, overrides: any, path: string): any
	local result = deepCopy(defaults)
	for key, value in overrides do
		local name = path .. tostring(key)
		local default = defaults[key]
		assert(default ~= nil, "unknown config key: " .. name)
		assert(type(default) == type(value), "wrong type for config key: " .. name)
		-- Lists and empty tables are replaced whole; dictionaries are merged.
		if type(value) == "table" and next(default) ~= nil and default[1] == nil then
			result[key] = merge(default, value, name .. ".")
		else
			result[key] = deepCopy(value)
		end
	end
	return result
end

function Config.merge<T>(defaults: T, overrides: { [any]: any }?): T
	return merge(defaults, overrides or {}, "")
end

Config.deepCopy = deepCopy

return Config
