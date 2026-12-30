-- Calm island music everywhere; it fades down while you're in a match
-- (the table plays its own showdown music then).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))

local player = Players.LocalPlayer

local music = Instance.new("AudioPlayer")
music.Name = "LobbyMusic"
music.Asset = Config.LOBBY_MUSIC_ASSET
music.Looping = true
music.Volume = Config.LOBBY_MUSIC_VOLUME
music.Parent = script
local out = Instance.new("AudioDeviceOutput")
out.Parent = script
local wire = Instance.new("Wire")
wire.SourceInstance = music
wire.TargetInstance = out
wire.Parent = music
music:Play()

local tables = workspace:WaitForChild("CrocTables")
local function inMatch()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if not seat or not seat:IsDescendantOf(tables) then return false end
	local model = seat.Parent and seat.Parent.Parent
	return model and model:GetAttribute("Busy") == true
end

local ducked = false
while true do
	local should = inMatch()
	if should ~= ducked then
		ducked = should
		TweenService:Create(music, TweenInfo.new(1.5), { Volume = should and 0 or Config.LOBBY_MUSIC_VOLUME }):Play()
	end
	task.wait(0.5)
end
