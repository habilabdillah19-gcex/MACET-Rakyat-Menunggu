# MACET: Rakyat Menunggu — 3D prototype starter v0.2.0

A 3D scene of a **fictional** Indonesian-inspired urban T-junction, shown from two different rider-view positions. The intersection and its anonymous NPCs, generic traffic vehicles, and scenery are original procedural geometry, not a reconstruction of a particular real intersection or motorcade. No personal likeness, official vehicle, or real-world location data is included. Gameplay remains an abstract satire UI rhythm/score interaction; **no throwing at any person or vehicle, real-world aiming, ballistic model, or world collision/hit system** is implemented.

## What is included
- `blender/MACET-Fictional-Intersection.blend`: editable native 3D scene, original modular building assets, street texture/materials, scooters/riders, pedestrians, trees, fictional generic vehicles, and two preview cameras.
- `blender/build_scene.py`: reproducible Blender 4.3 scene builder and FBX exporter. No online paid assets.
- `blender/render_previews.py`: render two saved camera views with Blender Cycles.
- `unity/Assets/Macet3D/Models/FictionalIntersection.fbx`: unbatched, editable full-scene FBX.
- `unity/Assets/Macet3D/Models/FictionalIntersection-Mobile.fbx`: **default mobile import candidate**, static geometry batched by coarse region/material. Blender re-import validated 265 mesh objects vs 3,724 unbatched; active traffic preserved. This is a mesh-object reduction, not measured FPS or draw calls.
- `unity/Assets/Macet3D/Scripts/MacetScenePrototype.cs`: scene camera, 1–20 scenic viewpoint levels, independent ambient traffic, portrait HUD, fixed UI-only satire token effect, score/combo, pause.
- `unity/Assets/Macet3D/Editor/MacetSceneSetup.cs`: one-click Editor scene setup menu.
- `previews/`: two actual Blender 3D renders from front and rear; not Unity screenshots or game footage.
- `docs/`: verification, optimization roadmap, and Claude Code handoff.

## Open the actual 3D scene
Open the .blend file in Blender 4.3 or a compatible version. Switch between PreviewFront and PreviewRear cameras (both are in the Outliner), or navigate the world in 3D viewport. Press F12 for rendered preview. Blender materials use procedural noise and bump for asphalt/plaster, PBR shades, daylight and shadows. Camera cockpit meshes are render-only aids in .blend; FBX excludes them and preview lights/cameras.

The geometry is an original low-poly / clay-style prototype, not a photorealistic finished game. High-detail graded textures, final heads/clothing, scooter geometry, environment props and animation rigs are follow-up art work.

## Unity setup (Windows + Android)
1. Install a supported Unity 6 LTS release with Android Build Support (including matching SDK, NDK and JDK), preferably start a new 3D Core built-in-render-pipeline project for the first smoke test. Unity installation/licensing is the developer's responsibility.
2. Copy the complete `unity/Assets/Macet3D/` folder into the new project's `Assets/` folder. Let Unity import the FBX and generate .meta files. The package is a source import kit, not an already initialized Unity project. 
3. Select FictionalIntersection-Mobile.fbx in Project window. The setup menu uses this version. Confirm imported hierarchy, materials, and the four empty markers (CameraFrontMarker, CameraRearMarker, LookFrontMarker, LookRearMarker). If importer removes the root, preserve hierarchy/verify markers. FBX geometry and base materials are exported; Blender procedural materials, texture nodes and lighting need Unity replacements/baking.
4. Choose **MACET → Create 3D Prototype Scene** in the editor menu. It creates a scene without overwriting an existing one, sets up the root, camera, daylight and HUD controller. Open the created scene, select a 9:16 portrait Game view, press Play.
5. Move level slider, confirm perspective shift, select preview, press Protes only when the virtual UI cue is active. Score/combo and pause should behave independently of scenery. Ambient car movement is fictional visual ambience only.
6. Select Android Build Profile, add the generated scene, verify Player Settings orientation Portrait and safe area on device, and set a package identifier. Produce debug APK only after editor passes. Sign release separately via correctly secured credentials.
7. If switching to URP, upgrade materials, set pipeline asset, bake static lighting, test mobile shaders and device FPS. See [Unity model import](https://docs.unity3d.com/Manual/class-FBXImporter.html), [Android Player Settings](https://docs.unity3d.com/Manual/class-PlayerSettingsAndroid.html), [Unity graphics optimization](https://docs.unity3d.com/Manual/optimizing-draw-calls-choose-method.html).

**Status:** scene created and rendered in Blender. Unity Editor and Android toolchain were not available in the working environment, so Unity compile, UI rendering and APK build have not been verified. Do not publish a successful Android build claim until actual tests pass.

## Reproduce scene and assets
From the package directory on a machine with Blender:
```sh
blender -b -t 8 --python blender/build_scene.py
blender -b -t 8 --python blender/validate_fbx.py
blender -b blender/MACET-Fictional-Intersection.blend --python blender/export_mobile_mesh.py
blender -b --python blender/validate_mobile_fbx.py
```
For a rerender:
```sh
blender -b blender/MACET-Fictional-Intersection.blend --python blender/render_previews.py
```
No OSM, Google Maps, real people, official emblems or branded vehicle models; all original procedural assets.
