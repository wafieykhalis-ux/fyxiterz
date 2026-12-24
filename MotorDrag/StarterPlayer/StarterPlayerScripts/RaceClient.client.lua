--[[
	RaceClient.client.lua  ->  LOCAL SCRIPT
	Letakkan di: StarterPlayer > StarterPlayerScripts > RaceClient

	Tugasnya:
	 - baca tombol (gas, gigi, wheelie, REM/rev, SUPERMAN/fly) ikut peranti
	   * PC/laptop -> tombol keyboard (lihat di bawah)
	   * HP/tablet  -> tombol di layar (dari HudClient)
	 - kirim ke server
	 - gambar semua motor di lintasan + putar roda
	 - atur kamera ngejar motor
	 - atur suara mesin (nadanya ikut RPM / rev bising)
	 - efek wheelie + mudguard kesagat + pose superman (fly)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Remotes = require(ReplicatedStorage:WaitForChild("Remotes"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local BikeRenderer = require(script.Parent:WaitForChild("BikeRenderer"))

local StartRace = Remotes.get("StartRace")
local InputRemote = Remotes.get("Input")
local RaceState = Remotes.get("RaceState")
local RaceResult = Remotes.get("RaceResult")
local RequestData = Remotes.get("RequestData")
local DataUpdate = Remotes.get("DataUpdate")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
ClientState.myUserId = player.UserId

-- deteksi peranti: HP/tablet vs PC/laptop
--  - Kalau peranti SENTUH saja (tidak ada keyboard) -> tombol di layar
--  - Kalau ada keyboard (PC/laptop) -> tombol di keyboard
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
ClientState.isMobile = isMobile

-- kabur halus masa laju (kesan cinematic)
local speedBlur = Instance.new("BlurEffect")
speedBlur.Name = "MotorDragSpeedBlur"
speedBlur.Size = 0
speedBlur.Parent = Lighting

local bikes = {}
local spin = {}
local wheelieAngle = {}
local lastPhase = "idle"
local hidden = false

-- =========================================================
-- BANTUAN
-- =========================================================
local function ensureBike(r)
	local b = bikes[r.UserId]
	if not b then
		local cfg = Config.getBike(r.BikeId)
		b = BikeRenderer.create(cfg.Color, cfg.Sound)
		b.model.Parent = workspace
		bikes[r.UserId] = b
	end
	return b
end

local function clearBikes()
	for _, b in pairs(bikes) do
		b.model:Destroy()
	end
	bikes = {}
	spin = {}
	wheelieAngle = {}
end

local function getHumanoid()
	local char = player.Character
	if not char then return nil, nil end
	return char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
end

local function hideCharacter()
	local _, hrp = getHumanoid()
	if not hrp then return end
	player.Character:PivotTo(CFrame.new(0, -1000, 0))
	hrp.Anchored = true
	hidden = true
end

local function showCharacter()
	local _, hrp = getHumanoid()
	if not hrp then return end
	hrp.Anchored = false
	player.Character:PivotTo(CFrame.new(0, 8, 48))
	hidden = false
end

-- =========================================================
-- INPUT KEYBOARD
-- =========================================================
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.W then
		ClientState.throttle = true
	elseif input.KeyCode == Enum.KeyCode.T then
		ClientState.wheelie = true
	elseif input.KeyCode == Enum.KeyCode.R then
		ClientState.rev = true                        -- R = rem (rev) motor bising
	elseif input.KeyCode == Enum.KeyCode.F then
		ClientState.superman = true                   -- F = superman / fly
	elseif input.KeyCode == Enum.KeyCode.E then
		ClientState.shiftUp = true
	elseif input.KeyCode == Enum.KeyCode.Q then
		ClientState.shiftDown = true
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.W then
		ClientState.throttle = false
	elseif input.KeyCode == Enum.KeyCode.T then
		ClientState.wheelie = false
	elseif input.KeyCode == Enum.KeyCode.R then
		ClientState.rev = false
	elseif input.KeyCode == Enum.KeyCode.F then
		ClientState.superman = false
	end
end)

-- =========================================================
-- TERIMA STATUS DARI SERVER
-- =========================================================
RaceState.OnClientEvent:Connect(function(payload)
	local phase = payload.Phase

	if phase == "busy" then
		-- sedang ada balapan, kasih tahu UI
		ClientState.toastEvent:Fire("Sedang ada balapan, tunggu sebentar ya")
		return
	end

	ClientState.phase = phase
	ClientState.countdown = payload.Countdown or 0
	ClientState.racers = payload.Racers or {}

	if phase == "idle" and lastPhase ~= "idle" then
		clearBikes()
		showCharacter()
	elseif (phase == "countdown" or phase == "racing") then
		if not hidden then hideCharacter() end
	end
	lastPhase = phase
end)

DataUpdate.OnClientEvent:Connect(function(data)
	ClientState.data = data
end)

RaceResult.OnClientEvent:Connect(function(result)
	ClientState.lastResult = result
	ClientState.resultEvent:Fire(result)
end)

-- minta data pemain saat mulai
RequestData:FireServer()

-- =========================================================
-- LOOP GAMBAR (tiap frame)
-- =========================================================
local sendTimer = 0
local revPhase = 0     -- untuk getaran nada masa rev

RunService.RenderStepped:Connect(function(dt)
	local state = ClientState
	local myId = state.myUserId
	revPhase += dt

	-- ===== hitung sudut wheelie motor sendiri =====
	local selfSpeed = state.selfSpeed or 0
	local myAngle = wheelieAngle[myId] or 0
	local wantUp = state.wheelie and selfSpeed > 5
	if wantUp then
		myAngle = math.min(Config.Wheelie.MaxAngle, myAngle + Config.Wheelie.RiseSpeed * dt)
	else
		myAngle = math.max(0, myAngle - Config.Wheelie.FallSpeed * dt)
	end
	wheelieAngle[myId] = myAngle

	-- ===== gambar semua motor =====
	for _, r in ipairs(state.racers) do
		local bike = ensureBike(r)

		local lane = r.Lane or 0
		local pos = Config.Track.Origin
			+ Config.Track.Forward * (r.Distance or 0)
			+ Config.Track.Right * (lane * Config.Track.LaneGap)
		local base = CFrame.lookAt(pos, pos + Config.Track.Forward)

		-- sudut wheelie + superman motor ini
		local angle, tilt
		if r.UserId == myId then
			angle = myAngle
			tilt = state.superman and Config.Superman.TiltAngle or 0
		else
			local cur = wheelieAngle[r.UserId] or 0
			local goal = (r.Wheelie and 38) or 0
			cur = cur + (goal - cur) * math.min(1, dt * 6)
			wheelieAngle[r.UserId] = cur
			angle = cur
			tilt = r.Superman and Config.Superman.TiltAngle or 0
		end

		-- pitch = dongak wheelie + dongak superman (fly)
		local cf = base * CFrame.Angles(math.rad(angle + tilt), 0, 0)
		if tilt > 0 then
			-- rasa "terbang": badan motor naik sikit dari aspal
			cf = cf + Vector3.new(0, 1.2, 0)
		end

		spin[r.UserId] = (spin[r.UserId] or 0) + (r.Speed or 0) * dt * 0.6
		BikeRenderer.update(bike, cf, spin[r.UserId])

		-- ===== efek sagat mudguard (hanya motor sendiri) =====
		if r.UserId == myId then
			BikeRenderer.setScrape(bike, angle > Config.Wheelie.ScrapeAngle)
		end

		-- ===== suara mesin (hanya motor sendiri) =====
		if r.UserId == myId then
			local revving = state.rev
			if state.phase == "racing" or revving then
				if not bike.engine.IsPlaying then bike.engine:Play() end
				if revving then
					-- REV: nada ikut RPM + gigi, tambah getaran -> motor BISING
					local rpmNow = math.clamp(state.selfRpm or 0, 0, 1)
					local gear = state.selfGear or 1
					local gearCount = math.max(1, state.selfGearCount or 1)
					local gearT = (gearCount > 1) and ((gear - 1) / (gearCount - 1)) or 0

					bike.engine.PlaybackSpeed = Config.Rev.PitchBase
						+ rpmNow * Config.Rev.RpmInfluence          -- (A) ikut RPM
						+ gearT * Config.Rev.GearInfluence          -- (B) ikut gigi
						+ math.sin(revPhase * Config.Rev.WaveSpeed) * Config.Rev.PitchWave
					bike.engine.Volume = Config.Rev.Volume
				else
					bike.engine.PlaybackSpeed = 0.55 + (state.selfRpm or 0) * 1.4
					bike.engine.Volume = 0.6
				end
			else
				if bike.engine.IsPlaying then bike.engine:Stop() end
			end
		else
			bike.engine.Volume = 0
		end

		-- simpan status sendiri buat UI
		if r.UserId == myId then
			state.selfSpeed = r.Speed or 0
			state.selfGear = r.Gear or 1
			state.selfGearCount = r.GearCount or 1
			state.selfRpm = r.Rpm or 0
		end
	end

	-- ===== kamera ngejar motor (cinematic) =====
	if state.phase == "countdown" or state.phase == "racing" then
		camera.CameraType = Enum.CameraType.Scriptable
		local ownBike = bikes[myId]
		if ownBike then
			local cf = ownBike.root.CFrame
			local speed = state.selfSpeed or 0
			local power = math.clamp(speed / 260, 0, 1)

			-- kamera tarik ke belakang & naik sikit bila laju
			local camPos = (cf * CFrame.new(0, 4.5 + power * 1.6, 11 + power * 3)).Position
			-- gegaran halus ikut laju
			local shake = power * 0.12
			camPos += Vector3.new(
				(math.random() - 0.5) * shake,
				(math.random() - 0.5) * shake,
				(math.random() - 0.5) * shake)

			local target = CFrame.lookAt(camPos, cf.Position + Vector3.new(0, 3, 0))
			camera.CFrame = camera.CFrame:Lerp(target, math.min(1, dt * 8))

			-- FOV naik bila laju -> rasa laju (HD cinematic)
			local targetFov = 70 + power * 28
			camera.FieldOfView += (targetFov - camera.FieldOfView) * math.min(1, dt * 4)
			-- kabur sikit masa laju tinggi
			speedBlur.Size += (power * 5 - speedBlur.Size) * math.min(1, dt * 4)
		end
	else
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView += (70 - camera.FieldOfView) * math.min(1, dt * 4)
		speedBlur.Size += (0 - speedBlur.Size) * math.min(1, dt * 4)
		local humanoid = getHumanoid()
		if humanoid then camera.CameraSubject = humanoid end
	end

	-- ===== kirim input ke server (20x per detik) =====
	sendTimer += dt
	if sendTimer >= 0.05 then
		sendTimer = 0
		InputRemote:FireServer({
			Throttle  = state.throttle,
			Wheelie   = state.wheelie,
			ShiftUp   = state.shiftUp,
			ShiftDown = state.shiftDown,
			Rev       = state.rev,
			Superman  = state.superman,
		})
		state.shiftUp = false
		state.shiftDown = false
	end
end)

-- tombol RACE (dipakai UI)
ClientState.buttons.startRace = function()
	StartRace:FireServer()
end

-- bikin karakter baru tetap aman saat respawn
player.CharacterAdded:Connect(function()
	hidden = false
	ClientState.throttle = false
	ClientState.wheelie = false
	ClientState.rev = false
	ClientState.superman = false
end)
