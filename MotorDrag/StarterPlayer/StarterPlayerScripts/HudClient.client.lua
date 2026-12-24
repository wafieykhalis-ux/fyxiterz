--[[
	HudClient.client.lua  ->  LOCAL SCRIPT
	Letakkan di: StarterPlayer > StarterPlayerScripts > HudClient

	Membuat SEMUA tampilan layar (HUD) lewat kode, jadi tidak perlu bikin
	tampilan manual di Studio:
	 - Jumlah RM (kiri atas)
	 - Nama motor + waktu terbaik
	 - Countdown 3-2-1-GO (tengah)
	 - Speedometer + gigi + bar RPM (bawah tengah)
	 - Tombol buat HP: GAS, WHEELIE, REM (rev), SUPERMAN/fly, gigi naik/turun, RACE
	   (di PC/laptop tombol ini HILANG, diganti tombol keyboard)
	 - Popup pesan & panel hasil balapan
	 - Tombol toko (SHOP) & papan peringkat (RANK)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- deteksi peranti: HP/tablet = tombol di layar, PC/laptop = tombol di keyboard
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- daftar tombol yang HANYA muncul di HP/tablet
local mobileControls = {}

-- =========================================================
-- WARNA & BANTUAN
-- =========================================================
local C = {
	bg      = Color3.fromRGB(18, 20, 26),
	panel   = Color3.fromRGB(28, 32, 42),
	accent  = Color3.fromRGB(255, 196, 0),
	green   = Color3.fromRGB(80, 210, 110),
	red     = Color3.fromRGB(235, 70, 70),
	text    = Color3.fromRGB(240, 242, 248),
	dim     = Color3.fromRGB(150, 158, 175),
}

local function round(gui, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 10)
	c.Parent = gui
	return c
end

local function stroke(gui, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color or C.accent
	s.Thickness = thickness or 2
	s.Parent = gui
	return s
end

local function newFrame(name, parent, size, pos, color)
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = color or C.panel
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function newLabel(name, parent, size, pos, text, textSize, color)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.Size = size
	l.Position = pos
	l.BackgroundTransparency = 1
	l.Text = text or ""
	l.TextColor3 = color or C.text
	l.Font = Enum.Font.GothamBold
	l.TextSize = textSize or 16
	l.TextXAlignment = Enum.TextXAlignment.Center
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.Parent = parent
	return l
end

--[[
	Tombol yang bisa DITAHAN (buat GAS / WHEELIE).
	Memakai InputBegan/InputEnded pada tombol sehingga bekerja
	untuk MOUSE (PC) maupun SENTUHAN (HP).
]]
local function newHoldButton(name, parent, size, pos, text, color, onDown, onUp)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.Text = text
	b.TextColor3 = C.text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 20
	b.AutoButtonColor = true
	b.BorderSizePixel = 0
	b.Parent = parent
	round(b, 999)

	local pressed = false
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			pressed = true
			b.BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.25)
			if onDown then onDown() end
		end
	end)
	b.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			if pressed and onUp then onUp() end
			pressed = false
			b.BackgroundColor3 = color
		end
	end)
	return b
end

-- Tombol biasa (sekali tekan)
local function newButton(name, parent, size, pos, text, color, onClick, textSize)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.Text = text
	b.TextColor3 = C.text
	b.Font = Enum.Font.GothamBold
	b.TextSize = textSize or 18
	b.AutoButtonColor = true
	b.BorderSizePixel = 0
	b.Parent = parent
	round(b, 10)
	b.MouseButton1Click:Connect(function()
		if onClick then onClick() end
	end)
	return b
end

local function formatNumber(n)
	n = math.floor(tonumber(n) or 0)
	local s = tostring(n)
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	out = out:gsub("^,", "")
	return out
end

-- =========================================================
-- GUI UTAMA
-- =========================================================
local gui = Instance.new("ScreenGui")
gui.Name = "MotorDragHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

