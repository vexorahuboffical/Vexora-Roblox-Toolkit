--[=[
	Vexora Roblox Toolkit - MockDataStore
	In-memory stand-in for tests and unpublished Studio places. Nothing persists.
]=]
local MockDataStore = {}
MockDataStore.__index = MockDataStore

function MockDataStore.new()
	return setmetatable({ values = {}, failures = 0 }, MockDataStore)
end

function MockDataStore:UpdateAsync(key: string, transform: (any) -> any): any
	if self.failures > 0 then
		self.failures -= 1
		error("simulated DataStore failure")
	end
	local result = transform(self.values[key])
	if result ~= nil then
		self.values[key] = result
	end
	return result
end

return MockDataStore
