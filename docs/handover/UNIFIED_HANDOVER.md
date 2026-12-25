# MACET: Rakyat Menunggu
## Unified Development Handover v0.3.0 — Android 3D Arcade Satire

**Pemilik ide:** Habil Abdillah  
**Target:** Android, portrait 9:16, single-player offline, Unity 3D/C#.  
**Repository usulan:** `MACET-Rakyat-Menunggu` atau `MACET`, terpisah dari KOLING, AR Strike, Map.AR dan RoomSense.  
**Status handover:** model 3D aktual, FBX Unity, source controller, preview cinematic Blender, mockup HUD dan rancangan pengembangan. Belum menjadi project Unity yang berhasil dikompilasi atau APK siap instal.

---

## 1. Konsep dan batas desain

MACET adalah satire sosial tentang perasaan pengguna jalan yang harus menunggu ketika aktivitas seremonial kota menghentikan lalu lintas. Dunia, karakter, kendaraan, dan simpang T semuanya **fiktif**, terinspirasi atmosfer kota Indonesia tanpa merek, identitas orang nyata, peta lokasi nyata, atau rekonstruksi motorcade tertentu.

Pemain adalah pengendara motor dalam antrean yang berhenti. Ada kerumunan pengendara dan pejalan kaki, polisi NPC pengatur lalu lintas, traffic light, gedung, pepohonan, kendaraan generik bergerak di latar, dan dialog pendek yang menggambarkan keluhan menunggu. Pemain menggunakan mini-game reaksi/satire berbasis ikon sepatu virtual sebagai ekspresi komedi. Target yang dinilai adalah **simbol UI fiktif**, sepenuhnya independen dari orang, kendaraan, dan koordinat dunia.

### Batas penting
- Tidak ada target yang berupa tubuh manusia, pejabat, kendaraan atau objek nyata. Tidak ada pelacakan sunroof, pelat nomor, identifikasi wajah, atau penandaan kendaraan pejabat.
- Tokoh pejabat fiktif dapat muncul sebagai **cutscene cerita terpisah** saat menyapa warga dari kendaraan fiktif ber-atap terbuka. Pada saat itu UI arcade, scoring, dan interaksi lempar tidak ada dan tidak berjalan.
- Gameplay ikon virtual dimulai setelah cutscene berakhir, pada scene antrean lain yang hanya berisi lalu lintas biasa dan NPC generik.
- Jejak neon/trajectory adalah **animasi grafis screen-space** yang berakhir pada ikon antarmuka. Bukan simulasi fisika lemparan, jarak, sudut, lead target, atau arah tembakan dunia nyata.
- Jangan mengimplementasikan mekanik atau visual yang menyerupai simulasi penyerangan terhadap orang atau kendaraan nyata. Tidak ada damage manusia/kendaraan atau efek hantakan tubuh. Semua hit feedback berupa reaksi ikon virtual saja.

## 2. Target pengalaman dan visual

Referensi estetika: simulator 3D dengan kamera perspektif pengguna jalan, pencahayaan fisik, material realistis, bayangan, kerumunan, dan HUD minimal. Referensi AR navigation dipakai **hanya untuk gaya antarmuka**: ring transparan, neon mint, ikon bundar, jejak cahaya screen-space dan minimap. MACET bukan AR kamera dan tidak membaca lokasi/GPS pemain.

**Art direction:** realistic-stylized city, low-poly starter yang dapat ditingkatkan, assets reusable dan ringan. Satu intersection kecil saja; tidak perlu full map Jakarta atau Bogor. Siapkan varian kualitas Low/Medium/High untuk perangkat Android. Scene awal adalah geometry modular, belum representasi photorealistic.

