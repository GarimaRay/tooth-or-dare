-- Keeps the whole game in ONE live server.
-- The first server claims a lock in MemoryStore and renews it. If Roblox opens
-- a second server anyway, its players are sent to the main server; if that
-- server is full, they are kicked with a "server full" message.
-- Set the place's server size to 42 (all chairs) for this to line up.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local TeleportService = game:GetService("TeleportService")

if RunService:IsStudio() then return end

local FULL_MESSAGE = "The crocodile island is full right now. Please back out and try again later!"
local KEY = "main"
local TTL = 45
local RENEW_EVERY = 15

local map = MemoryStoreService:GetSortedMap("SingleServerLock")
local jobId = game.JobId
local isMain = nil -- nil = unknown yet
local mainId = nil

local function claim()
	local ok, err = pcall(function()
		map:UpdateAsync(KEY, function(current)
			if current == nil or current == jobId then
				return jobId
			end
			return nil -- someone else holds it: leave it alone
		end, TTL)
	end)
	if not ok then
		warn("SingleServer lock failed:", err)
		return
	end
	local okGet, holder = pcall(map.GetAsync, map, KEY)
	if okGet and holder then
		mainId = holder
		isMain = holder == jobId
	end
end

local function sendAway(player)
	if mainId and mainId ~= jobId then
		local options = Instance.new("TeleportOptions")
		options.ServerInstanceId = mainId
		local ok = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, { player }, options)
		if ok then return end
	end
	player:Kick(FULL_MESSAGE)
end

TeleportService.TeleportInitFailed:Connect(function(player)
	-- main server is full (or gone): this player has to back out
	if player.Parent then player:Kick(FULL_MESSAGE) end
end)

local function check(player)
	if isMain == false then
		sendAway(player)
	end
end

Players.PlayerAdded:Connect(check)

claim()
for _, p in Players:GetPlayers() do check(p) end

task.spawn(function()
	while true do
		task.wait(RENEW_EVERY)
		local wasMain = isMain
		claim()
		if isMain == false and wasMain ~= false then
			for _, p in Players:GetPlayers() do sendAway(p) end
		end
	end
end)

game:BindToClose(function()
	if isMain then
		pcall(function()
			map:UpdateAsync(KEY, function(current)
				if current == jobId then return "" end -- free the lock
				return nil
			end, 1)
		end)
	end
end)
