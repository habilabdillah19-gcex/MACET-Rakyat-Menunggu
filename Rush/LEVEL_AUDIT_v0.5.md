# TOT-TOT WUK-WUK v0.5.0 — 20-level career
26 Desember 2026 | Godot 4.8 | Melanjutkan v0.4.2 UI ikon dan dua mode.
 
## Cara bermain
Pilih Rakyat atau Patwal → pilih Level 1–20 → Mulai. Level 1 gratis terbuka; selesaikan dengan perunggu/perak/emas untuk membuka level berikutnya. Medali terbaik dan unlock tersimpan lokal dan terpisah tiap mode. Level yang sudah selesai dapat dimainkan ulang; medali tidak turun. Tombol panah berikutnya pada layar hasil hanya muncul jika lulus, save berhasil dan level belum 20; tombol ulang tetap tersedia. 20 level di masing-masing mode = 40 stage-role, menggunakan segmen OSM yang sama. Tidak ada klaim 20 rute berbeda atau 20 peta baru.

## Dua tujuan
- **Rakyat:** capai target meter aman tanpa jatuh di bawah 80% safety atau 75% kondisi kendaraan. Jarak valid dan personal best tetap dipertahankan. Tidak ada batas waktu atau bonus menahan kendaraan lain.
- **Patwal:** selesaikan misi layanan fiktif dengan target meter, batas waktu dan ambang keselamatan. Penilaian sebelumnya tetap; rekor waktu per level, bukan membandingkan level panjang dengan level pendek. Jumlah kendaraan umum fiktif dilalui tetap statistik akhir dan bukan bonus. Tidak mengincar atau mengganggu rombongan nyata, tanpa forced-passage score.

| Level | Rakyat target | Patwal target | Waktu Patwal | NPC awal | Waktu/cuaca |
|---|---:|---:|---:|---:|---|
| 1 | 100 m | 120 m | 58 dtk | 12 | Siang, Cerah |
| 2 | 115 m | 130 m | 60 dtk | 13 | Siang, Cerah |
| 3 | 125 m | 140 m | 62 dtk | 15 | Siang, Cerah |
| 4 | 140 m | 155 m | 63 dtk | 16 | Siang, Cerah |
| 5 | 150 m | 165 m | 65 dtk | 17 | Siang, Mendung |
| 6 | 165 m | 175 m | 67 dtk | 19 | Siang, Mendung |
| 7 | 175 m | 185 m | 69 dtk | 20 | Siang, Mendung |
| 8 | 190 m | 195 m | 71 dtk | 22 | Siang, Mendung |
| 9 | 200 m | 210 m | 72 dtk | 23 | Sore, Hujan ringan |
| 10 | 215 m | 220 m | 74 dtk | 24 | Sore, Hujan ringan |
| 11 | 225 m | 230 m | 76 dtk | 26 | Sore, Hujan ringan |
| 12 | 240 m | 240 m | 78 dtk | 27 | Sore, Hujan ringan |
| 13 | 250 m | 255 m | 79 dtk | 28 | Sore, Hujan ringan |
| 14 | 265 m | 265 m | 81 dtk | 30 | Sore, Hujan ringan |
| 15 | 275 m | 275 m | 83 dtk | 31 | Malam, Hujan deras |
| 16 | 290 m | 285 m | 85 dtk | 33 | Malam, Hujan deras |
| 17 | 300 m | 295 m | 87 dtk | 34 | Malam, Hujan deras |
| 18 | 315 m | 310 m | 88 dtk | 35 | Malam, Hujan deras |
| 19 | 325 m | 320 m | 90 dtk | 37 | Malam, Hujan deras |
| 20 | 340 m | 330 m | 92 dtk | 38 | Malam, Hujan deras |

NPC awal menghitung kendaraan seluruh scene (termasuk arah sebaliknya dan event fiktif), bukan jumlah yang terlihat sekaligus. Kepadatan berubah bertahap, time budget absolut naik saat jarak naik, waktu relatif per meter makin menantang. Nilai arcade sintetis, bukan spesifikasi atau prosedur nyata. Semua level memakai segmen jalan yang sudah ada, maksimal target 340 m; streaming ruas OSM terpisah dari patch ini.
 
## Medali
- Perunggu: selesai, safety >=80%, kondisi >=75%, Patwal dalam time budget.
- Perak: safety >=90%, kondisi >=90%, Patwal <=95% time budget.
- Emas: safety >=95%, kondisi 100%, Patwal <=85% time budget.
- Gagal: syarat minimum gagal; tidak membuka level dan tidak memberi medali.
- Rekor dan confetti tetap aktif. Angka kecepatan motor masih di instrumen, 23 ikon UI tetap berlaku pada dua mode.
 
## Implementasi
- data/levels.json: tabel 20 stage.
- scripts/level_progress.gd: persist progres ConfigFile per role, medali monotonic, validasi unlocked.
- scripts/session.gd, level_menu.gd, mode_menu.gd dan scenes/levels.tscn: pemilihan mode, layar level, lanjut.
- scripts/main.gd: integrasi stage role, target, kondisi cuaca, lingkungan malam, rain particles, wet asphalt, kepadatan lalu lintas biasa, grade dan completion/failure. UI menampilkan progress jarak, level, medal, ikon ulang dan next.
- Preservasi UI, kontrol dan ketiga kamera versi sebelumnya.
- Preview menu adalah ilustrasi layout offline dengan contoh progress, bukan screenshot Godot.
 
## Hasil audit headless
- check_levels.py: 20 profil × 2 role, batas segmen dan variasi challenge monotonic.
- Jalur masuk aktual Mode Menu → Level Menu → main pada L1 dan L20 di Rakyat serta Patwal; assert 12 vs 38 NPC, siang cerah vs malam hujan deras, menu locked dan unlocked, grade emas, progres dan medali terbaca kembali dari file, tidak menurunkan medali, progres role lain tidak berubah. L20 pada audit dibuka lewat fixture pengujian, bukan seluruh 19 playthrough.
- Model traffic biasa 20 detik diuji tanpa player pada L1 dan L20, no NPC overlap. Tahap selesai diisolasi (NPC dinonaktifkan sebelum final tick), bukan bukti seluruh playthrough dense-traffic Android.
- Dua kasus gagal L1 pada kedua mode: tidak ada unlock atau medali.
- Regresi lama: kedua HUD, kamera, dual-mode, switch, gameplay audit 10 kategori, dan smoke pass; regresi lama memakai fixture baseline v0.4.x, bukan medali stage.
- Log: tests/*_verified_v050.txt.
- Masih perlu uji visual/GPU, visibility hujan aktual, performa 38 actor mobile, game feel, playthrough semua level, dan perangkat Android. Jangan menyebut APK final.
 
## Claude
Pakai v0.5.0 Run Project atau terapkan patch di atas v0.4.2. Jangan menulis ulang project. Pertahankan data dan invariants progress, scoring aman, pilihan kamera/UI. Kembangkan streaming ruas OSM secara terpisah untuk level yang lebih panjang, dengan test geometri dan performa. Uji on-device portrait dan landscape, termasuk layar level dan hujan malam.
