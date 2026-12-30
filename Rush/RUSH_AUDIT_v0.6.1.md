# TOT-TOT WUK-WUK v0.6.1 — Service Rush
Revisi keputusan Habil, 26 Desember 2026. Godot 4.8 stable headless.
 
## Ruang lingkup terkini
Menu produksi **hanya Ambulans dan Patwal**, masing-masing 20 tahap. Arcade diparkir (source dan save lama tidak dihapus), tidak bisa dipilih pada menu maupun lewat Session produksi. Tidak ada mode Rakyat lama yang dapat menghalangi rombongan. Semua aset jalan, kendaraan, kamera dan kontrol sebelumnya dipertahankan. Dunia layanan adalah simulasi fiktif; tidak ada data, instruksi, atau prosedur operasional pengawalan nyata.
 
### Siklus permainan
- Timer berjalan sejak spawn. Pemain dengan kontrol gas/rem, kemudi/stang dan sein menghadapi lalu lintas bergerak di depan/belakang. Tekan ikon lampu peringatan untuk mengaktifkan cue audio dan lampu dalam game.
- NPC biasa memiliki respons acak independen yang dihasilkan saat sesi dimulai. Sebagian memilih tetap mengikuti arus, sebagian menawarkan ruang apabila kondisi lalu lintas simulasi mengizinkan. Respons yang terhalang menunggu; tidak memaksa, tidak teleport, dan tidak membeku ketika cue dimatikan di tengah animasi yang sudah dimulai.
- NPC tidak memilih lajur berdasarkan rencana pengawalan/target pemain. Simulasi menggunakan state dan jarak abstrak internal game saja. NPC lain terus bergerak, sehingga ruang dapat terisi kembali. Pemain tetap bertanggung jawab menghindari benturan. Chevron hijau hanya menunjukkan lajur saat ini yang kosong dan kuning kondisi NPC yang sudah berada di samping. Tidak ada proyeksi lintasan, arahan memotong kendaraan, atau reward menghalangi.
- HUD menampilkan jumlah NPC yang sudah memberi ruang, yang tetap, dan kendaraan biasa yang dilalui secara aman; metrik terakhir bersifat informatif, bukan sumber skor. Timer kritis berubah warna. Peringatan aktif tidak otomatis menjamin jalan kosong. Menyalakan/mematikan cue berulang tidak mengacak ulang respons NPC.
- Skor/medali didasarkan pada penyelesaian aman sesuai deadline, kondisi, dan stabilitas pasien fiktif, bukan jumlah orang dipaksa menepi. Stabilitas pasien adalah angka permainan, bukan prediksi klinis. Kontak tetap merugikan safety/condition dan bisa menggagalkan misi. Pause menghentikan jam, audio, dan respons NPC.
 
| Mode | L1 sebelum → sekarang | L20 sebelum → sekarang |
|---|---:|---:|
| Ambulans | 120 m, 62 → 36 detik | 330 m, 97 → 78 detik |
| Patwal | 120 m, 58 → 37 detik | 330 m, 92 → 80 detik |
 
Kepadatan 12 hingga 38 kendaraan; cuaca/siang/malam dari stage lama. Waktu dan probabilitas adalah balancing fiktif, bukan nilai dunia nyata. Level 20 lebih ketat dan beberapa seed dapat memerlukan pengulangan; difficulty manusia belum tervalidasi.
 
## Bukti runtime
Tes benar-benar masuk dari menu, pilih level, aktifkan ikon cue via input HUD, jalankan fisika dengan NPC bergerak serta pause/resume. Controller QA menjaga arus biasa; tidak menyimulasikan tindakan paksa terhadap kendaraan. 
 
| Mode | L | Tiba | Deadline | NPC memberi ruang | NPC tetap | Kendaraan biasa dilalui | Safety/kondisi | Medali |
|---|---:|---:|---:|---:|---:|---:|---|---|
| Ambulans |1|20.45 s|36 s|3|1|1|100/100|Perak|
| Ambulans |20|60.95 s|78 s|2|8|4|100/100|Perunggu|
| Patwal |1|26.90 s|37 s|5|1|1|100/100|Emas|
| Patwal |20|78.13 s|80 s|2|5|1|100/100|Perunggu|
 
Pada pengujian awal Patwal L20, deadline 76 detik gagal pada jarak ~319 m tanpa benturan. Deadline disesuaikan menjadi 80 detik, kemudian ulang dari spawn lulus dengan sisa sekitar 1.87 detik. Ini bukti balancing test input, bukan jaminan untuk seluruh seed/pemain. Uji timeout kedua mode tidak memberi medal/unlock. Uji fixture: tanpa cue tidak merespons; NPC yang tetap tidak pindah; tujuan terisi menunggu; setelah ruang tersedia, perubahan lajur selesai secara bertahap; cue OFF setelah komitmen tetap selesai jika ruang cukup; variasi antar-seed dan anti-reroll teruji. Menu produksi hanya membangun dua tombol dan Session menolak Arcade/Rakyat.
 
## Reproduksi
```bash
godot --headless --editor --import --path . --quit
godot --headless --path . -- --rush-menu-audit
python tests/check_levels.py
for mode in ambulans patwal; do
  godot --headless --path . -- --level-audit --rush-audit --$mode
  godot --headless --path . -- --level-audit --rush-audit --$mode --level20
  godot --headless --path . -- --level-audit --rush-audit --$mode --fail
done
```
 
## File perubahan
- scripts/courtesy_flow.gd: NPC state idle → pending → stay/waiting → moving → yielded.
- scripts/main.gd: flow pada kedua mode, count informatif, HUD, pause, tes integrasi, rekaman statistik.
- scripts/session.gd dan mode_menu.gd: produksi hanya dua mode; legacy dipertahankan untuk pengujian.
- scripts/hud.gd: display rush, peringatan kritis, count respons.
- data/levels.json: deadline lebih ketat. project.godot: v0.6.1.
 
## Prioritas Claude Code
1. Uji semua 40 tahap lintas banyak seed, including pemain manusia; pastikan collision spacing dan visual NPC konsisten. Seed QA deterministik, produksi beragam. Uji timeout, perubahan cue, benturan, pause, orientasi, save. Poles pergerakan NPC dan indikasi respons tanpa menambah arahan agresif, lalu test perangkat Android.
2. Capture **gameplay Godot asli**: menu, aktivasi cue, beberapa NPC bergerak sukarela dan tetap; player menjalankan misi dengan aman, timer kritis, penyelesaian atau gagal. Tidak lagi menggunakan montage Arcade atau video offline sebagai bukti gameplay. Render dari Godot GPU yang mampu, 1080×1920 native/landscape, dengan audio asli dan HUD.
3. Gunakan Blender source v0.5.3 World/Vehicles + v0.6 Mode Patch untuk art; interior ambulans dan kendaraan masih perlu production quality. Tidak ada klaim hyperrealistic final/APK dari headless.
