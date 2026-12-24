--[[
	LeaderboardServer.server.lua  ->  SCRIPT (server)
	Letakkan di: ServerScriptService > LeaderboardServer

	Menjawab permintaan client: "kirim daftar waktu tercepat".
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Remotes"))
local Leaderboard = require(script.Parent:WaitForChild("Leaderboard"))

local LeaderboardData = Remotes.get("LeaderboardData")

LeaderboardData.OnServerEvent:Connect(function(player)
	local top = Leaderboard.getTop(10)
	LeaderboardData:FireClient(player, top)
end)
