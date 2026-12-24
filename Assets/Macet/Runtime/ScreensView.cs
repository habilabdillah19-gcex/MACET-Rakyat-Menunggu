using System;
using Macet.Core;
using UnityEngine;
using UnityEngine.UI;

namespace Macet
{
    /// <summary>Every screen other than the gameplay HUD. One is visible at a time.</summary>
    public sealed class ScreensView : MonoBehaviour
    {
        const int GridColumns = 4;

        GameSession session;
        Action settingsChanged;
        RectTransform menu, levels, story, ready, paused, result;
        Button[] levelButtons;
        Text[] levelScores;
        Text menuPlay, storyCaption, readyTitle, readyRow, readyGoal, pausedTitle, stats, qualityText, motionText;
        Text resultTitle, resultScore, resultDetail;
        Button resultNext, pausedRetry;

        public void Build(GameSession gameSession, Action onSettingsChanged)
        {
            session = gameSession;
            settingsChanged = onSettingsChanged;
            BuildMenu();
            BuildLevels();
            BuildStory();
            BuildReady();
            BuildPaused();
            BuildResult();
        }

        RectTransform Screen(string label, float scrim)
        {
            RectTransform screen = UiKit.Fill(label, transform);
            // Wider than the 900 column so tablets have no uncovered edges.
            RectTransform shade = UiKit.Fill("Scrim", screen);
            shade.offsetMin = Vector2.one * -1200f;
            shade.offsetMax = Vector2.one * 1200f;
            var image = shade.gameObject.AddComponent<Image>();
            image.color = new Color(UiKit.Ink.r, UiKit.Ink.g, UiKit.Ink.b, scrim);
            screen.gameObject.SetActive(false);
            return screen;
        }

        static Button Action(RectTransform parent, string text, float y, bool primary, Action onClick)
        {
            Button button = UiKit.Button(text, parent, text, primary ? UiKit.Mint : UiKit.Forest,
                primary ? UiKit.InkText : UiKit.OffWhite, 104, 36, onClick);
            UiKit.Center((RectTransform)button.transform, 0, y, 520, 104);
            return button;
        }

        void BuildMenu()
        {
            menu = Screen("MainMenu", 0.42f);
            UiKit.LabelAt("Name", menu, "MACET", 150, UiKit.Mint, 0, 430, 800, 180);
            UiKit.LabelAt("Tagline", menu, "Rakyat Menunggu", 52, UiKit.OffWhite, 0, 320, 800, 70);
            menuPlay = Action(menu, "Main", -60, true, () => session.StartLevel(session.Progress.MaxUnlocked)).GetComponentInChildren<Text>();
            Action(menu, "Pilih level", -190, false, () => session.OpenLevelSelect());
            UiKit.LabelAt("Note", menu, "Semua tokoh, kendaraan, dan peristiwa di game ini fiktif.", 24, UiKit.Muted, 0, -600, 780, 40, false);
            // CC BY and ODbL ask for this credit inside the game, see CREDITS.md.
            UiKit.LabelAt("Credits", menu, "Peta © kontributor OpenStreetMap (ODbL), Overture Maps\nModel sepatu © 2021 Shopify (CC BY 4.0), diubah", 20, UiKit.Muted, 0, -670, 780, 64, false);
        }

        void BuildLevels()
        {
            levels = Screen("LevelSelect", 0.78f);
            UiKit.LabelAt("Title", levels, "Pilih level", 60, UiKit.OffWhite, 0, 640, 700, 80);
            int count = session.Catalog.Count;
            levelButtons = new Button[count];
            levelScores = new Text[count];
            for (int i = 0; i < count; i++)
            {
                int id = i + 1;
                Button button = UiKit.Button("Level " + id, levels, null, UiKit.Forest, UiKit.OffWhite, 132, 48, () => session.StartLevel(id));
                float x = (i % GridColumns - (GridColumns - 1) / 2f) * 200f;
                float y = 480f - i / GridColumns * 212f;
                UiKit.Center((RectTransform)button.transform, x, y, 132, 132);
                UiKit.Label("Number", button.transform, id.ToString(), 52, UiKit.OffWhite);
                levelScores[i] = UiKit.LabelAt("Best", levels, "", 24, UiKit.Mint, x, y - 90, 190, 34);
                levelButtons[i] = button;
            }
            Action(levels, "Kembali", -640, false, () => session.OpenMenu());
        }

        void BuildStory()
        {
            // No scrim: only a caption, skip and pause over the story.
            story = UiKit.Fill("Story", transform);
            Image caption = UiKit.Capsule("Caption", story, UiKit.Ink, 84);
            UiKit.Place(caption.rectTransform, new UiRect(28, 28, 640, 84));
            storyCaption = UiKit.Label("Text", caption.transform, "Adegan cerita · tokoh fiktif", 30, UiKit.OffWhite);
            Button pause = UiKit.Button("StoryPause", story, "Jeda", UiKit.Ink, UiKit.OffWhite, 96, 26, () => session.Pause());
            UiKit.Place((RectTransform)pause.transform, new UiRect(700, 22, 172, 96));
            Button skip = UiKit.Button("StorySkip", story, "Lewati", UiKit.Mint, UiKit.InkText, 96, 34, () => session.FinishStory());
            UiKit.Place((RectTransform)skip.transform, new UiRect(610, 1420, 260, 96));
            story.gameObject.SetActive(false);
        }

