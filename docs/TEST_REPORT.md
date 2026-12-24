# Laporan uji v0.6.0, 24 Desember 2026

## Sudah diverifikasi

- **Aturan game:** 34 dari 34 tes lulus dengan `dotnet test tools/CoreTests`.
- **Kesulitan level:** pemain simulasi memainkan tiap level berulang kali. "Pemula" meleset rata-rata 0,30 detik dan 8% tenaga, "mahir" 0,12 detik dan 3,5%. Ini perkiraan, belum pernah diuji dengan pemain sungguhan.

| Level | Pemula menang | Mahir menang |
|---|---|---|
| 1 | 96% | 100% |
| 5 | 55% | 96% |
| 10 | 25% | 91% |
| 14 | 15% | 81% |
| 18 | 13% | 89% |
| 20 | 7% | 59% |

Angka itu memakai sneakers, tanpa klakson. Pemain mahir di level 17: sneakers 62%, sandal jepit 87%, sepatu bot 52%. Level tengah lebih sulit bagi pemula daripada v0.5.0 (level 5 dulu 81%, level 10 dulu 48%) karena motor bertirai. Pemain simulasi melihat ke mana motor itu bergeser dan membidik bagian mobil yang terbuka.

- **Kompilasi:** semua kode C#, termasuk tes, lolos pemeriksaan compiler Roslyn terhadap DLL referensi Unity 6000.3.28f1 tanpa error. Ini bukan build Unity.
- **Model:** semua FBX diekspor dan dibaca ulang di Blender 5.0.1. City 53.924 segitiga, sedan target 34.426, mobil rombongan 26.116, motor bertirai 9.578, mobil lain sekitar 10.900, bus 4.485, motor dengan pengendara sekitar 9.100, kokpit dengan tiga sepatu 46.403.
- **Suara:** kedua berkas suara sudah dibuka dan diukur (28 dan 4 detik, tidak pecah). Volumenya di ponsel belum pernah didengar.
- **Gambar:** `docs/previews/` adalah render Cycles dari FBX dan tekstur yang dipakai game, ditambah HUD yang digambar dari angka di `HudLayout.cs`. Ini bukan tangkapan layar Unity. Cahaya di ponsel akan lebih sederhana.

## Belum diverifikasi

- Membuka project di Unity Editor, impor FBX dan tekstur, pembuatan scene, dan tampilan asli. Editor perlu lisensi, dan lingkungan kerja ini tidak punya.
- Tes Edit Mode dan Play Mode. Sudah ditulis dan lolos kompilasi, belum pernah dijalankan.
- Build APK dan workflow Unity di GitHub Actions.
- Pemasangan di ponsel, FPS, memori, dan suhu. Kota baru jauh lebih berat daripada yang lama.
