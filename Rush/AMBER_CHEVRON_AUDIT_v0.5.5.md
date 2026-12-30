# TOT-TOT WUK-WUK v0.5.5 — Chevron kuning area waspada
26 Desember 2026 | Blender → Godot | Revisi v0.5.4.
 
## Perubahan posisi dan bentuk
Garis kuning pada versi sebelumnya berada di batas lajur player. Sekarang cue kuning menggunakan bentuk chevron 3D dan diletakkan di bagian tengah lajur game yang bersebelahan, kiri atau kanan, hanya bila kendaraan umum biasa sudah berada di sisi player saat ini. Tidak ada estimasi lintasan kendaraan, arah menyusul, identifikasi kelompok layanan, waktu tiba, atau panduan menghalangi pihak lain. Chevron kuning sengaja menghadap berbeda dari chevron hijau untuk membedakan warning vs continuity cue, bukan arahan mengambil lajur.
- Hijau: kelanjutan lajur sendiri apabila koridor saat ini kosong.
- Kuning: area kewaspadaan di lajur samping terisi biasa, pendek dan tetap relatif pada lajur player; tidak mengikuti kendaraan tertentu.
- Hanya muncul pada lajur aspal yang ada; di sisi paling luar tidak digambar di luar jalan. Hilang saat sisi kosong, player berada di antara lajur, pause, gagal, atau selesai.
- Mode Rakyat saja. Mode Patwal tidak berubah. Performa, skor, 20 level, kontrol analog, kamera, dan fisika tidak diubah.
 
## Aset Blender
source/Amber-Caution-Chevron.blend, source/build_amber_chevron.py, assets/models/amber_caution_chevron.glb. Dua layer emissive/alpha halo dan core; mesh asli, bukan panah yang ditempel di foto. Preview offline dari Blender + HUD compositing; bukan gameplay video atau bukti GPU Android.
 
## Validasi
- tests/check_amber_chevron.py: 2 mesh, yellow emissive alpha materials.
- --level-audit --assist-audit --warga: center lane kiri/kanan, posisi world dan larangan lajur di luar road, ordinary present-adjacent only, tidak untuk service group, pause, off-center, sisi kosong, tiga kamera, state jarak/skor tidak berubah.
- --level-audit --assist-audit --patwal: cue tidak terpasang.
- Regresi HUD dan kamera Rakyat serta full-run L20 kedua mode. 40/40 v0.5.1 sebelumnya; pengujian terbaru di v0.5.5 hanya skenario terkait dan endpoint L20.
- GPU/device dan visual hyperrealistic final masih perlu diuji.
 
## Claude
Terapkan patch pada v0.5.4 atau pakai Run Project v0.5.5. Tetap gunakan Blender World Source dan Blender Vehicles Source v0.5.3 + Amber-Caution patch untuk produksi Blender-first. Jangan menjadikan chevron kuning sebagai jalur gerak atau prediksi kendaraan. Habil meminta visual posisi dan bentuk chevron. Baca CLAUDE.md dan BLENDER_PRODUCTION_HANDOVER.md.
