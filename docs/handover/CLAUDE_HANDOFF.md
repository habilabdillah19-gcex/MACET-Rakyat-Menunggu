# Claude Code — MACET 3D scene handoff v0.2.0

Use the actual Blender scene and Unity FBX asset as a starting point. This is a small fictional, single-scene Android portrait game about waiting in traffic and satire. Do not turn the prototype into a simulator for hitting people, a motorcade, or vehicles. Keep the interaction a virtual on-screen icon with abstract animation and independent arcade scoring. Do not reproduce real official likeness, real convoy details or geographic locations.

## P0
- Initialize a dedicated Unity project, import Assets/Macet3D and use the batched Mobile FBX first, compile existing controller and editor setup, verify four marker transforms, and test 9:16 rendering.
- Keep scenery and user interface separate. The 3D camera is moved only to reveal the scene and crowd. The symbolic arcade icon must be independent of all NPCs and vehicles (no world-space aiming, projectile geometry, scene-hit physics or hit reactions).
- Match the supplied Blender preview's building layout, road, generic vehicles, crowd and natural lighting. Current FBX materials are coarse; make them mobile PBR/URP-friendly, bake asphalt/plaster maps if needed.
- Fix compile issues and test the actual entry point. Add deterministic tests for score gating, cue availability, pause and level switching. Do not claim build success unless test result is real.

## P1: art upgrade
- Refine ordinary commuter clothing, anonymous helmets and scooters, pedestrians and generic traffic. Create original non-branded models with clean topology, varied body shapes and paint.
- Add material variation, normal maps, ambient occlusion/lightmaps, plant atlases, baked road surface detail, curb and crosswalk texture, signs with fictional names.
- Use pedestrian idle/waiting and scooter idle animation loops. Avoid unnecessary complex world simulation. Visual detail is highest where the player looks.
- UI: portrait safe area; circular progress, level indicator, small buttons, contextual in-game icon feedback and visible independent screen-space token ribbon.
- Upgrade abstract arcade feeling with harmless UI effects: ring pulse, combo, particles, transitions, legible score/state; no reproduction of a realistic assault.

## P2: mobile optimization
- Combine static building modules per material, texture atlas, GPU instancing/LOD for repeated rider and pedestrian meshes, object pooling, lightmaps and shadow distance cap. The Mobile FBX is prebatched (265 mesh objects versus 3,724 in full source FBX), but it is not device-profiled; measure draw calls, triangles, memory and thermal limits on a defined Android device. Use 30 FPS as initial target, not a claim of achieved performance.
- Implement Android build profile and CI after the project and engine version/license are set. APK build results and physical device QA are separate. Keep any keys out of repositories.

## Deliverables
1. Valid Unity project metadata, scene and source code.
2. Actual Unity Game view screenshots (9:16) from first and last scenic camera position; clearly differentiate from existing offline Blender render.
3. Native debug APK, test report, FPS/memory report on actual device if available.
4. No unlicensed art, assets, or sound.
