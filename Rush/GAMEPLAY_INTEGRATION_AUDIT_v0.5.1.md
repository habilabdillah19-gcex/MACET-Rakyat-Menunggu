# TOT-TOT WUK-WUK v0.5.1 — Audit integrasi gameplay
26 Desember 2026 | Godot 4.8 | Sumber v0.5.0, perbaikan dan QA v0.5.1.
 
## Kesimpulan
40/40 kombinasi mode dan level diselesaikan dari spawn awal sampai target dengan simulasi fisika game aktual, menggunakan input QA deterministik yang berhati-hati; NPC tetap aktif pada awal run dan bergerak/retire secara normal. Total 108.097 physics ticks. Uji dijalankan headless, bukan manusia yang bermain atau rekaman Android, sehingga tidak mengukur kualitas visual, respons layar sentuh fisik, atau kesulitan bagi manusia.
 
| Mode / level | Target | Selesai (waktu simulasi) | Safety | Kondisi | Medali |
|---|---:|---:|---:|---:|---|
| Rakyat 1 | 100 m | 18,38 dtk | 100% | 100% | Emas |
| Patwal 1 | 120 m | 22,10 dtk | 100% | 100% | Emas |
| Rakyat 20 | 340 m | 69,30 dtk | 100% | 100% | Emas |
| Patwal 20 | 330 m | 67,50 dtk | 100% | 100% | Emas |
 
Bukti setiap level: tests/full_run_v051/results.csv, summary.txt dan 40 log individual. Level audit memakai fixture untuk membuka level sebelumnya, lalu melakukan full run pada level itu via Mode Menu → Level Menu → main. Tidak berpindah ke posisi finis dalam full-run test. Uji pause di setiap perjalanan memastikan timer dan jarak berhenti; setiap 120 tick posisi player, HUD, kecepatan, dan transform seluruh NPC dibandingkan terhadap state yang sama. Seeded traffic model juga diperiksa interval 20 detik pada endpoint.
 
## Temuan dan perbaikan
1. **Safety terkikis pada antrean diam.** Aturan lama menilai kedekatan saja, termasuk saat kendaraan diam. Kini penalti hanya terkait risiko closing dalam model arcade saat kendaraan bergerak; antrean diam dan laju sinkron tidak mengurangi safety. Uji antre selama 180 tick tidak menurunkan safety.
2. **Tick benturan sempat menambah jarak.** Kontak pada stage sekarang memakai perkiraan kotak kendaraan dalam koordinat scene yang sama, memeriksa badan kendaraan termasuk jalur berlawanan bila benar-benar beririsan. Gerakan player pada tick kontak dibatalkan, kecepatan nol, kondisi/safety turun, stage gagal saat ambang tak terpenuhi; jarak yang tidak ditempuh tidak dapat menjadi rekor. Bukan collider rigidbody/swept penuh.
3. **Unlock sempat bertambah meski save gagal.** Progress manager kini mengembalikan state lama jika penyimpanan gagal; ikon next tidak tersedia dan HUD memberi pesan progres belum tersimpan. Uji gagal simpan ke parent yang tidak ada memastikan level dan medali tidak berubah.
4. **Tampilan menu level diuji tanpa anchor warning.** Test fixture memeriksa batas 20 tombol pada portrait dan landscape; gameplay tetap tanpa perubahan ukuran tombol/ikon.
5. **Aturan penilaian dipertahankan.** Rakyat: rekor jarak aman, lulus target dengan safety >=80 dan kondisi >=75. Patwal: misi layanan fiktif aman dan tepat waktu, skor safety*10+condition*5+remaining*2. Timeout, benturan dan gagal tidak membuka level. Statistik kendaraan umum dilalui tidak memberi skor; tak ada target rombongan, reward menahan kendaraan atau prosedur nyata.
 
## Hasil pengujian negatif/integrasi
- LOGIC_PROBE_OK kedua mode: antre berhenti, kontak dan pembatalan jarak, speed dan HUD sinkron, gagal save dan gagal unlock.
- TIMEOUT_PROBE_OK Patwal: waktu habis memberikan skor nol dan tidak membuka level.
- ADVANCE_PROBE_OK kedua mode: tombol next dari hasil level 1 benar-benar me-reload level 2, progress level 1 tersimpan, state/posisi/kamera/input kembali awal.
- LEVEL_SCENE_AUDIT_OK pada level 1, level 20 dan fail pada kedua mode.
- HUD, camera, dual-mode, switch, smoke, gameplay-audit 10 kategori lama lulus sebagai fixture kompatibilitas.
- check_levels.py: profil 20 level per mode valid dan dalam batas ruas OSM yang ada.
- Device GPU, performance hujan, actual touch latency, kualitas model fisik dan keseimbangan manusia belum diverifikasi.
 
## Catatan balancing
Semua scripted run menerima emas. Hal ini membuktikan stage tidak mustahil dan target/time budget konsisten untuk perilaku uji saat ini; bukan bukti bahwa level Expert sudah memadai bagi manusia. Sebelum memperketat batas waktu, lakukan sesi uji manusia pada perangkat Android, gunakan data completion/medal dan pengalaman kemacetan. Pertahankan keselamatan sebagai syarat, bukan dorongan berkendara agresif.
 
## Reproduksi
```sh
godot --headless --path . --editor --import
python tests/check_levels.py
bash tests/run_full_audit.sh
godot --headless --path . -- --level-audit --logic-probe --warga
godot --headless --path . -- --level-audit --logic-probe --patwal
godot --headless --path . -- --level-audit --timeout-probe --patwal
godot --headless --path . -- --level-audit --advance-probe --warga
godot --headless --path . -- --level-audit --advance-probe --patwal
godot --headless --path . -- --level-audit --full-run --level=20 --patwal
```
Test progress uses isolated temporary save paths; normal users need to complete earlier levels. Jangan mengaktifkan QA fixture sebagai fitur produksi. Baca LEVEL_AUDIT_v0.5.md untuk tabel tahap dan HUD_GAMEPLAY_AUDIT_v0.4.2.md untuk ikon.
 
## Claude
Ambil Run Project v0.5.1 atau terapkan Integration Patch pada v0.5.0. Pertahankan safety_rules.gd, rollback save, level progression dan collision/current pose consistency. Gunakan test ini sebelum mengubah simulasi. Lanjutkan device playtest dan stream map OSM bila perlu target lebih jauh; jangan klaim executable Android sudah diverifikasi.
