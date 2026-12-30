# TOT-TOT WUK-WUK v0.6.2 — Tujuan Misi dan Service Rush
26 Desember 2026 | Godot 4.8 / GDScript · Aset Blender 4.3.2
 
## Keputusan desain
Hanya dua mode produksi: Ambulans dan Patwal. Masing-masing memiliki 20 level. Ambulans menuju **RS HARAPAN — IGD / Serah Terima**; Patwal menuju **POS LAYANAN KOTA — Area Tiba**. Keduanya adalah fasilitas fiktif. Jalan utama tetap memakai mesh OSM yang sebelumnya diaudit; ekstensi percabangan dan fasilitas adalah geometri orisinal fiktif setelah batas mesh jalan utama, bukan rekonstruksi lokasi rumah sakit/gedung dunia nyata. Jangan mengubahnya menjadi navigasi atau tindakan pengawalan sungguhan.
 
### Mekanik baru
- Level mulai pada posisi berbeda di ruas utama, dengan jarak trunk seperti v0.6.1. Pemain melanjutkan misi, melihat signage gedung dan percabangan fisik, mengarahkan kendaraan menuju akses kiri yang terpisah secara kontinu; kamera dan tangan/kemudi tetap ikut gerak. Pilihan cabang diputuskan berdasarkan posisi kendaraan saat melewati junction, tanpa teleport atau perpindahan kamera palsu. Sein kiri tetap relevan; tanpa sein safety berkurang.
- Akses masuk bukan sekadar garis akhir: aspal, garis tepi, percabangan, area pejalan kaki, zona tiba bercat, kanopi, pilar, jendela, signage nama fasilitas, pencahayaan. Aset kedua tujuan berbeda tetapi memakai akses yang sama.
- Setelah berbelok, petunjuk perjalanan menunjukkan akses saat ini. Tujuan selesai hanya ketika kendaraan berada pada zona tiba yang ditentukan, melambat hingga hampir diam dan bertahan sebentar di zona. Tidak ada kelulusan hanya karena total jarak tercapai. Salah cabang, melewati zona tanpa berhenti, deadline atau safety/condition tidak cukup = gagal tanpa medali/unlock.
- NPC, tombol cue, response campuran, arus biasa, gas/rem, indikator, klakson, kamera, spion, pausing dan failure tetap mengikuti v0.6.1. Di jalan utama chevron hanya status lajur saat ini; setelah akses terpisah, chevron menunjukkan kelanjutan akses fiktif yang dipilih, bukan prediksi jalur orang lain. Tidak ada bonus menghalangi atau memaksa kendaraan membuka ruang.
- HUD menampilkan nama fasilitas, jarak tersisa, arahan kontekstual "BELOK KIRI" dan "BERHENTI DI…", jumlah respons/passing informatif dan countdown. Ketika tiba, HUD menampilkan TIBA, bukan jarak sebagai syarat sukses.
 
## Rute dan volume
Model akses baru 82.418 m di sepanjang kurva, menambah 26 detik budget atas level v0.6.1. Koordinat station adalah meter game di sistem proyeksi mesh lokal; tidak dipakai untuk prosedur nyata. Rute final diukur relatif pusat bay, tetapi berhenti di dalam kotak tiba sudah sah. Jarak yang dilalui aktual bisa sedikit kurang dari target tengah bay. Awal ruas untuk L1 berjarak trunk 120 m dan L20 330 m.
 
| Mode | L1 | L20 |
|---|---:|---:|
| Ambulans | 202.418 m / 62 s | 412.418 m / 104 s |
| Patwal | 202.418 m / 63 s | 412.418 m / 106 s |
 
## Bukti aktual Godot
F5/menu → pilihan mode → level → spawn → cue aktif → kendaraan bergerak independen → belok ke akses → rem → tiba. Empat run headless dengan input QA sintetis mencapai bay dan berhenti, tanpa benturan; pause, gerak, HUD dan posisi player diperiksa. 
 
