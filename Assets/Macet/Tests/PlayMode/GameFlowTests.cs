using System.Collections;
using System.IO;
using System.Linq;
using Macet.Core;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;
using UnityEngine.UI;

namespace Macet.Tests
{
    /// <summary>Drives the real scenes. Also writes native 900 x 1600 screenshots to Screenshots/.</summary>
    [PrebuildSetup("Macet.Editor.TestScenes, Macet.Editor")]
    public sealed class GameFlowTests
    {
        string save;
        GameController game;

        [SetUp]
        public void UseTemporarySave()
        {
            save = Path.Combine(Application.temporaryCachePath, "macet-test-save.json");
            if (File.Exists(save)) File.Delete(save);
            GameController.SavePathOverride = save;
        }

        [TearDown]
        public void RestoreSavePath() { GameController.SavePathOverride = null; }

        IEnumerator LoadGame()
        {
            yield return SceneManager.LoadSceneAsync("Game", LoadSceneMode.Single);
            yield return null;
            game = Object.FindFirstObjectByType<GameController>();
            Assert.IsNotNull(game);
        }

        void UnlockAll()
        {
            new SaveStore(save).Save(new SaveData { maxUnlockedLevel = 20 });
        }

        static IEnumerator Until(System.Func<bool> condition, float timeout, string what)
        {
            float end = Time.realtimeSinceStartup + timeout;
            while (!condition())
            {
                if (Time.realtimeSinceStartup > end) Assert.Fail("Timed out waiting for " + what);
                yield return null;
            }
        }

        static void Tap(Button button)
        {
            ExecuteEvents.Execute(button.gameObject, new PointerEventData(EventSystem.current), ExecuteEvents.pointerClickHandler);
        }

        /// <summary>Renders world and interface into a portrait image, independent of the window size.</summary>
        static IEnumerator Shoot(string name)
        {
            Canvas canvas = GameObject.Find("Interface").GetComponent<Canvas>();
            Camera camera = Camera.main;
            var target = new RenderTexture(900, 1600, 24);
            camera.targetTexture = target;
            canvas.renderMode = RenderMode.ScreenSpaceCamera;
            canvas.worldCamera = camera;
            canvas.planeDistance = 0.1f;
            yield return null;
            yield return new WaitForEndOfFrame();
            RenderTexture.active = target;
            var image = new Texture2D(900, 1600, TextureFormat.RGB24, false);
            image.ReadPixels(new Rect(0, 0, 900, 1600), 0, 0);
            RenderTexture.active = null;
            Directory.CreateDirectory("Screenshots");
            File.WriteAllBytes("Screenshots/" + name + ".png", image.EncodeToPNG());
            camera.targetTexture = null;
            canvas.renderMode = RenderMode.ScreenSpaceOverlay;
            Object.Destroy(target);
            Object.Destroy(image);
        }

        /// <summary>Holds and releases the real button so that the shoe meets the target.</summary>
        IEnumerator ThrowAtTarget(string screenshot)
        {
            LevelDefinition level = game.Session.Level;
            float power = ThrowPhysics.PowerFor(level.distance, 1.1f);
            float lead = level.chargeSeconds * power + ThrowPhysics.TimeTo(level.distance, power);
            yield return Until(() =>
            {
                Mover target = game.Session.Round.Movers.FirstOrDefault(m => m.Kind == MoverKind.Target);
                return target != null && -target.X * target.Direction < level.speed * lead;
            }, 30f, "the target");
            var finger = new PointerEventData(EventSystem.current);
            game.Hud.ThrowButton.OnPointerDown(finger);
            yield return Until(() => game.Session.Round.Power >= power * 0.6f, 5f, "power");
            if (screenshot != null) yield return Shoot(screenshot);
            yield return Until(() => game.Session.Round.Power >= power, 5f, "power");
            game.Hud.ThrowButton.OnPointerUp(finger);
            Assert.IsTrue(game.Session.Round.Flying);
        }

