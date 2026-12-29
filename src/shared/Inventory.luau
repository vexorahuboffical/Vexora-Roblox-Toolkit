--[=[
	Vexora Roblox Toolkit - Inventory
	Slot-based inventory with stacking. add() and remove() are all-or-nothing.

	catalog:  { [itemId] = { name = string, maxStack = number } }
	Saved form (DataStore safe): { { id = string, count = number }, ... }
]=]
local Inventory = {}
Inventory.__index = Inventory

export type ItemDefinition = { name: string, maxStack: number }
export type Stack = { id: string, count: number }

local function isPositiveInteger(value: any): boolean
	return type(value) == "number" and value > 0 and value < math.huge and value % 1 == 0
end

function Inventory.new(catalog: { [string]: ItemDefinition }, maxSlots: number, saved: { Stack }?)
	assert(isPositiveInteger(maxSlots), "maxSlots must be a positive integer")
	for id, item in catalog do
		assert(isPositiveInteger(item.maxStack), "invalid maxStack for item " .. id)
	end

	local slots = {}
	for _, stack in saved or ({} :: { Stack }) do
		-- Unknown ids are kept so that removing an item from the catalog never wipes player data.
		if type(stack) == "table" and type(stack.id) == "string" and isPositiveInteger(stack.count) then
			table.insert(slots, { id = stack.id, count = stack.count })
		end
	end

	return setmetatable({ _catalog = catalog, _maxSlots = maxSlots, _slots = slots }, Inventory)
end

function Inventory:count(id: string): number
	local total = 0
	for _, stack in self._slots do
		if stack.id == id then
			total += stack.count
		end
	end
	return total
end

function Inventory:spaceFor(id: string): number
	local item = self._catalog[id]
	if not item then
		return 0
	end
	local space = math.max(0, self._maxSlots - #self._slots) * item.maxStack
	for _, stack in self._slots do
		if stack.id == id then
			space += math.max(0, item.maxStack - stack.count)
		end
	end
	return space
end

function Inventory:add(id: string, amount: number): (boolean, string?)
	local item = self._catalog[id]
	if not item then
		return false, "unknown item"
	end
	if not isPositiveInteger(amount) then
		return false, "amount must be a positive integer"
	end
	if amount > self:spaceFor(id) then
		return false, "inventory full"
	end

	local left = amount
	for _, stack in self._slots do
		if stack.id == id and stack.count < item.maxStack then
			local moved = math.min(left, item.maxStack - stack.count)
			stack.count += moved
			left -= moved
		end
	end
	while left > 0 do
		local moved = math.min(left, item.maxStack)
		table.insert(self._slots, { id = id, count = moved })
		left -= moved
	end
	return true, nil
end

function Inventory:remove(id: string, amount: number): (boolean, string?)
	if not isPositiveInteger(amount) then
		return false, "amount must be a positive integer"
	end
	if self:count(id) < amount then
		return false, "not enough items"
	end

	local left = amount
	for index = #self._slots, 1, -1 do
		local stack = self._slots[index]
		if stack.id == id then
			local taken = math.min(left, stack.count)
			stack.count -= taken
			left -= taken
			if stack.count == 0 then
				table.remove(self._slots, index)
			end
			if left == 0 then
				break
			end
		end
	end
	return true, nil
end

-- Returns a copy, safe to save or send to the client.
function Inventory:serialize(): { Stack }
	local copy = {}
	for index, stack in self._slots do
		copy[index] = { id = stack.id, count = stack.count }
	end
	return copy
end

return Inventory