### Pencapaian saat ini
- Scene 3D nyata dibuat di Blender 4.3.2, dengan bangunan modular, jalan, pepohonan, lampu lalu lintas, NPC generik, skuter, kendaraan biasa, cahaya dan bayangan.
- Ada dua posisi kamera Blender berbeda (Level 01 depan / Level 20 belakang); perjalanan kamera di video benar-benar dirender dari geometry 3D.
- File FBX utuh dan kandidat FBX mobile tersedia; FBX mobile memiliki 265 mesh objects berbanding 3.724 mesh instances pada full-scene FBX setelah static batching coarse region/material. Ini pengurangan objek, **bukan hasil profiling Android**.
- Video referensi 11 detik terbaru berisi 3,5 detik cutscene tokoh fiktif dan 7,5 detik demo arcade virtual. Seluruh adegan memiliki pemisah jelas.
- Unity C# source dan Editor helper ditulis, tetapi **Unity Editor tidak tersedia di lingkungan pembuat handover**. Compile, APK, gameplay runtime dan performa fisik belum diverifikasi.

## 3. Core game loop

```text
Splash → Menu → Pilih / lanjut level
                ↓
Optional non-interactive story cutscene (tanpa arcade HUD)
                ↓
Scene fiktif antrean motor; tampilkan briefing singkat
                ↓
Ikon satire UI aktif/tunggu (independen dari lalu lintas)
                ↓
Tekan tombol virtual pada cue aktif
                ↓
Token animasi screen-space → ikon UI → feedback skor/combo
                ↓
Selesaikan objective reaksi level → Result
                ↓
Buka level berikutnya / retry / menu
```

### Lingkup level 1–20
Dunia hanya satu scene kecil dengan variasi posisi kamera, kepadatan ilustratif, dialog NPC, cuaca fiktif opsional, dan tingkat kesulitan mini-game. Perubahan kamera harus terasa sebagai benar-benar berpindah posisi di geometry 3D, bukan zoom 2D. Kamera scene adalah elemen suasana, bukan pengukur jarak lempar.

| Level | World scene (suasana) | Kesulitan UI arcade |
|---|---|---|
| 1–5 | POV barisan depan, beberapa motor terlihat | Cue lebih mudah diikuti, tutorial dan feedback jelas |
| 6–10 | POV barisan tengah, lebih banyak NPC | Pola ikon virtual bervariasi |
| 11–15 | POV barisan semakin padat | Kombinasi cue aktif/tunggu, ritme lebih menantang |
| 16–20 | POV barisan belakang, crowd lebih padat | Pattern reaksi UI lebih kompleks, scoring konsistensi |

Semua tantangan UI hanya berbasis abstract cue dan state game, tidak bergantung arah/posisi kendaraan, jarak, kecepatan fisik, atau keterlihatan manusia. Progression di atas adalah desain awal, bukan hasil playtest.

### State machine
- `MainMenu` → `LevelSelect` → `StoryCutscene` (opsional) → `Ready` → `Playing` ↔ `Paused` → `Result`.
- UI challenge: `WaitingCue` ↔ `ActiveCue` → `AnimatingToken` → `Feedback` → `WaitingCue`.
- Story scene memakai input skip/pause saja; tidak menampilkan target atau mengizinkan skor.
- Active cue menampilkan label dan ring mint yang jelas. Invalid tap tidak mendapat skor. Saat animasi berlangsung, disable tombol agar tidak double submit.
- Satu aksi sukses menghasilkan feedback yang mudah dilihat: pulse ring, partikel cahaya, angka skor, combo; tidak ada reaksi fisik orang atau kendaraan.

## 4. Dynamic world ambience