| Mode | Level | Waktu | Jarak aktual | Safety/kondisi | NPC memberi ruang / tetap | Medali |
|---|---:|---:|---:|---:|---:|---|
| Ambulans |1|37.15 / 62 s|201.11 m|100/100|5 / 1|Perak|
| Ambulans |20|83.42 / 104 s|411.16 m|100/100|2 / 6|Perunggu|
| Patwal |1|27.38 / 63 s|201.16 m|100/100|5 / 1|Emas|
| Patwal |20|83.23 / 106 s|411.11 m|100/100|2 / 7|Emas|
 
Semua empat berhenti di kotak tiba, kecepatan akhir kurang dari 0.65 m/s (game criterion). Hasil tidak identik untuk seluruh seed; jangan klaim 40 kombinasi level atau perangkat Android telah diuji.
 
Probe aktual untuk kedua mode: salah jalan setelah fork gagal walau distance sudah di atas target, lewat bay pada kecepatan bukan berhenti gagal, expiry gagal, tidak membuka level. Probe geometry: posisi kontinu waktu memilih cabang, sudut kurva nyata, posisi di luar zona dan kecepatan tinggi tidak meluluskan, berhenti di zona memenuhi syarat. Asset verify: file GLB akses, kotak tiba, bangunan, kanopi dan teks nama sudah ada; geometri jalan lama OSM tervalidasi ulang. 
 
## Aset dan file
- source/build_destinations.py menghasilkan tiga Blender editable dan tiga GLB; source/destination_access.blend, hospital_destination.blend, service_destination.blend. Teks signage berupa mesh; original asset. Tempatkan di koordinat lokal menurut data/destinations.json.
- scripts/destination_route.gd: fork, centerline dan arah, status tiba/gagal, gating evaluasi skor.
- scripts/main.gd: asset v0.6.2, player physical position, lane rebasing, traffic through extension, gate completion, HUD/labels/chevron dan tes integrasi.
- scripts/session.gd: konfigurasi misi aktual termasuk target/budget, legacy QA tetap terisolasi; catatan best time produksi baru terpisah karena jarak berubah; unlock lama dipertahankan.
- scripts/traffic_model.gd: batas scene opsional; scripts/hud.gd, mode_menu.gd, level_menu.gd.
- data/destinations.json; project v0.6.2; tests/check_destination.py dan logs v062.
 
## Ulang tes
```bash
godot --headless --editor --import --path . --quit
python tests/check_destination.py
python tests/check_mesh.py
for mode in ambulans patwal; do
  godot --headless --path . -- --level-audit --destination-audit --$mode
  godot --headless --path . -- --level-audit --destination-audit --$mode --level20
  godot --headless --path . -- --level-audit --destination-audit --$mode --wrong-route
  godot --headless --path . -- --level-audit --destination-audit --$mode --overshoot
  godot --headless --path . -- --level-audit --destination-audit --$mode --fail
done
```
 
## Claude Code — tahap produksi berikutnya
1. Extract full Run Project; overlay Destination Patch to an existing v0.6.1 checkout; earlier v0.5.3 world/vehicle Blender sources and v0.6 Mode Patch remain valid. Keep source/.gdignore. Do not replace user Git work.
2. Jalankan 40 level × beberapa seed, validasi save/progres, signal, rem, collision, wrong turn, overshoot dan timeout. Uji pemain manusia; audit QA bukan rekomendasi manuver dunia nyata.
3. Polish true Godot GPU rendering: material PBR asphalt/access and facade, contact shadow, sign readability, canopy lights, mirrors, steering, rainy night; test actual Android device and orientation. Access currently a fictional 3D branch following its centerline rather than fully free-roam intersections. Future expand safe fictional connector network without claiming survey geometry. 
4. Rekam capture gameplay sebenarnya untuk Reels setelah GPU tersedia. Offline visualization (jika digunakan) harus dilabeli sebagai animasi dari aset asli, bukan live Godot/APK. Jangan klaim hyperrealism produksi dari preview.
