# PANDUAN PASANG — Motor Drag (Roblox)

Game balap motor drag yang meniru gaya **Moped Drag**: mata uang **RM**, motor Wave/115ZR/KRR/NSR,
ganti gigi, wheelie, efek **mudguard kesagat aspal**, pendapatan RM otomatis di atas 80 KPH,
toko upgrade, dan papan peringkat waktu tercepat.

> Kamu hanya perlu **copy-paste kode** ke Roblox Studio. Tidak ada model yang perlu dibeli.

---

## 1. Apa saja yang sudah jadi

| Sistem | Keterangan |
|---|---|
| Fisika motor | Ganti gigi + perfect shift + redline |
| Wheelie | Angkat depan (tombol T / tombol layar) |
| Efek sagat mudguard | Saat wheelie nungging, mudguard belakang nyala api + berubah warna + suara gesekan |
| **Rev (rem bising)** | Tahan tombol REM (HP) / **R** (PC) → motor berbunyi bising (nada naik-turun + kuat). Semua pemain bisa rev. |
| **Superman / Fly** | Tahan tombol SUPERMAN (HP) / **F** (PC) → motor baring dongak & "terbang", laju +5% dan tarikan +8% |
| **Main ikut peranti** | HP/tablet = tombol di layar; PC/laptop = tombol keyboard (deteksi otomatis) |
| Pendapatan RM | Otomatis masuk saat kecepatan > 80 KPH |
| Toko | Beli motor, pakai motor, upgrade (Horsepower / Top Speed / Brake) |
| Upgrade Drag Spec | Horsepower level 6 = +75% akselerasi |
| Papan peringkat | 10 waktu tercepat (DataStore) |
| HUD | Speedometer, gigi, bar RPM, countdown, tombol HP |
| Peta & suasana | Aspal, start/finish, dinding, pokok, rumput, papan tanda, langit petang, kabus, awan (cinematic) |
| Lampu start | "Christmas tree" merah→hijau yang menyala ikut countdown |
| Kamera cinematic | FOV naik + kabur halus bila laju (kesan HD) |

---

## 2. Cara pasang di Roblox Studio (langkah demi langkah)

### Langkah 0 — Siapkan tempat
1. Buka **Roblox Studio** → **New** → pilih template **Baseplate**.
2. Perhatikan panel **Explorer** (kalau tidak ada: menu **View → Explorer**).

### Langkah 1 — Buat isi ReplicatedStorage
1. Di Explorer, klik kanan **ReplicatedStorage** → **Insert Object → ModuleScript**. Ulangi sampai ada **2** ModuleScript.
2. Ganti nama & isi keduanya (klik objek → ubah nama di kolom Properties, isi kode di editor bawah):

| Nama objek | Jenis objek | Isi dari file |
|---|---|---|
| `Config` | **ModuleScript** | `ReplicatedStorage/Config.lua` |
| `Remotes` | **ModuleScript** | `ReplicatedStorage/Remotes.lua` |

> Cara isi: buka file .lua di sini → **copy semua isi** → **paste** menimpa tulisan `-- Paste your code here` di Studio.

### Langkah 2 — Buat isi ServerScriptService
Klik kanan **ServerScriptService** → Insert Object. Buat objek-objek berikut:

| Nama objek | Jenis objek | Isi dari file |
|---|---|---|
| `Config` | ❌ jangan — sudah ada di langkah 1 | — |
| `PlayerData` | **ModuleScript** | `ServerScriptService/PlayerData.lua` |
| `Leaderboard` | **ModuleScript** | `ServerScriptService/Leaderboard.lua` |
| `RaceServer` | **Script** | `ServerScriptService/RaceServer.server.lua` |
| `ShopServer` | **Script** | `ServerScriptService/ShopServer.server.lua` |
| `LeaderboardServer` | **Script** | `ServerScriptService/LeaderboardServer.server.lua` |
| `TrackBuilder` | **Script** | `ServerScriptService/TrackBuilder.server.lua` |

> **Script biasa** = tipe `Script`. **LocalScript** = tipe `LocalScript`. **ModuleScript** = tipe `ModuleScript`.
> Nama file `.server.lua` artinya taruh sebagai **Script**. Nama `.client.lua` artinya **LocalScript**.

