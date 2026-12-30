# RUSH v0.6.6 — Unified handover: ChatGPT / Codex + GitHub + Blender

**Pemilik:** Habil Abdillah. **Game engine:** Godot 4.8 stable. **Platform:** Android, portrait 9:16 dan landscape 16:9.
**Status:** source prototype teruji, belum APK dan belum diuji fisik di Android. Dokumen ini menggantikan workflow Claude Code lama; versi gameplay tetap v0.6.6.

## 1. Pembagian tanggung jawab

- ChatGPT / coding workspace (Codex bila tersedia): membaca checkout, menulis GDScript/Python, menjalankan tes, mengelola review perubahan, menjalankan Blender dan Godot melalui terminal yang memiliki akses ke executable. Percakapan atau konektor GitHub baca-saja tidak otomatis dapat menulis repo atau menjalankan Blender pada laptop. Verifikasi akses terlebih dahulu.
- GitHub: satu sumber kebenaran untuk kode, data OSM, scene, konfigurasi, aset GLB, sumber Blender, tes, changelog dan lisensi; GitHub Actions untuk CI ketika disiapkan.
- Blender: sumber authoring 3D editable, mesh, rig, animasi, UV, PBR, serta render referensi dengan Cycles/Eevee.
- Godot: runtime gameplay, physics/kinematics, NPC, UI touch, kamera, audio, dan render real-time Android. Render Blender bukan perangkat atau rekaman gameplay.

## 2. File yang digunakan

| Arsip | Kegunaan |
|---|---|
| RUSH-v0.6.6-Godot-Source.zip | Baseline lengkap Godot, SHA256 d5309854b8b01f8efe7237bb57b7cc6f25c30fd9a089672e126c17b42f90fe62. |
| RUSH-v0.6.6-NPC-Patch.zip | Overlay hanya untuk v0.6.5 persis. Jangan pakai jika sudah v0.6.6 atau branch divergen. |
| RUSH-v0.6.6-Blender-Authoring.zip | 13 scene Blender editable dan script authoring terpilih, dengan manifest provenance. Art historis lebih lama dari koreksi runtime v0.6.5: inspeksi dan ekspor selektif. |
| AGENTS.md | Instruksi repo ringkas; jika sudah ada AGENTS.md, gabungkan dengan aturan yang relevan, jangan menimpa instruksi pemilik. |
| RUSH-v0.6.6-NPC-Evidence.zip | Log, CSV, frame Godot aktual dan audio mixer. |

Paket Blender sudah diverifikasi: 13/13 file .blend berhasil dibuka headless di Blender 4.3.2 dan mengandung mesh, tanpa image eksternal yang terdeteksi hilang pada lingkungan uji. Ini bukan render baru atau validasi kecocokan ekspor GLB. Manifest dan log ada di ZIP authoring.

Jika repo kosong, ekstrak Godot Source di root checkout, tambahkan folder source/ dari Blender Authoring, AGENTS.md dan dokumen ini. Jika repo sudah berisi proyek, periksa branch/head dan integrasikan hanya delta yang belum ada. Jangan menyalin seluruh source di atas kerja yang sedang berjalan.

## 3. Mulai di ChatGPT

1. Pilih coding workspace dan repo GitHub milik saya yang tepat. Periksa akses baca/tulis, branch, status working tree, HEAD. Jangan menginisialisasi repo baru atau memilih repo lain tanpa arah pemilik.
2. Siapkan lingkungan dengan Godot, Blender dan Python. Blender dapat dijalankan melalui CLI bila executable dan file benar-benar tersedia; gunakan workstation GPU untuk render berat bila terhubung. Jangan mengklaim aplikasi terhubung bila belum terverifikasi.
3. Letakkan AGENTS.md dan handover ini di root repo. Lampirkan ZIP baseline jika repo belum berisi kode. Gunakan prompt bagian 8.
4. Audit baseline sebelum mengubah kode. Satu milestone per branch dengan diff yang dapat di-review.

Preflight di checkout terverifikasi:

    git remote -v
    git status --short --branch
    git log -1 --oneline
    godot --version
    blender --version
    python --version

Jangan menghapus perubahan lokal, force push, auto-merge, publish atau release tanpa izin pemilik. Jangan commit token, credentials, keystore, signing passwords, .godot/, cache, output APK/AAB, render frames atau backup .blend1. Gunakan Git LFS hanya setelah memeriksa aturan/quota repo; simpan video dan APK sebagai artifact.

