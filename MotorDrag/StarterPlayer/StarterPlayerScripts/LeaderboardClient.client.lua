--[[
	LeaderboardClient.client.lua  ->  LOCAL SCRIPT
	Letakkan di: StarterPlayer > StarterPlayerScripts > LeaderboardClient

	Membuat UI PAPAN PERINGKAT: 10 waktu balapan tercepat.
	Dibuka lewat tombol RANK di HUD.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Remotes"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))

local LeaderboardData = Remotes.get("LeaderboardData")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local C = {
	bg     = Color3.fromRGB(18, 20, 26),
	panel  = Color3.fromRGB(34, 38, 50),
	accent = Color3.fromRGB(255, 196, 0),
	green  = Color3.fromRGB(80, 210, 110),
	text   = Color3.fromRGB(240, 242, 248),
	dim    = Color3.fromRGB(150, 158, 175),
}

local function round(g, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 10)
	c.Parent = g
	return c
end

-- =========================================================
-- KERANGKA GUI
-- =========================================================
local gui = Instance.new("ScreenGui")
gui.Name = "MotorDragLeaderboard"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 6
gui.Enabled = false
gui.Parent = playerGui

local shade = Instance.new("TextButton")
shade.Size = UDim2.new(1, 0, 1, 0)
shade.BackgroundColor3 = Color3.new(0, 0, 0)
shade.BackgroundTransparency = 0.5
shade.Text = ""
shade.AutoButtonColor = false
shade.BorderSizePixel = 0
shade.Parent = gui

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 460, 0, 460)
panel.Position = UDim2.new(0.5, -230, 0.5, -230)
panel.BackgroundColor3 = C.bg
panel.BorderSizePixel = 0
panel.Parent = gui
round(panel, 16)
local ps = Instance.new("UIStroke")
ps.Color = C.accent
ps.Thickness = 3
ps.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -70, 0, 50)
title.Position = UDim2.new(0, 20, 0, 8)
title.BackgroundTransparency = 1
title.Text = "PAPAN PERINGKAT  (TOP 10)"
title.Font = Enum.Font.GothamBold
title.TextSize = 20
title.TextColor3 = C.accent
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 44, 0, 44)
closeBtn.Position = UDim2.new(1, -56, 0, 12)
closeBtn.BackgroundColor3 = Color3.fromRGB(235, 70, 70)
closeBtn.Text = "X"
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 22
closeBtn.TextColor3 = C.text
closeBtn.BorderSizePixel = 0
closeBtn.Parent = panel
round(closeBtn, 10)

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -40, 1, -80)
list.Position = UDim2.new(0, 20, 0, 66)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 8
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = panel

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

-- =========================================================
-- ISI DAFTAR
-- =========================================================
local function showLoading()
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 0, 60)
	l.BackgroundTransparency = 1
	l.Text = "Memuat data..."
	l.Font = Enum.Font.Gotham
	l.TextSize = 16
	l.TextColor3 = C.dim
	l.Parent = list
end

local function showList(entries)
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end
	end

	if not entries or #entries == 0 then
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, 0, 0, 60)
		l.BackgroundTransparency = 1
		l.Text = "Belum ada catatan waktu. Jadilah yang pertama!"
		l.Font = Enum.Font.Gotham
		l.TextSize = 15
		l.TextColor3 = C.dim
		l.Parent = list
		return
	end

	for _, e in ipairs(entries) do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -8, 0, 42)
		row.BackgroundColor3 = C.panel
		row.BorderSizePixel = 0
		row.LayoutOrder = e.Rank
		row.Parent = list
		round(row, 8)

		local rankL = Instance.new("TextLabel")
		rankL.Size = UDim2.new(0, 50, 1, 0)
		rankL.Position = UDim2.new(0, 8, 0, 0)
		rankL.BackgroundTransparency = 1
		rankL.Text = "#" .. e.Rank
		rankL.Font = Enum.Font.GothamBold
		rankL.TextSize = 18
		rankL.TextColor3 = (e.Rank <= 3) and C.accent or C.dim
		rankL.Parent = row

		local nameL = Instance.new("TextLabel")
		nameL.Size = UDim2.new(1, -220, 1, 0)
		nameL.Position = UDim2.new(0, 66, 0, 0)
		nameL.BackgroundTransparency = 1
		nameL.Text = e.Name or "Pemain"
		nameL.Font = Enum.Font.Gotham
		nameL.TextSize = 16
		nameL.TextColor3 = C.text
		nameL.TextXAlignment = Enum.TextXAlignment.Left
		nameL.Parent = row

		local timeL = Instance.new("TextLabel")
		timeL.Size = UDim2.new(0, 140, 1, 0)
		timeL.Position = UDim2.new(1, -150, 0, 0)
		timeL.BackgroundTransparency = 1
		timeL.Text = string.format("%.2f detik", e.Time or 0)
		timeL.Font = Enum.Font.GothamBold
		timeL.TextSize = 16
		timeL.TextColor3 = C.green
		timeL.TextXAlignment = Enum.TextXAlignment.Right
		timeL.Parent = row
	end
end

LeaderboardData.OnClientEvent:Connect(function(entries)
	showList(entries)
end)

-- =========================================================
-- BUKA / TUTUP
-- =========================================================
local isOpen = false
local function setOpen(open)
	isOpen = open
	gui.Enabled = open
	if open then
		showLoading()
		LeaderboardData:FireServer()   -- minta data terbaru
	end
end

closeBtn.MouseButton1Click:Connect(function() setOpen(false) end)
shade.MouseButton1Click:Connect(function() setOpen(false) end)

ClientState.openBoard.Event:Connect(function()
	setOpen(not isOpen)
end)
