# Laporan uji v0.15.1, 26 Desember 2026

Semua dijalankan dengan Godot 4.8 stable di komputer Linux tanpa kartu grafis.

## Sudah diverifikasi

- **Aturan sama dengan versi Unity:** 120 permainan direkam dari aturan C# versi 0.7.0, lalu diputar ulang dengan aturan GDScript. Hasil, skor, dan jumlah kena sama. Aturan yang ditambahkan sejak 0.9.0 dimatikan saat diputar ulang, bentuk mobil memakai ukuran zaman itu, dan 15 permainan hanya dibandingkan sampai payung pertama jatuh.
- **Tes otomatis:** 199 dari 199 lulus. Isinya aturan lemparan, lima simpang, lemparan terakhir, Emosi Warga, Tanpa Henti, Tantangan Harian, Pengaturan, alur layar, simpanan, model, dan permainan lengkap di scene asli.
- **Permainan acak:** tes memainkan 24 ronde acak dengan semua sepatu dan simpang, dan memeriksa bahwa garis tidak pernah berbohong, angka tidak keluar batas, dan setiap ronde selesai. Saat audit, permainan lengkap juga ditekan acak selama 158 ribu langkah dan 20 ribu simpanan rusak dibaca, tanpa kesalahan.
- **Benturan sepatu:** energi sepatu tidak pernah bertambah, sepatu tidak pernah berada di dalam mobil atau di bawah jalan, memantul ke arah pelempar, dan berhenti di aspal. Hasilnya sama di 30, 60, dan 120 FPS. Dari 777 lemparan yang menurut aturan kena, paling sedikit 98% menyentuh bodi mobil yang sebenarnya.
- **Efek dan suara:** tes memastikan benturan lebih keras terdengar lebih keras dan lebih berdebu, suara tidak pernah mendahului benturan, tiap bahan punya suaranya sendiri, mobil menukik dan ban mencicit saat mengerem, tidak ada yang dibuat baru selama bermain, dan kualitas otomatis turun lalu naik lagi. Hitungan satu langkah permainan dengan 12 sepatu warga rata-rata 0,5 milidetik di komputer ini.
- **Audit 0.15.1:** tujuh belas kesalahan pada efek, suara, fisika, dan gambar dibuktikan dulu dengan tes yang gagal, lalu diperbaiki. Daftarnya ada di CHANGELOG.
- **Garis lemparan:** tes melepas tombol tepat saat garis berganti warna dan memastikan sepatunya kena, juga saat ada payung dan motor pengawal.
- **Sentuhan:** tes menekan tombol dengan sentuhan sungguhan dari Godot. Klakson bisa dibunyikan dengan jari kedua sambil menahan Lempar.
- **Ukuran layar:** tombol dan panel tidak keluar layar dan tidak bertumpuk di 900x1600, 1080x2400, 1600x2560, dan 2136x3200 (Xiaomi Pad 7).
- **Tampilan:** semua layar dilihat lewat tangkapan layar dengan Vulkan. Permainan juga dilihat dengan OpenGL, cadangan untuk ponsel tanpa Vulkan.
- **APK:** APK debug arm64 berhasil dibuat dan tanda tangannya sah. 
- **Emulator Android 13 (versi 0.8.0, belum diulang sejak itu):** APK yang sama untuk prosesor x86_64 terpasang dan jalan dengan Vulkan. Menu, cerita, pilihan sepatu, tahan tombol, dan satu lemparan dicoba dengan sentuhan. Emulatornya sangat lambat karena tanpa percepatan, jadi FPS tidak bisa dinilai. Cahaya diperbaiki setelah percobaan ini dan hasilnya baru dilihat di komputer.
- **Tanpa Henti:** pemain simulasi pemula rata-rata kena 6 kali, yang mahir 10 kali.
- **Kesulitan level di Thamrin:** pemain simulasi memainkan sembilan level, masing-masing 40 kali. "Pemula" meleset rata-rata 0,30 detik dan 8% tenaga, "mahir" 0,12 detik dan 3,5%. Ini perkiraan, belum diuji dengan pemain sungguhan.

| Level | Pemula menang | Mahir menang |
|---|---|---|
| 1 | 100% | 100% |
| 5 | 95% | 100% |
| 8 | 100% | 100% |
| 11 | 82% | 100% |
| 14 | 65% | 97% |
| 16 | 60% | 100% |
| 18 | 60% | 97% |
| 20 | 55% | 95% |

Simpang lain diuji di level 5, 14, dan 20. Tiap angka dari 40 permainan simulasi, ditulis pemula / mahir:

| Simpang | Level 5 | Level 14 | Level 20 |
|---|---|---|---|
| Senayan | 100% / 100% | 42% / 72% | 42% / 95% |
| Simatupang | 100% / 100% | 70% / 97% | 32% / 77% |
| Pancoran | 97% / 100% | 45% / 95% | 42% / 97% |
| Harmoni | 97% / 100% | 67% / 97% | 50% / 97% |

- **Ukuran kendaraan:** tes mencocokkan panjang, lebar, dan tinggi Alphard dan Camry, serta panjang dan jarak roda K 1600 B, dengan ukuran asli dan dengan aturan permainan.
- **Asongan:** tes memastikan keduanya berkeliaran acak, terlihat dari semua barisan, tidak masuk ke jalur rombongan, dan tidak menembus motor. Sepatu yang mengenai pedagang mengurangi skor dan memutus kombo, lemparan tinggi lewat di atasnya, dan garis tidak menyala selama ia menghalangi.

## Belum diverifikasi

- **Efek suara belum didengar orang.** Tes memeriksa suara mana yang berbunyi, kapan, dan bahwa semuanya di bawah klakson. Enak tidaknya harus didengar di ponsel.
- **Beban grafis.** Dalam kualitas Tinggi satu gambar di level 12 memakai sekitar 970 ribu segitiga dan 430 panggilan gambar (0.14.1: 920 ribu dan 540). Peta bayangan kini 4096 piksel di Tinggi, dan berkas cahaya, udara panas, serta blur film menambah kerja per piksel. FPS di ponsel belum diukur. Kalau tersendat, turunkan kualitas di Pengaturan: di Rendah semua efek itu mati.
- Pemasangan dan permainan di ponsel atau tablet Android sungguhan.
- FPS, suhu, dan pemakaian baterai. Satu pandangan jalan di layar persiapan level 7 berisi sekitar 360.000 sampai 470.000 segitiga dan 250 sampai 370 gambar. Resolusi 3D sekarang lebih tinggi dari versi sebelumnya, jadi ini perlu diuji di tablet.
- Suara lewat pengeras suara ponsel.
