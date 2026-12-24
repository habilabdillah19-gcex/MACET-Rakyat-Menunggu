# Laporan uji v0.4.0, 24 Desember 2026

## Sudah diverifikasi

- **Aturan game:** 25 dari 25 tes lulus dengan `dotnet test tools/CoreTests`.
- **Kesulitan level:** pemain simulasi memainkan tiap level berulang kali. "Pemula" meleset rata-rata 0,30 detik dan 8% tenaga, "mahir" 0,12 detik dan 3,5%. Ini perkiraan, belum pernah diuji dengan pemain sungguhan.

| Level | Pemula menang | Mahir menang |
|---|---|---|
| 1 | 97% | 100% |
| 5 | 84% | 100% |
| 10 | 58% | 100% |
| 14 | 21% | 88% |
| 18 | 7% | 88% |
| 20 | 10% | 55% |

- **Kompilasi:** semua kode C#, termasuk tes, lolos pemeriksaan compiler Roslyn terhadap DLL referensi Unity 6000.3.28f1 tanpa error. Ini bukan build Unity.
- **Model:** semua FBX diekspor dan dibaca ulang di Blender 5.0.1. City 53.924 segitiga, mobil pejabat 32.924, mobil lain sekitar 10.900, bus 4.485, motor dengan pengendara sekitar 9.100, kokpit 39.343.
- **Gambar:** `docs/previews/` adalah render Cycles dari FBX dan tekstur yang dipakai game, ditambah HUD yang digambar dari angka di `HudLayout.cs`. Ini bukan tangkapan layar Unity. Cahaya di ponsel akan lebih sederhana.

## Belum diverifikasi

- Membuka project di Unity Editor, impor FBX dan tekstur, pembuatan scene, dan tampilan asli. Editor perlu lisensi, dan lingkungan kerja ini tidak punya.
- Tes Edit Mode dan Play Mode. Sudah ditulis dan lolos kompilasi, belum pernah dijalankan.
- Build APK dan workflow Unity di GitHub Actions.
- Pemasangan di ponsel, FPS, memori, dan suhu. Kota baru jauh lebih berat daripada yang lama.