-- ==== RM (kiri atas) ====
local moneyBox = newFrame("MoneyBox", gui, UDim2.new(0, 190, 0, 44), UDim2.new(0, 14, 0, 12), C.bg)
round(moneyBox, 12)
stroke(moneyBox, C.accent, 2)
local coin = newLabel("Coin", moneyBox, UDim2.new(0, 40, 1, 0), UDim2.new(0, 4, 0, 0), "RM", 18, C.accent)
coin.TextXAlignment = Enum.TextXAlignment.Left
local moneyLabel = newLabel("Money", moneyBox, UDim2.new(1, -48, 1, 0), UDim2.new(0, 46, 0, 0), "0", 22, C.text)
moneyLabel.TextXAlignment = Enum.TextXAlignment.Left

-- ==== Info motor (kiri atas, bawah RM) ====
local infoBox = newFrame("InfoBox", gui, UDim2.new(0, 250, 0, 40), UDim2.new(0, 14, 0, 62), C.bg)
infoBox.BackgroundTransparency = 0.25
round(infoBox, 10)
local infoLabel = newLabel("Info", infoBox, UDim2.new(1, -16, 1, 0), UDim2.new(0, 8, 0, 0), "Wave 100s", 14, C.dim)
infoLabel.TextXAlignment = Enum.TextXAlignment.Left

-- ==== Countdown (tengah) ====
local countdownLabel = newLabel("Countdown", gui, UDim2.new(1, 0, 0, 160), UDim2.new(0, 0, 0.28, 0), "", 110, C.accent)
countdownLabel.Visible = false
countdownLabel.TextStrokeTransparency = 0.4

-- ==== Toast (notifikasi) ====
local toastBox = newFrame("Toast", gui, UDim2.new(0, 460, 0, 46), UDim2.new(0.5, -230, 0, 120), C.bg)
toastBox.BackgroundTransparency = 0.1
round(toastBox, 12)
local toastStroke = stroke(toastBox, C.accent, 2)
local toastLabel = newLabel("Text", toastBox, UDim2.new(1, -20, 1, 0), UDim2.new(0, 10, 0, 0), "", 16, C.text)
toastBox.Visible = false

-- ==== Speedometer (bawah tengah) ====
local speedPanel = newFrame("SpeedPanel", gui, UDim2.new(0, 250, 0, 104), UDim2.new(0.5, -125, 1, -118), C.bg)
speedPanel.BackgroundTransparency = 0.1
speedPanel.Visible = false
round(speedPanel, 14)
stroke(speedPanel, C.panel, 2)

local speedValue = newLabel("SpeedValue", speedPanel, UDim2.new(0, 130, 0, 60), UDim2.new(0, 12, 0, 8), "0", 46, C.text)
speedValue.TextXAlignment = Enum.TextXAlignment.Left
local kphLabel = newLabel("KPH", speedPanel, UDim2.new(0, 80, 0, 26), UDim2.new(0, 16, 0, 62), "KPH", 16, C.dim)
kphLabel.TextXAlignment = Enum.TextXAlignment.Left

local gearLabel = newLabel("Gear", speedPanel, UDim2.new(0, 96, 0, 60), UDim2.new(1, -108, 0, 8), "G1/5", 26, C.accent)

-- bar RPM
local rpmBg = newFrame("RpmBg", speedPanel, UDim2.new(1, -24, 0, 14), UDim2.new(0, 12, 1, -24), Color3.fromRGB(45, 48, 58))
round(rpmBg, 7)
local rpmFill = newFrame("RpmFill", rpmBg, UDim2.new(0, 0, 1, 0), UDim2.new(0, 0, 0, 0), C.green)
round(rpmFill, 7)

-- ==== Tombol RACE (bawah tengah, saat idle) ====
local raceBtn = newButton("RaceBtn", gui, UDim2.new(0, 220, 0, 58), UDim2.new(0.5, -110, 1, -70), "RACE  (Balapan)", C.green, function()
	if ClientState.buttons.startRace then ClientState.buttons.startRace() end
end, 22)
stroke(raceBtn, C.green, 2)

