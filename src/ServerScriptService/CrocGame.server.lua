-- Crocodile / dragon tooth game. One game per model in Workspace.CrocTables.
-- Normal tables: fill every stump -> 5s countdown -> elimination game.
-- VIP dragon tables: the host (gold stump) spends a VIP match, picks 2-7 players
-- and 1/3/5 rounds. Each round is a full elimination game; most round wins = champion.
-- Elimination: players take turns pulling teeth. The trap tooth bites: that player
-- is out, teeth reset with a new trap, and play goes on until one player is left.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local VipService = require(ServerScriptService:WaitForChild("VipService"))

-- (SoundService.DefaultListenerLocation is set to Character in the place itself)

local OPEN_ANGLE = math.rad(50)
local COUNTDOWN = 5
local TURN_TIME = 15
local NEXT_ROUND_DELAY = 3
local RESET_DELAY = 5
local CLICK_DISTANCE = 40 -- max studs from the player to the tooth

-- players tap/click teeth with the TeethPicker LocalScript, which fires this
local PullTooth = ReplicatedStorage:FindFirstChild("PullTooth") or Instance.new("RemoteEvent")
PullTooth.Name = "PullTooth"
PullTooth.Parent = ReplicatedStorage
local toothHandlers = {} -- [tooth] = function(player)

-- party popper when a match has a winner: confetti at the table and the
-- winner, plus popper + cheer sounds and a banner on players' screens
local Celebrate = ReplicatedStorage:FindFirstChild("Celebrate") or Instance.new("RemoteEvent")
Celebrate.Name = "Celebrate"
Celebrate.Parent = ReplicatedStorage

local CONFETTI_COLORS = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 90)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 210, 60)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(70, 220, 120)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(70, 160, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 90, 255)),
})

local function confettiBurst(cframe, amount, speed)
	local p = Instance.new("Part")
	p.Name = "Confetti"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(1, 1, 1)
	p.CFrame = cframe
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Shape = Enum.ParticleEmitterShape.Box
	e.Color = CONFETTI_COLORS
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0.3) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(2.5, 4)
	e.Speed = NumberRange.new(speed * 0.6, speed)
	e.SpreadAngle = Vector2.new(35, 35)
	e.Acceleration = Vector3.new(0, -14, 0)
	e.Drag = 1.2
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-300, 300)
	e.LightEmission = 0.3
	e.Rate = 0
	e.Parent = p
	p.Parent = workspace
	e:Emit(amount)
	task.delay(0.6, function() if p.Parent then e:Emit(math.floor(amount / 2)) end end)
	task.delay(6, function() p:Destroy() end)
end

local function celebrate(model, winner, players, text)
	local anchor = model:FindFirstChild("StatusAnchor")
	local center = (anchor and anchor.Position) or model:GetPivot().Position
	for i = 0, 3 do
		local a = math.rad(i * 90 + 45)
		local pos = center + Vector3.new(math.cos(a) * 6, -2, math.sin(a) * 6)
		confettiBurst(CFrame.lookAt(pos, pos + Vector3.new(-math.cos(a) * 0.4, 1, -math.sin(a) * 0.4)), 60, 38)
	end
	local root = winner and winner.Character and winner.Character:FindFirstChild("HumanoidRootPart")
	if root then
		confettiBurst(CFrame.lookAt(root.Position + Vector3.new(0, 3, 0), root.Position + Vector3.new(0, 10, 0)), 90, 30)
	end
	for _, p in players do
		if typeof(p) == "Instance" and p.Parent then Celebrate:FireClient(p, winner and winner.DisplayName or nil, text) end
	end
end

PullTooth.OnServerEvent:Connect(function(player, tooth)
	if typeof(tooth) ~= "Instance" then return end
	local handler = toothHandlers[tooth]
	if not handler then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or (root.Position - tooth.Position).Magnitude > CLICK_DISTANCE then return end
	handler(player)
end)