        void BuildReady()
        {
            ready = Screen("Ready", 0.5f);
            readyTitle = UiKit.LabelAt("Title", ready, "", 84, UiKit.Mint, 0, 330, 800, 110);
            readyRow = UiKit.LabelAt("Row", ready, "", 38, UiKit.OffWhite, 0, 240, 800, 56);
            readyGoal = UiKit.LabelAt("Goal", ready, "", 34, UiKit.OffWhite, 0, 90, 720, 180, false);
            Action(ready, "Mulai", -120, true, () => session.Begin());
        }

        void BuildPaused()
        {
            paused = Screen("Paused", 0.72f);
            pausedTitle = UiKit.LabelAt("Title", paused, "Jeda", 84, UiKit.Mint, 0, 470, 800, 110);
            Action(paused, "Lanjut", 290, true, () => session.Resume());
            pausedRetry = Action(paused, "Ulangi level", 160, false, () => session.Retry());
            Action(paused, "Pilih level lain", 30, false, () => session.OpenLevelSelect());
            Action(paused, "Menu utama", -100, false, () => session.OpenMenu());
            qualityText = Action(paused, "Kualitas", -270, false, () =>
            {
                GameSettings s = session.Progress.Data.settings;
                s.quality = (s.quality + 1) % PerformanceConfig.Names.Length;
                settingsChanged();
                RefreshSettings();
            }).GetComponentInChildren<Text>();
            motionText = Action(paused, "Gerakan", -400, false, () =>
            {
                GameSettings s = session.Progress.Data.settings;
                s.reducedMotion = !s.reducedMotion;
                settingsChanged();
                RefreshSettings();
            }).GetComponentInChildren<Text>();
            stats = UiKit.LabelAt("Stats", paused, "", 24, UiKit.Muted, 0, -540, 800, 80, false);
        }

        void BuildResult()
        {
            result = Screen("Result", 0.72f);
            resultTitle = UiKit.LabelAt("Title", result, "", 76, UiKit.Mint, 0, 430, 820, 110);
            resultScore = UiKit.LabelAt("Score", result, "", 130, UiKit.OffWhite, 0, 270, 800, 160);
            resultDetail = UiKit.LabelAt("Detail", result, "", 34, UiKit.OffWhite, 0, 100, 780, 150, false);
            resultNext = Action(result, "Level berikutnya", -90, true, () => session.NextLevel());
            Action(result, "Ulangi", -220, false, () => session.Retry());
            Action(result, "Pilih level", -350, false, () => session.OpenLevelSelect());
        }

        void RefreshSettings()
        {
            GameSettings s = session.Progress.Data.settings;
            qualityText.text = "Kualitas: " + PerformanceConfig.Names[s.quality];
            motionText.text = "Gerakan: " + (s.reducedMotion ? "dikurangi" : "penuh");
        }

        public void SetStats(string text) { stats.text = text; }

        public void Show(GamePhase phase)
        {
            menu.gameObject.SetActive(phase == GamePhase.MainMenu);
            levels.gameObject.SetActive(phase == GamePhase.LevelSelect);
            story.gameObject.SetActive(phase == GamePhase.StoryCutscene);
            ready.gameObject.SetActive(phase == GamePhase.Ready);
            paused.gameObject.SetActive(phase == GamePhase.Paused);
            result.gameObject.SetActive(phase == GamePhase.Result);

            LevelDefinition level = session.Level;
            switch (phase)
            {
                case GamePhase.MainMenu:
                    menuPlay.text = "Main level " + session.Progress.MaxUnlocked;
                    break;
                case GamePhase.LevelSelect:
                    for (int i = 0; i < levelButtons.Length; i++)
                    {
                        bool open = session.Progress.IsUnlocked(i + 1);
                        levelButtons[i].interactable = open;
                        int best = session.Progress.BestScore(i + 1);
                        levelScores[i].text = !open ? "Terkunci" : best > 0 ? best.ToString() : "Belum main";
                        levelScores[i].color = open ? UiKit.Mint : UiKit.Muted;
                    }
                    break;
                case GamePhase.Ready:
                    readyTitle.text = "Level " + level.id;
                    readyRow.text = level.rowLabel;
                    readyGoal.text = "Kenai mobil rombongan " + level.requiredHits + " kali dengan " + level.shoes + " sepatu."
                        + (string.IsNullOrEmpty(level.newThreat) ? "" : "\n\n" + level.newThreat);
                    break;
                case GamePhase.Paused:
                    pausedTitle.text = session.InStory ? "Cerita dijeda" : "Jeda";
                    pausedRetry.interactable = !session.InStory;
                    RefreshSettings();
                    break;
                case GamePhase.Result:
                    LevelResult r = session.Result;
                    resultTitle.text = r.Passed ? "Level " + r.Level + " selesai" : "Belum cukup";
                    resultScore.text = r.Score.ToString();
                    resultDetail.text = "Kena " + r.Hits + " kali, target " + r.RequiredHits
                        + "\nKombo terbaik " + r.BestCombo + "\n"
                        + (r.NewBest ? "Skor terbaik baru!" : "Skor terbaik " + r.BestScore);
                    resultNext.gameObject.SetActive(r.HasNextLevel);
                    break;
            }
        }
    }
}
