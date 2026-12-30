# RUSH v0.6.4 — Physics-reactive VFX / SFX
Baseline: TOT-TOT WUK-WUK v0.6.3 Godot 4.8, Ambulans & Patwal, 20 levels each, existing OSM corridor and physical destination gate. No Arcade in production menu. This release is an effects integration, not a replacement of driving, collision, NPC, save or mission logic.

## Shared event contract
Every committed physics tick in scripts/main.gd publishes an event snapshot to scripts/rush_fx.gd. It contains:
- Player's committed speed in m/s; previous committed speed; actual acceleration from the difference / delta; gas/brake precedence; steering; road wetness; vehicle body condition and impact acceptance in the existing domain loop.
- Surface: asphalt on modeled public corridor, concrete at fictional private driveway/apron (the scene material is also changed to concrete). The actual station crossing at the seam raises a bounded suspension/road-impact cue.
- Estimated grip and slip from Drive.effect_telemetry(), including braking load, steering, throttle, speed and wetness.
- Current ordinary NPC positions and speeds from the shared world, nearest body clearance, side close-pass and front closing risk.
- Accepted collision with opposing/relative motion, estimated game mass and material class, relative speed, estimated impulse (N·s), estimated force (N), and bounded severity from that same event. No second trigger during existing collision cooldown.
- Mission time pressure and abstract patient risk if applicable; current warning/strobe, night conditions, pause/mission-finished state.

Physics is still the baseline **kinematic arcade model**, not a rigid-body wheel/drivetrain/mesh-contact solver. RPM, gear, grip, slip, mass, collision impulse/force, material classification and suspension impulse are synthetic gameplay estimates derived from committed motion and configured game values. Material classification uses actor types, not collision mesh material IDs. There is no real-vehicle performance or medical calibration. A future true vehicle solver can feed this same event interface without changing presentation/controls.

## Visual FX
1. Velocity-driven radial blur: screen-texture shader, center sharp; only peripheral samples, bounded, no overlay over HUD controls. 3 taps in low tier, 5 in medium/high; reduce-motion disables blur.
2. FOV: speed and positive acceleration -> smoothed offset from authored POV / near / far camera, max approximately +5° at full; no effect on world coordinate or physical mirror cameras.
3. Camera shake: small bounded translation/rotation responding to acceleration, braking, slip, accepted collision and driveway surface seam. It is always relative to baseline camera, never accumulated. Reduce motion disables FOV/shake.
4. Near miss: amber peripheral risk cue and short auditory alert when committed body clearance/closing risk triggers. No score bonus or collision avoidance assistance.
5. Tire FX: shared slip and grip determine dry tire smoke and dark skid marks; wet road suppresses dry smoke and modifies visual marks. 2 tracks for van, 1 motorcycle track. The mark ring pools up to 64 marks, 16/32/64 quality caps.
6. Collision particles: reusable burst emitter, actual accepted contact only; force severity and material class determine amount, velocity, brightness, lifetime and particle color. Metal warm sparks, plastic muted debris, rubber dark debris. Random variation is seeded per game.
7. Selective emissive glow: dedicated additive billboard halos and emissive materials for source lights only (headlights at night, actual braking for tail lights, authored warning/strobes); no full-scene excessive glow. Player and nearest visible NPC emitters. Separate modeled lamp materials, limited source pool; no bloom of HUD. GPU pixel quality requires review.

## Sound FX
1. Separate original van/motorcycle engine loops, virtual RPM automatic gear mapped to actual speed plus throttle/acceleration, smooth RPM/pitch/volume. Engine does not affect motion.
2. Shift transient on hysteretic gear change, varied pitch.
3. Tire squeal driven from **same grip/slip** snapshot as smoke/skid marks.
4. NPC traffic loop follows actual actor transform, spatial attenuation and Godot physics-step Doppler; closest/speed-weighted stable voice assignments (2/3/4 pooled voices).
5. Wind rises with speed, quiet/stops when stationary.
6. Material-aware impact sound (metal/plastic/rubber; 3 original generated WAV variants each), derived from exact accepted collision event also driving particles/shake. Surface seam cue uses a quiet rubber/bump variant.
7. Adaptive non-musical tension pulse changes interval/volume with deadline, patient risk, proximity/near miss. Alert is separate. Existing original fictional siren/horn and record sound remain.
8. Pause/mute/scene transition stop/resume correctly; no sounds alter progression. Particle timing, variant selection, pitch and pulse timing vary via seeded RNG.
All extra WAVs are original procedural SFX under assets/audio/fx. Reproduce using tests/generate_fx_audio.py (NumPy). No external song, siren recording or sample.

