# Laporan uji v0.7.0, 24 Desember 2026

## Sudah diverifikasi

- **Aturan game:** 35 dari 35 tes lulus dengan `dotnet test tools/CoreTests`.
- **Kesulitan level:** pemain simulasi memainkan tiap level berulang kali. "Pemula" meleset rata-rata 0,30 detik dan 8% tenaga, "mahir" 0,12 detik dan 3,5%. Ini perkiraan, belum pernah diuji dengan pemain sungguhan.

| Level | Pemula menang | Mahir menang |
|---|---|---|
| 1 | 98% | 100% |
| 5 | 96% | 100% |
| 10 | 89% | 100% |
| 14 | 77% | 100% |
| 18 | 57% | 99% |
| 20 | 35% | 96% |

Angka itu memakai sneakers, tanpa klakson. Tes mensyaratkan pemain mahir menang minimal 80% di setiap level, dan minimal 70% dengan setiap sepatu di level 5, 11, dan 17.

- **Lintasan:** untuk keenam sepatu dan 19 besar tenaga, ujung garis yang digambar dibandingkan dengan titik kena lemparan sungguhan. Selisihnya di bawah 15 cm dan hasil kena atau meleset selalu sama.
- **Kompilasi:** semua kode C#, termasuk tes, lolos pemeriksaan compiler Roslyn terhadap DLL referensi Unity 6000.3.28f1 tanpa error. Ini bukan build Unity.
- **Model:** semua FBX diekspor dan dibaca ulang di Blender 5.0.1. City 53.924 segitiga, SUV target 33.816, sedan pengawal 22.686, mobil lain sekitar 10.900, bus 4.485, motor dengan pengendara sekitar 9.100, kokpit dengan enam sepatu 50.414.
- **Suara:** kedua berkas suara sudah dibuka dan diukur (28 dan 4 detik, tidak pecah). Volumenya di ponsel belum pernah didengar.
- **Gambar:** `docs/previews/` adalah render Cycles dari FBX dan tekstur yang dipakai game, ditambah HUD yang digambar dari angka di `HudLayout.cs`. Ini bukan tangkapan layar Unity. Cahaya di ponsel akan lebih sederhana.

## Belum diverifikasi

- Membuka project di Unity Editor, impor FBX dan tekstur, pembuatan scene, dan tampilan asli. Editor perlu lisensi, dan lingkungan kerja ini tidak punya.
- Tes Edit Mode dan Play Mode. Sudah ditulis dan lolos kompilasi, belum pernah dijalankan.
- Build APK dan workflow Unity di GitHub Actions.
- Pemasangan di ponsel, FPS, memori, dan suhu. Kota baru jauh lebih berat daripada yang lama.
