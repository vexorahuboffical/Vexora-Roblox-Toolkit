--[=[
	Vexora Roblox Toolkit - Net
	Shared remote names, so server and client never drift apart.
]=]
local Net = {
	Folder = "VRT_Remotes",
	Notify = "Notify", -- server -> client (message, kind)
	PlayEffect = "PlayEffect", -- server -> client (effectName, position)
}

return Net
