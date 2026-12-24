--[[
	ShopClient.client.lua  ->  LOCAL SCRIPT
	Letakkan di: StarterPlayer > StarterPlayerScripts > ShopClient

	Membuat UI TOKO: beli motor, pakai motor, dan upgrade
	(Horsepower / Top Speed / Brake).
	Dibuka lewat tombol SHOP di HUD.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Remotes = require(ReplicatedStorage:WaitForChild("Remotes"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))

local ShopAction = Remotes.get("ShopAction")
local ShopResult = Remotes.get("ShopResult")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local C = {
	bg     = Color3.fromRGB(18, 20, 26),
	panel  = Color3.fromRGB(34, 38, 50),
	accent = Color3.fromRGB(255, 196, 0),
	green  = Color3.fromRGB(80, 210, 110),
	blue   = Color3.fromRGB(70, 130, 220),
	red    = Color3.fromRGB(235, 70, 70),
	text   = Color3.fromRGB(240, 242, 248),
	dim    = Color3.fromRGB(150, 158, 175),
}

local function round(g, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 10)
	c.Parent = g
	return c
end

local function formatNumber(n)
	n = math.floor(tonumber(n) or 0)
	local s = tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (s:gsub("^,", ""))
end

-- =========================================================
-- KERANGKA GUI
-- =========================================================
local gui = Instance.new("ScreenGui")
gui.Name = "MotorDragShop"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5
gui.Enabled = false
gui.Parent = playerGui

-- lapisan gelap di belakang
local shade = Instance.new("TextButton")
shade.Name = "Shade"
shade.Size = UDim2.new(1, 0, 1, 0)
shade.BackgroundColor3 = Color3.new(0, 0, 0)
shade.BackgroundTransparency = 0.5
shade.Text = ""
shade.AutoButtonColor = false
shade.BorderSizePixel = 0
shade.Parent = gui

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.new(0, 600, 0, 460)
panel.Position = UDim2.new(0.5, -300, 0.5, -230)
panel.BackgroundColor3 = C.bg
panel.BorderSizePixel = 0
panel.Parent = gui
round(panel, 16)
local ps = Instance.new("UIStroke")
ps.Color = C.accent
ps.Thickness = 3
ps.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -120, 0, 50)
title.Position = UDim2.new(0, 20, 0, 8)
title.BackgroundTransparency = 1
title.Text = "TOKO MOTOR  &  UPGRADE"
title.Font = Enum.Font.GothamBold
title.TextSize = 22
title.TextColor3 = C.accent
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 44, 0, 44)
closeBtn.Position = UDim2.new(1, -56, 0, 12)
closeBtn.BackgroundColor3 = C.red
closeBtn.Text = "X"
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 22
closeBtn.TextColor3 = C.text
closeBtn.BorderSizePixel = 0
closeBtn.Parent = panel
round(closeBtn, 10)

local balanceLabel = Instance.new("TextLabel")
balanceLabel.Size = UDim2.new(0, 260, 0, 30)
balanceLabel.Position = UDim2.new(0, 20, 0, 52)
balanceLabel.BackgroundTransparency = 1
balanceLabel.Text = "RM 0"
balanceLabel.Font = Enum.Font.GothamBold
balanceLabel.TextSize = 16
balanceLabel.TextColor3 = C.green
balanceLabel.TextXAlignment = Enum.TextXAlignment.Left
balanceLabel.Parent = panel

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.Size = UDim2.new(1, -40, 1, -110)
list.Position = UDim2.new(0, 20, 0, 92)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 8
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = panel

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 10)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

-- =========================================================
-- FUNGSI BIKIN TOMBOL KECIL
-- =========================================================
local function smallButton(parent, text, color, pos, size, onClick)
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.TextColor3 = C.text
	b.AutoButtonColor = true
	b.BorderSizePixel = 0
	b.Parent = parent
	round(b, 8)
	b.MouseButton1Click:Connect(function()
		if onClick then onClick() end
	end)
	return b
end