local SEAT_TURN = Color3.fromRGB(255, 210, 60)
local SEAT_OUT = Color3.fromRGB(70, 70, 70)
local SEAT_BITTEN = Color3.fromRGB(230, 60, 60)
local SEAT_WIN = Color3.fromRGB(80, 230, 120)

local function byNumber(a, b)
	return (tonumber(a.Name:match("%d+")) or 0) < (tonumber(b.Name:match("%d+")) or 0)
end

local function makeAudio(parent, asset, volume, looping)
	local emitter = parent:FindFirstChildOfClass("AudioEmitter") or Instance.new("AudioEmitter")
	emitter.Parent = parent
	local player = Instance.new("AudioPlayer")
	player.Asset = asset
	player.Volume = volume
	player.Looping = looping
	player.Parent = parent
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = emitter
	wire.Parent = player
	return player
end

local function setupTable(model)
	local isVip = model:GetAttribute("VIP") == true
	local seats = model.Seats:GetChildren()
	table.sort(seats, byNumber)
	local hostSeat = seats[1]
	local teeth = model.Teeth:GetChildren()
	table.sort(teeth, byNumber)
	local upper = model.Croc.UpperJaw
	local hingeClosed = upper:GetPivot()
	local center = model.Croc.LowerJaw.Position
	local msg = model.StatusAnchor.Status.Message

	local music = makeAudio(model.Croc.LowerJaw, Config.MUSIC_ASSET, Config.MUSIC_VOLUME, true)
	local biteSound = makeAudio(model.Croc.LowerJaw, Config.BITE_ASSET, Config.BITE_VOLUME, false)
	local popSound = makeAudio(model.Croc.LowerJaw, Config.POP_ASSET, 1.2, false)

	local toothHome, idleColor = {}, {}
	for _, t in teeth do toothHome[t] = t.CFrame end
	for _, seat in seats do idleColor[seat] = (seat:FindFirstChild("Top") or seat).Color end

	local angle = Instance.new("NumberValue")
	angle.Changed:Connect(function(v)
		upper:PivotTo(hingeClosed * CFrame.Angles(-v, 0, 0))
	end)

	local state = "Waiting" -- Waiting, Countdown, Playing, Between, Ended
	local matchPlayers = {} -- everyone in this match, seat order
	local alive = {}
	local turnIndex = 1
	local biteTooth = nil
	local roundId = 0
	local turnToken = 0
	local roundNumber, totalRounds = 1, 1
	local wins = {}
	local host = nil

	local function setJaw(target, time, style)
		TweenService:Create(angle, TweenInfo.new(time, style or Enum.EasingStyle.Back), { Value = target }):Play()
	end

	local function playerOnSeat(seat)
		local hum = seat.Occupant
		return hum and Players:GetPlayerFromCharacter(hum.Parent)
	end

	local function seatOf(player)
		for _, seat in seats do
			if playerOnSeat(seat) == player then return seat end
		end
	end

	local function seatedPlayers()
		local list = {}
		for _, seat in seats do
			local p = playerOnSeat(seat)
			if p then table.insert(list, p) end
		end
		return list
	end

	-- tells that player's client to zoom its camera onto this mouth (MatchCamera script)
	local function setFocus(p, on)
		if typeof(p) == "Instance" and p.Parent then
			p:SetAttribute("CrocFocus", on and model.Name or nil)
		end
	end

	-- whose turn it is: model attribute for the HUD + a yellow glow on their character
	local turnGlow = Instance.new("Highlight")
	turnGlow.Name = "TurnGlow"
	turnGlow.FillColor = Color3.fromRGB(255, 210, 60)
	turnGlow.FillTransparency = 0.6
	turnGlow.OutlineColor = Color3.fromRGB(255, 240, 120)
	turnGlow.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop

	local function setTurn(p)
		model:SetAttribute("TurnUserId", p and p.UserId or nil)
		model:SetAttribute("TurnName", p and p.DisplayName or nil)
		local char = (p and typeof(p) == "Instance") and p.Character or nil
		turnGlow.Adornee = char
		turnGlow.Parent = char and model or nil
	end

	local function clearAllFocus()
		for _, p in matchPlayers do setFocus(p, false) end
	end

	local function paint(seat, color)
		local top = seat:FindFirstChild("Top") or seat
		top.Color = color or idleColor[seat]
	end

	local function paintAll()
		for _, seat in seats do
			local p = playerOnSeat(seat)
			if state == "Playing" or state == "Between" then
				if p and table.find(alive, p) then
					paint(seat, (alive[turnIndex] == p and state == "Playing") and SEAT_TURN or nil)
				elseif p and table.find(matchPlayers, p) then
					paint(seat, SEAT_OUT)
				else
					paint(seat, nil)
				end
			else
				paint(seat, nil)
			end
		end
	end

	local function setTeethClickable(on)
		for _, t in teeth do
			t:SetAttribute("Active", on and not t:GetAttribute("Pulled") or false)
		end
	end

	local function resetTeeth()
		for _, t in teeth do
			t.CFrame = toothHome[t]
			t.Transparency = 0
			t:SetAttribute("Pulled", false)
		end
	end

	local function required()
		if isVip then return model:GetAttribute("Required") end
		return model:GetAttribute("SeatCount")
	end

	local function updateSeatLocks()
		local req = required()
		for i, seat in seats do
			if state == "Playing" or state == "Between" then
				seat.Disabled = not seat.Occupant and true or false
			elseif isVip and req then
				seat.Disabled = (i > req) and not seat.Occupant
			else
				seat.Disabled = false
			end
		end
	end

	local updateWaiting, startMatch, startRound, beginTurn, pull, endMatch

	local function resetTable()
		state = "Waiting"
		roundId += 1
		turnToken += 1
		clearAllFocus()
		setTurn(nil)
		matchPlayers, alive, wins = {}, {}, {}
		model:SetAttribute("Busy", false)
		music:Stop()
		setJaw(0, 0.4, Enum.EasingStyle.Quad)
		resetTeeth()
		setTeethClickable(false)
		if isVip then
			model:SetAttribute("Required", nil)
			model:SetAttribute("Rounds", nil)
			if host then VipService.promptHost(host, model) end
		end
		paintAll()
		updateSeatLocks()
		updateWaiting()
	end

	local function nextAliveAfter(index)
		if #alive == 0 then return 1 end
		return (index - 1) % #alive + 1
	end

	function endMatch(text, winner)
		if winner then
			local list = {}
			for _, p in matchPlayers do table.insert(list, p) end
			celebrate(model, winner, list, text)
		end
		state = "Ended"
		turnToken += 1
		setTeethClickable(false)
		music:Stop()
		msg.Text = text
		setTurn(nil)
		clearAllFocus()
		task.delay(RESET_DELAY, resetTable)
	end

	local function finishRound()
		-- one player left: they win this round
		local winner = alive[1]
		if winner then
			wins[winner] = (wins[winner] or 0) + 1
			local seat = seatOf(winner)
			if seat then paint(seat, SEAT_WIN) end
		end
		if roundNumber < totalRounds then
			state = "Between"
			msg.Text = (winner and winner.DisplayName or "Nobody") .. " wins round " .. roundNumber .. "!"
			roundNumber += 1
			local my = roundId
			task.delay(NEXT_ROUND_DELAY + 1, function()
				if roundId ~= my or state ~= "Between" then return end
				startRound(true)
			end)
			return
		end
		if totalRounds == 1 then
			endMatch("🏆 " .. (winner and winner.DisplayName or "Nobody") .. " WINS! 🏆", winner)
		else
			local best, bestWins, tie = nil, -1, false
			for _, p in matchPlayers do
				local w = wins[p] or 0
				if w > bestWins then best, bestWins, tie = p, w, false
				elseif w == bestWins then tie = true end
			end
			if tie or not best then
				endMatch("It's a tie! " .. bestWins .. " round wins each at the top")
			else
				endMatch("🏆 " .. best.DisplayName .. " is CHAMPION with " .. bestWins .. " wins! 🏆", best)
			end
		end
	end

	local function chomp(player)
		turnToken += 1
		state = "Between"
		setTurn(nil)
		setTeethClickable(false)
		setJaw(0, 0.12, Enum.EasingStyle.Quad)
		biteSound.TimePosition = 0
		biteSound:Play()
		local seat = seatOf(player)
		if seat then paint(seat, SEAT_BITTEN) end
		local idx = table.find(alive, player)
		if idx then
			table.remove(alive, idx)
			turnIndex = nextAliveAfter(idx) -- next player after the bitten one starts
		end
		msg.Text = "CHOMP! " .. player.DisplayName .. " is OUT!"
		if #alive <= 1 then
			task.delay(1.5, function()
				if state == "Between" then finishRound() end
			end)
			return
		end
		local my = roundId
		task.delay(NEXT_ROUND_DELAY, function()
			if roundId ~= my or state ~= "Between" then return end
			startRound(false)
		end)
	end

	function pull(player, tooth)
		if state ~= "Playing" or alive[turnIndex] ~= player or tooth:GetAttribute("Pulled") then return end
		turnToken += 1
		tooth:SetAttribute("Pulled", true)
		tooth:SetAttribute("Active", false)
		if tooth == biteTooth then
			chomp(player)
			return
		end
		popSound.TimePosition = 0
		popSound:Play()
		TweenService:Create(tooth, TweenInfo.new(0.35), { CFrame = tooth.CFrame * CFrame.new(0, 2.5, 0), Transparency = 1 }):Play()
		setJaw(OPEN_ANGLE - 0.12, 0.08, Enum.EasingStyle.Quad)
		task.delay(0.1, function()
			if state == "Playing" then setJaw(OPEN_ANGLE, 0.2) end
		end)
		turnIndex = turnIndex % #alive + 1
		beginTurn()
	end

	function beginTurn()
		if state ~= "Playing" then return end
		local p = alive[turnIndex]
		setTurn(p)
		paintAll()
		turnToken += 1
		local my = turnToken
		task.spawn(function()
			for s = TURN_TIME, 1, -1 do
				if turnToken ~= my or state ~= "Playing" then return end
				local prefix = totalRounds > 1 and ("Round " .. roundNumber .. "/" .. totalRounds .. " | ") or ""
				model:SetAttribute("TurnLeft", s)
				msg.Text = prefix .. p.DisplayName .. "'s turn! (" .. s .. ")  " .. #alive .. " left"
				task.wait(1)
			end
			if turnToken == my and state == "Playing" then
				local remaining = {}
				for _, t in teeth do
					if not t:GetAttribute("Pulled") then table.insert(remaining, t) end
				end
				pull(p, remaining[math.random(#remaining)])
			end
		end)
	end

	-- freshGame: everyone in the match is back in (a new VIP round)
	function startRound(freshGame)
		if freshGame then
			alive = {}
			for _, p in matchPlayers do
				if seatOf(p) then table.insert(alive, p) end
			end
			if #alive < 2 then
				endMatch("Not enough players left")
				return
			end
			turnIndex = math.random(#alive)
		elseif #alive < 2 then
			finishRound()
			return
		end
		state = "Playing"
		biteTooth = teeth[math.random(#teeth)]
		resetTeeth()
		setTeethClickable(true)
		setJaw(OPEN_ANGLE, 0.6)
		updateSeatLocks()
		beginTurn()
	end

	function startMatch()
		local list = seatedPlayers()
		local req = required()
		if not req or #list < req then
			state = "Waiting"
			updateWaiting()
			return
		end
		if isVip then
			if not host or playerOnSeat(hostSeat) ~= host or not VipService.useMatch(host) then
				state = "Waiting"
				model:SetAttribute("Required", nil)
				msg.Text = "Host needs a VIP match to start"
				if host then VipService.promptHost(host, model) end
				return
			end
			totalRounds = model:GetAttribute("Rounds") or 1
		else
			totalRounds = 1
		end
		model:SetAttribute("Busy", true)
		matchPlayers = list
		for _, p in matchPlayers do setFocus(p, true) end
		wins = {}
		roundNumber = 1
		music.TimePosition = 0
		music:Play()
		startRound(true)
	end

	function updateWaiting()
		if state ~= "Waiting" and state ~= "Countdown" then return end
		updateSeatLocks()
		local list = seatedPlayers()
		local req = required()
		if isVip and not host then
			state = "Waiting"; roundId += 1
			msg.Text = "Sit on the gold stump to host"
			return
		end
		if isVip and not req then
			state = "Waiting"; roundId += 1
			msg.Text = host.DisplayName .. " is choosing players and rounds..."
			return
		end
		if #list < req then
			state = "Waiting"
			roundId += 1
			local extra = isVip and ("  (" .. (model:GetAttribute("Rounds") or 1) .. " rounds)") or ""
			msg.Text = string.format("Sit down to play! %d/%d", #list, req) .. extra
		elseif state == "Waiting" then
			state = "Countdown"
			roundId += 1
			local my = roundId
			task.spawn(function()
				for i = COUNTDOWN, 1, -1 do
					if roundId ~= my then return end
					msg.Text = "Starting in " .. i .. "..."
					task.wait(1)
				end
				if roundId == my and state == "Countdown" then
					startMatch()
				end
			end)
		end
	end

	local function onPlayingSeatChange()
		local seated = {}
		for _, p in seatedPlayers() do seated[p] = true end
		local current = alive[turnIndex]
		for i = #matchPlayers, 1, -1 do
			if not seated[matchPlayers[i]] then
				setFocus(matchPlayers[i], false)
				table.remove(matchPlayers, i)
			end
		end
		local changed = false
		for i = #alive, 1, -1 do
			if not seated[alive[i]] then
				table.remove(alive, i)
				changed = true
			end
		end
		updateSeatLocks()
		paintAll()
		if not changed then return end
		if #alive < 2 then
			if state == "Playing" then
				state = "Between"
				turnToken += 1
				setTurn(nil)
				setTeethClickable(false)
				setJaw(0, 0.4, Enum.EasingStyle.Quad)
				finishRound()
			end
			return
		end
		if state ~= "Playing" then
			turnIndex = nextAliveAfter(turnIndex)
			return
		end
		local idx = table.find(alive, current)
		if idx then
			turnIndex = idx
		else
			turnIndex = nextAliveAfter(turnIndex)
			beginTurn()
		end
	end

	local function onHostSeatChange()
		local p = playerOnSeat(hostSeat)
		if p == host then return end
		if host then VipService.stopHosting(host, model) end
		host = p
		if state == "Waiting" or state == "Countdown" then
			model:SetAttribute("Required", nil)
			model:SetAttribute("Rounds", nil)
			if host then VipService.promptHost(host, model) end
		end
	end

	for _, seat in seats do
		seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			if isVip and seat == hostSeat then onHostSeatChange() end
			if state == "Playing" or state == "Between" then
				onPlayingSeatChange()
			elseif state == "Waiting" or state == "Countdown" then
				updateWaiting()
			end
		end)
	end
	if isVip then
		model:GetAttributeChangedSignal("Required"):Connect(function()
			if state == "Countdown" then state = "Waiting" end
			updateWaiting()
		end)
	end
	for _, t in teeth do
		toothHandlers[t] = function(player)
			pull(player, t)
		end
	end

	resetTable()
end

for _, model in workspace:WaitForChild("CrocTables"):GetChildren() do
	task.spawn(setupTable, model)
end
