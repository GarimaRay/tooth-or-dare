-- "Help Niku Grow": donate buttons on the lobby board and a small screen
-- button, plus the thank-you message when someone donates.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local Thanks = ReplicatedStorage:WaitForChild("DonateThanks")
local player = Players.LocalPlayer
local tiers = Config.DONATE_PRODUCTS
local ICONS = { "🌱", "🌿", "🌳", "🌟" }

local gui = Instance.new("ScreenGui")
gui.Name = "DonateHud"
gui.ResetOnSpawn = false
gui.DisplayOrder = 15
gui.Parent = player:WaitForChild("PlayerGui")

local toastHolder = Instance.new("Frame")
toastHolder.BackgroundTransparency = 1
toastHolder.AnchorPoint = Vector2.new(0.5, 0)
toastHolder.Position = UDim2.new(0.5, 0, 0, 70)
toastHolder.Size = UDim2.new(0.7, 0, 0, 60)
toastHolder.Parent = gui

local function toast(text, color)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundColor3 = Color3.fromRGB(30, 60, 35)
	l.BackgroundTransparency = 0.15
	l.TextColor3 = color or Color3.fromRGB(190, 255, 160)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = text
	l.Parent = toastHolder
	Instance.new("UICorner", l).CornerRadius = UDim.new(0, 12)
	local pad = Instance.new("UIPadding", l)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	task.delay(5, function()
		TweenService:Create(l, TweenInfo.new(0.5), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		task.delay(0.6, function() l:Destroy() end)
	end)
end

local function buy(i)
	local t = tiers[i]
	if not t or not t.id or t.id == 0 then
		toast("Donations are coming soon 💚", Color3.fromRGB(255, 230, 150))
		return
	end
	MarketplaceService:PromptProductPurchase(player, t.id)
end

-- board buttons in the lobby
task.spawn(function()
	local board = workspace:WaitForChild("Decor"):WaitForChild("DonateBoard")
	local buttons = board:WaitForChild("Panel"):WaitForChild("DonateGui"):WaitForChild("Frame"):WaitForChild("Buttons")
	for i, t in tiers do
		local b = buttons:WaitForChild("Tier" .. i)
		b.Text = (ICONS[i] or "💚") .. "  " .. t.robux .. " R$"
		b.Activated:Connect(function() buy(i) end)
	end
end)

-- small screen button + popup, so phone players can donate from anywhere
local open = Instance.new("TextButton")
open.Name = "DonateButton"
open.AnchorPoint = Vector2.new(0, 1)
open.Position = UDim2.new(0, 12, 1, -12)
open.Size = UDim2.fromOffset(150, 44)
open.BackgroundColor3 = Color3.fromRGB(70, 170, 80)
open.TextColor3 = Color3.new(1, 1, 1)
open.Font = Enum.Font.FredokaOne
open.TextScaled = true
open.Text = "🌱 Help Niku Grow"
open.Parent = gui
Instance.new("UICorner", open).CornerRadius = UDim.new(0, 12)
local op = Instance.new("UIPadding", open)
op.PaddingTop, op.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
op.PaddingLeft, op.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)

local pop = Instance.new("Frame")
pop.Name = "DonatePopup"
pop.Visible = false
pop.AnchorPoint = Vector2.new(0.5, 0.5)
pop.Position = UDim2.fromScale(0.5, 0.5)
pop.Size = UDim2.fromOffset(300, 300)
pop.BackgroundColor3 = Color3.fromRGB(40, 70, 45)
pop.Parent = gui
Instance.new("UICorner", pop).CornerRadius = UDim.new(0, 16)
local scale = Instance.new("UIScale", pop)
local function fit()
	local vp = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.clamp(math.min(vp.X / 340, vp.Y / 340), 0.5, 1)
end
fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(10, 8)
title.Size = UDim2.new(1, -60, 0, 40)
title.Font = Enum.Font.FredokaOne
title.TextScaled = true
title.TextColor3 = Color3.fromRGB(170, 255, 140)
title.Text = "🌱 Help Niku Grow!"
title.Parent = pop
local close = Instance.new("TextButton")
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -8, 0, 8)
close.Size = UDim2.fromOffset(40, 40)
close.BackgroundColor3 = Color3.fromRGB(180, 60, 60)
close.TextColor3 = Color3.new(1, 1, 1)
close.Font = Enum.Font.FredokaOne
close.TextScaled = true
close.Text = "X"
close.Parent = pop
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 10)
close.Activated:Connect(function() pop.Visible = false end)

local colors = { Color3.fromRGB(90, 190, 90), Color3.fromRGB(60, 160, 220), Color3.fromRGB(200, 120, 230), Color3.fromRGB(255, 170, 40) }
for i, t in tiers do
	local b = Instance.new("TextButton")
	b.Position = UDim2.new(0, 16, 0, 56 + (i - 1) * 58)
	b.Size = UDim2.new(1, -32, 0, 50)
	b.BackgroundColor3 = colors[i] or colors[1]
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.Text = (ICONS[i] or "💚") .. "  Donate " .. t.robux .. " R$"
	b.Parent = pop
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 12)
	local bp = Instance.new("UIPadding", b)
	bp.PaddingTop, bp.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	b.Activated:Connect(function() buy(i) end)
end

open.Activated:Connect(function() pop.Visible = not pop.Visible end)

-- hide the button during a match so it doesn't cover the teeth
local function updateVisible()
	local inMatch = player:GetAttribute("CrocFocus") ~= nil
	open.Visible = not inMatch
	if inMatch then pop.Visible = false end
end
player:GetAttributeChangedSignal("CrocFocus"):Connect(updateVisible)
updateVisible()

-- thank-you message
local output = Instance.new("AudioDeviceOutput", script)
local popper = Instance.new("AudioPlayer")
popper.Asset = "rbxassetid://" .. Config.POPPER_ASSET
popper.Parent = script
local w = Instance.new("Wire")
w.SourceInstance, w.TargetInstance = popper, output
w.Parent = popper

Thanks.OnClientEvent:Connect(function(name, robux, isMe)
	if isMe then
		popper.TimePosition = 0
		popper:Play()
		toast("💚 THANK YOU for helping Niku grow! 💚", Color3.fromRGB(255, 230, 90))
	else
		toast("💚 " .. tostring(name) .. " donated " .. tostring(robux) .. " R$ to help Niku grow!")
	end
end)