## 4. Arsitektur repo

    project.godot
    scenes/                  # Godot scenes
    scripts/                 # gameplay, traffic, NPC, FX, HUD
    assets/models/           # GLB runtime
    assets/textures/         # PBR/UI
    assets/audio/            # SFX runtime
    data/                    # OSM, levels, provenance
    source/.gdignore         # mencegah auto-import authoring
    source/*.blend           # sumber Blender editable
    source/*.py              # selective generators/export scripts
    tests/                   # seeded matrix, scene and asset tests
    AGENTS.md
    RUSH-v0.6.6-CHATGPT-HANDOVER.md

Jangan menjalankan bulk-export lama yang dapat menimpa GLB OSM atau koreksi v0.6.5. Inspeksi script dan paths, ekspor ke staging, audit sebelum mengganti aset runtime.

## 5. Gameplay yang harus dipertahankan

- Produksi: dua mode Ambulans (waktu terbatas membawa pasien ke IGD fiktif, stabilitas/comfort) dan Patwal (misi layanan aman ke pos fiktif). Arcade/Rakyat tetap nonaktif. Tidak ada reward menabrak atau menghambat iring-iringan.
- Gas menaikkan dan rem menurunkan kecepatan, steering/stang interaktif, sein, klakson, warning/strobo. NPC beragam merespons warning secara fiktif dan hanya bergerak jika ruang memungkinkan. Time trial, level 1–20, density trafik, weather/night, dynamic incident, patient care, konsekuensi benturan, tujuan dan berhenti penuh di bay.
- Data rute aktual OSM Cawang–Pluit → Gatot Subroto untuk potongan jalan; forecourt/bangunan tujuan fiktif. Jaga koordinat, data topology, minimap dan atribusi © OpenStreetMap contributors · ODbL. Bukan seluruh Jakarta atau ketelitian survei. Pejalan kaki terbatas pada area pedestrian forecourt, bukan badan tol.
- POV mata pengemudi default, kamera belakang dekat/jauh opsional. Spion tengah dan samping pada posisi fisik, dashboard/speedometer realistis, kontrol ikon steer/stang yang bergerak mengikuti jari. UI minimalis tanpa kartu AI Slop, teks tanpa border hitam, portrait/landscape, rekor meriah tetapi HUD tidak bertabrakan.
- VFX/SFX physics-reactive: radial blur/FOV, camera shake, near-miss, tire slip, skid/smoke, collision particles, emissive lampu, RPM engine, gear shift, tire squeal, Doppler, wind, impact dan adaptive tension. Hubungkan ke event game yang nyata. Pause, focus loss, mute, reduced motion dan quality preset tetap berfungsi.

## 6. Blender-first production pipeline (milestone berikutnya)

**P0 — Asset audit.** Buka .blend aktual, audit unit metre, orientasi, origin/pivot, material, image dependency, rig dan animasi. Bandingkan dengan GLB v0.6.6. File .blend historis tidak identik dengan GLB yang telah dikoreksi (road winding, signage); jangan downgrade. source/osm_corridor_v063.blend adalah rujukan jalan, source/TOT-WUK-TEXTURED-CITY.blend rujukan urban historis. Fictional-Ambulance-Exterior.blend, Carry-inspired-Cabin.blend, Bagger-Patwal-Prototype.blend merupakan prototipe bentuk, bukan CAD pabrikan final. Relink/pack texture yang benar; hanya aset orisinal atau berlisensi resmi.

**P1 — Hyper-realistic NPC slice.** Fokus satu NPC manusia berkualitas tinggi: anatomi, kulit, rambut, pakaian, sepatu, variasi ukuran dan pose, rig deformasi/joint limit, IK kaki, blending idle–walk–stop–turn–wait–gaze–reaction–recovery. Bangun library clip dan motion matching bila tersedia. Root-motion menggunakan displacement yang disepakati gameplay, jangan menggandakan posisi. Foot locking, stride/orientation warping, weight shift, follow-through, posture, torso counter-rotation, arm swing, head stabilization, micro movement, fatigue dan contextual reaction. Fallback prosedural v0.6.6 tetap tersedia. Audit 6/12/18 NPC dan pijakan sebelum polish semua orang. Active ragdoll hanya jika platform mendukung dengan konsekuensi non-graphic; hindari teleport dan penetration.

**P2 — Vehicles and environment.** Perkuat bentuk kendaraan civilian reference (Suzuki Carry-style dan BMW K1600 B-style, fiktif), panel gap, kaca, dashboard, setir, stang, hand rig, suspension dan PBR. Pertahankan SteeringWheelRig, SpeedNeedleRig, MirrorSurface* dan node lampu yang dipakai game; cek nama sebelum export. Bangun kota dan jalan dari OSM yang sudah ada: asphalt, trotoar, rambu, pembatas, foliage, sore/malam, hujan/refleksi. Jangan mengganti topology dengan jalan fiktif. Hindari grain/noise berlebihan, plastik mengkilap, siluet toy, texture flat.

**P3 — Render dan export.** Preview still dari camera mata dan rear, native portrait 1080×1920 dan landscape 1920×1080. Cycles jika tersedia dengan denoise dan sampling memadai, Eevee untuk iterasi cepat. Bake shader ke peta PBR kompatibel glTF: albedo sRGB, normal/roughness/metallic linear. Simpan .blend editable, ekspor GLB +Y up dan -Z forward, metre, animation clips, UV/tangents. Jangan bake HUD ke gambar; UI dalam Godot. Import GLB staging, bandingkan AABB, nama node, material, pivot, animasi dan screenshot sebelum mengganti aset. Low/Medium/High: mesh/skeleton LOD, culling, pooling, spatial partitioning, light/shadow/mirror budget, audio prioritization, compression, dynamic scaling. Target 30 fps stabil, 60 fps bila layak; bukan angka aktual tanpa tes perangkat.

**P4 — Runtime showcase.** Rekam input dan dua mode sesungguhnya di Godot, crowd, weather, near-miss, berhenti di tujuan, pause dan hasil; Blender render hanya reference. Reels portrait 9:16 native HD bila mampu; tulis resolusi/FPS capture asli dan renderer/device. APK export, signature dan instalasi perangkat adalah tahap terpisah.

## 7. GitHub workflow dan QA gate

- Feature branch (contoh feature/rush-npc-blender). Catat baseline SHA, review status dan diff setelah setiap milestone. Commit hanya sesuai persetujuan, PR untuk review, tidak auto-merge. Jangan duplikasi branch aktif rekan.
- CI usulan: checkout exact SHA → Godot versi kompatibel → import headless → NPC suite, 65 regresi, matrix 40 misi → upload report. Jika menambah Blender CI, pin versi dan validasi selective GLB output, bukan regenerasi semua. GPU/Android performance diuji terpisah.
- Baseline QA historis 6/6 NPC + 65/65 regresi, 40/40 misi identik, bukan hasil commit baru. Jangan mengganti expected result untuk menutupi regresi.

Tes dari root:

    godot --headless --editor --import --path . --quit
    python tests/run_npc_v066.py
    python tests/run_v066_regression.py
    python tests/compare_v066_matrix.py
    python tests/check_osm_corridor_v063.py
    python tests/check_cabin.py
    python tests/check_cruiser.py
    python tests/check_livery.py
    python tests/check_mesh.py

Audit tambahan: orientation, multi-touch, crash/retry, pause/resume, memory, FPS, 6/12/18 NPC dengan quality scaling. Laporkan p50/p95/p99 frame time, memory, input lag, foot slip, ground penetration, sudden yaw, crowd overlap/deadlock, reaction timing, cue audio dan event-driven VFX. Android nyata bukan software rasterizer.

## 8. Master prompt untuk ChatGPT / Codex (copy mulai dari sini)

> Act as a Senior Godot 4.x Gameplay Engineer, Blender Technical Artist, 3D Environment and Character Artist, Animator, Audio Programmer, Mobile Performance Engineer and QA Lead.
>
> Continue RUSH (TOT-TOT-WUK-WUK) from the verified v0.6.6 baseline. Use the GitHub repository I select as the source of truth. Read AGENTS.md, RUSH-v0.6.6-CHATGPT-HANDOVER.md, RUSH_NPC_v0.6.6.md, RUSH_AUDIT_v0.6.5.md, RUSH_FX_v0.6.4.md and BLENDER_PRODUCTION_HANDOVER.md. Older documents are historical; current scope is Ambulans and Patwal only. Inspect remote, branch, HEAD, working tree, tool versions and permissions; use a dedicated feature branch and reproduce baseline tests. Do not overwrite existing work with older exports.
>
> Use Blender to create actual editable 3D assets and reference rendering. Start with ONE production-quality rigged human NPC and the small fictional destination-apron scene. Improve realistic anatomical proportions and ground contact, PBR materials, layered clothing and credible animation transitions. Implement locomotion and physics-reactive behaviors: motion matching where supported, AnimationTree blending, root motion, stride/orientation warping, foot locking, foot/full-body IK, weight shift, body lean, secondary motion, breathing, fatigue, contextual social interaction and event memory. Keep validated procedural fallback for less capable devices. Preserve independent perception/reactions/goals, personal space, safe crossing, non-graphic collision feedback, sound synced to animation and no teleport/deadlock artifacts. Optimize 6/12/18 crowd density in all quality tiers. Expand assets after the single-character slice passes visual and runtime QA.
>
> Preserve OSM geometry, attribution, minimap consistency, time trials, incident logic, patient condition, destination dwell, traffic variety and safety. Improve vehicle dimensions, physically mounted mirrors, realistic dashboard, steering, PBR textures and shading, dusk/night and rain. Produce Blender reference renders, then selective GLB export with validated node contracts. Integrate assets in Godot with responsive mobile UI, actual physics-reactive VFX/SFX, portrait and landscape. Keep pedestrians within fictional designed pedestrian areas; do not create real convoy targeting or reward unsafe collisions.
>
> Run headless regression, asset checks and actual renderer/mixer tests. Report exact commands, seed and pass/fail counts, screenshot evidence, GitHub commit/PR and pending device validation. Keep actual Android performance distinct from desktop software rendering; no photorealism/physical device claims without evidence. Do not force push, auto-merge or release without my authorization. If access to repository or Blender/Godot executable is unavailable, state the blocker and continue unaffected work.

## 9. Definition of done for the next increment

- Editable .blend, repeatable export script, authorization/provenance manifest, paired renderer preview and natural visible steps.
- Imported GLB runs in actual Godot at destination apron; both production modes remain playable. All 40 mission and 6 crowd checks pass or gameplay changes are explicitly explained and tested.
- Actual screenshots and gameplay capture labeled separately from Blender art; device FPS/touch only when measured.
- Diff ready for review on selected GitHub branch and written QA result; APK separate. A prompt or concept mockup alone is not completion.

---

# Appendix A — verified v0.6.6 NPC implementation and QA

**Baseline:** Godot 4.8 stable, RUSH v0.6.5 SHA-256 archive `81555e9960c1fca542049304fb9593b13ccce518ca20472596a7a925f5a69870`.
**Scope:** Ambulans and Patwal service missions only. 20 levels per role. Preserve existing actual OSM corridor, scoring, vehicles, destination dwell, VFX/SFX, portrait and landscape, and no Arcade mode. Added pedestrians in the **fictional** facility apron at the destination. They do not walk on the toll road, try to target real convoys, or use real traffic enforcement data.

## How to run
Open project.godot in Godot 4.8; F5 -> Ambulans/Patwal -> level. Drive to the marked facility safely. Near the destination, a zebra crossing, local pedestrian indicator and autonomous walkers appear. If an NPC is crossing, the existing destination guidance row shows HATI-HATI · PEJALAN KAKI; stop rather than enter occupied space. A contact triggers normal mission rollback, damage/safety consequence and non-graphic balance response; no points for contact. Pause/help/focus-loss freezes the crowd and stops its audio. Existing K/(?) FX quality settings govern crowd update and rendering budgets. Source only, no APK in this release.

## Implementation map
- `scripts/pedestrian_crowd.gd`: seeded individuals, fixed-capacity pool, finite navmesh and path queries, stadium walking routes in two strips with separated opposite-direction lanes, actual game-space crossing gate and one crossing reservation, physical spacing, individual perception and memory, bounded time step, audio pool, cost/quality metrics.
- `scripts/npc_pose.gd`: original procedural articulated avatar, variable height/build/clothing colors and gait phase; body positions from committed world velocity; two-bone leg IK, world ankle anchors and eased swing, pelvis correction for maximum reach; speed-driven body/arm motion, arm/shoulder/pelvis counter-motion, body lean, breathing, head gaze, fatigue and directional impact tilt.
- `scripts/main.gd`: crowd instantiation only on production destination scene; after shared vehicle tick, sample committed world position/velocity, real deceleration, actual horn/strobe flags and wetness; detect swept player-body contact and integrate with existing collision/mission path; pause and cleanup. No coordinate changes to OSM geometry.
- `tests/run_npc_v066.py`: six actual game-scene audit invocations; roles × levels 1,10,20. Each simulates 120 seconds of crowd time through Low, Medium, High; uses individual reaction delays, checks walking bounds, speed, discontinuities, crossing presence, personal space, ankle anchor residual, leg reach and actual mission contact.
- `tests/run_v066_regression.py`: historical 65-entry test suite, new logs in tests/npc_v066/regression. `tests/compare_v066_matrix.py`: compare all 40 mission results with v0.6.3/0.6.5 recorded results.

## User specification and current implementation boundaries
| Requirement | v0.6.6 | Notes |
|---|---|---|
| Independent locomotion | Implemented procedural fallback | Speed profile, curved paths, accelerations and bounded yaw. No mocap library, root-motion clips, motion matching database or AnimationTree yet. Body displacement drives the pose rather than visual-only loops. |
| Weight & feet | Implemented analytic prototype | Ground plane fixed to apron mesh surface; two-bone legs, world ankle anchors, smooth swing, hip height compensation, body lean, gait and breathing. No arbitrary terrain raycast or full skinned skeletal IK. |
| Context and emotion | Implemented finite state | Unique seeded reaction delay, caution, hearing, FOV, pace, fatigue, sociability; temporary event memory. Siren/horn, vehicle approach, sudden brake, rain and nearby disturbance alter pause/gaze/pose. Goals loop through authored apron routes; a crossing participant alternates ends. No citywide schedules or rich daily job simulation. |
| Pedestrians and crowd | Implemented constrained graph | Actual NavigationRegion3D mesh on authored strips and crossing; path queries after synchronization, deterministic direct paths on convex strips, headway and spacing reservation. Loop lane assignment and single crossing reservation are lightweight alternatives to general-purpose RVO. Groups can match nearby speed and gaze. Dynamic replan of local waypoint when obstructed; arbitrary construction obstacles and full-city navmesh are future work. |
| Traffic-signal behavior | Implemented fictional pedestrian signal | Crossing request checks signal cycle, distance and relative velocity; finishes committed crossing. Player sees status and can stop. Neither motion nor timings should inform real-world driving. |
| Collision / physical interaction | Implemented non-graphic kinematic response | Swept game body, existing loss/rollback policy, directional tilt and recovery, disturbance broadcast. No active ragdoll or articulated collision bodies, full-body IK, object grip, or measured real collision forces. Do not call it rigid-body human physics. |
| Audio | Implemented original procedural cue pool | Footfall on landing, occasional cloth rustle, breath-like noise and reaction cue with range and wetness variation. Not recorded human speech/vocal samples; mixer verified in desktop renderer. Master mute/pause applies. |
| Mobile budget | Implemented bounded prototype | Fixed 6/12/18 actors plus 4 shared voices, no per-tick creation, spatial bins, distance/quality-based decision & pose update, simplified limbs on Low, selective shadows on High and frustum culling through Godot. Far scene left inactive until approach; hardware profiling pending. |
| Visual fidelity | Prototype only | Original stylized articulated figures, no photorealistic Blender/GLB rig or licensed motion capture. No physical Android frame-rate claim. |

## QA commands
```bash
godot --headless --editor --import --path . --quit
python tests/run_npc_v066.py
python tests/run_v066_regression.py
python tests/compare_v066_matrix.py
# one targeted real renderer inspection (desktop display required)
godot --rendering-method gl_compatibility --path . -- --level-audit --destination-audit --npc-render-audit --ambulans --level=1
```
Render test writes actual gameplay rear frame and a separate QA inspection-camera frame plus NPC mixer WAV to Godot's user data. No prerecorded mockup used. Test injection of crossing contact occurs only with explicit --npc-audit; not production.

## Verified final QA evidence
- 6/6 scene NPC probes (both modes × 6/12/18 people); 120 seconds per probe, quality changes during each run. Every actor displaced >0.4 m. No sampled NPC overlap or stuck-recovery event in these seeded runs, six completed crossings per case. Max single movement at 30 Hz 0.0481 m; max observed motion acceleration 4.008 m/s² and max reach ratio <1.0 in final procedural-leg audit. World ankle anchor transform consistency <0.00014 m; this is not a human motion-capture validation or a guarantee that all possible poses are slide-free. Individual reaction timestamps differ. Explicit near-miss sensing, crossing clearance and injected actual scene collision verified (player rollback, zero speed, safety 78%, condition 75%, mission failure).
- 65/65 regression invocations and 40/40 missions completed; all recorded baseline mission metrics identical, 204,492 game physics ticks and zero sampled vehicle-NPC overlap. Separate logs in tests/npc_v066/regression. The only later source edits after this regression were extra assertions and cleanup in the NPC-only QA function, not production mechanics.
- Actual Godot OpenGL Compatibility software renderer (Mesa llvmpipe) generated 1080×600 rear-view and inspection screenshots. Still intentionally prototype artwork. NPC-only audio record 3.90 s, 44.1 kHz stereo, peak -34.0 dBFS and zero clipped samples; 30 requests played in render probe. Audio samples are procedural, not recorded human voices.
- CPU crowd-tick timing in CSV is for cloud desktop under concurrent testing and varies with scheduler load; it is not mobile frame time and no device FPS or memory budget is certified. Real Android, rigged Blender assets, full-body animation standards and broader crowd scenarios remain to be validated.
