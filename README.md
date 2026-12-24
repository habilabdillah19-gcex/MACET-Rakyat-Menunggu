# Nimpuk-Nimpuk

Game arcade satire 3D untuk Android, portrait, satu pemain, offline. Pemain adalah pengendara motor yang tertahan di simpang Thamrin–Kebon Sirih, Jakarta, sementara mobil pejabat fiktif melintas. Tahan tombol **Lempar** untuk mengisi tenaga, lepas pada saat yang tepat, dan sepatu terbang ke mobil itu. Tombol **Klakson** membuat rombongan mengerem sebentar, dan ada enam jenis sepatu untuk dipilih. Garis lemparan berubah hijau saat tenaganya pas.

Nama lama game ini MACET: Rakyat Menunggu. Nama itu masih dipakai di kode, menu Editor, dan nama repo.

![Pratinjau](docs/previews/realistic-preview.jpg)

*Render Blender dari model game yang sama, dengan HUD menurut `HudLayout.cs`. Bukan tangkapan layar Unity.*

Jalan dan tapak gedung diambil dari data peta. Pejabat, mobil, dan peristiwanya fiktif, tanpa wajah, merek, atau lambang asli. Kena lemparan hanya membuat penumpang menunduk, tidak ada cedera.

**Status:** kode dan model sudah lengkap untuk dicoba, tetapi project ini belum pernah dibuka di Unity Editor dan belum ada APK. Rinciannya di [laporan uji](docs/TEST_REPORT.md).

## Membuka di Unity (Windows)

1. Di Unity Hub, pasang **Unity 6000.3.28f1** (Unity 6.3 LTS) dengan modul **Android Build Support**, termasuk OpenJDK dan SDK & NDK Tools.
2. **Add project from disk**, lalu pilih folder repo ini. Impor pertama perlu beberapa menit.
3. Scene `Game` dan `Story` dibuat otomatis saat project pertama kali dibuka. Kalau tidak muncul, pilih menu **MACET > Open Game Scene**.
4. Atur Game view ke 900 x 1600, lalu tekan Play.
5. Untuk APK uji: **MACET > Build Debug APK**. Hasilnya di `build/Android/Nimpuk-Nimpuk-debug.apk`.

## Build APK di GitHub Actions

Tes aturan game berjalan tanpa lisensi. Tes Unity dan APK dilewati sampai tiga secret ini ada di **Settings > Secrets and variables > Actions**:

| Secret | Isi |
|---|---|
| `UNITY_LICENSE` | seluruh isi `C:\ProgramData\Unity\Unity_lic.ulf` |
| `UNITY_EMAIL` | email akun Unity |
| `UNITY_PASSWORD` | kata sandi akun Unity |

File `.ulf` muncul setelah lisensi Personal diaktifkan di Unity Hub lewat **Preferences > Licenses > Add** ([panduan GameCI](https://game.ci/docs/github/activation)). Jangan pernah menyimpan ketiganya di repo.

## Susunan kode

| Folder | Isi |
|---|---|
| `Assets/Macet/Core` | Aturan game tanpa Unity: alur layar, fisika lemparan, babak, skor, simpanan, tata letak HUD |
| `Assets/Macet/Runtime` | Kamera dan lalu lintas, HUD, layar, adegan cerita, file simpanan |
| `Assets/Macet/Editor` | Pembuat scene, pengaturan impor model, build APK |
| `Assets/Macet/Resources/Macet/levels.json` | Data 20 level |
| `Assets/Macet/Tests` | Tes aturan, tes impor, tes Play Mode dengan tangkapan layar asli |
| `Assets/Macet/Materials/materials.json` | Warna dan tekstur, dipakai Unity dan Blender |
| `blender/realistic/` | Skrip pembuat semua model 3D ([cara pakai](blender/realistic/README.md)) |
| `blender/*.py`, `art-source/` | Arsip simpang fiktif dari handover, tidak dipakai lagi |

Aturan lemparan ada di `Core/ThrowRound.cs` dan diuji tanpa Unity. Tampilan 3D hanya menggambar hasilnya.

## Tes

```sh
dotnet test tools/CoreTests
```

Tes Unity ada di **Window > General > Test Runner**. Tes Play Mode menyimpan tangkapan layar ke folder `Screenshots/`.

## Aset pihak ketiga

Daftar sumber dan lisensi ada di [CREDITS.md](CREDITS.md). Kredit untuk peta dan model sepatu wajib tetap tampil di dalam game.
