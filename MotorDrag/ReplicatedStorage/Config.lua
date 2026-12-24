--[[
	Config.lua  ->  MODULE SCRIPT
	Letakkan di: ReplicatedStorage > Config

	Semua angka game (tuning) ada di sini. Terinspirasi dari game Roblox "Moped Drag".
	Kalau mau motor lebih cepat / duit lebih banyak, ubah angkanya di sini.
]]

local Config = {}

-- =========================================================
-- MATA UANG
-- =========================================================
Config.Currency = "RM"   -- Ringgit (sesuai game aslinya)

-- =========================================================
-- LINTASAN
-- =========================================================
Config.Track = {
	Origin  = Vector3.new(0, 6, 0),      -- titik garis start (di tengah)
	Forward = Vector3.new(0, 0, -1),     -- arah lomba
	Right   = Vector3.new(1, 0, 0),      -- arah samping (buat bagi jalur)
	LaneGap = 18,                        -- jarak antar pemain (stud)
	Length  = 2200,                      -- jarak start -> finish (stud)
}

-- =========================================================
-- ATURAN BALAPAN
-- =========================================================
Config.Race = {
	CountdownTime = 3,
	MaxRaceTime   = 120,
}

-- =========================================================
-- PENGHASILAN RM (ciri khas Moped Drag)
--   RM otomatis masuk saat kecepatan di atas MinSpeed.
--   PerTier = { kecepatan_minimum, RM per Interval }
-- =========================================================
Config.Income = {
	MinSpeed = 80,     -- di bawah ini tidak dapat RM
	Interval = 5,      -- RM dihitung tiap 5 detik
	PerTier  = {
		{ 80,  10 },
		{ 120, 40 },
		{ 150, 80 },
		{ 200, 150 },
		{ 250, 250 },
	},
}

-- Berapa RM per detik pada kecepatan tertentu
function Config.getIncomePerSecond(speed)
	local inc = Config.Income
	if speed < inc.MinSpeed then return 0 end
	local best = 0
	for _, tier in ipairs(inc.PerTier) do
		if speed >= tier[1] then best = tier[2] end
	end
	return best / inc.Interval
end

-- =========================================================
-- FISIKA (ganti gigi)
-- =========================================================
Config.Physics = {
	TickRate          = 30,
	ShiftMin          = 0.70,   -- rpm ideal paling bawah buat ganti gigi
	ShiftMax          = 0.95,   -- rpm ideal paling atas
	PerfectShiftBoost = 0.18,
	PerfectShiftTime  = 0.8,
	RedlineFactor     = 1.05,
}

-- =========================================================
-- WHEELIE (ngangkat depan) + efek sagat mudguard
-- =========================================================
Config.Wheelie = {
	RiseSpeed   = 110,   -- derajat per detik saat tombol ditahan
	FallSpeed   = 150,   -- derajat per detik saat dilepas
	MaxAngle    = 95,    -- batas maksimal nungging (derajat)
	BalanceMin  = 15,    -- zona seimbang: bonus tarikan
	BalanceMax  = 48,
	ScrapeAngle = 82,    -- di atas ini mudguard kesagat aspal -> api + bekas
	AccelBonus  = 0.06,  -- +6% tarikan saat wheelie seimbang
}

-- =========================================================
-- SUPERMAN / FLY (baring ke depan macam superman) + tolak laju
-- =========================================================
Config.Superman = {
	AccelBonus    = 0.08,   -- +8% tarikan masa superman
	MaxSpeedBonus = 0.05,   -- +5% had laju
	TiltAngle     = 24,     -- badan motor dongak (derajat)
}

-- =========================================================
-- REV (rem motor supaya bising)
--   Nada rem ikut 2 benda sekaligus: RPM motor + gigi semasa.
-- =========================================================
Config.Rev = {
	Volume        = 0.9,    -- kuat bunyi masa rem
	PitchBase     = 1.4,    -- nada asas masa rem (tinggi = makin nyaring)
	PitchWave     = 0.3,    -- getaran nada bising (naik-turun)
	WaveSpeed     = 22,     -- kecepatan getaran bising
	RpmInfluence  = 0.7,    -- (A) makin kuat nada ikut RPM motor masa rem
	GearInfluence = 0.3,    -- (B) makin tinggi nada ikut gigi semasa
}

