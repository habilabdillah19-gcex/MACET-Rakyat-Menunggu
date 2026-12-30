# TOT-TOT WUK-WUK v0.6.0 — audit integrasi empat pilihan permainan
26 Desember 2026 | Godot 4.8 stable (headless), GDScript; Blender 4.3.2 untuk aset tambahan.
 
## Desain yang berlaku
Tiga mode, empat pilihan: **Ambulans**, **Patwal**, **Arcade Rakyat**, **Arcade Patwal**. Masing-masing 20 level (80 pilihan level); mode Rakyat lama tidak lagi muncul di menu normal, hanya dipertahankan untuk regresi. Semuanya memakai satu aset jalan OSM yang sama; game menggunakan versi lingkungan fiktif, bukan lokasi dinamis waktu nyata. Arcade adalah sesi arena tertutup; lawan dan pace NPC fiktif, bukan rombongan pada jalan aktif. Tidak ada poin untuk menabrak, memblokir atau mengejar kendaraan aktual. 
 
| Pilihan | Level 1 | Level 20 | Metrik berhasil |
|---|---|---|---|
| Ambulans | 120 m / 62 s | 330 m / 97 s | Sampai sebelum waktu habis, kondisi ≥75 dan keselamatan ≥80; stabilitas pasien abstrak 100–0 (bukan model medis) |
| Patwal | 120 m / 58 s | 330 m / 92 s | Misi layanan fiktif selesai aman pada waktunya |
| Arcade Rakyat | 140 m / 95 s, 4 lawan | 325 m / 140 s, 8 lawan | Start terdepan, podium 1–3, keselamatan ≥80 dan kondisi ≥75 |
| Arcade Patwal | 140 m / 95 s, 4 lawan | 325 m / 140 s, 8 lawan | Start di belakang, podium 1–3, keselamatan ≥80 dan kondisi ≥75 |
 
Pace NPC: satu pada level awal, dua pada level 12–20; tidak dihitung sebagai peserta/rank. Arcade tanpa sirene layanan. Warna hijau menunjukkan kelanjutan lajur sendiri yang kosong, warna amber memperingatkan keberadaan kendaraan biasa di lajur sebelah saat ini; tidak memprediksi lintasan lawan. POV kabin/stang, kamera dekat/jauh, setir/stang analog, pedal, sein, klakson, HUD ikon dan orientasi potret/lanskap dipertahankan. 
 
## Bukti yang benar-benar dieksekusi
Input QA scripted dari spawn; NPC bergerak, jarak HUD dan world transform diperiksa, pause menghentikan timer. Tidak dilakukan pada perangkat Android atau GPU final.
 
| Skenario | Jarak | Waktu game | Hasil | Medali |
|---|---:|---:|---|---|
| Ambulans 1 |120.01 m|20.88 s| stabilitas 66.32% | Emas |
| Ambulans 20 |330.05 m|66.70 s| stabilitas 31.24% | Perak |
| Arcade Rakyat 1 |140.03 m|16.07 s| P1/5 | Emas |
| Arcade Rakyat 20 |325.01 m|52.73 s| P1/9 | Emas |
| Arcade Patwal 1 |140.03 m|16.08 s| P1/5 | Emas |
| Arcade Patwal 20 |325.07 m|52.60 s| P2/9 | Perak |
| Patwal 20 |330.00 m|67.50 s| selesai | Emas |
 
Semua tujuh run endpoint di atas selesai. Ketiga mode baru lulus probe kedaluwarsa (gagal, medali nol, unlock tidak bertambah) serta uji finalisasi stage terisolasi. Probe rank memastikan pace NPC dikecualikan; posisi 4 bukan podium; skor gagal 0. Regresi kamera, HUD, dual role, mode switch, kemudi, lane assist, gameplay, smoke lulus. Bukti di tests/*v060.txt. 40/40 pengujian v0.5.1 adalah riwayat dua role lama, bukan klaim bahwa 80 kombinasi baru telah dimainkan.
 
## State machine / data
- data/game_modes.json dan data/levels.json: scenario, role fisik, target, waktu, kepadatan, cuaca, jumlah peserta.
- session.gd: mode aktif, driver role, konfigurasi level; menu dan stage selector.
- patient_mission.gd: timer, stabilitas abstrak, skor, medali, best time; expired adalah kegagalan yang tidak membuka level.
- arcade_race.gd: posisi relatif peserta dalam koordinat game, pace NPC dikecualikan, podium, score, best rank; tidak ada reward kontak.
- main.gd: shared world/traffic/physics, mode initialization, finish, HUD, camera, input, route, safety and progress.
- level_progress.gd: unlock dan medal independen per pilihan; jangan berbagi save best antar role.
- Source Blender tambahan: Fictional-Ambulance-Exterior.blend dan Fictional-Arcade-Bike.blend, generator, menu art dan GLB. Interior Ambulans masih memakai kabin cab-over generik.
 
## Ulangi pengujian
Dalam Godot yang dapat menulis user:// (gunakan XDG_DATA_HOME/XDG_CACHE_HOME/XDG_CONFIG_HOME yang writable jika diperlukan):
```bash
godot --headless --editor --import --path . --quit
for role in ambulans arcade-rakyat arcade-patwal; do
  godot --headless --path . -- --level-audit --new-mode-audit --$role
  godot --headless --path . -- --level-audit --new-mode-audit --$role --full-new-run
  godot --headless --path . -- --level-audit --new-mode-audit --$role --level20 --full-new-run
  godot --headless --path . -- --level-audit --new-mode-audit --$role --fail
done
godot --headless --path . -- --level-audit --patwal --level20 --full-run
```
 
## Prioritas lanjutan Claude Code
1. Jalankan semua 80 kombinasi tahap sebagai regresi, kemudian uji manusia untuk balancing. Validasi start/finish, ranking konsisten ketika kendaraan keluar layar, reset/pause, fail serta independensi save. 
2. Poles aset di Blender: interior ambulans khusus, tekstur PBR, optik spion fisik, tangan/stang bergerak, bayangan kontak, kendaraan dan lingkungan orisinal lebih detail. Verifikasi GLB lengkap dengan scene graph, bukan hanya jumlah poligon.
3. Uji input multitouch, orientasi, GPU dan Android, FPS dan memory. Buat capture asli Godot sebelum mengklaim kualitas hyperrealistic atau build APK. 
4. Showcase offline 3D hanya menunjukkan desain dan contoh visual, bukan bukti APK atau run Godot; data uji Godot ada terpisah di sini.
