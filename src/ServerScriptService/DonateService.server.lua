-- "Help Niku Grow" donations: Developer Products from GameConfig.DONATE_PRODUCTS.
-- Saves each player's total, shows a Top Helpers board and thanks donors.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local VipService = require(ServerScriptService:WaitForChild("VipService"))

local Thanks = ReplicatedStorage:FindFirstChild("DonateThanks") or Instance.new("RemoteEvent")
Thanks.Name = "DonateThanks"
Thanks.Parent = ReplicatedStorage

local tierById = {}
for _, t in Config.DONATE_PRODUCTS do
	if t.id and t.id ~= 0 then tierById[t.id] = t end
end

local live = not RunService:IsStudio()
local store, ordered
if live then
	pcall(function()
		store = DataStoreService:GetDataStore("NikuDonations_v1")
		ordered = DataStoreService:GetOrderedDataStore("NikuDonors_v1")
	end)
end
local studioTotals = {} -- [userId] = robux, Studio only

local board = workspace:WaitForChild("Decor"):WaitForChild("DonateBoard")
local topFrame = board:WaitForChild("Panel"):WaitForChild("DonateGui"):WaitForChild("Frame"):WaitForChild("TopDonors")

local nameCache = {}
local function nameOf(userId)
	if nameCache[userId] then return nameCache[userId] end
	local p = Players:GetPlayerByUserId(userId)
	local name = p and p.DisplayName
	if not name then
		local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		name = ok and n or "Helper"
	end
	nameCache[userId] = name
	return name
end

local function refreshBoard()
	local rows = {}
	if ordered then
		local ok, pages = pcall(ordered.GetSortedAsync, ordered, false, 8)
		if ok then
			for _, e in pages:GetCurrentPage() do
				table.insert(rows, { uid = tonumber((tostring(e.key):gsub("player_", ""))), robux = e.value })
			end
		end
	else
		for uid, r in studioTotals do table.insert(rows, { uid = uid, robux = r }) end
		table.sort(rows, function(a, b) return a.robux > b.robux end)
	end
	local medals = { "🥇", "🥈", "🥉" }
	for i = 1, 8 do
		local label = topFrame:FindFirstChild("Row" .. i)
		local r = rows[i]
		if label then
			if r and r.uid then
				label.Text = (medals[i] or (i .. ".")) .. " " .. nameOf(r.uid) .. "  " .. r.robux .. " R$"
			else
				label.Text = (i == 1 and #rows == 0) and "Be the first helper!" or ""
			end
		end
	end
end

-- returns total after adding, or nil if it failed (Roblox will retry the receipt)
local function addDonation(uid, robux, receiptId)
	if not store then
		studioTotals[uid] = (studioTotals[uid] or 0) + robux
		return studioTotals[uid]
	end
	local total
	local ok, err = pcall(store.UpdateAsync, store, "player_" .. uid, function(data)
		data = data or { total = 0, receipts = {} }
		if table.find(data.receipts, receiptId) then
			total = data.total
			return nil -- already counted
		end
		data.total += robux
		table.insert(data.receipts, receiptId)
		while #data.receipts > 50 do table.remove(data.receipts, 1) end
		total = data.total
		return data
	end)
	if not ok then
		warn("Donation save failed:", err)
		return nil
	end
	pcall(ordered.SetAsync, ordered, "player_" .. uid, total)
	return total
end

VipService.onOtherReceipt = function(info)
	local tier = tierById[info.ProductId]
	if not tier then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local total = addDonation(info.PlayerId, tier.robux, info.PurchaseId)
	if not total then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local donor = Players:GetPlayerByUserId(info.PlayerId)
	local name = donor and donor.DisplayName or nameOf(info.PlayerId)
	for _, p in Players:GetPlayers() do
		Thanks:FireClient(p, name, tier.robux, p == donor)
	end
	task.spawn(refreshBoard)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- Studio test: pretend a donation from the first player (no Robux spent)
if RunService:IsStudio() then
	local Test = ReplicatedStorage:FindFirstChild("DonateStudioTest") or Instance.new("BindableEvent")
	Test.Name = "DonateStudioTest"
	Test.Parent = ServerScriptService
	Test.Event:Connect(function(player, robux)
		addDonation(player.UserId, robux, tostring(os.clock()))
		for _, p in Players:GetPlayers() do Thanks:FireClient(p, player.DisplayName, robux, p == player) end
		refreshBoard()
	end)
end

task.spawn(function()
	while true do
		refreshBoard()
		task.wait(60)
	end
end)
