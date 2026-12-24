--[[
	PlayerData.lua  ->  MODULE SCRIPT
	Letakkan di: ServerScriptService > PlayerData

	Menyimpan data tiap pemain: uang, motor yang dimiliki, motor yang dipakai,
	level upgrade, waktu terbaik, jumlah balapan, jumlah kemenangan.

	Catatan: kalau DataStore Service belum aktif (Studio), game tetap jalan
	tapi data hanya tersimpan selama server hidup (tidak permanen).
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Remotes = require(ReplicatedStorage:WaitForChild("Remotes"))

local DataUpdate = Remotes.get("DataUpdate")
local RequestData = Remotes.get("RequestData")

local PlayerData = {}

local store = DataStoreService:GetDataStore(Config.DataStore.Key)
local cache = {}

-- Data awal untuk pemain baru
local function default()
	return {
		Money       = 3000,                                  -- modal awal (bisa beli Wave 100s)
		OwnedBikes  = { wave100s = true },                   -- Wave 100s gratis (starter)
		CurrentBike = "wave100s",
		Upgrades    = { wave100s = { horsepower = 0, topspeed = 0, brake = 0 } },
		BestTime    = nil,                                   -- waktu tercepat (detik)
		Races       = 0,
		Wins        = 0,
	}
end

-- Ambil data pemain dari DataStore (kalau gagal, pakai data default)
function PlayerData.load(player)
	local data
	local ok, result = pcall(function()
		return store:GetAsync("u_" .. player.UserId)
	end)
	if ok and type(result) == "table" then
		data = result
		-- pastikan semua field penting ada (kalau update versi game)
		local d = default()
		for k, v in pairs(data) do d[k] = v end
		data = d
	else
		data = default()
	end
	cache[player] = data
	return data
end

function PlayerData.get(player)
	return cache[player]
end

-- Kirim data ke client
function PlayerData.push(player)
	local data = cache[player]
	if data then
		DataUpdate:FireClient(player, data)
	end
end

function PlayerData.save(player)
	local data = cache[player]
	if not data then return end
	local ok, err = pcall(function()
		store:SetAsync("u_" .. player.UserId, data)
	end)
	if not ok then
		warn("[PlayerData] Gagal menyimpan data " .. player.Name .. ": " .. tostring(err))
	end
end

-- Tambah / kurangi uang (aman, tidak bisa minus)
function PlayerData.addMoney(player, amount)
	local data = cache[player]
	if not data then return end
	data.Money = math.max(0, data.Money + amount)
end

function PlayerData.release(player)
	cache[player] = nil
end

-- ===== Otomatis: load saat join, save saat keluar =====
Players.PlayerAdded:Connect(function(player)
	PlayerData.load(player)
	PlayerData.push(player)
end)

-- Client boleh minta datanya kapan saja (mis. saat game baru dibuka)
RequestData.OnServerEvent:Connect(function(player)
	if not cache[player] then
		PlayerData.load(player)
	end
	PlayerData.push(player)
end)

Players.PlayerRemoving:Connect(function(player)
	PlayerData.save(player)
	PlayerData.release(player)
end)

-- Simpan otomatis tiap beberapa menit
task.spawn(function()
	while true do
		task.wait(Config.DataStore.AutosaveGap)
		for _, player in ipairs(Players:GetPlayers()) do
			PlayerData.save(player)
		end
	end
end)

-- Simpan semua data saat server dimatikan
game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		PlayerData.save(player)
	end
	task.wait(2)
end)

return PlayerData