Scene T-junction fiktif dengan kelompok aset:
- Jalan pendek, sidewalk, trotoar, crosswalk/marking, traffic light, beberapa blok bangunan, pohon, tiang lampu, detail fasad.
- Motor dan pengendara modular; warga di trotoar. NPC anonim/fiktif dibuat dari aset asli atau berlisensi. Lingkungan tidak mencerminkan posisi kerumunan/keamanan nyata.
- Kendaraan ambience generik berbagai siluet/warna (mobil biasa, minibus, van). Gerakan layar memberi kesan kota hidup, **tidak terkait dengan target UI**.
- Polisi NPC berperan sebagai pengatur lalu lintas biasa dalam game; tidak ada mekanik menghindari atau melawan petugas.
- Dialog satire pendek, bahasa Indonesia: “Saya telat kerja…”, “Sudah berapa lama kita menunggu?”, “Semoga cepat jalan.” Hindari ujaran kebencian atau instruksi kekerasan.
- Story cutscene: satu kendaraan fiktif ber-atap terbuka yang sedang berhenti di adegan cerita, tokoh anonim menyapa warga. Cut langsung menuju scene gameplay terpisah; aksi arcade nonaktif selama story.

### Target memori dan performa
- Satu scene kecil dengan asset modular dan instancing; batched static mesh kandidat awal tersedia.
- Jangan mengklaim game sudah ringan berdasarkan ukuran ZIP. Profil CPU/GPU, jumlah draw call, penggunaan RAM, stutter, dan suhu perangkat aktual.
- Target awal 30 FPS stabil pada perangkat Android kelas menengah **yang ditentukan kemudian**; catat P95 frame time dan pengaturan kualitas. Target 60 FPS opsional high end.
- Gunakan URP mobile setelah pipeline divalidasi, directional light yang hemat, baked lightmaps/ambient, material atlas, LOD group, culling dan pooling. Mulai dari 265 mesh objects kandidat batch; split dynamic actor meshes untuk animasi di milestone berikutnya.
- NPC di kejauhan: LOD mesh/impostor visual dan aggregate ambience. NPC dekat kamera: model lebih detail dan loop idle. Jangan menjalankan ribuan skinned NPC full fidelity.
- Jangan menambah GPS, kamera AR, login, cloud backend, multiplayer, analytics atau pembelian nyata dalam v0.3.

## 5. UI/UX final direction — Android portrait

Portrait 9:16, reference 900×1600 atau 720×1280. Layout adaptive terhadap Android aspect ratio dan `Screen.safeArea`. Dunia 3D dominan, HUD melayang. Semua teks berbahasa Indonesia. Hindari dashboard kotak-kotak dan panel besar yang menutup jalan.

### Palet visual
| Token | Color | Fungsi |
|---|---|---|
| Ink glass | #0B1919 | HUD semi-transparan |
| Forest shadow | #123B30 | Surface gelap dan shadow |
| Neon mint | #5AFCD5 | Ikon satire aktif, ring, jejak visual dan CTA |
| Mint highlight | #99FFE3 | Pulse dan hit feedback |
| Off-white | #F5F9EE | Teks utama |
| Amber | #ECC681 | Status/secondary highlights |
| Coral | #F5635B | Lampu merah / warning |
| Muted mint | #82A99B | Label sekunder |

Sans-serif readable, angka tabular, weight 600/750, icon line 2–2.5 unit dengan round caps. Gunakan ikon asli dan teks jelas. Target sentuh efektif minimal 48 dp; tombol utama 72–90 logical units, thumb-friendly. Safe area + scaling wajib, tidak boleh menutupi notch/nav bar. Reduced-motion option mengurangi pulse/shake dan mempertahankan kontras/label.

### HUD layout
```text
┌──────────────────────────────┐
│ (MACET · Rakyat Menunggu) [Skor] ◉ Lvl│
│ (● Lalu lintas berhenti)     │
│                              │
│          [dunia 3D]          │
│                     ○ Ikon UI│
│                     ↗ neon   │
│                   token UI   │
│                              │
│       kendaraan dan NPC      │
│                              │
│ [minimap] [POV/Barisan] (◉)   │
│                        (Protes!)│
└──────────────────────────────┘
```

