-- When your match starts, the camera swoops to a close-up of the open mouth
-- so you can see and click every tooth. It goes back to normal when the match ends
-- or you leave your stump. The server sets the player attribute "CrocFocus".
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local tables = workspace:WaitForChild("CrocTables")

local HEIGHT = 8 -- studs above the jaw (scaled by mouth size)
local DISTANCE = 8.5 -- studs in front of the jaw

local tween

local function closeUpFor(model)
	local jaw = model:FindFirstChild("Croc") and model.Croc:FindFirstChild("LowerJaw")
	if not jaw then return nil end
	local k = jaw.Size.X / 6 -- crocodile = 1, dragon = 1.5
	local target = (jaw.CFrame * CFrame.new(0, 1.3 * k, 0.5 * k)).Position
	local eye = (jaw.CFrame * CFrame.new(0, HEIGHT * k, DISTANCE * k)).Position
	return CFrame.lookAt(eye, target)
end

local function apply()
	if tween then tween:Cancel() end
	local name = player:GetAttribute("CrocFocus")
	local model = name and tables:FindFirstChild(name)
	local cf = model and closeUpFor(model)
	if cf then
		camera.CameraType = Enum.CameraType.Scriptable
		tween = TweenService:Create(camera, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = cf })
		tween:Play()
	else
		camera.CameraType = Enum.CameraType.Custom
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then camera.CameraSubject = hum end
	end
end

player:GetAttributeChangedSignal("CrocFocus"):Connect(apply)
player.CharacterAdded:Connect(function()
	task.wait()
	apply()
end)
apply()
