# TOT-TOT WUK-WUK v0.3 — audit visual, kontrol, audio, rekor
Tanggal audit: 26 Desember 2026. Engine Godot 4.8 stable.

## Temuan dan tindakan
| Masalah dari pengguna | Perubahan actual | Bukti / keterbatasan |
|---|---|---|
| Spion floating, tidak di ujung | 3 mesh surface pada kabin dan dudukan fisik, masing-masing mengambil SubViewport world yang sama, horizontal reflection; no 2D mirror TextureRect | Tes anchor GLB dan proyeksi numerik, plus render offline. Portrait menggunakan FOV vertikal normal, spion kiri di tepi, sisi kanan terlihat lewat geser pandangan. Landscape 3 spion tampak. |
| Dashboard tidak realistis | Openings, center console 1 DIN, ventilasi, 3 knob AC, penyimpanan, cluster analog, gear lever, steering wheel, indikator, trim berbahan vinyl | Original model berdasarkan brosur Suzuki Carry Flat Deck; internal detail ukuran estimasi, bukan CAD OEM atau scan. |
| Shading/bayangan | PBR roughness, metallic, normal, real directional shadow dan soft contact shadow pada 25 NPC, foliage bertingkat dan cuaca senja berkabut ringan, weathering cat | Implementasi Godot dan render Blender; belum rekap FPS dan screenshot GPU Godot. |
| Teks penjelasan mengganggu | Hilangkan tulisan status narasi & label spion dari layar mengemudi. Telemetry inti + tombol fungsi, tanpa kartu. | KEMUDI/GAS/REM/SEIN/KLAKSON, SFX/ROT/pause/?; bantuan opsional. |
| Suara tidak seperti strobo | SFX orisinal dua horn burst yang lebih kasar diikuti dua yelp naik-turun, kompresi dan speaker coloration; loop dan AudioStreamPlayer3D | Asset WAV 48kHz, bukan sampel asli dari kendaraan atau perangkat tertentu. Tes load/play state headless; persepsi audio perlu uji dengar. |
| Rekor harus heboh | Rekor jarak berkendara aman tersimpan, confetti 92 partikel, burst visual dan teks REKOR BARU!, SFX sorak-gemuruh orisinal, haptic mobile | Tes qualification, event tunggal, persistence, replay. Tidak reward manuver menghalangi pengawalan atau tabrakan. |

## Referensi spesifikasi kendaraan
[Brosur resmi Suzuki New Carry](https://www.suzuki.co.id/uploads/brochures/NewCarryPickup.pdf) (edisi dokumen 2022): Flat Deck AC/PS 4.150 × 1.675 × 1.870 m, wheelbase 2.205 m, bak 2.505 × 1.665 × .360 m, ban 165/80R13, mesin K15B-C 1462 cc dan manual 5-speed. Halaman 2 memperlihatkan dashboard rectangular, kompartemen terbuka, audio 1 DIN, vent dan knob AC, setir kanan. Dengan pemilihan edisi tertentu, hindari mencampur angka publikasi lain seperti panjang 4.195 m dari generasi sebelumnya. Model kabin dan eksterior pickup generik (dipakai 2 NPC) merupakan karya asli terinspirasi, tanpa logo dan tanpa klaim akses CAD, scan, atau ukuran interior OEM. APV, All New Ertiga dan XL7 dicatat pada data/vehicle_reference_catalog.json sebagai referensi asset berikutnya, belum diklaim model 3D baru.

## Pelajaran dari referensi gambar Habil
- Detail kecil menentukan realism: aspal kotor dan grain, panel mobil dengan material berbeda, cat tidak seragam, body panel gaps, trim, ground contact.
- Cahaya matahari rendah, bayangan panjang, ambience/haze pada horizon, pohon siluet daun tak beraturan, kontras lembut tetapi tajam.
- Jangan menyalin art, signage, game assets, UI atau karakter pada gambar referensi. Terapkan kualitas visual tersebut pada original Jakarta motorway world dan generic fictional traffic.
- Keep high fidelity real-time as target; photo-based PBR/authorized assets, scanned environment where license permits, accurate facade building footprints and mesh topology, PBR glass/reflections, GPU profiling on Android. Tidak dicatat sebagai hyperrealistic production final sampai actual Godot screenshot dan device test.

## Kamera
Posisi dan dimensi fixture tercatat di data/carry_reference.json; Godot membaca coordinate transform +Y Blender forward → -Z Godot. Mirror surface vertex centers diekspor dari model kemudian diperiksa dengan tests/check_cabin.py. Tiga mirror optical images berasal dari SubViewport; kabin dikecualikan dari camera mirror, tetapi traffic/road tetap terlihat. Tidak ada panel overlay, tracker, atau target ID. Pada portrait, geser area windshield atau Z/C untuk menengok kiri/kanan; kembali ketika dilepas. Wide landscape memiliki ketiga spion pada physical mounting. Kamera dan dimensi perkiraan bukan ukuran pabrik interior. 
Kaca spion tengah berada di tengah fisik kendaraan; dari POV kursi kanan secara optis sedikit bergeser (landscape kira-kira 45% lebar, portrait sekitar 50%). 

## Rekor
Record adalah safe distance, bukan jarak menghalangi rombongan. Minimum 25 m untuk rekor pertama; keselamatan ≥80%, kondisi ≥75%. Saat melampaui personal best sebelum run, rayakan sekali dalam run. Nilai terbaik yang memenuhi syarat terus disimpan saat finish/restart atau keluar; tidak memunculkan animasi di setiap meter, tidak ada reward untuk menghalangi kendaraan. Data lokal user://totwuk_records.cfg; test menggunakan file terpisah.

## Validasi deliverable
- godot --headless --editor --import --path . --quit
- godot --headless --path . -- --smoke
- python tests/check_mesh.py (OSM road geometry retained)
- python tests/check_cabin.py (anchor and projection)
- Uji perangkat fisik masih wajib: portrait, landscape, mirror image UV orientation & reflection, GPU quality, volume/audio, vibration, dual touch, HUD readability. APK Android belum dihasilkan karena SDK/template tidak tersedia. Offline reference Blender bukan screenshot engine. 

## Claude Code prompt
Use Godot 4.8 project v0.3 as the existing working baseline. Do not rewrite the verified OSM road mesh or reintroduce HUD mirrors. Preserve Carry-inspired right-hand-drive cab, physical mesh mirrors and their three shared-world SubViewports, realistic contact and directional shadows, scene-reflecting surfaces, responsive controls, original sound and record celebration. Improve art to hyperrealistic quality using original or license-cleared photogrammetry/PBR materials: precise vehicle proportions per manufacturer brochures, wear, scratches, weathered paint, textured asphalt, complex roadside leaves, believable dusk haze. Use reference images only as quality guidance, not copied assets. Keep actual convoy fictional and score safe driving. Keep the UI clear with short button labels, no narrative overlay and no text borders; help behind ?. Profile on physical Android, capture actual screenshots in both orientations, check genuine audio perception and record effects, and report exact tests and actual evidence; do not claim APK or hyperrealistic gameplay without proof.
