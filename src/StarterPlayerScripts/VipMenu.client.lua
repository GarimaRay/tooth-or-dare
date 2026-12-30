-- VIP host menu: buy VIP matches, pick players and rounds.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local remotes = ReplicatedStorage:WaitForChild("VipRemotes")
local MenuEvent = remotes:WaitForChild("Menu")
local HideEvent = remotes:WaitForChild("Hide")
local ChooseEvent = remotes:WaitForChild("Choose")

local player = Players.LocalPlayer
local GOLD = Color3.fromRGB(245, 195, 60)
local DARK = Color3.fromRGB(60, 10, 14)

local gui = Instance.new("ScreenGui")
gui.Name = "VipMenu"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(1, 0.5)
frame.Position = UDim2.new(1, -16, 0.5, 0)
frame.Size = UDim2.fromOffset(300, 450)
frame.BackgroundColor3 = DARK
frame.Parent = gui

-- shrink the menu to fit small (phone) screens
local uiScale = Instance.new("UIScale")
uiScale.Parent = frame
local function fit()
	local vp = workspace.CurrentCamera.ViewportSize
	uiScale.Scale = math.clamp(math.min((vp.Y - 40) / 450, (vp.X * 0.45) / 300), 0.5, 1)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 14)
local stroke = Instance.new("UIStroke", frame); stroke.Color = GOLD; stroke.Thickness = 3
local pad = Instance.new("UIPadding", frame)
pad.PaddingTop = UDim.new(0, 10); pad.PaddingBottom = UDim.new(0, 10); pad.PaddingLeft = UDim.new(0, 12); pad.PaddingRight = UDim.new(0, 12)
local layout = Instance.new("UIListLayout", frame)
layout.Padding = UDim.new(0, 6); layout.SortOrder = Enum.SortOrder.LayoutOrder

local order = 0
local function label(text, height, color)
	order += 1
	local l = Instance.new("TextLabel")
	l.LayoutOrder = order
	l.Size = UDim2.new(1, 0, 0, height)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.Text = text
	l.Parent = frame
	return l
end

local function row()
	order += 1
	local r = Instance.new("Frame")
	r.LayoutOrder = order
	r.Size = UDim2.new(1, 0, 0, 38)
	r.BackgroundTransparency = 1
	r.Parent = frame
	local l = Instance.new("UIListLayout", r)
	l.FillDirection = Enum.FillDirection.Horizontal
	l.Padding = UDim.new(0, 6)
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	return r
end

local function button(parent, text, width, color)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, width, 1, 0)
	b.BackgroundColor3 = color or Color3.fromRGB(110, 25, 30)
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Text = text
	b.Parent = parent
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	return b
end

label("👑 VIP DRAGON", 30, GOLD)
local matchesLabel = label("VIP matches: 0", 22)

label("How many players?", 20)
local playersRow = row()
local playerButtons = {}
local chosenPlayers = 2
for _, n in Config.VIP_PLAYER_CHOICES do
	playerButtons[n] = button(playersRow, tostring(n), math.floor((270 - 6 * (#Config.VIP_PLAYER_CHOICES - 1)) / #Config.VIP_PLAYER_CHOICES))
end

label("How many rounds?", 20)
local roundsRow = row()
local roundButtons = {}
local chosenRounds = 1
for _, n in Config.VIP_ROUND_CHOICES do
	roundButtons[n] = button(roundsRow, tostring(n), 76)
end

local startRow = row()
local startButton = button(startRow, "START (uses 1 match)", 270, Color3.fromRGB(40, 150, 60))

label("Buy VIP matches", 20, GOLD)
local buyButtons = {}
for _, product in Config.VIP_PRODUCTS do
	local r = row()
	local b = button(r, product.name .. "  -  " .. product.price .. " R$", 270, Color3.fromRGB(150, 110, 20))
	b.MouseButton1Click:Connect(function()
		if not product.id or product.id == 0 then
			b.Text = "Not set up yet"
			task.delay(1.5, function() b.Text = product.name .. "  -  " .. product.price .. " R$" end)
			return
		end
		MarketplaceService:PromptProductPurchase(player, product.id)
	end)
	table.insert(buyButtons, b)
end

local currentTable = nil
local currentMatches = 0

local function refresh()
	matchesLabel.Text = "VIP matches: " .. currentMatches
	for n, b in playerButtons do
		b.BackgroundColor3 = (n == chosenPlayers) and GOLD or Color3.fromRGB(110, 25, 30)
	end
	for n, b in roundButtons do
		b.BackgroundColor3 = (n == chosenRounds) and GOLD or Color3.fromRGB(110, 25, 30)
	end
	local can = currentMatches > 0
	startButton.AutoButtonColor = can
	startButton.BackgroundColor3 = can and Color3.fromRGB(40, 150, 60) or Color3.fromRGB(80, 80, 80)
	startButton.Text = can and "START (uses 1 match)" or "Buy a VIP match first"
end

for n, b in playerButtons do
	b.MouseButton1Click:Connect(function() chosenPlayers = n; refresh() end)
end
for n, b in roundButtons do
	b.MouseButton1Click:Connect(function() chosenRounds = n; refresh() end)
end
startButton.MouseButton1Click:Connect(function()
	if currentTable and currentMatches > 0 then
		ChooseEvent:FireServer(currentTable, chosenPlayers, chosenRounds)
	end
end)

MenuEvent.OnClientEvent:Connect(function(model, matches)
	currentTable = model
	currentMatches = matches
	refresh()
	gui.Enabled = true
end)

HideEvent.OnClientEvent:Connect(function()
	gui.Enabled = false
end)
