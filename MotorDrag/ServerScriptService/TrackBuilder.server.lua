--[[
	TrackBuilder.server.lua  ->  SCRIPT (server)
	Letakkan di: ServerScriptService > TrackBuilder

	Membuat LINTASAN otomatis lewat kode (tidak perlu bikin peta manual):
	 - jalan aspal panjang (sesuai Config.Track)
	 - garis START & FINISH + gapura FINISH
	 - dinding pembatas kiri/kanan
	 - SpawnLocation (titik muncul pemain)

	Posisi tinggi jalan dihitung dari Config.Track.Origin (y = 6),
	supaya roda motor pas menyentuh aspal.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local FOLDER_NAME = "MotorDragTrack"

-- kalau sudah pernah dibuat, jangan bikin dua kali
if workspace:FindFirstChild(FOLDER_NAME) then
	return
end

local track = Instance.new("Folder")
track.Name = FOLDER_NAME
track.Parent = workspace

-- =========================================================
-- HITUNG UKURAN DARI CONFIG
-- =========================================================
local origin   = Config.Track.Origin
local length   = Config.Track.Length
local surfaceY = origin.Y                     -- tinggi permukaan aspal (roda menyentuh di sini)

local margin   = 60
local startZ   = origin.Z + margin            -- dekat pemain
local finishZ  = origin.Z - length            -- garis finish
local endZ     = finishZ - margin             -- aspal lebih sedikit melewati finish
local roadLen  = startZ - endZ
local centerZ  = (startZ + endZ) / 2
local roadW    = 170
local roadT    = 6

-- =========================================================
-- JALAN
-- =========================================================
local road = Instance.new("Part")
road.Name = "Road"
road.Size = Vector3.new(roadW, roadT, roadLen)
road.Position = Vector3.new(0, surfaceY - roadT / 2, centerZ)
road.Anchored = true
road.Material = Enum.Material.Asphalt
road.Color = Color3.fromRGB(45, 47, 55)
road.TopSurface = Enum.SurfaceType.Smooth
road.BottomSurface = Enum.SurfaceType.Smooth
road.Parent = track

-- bahu jalan (bahu kanan-kiri) supaya ada warna
for _, side in ipairs({ -1, 1 }) do
	local shoulder = Instance.new("Part")
	shoulder.Name = "Shoulder"
	shoulder.Size = Vector3.new(12, 6.2, roadLen)
	shoulder.Position = Vector3.new(side * (roadW / 2 + 6), surfaceY - 3.1, centerZ)
	shoulder.Anchored = true
	shoulder.Material = Enum.Material.Concrete
	shoulder.Color = Color3.fromRGB(120, 120, 128)
	shoulder.Parent = track
end

-- =========================================================
-- GARIS START & FINISH
-- =========================================================
local function makeLine(name, z, color)
	local line = Instance.new("Part")
	line.Name = name
	line.Size = Vector3.new(roadW, 0.3, 5)
	line.Position = Vector3.new(0, surfaceY + 0.15, z)
	line.Anchored = true
	line.CanCollide = false
	line.Material = Enum.Material.Neon
	line.Color = color
	line.Parent = track
	return line
end

makeLine("FinishLine", finishZ, Color3.fromRGB(80, 220, 110))

-- garis START kotak-kotak (efek bendera catur) — tepat di z = 0 (titik awal balapan)
local startLineZ = origin.Z
for i = -8, 8 do
	local sq = Instance.new("Part")
	sq.Name = "StartFlag"
	sq.Size = Vector3.new(roadW / 17, 0.32, 5)
	sq.Position = Vector3.new(i * (roadW / 17), surfaceY + 0.16, startLineZ)
	sq.Anchored = true
	sq.CanCollide = false
	sq.Material = Enum.Material.SmoothPlastic
	sq.Color = (i % 2 == 0) and Color3.fromRGB(245, 245, 245) or Color3.fromRGB(25, 25, 25)
	sq.Parent = track
end

-- =========================================================
-- GAPURA FINISH ("FINISH" di atas)
-- =========================================================
local function makePost(x)
	local post = Instance.new("Part")
	post.Name = "Post"
	post.Size = Vector3.new(2, 22, 2)
	post.Position = Vector3.new(x, surfaceY + 11, finishZ)
	post.Anchored = true
	post.Material = Enum.Material.Metal
	post.Color = Color3.fromRGB(200, 60, 60)
	post.Parent = track
	return post
end
makePost(-roadW / 2 + 2)
makePost(roadW / 2 - 2)

local banner = Instance.new("Part")
banner.Name = "FinishBanner"
banner.Size = Vector3.new(roadW, 5, 1)
banner.Position = Vector3.new(0, surfaceY + 21, finishZ)
banner.Anchored = true
banner.Material = Enum.Material.SmoothPlastic
banner.Color = Color3.fromRGB(25, 25, 32)
banner.Parent = track

local sg = Instance.new("SurfaceGui")
sg.Face = Enum.NormalId.Back   -- muka +Z, menghadap pemain yang datang dari garis start
sg.CanvasSize = Vector2.new(800, 100)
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
-- DINDING PEMBATAS
-- =========================================================
for _, side in ipairs({ -1, 1 }) do
	local wall = Instance.new("Part")
	wall.Name = "Wall"
	wall.Size = Vector3.new(4, 12, roadLen)
	wall.Position = Vector3.new(side * (roadW / 2 + 14), surfaceY + 6, centerZ)
	wall.Anchored = true
	wall.Material = Enum.Material.Concrete
	wall.Color = Color3.fromRGB(70, 72, 82)
	wall.Transparency = 0.25
	wall.Parent = track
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
-- PENCAHAYAAN (biar rapi)
-- =========================================================
Lighting.ClockTime = 14
Lighting.Brightness = 2
Lighting.Ambient = Color3.fromRGB(90, 95, 110)
Lighting.OutdoorAmbient = Color3.fromRGB(120, 125, 140)

-- hapus baseplate bawaan kalau ada (biar tidak ada lantai menganggu di bawah)
local baseplate = workspace:FindFirstChild("Baseplate")
if baseplate then
	baseplate:Destroy()
end

print("[MotorDrag] Lintasan siap! Panjang " .. length .. " stud.")
