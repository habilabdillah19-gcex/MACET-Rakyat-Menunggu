# TOT-TOT WUK-WUK v0.4.1 — Bagger & Multi-camera
26 Desember 2026 | Godot 4.8

## Koreksi referensi
Infografik Habil menamai BMW K 1600 B. Foto lain menunjukkan beragam motor touring, bukan bukti bahwa semua kendaraan adalah K 1600 B. Gunakan satu aset touring bagger fiktif untuk game, terinspirasi model sipil generasi lama dari [BMW Motorrad Indonesia](https://www.bmw-motorrad.co.id/en/models/tour/k1600b/technicaldata.html).

| Spesifikasi pabrikan | Nilai |
|---|---:|
| Panjang | 2.470 mm |
| Lebar dengan spion | 1.000 mm |
| Tinggi | 1.300 mm |
| Wheelbase | 1.618 mm |
| Tinggi jok | 750 mm |
| Berat siap jalan standar | 336 kg |
| Berat total diizinkan (dengan muatan) | 560 kg |
| Kapasitas beban | 224 kg |
| Mesin | 1.649 cc, 6 silinder segaris |
| Daya | 160 hp pada 7.750 rpm |
| Torsi | 175 Nm pada 5.250 rpm |
| Transmisi | 6 percepatan |
| Tangki | 26,5 L |
| Ban | 120/70 ZR17 depan; 190/55 ZR17 belakang |

560 kg bukan berat kosong. [BMW Motorrad AS versi 2027](https://www.bmwmotorcycles.com/en/models/tour/k1600b/technicaldata.html) memiliki keluaran daya di RPM berbeda, massa siap jalan sekitar 344 kg dan layar TFT 10,25 inci; jangan mencampur generasinya. Model visual saat ini adalah interpretasi orisinal bergaya bagger analog generasi lama, bukan CAD, model 1:1, atau replika unit nyata. Angka tenaga tidak otomatis menjadi kecepatan/akselerasi arcade. NPC touring fiktif memakai varian mesh statis yang digabungkan dari aset orisinal; panjang NPC disesuaikan dengan footprint, tanpa perubahan perilaku atau rute.

## Implementasi
- Aset player motor diubah: fairing touring lebar, wind deflector, dual instrument, dua spion fisik, pannier samping, roda belakang, jok rendah, rider tampak pada kamera eksternal. Cat terang metalik, trim kontras dan bayangan; tidak memakai livery resmi.
- `assets/models/cruiser_cockpit.glb` mempertahankan nama path kompatibilitas; generator baru `source/build_bagger_cockpit.py` dan `source/Bagger-Patwal-Prototype.blend`. Gunakan `data/bmw_k1600b_reference.json` untuk referensi pabrikan. Nilai footprint di `game_modes.json` diperbarui ke 2,47×1,00 m.
- Kedua mode memiliki tiga pilihan kamera dengan tombol POV/DEKAT/JAUH (keyboard V). Kamera kabin tetap default. Third-person near dan far mengikuti pose player, bukan scene atau simulasi kedua. Di pengendara tampil exterior pickup terpisah; di patwal tampil rider lengkap. Camera switch tidak mereset skor, timer, kecepatan, posisi, lalu lintas, misi atau input pedal. Spion fisik tetap berfungsi pada POV; render pass spion dimatikan pada kamera luar untuk mengurangi beban.
- Portrait dan landscape didukung. Kontrol gas, rem, sein, klakson, strobo game, pause, mute, rekor, orientasi dan kembali menu tetap tersedia.
- Kamera luar ini berupa offset tetap dengan pose kendaraan, belum spring-arm collision atau road occlusion avoidance. Sempurnakan kamera follow dengan peredaman visual saja; jangan ubah simulasi.

## Acceptance
Run Godot dari root:
```sh
godot --headless --editor --import --path . --quit
godot --headless --path . -- --camera-audit --warga
godot --headless --path . -- --camera-audit --patwal
godot --headless --path . -- --dual-mode-audit
godot --headless --path . -- --dual-mode-audit --patwal
godot --headless --path . -- --switch-audit
godot --headless --path . -- --gameplay-audit
godot --headless --path . -- --smoke
python tests/check_cruiser.py
```
Kamera audit memeriksa tombol touch aktual, 3 mode, dua ukuran HUD, perubahan visibilitas dan render viewport, posisi/fov kamera, state kendaraan dan NPC tidak bergeser ketika kamera ditukar, gas tetap efektif pada kamera luar dan kamera konsisten setelah tick. Audit headless bukan bukti GPU/device atau kualitas final hyperrealistic. Uji visual aktual Godot Android, perf, kamera clipping saat belokan dan misi padat tetap diperlukan. Preview Blender bukan capture Godot.

## Hasil
PASS: camera audit Warga dan Patwal; dual-mode Warga dan Patwal; switch audit; gameplay audit 10 kategori; smoke; pemeriksaan dua spion fisik motor, tiga spion Carry, dan geometri jalan OSM. Log headless tersimpan di tests/*_verified_v041.txt. Tidak ada bukti GPU atau Android APK pada tahap ini.
