# Prompt Claude Code — MACET v0.3.0

Bertindak sebagai Lead Unity Game Developer, Technical Artist, UI/UX Designer, dan Mobile Performance Engineer.

PROYEK:
MACET: Rakyat Menunggu, game arcade satire sosial 3D tentang pengalaman pengendara yang menunggu di satu simpang T fiktif di kota Indonesia. Target Android portrait 9:16, single-player offline, ukuran ringan, visual realistic-stylized, scene kecil dan immersive. Gunakan Unity 6 LTS yang terverifikasi kompatibel dengan toolchain, C#, serta GitHub Actions setelah project dan lisensi siap.

REFERENSI:
Baca seluruh UNIFIED_HANDOVER.md, README.md, docs/TEST_REPORT.md dan JSON validasi. Gunakan aset .blend, FBX full dan Mobile FBX, C# starter, dan video MACET-3D-Story-Arcade-11s.mp4 dalam paket ini. Preview PNG/MP4 merupakan render Blender, bukan bukti build Unity. Pertahankan visual neon mint, kontrol bundar dan world-first HUD. Jangan kembali ke dashboard rectangular AI-style atau 2D sebagai final engine.

SCOPE DAN BATAS:
- Satu simpang T fiktif, bukan lokasi nyata. Semua tokoh/kendaraan generik dan anonim, tidak meniru pejabat atau motorcade nyata.
- Tokoh pejabat fiktif menyapa warga dari kendaraan fiktif ber-atap terbuka hanya pada adegan cerita non-interaktif, tanpa target atau lemparan. Story scene terpisah dari scene gameplay; setelah cutscene tokoh/kendaraan cerita tidak ada di arena.
- Gameplay adalah arcade satire UI, target ikon virtual independen dari dunia 3D. Animasi token sepatu hanya berupa efek screen-space menuju ikon UI. Jangan membuat targeting manusia/kendaraan, raycast ke orang atau mobil, world-space trajectory, balistik, hit physics, reaksi tubuh, damage atau penandaan mobil pejabat.
- 20 level memvariasikan scenic viewpoint dan pola cue abstrak. Posisi kamera depan sampai belakang harus benar-benar bergeser pada scene 3D, sementara kesulitan/scoring adalah ritme ikon UI, tidak ditentukan jarak ke kendaraan/manusia.
- Lalu lintas generik bergerak, NPC pengendara/pejalan kaki dan pengatur lalu lintas fiktif sebagai ambience saja. Gunakan dialog satire tentang waktu menunggu. Tidak ada pengenalan orang, serangan, atau mekanik melawan petugas.

TUGAS AWAL (P0):
1. Periksa repository/toolchain yang tersedia, inisialisasi project Unity yang valid di repository baru yang terisolasi. Jangan memodifikasi repository saya yang lain.
2. Impor Assets/Macet3D dan FictionalIntersection-Mobile.fbx. Pastikan marker kamera depan/belakang dan hierarchy valid. Gunakan editor helper MACET/Create 3D Prototype Scene; perbaiki kompilasi jika ditemukan. Pertahankan versi sumber full FBX dan .blend.
3. Verifikasi actual Unity Game View portrait 9:16. Buktikan dua pose kamera di scene, pencahayaan, crowd geometry dan kendaraan generik. Jangan klaim APK/Unity build dari hasil Blender saja.
4. Pisahkan domain game dari scene/presentation: game flow, scenic controller, independent virtual cue, score, pause, save, HUD. UI tidak boleh membaca posisi scene untuk menentukan keberhasilan simbol virtual.
5. Rancang HUD neon mint berbentuk lingkaran/capsule, minimap fiktif, indikator level, skor, cue aktif/tunggu, tombol pratinjau dan Protes. Input gating untuk pause dan animasi mencegah skor ganda.
6. Buat level select, perpindahan level 1–20 berbasis data, result screen dan save lokal. Pastikan cue, scoring dan pause dapat diuji secara otomatis.
7. Tambahkan scene cerita terpisah untuk tokoh anonim menyapa warga dalam kendaraan fiktif; tombol hanya skip/pause, arcade state disabled. Kembali ke scene gameplay generik setelah cutscene.
8. Tambah tes Edit/Play Mode untuk validasi import, marker, transisi POV, cue aktif/tunggu, skor idempotent, pause, save dan pemisahan cutscene. Jalankan native editor dan tes aktual jika toolchain tersedia.
9. Konfigurasikan Android portrait build profile, package ID, CI reproducible setelah editor/license siap; generate debug APK hanya jika build berhasil. Jangan mengklaim kompatibel perangkat sebelum dites.

VISUAL & PERFORMANCE:
Gunakan art direction realistis-stylized, jalan kecil, tekstur/material berlisensi atau asli, bayangan, vegetasi, kendaraan ordinary, NPC anonim, camera movement natural. Batching kandidat sudah 265 mesh objects dari 3.724; ukur FPS/draw calls/memory pada perangkat nyata, bukan asumsi. Terapkan LOD, asset atlas, pooling, baked lighting, mobile PBR dan quality presets. Jangan memperluas map atau fitur di luar V1 secara prematur. Target 30 FPS sebagai tujuan, nyatakan hasil pengujian aktual.

DELIVERABLE:
Valid Unity project, model/prefab/scene, source code, data config, native screenshots level 1 dan 20, test report, README, changelog, debug APK jika berhasil, dan daftar pekerjaan art/optimization berikutnya. Berikan daftar masalah yang masih ada. Jangan menyamakan preview render dengan gameplay native.
Jangan membeli aset, mengubah visibilitas repo, memasukkan credential atau melakukan push/merge tanpa otorisasi yang sesuai. Kerjakan langsung tahapan reversible yang dapat dilakukan. Minta input saya hanya jika ada akses, keputusan atau device test yang benar-benar menghambat. Laporkan progres berdasarkan hasil konkret.