- Header: capsule minimal kiri, skor/level bundar kanan, pause.
- Status jalan: badge kecil, tidak menutup scenery.
- Ikon virtual: ring screen-space mint dengan teks “Ikon satire · aktif/tunggu”. Posisi berada jelas di lapisan HUD dan tidak menempel pada atau mengikuti orang/kendaraan.
- Pratinjau: tombol bundar untuk on/off efek trace. Jejak bukan garis bidik fisik, tidak menggunakan raycasts atau parameter dunia.
- Tombol utama Protes: circle mint bawah kanan, satu aksi virtual, disabled ketika cue belum aktif atau animasi berjalan.
- Minimap: skematik T-junction fiktif, bukan GPS/peta nyata. Indikator POV hanya status visual.
- Level: saat transisi, posisi kamera berubah di scene dan tekstual “Barisan depan/tengah/belakang” diperbarui.
- Arcade feedback: angka +100, combo, pulse ring/partikel mint, efek scale dan lenyap pada ikon. Jangan beri reaksi pada tubuh manusia atau kendaraan.
- Story UI: hanya keterangan singkat “Adegan cerita · tokoh fiktif”, tombol skip/pause. Tidak ada ring target/token/skor. Pada gameplay, tokoh/vehicle story tidak ada.

### Animasi
- Camera transition: perpindahan 3D yang halus dan terlihat. Tidak mengikuti target manusia.
- Neon ambient pulse pada ikon; tidak mengedip berlebihan. Particle burst terbatas di panel/area HUD.
- Buttons press scale dan return sederhana.
- Combo muncul 0.5–1 detik, tidak memblokir kontrol.
- Audio belum tersedia; semua video referensi silent. Audio/efek tambahan harus dibuat secara sah dan dinilai terpisah; tidak diperlukan P0.

## 6. Arsitektur Unity (recommended)

### Package already supplied
```text
MACET/
├── UNIFIED_HANDOVER.md          # dokumen utama + prompt lengkap
├── CLAUDE_PROMPT.md             # copy-ready prompt yang sama
├── README.md                    # instalasi dan verifikasi
├── blender/
│   ├── MACET-Fictional-Intersection.blend
│   ├── build_scene.py
│   ├── export_mobile_mesh.py
│   ├── render_previews.py
│   ├── validate_fbx.py
│   └── validate_mobile_fbx.py
├── unity/Assets/Macet3D/
│   ├── Models/
│   │   ├── FictionalIntersection.fbx
│   │   ├── FictionalIntersection-Mobile.fbx
│   │   └── SatireToken.png
│   ├── Scripts/MacetScenePrototype.cs
│   └── Editor/MacetSceneSetup.cs
├── story_cutaway/build_cutaway.py
├── previews/
│   ├── MACET-3D-Level01-Front.png
│   ├── MACET-3D-Level20-Rear.png
│   └── MACET-3D-Story-Arcade-11s.mp4
└── docs/
    ├── TEST_REPORT.md
    ├── fbx-validation.json
    ├── mobile-batch-stats.json
    └── mobile-fbx-validation.json
```

The Unity folder is an **import kit**, not a complete validated Unity project. Create a Unity 6 LTS project, copy Assets/Macet3D under Assets, wait for import, use MACET → Create 3D Prototype Scene. The setup uses the mobile batch candidate, auto-configures scene/camera/symbolic UI prototype. Confirm marker transforms; setup safe area and portrait Game view; press Play. Save the generated scene, ProjectSettings, Packages manifest/lock and .meta files. Android build profile only after compile/Editor smoke tests.

The included story_cutaway script is a standalone Blender render script, not yet a Unity story prefab. A separate story scene/prefab can be generated in development without enabling gameplay HUD or scoring until scene changes.

