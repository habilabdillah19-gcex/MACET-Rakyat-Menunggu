# Changelog

## 0.5.0 (belum dirilis)

- Tombol **Klakson**: rombongan mengerem sekitar 2 detik. Jatahnya tiga kali per level.
- Tiga jenis sepatu, dipilih sebelum mulai dan diingat: sneakers (seimbang), sandal jepit (+3 lemparan, tapi kecil), sepatu bot (tembus payung dan lebih besar, tapi -1 lemparan dan tenaga cepat naik).
- Mobil target menjadi sedan hitam fiktif, supaya tidak mengarah ke pejabat mana pun. Batas kena, atap, dan payung mengikuti tinggi sedan.
- Mobil warga jenis SUV menjadi merah agar tidak tertukar dengan target.
- Dua motor pengawal di jalur belakang dan penonton di trotoar. Hanya pemandangan, tidak memengaruhi aturan.
- Warna baru krem, merah cabai, dan kuning. Font baru Bungee dan Archivo.
- "HIT!" dan "TEPAT!" kini dengan sinar berputar, huruf melompat, konfeti, dan lencana kombo.
- Layar yang lebih tinggi dari 9:16 mendapat langit tambahan, bukan jalan yang terpotong.

## 0.4.0 (belum dirilis)

- Mekanik baru: tahan untuk tenaga, lepas untuk melempar sepatu. Lintasan terlihat saat menahan.
- Sasaran sekarang mobil pejabat fiktif yang bergerak. Kena menampilkan "HIT!", masuk lewat atap menampilkan "TEPAT!".
- Ini menggantikan aturan handover bahwa sasaran hanya ikon layar dan lokasinya fiktif, atas permintaan pemilik ide.
- 20 level disusun ulang: jarak 12 sampai 30 m, laju 4,2 sampai 8,5 m/s, lalu dua arah, mobil warga, laju berubah, payung, dan bus.
- Lokasi: simpang Thamrin–Kebon Sirih dari data peta terbuka, 52 gedung, pohon, marka, dan rambu.
- Semua model diganti: mobil, bus, motor, pengendara, pejalan kaki, kokpit, dan sepatu. Tekstur dari foto, langit HDR.
- Adegan cerita memakai kota dan mobil yang sama.

## 0.3.0 (belum dirilis)

- Project Unity 6.3 LTS dari import kit handover.
- Controller starter dipecah menjadi alur game, cue, skor, simpanan, dunia, HUD, dan cerita.
- 20 level berbasis data, layar pilih level, hasil, jeda, dan simpanan lokal.
- Adegan cerita di scene terpisah, dengan tombol lewati dan jeda saja.
- Kendaraan latar kini melaju satu arah. Di starter, kendaraan bergerak maju mundur.
- Arah matahari diubah agar gedung di depan pemain terkena cahaya.
- Setang motor pemain dari pratinjau Blender kini menjadi model game.
- Tes aturan game tanpa Unity, serta CI untuk tes Unity dan APK debug.