### Langkah 3 — Buat isi StarterPlayerScripts
Di Explorer: buka **StarterPlayer → StarterPlayerScripts**.
Klik kanan → Insert Object, buat:

| Nama objek | Jenis objek | Isi dari file |
|---|---|---|
| `ClientState` | **ModuleScript** | `StarterPlayer/StarterPlayerScripts/ClientState.lua` |
| `BikeRenderer` | **ModuleScript** | `StarterPlayer/StarterPlayerScripts/BikeRenderer.lua` |
| `RaceClient` | **LocalScript** | `StarterPlayer/StarterPlayerScripts/RaceClient.client.lua` |
| `HudClient` | **LocalScript** | `StarterPlayer/StarterPlayerScripts/HudClient.client.lua` |
| `ShopClient` | **LocalScript** | `StarterPlayer/StarterPlayerScripts/ShopClient.client.lua` |
| `LeaderboardClient` | **LocalScript** | `StarterPlayer/StarterPlayerScripts/LeaderboardClient.client.lua` |

### Struktur akhir (pastikan sama persis)

```
ReplicatedStorage
├── Config            (ModuleScript)
└── Remotes           (ModuleScript)

ServerScriptService
├── PlayerData        (ModuleScript)
├── Leaderboard       (ModuleScript)
├── RaceServer        (Script)
├── ShopServer        (Script)
├── LeaderboardServer (Script)
└── TrackBuilder      (Script)

StarterPlayer
└── StarterPlayerScripts
    ├── ClientState        (ModuleScript)
    ├── BikeRenderer       (ModuleScript)
    ├── RaceClient         (LocalScript)
    ├── HudClient          (LocalScript)
    ├── ShopClient         (LocalScript)
    └── LeaderboardClient  (LocalScript)
```

---

## 3. Cara test (langsung di dalam Studio)

1. Tekan **F5** (atau tombol ▶ Play).
2. Kamu akan muncul di lintasan. Di layar muncul tombol **RACE**.
3. Tekan **RACE** → hitung mundur **3-2-1-GO**.

### Kontrol

**Komputer / Laptop (PC):**
- **Space** atau **W** = gas (tahan)
- **E** = naik gigi, **Q** = turun gigi
- **T** = wheelie (tahan)
- **R** = REM / rev supaya motor bising (tahan)
- **F** = SUPERMAN / fly (tahan)

**HP / Tablet:** pakai tombol di layar:
- **GAS** (tahan), **WHEELIE** (tahan), **REM** (tahan), **SUPERMAN** (tahan), **NAIK/TURUN GIGI**, **RACE**.

> Game mendeteksi peranti sendiri: kalau main di HP/tablet tombol keyboard otomatis hilang
> dan muncul tombol di layar; kalau di PC/laptop tombol layar hilang dan pakai keyboard.

### Cara balapan yang benar
- Tahan **GAS** dari awal.
- Perhatikan **lampu start**: 1 merah → 2 merah → 3 merah, bila **HIJAU** baru pecut!
- Perhatikan **bar RPM**: saat warnanya **HIJAU** (zona pas), tekan **naik gigi** → dapat **perfect shift** (tarikan nambah).
- Jangan biarkan rpm sampai **MERAH** terlalu lama (mesin loyo).
- Kecepatan di atas **80 KPH** = dapat **RM** otomatis.
- Tahan **WHEELIE** sampai nungging → di sudut maksimal **mudguard kesagat** (nyala api + warna gosong).
- Tahan **REM** kalau mau pamer bunyi motor bising (bisa dilakukan kapan saja).
- Tahan **SUPERMAN/Fly** saat balapan → motor baring "terbang" dan laju jadi lebih kencang.

---

## 4. Mengisi SUARA motor (setiap motor boleh bunyi berbeza)

Setiap motor ada **suara enjinnya sendiri**. Cara mengisinya (sekali saja per motor):

1. Di Studio: **View → Toolbox** → tab **Audio**.
2. Cari: `engine loop` atau `motorcycle engine`. Klik salah satu untuk dengar.
   - Untuk motor berbeda bunyi, cari beberapa klip berbeda (contoh: `moped`, `2 stroke`, `sport bike`).
