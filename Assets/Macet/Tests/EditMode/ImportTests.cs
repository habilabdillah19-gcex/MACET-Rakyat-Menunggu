using System.Linq;
using Macet.Core;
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
        public void CityHasMarkersTrafficAndGeometry() // MAP-01
        {
            Transform[] nodes = Nodes("FictionalIntersection-Mobile.fbx");
            foreach (string marker in new[] { "CameraFrontMarker", "CameraRearMarker", "LookFrontMarker", "LookRearMarker" })
                Assert.AreEqual(1, nodes.Count(t => t.name == marker), marker);
            Assert.AreEqual(5, nodes.Count(t => t.name.StartsWith("AmbientCar_")));
            Assert.AreEqual(265, nodes.Count(t => t.GetComponent<MeshRenderer>() != null));

            Vector3 front = nodes.First(t => t.name == "CameraFrontMarker").position;
            Vector3 rear = nodes.First(t => t.name == "CameraRearMarker").position;
            Assert.AreEqual(1.7f, front.y, 0.05f, "eye height in metres, Y up");
            Assert.AreEqual(17f, Vector3.Distance(front, rear), 0.1f);
        }

        [Test]
        public void StoryModelHasItsParts()
        {
            Transform[] nodes = Nodes("StoryScene.fbx");
            foreach (string part in new[] { "StoryCamStart", "StoryCamEnd", "StoryCamLook", "GreetingArm", "GreetingForearm" })
                Assert.AreEqual(1, nodes.Count(t => t.name == part), part);
        }

        [Test]
        public void GameSceneContainsNothingFromTheStory() // STORY-02
        {
            Macet.Editor.ProjectBuilder.EnsureScenes();
            EditorSceneManager.OpenScene(Macet.Editor.ProjectBuilder.GameScene);
            Transform[] all = Object.FindObjectsByType<Transform>(FindObjectsInactive.Include, FindObjectsSortMode.None);
            Assert.IsFalse(all.Any(t => t.name.StartsWith("Story") || t.name.StartsWith("Fictional_civic") || t.name.StartsWith("Greeting")));
            Assert.AreEqual(1, Object.FindObjectsByType<GameController>(FindObjectsSortMode.None).Length);
        }

        [Test]
        public void UnityReadsTheLevelFile()
        {
            var file = JsonUtility.FromJson<LevelFile>(Resources.Load<TextAsset>("Macet/levels").text);
            Assert.AreEqual(20, new LevelCatalog(file).Count);
        }
    }
}
