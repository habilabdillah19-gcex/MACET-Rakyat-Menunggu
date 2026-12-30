# TOT-TOT WUK-WUK v0.5.3 — Safe lane continuity HUD
26 December 2026 | Blender source + Godot runtime. v0.5.2 controls and 20 levels unchanged.
 
## Implemented
- Rakyat only: translucent mint chevrons as actual 3D mesh authored in Blender (source/Lane-Guide.blend, source/build_lane_guide.py, assets/models/lane_guide.glb). The marker group follows existing projected road centerline, remains in the current lane, and has scene depth so vehicles/cabin can naturally occlude it. Main cameras share the same world; no independent mirror overlays.
- Green means continue in current clear arcade lane. Do not draw projected movement of another vehicle, don't predict its passing route, and don't recommend occupying another lane. Hide chevrons when the presently occupied corridor is not clear, the player is stopped or between lanes, the stage finishes or safety fails. This is fictional UI assistance, not a real-road navigation or safety guarantee.
- Small yellow/amber edge bracket for ordinary simulated traffic already alongside. This is present-occupancy feedback, not prediction of passing path, ETA, or interception. The fictional service group is deliberately not tracked for this cue. Existing siren and mirror ambience are preserved, but no targeting/obstruction reward.
- Patwal has no new indicators. No change to score, NPC movement, route model, selected level, progress, mirror, controls, safe distance, or time budget.
- Preview rendered in Blender from editable art, icons composited from original SVG. Not Godot pixel capture or final hyperrealistic art.
 
## Audit
- tests/check_lane_guide.py: actual GLB geometry (two layers), alpha-blended emissive materials from Blender.
- --level-audit --assist-audit --warga: clear present lane geometry aligned with route, ordinary left/right adjacency, group excluded from indicator, occupied/current off-center/stationary hides, all three cameras, pause/resume, distance/score unaffected.
- --level-audit --assist-audit --patwal: no cue nodes in Patwal.
- Regression --steer-audit both roles, HUD and camera Rakyat, collision logic Rakyat, full-run L20 Rakyat and Patwal. Both full L20 passes have same distance/time/safety as v0.5.2; 40/40 original full runs from v0.5.1 preserved. Actual GPU/Android device test remains open.
 
## Blender handover
See BLENDER_PRODUCTION_HANDOVER.md and the World Source / Vehicles Source archives. Extract with the runtime project. All artwork is editable; use Claude Code to improve Blender visuals, re-export GLB, validate Godot, then record actual gameplay. Do not claim hyperrealistic final or APK without on-device visual evidence.
