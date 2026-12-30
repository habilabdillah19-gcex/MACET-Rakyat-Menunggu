# RUSH • Jakarta corridor

Both production modes use the new skyline and street scenery. Legacy probes still use city.glb, so keep the existing restore step. None of the old meshes or source geodata are overwritten. The new model is a separate render layer. The public road alignment is based on the existing © OpenStreetMap contributors data, ODbL 1.0, https://www.openstreetmap.org/copyright. The buildings, landscape, lamp placements and private access are fictional. This is not a surveyed city model.

## Asset and rendering

The original authoring script uses the checked-in local metric projection, a deterministic seed, vertex colours for solid surfaces and a UV-mapped repeating facade with packed colour and emissive images. The 62 towers, palms, broadleaf crowns, hedges, luminaires, rails and reflective markers are batched by section and material. The two embedded images are extracted automatically by Godot during import. The previous generic buildings and light meshes on the extension are hidden. The OSM geometry, lane markings, fork, destination, minimap, mission and traffic code are preserved.

Godot switches window and lamp emission by phase and uses wetness for glass, barrier and pavement materials. Night and dusk use up to four unshadowed local lights. Their locations come from 54 physical lanterns. Scenery uses distance limits by section and normal frustum culling. Profile shadow cost, 42 mesh batches, mirror views, wet pavement, visibility transitions, device memory and frame time on Android before release. The original and new GLBs differ in scope. Raw file size and triangle counts are not measurements of frame rate or the size of the Android build.

## Reproduction

Run in Rush/ after the repository setup. Generate to a fresh directory outside the project. The two Cycles renders use the actual road GLB and staged traffic with fixed poses. The portrait view is an elevated camera. The daylight image uses a road-height camera. Neither is a gameplay capture. Only scenery is exported after the renders.

    blender -b -t 7 --python-exit-code 1 -P source/jakarta.py -- ../jakarta-stage
    godot --headless --editor --import --quit
    python tests/check_jakarta.py
    python tests/check_osm_corridor_v063.py
    godot --headless -s tests/district_probe.gd
    godot --headless -- --level-audit --destination-audit --matrix-audit --patwal --level=20
    python tests/run_npc_v066.py
    python tests/run_v066_regression.py
    python tests/compare_v066_matrix.py

The district probe checks dry day, dusk and rainy night variants, window textures, light positions and maximum pool use. Require DISTRICT_PROBE_OK and a clean log. The geometry test checks low vertices against lateral bands on the rendered range from station -250 to the bay plus 34 m. The first version of the check extrapolated the trunk beyond the GLB and flagged a backdrop tower at 933.5 m. The corrected endpoint is 793.111942 m. Low vertex sampling is not a complete polygon collision test. The scenery carries no new physics bodies.
