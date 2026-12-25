# Model realistis

Semua GLB di `game/models` dibuat oleh skrip di folder ini (Blender 5.0, atau `pip install bpy`).

```sh
python build_city.py                 # City.glb dari thamrin_kebonsirih.json
python build_tree.py <folder>        # Tree.glb, perlu trunk.npz dan leafpts.npy
python build_people.py Passenger     # juga Rider_A/B/C, Escort, Walker_A/B/C/D, Cockpit
python build_vehicles.py Car_Target  # juga Car_Suv, Car_Mpv, Car_Taxi, Car_Convoy, Bus
python build_shoes.py               # semua sepatu kecuali sneakers
python render_icons.py              # gambar sepatu untuk layar pilihan
python render_minimap.py            # peta inset, cukup Pillow
python render_preview.py level1 out.png 48
```

`build_people.py Passenger` harus dijalankan sebelum `build_vehicles.py Car_Target`, dan `sources/export_shoe.py` dan `build_shoes.py` sebelum `build_people.py Cockpit`.

`City.glb` berisi penanda `Spawn_<Model>_<nomor>`. `game/tools/build_street.gd` dan `render_preview.py` menaruh pohon, kendaraan, dan orang di sana.

Warna dan tekstur ada di `game/materials/materials.json`, dipakai bersama oleh Blender dan Godot.

Skrip di `sources/` mengolah unduhan asli. Isi folder `MACET_SOURCES`: unduhan dari daftar di [CREDITS.md](../../CREDITS.md), ditambah `mh/` (base mesh, rig, dan target MakeHuman).

Setelah mengubah model atau `materials.json`, jalankan dari folder repo:

```sh
godot --headless --path game --script res://tools/build_materials.gd   # materials.json berubah
godot --headless --path game --import
godot --headless --path game --script res://tools/build_street.gd      # City.glb berubah
```
