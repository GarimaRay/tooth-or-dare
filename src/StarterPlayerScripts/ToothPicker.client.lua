-- Lets players tap or click teeth. The ray only looks at teeth, so the
-- crocodile's gums, jaw and head can never block a tooth on the side.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local PullTooth = ReplicatedStorage:WaitForChild("PullTooth")
local tables = workspace:WaitForChild("CrocTables")

-- only teeth that can be pulled right now; pulled teeth float away and must not block
local function teethFolders()
	local list = {}
	for _, m in tables:GetChildren() do
		local f = m:FindFirstChild("Teeth")
		if f then
			for _, t in f:GetChildren() do
				if t:GetAttribute("Active") then table.insert(list, t) end
			end
		end
	end
	return list
end

local function toothAt(pos: Vector2)
	local cam = workspace.CurrentCamera
	local ray = cam:ViewportPointToRay(pos.X, pos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = teethFolders()
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 300, params)
	if hit and hit.Instance:GetAttribute("Active") then
		return hit.Instance
	end
	return nil
end

-- hover: show a pointing hand / glow over a tooth you can pull
local hoverBox = Instance.new("SelectionBox")
hoverBox.Color3 = Color3.fromRGB(255, 230, 80)
hoverBox.LineThickness = 0.06
hoverBox.Parent = script

UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
	if not player:GetAttribute("CrocFocus") then hoverBox.Adornee = nil return end
	local loc = UserInputService:GetMouseLocation()
	hoverBox.Adornee = toothAt(loc)
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	local t = input.UserInputType
	if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
	if not player:GetAttribute("CrocFocus") then return end
	local pos
	if t == Enum.UserInputType.Touch then
		-- touch positions are already inset-corrected; add the inset back
		local inset = game:GetService("GuiService"):GetGuiInset()
		pos = Vector2.new(input.Position.X, input.Position.Y) + inset
	else
		pos = UserInputService:GetMouseLocation()
	end
	local tooth = toothAt(pos)
	if tooth then
		hoverBox.Adornee = nil
		PullTooth:FireServer(tooth)
	end
end)