-- ==== Tombol toko & peringkat (kanan atas) ====
newButton("ShopBtn", gui, UDim2.new(0, 92, 0, 40), UDim2.new(1, -104, 0, 12), "SHOP", C.accent, function()
	ClientState.openShop:Fire()
end, 16)
newButton("RankBtn", gui, UDim2.new(0, 92, 0, 40), UDim2.new(1, -204, 0, 12), "RANK", C.panel, function()
	ClientState.openBoard:Fire()
end, 16)

-- ==== Tombol gas & wheelie (kiri bawah, HANYA di HP) ====
local gasBtn = newHoldButton("GasBtn", gui, UDim2.new(0, 110, 0, 110), UDim2.new(0, 20, 1, -130), "GAS", C.green,
	function() ClientState.throttle = true end,
	function() ClientState.throttle = false end)
table.insert(mobileControls, gasBtn)

local wheelieBtn = newHoldButton("WheelieBtn", gui, UDim2.new(0, 92, 0, 92), UDim2.new(0, 142, 1, -122), "WHEELIE", Color3.fromRGB(200, 120, 40),
	function() ClientState.wheelie = true end,
	function() ClientState.wheelie = false end)
table.insert(mobileControls, wheelieBtn)

-- ==== Tombol REM (rev bising) & SUPERMAN/FLY (HANYA di HP) ====
local revBtn = newHoldButton("RevBtn", gui, UDim2.new(0, 110, 0, 78), UDim2.new(0, 20, 1, -292), "REM  (rev)", Color3.fromRGB(210, 90, 60),
	function() ClientState.rev = true end,
	function() ClientState.rev = false end)
table.insert(mobileControls, revBtn)

local supermanBtn = newHoldButton("SupermanBtn", gui, UDim2.new(0, 92, 0, 92), UDim2.new(0, 142, 1, -224), "SUPERMAN", Color3.fromRGB(150, 90, 220),
	function() ClientState.superman = true end,
	function() ClientState.superman = false end)
table.insert(mobileControls, supermanBtn)

-- ==== Tombol gigi (kanan bawah, HANYA di HP) ====
local shiftUpBtn = newButton("ShiftUpBtn", gui, UDim2.new(0, 84, 0, 66), UDim2.new(1, -104, 1, -78), "NAIK\nGIGI ▲", Color3.fromRGB(60, 110, 200), function()
	ClientState.shiftUp = true
end, 15)
table.insert(mobileControls, shiftUpBtn)

local shiftDownBtn = newButton("ShiftDownBtn", gui, UDim2.new(0, 84, 0, 66), UDim2.new(1, -104, 1, -150), "TURUN\nGIGI ▼", C.panel, function()
	ClientState.shiftDown = true
end, 15)
table.insert(mobileControls, shiftDownBtn)

-- ==== Hint (bawah, saat idle) ====
-- teks berbeda mengikut peranti
local hintText
if isMobile then
	hintText = "HP/Tablet: pakai tombol di layar (GAS, WHEELIE, REM, SUPERMAN, gigi)"
else
	hintText = "PC/Laptop: Space=gas, E/Q=gigi, T=wheelie, R=rem(rev), F=superman/fly"
end
local hintLabel = newLabel("Hint", gui, UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 1, -24),
	hintText, 14, C.dim)

-- ==== Panel HASIL balapan ====
local resultPanel = newFrame("ResultPanel", gui, UDim2.new(0, 380, 0, 300), UDim2.new(0.5, -190, 0.5, -150), C.bg)
resultPanel.Visible = false
round(resultPanel, 16)
stroke(resultPanel, C.accent, 3)
local resultTitle = newLabel("Title", resultPanel, UDim2.new(1, 0, 0, 52), UDim2.new(0, 0, 0, 10), "HASIL BALAPAN", 22, C.accent)
local resultBody = newLabel("Body", resultPanel, UDim2.new(1, -40, 1, -140), UDim2.new(0, 20, 0, 66), "", 18, C.text)
resultBody.TextYAlignment = Enum.TextYAlignment.Top
resultBody.TextWrapped = true
local closeResult = newButton("Close", resultPanel, UDim2.new(0, 200, 0, 48), UDim2.new(0.5, -100, 1, -60), "TUTUP", C.green, function()
	resultPanel.Visible = false
end, 18)

