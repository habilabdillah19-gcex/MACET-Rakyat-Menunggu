# Sumber aset dan lisensi

Semua aset pihak ketiga di repo ini boleh dipakai dalam game komersial. Dua sumber **wajib disebut di dalam game** saat dirilis: sepatu dan data peta.

| Aset | Sumber | Lisensi |
|---|---|---|
| Sneakers (`Shoe_Sneaker.glb`, `Shoe.jpg`, `Shoe_N.jpg`) | [Materials Variants Shoe](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/MaterialsVariantsShoe), © 2021 Shopify, disederhanakan dan diputar | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| Sumbu jalan dan tapak gedung lima simpang (`blender/realistic/*.json`, `City_*.glb`, `ui/junctions/*`) | [Overture Maps](https://overturemaps.org) rilis 2026-12-16.0, memuat data © [kontributor OpenStreetMap](https://www.openstreetmap.org/copyright) | [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/) |
| Fasad gedung `Facade_*` | [ambientCG](https://ambientcg.com): Facade 001, 005, 006, 019A, 021A, 023A, 024A, 025A | CC0 |
| Aspal, paving, beton, rumput, tembok, genteng | [Poly Haven](https://polyhaven.com): asphalt_01, herringbone_pavement, concrete_wall_006, grass_medium_01, white_plaster_02, clay_roof_tiles_02 | CC0 |
| Langit `Sky.hdr` | Poly Haven: kloofendal_48d_partly_cloudy_puresky | CC0 |
| Batang dan daun pohon | Poly Haven: jacaranda_tree | CC0 |
| Font `Bungee-Regular` | [Bungee](https://github.com/djrrb/Bungee), © 2023 The Bungee Project Authors | [OFL 1.1](game/fonts/Bungee-OFL.txt) |
| Font `Archivo-Regular`, `Archivo-Bold` | [Archivo](https://github.com/Omnibus-Type/Archivo), © 2020 The Archivo Project Authors, diambil dari font variabelnya | [OFL 1.1](game/fonts/Archivo-OFL.txt) |
| Bentuk dasar tubuh manusia, bentuk wajah dan badan, dan mata | [MakeHuman](https://github.com/makehumancommunity/makehuman) base mesh dan target | CC0 |
| Kulit, alis, dan rambut orang (`People_*`, `Hair_*`) | [MakeHuman](https://github.com/makehumancommunity/makehuman) 1.1: foto kulit, alis, dan rambut `short01` dan `short04`. Dipindahkan ke wajah GNM, warnanya disesuaikan, dan digabung dengan baju | CC0 |
| Rekaman gerak (`data/moves.json`) | [CMU Graphics Lab Motion Capture Database](http://mocap.cs.cmu.edu), dibuat dengan dana NSF EIA-0196217. Dipotong dan dipindahkan ke badan orang di game ini: 07_04, 08_04, 16_15, 18_08, 77_02, 79_69, 79_70, 79_74, 80_43, 82_08, 111_28, 113_21, 113_23 | Bebas dipakai, termasuk dalam produk komersial |
| Bentuk kepala, mata, gigi, dan ekspresi wajah (`Hawker_*`, `Passenger`, `Rider_*`, `Escort`) | [GNM Head](https://github.com/google/GNM) versi 3.0, © Google LLC. Diubah: wajah dibuat acak secara statistik (bukan orang nyata), disederhanakan, dan digabung dengan badan MakeHuman | [Apache 2.0](game/licenses/GNM-LICENSE.txt) |

Engine: [Godot](https://godotengine.org), © 2014-sekarang para kontributor Godot, [lisensi MIT](https://godotengine.org/license).

Suara jalan dan sirene dihitung oleh `tools/audio/make_street_sound.py`, klakson oleh `tools/audio/make_horn.py`, efek suara oleh `tools/audio/make_effects.py`, tanpa rekaman.

Noda, retakan, kain, ubin pemandu, dan asap (`Wear`, `Cloth`, `Tactile`, `Smoke`) digambar oleh `blender/realistic/sources/make_wear.py` dan `make_cloth.py`.

Sandal, sepatu bot, bakiak, pantofel, hak tinggi, mobil, bus, motor, kokpit, dan perlengkapan jalan dibuat khusus untuk game ini. Bentuk dan ukuran kendaraan mengikuti kendaraan yang ada di jalan Jakarta (Honda PCX 160, Vario 160, Scoopy, dan HR-V; Yamaha NMAX 155; BMW K 1600 B; Toyota Alphard, Camry, Avanza, dan Vios), digambar sendiri dan disederhanakan, tanpa nama merek dan lambang. Nama dan mereknya milik pemegang masing-masing, yang tidak terkait dengan game ini.

Gerbang dan stadion Senayan, jalan layang, patung Pancoran, dan halte Harmoni adalah bentuk sederhana buatan sendiri, bukan salinan model atau foto.

Tinggi gedung sebagian besar perkiraan, karena data peta jarang memuatnya. Fasad gedung juga bukan foto gedung aslinya.
