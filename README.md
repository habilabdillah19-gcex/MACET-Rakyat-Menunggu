# MACET: Rakyat Menunggu

Game arcade satire 3D untuk Android, portrait, satu pemain, offline. Pemain adalah pengendara motor yang menunggu di simpang T fiktif dan menekan **Protes!** saat ikon satire di layar menyala.

Semua tokoh, kendaraan, dan tempat fiktif. Sasaran game hanya ikon antarmuka: skor tidak pernah membaca posisi orang atau kendaraan di dunia 3D. Batas desain lengkap ada di [handover](docs/handover/UNIFIED_HANDOVER.md).

**Status:** P0 sudah ditulis. Project ini belum pernah dibuka di Unity Editor dan belum ada APK. Rinciannya di [laporan uji](docs/TEST_REPORT.md).

## Membuka di Unity (Windows)

1. Di Unity Hub, pasang **Unity 6000.3.28f1** (Unity 6.3 LTS) dengan modul **Android Build Support**, termasuk OpenJDK dan SDK & NDK Tools.
2. **Add project from disk**, lalu pilih folder repo ini. Impor pertama perlu beberapa menit.
3. Scene `Game` dan `Story` dibuat otomatis saat project pertama kali dibuka. Kalau tidak muncul, pilih menu **MACET > Open Game Scene**.
4. Atur Game view ke 900 x 1600, lalu tekan Play.
5. Untuk APK uji: **MACET > Build Debug APK**. Hasilnya di `build/Android/MACET-debug.apk`.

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
| `Assets/Macet/Core` | Aturan game tanpa Unity: alur layar, cue, skor, simpan, tata letak HUD |
| `Assets/Macet/Runtime` | Kamera dan lalu lintas, HUD, layar, adegan cerita, file simpanan |
| `Assets/Macet/Editor` | Pembuat scene, pengaturan impor model, build APK |
| `Assets/Macet/Resources/Macet/levels.json` | Data 20 level dan pola cue |
| `Assets/Macet/Tests` | Tes aturan, tes impor, tes Play Mode dengan tangkapan layar asli |
| `blender/`, `art-source/` | Sumber model 3D dan skrip ekspor |

Compiler melarang `Core` memakai tipe Unity, jadi cue dan skor memang tidak bisa membaca dunia 3D.

## Tes

```sh
dotnet test tools/CoreTests
```

Tes Unity ada di **Window > General > Test Runner**. Tes Play Mode menyimpan tangkapan layar ke folder `Screenshots/`.

## Mengekspor ulang model

```sh
blender -b blender/MACET-Fictional-Intersection.blend --python blender/export_runtime_props.py
```
