# Traffic fleet review • v0.6.6

Stacks on the Jakarta corridor. The game selects traffic_sedan, traffic_van,
traffic_truck and traffic_carry_pickup only in destination missions. Old models
remain available for historical scenes. The pickup retains the existing RUSH
cab and bed. Studio renders and the optional staged corridor use Cycles.

## Changes

- One shared mesh per axle with a local X pivot. The visual angle follows
  committed world displacement divided by the pivot height, including on
  curves and in the opposite carriageway. Zero-time placement skips rolling.
  The current traffic planner does not reverse cars. Any future respawn,
  teleport or reversing maneuver will need explicit handling.
- Seeded paint uses actor identity without consuming simulation randomness.
  Headlight and tail meshes use the existing per-actor emission system.
  The brake threshold stays strictly above 0.45 m/s² of deceleration.
- Sedan 9,420 triangles, van 9,588, truck 10,264, pickup 15,304 before
  Godot import LOD. Original pickup mirrors extend to ±1.048 m beyond
  the ±0.8375 m body half-width. They have no separate collision response.
- No changes to level tuning, OSM, passenger state, traffic decisions,
  mission rules, modes or collision dimensions.

## Reproduction from Rush/

Use Blender 4.3.2 and a fresh staging directory. Keep source/.gdignore.
Review renders before copying traffic_*.glb into assets/models and
traffic_*.blend into source. The corridor command uses staged traffic
already imported into assets/models. Do not copy the regenerated city.

    blender -b -t 7 --python-exit-code 1 -P source/fleet.py -- ../fleet
    blender -b -t 2 --python-exit-code 1 -P source/jakarta.py -- --fleet ../fleet/stage
    godot --headless --editor --import --quit
    python tests/check_fleet.py
    godot --headless -s tests/fleet_probe.gd
    godot --headless -s tests/fleet_scene.gd -- --level-audit --destination-audit --seed=17031
    python tests/run_npc_v066.py
    python tests/run_v066_regression.py
    python tests/compare_v066_matrix.py
    for k in cabin cruiser mesh osm_corridor_v063 livery jakarta; do python tests/check_$k.py; done

Use Godot 4.8 stable. Check for FLEET PASS and SCENE PASS in debug builds.
The review run limits Python's reported CPU count to four for the regression
runner. The QA archive includes run_four.py for this exact invocation.

## Limits

Studio and road images are staged Blender views. Paint, weather and light
in engine can differ. Review panel curvature, driver visibility, front wheel
steering and contact shadows in a graphical build. Android frame time,
thermal load, RAM and real portrait and landscape captures remain unverified.
