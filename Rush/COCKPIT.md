# RUSH • Driver and rider instruments

The existing cab and cruiser GLBs define all mirror, steering and pointer pivots. Two optional authoring scenes provide the new geometry. Keep the new GLBs in the runtime build. Mesh names beginning with Grip are wheel-local. Panel meshes are authored relative to the vehicle. The bike wheel carries the original horizontal scale. The original hands are hidden and the original sleeve meshes remain active.

## Runtime behavior

- The cab now rotates around the 16-degree inclined column. Animated wrist positions inherit the steering transform. The opposite sleeve endpoints stay at fixed elbow targets in cockpit space. This is a two-point sleeve approximation with rigid gloved hands. Fingers are not independently rigged.
- The visible speed pointers cover 260 degrees, over 160 km/h for the cab and 150 km/h for the bike. The original common SpeedNeedleRig input is retained. Mesh endpoints are calibrated in dial space using the committed speed. The bike dial marks are projected onto its actual tilted face.
- The bike tachometer maps 0 to 8,000 simulated RPM across the existing 13 marks. RushFX supplies the smoothed engine RPM used for pitch. The range is a presentation choice for this fictional vehicle. It covers the existing 6,800 RPM simulated peak. Needle travel clamps at the face limits.
- No camera projection, controls, route, scoring or mirror viewport code changed. Both steering assemblies reuse the cockpit visibility layer. The overlay adds 9,548 triangles in nine cab meshes or 9,532 in ten bike meshes. Hidden legacy meshes are still resident.

## Authoring and checks

From Rush/ after city restoration, use Blender 4.3.2 with separate staging output. Both scenes use original mesh geometry. Render cameras, stationary vehicles, hospital and temporary mirror images are excluded from the GLBs. The preview shows both vehicle types at one location for comparison. The production Patwal destination is unchanged.

    blender -b -t 6 --python-exit-code 1 -P source/controls.py -- ../staging cab
    blender -b -t 6 --python-exit-code 1 -P source/controls.py -- ../staging bike
    godot --headless --editor --import --quit
    godot --headless -s tests/controls_probe.gd
    python tests/check_cabin.py
    python tests/check_cruiser.py
    python tests/run_npc_v066.py
    python tests/run_v066_regression.py
    python tests/compare_v066_matrix.py

The probe measures rendered mesh axes against tick locations, sleeve endpoints and mirror transforms over 41 steering inputs per vehicle. Check the printed CONTROLS_PROBE_OK marker and check for script errors. It does not validate pixel visibility, hand contact under every pose, actual Android performance or reflected gameplay. Inspect both orientations, HUD, mirrors and full-lock hand clearance in a graphical Godot session before release.
