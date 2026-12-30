# TOT-TOT WUK-WUK v0.6.3 — Original OSM Service Rush
**26 Desember 2026 • Godot 4.8 • Blender 4.3.2 • hasil QA nyata headless**
 
## Keputusan Habil
Dua mode aktif, Ambulans dan Patwal, masing-masing 20 level. Arcade tetap nonaktif. Implementasi hanya Dynamic Incident dan Patient Care Challenge; tidak menambahkan Mission Chain, bahan bakar atau reputasi. Target misi berupa fasilitas terlihat, bukan mencapai distance saja. Tantangan adalah time trial: kondisi kendaraan, stabilitas/kenyamanan pasien fiktif, countdown, respons NPC tidak seragam, memilih ruang yang benar-benar tersedia di simulasi, mematuhi sein, dan tiba/berhenti di tujuan. Kendaraan dan misi fiktif; tidak ada penargetan, pemaksaan atau reward menghalangi rombongan/layanan nyata.
 
## OSM asli, rute dan sumber
Data aktual diambil dari [OpenStreetMap API bbox map download](https://wiki.openstreetmap.org/wiki/API_v0.6#Retrieving_map_data_by_bounding_box:_GET_/api/0.6/map) pada 26 Desember 2026. Dua bbox publik dipilih untuk koridor Jakarta yang telah digunakan sebelumnya. Jalur Cawang–Pluit yang dipilih sekarang memuat **percabangan keluar nyata**: way 28197273 dan 1249938305 tersambung ke way 1252888130 (Jalan Jenderal Gatot Subroto). Fork merupakan node 309716308, bukan junction buatan di tengah ruas. Geometri projected lokal disimpan dalam data/osm_corridor_v063.json; cara proyeksi, way IDs, original lat/lon, sumber dan fixture ada di sana; data/osm_corridor_v063.geojson dapat dibuka di GIS. © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), ODbL 1.0. 
- Cabang exit terhubung secara topologis; numerik vertex mesh exit vs OSM max residual 0.000028 m (proyeksi/mesh math, bukan klaim akurasi survei).
- Main road/reverse/actual exit/surface road dibangun dari OSM centerline. Sebagian lane count/width game dan gedung kota masih ilustratif, bukan model survei 100%. Road tag tersimpan untuk produksi berikutnya. Area privat terakhir dan fasilitas RS HARAPAN / POS LAYANAN KOTA **fiktif**, bukan lokasi sungguhan. Tidak ada rute keluar tol fiktif yang diklaim sebagai OSM; cabang lama hanya retained legacy asset.
- Peta inset diturunkan dari centerline yang sama dengan fisika dan mesh, termasuk path nyata serta private forecourt (warna terpisah). World uses original Blender assets; existing city buildings are approximate art. 
- Panjang akses ke titik pusat bay 315.58 m. Start level bergeser sesuai panjang trunk, tujuan fisik tetap; kendaraan harus mengambil cabang dan berhenti di area tiba. Wrong route/overshoot/timeout/crash menyebabkan gagal tanpa unlock.
 
| Mode | L1 target / deadline | L20 target / deadline | Kendaraan awal L1 → L20 |
|---|---:|---:|---:|
| Ambulans | 435.58 m / 102 s | 645.58 m / 144 s | 13 → 40 (12/38 basis + 1/2 insiden) |
| Patwal | 435.58 m / 103 s | 645.58 m / 146 s | 13 → 40 (12/38 basis + 1/2 insiden) |
 
Level rendah clear, lebih sedikit kendaraan; level tinggi beragam kondisi cuaca dan respons, L20 malam hujan deras. Timer menunjukkan waktu berjalan, waktu tersisa, personal best, dan perayaan rekor, bukan poin memaksa perilaku NPC. Uji waktu ini merupakan nilai game fiktif.
 
## Dynamic Incident
- scripts/dynamic_incident.gd: seeded generator memilih kendaraan mogok atau pekerjaan jalan, posisi dan lane biasa dalam game, satu event di level rendah dan hingga dua mulai level 12. Penempatan cek ruang antar NPC. Vehicle benar-benar berhenti sebagai actor model van/truck, dilengkapi cone Blender dan signage. NPC lain mengikuti arus dan menghormati collider; event vehicle tidak ikut bergerak menepi ketika cue aktif. 
- NPC memiliki respons acak seed-controlled terhadap cue game. Sebagian menepi sukarela jika swept gap aman, sebagian tetap, sebagian menunggu ruang. Bukan prediksi kendaraan nyata. Cuaca stage menengah dapat berubah antar sesi dan memengaruhi tampilan. 
- Player menggunakan kemudi, gas/rem, sein/pause, kamera/spion dan lampu peringatan asli game. Available space dapat berubah. Chevron hijau/kuning hanya status lajur saat ini/adjacent occupancy; akses tujuan dipandu setelah dipilih, bukan instruksi menyalip atau menutup kendaraan lain.
- Benturan pemain memang memungkinkan; safety dan kondisi turun, progress tidak bertambah pada tick kontak. Pemain harus menjaga safety.
 
## Patient Care Challenge
- scripts/patient_mission.gd: stabilitas fiktif sebelumnya hanya countdown. Kini mode tujuan menambahkan comfort (0–100) dengan penalti abstrak waktu pengereman/perubahan input dan guncangan; kondisi cuaca juga memengaruhi rumus kecil. Pemulihan perlahan saat gerak tenang. HUD NYAMAN / GUNCANGAN. Time/stability dan comfort memengaruhi skor/medali. Tidak mengklaim model klinis, prognosis pasien atau petunjuk mengemudi nyata.
- QA membuktikan dua pasien fiktif pada waktu sama, input kasar menghasilkan comfort dan stability lebih rendah dibanding input halus; identik pada kedua role pengujian. Tetap harus sampai sebelum deadline dan berhenti, bukan sekadar angka meter. 
 
## Debug: masalah yang benar-benar ditemukan, bukan klaim kosong
1. Audit v0.6.2 pertama: 35/40 memenuhi kriteria ketat; 5 Patwal seed memiliki sampled NPC body overlap (L1, 3, 11, 15, 19), dua run player kontak. Perbaikan Traffic + YieldEvent menggunakan lebar body dan swept corridor/committed NPC movement; pengecekan player juga width-aware. Kelima kasus itu diulang, 5/5 lulus dengan nol sampled overlap.
2. v0.6.3 OSM + dynamic incident initial matrix: 39/40 tiba aman; Ambulans L19 mengalami kontak saat controller QA mencoba perpindahan. Mode gagal dengan benar tanpa progress. Controller QA diperbaiki agar tidak menganggap jalur kosong ketika body/corridor masih terisi dan tidak terkunci di depan NPC berhenti. Retest L19 lulus.
3. Matrix kedua 39/40: Ambulans L1 kontak dengan sedan yang sedang berpindah (center spacing lama pada controller QA 1.6 tidak cukup untuk body width). Controller mengikuti lebar/corridor aktual, L1 dan L19 diulang dan lulus. **Ini perbaikan pengujian input, bukan sistem auto-drive yang dipaksakan ke player.**
4. Gating destination saat deadline/kondisi gagal, record service hanya dinyatakan jika save berhasil, deadline tepat konsisten, rekor dan level completion tidak memicu ganda perayaan. Best time versi rute lama terpisah dari rute OSM baru (progress unlock tetap).
 
## Hasil akhir yang terverifikasi
**40/40** kombinasi level/mode dari menu+spawn sampai bay, 204.492 physics ticks. Ditambah **4/4** endpoint dengan seed berbeda, 22.445 ticks. Total final 226.937 ticks; tidak ada NPC body overlap pada sampel QA berkala, tidak ada kontak player di run yang lulus. Tidak mengklaim exhaustive semua seed atau collision-free pada tiap frame di masa depan. Failure probe aktual kedua mode mencakup collision rollback, wrong fork, overshoot dan expiry. Regresi input gas/rem 30/60/120 Hz, prioritas rem, multitouch, camera, pause, menu, smoke, traffic following dan dua POV lulus.
 
| Mode | Level | Waktu game / batas | Kondisi/Safety | Comfort | Jumlah actor | Medali |
|---|---:|---:|---|---:|---:|---|
| Ambulans |1|69.95 / 102 s|100 / 97|97.32%|13|Perak|
| Ambulans |20|109.82 / 144 s|100 / 96.77|89.41%|40|Perunggu|
| Patwal |1|69.80 / 103 s|100 / 97|—|13|Emas|
| Patwal |20|111.23 / 146 s|100 / 97|—|40|Emas|
 
Bukti lengkap tests/matrix_v063_release.csv, tests/matrix_v063_altseed.csv, logs per level, matrix awal dan retest. Semua test run memakai user:// terpisah dan QA seeded, bukan perangkat Android.
 
## File untuk Claude
- data/osm_corridor_v063.json, .geojson, destinations_osm.json: data asli, geometry projection, jalur turn/akses fiktif, mesh mapping.
- source/extract_osm_corridor.py (dua XML bbox resmi), source/build_osm_corridor.py, source/osm_corridor_v063.blend, source/incident_cone.blend, source/build_destinations.py, source/hospital_destination.blend dan service_destination.blend; original Blender editable assets. GLB runtime sesuai file ini.
- scripts/destination_route.gd, road.gd, dynamic_incident.gd, patient_mission.gd, courtesy_flow.gd, yield_event.gd, traffic_model.gd, main.gd, session.gd, level_menu.gd, hud.gd, service_mission.gd, level_progress.gd. 
- Menu normal hanya 2 mode; legacy test-only routes dipertahankan untuk regressions. 
- Baca CLAUDE.md. Ekstrak runtime baru atau overlay patch kumulatif pada v0.6.1; source Blender world/vehicles sebelumnya tetap valid. 
- Video Reels 300 s terpisah, render 3D offline dari aset project. Berisi new OSM route dan fitur dynamic/care, termasuk ilustrasi fitur pada ruas OSM sebelumnya; bukan live Godot gameplay. Sumber render di ZIP terpisah.
 
## Reproduksi
```bash
godot --headless --editor --import --path . --quit
python tests/check_osm_corridor_v063.py
python tests/check_levels.py
MATRIX_WORKERS=4 bash tests/run_destination_matrix.sh tests/retest
python tests/collect_matrix.py tests/retest tests/retest.csv
for mode in ambulans patwal; do
 for flag in --collision --wrong-route --overshoot --fail; do
   godot --headless --path . -- --level-audit --destination-audit --$mode $flag
 done
done
```
 
## Pekerjaan lanjutan
Uji pemain manusia & device Android GPU, multi-seed seluruh 40 tahap, subdivisi lane topology/tag/grade separation OSM yang lebih lengkap, tekstur, bay dan tubuh kendaraan hyperrealistic via Blender. Pastikan native capture Godot 1080×1920/landscape, performa mobile, audio dan controls sebelum mengklaim APK/production-grade. Tahap berikutnya boleh membuat rute alternatif tambahan berdasarkan OSM graph yang terverifikasi; versi ini memakai satu actual exit dan alternatif **lajur** di ruas yang sama, sehingga tidak mengklaim arbitrary city rerouting. Hindari petunjuk atau prediksi real convoy/persona dan jangan reward forced passage.
