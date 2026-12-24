--[[
	BikeRenderer.lua  ->  MODULE SCRIPT
	Letakkan di: StarterPlayer > StarterPlayerScripts > BikeRenderer

	Membuat model moped 3D dari Part (jadi tidak perlu bikin model manual!).
	Model hadap ke arah -Z. Ada pengendara, roda, mudguard, lampu, knalpot.
	Percikan api untuk efek "mudguard kesagat" juga disiapkan di sini.
]]

local BikeRenderer = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))

-- ==== Fungsi bantu bikin Part ====
local function makePart(name, size, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color or Color3.fromRGB(200, 200, 200)
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	return p
end

local function makeCylinder(name, width, diameter, color, material)
	local p = makePart(name, Vector3.new(width, diameter, diameter), color, material or Enum.Material.SmoothPlastic)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- Bikin satu motor
--   color   = warna bodi
--   soundId = SoundId enjin khas motor ini (kalau kosong, guna suara lalai Config.Sounds.Engine)
function BikeRenderer.create(color, soundId)
	color = color or Color3.fromRGB(80, 170, 90)

	local model = Instance.new("Model")
	model.Name = "Bike"

	-- Root = titik pusat di permukaan tanah (dipakai buat PivotTo)
	local root = makePart("Root", Vector3.new(2, 0.2, 4), color)
	root.Transparency = 1
	root.Parent = model
	model.PrimaryPart = root

	local wheels = {}

	local function add(p, cf)
		p.CFrame = cf
		p.Parent = model
		return p
	end

	-- ==== RODA ====
	local rearWheel = makeCylinder("RearWheel", 0.7, 2.8, Color3.fromRGB(30, 30, 30))
	add(rearWheel, CFrame.new(0, 1.4, 2.4))
	table.insert(wheels, { part = rearWheel, offset = CFrame.new(0, 1.4, 2.4) })

	local frontWheel = makeCylinder("FrontWheel", 0.6, 2.6, Color3.fromRGB(30, 30, 30))
	add(frontWheel, CFrame.new(0, 1.4, -2.8))
	table.insert(wheels, { part = frontWheel, offset = CFrame.new(0, 1.4, -2.8) })

	-- ==== BODI ====
	add(makePart("Chassis", Vector3.new(0.8, 1.0, 3.4), color), CFrame.new(0, 2.1, 0.0))
	add(makePart("Engine", Vector3.new(0.9, 0.9, 1.2), Color3.fromRGB(60, 60, 65), Enum.Material.Metal), CFrame.new(0, 1.5, 0.8))
	add(makePart("Tank", Vector3.new(1.0, 0.9, 1.5), color), CFrame.new(0, 2.9, 0.1))
	add(makePart("Seat", Vector3.new(1.0, 0.4, 1.6), Color3.fromRGB(25, 25, 25)), CFrame.new(0, 2.8, 1.6))
	add(makePart("Tail", Vector3.new(0.9, 0.7, 1.2), color), CFrame.new(0, 2.6, 2.6))

	-- ==== MUDGUARD (belakang = bagian yang KESAGAT) ====
	local rearMud = makePart("RearMudguard", Vector3.new(0.9, 0.2, 1.9), color)
	rearMud.Material = Enum.Material.Metal
	add(rearMud, CFrame.new(0, 2.0, 3.1))

	local frontMud = makePart("FrontMudguard", Vector3.new(0.8, 0.2, 1.3), color)
	frontMud.Material = Enum.Material.Metal
	add(frontMud, CFrame.new(0, 2.2, -3.0))

	-- ==== SETIR & FORK ====
	add(makePart("Fork", Vector3.new(0.35, 1.5, 0.35), Color3.fromRGB(70, 70, 75), Enum.Material.Metal), CFrame.new(0, 2.1, -2.7))
	add(makePart("Stem", Vector3.new(0.3, 1.3, 0.3), Color3.fromRGB(70, 70, 75), Enum.Material.Metal), CFrame.new(0, 3.2, -1.7))
	add(makePart("Handlebar", Vector3.new(2.0, 0.22, 0.22), Color3.fromRGB(40, 40, 40), Enum.Material.Metal), CFrame.new(0, 3.85, -1.8))
	add(makePart("GripL", Vector3.new(0.45, 0.3, 0.3), Color3.fromRGB(20, 20, 20)), CFrame.new(-0.95, 3.85, -1.85))
	add(makePart("GripR", Vector3.new(0.45, 0.3, 0.3), Color3.fromRGB(20, 20, 20)), CFrame.new(0.95, 3.85, -1.85))

	-- ==== LAMPU ====
	local head = makePart("Headlight", Vector3.new(0.5, 0.5, 0.4), Color3.fromRGB(255, 245, 180), Enum.Material.Neon)
	add(head, CFrame.new(0, 3.5, -2.5))
	local tailLight = makePart("Taillight", Vector3.new(0.5, 0.3, 0.2), Color3.fromRGB(255, 60, 60), Enum.Material.Neon)
	add(tailLight, CFrame.new(0, 2.6, 3.2))

	-- ==== KNALPOT ====
	add(makePart("Exhaust", Vector3.new(0.25, 0.25, 1.7), Color3.fromRGB(120, 120, 125), Enum.Material.Metal), CFrame.new(0.6, 1.5, 1.6))

	-- ==== PENGENDARA ====
	local riderColor = Color3.fromRGB(40, 45, 60)
	add(makePart("Torso", Vector3.new(1.0, 1.2, 0.6), riderColor), CFrame.new(0, 3.75, 1.15))
	add(makePart("Helmet", Vector3.new(1.0, 1.0, 1.0), Color3.fromRGB(210, 60, 60)), CFrame.new(0, 4.75, 0.95))

	-- lengan: dari bahu ke setir
	local function limb(a, b, thickness, col)
		local mid = (a + b) / 2
		local len = (b - a).Magnitude
		local p = makePart("Limb", Vector3.new(thickness, thickness, len), col)
		p.CFrame = CFrame.lookAt(mid, b)
		p.Parent = model
	end
	limb(Vector3.new(0.5, 4.05, 1.15), Vector3.new(0.95, 3.9, -1.8), 0.28, riderColor)
	limb(Vector3.new(-0.5, 4.05, 1.15), Vector3.new(-0.95, 3.9, -1.8), 0.28, riderColor)
	-- kaki
	limb(Vector3.new(0.4, 3.0, 1.6), Vector3.new(0.4, 1.4, 0.5), 0.3, riderColor)
	limb(Vector3.new(-0.4, 3.0, 1.6), Vector3.new(-0.4, 1.4, 0.5), 0.3, riderColor)

	-- ==== PERCIKAN API (efek mudguard kesagat) ====
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Sparks"
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120), Color3.fromRGB(255, 90, 0))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparks.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	sparks.Lifetime = NumberRange.new(0.15, 0.4)
	sparks.Speed = NumberRange.new(8, 16)
	sparks.SpreadAngle = Vector2.new(40, 40)
	sparks.Rate = 0
	sparks.Parent = rearMud

	-- ==== SUARA MESIN & SUARA SAGAT ====
	local engine = Instance.new("Sound")
	engine.Name = "Engine"
	-- dahulukan suara khas motor; kalau kosong baru guna suara lalai
	engine.SoundId = (soundId ~= "" and soundId) or Config.Sounds.Engine
	engine.Looped = true
	engine.Volume = 0.6
	engine.Parent = model

	local scrape = Instance.new("Sound")
	scrape.Name = "Scrape"
	scrape.SoundId = Config.Sounds.Scrape   -- diisi di Config.lua
	scrape.Looped = true
	scrape.Volume = 0.5
	scrape.Parent = rearMud

	return {
		model      = model,
		root       = root,
		wheels     = wheels,
		rearMud    = rearMud,
		sparks     = sparks,
		engine     = engine,
		scrape     = scrape,
		baseColor  = color,
	}
end

-- Update posisi & putaran roda
function BikeRenderer.update(bike, baseCFrame, spinAngle)
	bike.root.CFrame = baseCFrame
	for _, w in ipairs(bike.wheels) do
		w.part.CFrame = baseCFrame * w.offset * CFrame.Angles(spinAngle, 0, 0)
	end
end

-- Nyalakan / matikan efek sagat (percikan + warna gosong di mudguard)
function BikeRenderer.setScrape(bike, on)
	if on then
		bike.sparks.Rate = 70
		bike.rearMud.Color = Color3.fromRGB(255, 140, 40)
		if bike.scrape.SoundId ~= "" and not bike.scrape.IsPlaying then
			bike.scrape:Play()
		end
	else
		bike.sparks.Rate = 0
		bike.rearMud.Color = bike.baseColor
		if bike.scrape.IsPlaying then
			bike.scrape:Stop()
		end
	end
end

return BikeRenderer
