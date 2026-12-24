--[[
	TrackBuilder.server.lua  ->  SCRIPT (server)
	Letakkan di: ServerScriptService > TrackBuilder

	Membina LINTASAN + SUASANA secara automatik (tak perlu buat peta manual):
	 - jalan aspal + garisan tengah + bahu
	 - garis START (catur) & FINISH + gapura FINISH
	 - DINDING pembatas
	 - LAMPU START (christmas tree) yang ikut countdown
	 - RUMPUT, POKOK, batu & papan tanda (billboard)
	 - SUASANA CINEMATIC: langit petang, awan, kabus (Atmosphere),
	   bloom, sun rays, color correction, depth of field
	 - SpawnLocation

	Tinggi permukaan jalan diambil dari Config.Track.Origin.Y (= 6),
	supaya roda motor tepat menyentuh aspal.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local FOLDER_NAME = "MotorDragTrack"
if workspace:FindFirstChild(FOLDER_NAME) then
	return
end

local track = Instance.new("Folder")
track.Name = FOLDER_NAME
track.Parent = workspace

-- =========================================================
-- KIRA UKURAN DARI CONFIG
-- =========================================================
local origin   = Config.Track.Origin
local length   = Config.Track.Length
local surfaceY = origin.Y

local margin   = 60
local startZ   = origin.Z + margin
local finishZ  = origin.Z - length
local endZ     = finishZ - margin
local roadLen  = startZ - endZ
local centerZ  = (startZ + endZ) / 2
local roadW    = 170
local roadT    = 6

local function newPart(name, size, pos, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Position = pos
	p.Anchored = true
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = track
	return p
end

-- =========================================================
-- RUMPUT (tanah besar di bawah & sekeliling)
-- =========================================================
local grassTop = surfaceY - 0.5
newPart("Grass", Vector3.new(900, 8, roadLen + 600),
	Vector3.new(0, grassTop - 4, centerZ),
	Color3.fromRGB(74, 122, 62), Enum.Material.Grass)

-- bukit-bukit kecil di kejauhan (biar horizon tak rata)
math.randomseed(1337)
for i = 1, 14 do
	local side = (i % 2 == 0) and 1 or -1
	local bx = side * (200 + math.random() * 220)
	local bz = startZ - math.random() * (roadLen + 300)
	local s = 30 + math.random() * 60
	newPart("Hill", Vector3.new(s, s * 0.5, s),
		Vector3.new(bx, grassTop, bz),
		Color3.fromRGB(66, 112, 58), Enum.Material.Grass)
end

-- =========================================================
-- JALAN
-- =========================================================
local road = newPart("Road", Vector3.new(roadW, roadT, roadLen),
	Vector3.new(0, surfaceY - roadT / 2, centerZ),
	Color3.fromRGB(46, 48, 56), Enum.Material.Asphalt)
road.TopSurface = Enum.SurfaceType.Smooth
road.BottomSurface = Enum.SurfaceType.Smooth

-- bahu jalan
for _, side in ipairs({ -1, 1 }) do
	newPart("Shoulder", Vector3.new(12, 6.2, roadLen),
		Vector3.new(side * (roadW / 2 + 6), surfaceY - 3.1, centerZ),
		Color3.fromRGB(126, 126, 134), Enum.Material.Concrete)
end

-- garisan tengah putus-putus
local z = origin.Z - 40
while z > finishZ + 20 do
	local dash = newPart("CenterLine", Vector3.new(0.7, 0.3, 22),
		Vector3.new(0, surfaceY + 0.16, z),
		Color3.fromRGB(235, 235, 225), Enum.Material.SmoothPlastic)
	dash.CanCollide = false
	z -= 60
end

-- =========================================================
-- GARIS START (catur) & FINISH
-- =========================================================
local function makeLine(name, zz, color)
	local line = newPart(name, Vector3.new(roadW, 0.3, 5),
		Vector3.new(0, surfaceY + 0.15, zz), color, Enum.Material.Neon)
	line.CanCollide = false
end
makeLine("FinishLine", finishZ, Color3.fromRGB(80, 220, 110))

local startLineZ = origin.Z
for i = -8, 8 do
	local sq = newPart("StartFlag", Vector3.new(roadW / 17, 0.32, 5),
		Vector3.new(i * (roadW / 17), surfaceY + 0.16, startLineZ),
		(i % 2 == 0) and Color3.fromRGB(245, 245, 245) or Color3.fromRGB(25, 25, 25))
	sq.CanCollide = false
end

-- =========================================================
-- GAPURA FINISH
-- =========================================================
for _, side in ipairs({ -1, 1 }) do
	newPart("Post", Vector3.new(2, 24, 2),
		Vector3.new(side * (roadW / 2 - 2), surfaceY + 12, finishZ),
		Color3.fromRGB(200, 60, 60), Enum.Material.Metal)
end

local banner = newPart("FinishBanner", Vector3.new(roadW, 6, 1),
	Vector3.new(0, surfaceY + 22, finishZ),
	Color3.fromRGB(25, 25, 32))

local sg = Instance.new("SurfaceGui")
sg.Face = Enum.NormalId.Back   -- menghadap pemain dari arah start
sg.CanvasSize = Vector2.new(900, 120)
sg.Parent = banner

local bannerText = Instance.new("TextLabel")
bannerText.Size = UDim2.new(1, 0, 1, 0)
bannerText.BackgroundTransparency = 1
bannerText.Text = "FINISH"
bannerText.Font = Enum.Font.GothamBlack
bannerText.TextScaled = true
bannerText.TextColor3 = Color3.fromRGB(255, 210, 60)
bannerText.Parent = sg

-- =========================================================
-- LAMPU START (christmas tree) — dikawal oleh RaceServer
-- =========================================================
local gantryZ = origin.Z - 8
for _, side in ipairs({ -1, 1 }) do
	newPart("GantryPost", Vector3.new(2, 30, 2),
		Vector3.new(side * (roadW / 2 + 4), surfaceY + 15, gantryZ),
		Color3.fromRGB(60, 62, 72), Enum.Material.Metal)
end
newPart("GantryBeam", Vector3.new(roadW + 10, 2, 2),
	Vector3.new(0, surfaceY + 29, gantryZ),
	Color3.fromRGB(60, 62, 72), Enum.Material.Metal)

-- tiang lampu tergantung di tengah
newPart("LightPole", Vector3.new(0.8, 16, 0.8),
	Vector3.new(0, surfaceY + 21, gantryZ),
	Color3.fromRGB(35, 35, 42), Enum.Material.Metal)

local lightsFolder = Instance.new("Folder")
lightsFolder.Name = "StartLights"
lightsFolder.Parent = track

local function makeBulb(name, y, color)
	local b = Instance.new("Part")
	b.Name = name
	b.Shape = Enum.PartType.Ball
	b.Size = Vector3.new(2.6, 2.6, 2.6)
	b.Position = Vector3.new(0, surfaceY + y, gantryZ)
	b.Anchored = true
	b.CanCollide = false
	b.Material = Enum.Material.SmoothPlastic
	b.Color = Color3.fromRGB(35, 38, 45)   -- mula-mula padam
	b.Parent = lightsFolder
	return b
end
-- merah atas ke bawah, hijau paling bawah
makeBulb("Red1", 25, 0)
makeBulb("Red2", 22, 0)
makeBulb("Red3", 19, 0)
makeBulb("Green", 15, 0)

-- =========================================================
-- POKOK, BEBATU & SEMAK
-- =========================================================
local function makeTree(x, zz, height)
	local trunkH = height * 0.55
	local trunk = newPart("Trunk", Vector3.new(1.4, trunkH, 1.4),
		Vector3.new(x, grassTop + trunkH / 2, zz),
		Color3.fromRGB(92, 64, 40), Enum.Material.Wood)

	local foliageY = grassTop + trunkH + height * 0.25
	local big = Instance.new("Part")
	big.Name = "Leaves"
	big.Shape = Enum.PartType.Ball
	big.Size = Vector3.new(height * 0.9, height * 0.9, height * 0.9)
	big.Position = Vector3.new(x, foliageY, zz)
	big.Anchored = true
	big.Color = Color3.fromRGB(58, 116, 52)
	big.Material = Enum.Material.Grass
	big.Parent = track

	local small = Instance.new("Part")
	small.Name = "Leaves"
	small.Shape = Enum.PartType.Ball
	small.Size = Vector3.new(height * 0.6, height * 0.6, height * 0.6)
	small.Position = Vector3.new(x + height * 0.3, foliageY + height * 0.2, zz - height * 0.15)
	small.Anchored = true
	small.Color = Color3.fromRGB(70, 132, 60)
	small.Material = Enum.Material.Grass
	small.Parent = track
end

for _, side in ipairs({ -1, 1 }) do
	local zz = startZ
	while zz > endZ do
		local x = side * (118 + math.random() * 170)
		makeTree(x, zz + (math.random() - 0.5) * 24, 9 + math.random() * 7)
		zz -= (48 + math.random() * 40)
	end
end

-- batu & semak dekat tepi jalan
for i = 1, 80 do
	local side = (i % 2 == 0) and 1 or -1
	local x = side * (102 + math.random() * 14)
	local zz = startZ - math.random() * roadLen
	local roll = math.random()
	if roll < 0.5 then
		newPart("Rock", Vector3.new(2 + math.random() * 3, 1.5 + math.random() * 2, 2 + math.random() * 3),
			Vector3.new(x, grassTop + 1, zz),
			Color3.fromRGB(110, 110, 116), Enum.Material.Slate)
	else
		local bush = Instance.new("Part")
		bush.Name = "Bush"
		bush.Shape = Enum.PartType.Ball
		local s = 2.5 + math.random() * 2.5
		bush.Size = Vector3.new(s, s * 0.8, s)
		bush.Position = Vector3.new(x, grassTop + s * 0.35, zz)
		bush.Anchored = true
		bush.Color = Color3.fromRGB(62, 118, 56)
		bush.Material = Enum.Material.Grass
		bush.Parent = track
	end
end

-- =========================================================
-- PAPAN TANDA (billboard)
-- =========================================================
local ADS = {
	{ text = "MOTOR DRAG", color = Color3.fromRGB(255, 196, 0) },
	{ text = "RM RUSH",    color = Color3.fromRGB(80, 210, 110) },
	{ text = "RXD GARAGE", color = Color3.fromRGB(90, 170, 255) },
	{ text = "SPEED ZONE", color = Color3.fromRGB(255, 90, 90) },
}

for i, ad in ipairs(ADS) do
	local side = (i % 2 == 0) and 1 or -1
	local zz = origin.Z - 180 - (i - 1) * 520
	local board = newPart("Billboard", Vector3.new(1, 16, 26),
		Vector3.new(side * 108, surfaceY + 9, zz),
		Color3.fromRGB(22, 24, 30))

	-- papan diletakkan di kaki tiang supaya kelihatan tinggi
	for _, px in ipairs({ -9, 9 }) do
		newPart("BoardLeg", Vector3.new(1.2, 10, 1.2),
			Vector3.new(side * 108, surfaceY + 3, zz + px),
			Color3.fromRGB(60, 62, 72), Enum.Material.Metal)
	end

	local gui = Instance.new("SurfaceGui")
	gui.Face = (side == 1) and Enum.NormalId.Left or Enum.NormalId.Right
	gui.CanvasSize = Vector2.new(520, 320)
	gui.Parent = board

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 1, 0)
	frame.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
	frame.BorderSizePixel = 0
	frame.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = ad.color
	stroke.Thickness = 10
	stroke.Parent = frame
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = ad.text
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.TextColor3 = ad.color
	lbl.Parent = frame
end

-- =========================================================
-- DINDING PEMBATAS
-- =========================================================
for _, side in ipairs({ -1, 1 }) do
	local wall = newPart("Wall", Vector3.new(4, 12, roadLen),
		Vector3.new(side * (roadW / 2 + 14), surfaceY + 6, centerZ),
		Color3.fromRGB(70, 72, 82), Enum.Material.Concrete)
	wall.Transparency = 0.25
end

-- =========================================================
-- SPAWN LOCATION
-- =========================================================
local spawn = Instance.new("SpawnLocation")
spawn.Name = "Spawn"
spawn.Size = Vector3.new(16, 1, 16)
spawn.Position = Vector3.new(0, surfaceY + 3, startZ - 12)
spawn.Anchored = true
spawn.Neutral = true
spawn.Duration = 0
spawn.Material = Enum.Material.Neon
spawn.Color = Color3.fromRGB(90, 170, 255)
spawn.Parent = track

-- =========================================================
-- SUASANA CINEMATIC (langit petang + kabus + post-processing)
-- =========================================================
Lighting.ClockTime = 16.6
Lighting.GeographicLatitude = 18
Lighting.Brightness = 3
Lighting.Ambient = Color3.fromRGB(88, 92, 108)
Lighting.OutdoorAmbient = Color3.fromRGB(128, 132, 150)
Lighting.EnvironmentDiffuseScale = 0.6
Lighting.EnvironmentSpecularScale = 0.6
Lighting.ExposureCompensation = 0.15
Lighting.ColorShift_Top = Color3.fromRGB(255, 226, 190)
Lighting.ColorShift_Bottom = Color3.fromRGB(60, 70, 95)

local atmosphere = Instance.new("Atmosphere")
atmosphere.Density = 0.34
atmosphere.Offset = 0.15
atmosphere.Color = Color3.fromRGB(210, 208, 205)
atmosphere.Decay = Color3.fromRGB(110, 116, 130)
atmosphere.Glare = 0.25
atmosphere.Haze = 1.6
atmosphere.Parent = Lighting

local clouds = Instance.new("Clouds")
clouds.Cover = 0.42
clouds.Density = 0.7
clouds.Color = Color3.fromRGB(255, 250, 245)
clouds.Parent = Lighting

local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.7
bloom.Size = 26
bloom.Threshold = 0.95
bloom.Parent = Lighting

local sunrays = Instance.new("SunRaysEffect")
sunrays.Intensity = 0.14
sunrays.Spread = 0.9
sunrays.Parent = Lighting

local cc = Instance.new("ColorCorrectionEffect")
cc.Brightness = 0.02
cc.Contrast = 0.14
cc.Saturation = 0.14
cc.TintColor = Color3.fromRGB(255, 250, 242)
cc.Parent = Lighting

local dof = Instance.new("DepthOfFieldEffect")
dof.FarIntensity = 0.12
dof.FocusDistance = 90
dof.InFocusRadius = 220
dof.NearIntensity = 0
dof.Parent = Lighting

-- hapus baseplate bawaan
local baseplate = workspace:FindFirstChild("Baseplate")
if baseplate then
	baseplate:Destroy()
end

print("[MotorDrag] Lintasan + suasana siap! Panjang " .. length .. " stud.")
