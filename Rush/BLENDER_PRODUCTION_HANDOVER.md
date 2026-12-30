# Blender-first visual production handover — TOT-TOT WUK-WUK
For Habil Abdillah / Claude Code — 26 Dec 2026.
 
## v0.6.3 update (authoritative)
Use OSM_RUSH_DEBUG_v0.6.3.md and source/osm_corridor_v063.blend, incident_cone.blend, source/build_osm_corridor.py, extracted OSM fixture/GeoJSON, prior two fictional facility .blend files. Keep connected actual public exit and separate fictional forecourt. Current geometry follows source centerline math; lane widths/urban assets illustrative. Preserve dynamic incident and comfort/time trial. Capture actual engine footage after GPU testing.

## v0.6.2 historical update
Add editable Blender files source/destination_access.blend, source/hospital_destination.blend, source/service_destination.blend from Destination Patch; export by source/build_destinations.py. Fictional extension only, baked signage and local origin. Read DESTINATION_AUDIT_v0.6.2.md; keep shared OSM main asset, stop-in-bay logic and Service Rush. Validate true Godot visual capture.

## v0.6.1 historical update
The two service modes Ambulans and Patwal are the only production menu choices. Read RUSH_AUDIT_v0.6.1.md. Keep v0.6 Blender sources, reuse world art and existing cabin models. Capture real Godot gameplay demonstrating varied voluntary NPC response and deadline; previous 300s concept video is obsolete.

## v0.6.0 historical update
Use the new v0.6 runtime and Mode Patch plus earlier v0.5.3 World and Vehicles source archives. New editable geometry: source/Fictional-Ambulance-Exterior.blend and source/Fictional-Arcade-Bike.blend with selective build scripts. Ambulance interior still generic and next production task. Closed fictional Arcade reuses exactly the same world art; no additional real-world operational detail is needed. Read MODES_AUDIT_v0.6.md. Use all new modes in genuine engine visual QA.
 
## Decision
The realistic visual world must be produced as editable 3D geometry in Blender, then exported to Godot. Do not pass static AI images as gameplay, baked photos as vehicle interiors, or still concept render as engine footage. Existing assets are prototype meshes, not final hyperrealistic work. Trajectory in v0.5.3 is also an actual authored Blender mesh animated/positioned by Godot in the shared 3D scene. The game remains fictional, safe-driving and service goals; no real convoy route tracking, targeting or blocking guides.
 
## Files and extraction
Extract these archives into the same local project directory, preserving paths:
1. `TOT-TOT-WUK-WUK-v0.5.3-Godot-Run-Project.zip` — Godot runtime, GLB assets, scripts, PBR texture prototypes, levels, tests.
2. `TOT-TOT-WUK-WUK-v0.5.3-Blender-World-Source.zip` — editable city Blender scene, procedural original world scripts, public OSM fixture and audit.
3. `TOT-TOT-WUK-WUK-v0.5.3-Blender-Vehicles-Source.zip` — editable Carry cabin/exterior, original touring bagger, fictional service sedan, lane guide and generation/preview scripts.
4. Use the newest `CLAUDE.md` and this document. If already working on v0.5.2, apply Assist Patch instead of replacing the runtime project. Keep source/.gdignore to prevent unintended .blend imports into runtime.
 
### Canonical inputs
- source/TOT-WUK-TEXTURED-CITY.blend: prior editable world, current street mesh and fictional architecture/foliage, OSM topology checked numerically. Public OSM centerlines are verified on a segment, not surveyed accuracy; buildings, widths and elevation remain approximate.
- source/Carry-inspired-Cabin.blend and Carry-inspired-Exterior.blend: original compact cab-over pickup based on manufacturer dimensions, right-hand-drive optics, rig with hands. 
- source/Bagger-Patwal-Prototype.blend: original touring motorcycle concept based on civilian BMW K1600B reference; fictional color accents; no official identity.
- source/Service-Car-Livery.blend and escort_base.glb: original fictional ambient vehicle artwork.
- source/Lane-Guide.blend: two-mesh mint chevron; authoring input, not predictive routing.
- assets/textures: original asphalt, normal, concrete, vinyl, contact and paint texture assets.
- data/osm_road.json, osm_geometry_audit.json; data/carry_reference.json, cruiser_reference.json, bmw_k1600b_reference.json, service_livery.json: preserve source provenance.
 
