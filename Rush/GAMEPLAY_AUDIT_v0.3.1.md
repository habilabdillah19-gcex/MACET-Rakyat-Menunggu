# TOT-TOT WUK-WUK v0.3.1 — Gameplay Logic Audit
Date: 26 December 2026 | Godot 4.8 stable, GDScript

## Scope
The v0.3 project had a successful basic smoke test, but its driving/traffic interactions needed deeper behavioral tests. This patch fixes arcade motion and generic traffic continuity while preserving the existing scene, maps, physical mirrors and UI. The fictional motorcade remains an ambient event within ordinary simulated traffic. There is no targeting of real escort vehicles, real convoy behavior training, blocking incentive, or collision reward.

## Findings and fixes
| Issue in v0.3 | Fix in v0.3.1 |
|---|---|
| Vehicle condition multiplied current speed every physics tick, causing disproportionately strong deceleration at lower health | `scripts/drive_model.gd`: condition scales acceleration/max speed; speeds use consistent per-second integration, independent of refresh rate. Distance via trapezoidal integration. |
| Gas + brake depended on sum of acceleration terms | Explicit brake priority; braking reduces speed to 0, no reverse; coasting releases speed gently; throttle can accelerate from rest. |
| NPC state was modified during iteration, so a follower might see some actors before and some after an update; opposite lane and fictional ambient actors did not share ordinary spacing logic | `scripts/traffic_model.gd`: snapshot every active actor, calculate changes from same tick, resolve stable front-to-back generic spacing, commit all actors before transforms. Ordinary forward/reverse traffic and fictional ambient vehicles use same generic clearances; front actors are not pulled by a driver behind them. |
| Actors looped/teleported to the other end of the visible route | Finite route boundary retires NPCs; does not wrap to a visible position. Continuous streaming/replenishment is a later expansion, with visibility-aware entry. |
| Analog speed needle could lag collision-adjusted speed by one tick | Instrument, HUD, engine pitch and all mirror-camera poses read the final committed game state. |
| Only basic smoke tested input wiring | Added actual root-scene test harness calling HUD InputEventScreenTouch path, multi-input release, continuous motion, synchronization and pause. |

## Actual verified results — 10/10 PASS
Run `godot --headless --path . -- --gameplay-audit`. All results from the real Godot runtime. Log is at tests/gameplay_verified.txt and structured result at tests/gameplay_verified.json.

| ID | Test | Actual result |
|---|---|---|
| G01 | Throttle from rest 2s; equal 30/60/120 Hz integration | 14.4 km/h at every step frequency |
| G02 | Damaged condition 75%, throttle from 21.6 km/h for 2s; brake priority | 33.66 km/h; braking wins; no reverse |
| G03 | Actual portrait HUD touch gas for 1s then brake including concurrent gas | 21.6 → 28.8 → 4.68 → 0 km/h; stopped remains stationary |
| G04 | Landscape gas + steer simultaneous, independent finger release; clear held controls | PASS |
| G05 | Ordinary traffic ahead with a slower player behind; reversed actor update order; opposing traffic | Same forward actor states as no-player scenario; order invariant; direction consistent |
| G06 | Generic ordinary follower approaching stationary ordinary leading vehicle, 12s synthetic scenario | Stopped without overlap; min simulated body clearance ~3.00 m (arcade fixture not real driving guidance) |
| G07 | Finite scene exit | Retires after boundary, no wrap |
| G08 | Actual root scene including cameras, positions, HUD and speed needle | 600/600 physics steps (10s) checked; shared world and transforms match |
| G09 | Pause | Player motion stops |
| G10 | Independent traffic-model simulation of 25 seeded actors over 60s | 9 retired with no wrap; no same-lane overlap; 3,600 ticks |

Regression checks: `--smoke` passed; OSM mesh audit 1,416 vertices passed; physical cabin mirror projection audit passed. No scene geometry or texture asset was replaced in this patch. This is arcade game logic, not a real driving safety or calibrated vehicle physics model.

## Apply to Claude's existing v0.3
Option A (recommended for complete baseline): extract v0.3.1 Godot Run Project into a fresh folder. It has all runtime assets. Existing full v0.3 Blender source can be retained separately.
Option B (if Claude has already begun editing): extract the Gameplay Patch ZIP into a temporary folder and inspect differences; copy changed code/docs into the project root after reviewing current repo state. Do not blindly overwrite newer work. Merge `scripts/main.gd`, add `drive_model.gd` and `traffic_model.gd`, merge new tests/docs. Preserve the visual/art changes made later by Claude. Do not import another project's source.
- `project.godot` version bumped 0.3.0 → 0.3.1; engine unchanged.
- `scripts/drive_model.gd` new pure arcade drive model.
- `scripts/traffic_model.gd` new deterministic generic simulation solver.
- `scripts/main.gd` uses both and runs `--gameplay-audit`.
- `CLAUDE.md` updated with this patch note; `README.md`, audit table and structured/test logs.

## Remaining work for Claude
1. Run all four regression commands plus the new gameplay audit BEFORE modifying visuals.
2. Demonstrate from actual Godot rendered gameplay and an Android device: pedal holding and simultaneous input, speedometer + physical needle, vehicle poses and rear mirrors, ordinary collisions, persistent record. Record genuine screenshots/video and test logs; not offline Blender or headless frames.
3. Replace abstract lane-offset movement/collision with a validated real-time arcade vehicle controller (if needed), add ordinary NPC lane changes and safe merging on shared world state, continuous OSM chunk streaming and reliable offscreen spawn/despawn. Finite slice currently retires NPCs at boundary without replenishing; disappearance at the scene edge remains a visual QA concern. Neither higher graphics quality nor Android SDK availability was established by this audit.
4. Continue CLAUDE.md P1/P2–P4, while keeping the new deterministic motion solver/acceptance tests. Preserve fictional siren event and reward safe driving rather than interference with road users.

## Reproduce
```sh
godot --headless --editor --import --path . --quit
godot --headless --path . -- --smoke
godot --headless --path . -- --gameplay-audit
python tests/check_mesh.py
python tests/check_cabin.py
```
The actual headless process is verified; phone GPU rendering, real touch hardware, audio perception, FPS and APK are not verified.
