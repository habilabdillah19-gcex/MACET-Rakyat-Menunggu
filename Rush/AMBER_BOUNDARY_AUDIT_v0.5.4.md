# TOT-TOT WUK-WUK v0.5.4 — Amber lane-boundary cue
26 Desember 2026 | Blender → Godot | Continuation of v0.5.3.
 
## Perubahan visual
Indikator kuning lama berupa bracket HUD diganti garis putus-putus amber 3D di batas lajur pemain, melalui asset `source/Amber-Boundary.blend` dan `assets/models/amber_boundary.glb`. Dua lapis material emissive/translucent membentuk strip pendek yang tidak memiliki kepala panah atau arah dan cukup berbeda dari marka putih. 
- Saat lalu lintas biasa sudah di sisi kiri atau kanan, garis muncul pada batas sisi lajur pemain yang relevan; ketika sisi kosong, garis hilang. Jika pemain berada antara dua lajur, boundary disembunyikan agar tidak menjadi arahan pindah lajur.
- Garis amber selalu mengikuti batas lajur pemain sendiri, tidak mengikuti posisi jalur kendaraan lain atau memprediksi jalur kendaraan lain, tidak memberikan ETA, tidak mengidentifikasi atau melacak rombongan fiktif. Tidak ada perintah menutup jalur.
- Hijau tetap menandai kelanjutan lajur saat ini bila koridor kosong. Amber dapat tampil saat hijau mati karena ada kendaraan depan. Kedua cue adalah feedback visual game, bukan bantuan navigasi jalan nyata.
- Mode Patwal tidak memakai cue baru; HUD ikon, analog steering, 3 kamera, level, spawn, skor dan progres tidak diubah. Geometri lane guide terlihat di kamera utama, bukan overlay pada spion.
- Preview offline 3D dirender dengan Blender dari aset asli, bukan GPU/gameplay Android.
 
## Audit
- tests/check_amber_boundary.py validasi actual mesh + material amber GLB.
- --level-audit --assist-audit --warga menguji amber kiri/kanan di batas lajur saat ini secara numerik, hilang bila NPC biasa tidak lagi di sisi, tidak muncul untuk service group, hilang saat pause dan antara lajur; green occupancy, kamera dan score tetap.
- --level-audit --assist-audit --patwal memastikan tidak ada cue.
- HUD/camera Rakyat dan full-run Level 20 kedua mode sebagai regresi dari v0.5.3. Level 20 tetap sama jarak dan waktunya. 
- Belum diuji GPU/device Android, warna dan keterbacaan aktual pada hari/malam/hujan, atau kualitas hyperrealistic final.
 
## Handover Claude
Patch di atas v0.5.3 berisi .blend baru, generator, GLB, runtime dan tes. Untuk produksi hyperrealistic, tetap gunakan Blender World Source dan Vehicles Source v0.5.3 plus patch ini; baca BLENDER_PRODUCTION_HANDOVER.md. Jangan mengganti garis amber menjadi jalur yang diprediksi milik kendaraan lain. 
