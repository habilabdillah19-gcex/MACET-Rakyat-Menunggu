# RUSH v0.6.5 — Audit & Debugging
**Baseline:** RUSH v0.6.4 (Godot 4.8). No gameplay mode changes. Ambulans and Patwal remain production modes, 20 levels each, same OSM route, same collision rules, mission timer, patient comfort, stage progression, NPC yielding, controls and save data.

## Reproduced runtime bugs (8)
The deep test uses the real game scene, HUD input and physics entry point. Its evidence is tests/fx_v065/deep_baseline_v064.log (v0.6.4: 1/9 passed) and deep_* logs in the fixed release (9/9 per scene after fixes).
| Bug | Reproduced before | Fix and after |
|---|---|---|
| Help overlay allowed Pause to resume mission behind modal | false | modal actions gated; F1 closes Help and resumes only the prior pause state |
| Horn played while paused | false | pause/mission-complete guard |
| Siren could be reactivated after mission over | false | no warning action after terminal result |
| Horn could play after mission over | false | same result state guard |
| Brake+gas slip included throttle in FX while driving logic gave priority to brake | false | effective throttle is gas AND NOT brake; actual committed acceleration retained |
| Low FX quality never reduced mirror rendering | false | quality budgets change mirror resolution and refresh; same physical mirror camera |
| Filtered tire slip left tire squeal playing at zero speed | false | stop squeal below very low committed speed; slip still decays smoothly |
| Losing app focus let deadline run | false | focus loss/app pause releases controls and explicitly pauses; manual resume required |
Independent two-finger gas/brake already passed and remains passing. Ignore canceled touch, emulated desktop mouse duplicates, and movement controls while paused/result. Persist mute along with reduce motion, FX intensity and tier; actual new process settings round-trip passes.

## Additional physics/FX/audio hardening
- Compute presentation collision relative motion from committed projected player displacement versus the ordinary actor's previous/current world position. Collision FX position approximates contact against the game body bounds (side/rear/front), selected from the same accepted contact event. Underlying game collision damage, scoring and rollback are unchanged. Material is still an actor-class estimate, not measured mesh-contact material. The shared telemetry is an estimate, not a vehicle dynamics solver.
- Separate road seam and collision sound players, preventing them from cutting each other off. Near-miss warning has a 0.65-second retrigger debounce. Particle budget respects intensity; stopped wheels silence squeal.
- Master audio hard limiter with -3 dB pregain, -1.2 dB ceiling; actual engine mix records captured through Godot AudioEffectRecord using the software dummy audio output. No external audio or songs added.
- Mirrors: low = 50% native width/height (~25% render target pixels), requested at up to 20 Hz; medium = 75% (~56% pixels) up to 30 Hz; high = native resolution, per-frame. Rear views, pause and terminal state disable mirror render targets. Physical mirror positions and reflection directions are not changed. These are budgets, not measured Android FPS.

## Actual renderer findings and fixes
During real Forward Mobile and OpenGL Compatibility rendering on a desktop CPU renderer, found:
1. **Road mesh backface:** all five flat road/driveway surfaces in osm_corridor_v063.glb had down-facing normals and winding. The renderer showed green terrain through the road. Repaired triangle indices and normals, including the shared index accessor across three surfaces. Verified every position array SHA-256 unchanged; 74 top-facing triangles total for five affected surfaces; OSM fork geometry residual remains 2.8e-05 m (numeric correspondence, not survey accuracy). Private driveway remains fictional.
2. **Reversed rear ambulance label:** repaired its local X reflection and winding; actual label is correctly readable when viewed from the rear.
3. **Overlapping HUD text:** consolidate production destination telemetry into one layout with spaced baselines (distance, countdown, patient/safety, tempo, level, comfort, speed, destination, route guidance and courtesy count); avoid duplicate incident text while preserving the 3D incident label. No new cards or black text outlines.
4. **Overexposed environment:** reduce excessive directional/ambient energy and warm fog, preserve day/night/wet variants. This is a lighting correction, not a hyper-realistic art overhaul.
Reproduction: tests/repair_render_assets.py includes idempotent geometry repair. If regenerating the GLB from Blender, fix source normals/winding and rear label there as well; do not revert the corrected export.

