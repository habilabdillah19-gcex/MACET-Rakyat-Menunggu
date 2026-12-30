# RUSH • TOT-TOT-WUK-WUK

Setelah clone, pulihkan aset kota sekali sebelum impor Godot. Dari root repo, jalankan `py -3 Rush/restore_city.py` di Windows atau `python3 Rush/restore_city.py` di Linux/macOS. Gunakan Python 3 dengan dukungan lzma dan sistem berkas yang mendukung hard link seperti NTFS. Skrip memverifikasi SHA-256 arsip dan hasil ekstraksi, serta menjaga file lokal yang berbeda.

Buka `Rush/project.godot` di Godot 4.8. Jalankan semua perintah pengujian dari folder `Rush/`. Proyek ini berdiri sendiri dan tidak mengubah game di direktori lain.

Versi 0.6.6 dengan integrasi eksperimental Damar. Satu petugas penyeberangan memakai rig Blender di Medium dan High. Low tetap memakai karakter prosedural. Lihat [catatan perubahan](CHANGELOG.md) dan [hasil pengujian lokal](QA.md). Bukti render dan log lengkap tersimpan terpisah dalam paket RUSH-v066-Damar.zip.

## Catatan baseline

# RUSH v0.6.6 — Autonomous destination NPCs
Read RUSH_NPC_v0.6.6.md and CLAUDE.md (v0.6.6 prefix). Production remains Ambulans and Patwal, 20 levels, OSM unchanged. Procedural pedestrian prototype at fictional destination apron only. Existing FX quality controls also scale crowd workloads. No APK or physical device test in this release.

```sh
godot --headless --editor --import --path . --quit
python tests/run_npc_v066.py
python tests/run_v066_regression.py
python tests/compare_v066_matrix.py
```

# RUSH v0.6.5 — audit and debugging
Current release: RUSH_AUDIT_v0.6.5.md. Read it before the v0.6.4 baseline below.

# RUSH v0.6.4 — Physics-reactive VFX/SFX
Read RUSH_FX_v0.6.4.md first. Current effects release extends the v0.6.3 baseline below.

# TOT-TOT WUK-WUK v0.6.3 — Original OSM Service Rush
Godot 4.8 stable / F5 opens Ambulans and Patwal (20 levels each). Actual Cawang–Pluit motorway exit to Gatot Subroto from OSM API; private forecourt and facility buildings fictional. Varied NPC cue response, random incidents, patient comfort, time trial, signed branch, stopped-arrival gate. Read OSM_RUSH_DEBUG_v0.6.3.md, CLAUDE.md and data/osm_corridor_v063.json. Final headless matrix 40/40 plus 4/4 alternate-seed endpoints, timeout/wrong-road/overshoot/collision probes passed; no Android GPU build yet.

New FX controls: B reduced motion, N intensity, K quality. On touch, tap (?) and the FX options. Settings persist; actual Android graphics and audio still need verification.

Controls: W/S gas/rem, A/D kemudi, Q/E sein, H horn, T abstract warning (Patwal/Ambulans service only; disabled in Arcade), P pause, F rotasi, M SFX, F1 help, Z/C glance, V POV/dekat/jauh, R ulang, Escape home. Single analog steering icon uses horizontal drag with 3D rig/hands linked. Touch controls use original SVG icons with wider hit zones and an optional help legend. First-person bike numeric speed is attached to its modeled LCD. Read HUD_GAMEPLAY_AUDIT_v0.4.2.md. 
Read DUAL_MODE_AUDIT_v0.4.md and CLAUDE.md. Read CAMERA_BAGGER_AUDIT_v0.4.1.md: bagger reference and three camera modes; original approximate mesh, not manufacturer CAD. Patwal full mission tested in isolated game course; Android real-device and dense-traffic playtest still required. Offline references are not Godot capture.

Run:
    godot --headless --editor --import --path . --quit
    python tests/check_levels.py
    godot --headless --path . -- --level-audit --warga
    godot --headless --path . -- --level-audit --level20 --patwal
    godot --headless --path . -- --hud-audit --warga
    godot --headless --path . -- --hud-audit --patwal
    godot --headless --path . -- --camera-audit --warga
    godot --headless --path . -- --camera-audit --patwal
    godot --headless --path . -- --dual-mode-audit --patwal
    godot --headless --path . -- --dual-mode-audit
    godot --headless --path . -- --switch-audit
    godot --headless --path . -- --gameplay-audit
    godot --headless --path . -- --smoke
    python tests/check_mesh.py
    python tests/check_cabin.py
    python tests/check_cruiser.py

Android export docs: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html
© OpenStreetMap contributors · ODbL: https://www.openstreetmap.org/copyright
