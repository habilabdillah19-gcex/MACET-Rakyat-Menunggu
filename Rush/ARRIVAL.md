# RUSH • Arrival studies

This increment is based on v0.6.6 with Damar. Both fictional destinations share a detail scene in the local coordinate frame of the original facilities. The two old floating destination captions are removed. Keep the junction sign and HUD guidance. Exterior trim is a child of the existing ambulance and follows the third-person visibility switch.

## Authoring

All added geometry is original and generated in metres. The editable source/arrival.blend contains the facility and vehicle detail groups at their respective local origins. Isolate the Ambulance objects when working on the vehicle. The generator rebuilds them from its dimensions. Save manual edits separately before regeneration.

From Rush/ with Blender 4.3.2 run the following into a fresh staging directory.

    blender -b -t 3 --python-exit-code 1 -P source/arrival.py -- ../arrival-stage

The archived hospital_destination.blend and Fictional-Ambulance-Exterior.blend supplied for authoring were placed in source/ for the reference render. If absent, the script uses the runtime GLBs for context. The reference camera, sun, sky, concrete plane, bay markings, area lights and surrounding reference objects are excluded from both exports. The simplified preview does not show the actual world, crowd, driving camera, HUD or gameplay. Inspect staged output before replacing any asset. Original OSM meshes, signal logic, crossing and parking coordinates remain unchanged.

## QA

Restore the city per README before import. Run from Rush/ in Godot 4.8.

    godot --headless --editor --import --quit
    python tests/check_arrival_detail.py
    godot --headless -s tests/arrival_finish.gd
    python tests/check_osm_corridor_v063.py
    python tests/run_npc_v066.py
    python tests/run_v066_regression.py
    python tests/compare_v066_matrix.py

The new tests check GLB bounds, material assignments and physical signs at both facilities, in dry daylight and wet night settings. Rerun visual checks on hardware for reflection, aliasing, lettering, drain flicker, foliage transitions, steering visibility, frame time and memory. The new trim and plant geometry is render-only and has no collision shapes. The planar wet material adjusts roughness and tint. No real-time planar reflection, simulated water film or new physics is claimed. Visibility distance and shadow limits reduce work but require mobile profiling.
