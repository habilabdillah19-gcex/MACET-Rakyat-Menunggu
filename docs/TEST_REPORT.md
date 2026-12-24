# Laporan uji v0.5.0, 24 Desember 2026

## Sudah diverifikasi

- **Aturan game:** 30 dari 30 tes lulus dengan `dotnet test tools/CoreTests`.
- **Kesulitan level:** pemain simulasi memainkan tiap level berulang kali. "Pemula" meleset rata-rata 0,30 detik dan 8% tenaga, "mahir" 0,12 detik dan 3,5%. Ini perkiraan, belum pernah diuji dengan pemain sungguhan.

| Level | Pemula menang | Mahir menang |
|---|---|---|
| 1 | 96% | 100% |
| 5 | 81% | 100% |
| 10 | 48% | 100% |
| 14 | 16% | 77% |
| 18 | 3% | 78% |
| 20 | 8% | 49% |

Angka itu memakai sneakers, tanpa klakson. Pemain mahir di level 17: sneakers 75%, sandal jepit 93%, sepatu bot 70%.

- **Kompilasi:** semua kode C#, termasuk tes, lolos pemeriksaan compiler Roslyn terhadap DLL referensi Unity 6000.3.28f1 tanpa error. Ini bukan build Unity.
- **Model:** semua FBX diekspor dan dibaca ulang di Blender 5.0.1. City 53.924 segitiga, sedan target 33.538, mobil lain sekitar 10.900, bus 4.485, motor dengan pengendara sekitar 9.100, kokpit dengan tiga sepatu 46.403.
- **Gambar:** `docs/previews/` adalah render Cycles dari FBX dan tekstur yang dipakai game, ditambah HUD yang digambar dari angka di `HudLayout.cs`. Ini bukan tangkapan layar Unity. Cahaya di ponsel akan lebih sederhana.

## Belum diverifikasi

- Membuka project di Unity Editor, impor FBX dan tekstur, pembuatan scene, dan tampilan asli. Editor perlu lisensi, dan lingkungan kerja ini tidak punya.
- Tes Edit Mode dan Play Mode. Sudah ditulis dan lolos kompilasi, belum pernah dijalankan.
- Build APK dan workflow Unity di GitHub Actions.
- Pemasangan di ponsel, FPS, memori, dan suhu. Kota baru jauh lebih berat daripada yang lama.
