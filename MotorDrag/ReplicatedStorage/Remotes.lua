--[[
	Remotes.lua  ->  MODULE SCRIPT
	Letakkan di: ReplicatedStorage > Remotes

	File ini membuat semua RemoteEvent yang dipakai client <-> server.
	Server yang membuatnya, client tinggal menunggu (WaitForChild).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

local FOLDER_NAME = "Remotes"
local NAMES = {
	"StartRace",        -- client -> server : minta mulai balapan
	"Input",            -- client -> server : gas / ganti gigi
	"RaceState",        -- server -> client : posisi & kecepatan semua pembalap
	"RaceResult",       -- server -> client : hasil balapan (waktu & hadiah)
	"RequestData",      -- client -> server : minta data pemain (uang, motor, dll)
	"DataUpdate",       -- server -> client : kirim data pemain
	"ShopAction",       -- client -> server : beli / pakai / upgrade
	"ShopResult",       -- server -> client : jawaban toko (berhasil / gagal + alasan)
	"LeaderboardData",  -- server -> client : daftar waktu tercepat
}

local function getFolder()
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if not folder and RunService:IsServer() then
		folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end
	return folder
end

-- Server membuat semua RemoteEvent saat game mulai
if RunService:IsServer() then
	local folder = getFolder()
	for _, name in ipairs(NAMES) do
		if not folder:FindFirstChild(name) then
			local ev = Instance.new("RemoteEvent")
			ev.Name = name
			ev.Parent = folder
		end
	end
end

-- Ambil sebuah RemoteEvent (aman dipanggil kapan saja)
function Remotes.get(name)
	if RunService:IsServer() then
		local folder = getFolder()
		return folder:FindFirstChild(name) or folder:WaitForChild(name)
	end
	return ReplicatedStorage:WaitForChild(FOLDER_NAME):WaitForChild(name)
end

return Remotes