-- =========================================================
-- BANGUN SATU KARTU MOTOR
-- =========================================================
local function buildBikeCard(bike, data, order)
	local owned = data.OwnedBikes[bike.Id] == true
	local equipped = (data.CurrentBike == bike.Id)
	local up = data.Upgrades[bike.Id] or { horsepower = 0, topspeed = 0, brake = 0 }

	local card = Instance.new("Frame")
	card.Name = bike.Id
	card.Size = UDim2.new(1, -8, 0, owned and 150 or 96)
	card.BackgroundColor3 = C.panel
	card.BorderSizePixel = 0
	card.LayoutOrder = order
	card.Parent = list
	round(card, 12)
	if equipped then
		local s = Instance.new("UIStroke")
		s.Color = C.green
		s.Thickness = 2
		s.Parent = card
	end

	-- nama & tier
	local nameL = Instance.new("TextLabel")
	nameL.Size = UDim2.new(1, -220, 0, 30)
	nameL.Position = UDim2.new(0, 14, 0, 10)
	nameL.BackgroundTransparency = 1
	nameL.Text = bike.Name .. "  (" .. bike.Tier .. ")"
	nameL.Font = Enum.Font.GothamBold
	nameL.TextSize = 18
	nameL.TextColor3 = C.text
	nameL.TextXAlignment = Enum.TextXAlignment.Left
	nameL.Parent = card

	-- info top speed
	local topSpeed = bike.Gears[#bike.Gears].MaxSpeed
	local subL = Instance.new("TextLabel")
	subL.Size = UDim2.new(1, -220, 0, 20)
	subL.Position = UDim2.new(0, 14, 0, 38)
	subL.BackgroundTransparency = 1
	subL.Text = "Top speed ~" .. math.floor(topSpeed) .. " KPH  •  Akselerasi " .. bike.Accel
	subL.Font = Enum.Font.Gotham
	subL.TextSize = 13
	subL.TextColor3 = C.dim
	subL.TextXAlignment = Enum.TextXAlignment.Left
	subL.Parent = card

	-- aksi beli / pakai
	if not owned then
		local canBuy = data.Money >= bike.Price
		smallButton(card, "BELI  RM " .. formatNumber(bike.Price),
			canBuy and C.green or C.red,
			UDim2.new(1, -200, 0, 22), UDim2.new(0, 186, 0, 46), function()
				ShopAction:FireServer({ Action = "buy", BikeId = bike.Id })
			end)
	elseif equipped then
		local tag = Instance.new("TextLabel")
		tag.Size = UDim2.new(0, 186, 0, 46)
		tag.Position = UDim2.new(1, -200, 0, 22)
		tag.BackgroundColor3 = C.green
		tag.Text = "SEDANG DIPAKAI"
		tag.Font = Enum.Font.GothamBold
		tag.TextSize = 14
		tag.TextColor3 = C.text
		tag.BorderSizePixel = 0
		tag.Parent = card
		round(tag, 8)
	else
		smallButton(card, "PAKAI", C.blue,
			UDim2.new(1, -200, 0, 22), UDim2.new(0, 186, 0, 46), function()
				ShopAction:FireServer({ Action = "equip", BikeId = bike.Id })
			end)
	end

	-- upgrade (hanya kalau sudah punya)
	if owned then
		local x = 14
		for _, partKey in ipairs({ "horsepower", "topspeed", "brake" }) do
			local u = Config.Upgrades[partKey]
			local lvl = up[partKey] or 0
			local maxed = lvl >= u.MaxLevel
			local cost = Config.getUpgradeCost(bike.Id, partKey, lvl)

			local label
			if maxed then
				label = u.Name .. " Lv" .. lvl .. " (MAX)"
			else
				label = u.Name .. " Lv" .. lvl .. "  RM " .. formatNumber(cost)
			end

			local canUp = (not maxed) and data.Money >= cost
			local color = maxed and C.dim or (canUp and C.accent or C.red)
			local key = partKey
			smallButton(card, label, color, UDim2.new(0, x, 0, 96), UDim2.new(0, 172, 0, 42), function()
				if maxed then return end
				ShopAction:FireServer({ Action = "upgrade", BikeId = bike.Id, PartKey = key })
			end)
			x += 176
		end
	end

	return card
end

-- =========================================================
-- GAMBAR ULANG DAFTAR
-- =========================================================
local function refresh()
	local data = ClientState.data
	if not data then return end
	balanceLabel.Text = "Uang kamu:  RM " .. formatNumber(data.Money)

	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end

	for i, bike in ipairs(Config.Bikes) do
		buildBikeCard(bike, data, i)
	end
end

-- tanda tangan data -> kalau berubah, gambar ulang
local function signature(data)
	if not data then return "none" end
	local parts = { tostring(data.Money), tostring(data.CurrentBike) }
	for _, bike in ipairs(Config.Bikes) do
		local up = data.Upgrades[bike.Id] or {}
		table.insert(parts, bike.Id .. "=" .. tostring(data.OwnedBikes[bike.Id])
			.. ":" .. tostring(up.horsepower or 0)
			.. "-" .. tostring(up.topspeed or 0)
			.. "-" .. tostring(up.brake or 0))
	end
	return table.concat(parts, "|")
end

local lastSig = ""

RunService.RenderStepped:Connect(function()
	if not gui.Enabled then return end
	local sig = signature(ClientState.data)
	if sig ~= lastSig then
		lastSig = sig
		refresh()
	end
end)

-- =========================================================
-- BUKA / TUTUP
-- =========================================================
local function setOpen(open)
	gui.Enabled = open
	if open then
		lastSig = ""
	end
end

closeBtn.MouseButton1Click:Connect(function() setOpen(false) end)
shade.MouseButton1Click:Connect(function() setOpen(false) end)

local openToken = false
ClientState.openShop.Event:Connect(function()
	openToken = not openToken
	setOpen(openToken)
end)

-- pesan dari server -> tampilkan toast
ShopResult.OnClientEvent:Connect(function(result)
	if ClientState.toastEvent then
		ClientState.toastEvent:Fire(result.message or "")
	end
end)
