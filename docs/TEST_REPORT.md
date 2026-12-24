# Laporan uji v0.3.0 (P0), 24 Desember 2026

## Sudah diverifikasi

- **Aturan game:** 24 dari 24 tes lulus dengan `dotnet test tools/CoreTests`. Satu tes memainkan ke-20 level dari awal sampai akhir dengan pemain simulasi yang menekan 0,35 detik setelah ikon menyala. Lama tiap level 18 sampai 44 detik.
- **Kompilasi:** semua kode C# project, termasuk tes, lolos pemeriksaan compiler Roslyn terhadap DLL referensi Unity 6000.3.28f1 tanpa error. Kode starter dari handover juga lolos. Ini bukan build Unity.
- **Model:** FBX mobile dibaca ulang di Blender 5.0.1: 265 mesh, 290.372 segitiga, 4 penanda kamera, 5 kelompok kendaraan. `Cockpit.fbx` 1.228 segitiga, `StoryScene.fbx` 95.076 segitiga.
- **Komposisi gambar:** `docs/previews/hud-offline-preview.jpg` adalah render Blender dari FBX yang dipakai game, ditambah HUD yang digambar ulang dari angka di `HudLayout.cs`. Ini bukan tangkapan layar Unity.

## Belum diverifikasi

- Membuka project di Unity Editor, impor FBX, pembuatan scene, dan tampilan asli. Penyebabnya: Editor perlu lisensi, dan lingkungan kerja ini tidak punya.
- Tes Edit Mode dan Play Mode. Sudah ditulis dan lolos kompilasi, belum pernah dijalankan.
- Build APK dan workflow Unity di GitHub Actions.
- Pemasangan di ponsel, FPS, memori, dan suhu. Preset kualitas masih perkiraan.

## Status rencana uji handover

| ID | Status |
|---|---|
| MAP-01 | Lolos di Blender; tes Unity sudah ditulis, belum dijalankan |
| CAM-01, CAM-02 | Data level lulus; gerak kamera menunggu tes Play Mode |
| UI-01 | Tata letak lulus: tidak ada yang tumpang tindih, area sentuh minimal 48 dp pada layar 360 dp; tampilan asli belum dilihat |
| CUE-01, CUE-02, CUE-03 | Lulus pada aturan game |
| PAUSE-01 | Lulus pada aturan game; pembekuan dunia 3D menunggu tes Play Mode |
| STORY-01 | Lulus pada aturan game |
| STORY-02 | Tes sudah ditulis, belum dijalankan |
| SAVE-01 | Aturan buka level dan skor terbaik lulus; penulisan file menunggu tes Play Mode |
| PERF-01 | Belum. Build debug menampilkan FPS, P95, dan memori di layar jeda |
| BUILD-01 | Belum |