-- =========================================================
-- DAFTAR MOTOR (harga & top speed mengikuti game aslinya)
--   Top speed dihitung dalam KPH (di Roblox 1 stud/s ~ 1 km/jam)
-- =========================================================
Config.Bikes = {
	{
		Id = "wave100s", Name = "Wave 100s", Tier = "Starter", Price = 3000,
		Accel = 70, Drag = 0.42, Color = Color3.fromRGB(80, 170, 90),
		Sound = "",   -- suara enjin khas motor ini, contoh "rbxassetid://1111111111"
		Gears = {
			{ Power = 0.75, MaxSpeed = 42 },
			{ Power = 0.90, MaxSpeed = 78 },
			{ Power = 1.00, MaxSpeed = 112 },
			{ Power = 1.08, MaxSpeed = 140 },
			{ Power = 1.15, MaxSpeed = 156 },
		},
	},
	{
		Id = "wave115", Name = "115ZR", Tier = "Starter+", Price = 7000,
		Accel = 85, Drag = 0.43, Color = Color3.fromRGB(70, 130, 220),
		Sound = "",   -- suara enjin khas motor ini
		Gears = {
			{ Power = 0.80, MaxSpeed = 48 },
			{ Power = 0.95, MaxSpeed = 85 },
			{ Power = 1.05, MaxSpeed = 125 },
			{ Power = 1.12, MaxSpeed = 158 },
			{ Power = 1.20, MaxSpeed = 185 },
		},
	},
	{
		Id = "kr150", Name = "KRR ZX150", Tier = "Pro", Price = 16500,
		Accel = 100, Drag = 0.45, Color = Color3.fromRGB(210, 70, 70),
		Sound = "",   -- suara enjin khas motor ini
		Gears = {
			{ Power = 0.85, MaxSpeed = 58 },
			{ Power = 1.00, MaxSpeed = 100 },
			{ Power = 1.10, MaxSpeed = 150 },
			{ Power = 1.18, MaxSpeed = 193 },
			{ Power = 1.28, MaxSpeed = 233 },
		},
	},
	{
		Id = "nsr250", Name = "NSR250", Tier = "Elite", Price = 43000,
		Accel = 115, Drag = 0.47, Color = Color3.fromRGB(235, 195, 60),
		Sound = "",   -- suara enjin khas motor ini
		Gears = {
			{ Power = 0.90, MaxSpeed = 62 },
			{ Power = 1.05, MaxSpeed = 108 },
			{ Power = 1.15, MaxSpeed = 160 },
			{ Power = 1.25, MaxSpeed = 208 },
			{ Power = 1.35, MaxSpeed = 253 },
		},
	},
}

-- =========================================================
-- UPGRADE (per motor)
--   horsepower sampai Lv6 = "Drag Spec" (+75% akselerasi)
-- =========================================================
Config.Upgrades = {
	horsepower = { Name = "Horsepower", MaxLevel = 6, CostBase = 1200, CostGrowth = 1.5,  PerLevel = 0.05, DragSpecLevel = 6, DragSpecBonus = 0.75 },
	topspeed   = { Name = "Top Speed",  MaxLevel = 6, CostBase = 1500, CostGrowth = 1.5,  PerLevel = 0.05 },
	brake      = { Name = "Brake",      MaxLevel = 6, CostBase = 900,  CostGrowth = 1.45, PerLevel = 0.04 },
}

-- =========================================================
-- HADIAH TAMBAHAN SAAT SELESAI BALAPAN
-- =========================================================
Config.Rewards = {
	Base           = 50,
	TargetTime     = 30,
	PerSecondSaved = 15,
	WinBonus       = 150,
	MaxReward      = 2000,
}

-- =========================================================
-- SUARA (SoundId)
--   SETIAP motor ada suara sendiri -> isi di Config.Bikes[...].Sound
--   (lihat senarai motor di bawah, cari baris "Sound = \"\"").
--
--   Engine di bawah adalah suara LALAI: dipakai kalau motor itu
--   tidak diisi Sound-nya.
--
--   Cara mengisi (mudah):
--     1) Di Roblox Studio buka menu "View" -> "Toolbox".
--     2) Pilih tab "Audio", cari misal: "engine loop" atau "motorcycle engine".
--     3) Klik kanan hasilnya -> "Copy Asset ID".
--     4) Tempel jadi: "rbxassetid://ANGKA" (ganti ANGKA dengan ID-nya).
--   Kalau dibiarkan kosong (""), suara tidak berbunyi tetapi game tetap jalan.
-- =========================================================
Config.Sounds = {
	Engine = "",   -- suara lalai (kalau motor tiada Sound sendiri)
	Scrape = "",   -- suara gesekan mudguard kesagat (dipakai semua motor)
}

-- =========================================================
-- DATASTORE
-- =========================================================
Config.DataStore = {
	Key         = "MotorDrag_PlayerData_v2",
	TimeBoard   = "MotorDrag_FastestTimes_v2",
	AutosaveGap = 120,
}

-- =========================================================
-- FUNGSI BANTU (dipakai server & client)
-- =========================================================
function Config.getBike(id)
	for _, b in ipairs(Config.Bikes) do
		if b.Id == id then return b end
	end
	return Config.Bikes[1]
end

function Config.getStats(bikeId, upgrades)
	local bike = Config.getBike(bikeId)
	upgrades = upgrades or {}

	local hp = upgrades.horsepower or 0
	local ts = upgrades.topspeed   or 0
	local bk = upgrades.brake      or 0

	local hpBonus
	local up = Config.Upgrades.horsepower
	if hp >= up.DragSpecLevel then
		hpBonus = up.DragSpecBonus            -- Drag Spec!
	else
		hpBonus = hp * up.PerLevel
	end
	local tsBonus = ts * Config.Upgrades.topspeed.PerLevel
	local bkBonus = bk * Config.Upgrades.brake.PerLevel

	local gears = {}
	for i, gear in ipairs(bike.Gears) do
		gears[i] = {
			Power    = gear.Power,
			MaxSpeed = gear.MaxSpeed * (1 + tsBonus),
		}
	end

	return {
		Accel  = bike.Accel * (1 + hpBonus),
		Drag   = bike.Drag * (1 - bkBonus * 0.4),   -- rem bagus = hambatan sedikit turun
		Launch = 1 + hpBonus * 0.25,                -- tenaga awal ikut naik
		Gears  = gears,
		Color  = bike.Color,
	}
end

function Config.getUpgradeCost(bikeId, partKey, currentLevel)
	local u = Config.Upgrades[partKey]
	if not u then return math.huge end
	if currentLevel >= u.MaxLevel then return math.huge end
	return math.floor(u.CostBase * (u.CostGrowth ^ currentLevel))
end

function Config.toKmh(speed)
	return math.floor(speed + 0.5)
end

return Config
