using System;
using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;
using Object = UnityEngine.Object;

namespace Macet.Editor
{
    /// <summary>
    /// Builds the Game and Story scenes from the imported models. Existing scenes are kept unless
    /// the rebuild menu item is used, so manual edits are safe.
    /// </summary>
    public static class ProjectBuilder
    {
        public const string GameScene = "Assets/Macet/Scenes/Game.unity";
        public const string StoryScene = "Assets/Macet/Scenes/Story.unity";
        const string Models = "Assets/Macet/Models/";
        const string Generated = "Assets/Macet/Generated/";

        [InitializeOnLoadMethod]
        static void OnFirstOpen()
        {
            if (Application.isBatchMode || ScenesExist) return;
            EditorApplication.delayCall += () =>
            {
                if (ScenesExist || EditorApplication.isPlayingOrWillChangePlaymode) return;
                if (!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
                EnsureScenes();
                EditorSceneManager.OpenScene(GameScene);
            };
        }

        static bool ScenesExist { get { return File.Exists(GameScene) && File.Exists(StoryScene); } }

        [MenuItem("MACET/Open Game Scene")]
        static void Open()
        {
            if (!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
            EnsureScenes();
            EditorSceneManager.OpenScene(GameScene);
        }

        [MenuItem("MACET/Rebuild Scenes (discards scene edits)")]
        static void RebuildFromMenu()
        {
            if (!EditorUtility.DisplayDialog("MACET", "Rebuild both scenes from the models? Manual edits in Game.unity and Story.unity are lost.", "Rebuild", "Cancel")) return;
            BuildScenes();
            EditorSceneManager.OpenScene(GameScene);
        }

        public static void EnsureScenes()
        {
            if (ScenesExist) RegisterScenes();
            else BuildScenes();
        }

        static void BuildScenes()
        {
            Directory.CreateDirectory("Assets/Macet/Scenes");
            Directory.CreateDirectory(Generated);
            AssetDatabase.Refresh();
            BuildStory();
            BuildGame();
            RegisterScenes();
            AssetDatabase.SaveAssets();
        }

        static void RegisterScenes()
        {
            EditorBuildSettings.scenes = new[]
            {
                new EditorBuildSettingsScene(GameScene, true),
                new EditorBuildSettingsScene(StoryScene, true)
            };
        }

        static void BuildGame()
        {
            var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            var root = new GameObject("World").transform;
            Transform city = Spawn("FictionalIntersection-Mobile.fbx", root);
            foreach (MeshRenderer r in Find(city, "Mobile_Static_Batches").GetComponentsInChildren<MeshRenderer>())
                GameObjectUtility.SetStaticEditorFlags(r.gameObject, StaticEditorFlags.BatchingStatic);

            Transform front = Find(city, "CameraFrontMarker"), look = Find(city, "LookFrontMarker");
            var controller = root.gameObject.AddComponent<WorldSceneController>();
            controller.city = city;
            controller.cockpit = Spawn("Cockpit.fbx", root);
            controller.cockpit.position = front.position;
            controller.view = AddCamera(root, front.position, look.position, 96f);
            Light sun = AddSun(root, look.position - front.position);
            SetAtmosphere(sun);

            var game = new GameObject("Game").AddComponent<GameController>();
            game.world = controller;
            game.tokenArt = Load<Texture2D>(Models + "SatireToken.png");
            EditorSceneManager.SaveScene(scene, GameScene);
        }

        static void BuildStory()
        {
            var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            var root = new GameObject("StoryStage").transform;
            Transform set = Spawn("StoryScene.fbx", root);
            foreach (MeshRenderer r in Find(set, "Story_City").GetComponentsInChildren<MeshRenderer>())
                GameObjectUtility.SetStaticEditorFlags(r.gameObject, StaticEditorFlags.BatchingStatic);

            var stage = root.gameObject.AddComponent<StoryStage>();
            stage.cameraStart = Find(set, "StoryCamStart");
            stage.cameraEnd = Find(set, "StoryCamEnd");
            stage.look = Find(set, "StoryCamLook");
            stage.arm = Find(set, "GreetingArm");
            stage.forearm = Find(set, "GreetingForearm");
            stage.view = AddCamera(root, stage.cameraStart.position, stage.look.position, 82f);
            SetAtmosphere(AddSun(root, stage.look.position - stage.cameraStart.position));
            EditorSceneManager.SaveScene(scene, StoryScene);
        }

        static Transform Spawn(string model, Transform parent)
        {
            var instance = (GameObject)PrefabUtility.InstantiatePrefab(Load<GameObject>(Models + model));
            instance.transform.SetParent(parent, false);
            return instance.transform;
        }

        static T Load<T>(string path) where T : Object
        {
            var asset = AssetDatabase.LoadAssetAtPath<T>(path);
            if (asset == null) throw new InvalidOperationException("Asset not imported: " + path);
            return asset;
        }

        static Transform Find(Transform root, string label)
        {
            foreach (Transform t in root.GetComponentsInChildren<Transform>(true))
                if (t.name == label) return t;
            throw new InvalidOperationException("'" + label + "' not found in " + root.name);
        }

        static Camera AddCamera(Transform parent, Vector3 position, Vector3 look, float fieldOfView)
        {
            var camera = new GameObject("Camera") { tag = "MainCamera" }.AddComponent<Camera>();
            camera.transform.SetParent(parent);
            camera.transform.SetPositionAndRotation(position, Quaternion.LookRotation(look - position));
            camera.fieldOfView = fieldOfView;
            camera.nearClipPlane = 0.08f;
            camera.farClipPlane = 160f;
            camera.allowHDR = false;
            return camera;
        }

        /// <summary>Morning sun over the viewer's shoulder, so the facades ahead are lit.</summary>
        static Light AddSun(Transform parent, Vector3 viewDirection)
        {
            var sun = new GameObject("Sun").AddComponent<Light>();
            sun.transform.SetParent(parent);
            sun.type = LightType.Directional;
            sun.color = new Color(1f, 0.93f, 0.82f);
            sun.intensity = 1.15f;
            sun.shadows = LightShadows.Soft;
            sun.shadowStrength = 0.75f;
            float yaw = Quaternion.LookRotation(Vector3.ProjectOnPlane(viewDirection, Vector3.up)).eulerAngles.y;
            sun.transform.rotation = Quaternion.Euler(43f, yaw + 35f, 0f);
            return sun;
        }

        static void SetAtmosphere(Light sun)
        {
            RenderSettings.sun = sun;
            RenderSettings.skybox = Sky();
            RenderSettings.ambientMode = AmbientMode.Trilight;
            RenderSettings.ambientSkyColor = new Color(0.52f, 0.60f, 0.66f);
            RenderSettings.ambientEquatorColor = new Color(0.46f, 0.47f, 0.45f);
            RenderSettings.ambientGroundColor = new Color(0.24f, 0.23f, 0.21f);
            RenderSettings.fog = true;
            RenderSettings.fogMode = FogMode.Linear;
            RenderSettings.fogColor = new Color(0.72f, 0.78f, 0.80f);
            RenderSettings.fogStartDistance = 25f;
            RenderSettings.fogEndDistance = 140f;
            RenderSettings.defaultReflectionMode = DefaultReflectionMode.Custom;
            RenderSettings.customReflectionTexture = Reflection();
            RenderSettings.reflectionIntensity = 0.7f;
        }

        static Material Sky()
        {
            string path = Generated + "Sky.mat";
            var sky = AssetDatabase.LoadAssetAtPath<Material>(path);
            if (sky != null) return sky;
            sky = new Material(Shader.Find("Skybox/Procedural"));
            sky.SetFloat("_AtmosphereThickness", 0.8f);
            sky.SetFloat("_Exposure", 1.1f);
            sky.SetColor("_SkyTint", new Color(0.52f, 0.55f, 0.56f));
            sky.SetColor("_GroundColor", new Color(0.62f, 0.64f, 0.62f));
            AssetDatabase.CreateAsset(sky, path);
            return sky;
        }

        /// <summary>Small sky gradient for reflections, so glass and paint work without a light bake.</summary>
        static Cubemap Reflection()
        {
            const int size = 16;
            string path = Generated + "Reflection.cubemap";
            var cube = AssetDatabase.LoadAssetAtPath<Cubemap>(path);
            if (cube != null) return cube;
            cube = new Cubemap(size, TextureFormat.RGBA32, true);
            var top = new Color(0.45f, 0.58f, 0.70f);
            var horizon = new Color(0.78f, 0.81f, 0.80f);
            var ground = new Color(0.20f, 0.20f, 0.19f);
            foreach (CubemapFace face in new[] { CubemapFace.PositiveX, CubemapFace.NegativeX, CubemapFace.PositiveY, CubemapFace.NegativeY, CubemapFace.PositiveZ, CubemapFace.NegativeZ })
                for (int y = 0; y < size; y++)
                    for (int x = 0; x < size; x++)
                    {
                        float u = (x + 0.5f) / size * 2f - 1f, v = 1f - (y + 0.5f) / size * 2f;
                        float up = face == CubemapFace.PositiveY ? 1f : face == CubemapFace.NegativeY ? -1f : v;
                        float height = up / Mathf.Sqrt(1f + u * u + v * v);
                        cube.SetPixel(face, x, y, height > 0f ? Color.Lerp(horizon, top, height * 1.4f) : Color.Lerp(horizon, ground, -height * 5f));
                    }
            cube.Apply(true);
            AssetDatabase.CreateAsset(cube, path);
            return cube;
        }
    }
}