3. Klik kanan hasilnya → **Copy Asset ID** (contoh: `9123456789`).
4. Buka **ReplicatedStorage → Config** (ModuleScript). Cari senarai `Config.Bikes`,
   lalu isi baris `Sound = ""` pada motor yang awak mau:

```lua
Config.Bikes = {
	{
		Id = "wave100s", Name = "Wave 100s", Tier = "Starter", Price = 3000,
		Accel = 70, Drag = 0.42, Color = Color3.fromRGB(80, 170, 90),
		Sound = "rbxassetid://9123456789",   -- suara motor Wave 100s
		Gears = { ... },
	},
	{
		Id = "wave115", Name = "115ZR", Tier = "Starter+", Price = 7000,
		Accel = 85, Drag = 0.43, Color = Color3.fromRGB(70, 130, 220),
		Sound = "rbxassetid://9123456790",   -- suara motor 115ZR (beda)
		Gears = { ... },
	},
	-- dan seterusnya untuk kr150, nsr250...
}
```

Suara **gesekan mudguard** (kesagat) satu saja untuk semua motor — isi di `Config.Sounds.Scrape`:

```lua
Config.Sounds = {
	Engine = "",   -- suara lalai (dipakai kalau motor tiada Sound sendiri)
	Scrape = "rbxassetid://9123456791",   -- suara gesekan aspal
}
```

> Kalau dibiarkan `""`, game tetap jalan normal — cuma motor itu tanpa suara.

---

## 5. Mengubah "rasa" game (tuning)

Semua angka ada di **ReplicatedStorage → Config**:
- Mau motor lebih cepat? Ubah `Config.Bikes[...].Gears` (bagian `MaxSpeed`).
- Mau RM lebih banyak? Ubah `Config.Income.PerTier`.
- Mau wheelie lebih gampang / sudut sagat beda? Ubah `Config.Wheelie`.
- Mau rev lebih kuat / nada beda? Ubah `Config.Rev`.
  Nada rem ikut **RPM** (`RpmInfluence`) **dan gigi** (`GearInfluence`); atur `PitchBase`, `PitchWave`, `WaveSpeed` juga.
- Mau superman lebih nendang? Ubah `Config.Superman` (`AccelBonus`, `MaxSpeedBonus`, `TiltAngle`).
- Harga upgrade? Ubah `Config.Upgrades`.

**Mau rupa lagi HD / cinematic?** Naikkan kualiti grafik:
menu **File → Studio Settings → Rendering → Graphics Quality = 10**, kemudian restart Studio.
Dengan itu bloom, awan, kabus & bayang-bayang nampak jelas (kesan HD).

---

## 6. Kalau mau data tersimpan permanen

Di Studio: **Home → Game Settings → Security → aktifkan "Enable Studio Access to API Services"**.
Tanpa ini, uang & waktu terbaik tetap jalan tetapi **hilang setiap server dimatikan**
(itu normal untuk test di Studio).

---

## 7. Publish ke Roblox (biar bisa dimainkan orang lain)

1. **File → Publish to Roblox As...** → isi nama game → Create.
2. Buka halaman game di web → **⋯ → Configure → Security** → centang **Enable Studio Access to API Services**.
3. Publish lagi. Selesai.

> Catatan: aset & script Moped Drag asli milik pihak lain, jadi ini **buatan sendiri** yang meniru
> gaya/feel-nya (RM, wheelie, sagat mudguard, upgrade Drag Spec) — bukan salinan 1:1.

---

## 8. Kalau ada masalah

| Gejala | Solusi |
|---|---|
| Motor tidak muncul | Pastikan `BikeRenderer` & `ClientState` ada di **StarterPlayerScripts** |
| Tombol tidak bereaksi | Pastikan `HudClient` bertipe **LocalScript** |
| Layar putih / error | Cek **Output** (View → Output), biasanya ada objek salah letak/tipe |
| Data selalu reset | Aktifkan API Services (bagian 6) |
| Tidak ada suara | Isi `Config.Sounds` (bagian 4) |
| Motor tembus aspal / melayang | Pastikan `TrackBuilder` ada (Script) dan `Config.Track.Origin.Y` = 6 |
