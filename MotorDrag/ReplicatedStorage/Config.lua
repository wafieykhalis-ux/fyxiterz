--[[
	Config.lua  ->  MODULE SCRIPT
	Letakkan di: ReplicatedStorage > Config

	Semua angka game yang bisa diatur (tuning) ada di file ini.
	Kalau mau motor lebih cepat / hadiah lebih besar, ubah angkanya di sini saja.
]]

local Config = {}

-- =========================================================
-- LINTASAN
-- =========================================================
Config.Track = {
	Origin      = Vector3.new(0, 8, 0),      -- titik garis start
	Forward     = Vector3.new(0, 0, -1),     -- arah lomba
	LaneGap     = 16,                        -- jarak antar pemain (stud)
	Length      = 650,                       -- jarak start -> finish (stud)
}

-- =========================================================
-- ATURAN BALAPAN
-- =========================================================
Config.Race = {
	CountdownTime = 3,     -- detik hitungan mundur 3..2..1..GO
	MaxRaceTime   = 120,   -- kalau lewat ini, balapan dihentikan
}

-- =========================================================
-- FISIKA (mesin ganti gigi)
-- =========================================================
Config.Physics = {
	TickRate          = 30,     -- server menghitung 30x per detik
	ShiftMin          = 0.70,   -- rpm "ideal" paling bawah untuk ganti gigi
	ShiftMax          = 0.95,   -- rpm "ideal" paling atas
	PerfectShiftBoost = 0.18,   -- bonus tarikan +18% kalau ganti gigi pas
	PerfectShiftTime  = 0.8,    -- lama bonus (detik)
	RedlineFactor     = 1.05,   -- boleh sedikit lewat batas gigi sebelum mentok
}

-- =========================================================
-- DAFTAR MOTOR
--   Accel   = kekuatan tarikan (makin besar makin cepat sampai top speed)
--   Drag    = hambatan (makin besar makin lambat kecepatan turun)
--   Gears   = Power (tarikan di gigi itu) + MaxSpeed (batas kecepatan gigi itu)
-- =========================================================
Config.Bikes = {
	{
		Id = "moped", Name = "Moped Klasik", Price = 0,
		Accel = 55, Drag = 0.40, Color = Color3.fromRGB(90, 170, 90),
		Gears = {
			{ Power = 0.70, MaxSpeed = 30 },
			{ Power = 0.85, MaxSpeed = 48 },
			{ Power = 1.00, MaxSpeed = 64 },
			{ Power = 1.10, MaxSpeed = 78 },
		},
	},
	{
		Id = "scooter", Name = "Skuter Turbo", Price = 3000,
		Accel = 70, Drag = 0.40, Color = Color3.fromRGB(90, 140, 210),
		Gears = {
			{ Power = 0.75, MaxSpeed = 40 },
			{ Power = 0.90, MaxSpeed = 60 },
			{ Power = 1.00, MaxSpeed = 80 },
			{ Power = 1.10, MaxSpeed = 100 },
			{ Power = 1.15, MaxSpeed = 118 },
		},
	},
	{
		Id = "sport", Name = "Sport Bike", Price = 12000,
		Accel = 90, Drag = 0.42, Color = Color3.fromRGB(210, 90, 90),
		Gears = {
			{ Power = 0.80, MaxSpeed = 55 },
			{ Power = 0.95, MaxSpeed = 80 },
			{ Power = 1.05, MaxSpeed = 105 },
			{ Power = 1.12, MaxSpeed = 130 },
			{ Power = 1.18, MaxSpeed = 150 },
		},
	},
	{
		Id = "superbike", Name = "Superbike Gila", Price = 35000,
		Accel = 110, Drag = 0.45, Color = Color3.fromRGB(230, 200, 60),
		Gears = {
			{ Power = 0.85, MaxSpeed = 65 },
			{ Power = 1.00, MaxSpeed = 95 },
			{ Power = 1.10, MaxSpeed = 125 },
			{ Power = 1.18, MaxSpeed = 155 },
			{ Power = 1.25, MaxSpeed = 185 },
		},
	},
}

-- =========================================================
-- UPGRADE (per motor)
--   PerLevel = tambahan persen tiap level (0.06 = +6%)
-- =========================================================
Config.Upgrades = {
	engine  = { Name = "Mesin",   MaxLevel = 5, CostBase = 500,  CostGrowth = 1.65, PerLevel = 0.06 },
	gearbox = { Name = "Gearbox", MaxLevel = 5, CostBase = 800,  CostGrowth = 1.70, PerLevel = 0.05 },
	tires   = { Name = "Ban",     MaxLevel = 5, CostBase = 400,  CostGrowth = 1.55, PerLevel = 0.05 },
}

-- =========================================================
-- HADIAH
-- =========================================================
Config.Rewards = {
	Base           = 40,    -- hadiah dasar tiap selesai balapan
	TargetTime     = 25,    -- kalau selesai lebih cepat dari ini dapat bonus
	PerSecondSaved = 12,    -- bonus per detik lebih cepat
	WinBonus       = 120,   -- bonus kalau juara 1
	MaxReward      = 1500,  -- batas hadiah maksimal sekali balapan
}

-- =========================================================
-- DATASTORE
-- =========================================================
Config.DataStore = {
	Key         = "MotorDrag_PlayerData_v1",
	TimeBoard   = "MotorDrag_FastestTimes_v1",
	AutosaveGap = 120,      -- simpan otomatis tiap 2 menit
}

-- =========================================================
-- FUNGSI BANTU (dipakai server & client)
-- =========================================================

-- Ambil data motor berdasarkan Id
function Config.getBike(id)
	for _, b in ipairs(Config.Bikes) do
		if b.Id == id then return b end
	end
	return Config.Bikes[1]
end

-- Hitung statistik motor SETELAH upgrade diterapkan
function Config.getStats(bikeId, upgrades)
	local bike = Config.getBike(bikeId)
	upgrades = upgrades or {}

	local e = (upgrades.engine  or 0) * Config.Upgrades.engine.PerLevel
	local g = (upgrades.gearbox or 0) * Config.Upgrades.gearbox.PerLevel
	local t = (upgrades.tires   or 0) * Config.Upgrades.tires.PerLevel

	local gears = {}
	for i, gear in ipairs(bike.Gears) do
		gears[i] = {
			Power    = gear.Power,
			MaxSpeed = gear.MaxSpeed * (1 + g),
		}
	end

	return {
		Accel  = bike.Accel * (1 + e),
		Drag   = bike.Drag,
		Launch = 1 + t,     -- faktor tarikan saat rpm rendah (ban bagus = awalan lebih kuat)
		Gears  = gears,
		Color  = bike.Color,
	}
end

-- Harga upgrade level berikutnya
function Config.getUpgradeCost(bikeId, partKey, currentLevel)
	local u = Config.Upgrades[partKey]
	if not u then return math.huge end
	if currentLevel >= u.MaxLevel then return math.huge end
	return math.floor(u.CostBase * (u.CostGrowth ^ currentLevel))
end

-- Kecepatan stud/s -> km/h (di Roblox 1 stud/s kira-kira 1 km/h, jadi enak dilihat)
function Config.toKmh(speed)
	return math.floor(speed + 0.5)
end

return Config
