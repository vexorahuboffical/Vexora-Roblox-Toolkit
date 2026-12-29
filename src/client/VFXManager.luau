--[=[
	Vexora Roblox Toolkit - VFXManager
	Register named effects once, play them anywhere. Client only.
	An effect factory builds its instances and returns (rootInstance, lifetime).
]=]
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local VFXManager = {}

local MAX_ACTIVE = 40
local effects: { [string]: (Vector3) -> (Instance, number) } = {}
local active = 0

function VFXManager.register(name: string, factory: (Vector3) -> (Instance, number))
	effects[name] = factory
end

function VFXManager.play(name: string, position: Vector3): boolean
	local factory = effects[name]
	if not factory or active >= MAX_ACTIVE then
		return false
	end
	local instance, lifetime = factory(position)
	active += 1
	instance.Destroying:Once(function()
		active -= 1
	end)
	instance.Parent = workspace
	Debris:AddItem(instance, lifetime)
	return true
end

local function anchorPart(position: Vector3): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Position = position
	return part
end

VFXManager.register("Burst", function(position)
	local part = anchorPart(position)
	part.Transparency = 1
	part.Size = Vector3.one
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(Color3.fromRGB(124, 77, 255), Color3.fromRGB(0, 224, 198))
	emitter.Lifetime = NumberRange.new(0.5, 1)
	emitter.Speed = NumberRange.new(8, 16)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.LightEmission = 1
	emitter.Enabled = false
	emitter.Parent = part
	task.defer(function()
		emitter:Emit(40)
	end)
	return part, 1.5
end)

VFXManager.register("Ring", function(position)
	local part = anchorPart(position)
	part.Shape = Enum.PartType.Cylinder
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(0, 224, 198)
	part.Size = Vector3.new(0.2, 2, 2)
	part.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	task.defer(function()
		TweenService:Create(part, TweenInfo.new(0.6), { Size = Vector3.new(0.2, 18, 18), Transparency = 1 }):Play()
	end)
	return part, 0.7
end)

return VFXManager