## Reproducible tests
```sh
godot --headless --editor --import --path . --quit
python tests/run_v065_audit.py
python tests/compare_v065_matrix.py
python tests/check_osm_corridor_v063.py
# Settings round-trip: isolated temporary XDG_DATA_HOME, not a player's saves
godot --headless --path . --script "$PWD/tests/settings_roundtrip.gd" -- --write-settings
godot --headless --path . --script "$PWD/tests/settings_roundtrip.gd"
# Real desktop renderer and actual render-to-PNG/audio-bus capture:
godot --rendering-method mobile --rendering-driver vulkan --path . -- --level-audit --destination-audit --render-fx-audit --ambulans --level=1
godot --rendering-method gl_compatibility --rendering-driver opengl3 --path . -- --level-audit --destination-audit --render-fx-audit --patwal --level=1
```
Final 65/65 headless scene/audit invocations pass, no script errors or object leaks. Includes 40 seeded complete missions, 6 original targeted FX probes, 4 deeper regression probes, 8 failure/route/contact probes, production menu and 6 legacy regressions. All 40 missions still match the v0.6.3 release distance/time/station/speed/passes/medal/safety/condition and ticks, over 204,492 physics ticks, 0 sampled NPC overlaps. Settings write and fresh process reopen both pass. OSM check passes.

The graphical tests use an actual desktop Godot render pipeline with Mesa CPU software Vulkan (Forward Mobile) and OpenGL (Compatibility), not a dummy/headless rendering run. Audio mixer capture uses software dummy output; PCM analysis can test clipping, but not a physical speaker or subjective authenticity. No Android device, APK installation, hardware performance or hyperrealistic asset parity has been verified. PNG test captures are actual Godot frames at 480x854 and 854x480, not marketing screenshots; low-poly art remains.

## Claude Code continuation prompt
You are the senior Godot gameplay/technical art/audio QA engineer. Start from RUSH v0.6.5, not v0.6.4 or the older offline showcase. Read this audit and RUSH_FX_v0.6.4.md, preserving the fixes from v0.6.5, then run tests and inspect the actual scene. Use source ZIP or overlay patch on the exact v0.6.4 baseline. Preserve all current game mechanics and OSM topology, active two modes, HUD contrast and row spacing, correct road normals, vehicle label, modal/focus behavior, mobile mirror budgets, and collision events. Do not advance a mission while paused or after it has finished; never grant score for near misses. 
Next phase: genuine high-fidelity Blender artwork, correct physical vehicle interior and outdoor material PBR; Android hardware validation on portrait and landscape, touch/multitouch, actual GPU renderer and shader quality, acoustic listening/voice-priority/mix tests. Report measured FPS and performance only on identified device and selected settings. Preserve real map attribution. Use existing verified route geometry and do not regenerate it from illustrative scenery. 

### Final graphics/audio evidence
Both actual graphics probes exited 0 after visual corrections: Ambulans Vulkan 1.4.305 Forward Mobile / Mesa llvmpipe and Patwal OpenGL 4.5 Compatibility / Mesa llvmpipe. Six real scene captures were saved in portrait and landscape with a controlled FX event. No shader or script errors; the software OpenGL VSync warning is environmental. Road appears asphalt rather than green terrain, rear AMBULANS label is readable, HUD rows no longer collide. The actual mixed PCM captures are non-silent, stereo and contain zero clipped samples; see tests/fx_v065/audio_mix_check.txt for peak/RMS. Separate evidence ZIP contains comparison frames (before/after) and actual final mixed WAVs. No physical device audio listening or mobile GPU benchmark is claimed.

Software Vulkan driver obtained from official Debian package, matching Mesa 25.0.7: https://packages.debian.org/trixie/amd64/mesa-vulkan-drivers/download (download SHA-256 verified against Debian package page). Driver is local QA infrastructure only, not included in project ZIP.
