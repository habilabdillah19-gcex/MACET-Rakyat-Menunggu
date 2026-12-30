# RUSH v0.6.6 • Damar, experimental apron marshal

## Review scope

The unchanged input archive SHA-256 is d5309854b8b01f8efe7237bb57b7cc6f25c30fd9a089672e126c17b42f90fe62.
No upstream RUSH checkout was identified. This is a standalone working copy and review patch. Never extract over a live checkout. Compare against HEAD first. No new repo, remote changes, release or APK.

* Original Blender character Damar, orange uniform, cap, boots, layered pockets. Original script and geometry in source/apron.py. No external character textures, recordings, mocap or purchased assets. The supplied historical Blender files were inspected separately, see evidence/assets.log. No historical bulk export. Existing game asset licenses and OSM attribution remain unchanged.
* Selective glTF 2.0 export after Cycles render. 15 deform bones, rigid single-bone weighting of mesh sections, 7,420 triangles, 8 material primitives, Principled constants, UV0, tangents, metre scale, +Y up, facing -Z. Blender reported optional Draco unavailable. GLB is uncompressed. No studio lights, plane or camera in runtime export.
* Only the designated crossing actor uses the rig on Medium and High. Low and missing-model paths keep the existing procedural actor. The hidden fallback geometry remains allocated. No extra world movement, AI clock or audio trigger. Pelvis, head, torso, limbs and flat-ground ankle targets are computed by npc_pose.gd. World motion and decisions remain in pedestrian_crowd.gd. No changes to traffic, mission rules, OSM, HUD or vehicle FX. Baseline destination tolerance is speed below 0.65 for 0.5 s inside the bay. It allows slight residual movement.
* DamarMotion.blend contains an editable 300-frame in-place diagnostic action recorded from the Godot pose probe at 30 Hz. It is excluded from runtime. The three stride images are Cycles replays of frames 58, 65 and 72. Damar.png is the rest pose. No gameplay imagery is included.
* Pending visual gate. Stylized segmented anatomy, hard joints, possible seams at shoulders and hips, no detailed skin or fabric maps. Ankle residual measures the support bone only. It excludes twisting at toe and heel during turns. No claim of slide-free deforming surfaces, terrain IK, joint constraints, active ragdoll, clip blending, motion matching or root-motion clips. Full crowd replacement, cabin/environment upgrades, mobile tuning and release QA remain open.

## Reproduction from project/

Use Godot 4.8 stable 6b1d9928d, Python 3 and Blender 4.3.2. Run in a clean copy with isolated user data. Source files and logs are separated. The historical tests/npc_v066 output directory was omitted to avoid stale results.

```sh
godot --headless --editor --import --path . --quit
python tests/check_marshal.py
godot --headless -s tests/marshal.gd
godot --headless -s tests/marshal_crowd.gd
python tests/run_npc_v066.py
python tests/run_v066_regression.py
python tests/compare_v066_matrix.py
for name in osm_corridor_v063 cabin cruiser livery mesh; do python tests/check_$name.py; done
blender -b -t 5 --python-exit-code 1 -P source/apron.py -- ../staging
blender -b source/Damar.blend -t 3 --python-exit-code 1 -P source/replay.py -- ../evidence/marshal.jsonl ../staging
```

For a fresh replay replace the JSONL with the absolute path printed by the first Godot probe. The probe writes under user://. Keep staging separate. Render screenshots and audio require a working graphical display. Run the existing inspection on a display with the command below. Its fixed inspection camera and staged rear view do not constitute a gameplay showcase.

```sh
godot --rendering-method gl_compatibility --path . -- --level-audit --destination-audit --npc-render-audit --ambulans --level=1
```

## Proposed review sequence

1. Compare project/ with the selected branch. On a clean feature branch add only new source files, the GLB and import settings, and tests/check_marshal.py. Check source/.gdignore and repository LFS rules.
2. Run git apply --check ../review/runtime.patch from the repository root. Review conflicts manually. Apply only to matching code and add the two marshal GDScript probes. Rerun all checks at the resulting SHA. SHA256SUMS lists every new or modified implementation file in this package.
3. Inspect the actual Godot skin, both modes, both orientations, near and far camera, warning reactions, audio and quality changes before wider deployment. Measure Android frame time, touch latency and memory on hardware.
