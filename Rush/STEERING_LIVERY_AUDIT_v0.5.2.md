# TOT-TOT WUK-WUK v0.5.2 — Kemudi analog & aksen visual
26 Desember 2026 | Godot 4.8 | Melanjutkan v0.5.1, tanpa mengubah 20 level, sistem medali, objective dan scoring.
 
## Kontrol analog
- Patwal: satu ikon stang, bukan dua panah. Rakyat: satu ikon setir. Keduanya di kiri bawah.
- Tekan bagian kiri/kanan atau geser secara horizontal melalui pusat. Input berupa nilai kontinu -1..+1 dengan dead zone, bukan tombol biner. Ikon ikut berputar sesuai nilai visual. Sentuhan gas/rem tetap independen. Lepas jari → input netral, animasi rig kembali netral secara halus; pause, rotasi, focus-out dan restart membersihkan input.
- Rig kemudi motor: pivot stang, grip, sarung tangan dan lengan dalam grup yang sama; yaw/roll visual mengikuti input yang sudah dihaluskan. Rig setir Carry: rim, spokes, palm/finger/thumb/forearm sekarang juga mengikuti pivot. Ini animasi rig rigid sementara, belum IK anatomis final. Keyboard tetap tersedia.
- Perpindahan kamera tidak mengubah input atau model lalu lintas. Implementasi menggunakan touch drag, bukan sensor accelerometer.
- Aset ikon asli tambahan handlebar.svg, steering_wheel.svg; 25 ikon total. Legenda bantuan disesuaikan.
 
## Aksen visual di kedua mode
- Putih mutiara, cobalt blue dan garis coral red sebagai palet kendaraan layanan **fiktif**, bukan replika identitas suatu unit resmi. Pita warna melengkung pada fairing, tangki, pannier motor, dan panel mobil layanan. Tidak memakai logo, nomor unit atau lambang resmi.
- Motor player dan NPC menggunakan aset satu desain berbagi palet; mobil layanan NPC diperbarui juga. Mode Rakyat tetap berkendara dengan Carry sipil; warna kendaraan layanan fiktif terlihat pada scene dan spion 3D yang berbagi world aktual. Mode Patwal melihat aksen motor pada bagian depan cockpit dan kamera eksternal. Sinyal peringatan yang sudah ada memberi refleksi warna di game, tanpa mengubah perilaku lalu lintas atau scoring.
- data/service_livery.json mendefinisikan palet. Aset: cruiser_cockpit.glb, escort_motor.glb, escort.glb, carry_cockpit.glb (rig tangan). Source generator dan Blender ada pada patch. source/escort_base.glb adalah basis mesh mobil layanan orisinal v0.5.1 untuk regenerasi.
- Preview render studio dan compositing gameplay adalah ilustrasi aset, bukan capture GPU atau Android. Modifikasi warna/rig adalah visual saja, bukan pengenalan kendaraan resmi atau instruksi dunia nyata.
 
## Audit dan uji
- check_livery.py: tiga GLB memakai material putih/cobalt/coral pada primitive mesh sungguhan.
- check_cruiser.py dan check_cabin.py: anchor+UV 2/3 spion fisik masih valid.
- --level-audit --livery-audit --warga/--patwal: empat aktor layanan fiktif memiliki ketiga warna; player Patwal memakai palet, player Rakyat tetap sipil; world antar-spion sama; camera toggle tidak mengubah posisi/jarak.
- --level-audit --steer-audit --warga/--patwal: satu analog steer, drag kiri/kanan, input terukur, gas independen, perubahan posisi/transform rig dan palm aktual, release neutral, dua orientasi.
- Regresi HUD, kamera, dual-mode, switch, gameplay 10 kategori, smoke, collision/logic, dan full-run stage 20 kedua mode lulus. Data 40/40 full-run terlampir dari audit v0.5.1; v0.5.2 menjalankan ulang endpoint 20 dan tes terkait di atas, bukan seluruh 40 ulang.
- GPU/device, touch ergonomics, IK dan material visual akhir perlu diverifikasi pada Android. Jangan mengklaim hyperrealistic final atau APK telah dibangun.
 
## Claude Code
Gunakan Run Project v0.5.2 atau terapkan patch di atas v0.5.1. Baca CLAUDE.md, pertahankan 20-stage dan score safety, livery fiktif konsisten, analog touch dan keyboard, kemudi 3D/hands yang diikat rig, tiga kamera. Jangan mengubah gameplay untuk mengejar realism visual. Uji entrypoints di atas lalu lakukan device playtest portrait dan landscape. 