        [UnityTest]
        public IEnumerator StoryIsSeparateThenAThrowHits() // STORY-01
        {
            yield return LoadGame();
            yield return Shoot("menu");
            Assert.IsTrue(game.Session.StartLevel(1));
            yield return Until(() => !game.Story.Covering, 20f, "the story scene");
            Assert.IsNotNull(game.Story.Stage);
            Assert.IsFalse(game.world.gameObject.activeInHierarchy, "gameplay world must be gone during the story");
            Assert.IsFalse(game.Hud.gameObject.activeInHierarchy, "no arcade HUD during the story");
            yield return Shoot("story");

            Assert.IsTrue(game.Session.FinishStory());
            yield return Until(() => !game.Story.Covering, 20f, "the game scene");
            Assert.IsNull(Object.FindFirstObjectByType<StoryStage>(FindObjectsInactive.Include), "story objects must be gone during play");

            game.Session.Begin();
            bool resolved = false;
            game.Session.ThrowResolved += r => resolved = true;
            yield return ThrowAtTarget("level-01");
            yield return Until(() => resolved, 5f, "the landing");
            yield return Shoot("hit");
            Assert.AreEqual(1, game.Session.Round.Hits);
            Assert.That(game.Hud.ToastTitle, Is.EqualTo("HIT!").Or.EqualTo("TEPAT!"));
        }

        [UnityTest]
        public IEnumerator PauseFreezesTheRound() // PAUSE-01
        {
            UnlockAll();
            yield return LoadGame();
            game.Session.StartLevel(2);
            Assert.IsTrue(game.Session.ChooseShoe(ShoeKind.Boot));
            yield return Shoot("ready");
            game.Session.Begin();
            yield return Until(() => game.world.VisibleVehicles > 0, 10f, "the convoy");
            Tap(game.Hud.HornButton);
            Assert.AreEqual(ThrowRound.HornsPerRound - 1, game.Session.Round.HornsLeft);
            Tap(game.Hud.PauseButton);
            Assert.AreEqual(GamePhase.Paused, game.Session.Phase);
            Mover mover = game.Session.Round.Movers[0];
            float x = mover.X;
            yield return Shoot("paused");
            yield return new WaitForSecondsRealtime(0.5f);
            Assert.AreEqual(x, mover.X);
        }

        [UnityTest]
        public IEnumerator CameraMovesBackAndHudStaysPut() // CAM-01, CAM-02
        {
            UnlockAll();
            yield return LoadGame();
            game.Session.OpenLevelSelect();
            yield return Shoot("level-select");
            game.Session.StartLevel(2);
            yield return Until(() => Mathf.Abs(game.world.CurrentDistance - game.world.TargetDistance) < 0.05f, 10f, "the front row");
            Vector3 front = game.world.view.transform.position;
            Vector3 button = game.Hud.ThrowButton.transform.position;

            game.Session.Begin();
            game.Session.Pause();
            game.Session.OpenLevelSelect();
            game.Session.StartLevel(20);
            float last = game.world.CurrentDistance;
            float end = Time.realtimeSinceStartup + 10f;
            while (game.world.CurrentDistance < game.world.TargetDistance - 0.1f)
            {
                Assert.Less(Time.realtimeSinceStartup, end, "camera did not arrive");
                yield return null;
                Assert.GreaterOrEqual(game.world.CurrentDistance, last - 0.01f);
                last = game.world.CurrentDistance;
            }
            Assert.Greater(Vector3.Distance(front, game.world.view.transform.position), 12f);
            Assert.AreEqual(button, game.Hud.ThrowButton.transform.position);
            game.Session.Begin();
            yield return ThrowAtTarget("level-20");
        }

        [UnityTest]
        public IEnumerator ProgressSurvivesARestart() // SAVE-01
        {
            yield return LoadGame();
            game.Session.StartLevel(1);
            game.Session.FinishStory();
            yield return Until(() => !game.Story.Covering, 20f, "the game scene");
            game.Session.Begin();
            while (game.Session.Phase == GamePhase.Playing)
            {
                yield return ThrowAtTarget(null);
                yield return Until(() => game.Session.Phase != GamePhase.Playing || game.Session.Round.CanCharge || game.Session.Round.ShoesLeft == 0, 10f, "the next shoe");
                if (game.Session.Phase == GamePhase.Playing && game.Session.Round.ShoesLeft == 0)
                    yield return Until(() => game.Session.Phase != GamePhase.Playing, 60f, "the result");
            }
            yield return Shoot("result");
            Assert.IsTrue(game.Session.Result.Passed);
            int best = game.Session.Result.Score;

            yield return LoadGame();
            Assert.AreEqual(2, game.Session.Progress.MaxUnlocked);
            Assert.AreEqual(best, game.Session.Progress.BestScore(1));
        }
    }
}
