# Puk-Puk-Timpuk

Game arcade satire 3D untuk Android, portrait, satu pemain, offline. Pemain adalah pengendara motor yang tertahan di simpang Jakarta, sementara mobil pejabat fiktif melintas. Tahan tombol **Lempar** untuk mengisi tenaga, lepas saat garis lemparan berganti warna, dan sepatu terbang ke mobil itu. Lemparan terakhir ditonton dari luar dengan gerak lambat. Tombol **Klakson** membuat rombongan mengerem sebentar.

Ada lima simpang yang bisa dipilih sejak awal, masing-masing 20 level:

| Simpang | Yang berbeda |
|---|---|
| Thamrin – Kebon Sirih | Rombongan standar |
| Depan pintu masuk Senayan | Rombongan lebih ngebut |
| TB Simatupang – Fatmawati | Suka ngerem mendadak |
| Bawah patung Pancoran | Motor pengawal lebih cepat datang |
| Gajah Mada – Harmoni | Datang dari dua arah |

Enam jenis sepatu terbuka dengan memenangkan level di simpang mana pun. Selain itu ada mode **Tanpa Henti** dan satu **Tantangan Harian**.

Nama lama game ini MACET: Rakyat Menunggu, dan masih dipakai sebagai nama repo. Sampai versi 0.7.0 game ini dibuat dengan Unity. Sejak 0.8.0 memakai **Godot**, yang gratis, tanpa akun, dan tanpa lisensi yang harus diaktifkan.

![Tangkapan layar](docs/previews/game.jpg)

*Tangkapan layar dari game di Godot, dijalankan di komputer.*

Jalan dan tapak gedung diambil dari data peta, lalu disederhanakan: jalan diluruskan dan bangunan penanda digambar ulang. Pejabat dan peristiwanya fiktif. Kendaraannya mengikuti bentuk dan ukuran kendaraan nyata, tanpa nama merek atau lambang. Kena lemparan hanya membuat penumpang menunduk, tidak ada cedera.

**Status:** 5 simpang dengan 20 level bisa dimainkan dan APK debug bisa dibuat. Kecepatan di ponsel dan tablet belum diukur. Rinciannya di [laporan uji](docs/TEST_REPORT.md).

## Membuka di Godot (Windows)

1. Unduh **Godot 4.8** (versi Standard, bukan .NET) dari [godotengine.org/download](https://godotengine.org/download/windows/), lalu ekstrak ZIP-nya. Tidak perlu instalasi.
2. Buka Godot, pilih **Import**, lalu pilih `game/project.godot` di folder repo ini. Impor pertama perlu sekitar satu menit.
3. Tekan **F5** untuk bermain. Mouse berlaku sebagai jari.

Yang sering diubah:

| Ingin mengubah | Buka |
|---|---|
| Kesulitan level | `game/data/levels.json` |
| Daftar simpang dan sifat rombongannya | `game/rules/junction.gd` |
| Tombol, tulisan, dan warna | `game/ui/hud.tscn`, `game/ui/screens.tscn`, `game/ui/theme.tres` |
| Matahari, langit, dan kabut | `game/world/world.tscn` |
| Jenis sepatu dan jumlah kemenangan untuk membukanya | `game/rules/shoe_type.gd` |
| Tanpa Henti dan Emosi Warga | angka di awal `game/rules/throw_round.gd` |
| Tantangan Harian | `game/rules/daily_challenge.gd` |

## Membuat APK

GitHub Actions membuat APK debug di setiap pull request, tanpa secret. Hasilnya ada di halaman run, bagian **Artifacts**.

Di komputer sendiri: pasang Android SDK (paling mudah lewat Android Studio), isi lokasinya di **Editor > Editor Settings > Export > Android**, pasang template lewat **Editor > Manage Export Templates**, lalu pilih **Project > Export > Android**.

## Susunan kode

| Folder | Isi |
|---|---|
| `game/rules` | Aturan game tanpa node: alur layar, fisika lemparan, babak, skor, simpanan |
| `game/world` | Jalan, kamera, kendaraan, dan adegan cerita |
| `game/ui` | HUD, layar, garis lemparan, dan pesta "HIT!" |
| `game/tests` | Tes aturan, model, dan permainan lengkap dengan sentuhan |
| `game/tools` | Pembuat material dan scene jalan dari hasil Blender |
| `blender/realistic/` | Skrip pembuat semua model 3D ([cara pakai](blender/realistic/README.md)) |
| `blender/*.py`, `art-source/` | Arsip simpang fiktif dari handover, tidak dipakai lagi |

Aturan lemparan ada di `rules/throw_round.gd`. Tampilan 3D hanya menggambar hasilnya.

## Tes

```sh
godot --headless --path game --import
godot --headless --path game --script res://tests/run.gd
```

## Aset pihak ketiga

Daftar sumber dan lisensi ada di [CREDITS.md](CREDITS.md). Kredit untuk peta dan model sepatu wajib tetap tampil di dalam game.
