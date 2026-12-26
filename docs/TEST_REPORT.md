# Laporan uji v0.12.0, 26 Desember 2026

Semua dijalankan dengan Godot 4.8 stable di komputer Linux tanpa kartu grafis.

## Sudah diverifikasi

- **Aturan sama dengan versi Unity:** 120 permainan direkam dari aturan C# versi 0.7.0, lalu diputar ulang dengan aturan GDScript. Hasil, skor, dan jumlah kena sama. Aturan yang ditambahkan sejak 0.9.0 dimatikan saat diputar ulang, dan 15 permainan hanya dibandingkan sampai payung pertama jatuh.
- **Tes otomatis:** 116 dari 116 lulus. Isinya aturan lemparan, lima simpang, lemparan terakhir, Emosi Warga, Tanpa Henti, Tantangan Harian, Pengaturan, alur layar, simpanan, model, dan permainan lengkap di scene asli.
- **Garis lemparan:** tes melepas tombol tepat saat garis berganti warna, untuk ketiga bentuk, dan memastikan sepatunya kena, juga saat ada payung dan motor pengawal.
- **Sentuhan:** tes menekan tombol dengan sentuhan sungguhan dari Godot. Klakson bisa dibunyikan dengan jari kedua sambil menahan Lempar.
- **Ukuran layar:** tombol dan panel tidak keluar layar dan tidak bertumpuk di 900x1600, 1080x2400, 1600x2560, dan 2136x3200 (Xiaomi Pad 7).
- **Tampilan:** semua layar dilihat lewat tangkapan layar dengan Vulkan. Permainan juga dilihat dengan OpenGL, cadangan untuk ponsel tanpa Vulkan.
- **APK:** APK debug arm64 berhasil dibuat dan tanda tangannya sah. 
- **Emulator Android 13 (versi 0.8.0, belum diulang sejak itu):** APK yang sama untuk prosesor x86_64 terpasang dan jalan dengan Vulkan. Menu, cerita, pilihan sepatu, tahan tombol, dan satu lemparan dicoba dengan sentuhan. Emulatornya sangat lambat karena tanpa percepatan, jadi FPS tidak bisa dinilai. Cahaya diperbaiki setelah percobaan ini dan hasilnya baru dilihat di komputer.
- **Tanpa Henti:** pemain simulasi pemula rata-rata kena 5 kali, yang mahir 11 kali.
- **Kesulitan level di Thamrin:** pemain simulasi memainkan sembilan level, masing-masing 40 kali. "Pemula" meleset rata-rata 0,30 detik dan 8% tenaga, "mahir" 0,12 detik dan 3,5%. Ini perkiraan, belum diuji dengan pemain sungguhan.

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

Simpang lain diuji di level 5, 14, dan 20. Tiap angka dari 40 permainan simulasi, ditulis pemula / mahir:

| Simpang | Level 5 | Level 14 | Level 20 |
|---|---|---|---|
| Senayan | 100% / 100% | 50% / 90% | 57% / 92% |
| Simatupang | 100% / 100% | 60% / 100% | 40% / 80% |
| Pancoran | 100% / 100% | 42% / 92% | 62% / 97% |
| Harmoni | 100% / 100% | 57% / 97% | 37% / 92% |

## Belum diverifikasi

- **Efek suara belum didengar orang.** Tes memeriksa suara mana yang berbunyi, kapan, dan bahwa semuanya di bawah klakson. Enak tidaknya harus didengar di ponsel.
- **Beban grafis naik di 0.11.0.** Dalam kualitas Tinggi satu gambar memakai 550 ribu sampai 710 ribu segitiga (dulu 360 ribu sampai 470 ribu, diukur di level lain) dan 360 sampai 500 panggilan gambar. FPS di ponsel belum diukur. Kalau tersendat, turunkan kualitas di Pengaturan.
- Pemasangan dan permainan di ponsel atau tablet Android sungguhan.
- FPS, suhu, dan pemakaian baterai. Satu pandangan jalan di layar persiapan level 7 berisi sekitar 360.000 sampai 470.000 segitiga dan 250 sampai 370 gambar. Resolusi 3D sekarang lebih tinggi dari versi sebelumnya, jadi ini perlu diuji di tablet.
- Suara lewat pengeras suara ponsel.
