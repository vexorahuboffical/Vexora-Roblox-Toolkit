--[=[
	Vexora Roblox Toolkit - UI
	Animated buttons, notifications, loading screen and menu. Client only.
]=]
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

local UI = {}

local QUICK = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local notificationList: Frame? = nil
local notificationCount = 0

local function tween(object: Instance, goal: { [string]: any }, info: TweenInfo?)
	TweenService:Create(object, info or QUICK, goal):Play()
end

local function round(object: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = Theme.Corner
	corner.Parent = object
end

local function screen(name: string, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.DisplayOrder = order
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

local function label(parent: Instance, text: string, size: number): TextLabel
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.Font = Theme.Font
	item.Text = text
	item.TextSize = size
	item.TextColor3 = Theme.Text
	item.TextWrapped = true
	item.Parent = parent
	return item
end

function UI.button(parent: Instance, text: string, onClick: () -> ()): TextButton
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, 0, 0, 44)
	button.BackgroundColor3 = Theme.Primary
	button.AutoButtonColor = false
	button.Font = Theme.Font
	button.Text = text
	button.TextSize = 18
	button.TextColor3 = Theme.Text
	button.Parent = parent
	round(button)

	local scale = Instance.new("UIScale")
	scale.Parent = button

	local function animate(size: number, color: Color3)
		tween(scale, { Scale = size })
		tween(button, { BackgroundColor3 = color })
	end

	button.MouseEnter:Connect(function()
		animate(1.04, Theme.Primary:Lerp(Theme.Accent, 0.3))
	end)
	button.MouseLeave:Connect(function()
		animate(1, Theme.Primary)
	end)
	button.MouseButton1Down:Connect(function()
		animate(0.95, Theme.Primary)
	end)
	button.MouseButton1Up:Connect(function()
		animate(1, Theme.Primary)
	end)
	button.Activated:Connect(onClick) -- works with mouse, touch and gamepad

	return button
end

-- kind: "info" | "success" | "error"
function UI.notify(message: string, kind: string?, duration: number?)
	if not notificationList then
		local list = Instance.new("Frame")
		list.AnchorPoint = Vector2.new(1, 1)
		list.Position = UDim2.new(1, -12, 1, -12)
		list.Size = UDim2.new(0, 280, 0.6, 0)
		list.BackgroundTransparency = 1
		list.Parent = screen("VRT_Notifications", 50)
		local layout = Instance.new("UIListLayout")
		layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Padding = UDim.new(0, 8)
		layout.Parent = list
		notificationList = list
	end
	local list = notificationList :: Frame

	local existing = {}
	for _, child in list:GetChildren() do
		if child:IsA("TextLabel") then
			table.insert(existing, child)
		end
	end
	if #existing >= 5 then
		table.sort(existing, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		existing[1]:Destroy()
	end

	local toast = label(list, message, 15)
	notificationCount += 1
	toast.LayoutOrder = notificationCount
	toast.Size = UDim2.new(1, 0, 0, 0)
	toast.AutomaticSize = Enum.AutomaticSize.Y
	toast.BackgroundColor3 = if kind == "success"
		then Theme.Success
		elseif kind == "error" then Theme.Error
		else Theme.Surface
	toast.BackgroundTransparency = 1
	toast.TextTransparency = 1
	round(toast)

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 10)
	padding.PaddingBottom = UDim.new(0, 10)
	padding.PaddingLeft = UDim.new(0, 10)
	padding.PaddingRight = UDim.new(0, 10)
	padding.Parent = toast

	tween(toast, { BackgroundTransparency = 0, TextTransparency = 0 })
	task.delay(duration or 4, function()
		if toast.Parent then
			tween(toast, { BackgroundTransparency = 1, TextTransparency = 1 })
			task.wait(QUICK.Time)
			toast:Destroy()
		end
	end)
end

-- Returns { setProgress(0..1), finish() }.
function UI.loadingScreen(title: string)
	local gui = screen("VRT_Loading", 100)
	gui.IgnoreGuiInset = true

	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Theme.Background
	back.Active = true
	back.Parent = gui

	local heading = label(back, title, 32)
	heading.Size = UDim2.new(1, 0, 0, 50)
	heading.Position = UDim2.fromScale(0, 0.38)

	local brand = label(back, "Vexora Hub", 16)
	brand.TextColor3 = Theme.Accent
	brand.Size = UDim2.new(1, 0, 0, 24)
	brand.Position = UDim2.fromScale(0, 0.47)

	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(0.5, 0)
	track.Position = UDim2.fromScale(0.5, 0.55)
	track.Size = UDim2.new(0.5, 0, 0, 10)
	track.BackgroundColor3 = Theme.Surface
	track.Parent = back
	round(track)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Theme.Accent
	fill.Parent = track
	round(fill)

	return {
		setProgress = function(value: number)
			tween(fill, { Size = UDim2.fromScale(math.clamp(value, 0, 1), 1) })
		end,
		finish = function()
			gui:Destroy()
		end,
	}
end

-- entries: { { text = string, callback = () -> () } }. Returns the ScreenGui.
function UI.menu(title: string, entries: { { text: string, callback: () -> () } }): ScreenGui
	local gui = screen("VRT_Menu", 10)

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0, 0.5)
	panel.Position = UDim2.new(0, 12, 0.5, 0)
	panel.Size = UDim2.fromOffset(220, 0)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundColor3 = Theme.Background
	panel.Visible = false
	panel.Parent = gui
	round(panel)

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = panel

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 12)
	padding.PaddingBottom = UDim.new(0, 12)
	padding.PaddingLeft = UDim.new(0, 12)
	padding.PaddingRight = UDim.new(0, 12)
	padding.Parent = panel

	local heading = label(panel, title, 20)
	heading.Size = UDim2.new(1, 0, 0, 30)

	for index, entry in entries do
		UI.button(panel, entry.text, entry.callback).LayoutOrder = index
	end

	local toggle = UI.button(gui, "Menu", function()
		panel.Visible = not panel.Visible
	end)
	toggle.AnchorPoint = Vector2.new(0, 1)
	toggle.Position = UDim2.new(0, 12, 0.5, -150)
	toggle.Size = UDim2.fromOffset(90, 36)

	return gui
end

return UI
