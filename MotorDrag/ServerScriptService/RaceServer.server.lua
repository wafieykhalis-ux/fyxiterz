--[[
	RaceServer.server.lua  ->  SCRIPT (server)
	Letakkan di: ServerScriptService > RaceServer

	OTAK GAME-NYA.
	Server yang menghitung: kecepatan motor, ganti gigi, wheelie, pendapatan RM,
	dan siapa yang finish lebih dulu. Client hanya menampilkan.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Remotes = require(ReplicatedStorage:WaitForChild("Remotes"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local Leaderboard = require(script.Parent:WaitForChild("Leaderboard"))

local StartRace  = Remotes.get("StartRace")
local Input      = Remotes.get("Input")
local RaceState  = Remotes.get("RaceState")
local RaceResult = Remotes.get("RaceResult")

local pending = {}    -- pemain yang mau balapan
local racers  = {}    -- peserta balapan yang sedang berjalan
local phase   = "idle"   -- "idle" | "countdown" | "racing"

-- =========================================================
-- LAMPU START (christmas tree) — dibuat oleh TrackBuilder
-- =========================================================
local trackFolder = workspace:WaitForChild("MotorDragTrack", 20)
local startLights = trackFolder and trackFolder:WaitForChild("StartLights", 10)

local RED_ON   = Color3.fromRGB(255, 60, 40)
local GREEN_ON = Color3.fromRGB(60, 255, 90)
local BULB_OFF = Color3.fromRGB(35, 38, 45)

local function setBulb(bulb, on, onColor)
	if not bulb then return end
	if on then
		bulb.Color = onColor
		bulb.Material = Enum.Material.Neon
	else
		bulb.Color = BULB_OFF
		bulb.Material = Enum.Material.SmoothPlastic
	end
end

-- reds = berapa lampu merah menyala, greenOn = lampu hijau
local function setTree(reds, greenOn)
	if not startLights then return end
	for i = 1, 3 do
		setBulb(startLights:FindFirstChild("Red" .. i), i <= reds, RED_ON)
	end
	setBulb(startLights:FindFirstChild("Green"), greenOn, GREEN_ON)
end

-- =========================================================
-- BUAT DATA PESERTA
-- =========================================================
local function buildRacer(player)
	local data = PlayerData.get(player)
	local bikeId = (data and data.CurrentBike) or "wave100s"
	local upgrades = (data and data.Upgrades[bikeId]) or {}
	local stats = Config.getStats(bikeId, upgrades)

	return {
		player      = player,
		stats       = stats,
		lane        = 0,
		distance    = 0,
		speed       = 0,
		gear        = 1,
		rpm         = 0,
		throttle    = false,
		shiftUp     = false,
		shiftDown   = false,
		wheelie     = false,
		superman    = false,
		rev         = false,
		boostTime   = 0,
		finished    = false,
		finishTime  = 0,
		position    = 0,
		rmAccum     = 0,
	}
end

-- =========================================================
-- KIRIM STATUS KE CLIENT
-- =========================================================
local function broadcastState(phaseName, countdown)
	local payload = {
		Phase     = phaseName,
		Countdown = countdown or 0,
		Length    = Config.Track.Length,
		Racers    = {},
	}
	for _, r in ipairs(racers) do
		table.insert(payload.Racers, {
			UserId    = r.player.UserId,
			Name      = r.player.DisplayName,
			Distance  = r.distance,
			Speed     = r.speed,
			Gear      = r.gear,
			GearCount = #r.stats.Gears,
			Rpm       = r.rpm,
			Boost     = r.boostTime > 0,
			Wheelie   = r.wheelie,
			Superman  = r.superman,
			Rev       = r.rev,
			Finished  = r.finished,
			Time      = r.finishTime,
			Lane      = r.lane,
		})
	end
	for _, r in ipairs(racers) do
		RaceState:FireClient(r.player, payload)
	end
end

-- =========================================================
-- FISIKA PER "TICK"
-- =========================================================
local function stepRacers(dt, startClock)
	for _, r in ipairs(racers) do
		if r.finished then continue end

		local stats = r.stats

		-- ---- ganti gigi ----
		if r.shiftUp and r.gear < #stats.Gears then
			local rpmNow = r.speed / stats.Gears[r.gear].MaxSpeed
			if rpmNow >= Config.Physics.ShiftMin and rpmNow <= Config.Physics.ShiftMax then
				r.boostTime = Config.Physics.PerfectShiftTime   -- ganti gigi PAS!
			end
			r.gear += 1
		end
		if r.shiftDown and r.gear > 1 then
			r.gear -= 1
		end
		r.shiftUp = false
		r.shiftDown = false
		if r.boostTime > 0 then r.boostTime -= dt end

		local gear = stats.Gears[r.gear]
		local rpm = r.speed / gear.MaxSpeed
		r.rpm = rpm

		if r.throttle then
			local pf
			if rpm < 0.3 then
				pf = 0.55 + (rpm / 0.3) * 0.30
			elseif rpm < 0.8 then
				pf = 1.0
			elseif rpm < 1.0 then
				pf = 1.0 - ((rpm - 0.8) / 0.2) * 0.35
			else
				pf = 0.45
			end

			local launch = (rpm < 0.4) and stats.Launch or 1
			local boost  = (r.boostTime > 0) and (1 + Config.Physics.PerfectShiftBoost) or 1
			local wheelieBonus = (r.wheelie and rpm > 0.2) and (1 + Config.Wheelie.AccelBonus) or 1
			local supermanBonus = r.superman and (1 + Config.Superman.AccelBonus) or 1

			local accel = stats.Accel * gear.Power * pf * launch * boost * wheelieBonus * supermanBonus
			local drag  = r.speed * stats.Drag
			r.speed += (accel - drag) * dt
		else
			r.speed -= (r.speed * stats.Drag) * dt
		end

		-- had laju: superman/fly naikkan sikit supaya motor lebih laju
		local cap = gear.MaxSpeed * Config.Physics.RedlineFactor
		if r.superman then cap *= (1 + Config.Superman.MaxSpeedBonus) end
		if r.speed > cap then r.speed = cap end
		if r.speed < 0 then r.speed = 0 end

		r.distance += r.speed * dt

		-- ---- pendapatan RM (di atas 80 KPH) ----
		r.rmAccum += Config.getIncomePerSecond(r.speed) * dt

		-- ---- sampai finish? ----
		if r.distance >= Config.Track.Length then
			r.distance = Config.Track.Length
			r.finished = true
			r.finishTime = os.clock() - startClock
		end
	end
end

-- =========================================================
-- SELESAI: BAGI HADIAH & URUTKAN JUARA
-- =========================================================
local function finalize()
	local finished, others = {}, {}
	for _, r in ipairs(racers) do
		if r.finished then table.insert(finished, r) else table.insert(others, r) end
	end
	table.sort(finished, function(a, b) return a.finishTime < b.finishTime end)

	local order = {}
	for _, r in ipairs(finished) do table.insert(order, r) end
	for _, r in ipairs(others) do table.insert(order, r) end

	for i, r in ipairs(order) do
		local player = r.player
		local data = PlayerData.get(player)
		local reward = 0

		if r.finished and data then
			reward = Config.Rewards.Base
			local saved = Config.Rewards.TargetTime - r.finishTime
			if saved > 0 then reward += math.floor(saved * Config.Rewards.PerSecondSaved) end
			if i == 1 and #order > 1 then reward += Config.Rewards.WinBonus end
			reward = math.min(reward, Config.Rewards.MaxReward)

			PlayerData.addMoney(player, reward)
			data.Races += 1
			if i == 1 and #order > 1 then data.Wins += 1 end
			if data.BestTime == nil or r.finishTime < data.BestTime then
				data.BestTime = r.finishTime
			end
			Leaderboard.submit(player, r.finishTime)
		end

		RaceResult:FireClient(player, {
			Finished = r.finished,
			Time     = r.finished and r.finishTime or nil,
			Position = i,
			Total    = #order,
			Reward   = reward,
			BestTime = data and data.BestTime or nil,
		})

		PlayerData.save(player)
		PlayerData.push(player)
	end
end

-- =========================================================
-- JALANKAN SATU BALAPAN
-- =========================================================
local function runRace()
	racers = {}

	local function syncPending()
		for _, p in ipairs(pending) do
			local dup = false
			for _, r in ipairs(racers) do
				if r.player == p then dup = true end
			end
			if not dup then table.insert(racers, buildRacer(p)) end
		end
		pending = {}
		local n = #racers
		for i, r in ipairs(racers) do
			r.lane = i - (n + 1) / 2
		end
	end

	phase = "countdown"
	syncPending()

	local remaining = Config.Race.CountdownTime
	while remaining > 0 do
		syncPending()
		broadcastState("countdown", remaining)
		setTree(4 - remaining, false)   -- 3->1 merah, 2->2 merah, 1->3 merah
		task.wait(1)
		remaining -= 1
	end
	syncPending()
	broadcastState("countdown", 0)   -- GO!
	setTree(0, true)                 -- semua merah padam, HIJAU menyala

	phase = "racing"
	local startClock = os.clock()

	local dt = 1 / Config.Physics.TickRate
	local acc = 0
	local elapsed = 0
	local incomeClock = 0

	while true do
		local step = RunService.Heartbeat:Wait()
		elapsed += step
		acc += step
		while acc >= dt do
			acc -= dt
			stepRacers(dt, startClock)
		end

		-- flush RM ke data pemain tiap 1 detik
		incomeClock += step
		if incomeClock >= 1 then
			incomeClock = 0
			for _, r in ipairs(racers) do
				local amount = math.floor(r.rmAccum)
				if amount > 0 then
					r.rmAccum -= amount
					PlayerData.addMoney(r.player, amount)
					PlayerData.push(r.player)
				end
			end
		end

		-- buang pemain yang keluar
		for i = #racers, 1, -1 do
			if racers[i].player.Parent == nil then
				table.remove(racers, i)
			end
		end

		broadcastState("racing", 0)

		if #racers == 0 then break end

		local allDone = true
		for _, r in ipairs(racers) do
			if not r.finished then allDone = false break end
		end
		if allDone or elapsed > Config.Race.MaxRaceTime then break end
	end

	-- kumpulkan sisa RM
	for _, r in ipairs(racers) do
		local amount = math.floor(r.rmAccum)
		if amount > 0 then
			PlayerData.addMoney(r.player, amount)
		end
	end

	finalize()
	broadcastState("idle", 0)
	setTree(0, false)   -- padamkan semua lampu
	racers = {}
	phase = "idle"
end

-- =========================================================
-- TOMBOL "RACE"
-- =========================================================
StartRace.OnServerEvent:Connect(function(player)
	if phase == "racing" then
		RaceState:FireClient(player, { Phase = "busy" })
		return
	end
	for _, p in ipairs(pending) do
		if p == player then return end
	end
	table.insert(pending, player)
	if phase == "idle" then
		task.spawn(runRace)
	end
end)

-- =========================================================
-- INPUT DARI CLIENT (gas, gigi, wheelie)
-- =========================================================
Input.OnServerEvent:Connect(function(player, payload)
	if type(payload) ~= "table" then return end
	local racer
	for _, r in ipairs(racers) do
		if r.player == player then racer = r break end
	end
	if not racer then return end

	if payload.Throttle ~= nil then racer.throttle = payload.Throttle == true end
	if payload.Wheelie   ~= nil then racer.wheelie   = payload.Wheelie == true end
	if payload.Rev       ~= nil then racer.rev       = payload.Rev == true end
	if payload.Superman  ~= nil then racer.superman  = payload.Superman == true end
	if payload.ShiftUp   then racer.shiftUp   = true end
	if payload.ShiftDown then racer.shiftDown = true end
end)

Players.PlayerRemoving:Connect(function(player)
	for i = #pending, 1, -1 do
		if pending[i] == player then table.remove(pending, i) end
	end
end)

print("[MotorDrag] RaceServer siap!")