## Mobile quality and accessibility
Help (?) contains Motion FX (full/reduced), intensity 40/70/100%, quality Auto/Low/Medium/High, retained in user://rush_fx_settings.cfg. Desktop keys B/N/K respectively. HUD remains outside the scene effect layer. FOV/shake reset on pause and camera change. Mute still operates globally.
- A single reusable impact emitter and tire smoke emitter; bounded marks and light halo pool; built-in 3D culling with explicit particle visibility AABB; frustum and distance for local source glow. Headlight/tail emissive materials still visible in mirrors.
- Low/medium/high: 10/20/30 smoke particles, 16/32/64 skidmarks, 3/7/12 halo candidates, 2/3/4 NPC audio voices and distance 22/30/42 game metres. Bounded collision burst and shader work.
- Auto starts medium; rolling actual FPS evaluation reduces tier below ~31 FPS and raises after sustained >55 FPS. Headless no auto FPS changes because dummy rendering is not a benchmark.
- This is a mobile-oriented starting budget, not a verified device FPS target. Actual Android GPU/profile, shader quality, motion sickness, audio mixing and touch experience still need real device validation.

## How to build / tests
Use Godot 4.8 stable. Open project.godot, F5, choose Ambulans/Patwal. Existing keyboard/touch controls and portrait/landscape preserved.
```sh
godot --headless --editor --import --path . --quit
godot --headless --path . -- --level-audit --destination-audit --fx-audit --ambulans --level=1
godot --headless --path . -- --level-audit --destination-audit --fx-audit --patwal --level=20 --reduced-motion
python tests/run_fx_audit.py
```
The game imports only assets and source; tests/.gdignore avoids importing historical CSVs as translations.
Read tests/fx_v064/ for real logs. Tests execute scene controls, physics, pause, actual collisions and destinations, not a device/GPU render. Sound playback state asserts engine nodes/variants/Doppler assignment, not subjective acoustic quality. Baseline release logs remain in tests.

## Claude Code instruction (copy/paste)
You are the Senior Godot 4.8 Gameplay / Technical Audio / VFX Engineer. Continue the existing RUSH v0.6.4 (based on v0.6.3); do not recreate the project or replace OSM geometry. Read RUSH_FX_v0.6.4.md, scripts/drive_model.gd, scripts/main.gd, scripts/rush_fx.gd, scripts/rush_screen_fx.gdshader, scripts/hud.gd, scripts/session.gd and audit logs first.
Preserve two active service modes, 20 levels each, patient stability/comfort, timer, voluntary NPC response, physical arrival, all input, records, mirror positions, and OSM inset. Inspect and run the supplied implementation, then validate native Android portrait/landscape rendering, shader compatibility, local bloom alignment, realistic physical acoustics, UI legibility, voice priorities and reduced-motion controls. Keep VFX and SFX on the same gameplay event snapshot; no decorative effect at rest, no bonus for risk/collision, no scripted teleport or visual-only fake speed. Improve the existing solver's telemetry only with explicit tests and document estimates versus physical calculations. If a full rigid-body wheel model is later requested, implement as a separate physics phase and rerun the complete matrix.
Use Blender for realistic assets, mobile LOD, PBR, actual model lamp anchors, and optimized textures. Deliver Git diff, QA logs and actual on-device gameplay capture only after measured tests. Do not claim hyperrealism or measured FPS from a headless test. Do not claim an APK or video has been reproduced if not actually built/rendered.

## Verified release audit
Godot 4.8 stable headless import succeeded. The final 56/56 runs succeeded: 40 full seeded destinations (20 each), 6 focused FX/shader-node/audio-state/quality/scene probes (including reduced motion), 8 failure/route/contact probes, 1 production menu gate, 1 legacy gameplay regression. All 40 finished routes have identical distance, elapsed time, final speed, station, condition, safety, passes, medal, and tick count vs recorded v0.6.3 release results; 204,492 physics ticks and zero sampled NPC overlaps. No script errors or object leaks in release logs. The report is runtime-state evidence, not a claim of pixel-level or real-device verification.