## Work plan for Claude Code (Blender → Godot)
1. Inspect and open each .blend in Blender; audit units (metres), origins, axes, wheelbase, handedness, draw calls, materials and real rig orientation. Use manufacturer civilian reference dimensions rather than photographs of actual units. No actual insignia, identification or operational details. 
2. Improve models: real silhouette and proportions, curves and panel gaps, tire tread, lamps/glass with appropriate roughness and thickness, interior hardware and dashboard, steering arm/wrist IK, separate meshes and pivots. Compare silhouettes with public manufacturer civilian references; don't inflate primitive detail with disconnected geometry. All new geometry/textures should be original or appropriately licensed. Keep 3D optical mirror geometry and glTF node contracts.
3. Improve the city: preserve validated road geometry and lane topology. Build architecture with window recesses, streetlights, sidewalks where appropriate, varied foliage, asphalt seams, weathered PBR, believable scale. Do not copy protected street imagery or another game's assets; use original geometry and authorized textures. The current topology is a limited existing public OSM segment; do not claim a full photogrammetry model or exact building positions. Preserve ODbL attribution.
4. Materials: bake/export compatible PBR textures for albedo (sRGB), normals and roughness/metalness (linear). Avoid procedural nodes that become flat white in glTF. Check real reflections and glass materials in Godot; use lighting restrained bloom, shadows, contact occlusion, dynamic dusk/night and rain. Deliver texture provenance.
5. Render high-quality reference art in Blender Cycles with clear camera placement, adequate samples/denoise where supported. Test native portrait 1080x1920 and landscape 1920x1080. In-scene geometry (near/far), physical driver eye, correct mirror position, hand/stang movement. Avoid over-wide lens distortion, enormous unused roof/sky, noisy textures, toy-like cars or unreadable gauge. Show the actual .blend render and state clearly that engine footage is still separate.
6. Export selected model assets to GLB with +Y up and Godot -Z forward, metres, UVs/normal tangents, correct physical anchors. Preserve required paths/names (SteeringWheelRig, SpeedNeedleRig, MirrorSurface* and signal/warning nodes). Do not use outdated bulk export if it overwrites newer models; use current selective generator/export pipeline, keep a backup, compare before/after and run tests/check_cabin.py, tests/check_cruiser.py, tests/check_livery.py, tests/check_mesh.py.
7. Make runtime integration truly playable: existing Godot Mobile renderer, same traffic world, stable frame rate and memory. Use LOD, mesh reuse/instancing, texture atlases, culling and modest shadow/light budgets; test the real target Android handset in portrait and landscape. Treat 30 fps stable as a minimum target and 60 fps as optional target; profile actual FPS/frame time/memory, don't promise. Preserve controls and safe gameplay logic/medals/20 levels, tests and physics.
8. Export/record actual Godot game after device validation. Clear labels for Blender renders vs actual recorded gameplay. A screenshot/video is not evidence of a signed APK.
 
## Example commands
Run from root with installed Blender and Godot. Use tool versions already installed locally; current authoring uses Blender 4.3 and Godot 4.8. Do not blindly update without verifying project compatibility.
```sh
# Regenerate the actual lane cue artifact from Blender, or open the .blend directly:
blender -b --python source/build_lane_guide.py
# Reference design render from editable scene (offline 3D, not device capture):
blender -b source/TOT-WUK-TEXTURED-CITY.blend --python source/preview_lane_guide.py
# Import and validate the runtime:
godot --headless --editor --import --path . --quit
python tests/check_cabin.py
python tests/check_cruiser.py
python tests/check_livery.py
godot --headless --path . -- --level-audit --assist-audit --warga
godot --headless --path . -- --level-audit --assist-audit --patwal
```
For rerendering mirror/cockpit variants, source/preview_carry_steer.py and source/preview_bagger_steer.py are editable examples. They use existing original asset meshes; their output is reference-only. Regenerate valid GLB before integration, then capture actual Godot on device.
 
## Paste into Claude Code
“Continue TOT-TOT WUK-WUK v0.5.3 from the supplied Godot project and the two Blender source archives. Treat CLAUDE.md, BLENDER_PRODUCTION_HANDOVER.md, all audit logs and the provided .blend sources as authoritative. The game is already logic-tested headlessly; prioritize artist-quality 3D environment, detailed right-hand-drive interior, realistic original touring bike anatomy, hands and suspension, PBR materials, believable light/shadows and optical mirrors in Blender. Preserve generic fictional service accents, not an actual police unit. The mint lane guide is current-lane continuation, and amber shows ordinary traffic already nearby; do not predict another vehicle's path or provide blockage guidance. Export compatible GLB, optimize Godot Mobile, maintain portrait/landscape layouts and all 20 levels per mode. Perform actual Godot/mobile playtests and report measured performance, render evidence and any remaining blockers. Do not claim hyper-realistic final or APK until validated.”
