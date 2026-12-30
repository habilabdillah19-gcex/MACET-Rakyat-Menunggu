# TOT-TOT WUK-WUK v0.4.0 — Dual Mode Gameplay Audit
Godot 4.8 stable standard / GDScript, 26 Desember 2026. Baseline v0.3.1. 

## Produk
Menu awal memilih satu dunia, dua sudut pandang. Semua NPC, geometri umum OSM dan lingkungan merupakan simulasi game, bukan rekonstruksi/pelacakan rombongan nyata. Tidak ada mekanik menghadang, memaksa, mengejar orang atau kendaraan dunia nyata. 

| Mode | PENGENDARA | PATWAL |
|---|---|---|
| POV | Kabin pickup terinspirasi Carry, 3 spion fisik | Motor cruiser touring orisinal bergaya klasik, stang chrome, tangan berglove, cluster analog, dua spion fisik |
| Objective | Personal best jarak berkendara aman | Selesaikan misi layanan/pengawalan fiktif dengan waktu dan keselamatan |
| Control | Gas, rem, kemudi, sein, klakson, pause, rotasi, SFX, help | Sama + tombol STROBO (keyboard T), efek lampu peringatan dan audio fiktif |
| NPC | Traffic normal dan ambience rombongan fiktif | Traffic solver sama; satu aksi courtesy NPC terprogram hanya jika ruang simulasi aman. Strobo tidak otomatis memaksa kendaraan lain, bukan strategi nyata. |
| Scoring | Jarak aman, kondisi, stress, level, personal record | Skor misi aman, progress dan waktu; rekor waktu aman tersimpan terpisah. Tidak ada skor untuk memaksa memberi jalan atau tabrakan. |
| Restart | Ulang per role, Home kembali menu | Ulang per role, Home kembali menu |

Patwal MVP memiliki target jarak 280 m di skenario game dan batas waktu arcade internal. Keselamatan/kondisi turun dari ambang batas → misi gagal, tanpa skor meski tiba cepat. Angka permainan bukan parameter pengawalan nyata. Strobo berupa audio orisinal dan lampu dekoratif peringatan fiktif. Mode warga masih mengikuti safe-distance v0.3.1.

## Implementasi
- scenes/menu.tscn + scripts/mode_menu.gd: menu responsive 2 mode, tombol aktual Godot, art preview render offline, auto entry untuk CLI audit. scripts/session.gd autoload menyimpan role dan mute per sesi.
- data/game_modes.json: pilihan role, model, fixture, footprint dan target arcade. data/cruiser_reference.json: anchor eye & mirror original, bukan dimensi resmi Harley-Davidson. assets/models/cruiser_cockpit.glb, source Cruiser-Patwal-Prototype.blend + generator. Dua mirror mesh menggunakan shader dan SubViewport world yang sama; citizen tetap tiga. Warning lens tidak menghilang saat mati, nilai emission berubah.
- scripts/service_mission.gd: status running/completed/failed, progress, safety-gated score, best safe-time di file terpisah. scripts/yield_event.gd: courtesy fiktif pada NPC yang sudah ditentukan dalam scene, tidak memaksa jika ruang tidak aman. Perpindahan yang sudah dimulai tidak dibekukan jika warning dimatikan, namun gate keselamatan tetap berlaku.
- scripts/main.gd menginisialisasi role/vehicle/camera sesuai menu, scene world sama. Driver motion tetap model v0.3.1 (brake priority).
- scripts/hud.gd: label tombol dan timer misi adaptif, STROBO hanya di Patwal, Home/restart, perayaan personal best.
- scripts/traffic_model.gd: generic lateral overlap handling selama perpindahan lane; source OSM/mesh tidak berubah.

## Audit aktual / temuan yang diperbaiki
Jalankan Godot headless import dan lima mode uji:
    godot --headless --editor --import --path . --quit
    godot --headless --path . -- --dual-mode-audit --patwal
    godot --headless --path . -- --dual-mode-audit
    godot --headless --path . -- --switch-audit
    godot --headless --path . -- --gameplay-audit
    godot --headless --path . -- --smoke
    python tests/check_mesh.py
    python tests/check_cabin.py
    python tests/check_cruiser.py