### Domain split
- `GameFlowController`: Menu, Level, Story cutscene, Arcade, Pause, Result.
- `WorldSceneController`: scenic camera marker interpolation, generic background traffic, crowd visuals. No input for world aiming.
- `VirtualCueController`: state Active/Waiting/Feedback, independent of world objects.
- `UIArcadePresenter`: fixed screen-space token animation & graphics, no raycast/physics/collision, input gated by cue state.
- `ScoreService`: idempotent event scoring, combo logic, score preview.
- `LevelProgressService`: unlock, restart, store high scores. Offline save versioned JSON, no personal data.
- `HUDPresenter`: immutable view state, phone safe-area, circle buttons, labels, toast, result screen.
- `StoryController`: cutscene only, skip/pause; arcade action disabled, score unchanged.
- `PerformanceConfig`: preset shadows/LOD/active crowd, frame targets; collect actual device metrics.

Separate pure game state from Unity view and scenery. The existing controller combines parts for a starter; split them as production develops. No direct world-target coupling.

### Example config (proposed, not yet implemented)
```json
{
  "schemaVersion": 1,
  "gameVersion": "0.3.0",
  "platform": "android",
  "orientation": "portrait",
  "sceneId": "fictional_junction",
  "worldMode": "fictional_ambient",
  "arcadeMode": "independent_screen_space_cue",
  "levelCount": 20,
  "scenicCameraMarkers": ["CameraFrontMarker", "CameraRearMarker"],
  "storyCutscene": {"id":"fictional_greeting", "arcadeEnabled":false, "skipEnabled":true},
  "score": {"baseSuccess":100, "comboBonusExample":50},
  "quality": {"targetFps":30, "profiledOnDevice":false},
  "theme": {"accent":"#5AFCD5","surface":"#0B1919","text":"#F5F9EE"}
}
```

Data entities:
- LevelDefinition: id, displayLabel, scenicViewGroup, cuePatternId, successObjective, optional dialogueId.
- VirtualCueState: cueId, status, animationPhase, scoreGranted, attemptId. No world position, person ID or vehicle ID.
- SessionState: currentLevel, phase, score, combo, pauseState, unlockedLevel, lastCompletedCue.
- SaveData: schemaVersion, maxUnlockedLevel, bestScoreByLevel, settings. Local only.
- WorldPreset: fictional ambient visual entities only; vehicle/crowd state cannot trigger score.
- StoryCutscene: id, title, skipOption, arcadeEnabled=false, nextScene.

## 7. Phased implementation

### P0 — Native smoke test
Import FBX mobile batch; independently open full editable source scene if needed. Run Unity compile, check camera markers and scene orientation, verify synthetic scene & scale, 9:16 HUD. Implement full simple loop with 1/20 scenic markers, pause, retry and symbolic input/score gating. Add local save. Target editor build before APK.

### P1 — Complete 20 levels
Create data-driven level configs and independent cue patterns. Add visual transition between scenic camera markers, result page and unlock flow. Add separate story cutscene, disable all arcade controls while it is active. Validate Android safe area and one debug APK if build environment permits.

### P2 — Visual production
Improve original generic 3D character and motor models, traffic variety, terrain/building textures, lighting, road surface and vegetation. Add NPC idle and ambient animations. Bake/import textures, mobile materials. Use color/motion feedback scoped to UI and clean audio settings. Aim at references' fidelity but document realistic limits.

### P3 — Android optimization and QA
Profile on actual phone with crowd, moving camera, UI effects. Quality presets: texture budgets, shadows, LOD, actor pooling, batching, frame time. Run build pipeline in CI with pinned Unity version and secured licensing/signing. Debug APK, artifact URL and actual install test before release. No unverified claims.

## 8. Acceptance / test plan

