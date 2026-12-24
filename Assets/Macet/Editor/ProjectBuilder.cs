using System;
using System.Collections.Generic;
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
        const string Textures = "Assets/Macet/Textures/";
        const string Generated = "Assets/Macet/Generated/";
        const string SpawnPrefix = "Spawn_";

        static readonly Dictionary<string, GameObject> prefabs = new Dictionary<string, GameObject>();
        static MaterialLibrary library;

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
            Directory.CreateDirectory(Generated + "Prefabs");
            AssetDatabase.Refresh();
            library = new MaterialLibrary(Generated + "Materials/");
            prefabs.Clear();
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
            var world = root.gameObject.AddComponent<WorldSceneController>();
            world.city = BuildCity(root);
            world.cockpit = Place("Cockpit", root);
            world.shoes = new[] { Place("Shoe_Sneaker", root), Place("Shoe_Sandal", root), Place("Shoe_Boot", root) };
            world.targetPrefab = Prefab("Car_Target");
            world.decoyPrefabs = new[] { Prefab("Car_Suv"), Prefab("Car_Mpv"), Prefab("Car_Taxi") };
            world.busPrefab = Prefab("Bus");
            world.escortPrefab = Prefab("Escort");
            world.convoyPrefab = Prefab("Car_Convoy");
            world.screenPrefab = Prefab("Escort_Screen");
            world.path = AddLine("FlightPath", root, DashMaterial(), 0.03f, 0.09f);
            world.landingRing = AddRing(root);
            world.impact = AddImpact(root);
            world.view = AddCamera(root, new Vector3(0f, 1.7f, 12f), new Vector3(0f, 1.5f, 0f), 58f);
            SetAtmosphere(AddSun(root));

            var game = new GameObject("Game").AddComponent<GameController>();
            game.world = world;
            EditorSceneManager.SaveScene(scene, GameScene);
        }

        /// <summary>Same street without queue view, cockpit or HUD: the official's car rolls past.</summary>
        static void BuildStory()
        {
            var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            var root = new GameObject("StoryStage").transform;
            Transform city = BuildCity(root);
            var stage = root.gameObject.AddComponent<StoryStage>();
            stage.lane = Find(city, "LaneMarker");
            stage.queue = Find(city, "QueueMarker");
            stage.car = Place("Car_Target", root);
            stage.passenger = Find(stage.car, "Passenger");
            Find(stage.car, "Umbrella").gameObject.SetActive(false);
            stage.view = AddCamera(root, new Vector3(0f, 2f, 6f), Vector3.up, 58f);
            SetAtmosphere(AddSun(root));
            EditorSceneManager.SaveScene(scene, StoryScene);
        }

        /// <summary>Places the city and fills its Spawn_Model_Number markers with trees, traffic and people.</summary>
        static Transform BuildCity(Transform parent)
        {
            Transform city = Place("City", parent);
            Transform axes = Find(city, "LaneMarker");
            foreach (MeshRenderer r in city.GetComponentsInChildren<MeshRenderer>())
            {
                GameObjectUtility.SetStaticEditorFlags(r.gameObject, StaticEditorFlags.BatchingStatic);
                if (r.name == "Skyline" || r.name == "Paint" || r.name == "Ground") r.shadowCastingMode = ShadowCastingMode.Off;
            }
            foreach (Transform marker in city.GetComponentsInChildren<Transform>())
            {
                if (!marker.name.StartsWith(SpawnPrefix, StringComparison.Ordinal)) continue;
                string model = marker.name.Substring(SpawnPrefix.Length);
                model = model.Substring(0, model.LastIndexOf('_'));
                Transform item = Place(model, parent);
                // Imported nodes carry Blender's axes; the unrotated lane marker tells how much of the turn that is.
                item.SetPositionAndRotation(marker.position, marker.rotation * Quaternion.Inverse(axes.rotation));
                item.localScale = Vector3.one * (marker.lossyScale.x / axes.lossyScale.x);
                foreach (Transform t in item.GetComponentsInChildren<Transform>(true))
                    if (t.name == "Umbrella") t.gameObject.SetActive(false);
            }
            return city;
        }

        /// <summary>Prefab of a model with the game's materials.</summary>
        static GameObject Prefab(string model)
        {
            string path = Generated + "Prefabs/" + model + ".prefab";
            GameObject prefab;
            if (prefabs.TryGetValue(model, out prefab)) return prefab;
            var instance = (GameObject)PrefabUtility.InstantiatePrefab(Load<GameObject>(Models + model + ".fbx"));
            library.Apply(instance);
            prefab = PrefabUtility.SaveAsPrefabAsset(instance, path);
            Object.DestroyImmediate(instance);
            prefabs.Add(model, prefab);
            return prefab;
        }

        static Transform Place(string model, Transform parent)
        {
            var instance = (GameObject)PrefabUtility.InstantiatePrefab(Prefab(model));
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
            camera.nearClipPlane = 0.1f;
            camera.farClipPlane = 800f;
            camera.allowHDR = false;
            return camera;
        }

        /// <summary>Morning sun, in line with the bright spot of the sky photo.</summary>
        static Light AddSun(Transform parent)
        {
            var sun = new GameObject("Sun").AddComponent<Light>();
            sun.transform.SetParent(parent);
            sun.type = LightType.Directional;
            sun.color = new Color(1f, 0.95f, 0.87f);
            sun.intensity = 1.35f;
            sun.shadows = LightShadows.Soft;
            sun.shadowStrength = 0.85f;
            sun.transform.rotation = Quaternion.LookRotation(new Vector3(-0.456f, -0.741f, -0.494f));
            return sun;
        }

        static void SetAtmosphere(Light sun)
        {
            RenderSettings.sun = sun;
            RenderSettings.skybox = Sky();
            // Fixed colours taken from the sky photo, so the scene needs no light bake.
            RenderSettings.ambientMode = AmbientMode.Trilight;
            RenderSettings.ambientSkyColor = new Color(0.62f, 0.69f, 0.78f);
            RenderSettings.ambientEquatorColor = new Color(0.54f, 0.56f, 0.57f);
            RenderSettings.ambientGroundColor = new Color(0.30f, 0.29f, 0.27f);
            RenderSettings.fog = true;
            RenderSettings.fogMode = FogMode.Linear;
            RenderSettings.fogColor = new Color(0.76f, 0.81f, 0.86f);
            RenderSettings.fogStartDistance = 60f;
            RenderSettings.fogEndDistance = 1100f;
            RenderSettings.defaultReflectionMode = DefaultReflectionMode.Custom;
            RenderSettings.customReflectionTexture = Load<Cubemap>(Textures + "SkyReflection.hdr");
            RenderSettings.reflectionIntensity = 0.9f;
        }

        static Material Sky()
        {
            var sky = new Material(Shader.Find("Skybox/Panoramic"));
            sky.SetTexture("_MainTex", Load<Texture2D>(Textures + "Sky.hdr"));
            sky.SetFloat("_Exposure", 1.15f);
            return Save(sky, "Sky.mat");
        }

        static Material Save(Material material, string file)
        {
            var old = AssetDatabase.LoadAssetAtPath<Material>(Generated + file);
            if (old == null)
            {
                AssetDatabase.CreateAsset(material, Generated + file);
                return material;
            }
            old.shader = material.shader;
            old.CopyPropertiesFromMaterial(material);
            return old;
        }

        static readonly Color Accent = new Color(1f, 0.76f, 0.1f);

        static Material DashMaterial()
        {
            const int width = 16;
            string path = Generated + "Dash.asset";
            var dash = AssetDatabase.LoadAssetAtPath<Texture2D>(path);
            if (dash == null)
            {
                dash = new Texture2D(width, 1, TextureFormat.RGBA32, false) { wrapMode = TextureWrapMode.Repeat };
                for (int x = 0; x < width; x++) dash.SetPixel(x, 0, new Color(1f, 1f, 1f, x < 10 ? 1f : 0f));
                dash.Apply();
                AssetDatabase.CreateAsset(dash, path);
            }
            return Save(new Material(Shader.Find("Sprites/Default")) { mainTexture = dash }, "Dash.mat");
        }

        static Material Flat() { return Save(new Material(Shader.Find("Sprites/Default")), "Flat.mat"); }

        static LineRenderer AddLine(string name, Transform parent, Material material, float startWidth, float endWidth)
        {
            var line = new GameObject(name).AddComponent<LineRenderer>();
            line.transform.SetParent(parent, false);
            line.sharedMaterial = material;
            line.startColor = line.endColor = Accent;
            line.startWidth = startWidth;
            line.endWidth = endWidth;
            line.textureMode = LineTextureMode.Tile;
            line.textureScale = new Vector2(3f, 1f);
            line.numCapVertices = 2;
            line.shadowCastingMode = ShadowCastingMode.Off;
            line.receiveShadows = false;
            return line;
        }

        /// <summary>Circle that marks the end of the visible flight path.</summary>
        static Transform AddRing(Transform parent)
        {
            const int points = 40;
            LineRenderer ring = AddLine("LandingRing", parent, Flat(), 0.06f, 0.06f);
            ring.useWorldSpace = false;
            ring.loop = true;
            ring.positionCount = points;
            for (int i = 0; i < points; i++)
            {
                float a = 2f * Mathf.PI * i / points;
                ring.SetPosition(i, new Vector3(Mathf.Cos(a), Mathf.Sin(a), 0f) * 0.42f);
            }
            return ring.transform;
        }

        /// <summary>Short comic burst where the shoe lands.</summary>
        static ParticleSystem AddImpact(Transform parent)
        {
            var burst = new GameObject("Impact").AddComponent<ParticleSystem>();
            burst.transform.SetParent(parent, false);
            var main = burst.main;
            main.playOnAwake = false;
            main.loop = false;
            main.duration = 0.5f;
            main.startLifetime = new ParticleSystem.MinMaxCurve(0.3f, 0.7f);
            main.startSpeed = new ParticleSystem.MinMaxCurve(1.5f, 4.5f);
            main.startSize = new ParticleSystem.MinMaxCurve(0.05f, 0.16f);
            main.startColor = new ParticleSystem.MinMaxGradient(Accent, new Color(0.91f, 0.21f, 0.17f));
            main.gravityModifier = 0.8f;
            main.simulationSpace = ParticleSystemSimulationSpace.World;
            main.maxParticles = 60;
            var emission = burst.emission;
            emission.rateOverTime = 0f;
            emission.SetBursts(new[] { new ParticleSystem.Burst(0f, 28) });
            var shape = burst.shape;
            shape.shapeType = ParticleSystemShapeType.Sphere;
            shape.radius = 0.12f;
            burst.GetComponent<ParticleSystemRenderer>().sharedMaterial = Flat();
            return burst;
        }
    }
}
