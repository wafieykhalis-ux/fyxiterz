--[[
	RaceServer.server.lua  ->  SCRIPT (server)
	Letakkan di: ServerScriptService > RaceServer

	INI OTAK GAME-NYA.
	Server yang memegang kebenaran: menghitung kecepatan motor, perpindahan gigi,
	dan siapa yang sampai finish lebih dulu. Client hanya menampilkan.
	Karena server yang menghitung, pemain tidak bisa curang.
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

local pending = {}   -- pemain yang mau balapan
local racers  = {}   -- peserta balapan yang sedang berjalan
local phase   = "idle"   -- "idle" | "countdown" | "racing"

-- =========================================================
-- MEMBUAT DATA PESERTA
-- =========================================================
local function buildRacer(player)
	local data = PlayerData.get(player)
	local bikeId = (data and data.CurrentBike) or "moped"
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
		shiftQueued = false,
		boostTime   = 0,
		finished    = false,
		finishTime  = 0,
		position    = 0,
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
			Distance  = r.distance,
			Speed     = r.speed,
			Gear      = r.gear,
			GearCount = #r.stats.Gears,
			Rpm       = r.rpm,
			Boost     = r.boostTime > 0,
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
		if r.shiftQueued then
			r.shiftQueued = false
			if r.gear < #stats.Gears then
				local rpmNow = r.speed / stats.Gears[r.gear].MaxSpeed
				if rpmNow >= Config.Physics.ShiftMin and rpmNow <= Config.Physics.ShiftMax then
					r.boostTime = Config.Physics.PerfectShiftTime   -- ganti gigi PAS!
				end
				r.gear += 1
			end
		end
		if r.boostTime > 0 then r.boostTime -= dt end

		local gear = stats.Gears[r.gear]
		local rpm = r.speed / gear.MaxSpeed
		r.rpm = rpm

		if r.throttle then
			-- kurva tenaga mesin berdasarkan rpm
			local pf
			if rpm < 0.3 then
				pf = 0.55 + (rpm / 0.3) * 0.30     -- rpm rendah = tenaga lemah
			elseif rpm < 0.8 then
				pf = 1.0                            -- zona puncak
			elseif rpm < 1.0 then
				pf = 1.0 - ((rpm - 0.8) / 0.2) * 0.35  -- masuk redline = tenaga turun
			else
				pf = 0.45
			end

			local launch = (rpm < 0.4) and stats.Launch or 1
			local boost  = (r.boostTime > 0) and (1 + Config.Physics.PerfectShiftBoost) or 1

			local accel = stats.Accel * gear.Power * pf * launch * boost
			local drag  = r.speed * stats.Drag
			r.speed += (accel - drag) * dt
		else
			r.speed -= (r.speed * stats.Drag) * dt   -- lepas gas = melambat
		end

		-- batas kecepatan gigi
		local cap = gear.MaxSpeed * Config.Physics.RedlineFactor
		if r.speed > cap then r.speed = cap end
		if r.speed < 0 then r.speed = 0 end

		r.distance += r.speed * dt

		-- sampai finish?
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
			if saved > 0 then
				reward += math.floor(saved * Config.Rewards.PerSecondSaved)
			end
			if i == 1 and #order > 1 then
				reward += Config.Rewards.WinBonus
			end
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
	phase = "racing"
	racers = {}

	-- tarik peserta dari antrean (juga yang baru klik saat hitung mundur)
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
			r.lane = i - (n + 1) / 2   -- bagi posisi kiri-kanan lintasan
		end
	end

	phase = "countdown"
	syncPending()

	local remaining = Config.Race.CountdownTime
	while remaining > 0 do
		syncPending()
		broadcastState("countdown", remaining)
		task.wait(1)
		remaining -= 1
	end
	syncPending()
	broadcastState("countdown", 0)   -- GO!

	phase = "racing"
	local startClock = os.clock()

	-- loop fisika (kecepatan tetap, tidak tergantung fps server)
	local dt = 1 / Config.Physics.TickRate
	local acc = 0
	local elapsed = 0

	while true do
		local step = RunService.Heartbeat:Wait()
		elapsed += step
		acc += step
		while acc >= dt do
			acc -= dt
			stepRacers(dt, startClock)
		end

		-- buang pemain yang keluar dari game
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

	finalize()
	broadcastState("idle", 0)
	racers = {}
	phase = "idle"
end

-- =========================================================
-- TOMBOL "RACE" DITEKAN
-- =========================================================
StartRace.OnServerEvent:Connect(function(player)
	if phase == "racing" then
		RaceState:FireClient(player, { Phase = "busy" })   -- sedang ada balapan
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
-- INPUT GAS / GANTI GIGI DARI CLIENT
-- =========================================================
Input.OnServerEvent:Connect(function(player, payload)
	if type(payload) ~= "table" then return end
	local racer
	for _, r in ipairs(racers) do
		if r.player == player then racer = r break end
	end
	if not racer then return end

	if payload.Throttle ~= nil then
		racer.throttle = payload.Throttle == true
	end
	if payload.Shift then
		racer.shiftQueued = true
	end
end)

-- Bersihkan antrean saat pemain keluar
Players.PlayerRemoving:Connect(function(player)
	for i = #pending, 1, -1 do
		if pending[i] == player then table.remove(pending, i) end
	end
end)

print("[MotorDrag] RaceServer siap!")
