# Model realistis

Semua FBX di `Assets/Macet/Models` dibuat oleh skrip di folder ini (Blender 5.0, atau `pip install bpy`).

```sh
python build_city.py                 # City.fbx dari thamrin_kebonsirih.json
python build_tree.py <folder>        # Tree.fbx, perlu trunk.npz dan leafpts.npy
python build_people.py Passenger     # juga Rider_A/B/C, Escort, Escort_Screen, Walker_A/B/C/D, Cockpit
python build_vehicles.py Car_Target  # juga Car_Suv, Car_Mpv, Car_Taxi, Car_Convoy, Bus
python build_shoes.py               # Shoe_Sandal.fbx dan Shoe_Boot.fbx
python render_icons.py              # gambar sepatu untuk layar pilihan
python render_minimap.py            # peta inset, cukup Pillow
python render_preview.py level1 out.png 48
```

`build_people.py Passenger` harus dijalankan sebelum `build_vehicles.py Car_Target`, dan `sources/export_shoe.py` dan `build_shoes.py` sebelum `build_people.py Cockpit`.

`City.fbx` berisi penanda `Spawn_<Model>_<nomor>`. `ProjectBuilder` di Unity dan `render_preview.py` menaruh pohon, kendaraan, dan orang di sana.

Warna dan tekstur ada di `Assets/Macet/Materials/materials.json`, dipakai bersama oleh Blender dan Unity.

Skrip di `sources/` mengolah unduhan asli. Isi folder `MACET_SOURCES`: unduhan dari daftar di [CREDITS.md](../../CREDITS.md), ditambah `mh/` (base mesh, rig, dan target MakeHuman).