| ID | Test | Expected |
|---|---|---|
| MAP-01 | Import full and mobile FBX | 3D geometry visible; all 4 markers present; 5 generic traffic groups retained |
| CAM-01 | Level 1→20 | Scenic camera visibly shifts through 3D scene, HUD position independent |
| CAM-02 | Change level rapidly | Smooth visual transition, no invalid camera position; no matching target to any world object |
| UI-01 | Portrait 9:16 and tall Android | No clipped text/notch/control; target and arrow are virtual UI only |
| CUE-01 | Press on inactive icon | No score, no world behavior |
| CUE-02 | Valid virtual cue | One animation and one scoring event; no scene collision |
| CUE-03 | Rapid taps | No duplicate score or simultaneous token actions |
| PAUSE-01 | User pauses/backgrounds | UI cue, game clock and animation freeze; no score while paused |
| STORY-01 | Story cutscene with fictional character | No arcade HUD/token/scoring; skip works; hard transition to abstract game scene |
| STORY-02 | Story/player scene separation | Character and story vehicle never marked as a target or affected by gameplay |
| SAVE-01 | Restart app / level retry | Persist max unlock and best score; restart current attempt safely |
| PERF-01 | Representative busy scenic state | Record FPS, P95 frame time, peak RAM and thermal actual device; no fabricated results |
| BUILD-01 | Android debug build and device install | Native editor compile, APK and device install independently verified |

### Current verification record
- Blender scene and two renders generated and visually inspected.
- Full FBX reimport: 3,724 mesh instances; camera markers verified.
- Batched FBX reimport: 265 mesh objects; markers and generic vehicles preserved.
- Video output: 11 s, 720×1280 H.264, no audio. It is Blender render + UI animation, not Unity runtime.
- Unity compile/editor, Android build and physical QA remain unverified.

## 9. License, ethics, and source handling

All current procedural objects, fictional geometry, token artwork and scripts are original starter assets. No photos of public figures or real vehicle models are distributed in this package. References supplied by Habil are visual directions only. Any future third-party model/texture/audio must have compatible documented license. No scraping copyrighted imagery or real-world route information. Don't store signing credentials, access tokens or private information in repository.

---

## 10. Prompt lengkap untuk Claude Code

Copy the following prompt with this complete handover and ZIP assets.

