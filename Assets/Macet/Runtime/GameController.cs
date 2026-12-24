using Macet.Core;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.Profiling;
using UnityEngine.UI;

namespace Macet
{
    /// <summary>Entry point of the Game scene. Connects the pure game session to view, story and save.</summary>
    public sealed class GameController : MonoBehaviour
    {
        /// <summary>Tests point this at a temporary file so they never touch a real save.</summary>
        public static string SavePathOverride;

        public WorldSceneController world;

        SaveStore store;
        HudView hud;
        ScreensView screens;
        StoryController story;
        AudioSource horn;
        StreetSound street;
        Image curtain;
        readonly FrameStats frames = new FrameStats();

        public GameSession Session { get; private set; }
        public HudView Hud { get { return hud; } }
        public StoryController Story { get { return story; } }
        GameSettings Settings { get { return Session.Progress.Data.settings; } }

        void Awake()
        {
            var file = JsonUtility.FromJson<LevelFile>(Resources.Load<TextAsset>("Macet/levels").text);
            var catalog = new LevelCatalog(file);
            store = new SaveStore(string.IsNullOrEmpty(SavePathOverride) ? SaveStore.DefaultPath : SavePathOverride);
            Session = new GameSession(catalog, new LevelProgress(store.Load(), catalog.Count));
            PerformanceConfig.Apply(Settings.quality);
            Screen.orientation = ScreenOrientation.Portrait;
            Screen.sleepTimeout = SleepTimeout.NeverSleep;

            story = gameObject.AddComponent<StoryController>();
            story.Configure(world.gameObject, () => Session.FinishStory());
            BuildInterface();

            horn = gameObject.AddComponent<AudioSource>();
            horn.playOnAwake = false;
            if (FindFirstObjectByType<AudioListener>() == null) gameObject.AddComponent<AudioListener>();
            horn.clip = HornSound.Create();
            // Overlapping beeps: tap as fast as you like.
            Session.HornSounded += () => horn.PlayOneShot(horn.clip);
            street = gameObject.AddComponent<StreetSound>();
            street.Build();
            Session.PhaseChanged += OnPhase;
            Session.ProgressChanged += SaveNow;
            Session.ThrowResolved += result => world.ShowResult(result, Settings.reducedMotion);
        }

        void Start()
        {
            world.SetDistance(Session.Level.distance, true);
            OnPhase(Session.Phase);
        }

        void BuildInterface()
        {
            var canvasObject = new GameObject("Interface", typeof(Canvas), typeof(CanvasScaler), typeof(GraphicRaycaster));
            var canvas = canvasObject.GetComponent<Canvas>();
            canvas.renderMode = RenderMode.ScreenSpaceOverlay;
            var scaler = canvasObject.GetComponent<CanvasScaler>();
            scaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;
            scaler.referenceResolution = new Vector2(HudLayout.Width, HudLayout.Height);
            scaler.screenMatchMode = CanvasScaler.ScreenMatchMode.Expand;

            RectTransform cover = UiKit.Fill("Curtain", canvasObject.transform);
            curtain = cover.gameObject.AddComponent<Image>();
            curtain.color = Color.black;

            RectTransform safe = UiKit.Fill("SafeArea", canvasObject.transform);
            safe.gameObject.AddComponent<SafeArea>();
            // Fixed 900-wide column: on tablets the layout stays centred instead of stretching.
            RectTransform column = UiKit.Node("Column", safe);
            column.anchorMin = new Vector2(0.5f, 0f);
            column.anchorMax = new Vector2(0.5f, 1f);
            column.sizeDelta = new Vector2(HudLayout.Width, 0f);

            hud = UiKit.Fill("Hud", column).gameObject.AddComponent<HudView>();
            hud.Build(Session);
            screens = UiKit.Fill("Screens", column).gameObject.AddComponent<ScreensView>();
            screens.Build(Session, ApplySettings);

            if (EventSystem.current == null)
                new GameObject("EventSystem", typeof(EventSystem), typeof(StandaloneInputModule));
        }

        void OnPhase(GamePhase phase)
        {
            story.Show(Session.InStory);
            if (phase == GamePhase.Ready)
            {
                hud.ResetAttempt();
                world.ClearRound();
                world.SetDistance(Session.Level.distance, Settings.reducedMotion);
            }
            bool playing = !Session.InStory && (phase == GamePhase.Ready || phase == GamePhase.Playing || phase == GamePhase.Paused);
            hud.gameObject.SetActive(playing);
            if (phase == GamePhase.Paused || phase == GamePhase.Result) ReportPerformance();
            screens.Show(phase);
        }

        void Update()
        {
            if (Input.GetKeyDown(KeyCode.Escape)) GoBack();
            Step(Mathf.Min(Time.unscaledDeltaTime, 0.1f));
            if (Session.Phase == GamePhase.Playing) frames.Add(Time.unscaledDeltaTime);
        }

        /// <summary>Advances everything by dt. Pausing freezes the round, the HUD and the scenery.</summary>
        void Step(float dt)
        {
            bool stopped = Session.Phase == GamePhase.Paused;
            curtain.enabled = story.Covering;
            if (!stopped)
            {
                if (Session.Phase == GamePhase.StoryCutscene) story.Tick(dt);
                Session.Tick(dt);
                if (world.gameObject.activeInHierarchy)
                {
                    world.Tick(dt, Settings.reducedMotion);
                    if (Session.Phase == GamePhase.Playing) world.Draw(Session.Round, Session.Level, dt, Settings.reducedMotion);
                }
            }
            street.Render(Session.Phase, Session.InStory ? 0.7f : world.ConvoyNearness, dt);
            if (hud.gameObject.activeSelf) hud.Render(stopped ? 0f : dt, Settings);
        }

        /// <summary>Android back button.</summary>
        void GoBack()
        {
            switch (Session.Phase)
            {
                case GamePhase.Playing:
                case GamePhase.StoryCutscene: Session.Pause(); break;
                case GamePhase.Paused: Session.Resume(); break;
                case GamePhase.LevelSelect: Session.OpenMenu(); break;
                case GamePhase.Result: Session.OpenLevelSelect(); break;
                case GamePhase.MainMenu: Application.Quit(); break;
            }
        }

        void OnApplicationPause(bool inBackground)
        {
            if (inBackground && Session != null) Session.Pause();
        }

        void ApplySettings()
        {
            PerformanceConfig.Apply(Settings.quality);
            SaveNow();
        }

        void SaveNow() { store.Save(Session.Progress.Data); }

        void ReportPerformance()
        {
            if (!Debug.isDebugBuild || frames.Count == 0) return;
            string text = string.Format("{0:0.0} FPS rata-rata · P95 {1:0.0} ms · {2} MB",
                frames.AverageFps, frames.P95Milliseconds, Profiler.GetTotalReservedMemoryLong() / (1024 * 1024));
            screens.SetStats(text);
            Debug.Log("MACET performance: " + text);
        }
    }
}
