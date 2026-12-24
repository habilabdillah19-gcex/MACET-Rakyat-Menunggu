using System.Linq;
using Macet.Core;
using Macet.Editor;
using NUnit.Framework;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;

namespace Macet.Tests
{
    public sealed class ImportTests
    {
        static Transform[] Nodes(string model)
        {
            var asset = AssetDatabase.LoadAssetAtPath<GameObject>("Assets/Macet/Models/" + model);
            Assert.IsNotNull(asset, model + " is not imported");
            return asset.GetComponentsInChildren<Transform>(true);
        }

        [Test]
        public void CityHasMarkersAndScenery() // MAP-01
        {
            Transform[] nodes = Nodes("City.fbx");
            foreach (string name in new[] { "LaneMarker", "QueueMarker", "Ground", "Buildings", "Furniture" })
                Assert.AreEqual(1, nodes.Count(t => t.name == name), name);
            Assert.Greater(nodes.Count(t => t.name.StartsWith("Spawn_Tree_")), 80);
            Vector3 lane = nodes.First(t => t.name == "LaneMarker").position;
            Vector3 queue = nodes.First(t => t.name == "QueueMarker").position;
            Assert.AreEqual(12f, Vector3.Distance(lane, queue), 0.05f, "metres");
            Assert.AreEqual(0f, lane.y, 0.01f, "road surface, Y up");
        }

        [TestCase("Car_Target", 4), TestCase("Car_Suv", 4), TestCase("Car_Mpv", 4), TestCase("Car_Taxi", 4), TestCase("Car_Convoy", 4), TestCase("Bus", 4)]
        public void VehicleFacesForwardOnItsWheels(string model, int wheels)
        {
            Transform[] nodes = Nodes(model + ".fbx");
            Assert.AreEqual(wheels, nodes.Count(t => t.name.StartsWith("Wheel_")));
            float front = nodes.First(t => t.name == "Wheel_FL").position.z, rear = nodes.First(t => t.name == "Wheel_RL").position.z;
            Assert.Greater(front, rear + 2f, "front is +Z");
        }

        [Test]
        public void MovingPartsHaveTheirNames()
        {
            Transform[] car = Nodes("Car_Target.fbx"), cockpit = Nodes("Cockpit.fbx");
            foreach (string part in new[] { "Passenger", "WaveArm", "Umbrella" }) Assert.AreEqual(1, car.Count(t => t.name == part), part);
            foreach (string part in new[] { "ThrowArm", "Held_Sneaker", "Held_Sandal", "Held_Boot" }) Assert.AreEqual(1, cockpit.Count(t => t.name == part), part);
            Transform[] convoy = Nodes("Car_Convoy.fbx");
            for (int i = 0; i < ConvoyCar.All.Length; i++) Assert.AreEqual(1, convoy.Count(t => t.name == "Load_" + i), "Load_" + i);
        }

        [Test]
        public void ScenesBuildCompletely()
        {
            ProjectBuilder.EnsureScenes();
            EditorSceneManager.OpenScene(ProjectBuilder.GameScene);
            var world = Object.FindFirstObjectByType<WorldSceneController>();
            Assert.IsNotNull(world);
            Assert.AreEqual(3, world.decoyPrefabs.Length);
            Assert.AreEqual(ShoeType.All.Length, world.shoes.Length);
            foreach (Object part in new Object[] { world.city, world.cockpit, world.path, world.landingRing, world.impact, world.targetPrefab, world.busPrefab, world.escortPrefab, world.convoyPrefab, world.screenPrefab })
                Assert.IsTrue(part != null);
            foreach (MeshRenderer r in Object.FindObjectsByType<MeshRenderer>(FindObjectsInactive.Include, FindObjectsSortMode.None))
                foreach (Material m in r.sharedMaterials) Assert.IsTrue(m != null && m.shader.name == "Standard", r.name);
            Assert.AreEqual(1, Object.FindObjectsByType<GameController>(FindObjectsSortMode.None).Length);
        }

        [Test]
        public void EveryShoeHasAPictureAndFontsAreThere()
        {
            foreach (ShoeType shoe in ShoeType.All) Assert.IsNotNull(Resources.Load<Texture2D>("Macet/Shoes/" + shoe.Kind), shoe.Name);
            foreach (string font in new[] { "Bungee-Regular", "Archivo-Regular", "Archivo-Bold" })
                Assert.IsNotNull(Resources.Load<Font>("Macet/Fonts/" + font), font);
        }

        [Test]
        public void MapAndStreetSoundAreThere()
        {
            Assert.IsNotNull(Resources.Load<Texture2D>("Macet/Minimap"));
            foreach (string clip in new[] { "Street", "Convoy" })
                Assert.Greater(Resources.Load<AudioClip>("Macet/Audio/" + clip).length, 3f, clip);
        }

        [Test]
        public void UnityReadsTheLevelFile()
        {
            var file = JsonUtility.FromJson<LevelFile>(Resources.Load<TextAsset>("Macet/levels").text);
            Assert.AreEqual(20, new LevelCatalog(file).Count);
        }
    }
}
