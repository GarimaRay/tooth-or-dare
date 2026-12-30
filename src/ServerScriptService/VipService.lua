-- VIP match credits: bought as Developer Products, saved per player.
-- A VIP host spends 1 match credit when their VIP match starts.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))

local VipService = {}

local okStore, store = pcall(function()
	return DataStoreService:GetDataStore("VipMatches_v1")
end)
if not okStore then store = nil end

local remotes = ReplicatedStorage:FindFirstChild("VipRemotes") or Instance.new("Folder")
remotes.Name = "VipRemotes"
local function remote(name)
	local r = remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r
end
local MenuEvent = remote("Menu") -- server -> client: open/refresh host menu
local HideEvent = remote("Hide") -- server -> client: close it
local ChooseEvent = remote("Choose") -- client -> server: (table, players, rounds)
remotes.Parent = ReplicatedStorage

local matches = {} -- [userId] = number
local hosting = {} -- [player] = table model
local productById = {}
for _, p in Config.VIP_PRODUCTS do
	if p.id and p.id ~= 0 then productById[p.id] = p end
end

local function key(userId)
	return "player_" .. userId
end

local function newData()
	return { matches = 0, receipts = {} }
end

local function load(player)
	local value = nil
	if store then
		local ok, data = pcall(store.GetAsync, store, key(player.UserId))
		if ok then value = data and data.matches or 0 end
	end
	if value == nil then value = 0 end
	if RunService:IsStudio() and value == 0 then
		value = Config.STUDIO_TEST_MATCHES
	end
	matches[player.UserId] = value
end

function VipService.getMatches(player)
	return matches[player.UserId] or 0
end

local function sendMenu(player)
	local model = hosting[player]
	if model then
		MenuEvent:FireClient(player, model, VipService.getMatches(player))
	end
end

-- Spend one match. Returns true if the host had one.
function VipService.useMatch(player)
	local uid = player.UserId
	if (matches[uid] or 0) <= 0 then return false end
	if store and not RunService:IsStudio() then
		local spent = false
		local ok, result = pcall(store.UpdateAsync, store, key(uid), function(data)
			data = data or newData()
			if (data.matches or 0) <= 0 then
				spent = false
				return nil
			end
			data.matches -= 1
			spent = true
			return data
		end)
		if not ok then
			warn("VIP useMatch failed:", result)
			return false
		end
		if result then matches[uid] = result.matches end
		return spent
	end
	matches[uid] -= 1
	return true
end

function VipService.promptHost(player, model)
	hosting[player] = model
	sendMenu(player)
end

function VipService.stopHosting(player, model)
	if hosting[player] == model then
		hosting[player] = nil
		if player.Parent then HideEvent:FireClient(player) end
	end
end

ChooseEvent.OnServerEvent:Connect(function(player, model, playerCount, rounds)
	if typeof(model) ~= "Instance" or hosting[player] ~= model then return end
	if not table.find(Config.VIP_PLAYER_CHOICES, playerCount) then return end
	if not table.find(Config.VIP_ROUND_CHOICES, rounds) then return end
	if VipService.getMatches(player) <= 0 then
		sendMenu(player)
		return
	end
	local hostSeat = model.Seats:FindFirstChild("Seat1")
	local occ = hostSeat and hostSeat.Occupant
	if not occ or Players:GetPlayerFromCharacter(occ.Parent) ~= player then return end
	if model:GetAttribute("Busy") then return end
	model:SetAttribute("Rounds", rounds)
	model:SetAttribute("Required", playerCount)
	HideEvent:FireClient(player)
end)

MarketplaceService.ProcessReceipt = function(info)
	local product = productById[info.ProductId]
	if not product then
		-- other products (donations) are handled by DonateService
		if VipService.onOtherReceipt then return VipService.onOtherReceipt(info) end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local uid = info.PlayerId
	if store then
		local ok, result = pcall(store.UpdateAsync, store, key(uid), function(data)
			data = data or newData()
			data.receipts = data.receipts or {}
			if table.find(data.receipts, info.PurchaseId) then
				return data -- already granted
			end
			data.matches = (data.matches or 0) + product.matches
			table.insert(data.receipts, info.PurchaseId)
			while #data.receipts > 50 do table.remove(data.receipts, 1) end
			return data
		end)
		if not ok then
			warn("VIP purchase save failed, will retry:", result)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		matches[uid] = result.matches
	else
		matches[uid] = (matches[uid] or 0) + product.matches
	end
	local player = Players:GetPlayerByUserId(uid)
	if player then sendMenu(player) end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

Players.PlayerAdded:Connect(load)
for _, p in Players:GetPlayers() do task.spawn(load, p) end
Players.PlayerRemoving:Connect(function(p)
	matches[p.UserId] = nil
	hosting[p] = nil
end)

return VipService
