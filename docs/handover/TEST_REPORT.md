# Verification report

## Completed
- Native Blender 4.3.2 scene created and saved, source script reproducible.
- Cycles CPU rendered two separate portrait 720×1280 camera frames, 56 samples, no denoise (OpenImageDenoise absent).
- Full-scene FBX exported; re-import into a clean Blender scene confirmed all four camera/look markers, 5 ambient generic vehicle groups, 3,724 mesh instances. See fbx-validation.json.
- Mobile candidate exported and re-imported; static source 3,624 meshes combined in 165 coarse region/material batches. Re-import has 265 mesh objects and 275 total objects; camera marker transforms and traffic groups verified. See mobile-batch-stats.json and mobile-fbx-validation.json. This does not prove actual Android draw calls, memory, compatibility or frame rate.
- Unity C# starter and Editor setup written with a UI-only symbolic score mechanic and independent scenic camera positions.
- Blender procedural materials are not automatically transferred as Unity node shaders; final material/texture and lightmap conversion remains necessary.

## Not verified
- Unity Editor not installed here; C# compile, Scene setup menu, actual player rendering, APK build, and mobile device performance are **not tested**.
- 3D art uses original low-poly modular models and placeholder rigs, not a photo-realistic final game or real location.
- Crowd is static scenery rather than full NPC animation; source mesh objects exist for rigging later. Batched mobile map needs dynamic NPCs split into separate pooled prefabs in a later implementation.
- No audio or real-world person/vehicle hit behavior exists.

## Acceptance for next Unity stage
- Import batched FBX and validate world scale and markers.
- Create scene via editor menu; smoke test Android portrait UI and scenic level switching; no scene-object hits.
- Test score gating, cue inactivity, pause/resume and duplicate click prevention.
- Profile on real Android with 30 FPS target; record actual quality setting, P95 frame time, thermal and peak memory before saying optimized.
