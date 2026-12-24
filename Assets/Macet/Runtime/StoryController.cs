using System;
using System.Collections;
using UnityEngine;
using UnityEngine.SceneManagement;

namespace Macet
{
    /// <summary>
    /// Swaps the gameplay world for the story scene and back. The two are never visible together,
    /// so the story character and vehicle do not exist during gameplay.
    /// </summary>
    public sealed class StoryController : MonoBehaviour
    {
        public const string SceneName = "Story";

        GameObject world;
        Action finished;
        bool wanted, working;

        public StoryStage Stage { get; private set; }
        /// <summary>True while neither scene is ready to be shown.</summary>
        public bool Covering { get { return working || wanted != (Stage != null); } }

        public void Configure(GameObject gameplayWorld, Action onFinished)
        {
            world = gameplayWorld;
            finished = onFinished;
        }

        public void Show(bool story)
        {
            wanted = story;
            if (!working && Covering) StartCoroutine(Reconcile());
        }

        public void Tick(float dt)
        {
            if (Covering || Stage == null) return;
            Stage.Tick(dt);
            if (Stage.Clock >= StoryStage.Duration) finished();
        }

        IEnumerator Reconcile()
        {
            working = true;
            while (wanted != (Stage != null))
            {
                if (wanted)
                {
                    world.SetActive(false);
                    AsyncOperation load = SceneManager.LoadSceneAsync(SceneName, LoadSceneMode.Additive);
                    if (load != null) yield return load;
                    Stage = FindFirstObjectByType<StoryStage>();
                    if (Stage != null) continue;
                    Debug.LogError("Story scene could not be loaded, skipping it.");
                    wanted = false;
                    world.SetActive(true);
                    working = false;
                    finished();
                    yield break;
                }
                yield return SceneManager.UnloadSceneAsync(SceneName);
                Stage = null;
                world.SetActive(true);
            }
            working = false;
        }
    }
}