-- =========================================================
-- TOAST
-- =========================================================
local toastToken = 0
local function toast(text, color)
	toastToken += 1
	local myToken = toastToken
	toastLabel.Text = text
	toastStroke.Color = color or C.accent
	toastBox.Visible = true
	task.delay(2.5, function()
		if myToken == toastToken then
			toastBox.Visible = false
		end
	end)
end
ClientState.toastEvent.Event:Connect(function(text)
	toast(text)
end)

-- =========================================================
-- PANEL HASIL
-- =========================================================
ClientState.resultEvent.Event:Connect(function(res)
	local lines = {}
	if res.Finished then
		table.insert(lines, "Posisi: " .. tostring(res.Position) .. " dari " .. tostring(res.Total))
		table.insert(lines, "Waktu: " .. string.format("%.2f", res.Time or 0) .. " detik")
		table.insert(lines, "Hadiah: RM " .. formatNumber(res.Reward or 0))
	else
		table.insert(lines, "Kamu tidak sampai finish.")
		table.insert(lines, "Coba lagi dan pakai gigi dengan pas!")
	end
	if res.BestTime then
		table.insert(lines, "\nWaktu terbaik kamu: " .. string.format("%.2f", res.BestTime) .. " detik")
	end
	resultBody.Text = table.concat(lines, "\n")
	resultPanel.Visible = true
end)

-- =========================================================
-- UPDATE TAMPILAN TIAP FRAME
-- =========================================================
RunService.RenderStepped:Connect(function()
	local st = ClientState

	-- ---- uang & info motor ----
	if st.data then
		moneyLabel.Text = formatNumber(st.data.Money)
		local bike = Config.getBike(st.data.CurrentBike)
		local best = st.data.BestTime and (string.format("%.2f dtk", st.data.BestTime)) or "belum ada"
		infoLabel.Text = bike.Name .. "  •  Best: " .. best
	end

	-- ---- fase balapan ----
	local racing = (st.phase == "countdown" or st.phase == "racing")

	-- tombol kendali hanya muncul di HP/tablet (di PC pakai keyboard)
	for _, b in ipairs(mobileControls) do
		b.Visible = isMobile
	end

	raceBtn.Visible = (st.phase == "idle")
	hintLabel.Visible = (st.phase == "idle")
	speedPanel.Visible = racing
	countdownLabel.Visible = (st.phase == "countdown")

	if st.phase == "countdown" then
		if st.countdown and st.countdown > 0 then
			countdownLabel.Text = tostring(st.countdown)
			countdownLabel.TextColor3 = C.accent
		else
			countdownLabel.Text = "GO!"
			countdownLabel.TextColor3 = C.green
		end
	end

	-- ---- speedometer ----
	if racing then
		local speed = math.floor((st.selfSpeed or 0) + 0.5)
		speedValue.Text = tostring(speed)
		gearLabel.Text = "G" .. tostring(st.selfGear) .. "/" .. tostring(st.selfGearCount)

		local rpm = math.clamp(st.selfRpm or 0, 0, 1)
		rpmFill.Size = UDim2.new(rpm, 0, 1, 0)

		-- warna bar: hijau = zona ganti gigi pas, merah = over-rev
		local minR = Config.Physics.ShiftMin
		local maxR = Config.Physics.ShiftMax
		if rpm > Config.Physics.RedlineFactor * 0.95 then
			rpmFill.BackgroundColor3 = C.red
			gearLabel.TextColor3 = C.red
		elseif rpm >= minR and rpm <= maxR then
			rpmFill.BackgroundColor3 = C.green
			gearLabel.TextColor3 = C.green
		else
			rpmFill.BackgroundColor3 = C.accent
			gearLabel.TextColor3 = C.accent
		end
	end
end)
