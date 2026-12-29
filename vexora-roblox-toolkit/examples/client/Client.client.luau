-- Vexora Roblox Toolkit example: loading screen, menu, notifications and VFX.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("VRT")
local Client = ReplicatedStorage:WaitForChild("VRTClient")

local Net = require(Shared.Net)
local UI = require(Client.UI)
local VFXManager = require(Client.VFXManager)

local loading = UI.loadingScreen("Vexora Roblox Toolkit")
loading.setProgress(0.3)

local remotes = ReplicatedStorage:WaitForChild(Net.Folder)

remotes:WaitForChild(Net.Notify).OnClientEvent:Connect(function(message, kind)
	UI.notify(message, kind)
end)
remotes:WaitForChild(Net.PlayEffect).OnClientEvent:Connect(function(name, position)
	VFXManager.play(name, position)
end)

local claim = remotes:WaitForChild("ClaimGift")
local useItem = remotes:WaitForChild("UseItem")
loading.setProgress(1)

UI.menu("Vexora Hub", {
	{
		text = "Claim Gift",
		callback = function()
			claim:FireServer()
		end,
	},
	{
		text = "Use Potion",
		callback = function()
			useItem:FireServer("Potion")
		end,
	},
})

task.wait(0.5)
loading.finish()
