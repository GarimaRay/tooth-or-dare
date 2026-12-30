-- On-screen match info while you're in a match: a banner with the table's
-- status (whose turn, timer, players left) and a big "YOUR TURN!" when it's you.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local tables = workspace:WaitForChild("CrocTables")

local gui = Instance.new("ScreenGui")
gui.Name = "TurnHud"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local banner = Instance.new("TextLabel")
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, 12)
banner.Size = UDim2.new(0.6, 0, 0.09, 0)
banner.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
banner.BackgroundTransparency = 0.25
banner.Font = Enum.Font.FredokaOne
banner.TextScaled = true
banner.TextColor3 = Color3.new(1, 1, 1)
banner.TextStrokeTransparency = 0.4
banner.Text = ""
banner.Parent = gui
Instance.new("UICorner", banner).CornerRadius = UDim.new(0, 12)
local bannerPad = Instance.new("UIPadding", banner)
bannerPad.PaddingLeft = UDim.new(0, 12); bannerPad.PaddingRight = UDim.new(0, 12)
bannerPad.PaddingTop = UDim.new(0, 4); bannerPad.PaddingBottom = UDim.new(0, 4)
local sizeLimit = Instance.new("UITextSizeConstraint", banner); sizeLimit.MaxTextSize = 34

local yourTurn = Instance.new("TextLabel")
yourTurn.AnchorPoint = Vector2.new(0.5, 1)
yourTurn.Position = UDim2.new(0.5, 0, 0.92, 0)
yourTurn.Size = UDim2.new(0.5, 0, 0.13, 0)
yourTurn.BackgroundTransparency = 1
yourTurn.Font = Enum.Font.FredokaOne
yourTurn.TextScaled = true
yourTurn.TextColor3 = Color3.fromRGB(255, 215, 60)
yourTurn.TextStrokeTransparency = 0
yourTurn.Text = "🦷 YOUR TURN! Tap a tooth"
yourTurn.Visible = false
yourTurn.Parent = gui
local yourScale = Instance.new("UIScale", yourTurn)

local pulse = TweenService:Create(yourScale, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.12 })

-- sounds just for you (2D): chime when your turn starts, ticks for the last 5 seconds
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local output = Instance.new("AudioDeviceOutput")
output.Parent = script
local function sound(asset, volume)
	local a = Instance.new("AudioPlayer")
	a.Asset = asset
	a.Volume = volume
	a.Parent = script
	local w = Instance.new("Wire")
	w.SourceInstance = a
	w.TargetInstance = output
	w.Parent = a
	return a
end
local chime = sound(Config.TURN_CHIME_ASSET, 1)
local tick = sound(Config.TICK_ASSET, 0.8)
local function play(a)
	a:Stop()
	a.TimePosition = 0
	a:Play()
end
local lastLeft = nil

local function currentTable()
	local name = player:GetAttribute("CrocFocus")
	return name and tables:FindFirstChild(name)
end

while true do
	local model = currentTable()
	if model then
		gui.Enabled = true
		local msg = model:FindFirstChild("StatusAnchor") and model.StatusAnchor.Status.Message
		banner.Text = msg and msg.Text or ""
		local mine = model:GetAttribute("TurnUserId") == player.UserId
		if mine ~= yourTurn.Visible then
			yourTurn.Visible = mine
			if mine then
				pulse:Play()
				play(chime)
			else
				pulse:Cancel(); yourScale.Scale = 1
			end
		end
		local left = model:GetAttribute("TurnLeft")
		if mine and left and left <= 5 and left ~= lastLeft then
			play(tick)
		end
		lastLeft = left
		banner.BackgroundColor3 = mine and Color3.fromRGB(150, 110, 20) or Color3.fromRGB(20, 20, 30)
	else
		gui.Enabled = false
		yourTurn.Visible = false
		pulse:Cancel()
	end
	task.wait(0.15)
end
