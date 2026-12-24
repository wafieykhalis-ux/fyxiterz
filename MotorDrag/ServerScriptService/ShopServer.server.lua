--[[
	ShopServer.server.lua  ->  SCRIPT (server)
	Letakkan di: ServerScriptService > ShopServer

	Mengurus jual-beli motor dan upgrade.
	Semua harga & validasi dilakukan di server supaya tidak bisa dicurangi.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Remotes = require(ReplicatedStorage:WaitForChild("Remotes"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local ShopAction = Remotes.get("ShopAction")
local ShopResult = Remotes.get("ShopResult")

local function reply(player, ok, message)
	ShopResult:FireClient(player, { ok = ok, message = message })
	PlayerData.push(player)
end

ShopAction.OnServerEvent:Connect(function(player, payload)
	if type(payload) ~= "table" then return end

	local data = PlayerData.get(player)
	if not data then return end

	local action = payload.Action
	local bikeId = payload.BikeId
	local bike = Config.getBike(bikeId)

	-- ============ BELI MOTOR ============
	if action == "buy" then
		if data.OwnedBikes[bikeId] then
			return reply(player, false, "Kamu sudah punya motor ini.")
		end
		if data.Money < bike.Price then
			return reply(player, false, "Uang kamu belum cukup.")
		end
		data.Money -= bike.Price
		data.OwnedBikes[bikeId] = true
		data.Upgrades[bikeId] = data.Upgrades[bikeId] or { horsepower = 0, topspeed = 0, brake = 0 }
		return reply(player, true, "Berhasil membeli " .. bike.Name .. "!")

	-- ============ PAKAI MOTOR ============
	elseif action == "equip" then
		if not data.OwnedBikes[bikeId] then
			return reply(player, false, "Kamu belum memiliki motor ini.")
		end
		data.CurrentBike = bikeId
		return reply(player, true, "Sekarang memakai " .. bike.Name .. ".")

	-- ============ UPGRADE ============
	elseif action == "upgrade" then
		local partKey = payload.PartKey
		local up = Config.Upgrades[partKey]
		if not up then
			return reply(player, false, "Upgrade tidak dikenal.")
		end
		if not data.OwnedBikes[bikeId] then
			return reply(player, false, "Kamu belum memiliki motor ini.")
		end

		data.Upgrades[bikeId] = data.Upgrades[bikeId] or { horsepower = 0, topspeed = 0, brake = 0 }
		local level = data.Upgrades[bikeId][partKey] or 0

		if level >= up.MaxLevel then
			return reply(player, false, up.Name .. " sudah level maksimal.")
		end

		local cost = Config.getUpgradeCost(bikeId, partKey, level)
		if data.Money < cost then
			return reply(player, false, "Uang kamu belum cukup untuk upgrade ini.")
		end

		data.Money -= cost
		data.Upgrades[bikeId][partKey] = level + 1
		return reply(player, true, up.Name .. " naik ke level " .. (level + 1) .. "!")
	end
end)
