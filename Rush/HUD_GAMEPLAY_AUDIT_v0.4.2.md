# TOT-TOT WUK-WUK v0.4.2 — Icon HUD & dua mode
26 Desember 2026 | Godot 4.8 | Kelanjutan v0.4.1 (kamera, touring bagger fiktif).

## Tujuan desain
Kontrol sebelumnya berbentuk lingkaran besar dengan label berulang. Ganti menjadi 23 glyph SVG orisinal: chevron kemudi, grip gas dan tuas rem pada motor, pedal gas dan pedal rem pada mobil, dua panah sein, terompet klakson, lampu peringatan, kamera, rumah, suara, pause/play, rotasi, bantuan, ulang, statistik rute/waktu/perisai/trofi.
- HUD gameplay memakai ikon saja untuk tombol. Bentuk visual squircle transparan kecil, tanpa lingkaran border atau tulisan. Area sentuh tetap lebih luas dari ikon. Warna aktif: mint gas, merah rem, kuning sein/peringatan. Tidak ada kartu teks.
- Ikon kamera memutar 3 posisi sebelumnya; 3 titik kecil menunjukkan pilihan. Ikon tanda tanya menjelaskan kontrol; opsi bantuan cukup dipakai bila diperlukan.
- Angka kecepatan motor POV adalah Label3D pada layar instrumen bagger, lengkap km/h; analog gauge dan kecepatan dihitung dari state yang sama. Tidak ada angka yang mengambang di atas tangki. Kamera eksternal (serta mobil jika tanpa layar digital fisik) menampilkan angka kecil bersama telemetri kiri atas.
- Portrait dan landscape mempertahankan area sentuh gas/rem, kemudi dan dua sein independen. Mute dan pause memperbarui ikon; HUD tidak memulai simulasi ulang.
- Screenshot referensi merupakan compositing ikon pada render Blender, bukan tampilan GPU Godot. Verifikasi keterbacaan label 3D dan ukuran sentuh pada perangkat Android tetap wajib.

## Gameplay: perbedaan mode
### PATWAL — misi layanan fiktif
Tujuan utama: menuntaskan perjalanan layanan fiktif dengan aman dan tepat waktu.
- Vertical slice: tujuan 280 m dan batas waktu 80 detik, nilai gameplay sintetis. Kedatangan sebelum timer habis saja tidak cukup. Safety minimal 80% dan kondisi kendaraan minimal 75%; tabrakan biasa langsung merusak kondisi/safety dan memicu kegagalan bila ambang terlampaui.
- Skor akhir saat misi berhasil: safety × 10 + kondisi × 5 + waktu tersisa × 2; tidak ada skor untuk kecelakaan, menerobos lalu lintas secara paksa, merintangi pihak lain, atau mengincar kendaraan.
- Jumlah kendaraan umum fiktif yang dilalui tanpa kerusakan adalah statistik ringkasan terpisah (unik, hanya NPC lalu lintas biasa). Bukan pengali skor, target, peringkat, atau panduan manuver. Armada latar fiktif dikecualikan. Rekor misi adalah waktu penyelesaian terbaik yang memenuhi syarat keselamatan.
- Contoh: selesai 60 detik, safety/kondisi 100% => 1.540 poin. Melanggar syarat => misi gagal, skor 0. Statistik kendaraan hanya muncul di akhir.

### RAKYAT — endless-distance style
Target utama: rekor jarak berkendara aman dalam lalu lintas yang berubah. Meter dihitung selama safety >=80% dan kondisi >=75%. Setelah melewati ambang kurang aman, jarak valid tidak bertambah; rekor tersimpan untuk jarak yang valid saja.
- Tantangan: lalu lintas padat, rem mendadak NPC, kemudi, sein, perhatian pada jalan; benturan dan pelanggaran mengurangi safety dan kondisi kendaraan.
- Prototipe sekarang adalah segmen finite maksimal 350 m. Untuk mode perjalanan lebih jauh, perlu sambungan ruas OSM umum/streaming yang diverifikasi. Jangan menyebut build ini endless aktual. Rekor tiap mode terpisah, tetap ada confetti ketika valid.
- Tidak ada skor untuk mengganggu/menahan rombongan, tabrakan, atau menghalangi pengguna jalan nyata.

## Hasil pengujian
Tool: Godot 4.8 headless. PASS:
- `--hud-audit --warga` dan `--hud-audit --patwal`: 23 aset ikon, hitbox tidak tumpang tindih pada 720×1280 dan 1280×720, touch multi input, kamera, angka fisik motor mengikuti speed, visibility, skor independen.
- Kedua `--camera-audit`, kedua `--dual-mode-audit`, `--switch-audit`, `--gameplay-audit` (10 kategori), dan `--smoke`.
- Log tersedia di tests/*_verified_v042.txt.
- Belum diuji pixel di GPU, APK Android, sensor orientasi, latency touch aktual, atau full rute/dense traffic. Jangan klaim hyperrealistic final.

## Claude Code prompt
Buka project Godot v0.4.2 dan baca CLAUDE.md. Pertahankan icon-only HUD, callback action_state, kontrol multitouch, tiga mode kamera dan logika skor terpisah. Jalankan seluruh regression test; baru kemudian uji Label3D speedometer di posisi mata rider pada device portrait/landscape. Perbaiki offset atau clipping label secara visual. Lanjutkan optimisasi scene/PBR dan ekspansi public-road streaming tanpa mencampur logika gameplay mode.
