# Model realistis

Semua GLB di `game/models` dibuat oleh skrip di folder ini (Blender 5.0, atau `pip install bpy`).

```sh
python build_city.py thamrin         # City_thamrin.glb; juga senayan, simatupang, pancoran, harmoni
python build_tree.py <folder>        # Tree.glb, perlu trunk.npz dan leafpts.npy
python build_people.py Passenger     # juga Rider_A/B/C, Escort, Walker_A/B/C/D, Hawker_A/B, Cockpit, Thrower
python build_vehicles.py Car_Target  # juga Car_Suv, Car_Mpv, Car_Taxi, Car_Convoy, Bus
python build_shoes.py               # semua sepatu kecuali sneakers
python render_icons.py              # gambar sepatu untuk layar pilihan
python render_minimap.py thamrin     # peta inset, cukup Pillow
python render_preview.py level1 out.png 48
```

Skrip bantuannya:

- `characters.py` berisi pedagang dan pengendara. Bajunya dijahit di `wardrobe.py` dan dijatuhkan dengan simulasi kain di `tailor.py`, lalu `paint.py` memanggang kulit dan kain ke `People_*.jpg`.
- `photo.py` memindahkan foto kulit, alis, dan rambut MakeHuman ke tiap orang. `PHOTO` di dalamnya mengatur siapa memakai foto mana.
- `rig.py` memberi setiap orang kerangka tulang dan menulis pose yang tidak ada rekamannya (merekam, menunjuk, menyeka keringat, dan lainnya) ke `Rider_*`, `Walker_*`, dan `Hawker_*`. `game/world/puppet.gd` memainkannya.
- `moves.py <folder .bvh>` memotong rekaman gerak CMU menjadi `game/data/moves.json`. `CLIPS` di dalamnya mengatur rekaman dan detik mana yang dipakai. Satu berkas cocok untuk semua orang.
- `light.py` menghitung cahaya tiap simpang dengan Cycles, dipanggil oleh `build_city.py` (sekitar 7 menit per simpang di 4 inti). Hasilnya di `build/light`, lalu `build_street.gd` memasangnya sebagai `game/world/light/*.res`. Ulangi bila matahari, langit, atau gedung berubah.
- `kampung.py` membuat jemuran, pot, dan jeriken di trotoar seberang untuk `build_city.py`.
- `shoe_bake.py` memanggang warna, relief, dan kilap sepatu ke `Shoe_*.jpg`.
- `panels.py` menggambar celah, lekuk, kaca, dan sekrup bodi ke `Body_*.jpg` (warna, relief, dan kilap/kaca/plastik).
- `build_props.py` dan `build_details.py` membuat label dagangan, isi lampu, gril, dan ban. Keduanya cukup Pillow dan NumPy.

`build_people.py Passenger` harus dijalankan sebelum `build_vehicles.py Car_Target`, dan `sources/export_shoe.py` dan `build_shoes.py` sebelum `build_people.py Cockpit`.

`City_*.glb` berisi penanda `Spawn_<Model>_<nomor>`. `game/tools/build_street.gd` dan `render_preview.py` menaruh pohon, kendaraan, dan orang di sana.

`sources/make_sky.py` membuat langit dari foto HDR, dan `sources/make_twigs.py` memotret ranting, rumput, dan daun gugur untuk ditebar. `game/tools/build_grade.gd` menulis tabel color grading `Grade.png`.

Kelima simpang diatur di `junctions.py`, bangunan penandanya di `landmarks.py`. Data petanya dibuat `sources/read_map.py` dari Overture Maps. Yang disederhanakan: jalan utama dibuat lurus dan saling tegak lurus, jalur LRT di atas Gatot Subroto tidak digambar, dan stadion Senayan digambar lebih dekat dan lebih kecil (55%) supaya terlihat dari antrean.

`common.py` menghitung seberapa banyak cahaya langit sampai ke tiap titik dan menyimpannya di warna titik (`Shade`). Di game, bagian itu jadi lebih gelap. `game/materials/ground.gdshader` menambah noda dan retakan di jalan, `weathered.gdshader` menambah debu dan karat di tembok dan kendaraan, `body.gdshader` menggambar cat, kaca, dan plastik bodi.

Warna dan tekstur ada di `game/materials/materials.json`, dipakai bersama oleh Blender dan Godot.

Skrip di `sources/` mengolah unduhan asli. Isi folder `MACET_SOURCES`: unduhan dari daftar di [CREDITS.md](../../CREDITS.md), ditambah `mh/` (base mesh, rig, dan target MakeHuman), `mhdata/` (folder `data` MakeHuman 1.1 dengan `skins`, `hair`, dan `eyebrows`), dan `gnm/`.

Isi `gnm/`: `gnm_head.npz`, `identity_decoder_model.npz`, dan `expression_decoder_model.npz` dari GNM Head 3.0. Ketiganya ada di riwayat repo Google: `git show ca7ed5b^:gnm/shape/data/versions/v3_0/gnm_head.npz`. `gnm_head.py` membuat wajah dari angka acak dan ekspresi, `FACES` di `characters.py` mengatur wajah tiap orang.

Setelah mengubah model atau `materials.json`, jalankan dari folder repo:

```sh
godot --headless --path game --import                                  # tekstur baru dulu, supaya bahan bisa memuatnya
godot --headless --path game --script res://tools/build_materials.gd   # materials.json berubah
godot --headless --path game --import
godot --path game --script res://tools/build_street.gd                 # City_*.glb berubah; tanpa --headless
godot --headless --path game --script res://tools/build_walk.gd            # sesudah build_street.gd: peta jalan kaki
```
