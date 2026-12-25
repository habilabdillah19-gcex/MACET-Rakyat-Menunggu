# Laporan uji v0.9.0, 25 Desember 2026

Semua dijalankan dengan Godot 4.8 stable di komputer Linux tanpa kartu grafis.

## Sudah diverifikasi

- **Aturan sama dengan versi Unity:** 120 permainan direkam dari aturan C# versi 0.7.0, lalu diputar ulang dengan aturan GDScript. Hasil, skor, dan jumlah kena sama. Aturan yang baru ditambahkan di 0.9.0 dimatikan saat diputar ulang, dan 15 permainan hanya dibandingkan sampai payung pertama jatuh.
- **Tes otomatis:** 89 dari 89 lulus. Isinya aturan lemparan, Emosi Warga, misi, bintang, Tanpa Henti, Tantangan Harian, Pengaturan, alur layar, simpanan, model, dan permainan lengkap di scene asli.
- **Sentuhan:** tes menekan tombol dengan sentuhan sungguhan dari Godot. Klakson bisa dibunyikan dengan jari kedua sambil menahan Lempar.
- **Ukuran layar:** tombol dan panel tidak keluar layar dan tidak bertumpuk di 900x1600, 1080x2400, 1600x2560, dan 2136x3200 (Xiaomi Pad 7).
- **Tampilan:** semua layar dilihat lewat tangkapan layar dengan Vulkan. Permainan juga dilihat dengan OpenGL, cadangan untuk ponsel tanpa Vulkan.
- **APK:** APK debug arm64 berhasil dibuat dan tanda tangannya sah. 
- **Emulator Android 13 (versi 0.8.0, belum diulang untuk 0.9.0):** APK yang sama untuk prosesor x86_64 terpasang dan jalan dengan Vulkan. Menu, cerita, pilihan sepatu, tahan tombol, dan satu lemparan dicoba dengan sentuhan. Emulatornya sangat lambat karena tanpa percepatan, jadi FPS tidak bisa dinilai. Cahaya diperbaiki setelah percobaan ini dan hasilnya baru dilihat di komputer.
- **Tanpa Henti:** pemain simulasi pemula rata-rata kena 5 kali, yang mahir 11 kali.
- **Kesulitan level:** pemain simulasi memainkan sembilan level, masing-masing 40 kali. "Pemula" meleset rata-rata 0,30 detik dan 8% tenaga, "mahir" 0,12 detik dan 3,5%. Ini perkiraan, belum diuji dengan pemain sungguhan.

| Level | Pemula menang | Mahir menang |
|---|---|---|
| 1 | 100% | 100% |
| 5 | 100% | 100% |
| 8 | 100% | 100% |
| 11 | 80% | 100% |
| 14 | 57% | 97% |
| 16 | 57% | 97% |
| 18 | 70% | 100% |
| 20 | 60% | 100% |

## Belum diverifikasi

- Pemasangan dan permainan di ponsel atau tablet Android sungguhan.
- FPS, suhu, dan pemakaian baterai. Satu pandangan jalan berisi sekitar 570.000 sampai 630.000 segitiga dan 510 gambar.
- Suara lewat pengeras suara ponsel.
