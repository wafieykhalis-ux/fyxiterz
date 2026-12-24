--[[
	ClientState.lua  ->  MODULE SCRIPT
	Letakkan di: StarterPlayer > StarterPlayerScripts > ClientState

	Wadah data bersama di sisi client. Dipakai supaya script balapan dan
	script-UI (HUD, Toko, Peringkat) bisa saling bicara tanpa saling require.

	PENTING:
	 - Semua script UI me-require file ini. Karena ModuleScript di-cache,
	   mereka semua mendapat TABEL YANG SAMA, jadi perubahan di sini
	   langsung terlihat oleh yang lain.
]]

local ClientState = {
	-- ==== input mentah (diisi tombol UI / keyboard, dibaca RaceClient) ====
	throttle  = false,    -- gas ditahan?
	wheelie   = false,    -- tombol wheelie ditahan?
	shiftUp   = false,    -- minta naik gigi (sekali tekan)
	shiftDown = false,    -- minta turun gigi (sekali tekan)
	rev       = false,    -- tombol REM (rev) ditahan -> motor bising
	superman  = false,    -- tombol SUPERMAN/FLY ditahan -> baring + laju sikit

	-- ==== deteksi peranti (diisi RaceClient) ====
	isMobile  = false,    -- true = HP/tablet (tombol layar), false = PC/laptop (tombol keyboard)

	-- ==== status balapan (diisi server, dibaca UI) ====
	phase     = "idle",   -- "idle" | "countdown" | "racing" | "busy"
	countdown = 0,
	racers    = {},       -- status semua pembalap dari server
	myUserId  = 0,

	-- ==== data pemain (uang, motor, upgrade) ====
	data      = nil,

	-- ==== angka motor sendiri (diisi RaceClient tiap frame) ====
	selfSpeed     = 0,
	selfGear      = 1,
	selfGearCount = 1,
	selfRpm       = 0,

	-- ==== hasil balapan terakhir ====
	lastResult = nil,
}

--[[
	EVENT ANTAR-SCRIPT (BindableEvent)
	Script A memanggil :Fire(...), script B memanggil :Event:Connect(...).
]]
ClientState.toastEvent  = Instance.new("BindableEvent")  -- :Fire("pesan")  -> tampilkan popup kecil
ClientState.resultEvent = Instance.new("BindableEvent")  -- :Fire(result)   -> tampilkan panel hasil
ClientState.openShop    = Instance.new("BindableEvent")   -- :Fire()        -> buka/tutup toko
ClientState.openBoard   = Instance.new("BindableEvent")   -- :Fire()        -> buka/tutup papan peringkat

-- Tombol yang dipasang oleh script lain (dipanggil oleh UI).
-- Contoh: ClientState.buttons.startRace = function() ... end
ClientState.buttons = {}

return ClientState
