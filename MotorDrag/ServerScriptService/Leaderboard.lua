--[[
	Leaderboard.lua  ->  MODULE SCRIPT
	Letakkan di: ServerScriptService > Leaderboard

	Menyimpan waktu balapan tercepat ke DataStore dan mengambil daftar TOP 10.
	Waktu disimpan dalam "centi-detik" (waktu detik x100) supaya bisa diurutkan
	sebagai bilangan bulat.
]]

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local Leaderboard = {}

local ordered = DataStoreService:GetOrderedDataStore(Config.DataStore.TimeBoard)
local names = DataStoreService:GetDataStore(Config.DataStore.TimeBoard .. "_Names")

-- Simpan waktu terbaik pemain (hanya kalau lebih cepat dari yang tersimpan)
function Leaderboard.submit(player, time)
	local encoded = math.floor(time * 100)

	pcall(function()
		local current = ordered:GetAsync(tostring(player.UserId))
		if current == nil or encoded < current then
			ordered:SetAsync(tostring(player.UserId), encoded)
			names:SetAsync(tostring(player.UserId), player.DisplayName)
		end
	end)
end

-- Ambil daftar TOP N (default 10). Hasil: { {Name=..., Time=...}, ... }
function Leaderboard.getTop(count)
	count = count or 10
	local list = {}

	local ok, pages = pcall(function()
		return ordered:GetSortedAsync(true, count)   -- true = urut dari terkecil (tercepat)
	end)
	if not ok or not pages then
		return list
	end

	local ok2, entries = pcall(function()
		return pages:GetCurrentPage()
	end)
	if not ok2 or not entries then
		return list
	end

	for rank, entry in ipairs(entries) do
		local userId = entry.key
		local time = entry.value / 100
		local name = "Pemain"
		pcall(function()
			name = names:GetAsync(userId) or "Pemain"
		end)
		table.insert(list, { Rank = rank, Name = name, Time = time })
	end

	return list
end

return Leaderboard