| Pengujian | Hasil aktual |
|---|---|
| Menu → Pengendara/Patwal | PASS dari Button.pressed asli, role berbeda; 3 vs 2 mirror meshes, satu shared world, 25 NPC |
| Pedal Patwal | PASS via touch HUD, gas ke 25,2 km/jam, rem menurunkan ke 1,08 km/jam; state HUD sinkron |
| Pedal Pengendara | PASS via touch HUD, gas 28,8, rem 4,68 km/jam; state HUD sinkron |
| Courtesy dan strobo | PASS: toggle hidup/mati, blocked simulated space tidak memaksa pindah, clear scripted scenario selesai, mematikan warning tidak membekukan transisi yang sudah dimulai |
| Pause | PASS timer tidak maju; sirene berhenti lalu resume hanya bila eligible |
| Patwal mission | PASS loop actual menyelesaikan 280,17 m dalam skenario uji terisolasi, score 1610, record FX, best tersimpan; percobaan tidak aman ditolak dengan skor nol |
| Rekor Pengendara | PASS, tanpa tombol warning; jalur record dan misi terpisah |
| Pergantian role dan restart | PASS Patwal → Warga → Patwal → restart Patwal; state baru, mute terjaga, tidak ada warning tertinggal |
| 10 regression gameplay v0.3.1 | PASS termasuk 600 tick actual scene dan 60 s model traffic 25 actor; gas/rem full stop, no wrap dan pause |
| Smoke test lama | PASS termasuk 25 NPC, kontak, mirror, audio loader, dua HUD, record |
| OSM + mirror audit | PASS 1416 vertex mesh, Carry anchor/proyeksi, dua cruiser anchor/UV + rig steering/gauge dan empat warning lens |

Paket juga diverifikasi dari ekstraksi bersih: Run Project baru lulus switch audit; overlay Patch pada v0.3.1 lulus import dan Patwal audit. Ditemukan dan diperbaiki blocker packaging source .blend: source/.gdignore ditambahkan agar asset authoring tidak diproses oleh Godot sebagai runtime import.

Bukti raw: tests/patwal_verified_v04.txt, warga_verified_v04.txt, switch_verified_v04.txt, gameplay_verified_v04.txt, smoke_verified_v04.txt; structured JSON tests/dual_mode_verified.json. Headless tidak membuktikan GPU/phone audio, haptic atau visual capture. Gambar menu/POV adalah render/komposit offline asli, bukan screenshot Godot. Uji misi 280 m menggunakan skenario terisolasi (NPC sebagian dimatikan untuk pengujian); dense traffic full mission dan Android APK masih harus diuji. Courtesy event masih satu contoh dalam MVP, bukan full AI lane-change/traffic management.

## Tugas Claude berikutnya
1. Gunakan ZIP v0.4 atau merge patch ke proyek yang sudah dikerjakan. Jangan menimpa pekerjaan Claude yang lebih baru tanpa review diff. Baca CLAUDE.md yang baru.
2. P0 baseline semua uji di atas dan actual GPU desktop/mobile capture menu, rider cockpit, HUD dua orientasi. Pastikan texture mirror tidak terbalik, fisik stang/hand, strobe terlihat, suara terdengar. Uji klik Home, Ulang, pause/SFX dan switch dua role.
3. P1 peningkatan realisme aset/lighting/controls, gameplay mission dengan ordinary traffic padat di dunia fiktif, safe NPC motion dan konsistensi route. Jangan gunakan nama/lokasi rombongan aktual, live movement atau strategi menghadang/memaksa.
4. P2 performance juga penting: 25 NPC dan dual cameras pada motor/three cameras mobil; ukur FPS device dan kualitas tampilan; baru ekspansi world/mission setelah vertical slice. Android debug APK bila template/SDK siap.
5. Report actual Godot screenshots & trace, bukan pretend hyperrealism atau status APK tanpa bukti.
