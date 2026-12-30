# RUSH / TOT-TOT-WUK-WUK — repository agent instructions

## Scope and authority
- Current baseline: Godot 4.8 stable, RUSH v0.6.6. Read RUSH-v0.6.6-CHATGPT-HANDOVER.md, RUSH_NPC_v0.6.6.md, RUSH_AUDIT_v0.6.5.md and RUSH_FX_v0.6.4.md. Older docs are historical.
- Production modes Ambulans and Patwal only; 20 levels each. Preserve safe service missions, destination/full-stop dwell, patient comfort, traffic, NPC, pause/mute/focus behavior; no Arcade/Rakyat resurrection or reward for harm or blocking a real convoy.
- Preserve OSM geometry, attribution, local origin and minimap agreement. Pedestrians remain within fictional walkable destination area.
- Target Android portrait and landscape, eye POV plus optional rear, physically placed mirrors, minimal icon HUD, functional gas/brake/steer/sein/klakson/warning, speedometer and record celebration.

## Repo and execution
- Confirm repo remote, HEAD, uncommitted changes and tools. Feature branch and reviewable changes; never overwrite or duplicate work. Do not force push, merge, publish, sign or release without approval.
- Godot runtime; Blender editable authoring and reference render. Retain source/.gdignore; selective GLB staged import. Do not bulk-regenerate historical Blender files or overwrite newer GLB fixes. Keep original/licensed assets, manifest and node contracts.
- No credentials, keystores, signing passwords, caches, build outputs, videos or .blend1 backups in Git. Follow existing .gitignore and LFS conventions.
- Use event-driven physics-reactive NPC/VFX/SFX. Maintain verified procedural fallback; new rig, mocap, active ragdoll and Android device performance are not yet verified.
- Report actual work. Headless tests do not prove hardware or visual validation.

## Verification
Run from project root:

    godot --headless --editor --import --path . --quit
    python tests/run_npc_v066.py
    python tests/run_v066_regression.py
    python tests/compare_v066_matrix.py
    python tests/check_osm_corridor_v063.py

Run impacted asset checks, actual render and mixer, and device QA as applicable. Historical baseline 6/6 NPC + 65/65 regression including 40/40 missions; rerun at exact new SHA. Report failed/skipped/unavailable tests. Never claim Blender render as gameplay or software rendering as physical Android evidence.
