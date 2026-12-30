-- Party popper on a win: popper + cheer sounds, a winner banner and
-- confetti raining down the screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local Celebrate = ReplicatedStorage:WaitForChild("Celebrate")
local player = Players.LocalPlayer

local output = Instance.new("AudioDeviceOutput")
output.Parent = script
local function makePlayer(asset, volume)
	local a = Instance.new("AudioPlayer")
	a.Asset = "rbxassetid://" .. asset
	a.Volume = volume
	a.Parent = script
	local w = Instance.new("Wire")
	w.SourceInstance = a
	w.TargetInstance = output
	w.Parent = a
	return a
end
local popper = makePlayer(Config.POPPER_ASSET, 1)
local popper2 = makePlayer(Config.POPPER_ASSET, 0.8)
local cheer = makePlayer(Config.CHEER_ASSET, 0.8)

local gui = Instance.new("ScreenGui")
gui.Name = "WinCelebration"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 20
gui.Parent = player:WaitForChild("PlayerGui")

local COLORS = {
	Color3.fromRGB(255, 70, 90), Color3.fromRGB(255, 210, 60), Color3.fromRGB(70, 220, 120),
	Color3.fromRGB(70, 160, 255), Color3.fromRGB(220, 90, 255), Color3.fromRGB(255, 140, 40),
}

local function play(a, delay)
	task.delay(delay or 0, function()
		a.TimePosition = 0
		a:Play()
	end)
end

local function confettiPiece()
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = COLORS[math.random(#COLORS)]
	local s = math.random(8, 16)
	f.Size = UDim2.fromOffset(s, s * (math.random() < 0.5 and 0.5 or 1.4))
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	local fromLeft = math.random() < 0.5
	f.Position = UDim2.fromScale(fromLeft and -0.02 or 1.02, 0.95)
	f.Rotation = math.random(0, 360)
	f.Parent = gui
	-- shoot up from a bottom corner like a popper, then flutter down
	local peakX = fromLeft and (0.1 + math.random() * 0.5) or (0.4 + math.random() * 0.5)
	local peakY = 0.05 + math.random() * 0.35
	local up = TweenService:Create(f, TweenInfo.new(0.6 + math.random() * 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(peakX, peakY), Rotation = f.Rotation + math.random(-360, 360),
	})
	up:Play()
	up.Completed:Once(function()
		local fall = TweenService:Create(f, TweenInfo.new(2.2 + math.random() * 1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
			Position = UDim2.fromScale(peakX + (math.random() - 0.5) * 0.2, 1.1),
			Rotation = f.Rotation + math.random(-540, 540),
			BackgroundTransparency = 0.3,
		})
		fall:Play()
		fall.Completed:Once(function() f:Destroy() end)
	end)
end

local function banner(text)
	local l = Instance.new("TextLabel")
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, 0.32)
	l.Size = UDim2.fromScale(0.8, 0.14)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = Color3.fromRGB(255, 225, 70)
	l.TextStrokeTransparency = 0
	l.TextStrokeColor3 = Color3.fromRGB(80, 40, 0)
	l.Text = text
	l.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = l
	TweenService:Create(scale, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(4.5, function()
		TweenService:Create(l, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.delay(0.6, function() l:Destroy() end)
	end)
end

Celebrate.OnClientEvent:Connect(function(winnerName, text)
	play(popper)
	play(popper2, 0.35)
	play(cheer, 0.15)
	if winnerName == player.DisplayName then
		banner("🎉 YOU WIN! 🎉")
	else
		banner("🎉 " .. tostring(winnerName) .. " WINS! 🎉")
	end
	for wave = 0, 2 do
		task.delay(wave * 0.35, function()
			for _ = 1, 45 do confettiPiece() end
		end)
	end
end)