```text
Bertindak sebagai Lead Unity Game Developer, Technical Artist, UI/UX Designer, dan Mobile Performance Engineer.

PROYEK:
MACET: Rakyat Menunggu, game arcade satire sosial 3D tentang pengalaman pengendara yang menunggu di satu simpang T fiktif di kota Indonesia. Target Android portrait 9:16, single-player offline, ukuran ringan, visual realistic-stylized, scene kecil dan immersive. Gunakan Unity 6 LTS yang terverifikasi kompatibel dengan toolchain, C#, serta GitHub Actions setelah project dan lisensi siap.

REFERENSI:
Baca seluruh UNIFIED_HANDOVER.md, README.md, docs/TEST_REPORT.md dan JSON validasi. Gunakan aset .blend, FBX full dan Mobile FBX, C# starter, dan video MACET-3D-Story-Arcade-11s.mp4 dalam paket ini. Preview PNG/MP4 merupakan render Blender, bukan bukti build Unity. Pertahankan visual neon mint, kontrol bundar dan world-first HUD. Jangan kembali ke dashboard rectangular AI-style atau 2D sebagai final engine.

SCOPE DAN BATAS:
- Satu simpang T fiktif, bukan lokasi nyata. Semua tokoh/kendaraan generik dan anonim, tidak meniru pejabat atau motorcade nyata.
- Tokoh pejabat fiktif menyapa warga dari kendaraan fiktif ber-atap terbuka hanya pada adegan cerita non-interaktif, tanpa target atau lemparan. Story scene terpisah dari scene gameplay; setelah cutscene tokoh/kendaraan cerita tidak ada di arena.
- Gameplay adalah arcade satire UI, target ikon virtual independen dari dunia 3D. Animasi token sepatu hanya berupa efek screen-space menuju ikon UI. Jangan membuat targeting manusia/kendaraan, raycast ke orang atau mobil, world-space trajectory, balistik, hit physics, reaksi tubuh, damage atau penandaan mobil pejabat.
- 20 level memvariasikan scenic viewpoint dan pola cue abstrak. Posisi kamera depan sampai belakang harus benar-benar bergeser pada scene 3D, sementara kesulitan/scoring adalah ritme ikon UI, tidak ditentukan jarak ke kendaraan/manusia.
- Lalu lintas generik bergerak, NPC pengendara/pejalan kaki dan pengatur lalu lintas fiktif sebagai ambience saja. Gunakan dialog satire tentang waktu menunggu. Tidak ada pengenalan orang, serangan, atau mekanik melawan petugas.

TUGAS AWAL (P0):
1. Periksa repository/toolchain yang tersedia, inisialisasi project Unity yang valid di repository baru yang terisolasi. Jangan memodifikasi repository saya yang lain.
2. Impor Assets/Macet3D dan FictionalIntersection-Mobile.fbx. Pastikan marker kamera depan/belakang dan hierarchy valid. Gunakan editor helper MACET/Create 3D Prototype Scene; perbaiki kompilasi jika ditemukan. Pertahankan versi sumber full FBX dan .blend.
3. Verifikasi actual Unity Game View portrait 9:16. Buktikan dua pose kamera di scene, pencahayaan, crowd geometry dan kendaraan generik. Jangan klaim APK/Unity build dari hasil Blender saja.
4. Pisahkan domain game dari scene/presentation: game flow, scenic controller, independent virtual cue, score, pause, save, HUD. UI tidak boleh membaca posisi scene untuk menentukan keberhasilan simbol virtual.
5. Rancang HUD neon mint berbentuk lingkaran/capsule, minimap fiktif, indikator level, skor, cue aktif/tunggu, tombol pratinjau dan Protes. Input gating untuk pause dan animasi mencegah skor ganda.
6. Buat level select, perpindahan level 1–20 berbasis data, result screen dan save lokal. Pastikan cue, scoring dan pause dapat diuji secara otomatis.
7. Tambahkan scene cerita terpisah untuk tokoh anonim menyapa warga dalam kendaraan fiktif; tombol hanya skip/pause, arcade state disabled. Kembali ke scene gameplay generik setelah cutscene.
8. Tambah tes Edit/Play Mode untuk validasi import, marker, transisi POV, cue aktif/tunggu, skor idempotent, pause, save dan pemisahan cutscene. Jalankan native editor dan tes aktual jika toolchain tersedia.
9. Konfigurasikan Android portrait build profile, package ID, CI reproducible setelah editor/license siap; generate debug APK hanya jika build berhasil. Jangan mengklaim kompatibel perangkat sebelum dites.

VISUAL & PERFORMANCE:
Gunakan art direction realistis-stylized, jalan kecil, tekstur/material berlisensi atau asli, bayangan, vegetasi, kendaraan ordinary, NPC anonim, camera movement natural. Batching kandidat sudah 265 mesh objects dari 3.724; ukur FPS/draw calls/memory pada perangkat nyata, bukan asumsi. Terapkan LOD, asset atlas, pooling, baked lighting, mobile PBR dan quality presets. Jangan memperluas map atau fitur di luar V1 secara prematur. Target 30 FPS sebagai tujuan, nyatakan hasil pengujian aktual.

DELIVERABLE:
Valid Unity project, model/prefab/scene, source code, data config, native screenshots level 1 dan 20, test report, README, changelog, debug APK jika berhasil, dan daftar pekerjaan art/optimization berikutnya. Berikan daftar masalah yang masih ada. Jangan menyamakan preview render dengan gameplay native.
Jangan membeli aset, mengubah visibilitas repo, memasukkan credential atau melakukan push/merge tanpa otorisasi yang sesuai. Kerjakan langsung tahapan reversible yang dapat dilakukan. Minta input saya hanya jika ada akses, keputusan atau device test yang benar-benar menghambat. Laporkan progres berdasarkan hasil konkret.
```
