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
        Text resultTitle, resultScore, resultDetail, resultPress;
        Button resultNext, pausedRetry;
        Image[] shoeCards;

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

        const int ShoesPerRow = 3;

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
            Button button = UiKit.Button(text, parent, text, primary ? UiKit.Chili : UiKit.Cream,
                primary ? UiKit.Cream : UiKit.Ink, 104, 36, onClick);
            UiKit.Center((RectTransform)button.transform, 0, y, 520, 104);
            return button;
        }

        void BuildMenu()
        {
            menu = Screen("MainMenu", 0.42f);
            UiKit.Display(UiKit.LabelAt("Name", menu, "NIMPUK-\nNIMPUK", 130, UiKit.Marigold, 0, 420, 840, 330));
            UiKit.LabelAt("Tagline", menu, "Game satire jalanan", 44, UiKit.Cream, 0, 220, 800, 60);
            menuPlay = Action(menu, "Main", -60, true, () => session.StartLevel(session.Progress.MaxUnlocked)).GetComponentInChildren<Text>();
            Action(menu, "Pilih level", -190, false, () => session.OpenLevelSelect());
            UiKit.LabelAt("Note", menu, "Semua tokoh, kendaraan, dan peristiwa di game ini fiktif.", 24, UiKit.MutedOnDark, 0, -600, 780, 40, false);
            // CC BY and ODbL ask for this credit inside the game, see CREDITS.md.
            UiKit.LabelAt("Credits", menu, "Peta © kontributor OpenStreetMap (ODbL), Overture Maps\nModel sepatu © 2021 Shopify (CC BY 4.0), diubah", 20, UiKit.MutedOnDark, 0, -670, 780, 64, false);
        }

        void BuildLevels()
        {
            levels = Screen("LevelSelect", 0.78f);
            UiKit.Display(UiKit.LabelAt("Title", levels, "Pilih level", 60, UiKit.Marigold, 0, 640, 700, 80));
            int count = session.Catalog.Count;
            levelButtons = new Button[count];
            levelScores = new Text[count];
            for (int i = 0; i < count; i++)
            {
                int id = i + 1;
                Button button = UiKit.Button("Level " + id, levels, null, UiKit.Cream, UiKit.Ink, 132, 48, () => session.StartLevel(id));
                float x = (i % GridColumns - (GridColumns - 1) / 2f) * 200f;
                float y = 480f - i / GridColumns * 212f;
                UiKit.Center((RectTransform)button.transform, x, y, 132, 132);
                UiKit.Display(UiKit.Label("Number", button.transform, id.ToString(), 48, UiKit.Ink));
                levelScores[i] = UiKit.LabelAt("Best", levels, "", 24, UiKit.Marigold, x, y - 90, 190, 34);
                levelButtons[i] = button;
            }
            Action(levels, "Kembali", -640, false, () => session.OpenMenu());
        }

        void BuildStory()
        {
            // No scrim: only a caption, skip and pause over the story.
            story = UiKit.Fill("Story", transform);
            Image caption = UiKit.Capsule("Caption", story, UiKit.Panel, 84);
            UiKit.Place(caption.rectTransform, new UiRect(28, 28, 640, 84));
            storyCaption = UiKit.Label("Text", caption.transform, "Adegan cerita · tokoh fiktif", 30, UiKit.Ink);
            Button pause = UiKit.Button("StoryPause", story, "Jeda", UiKit.Panel, UiKit.Ink, 96, 26, () => session.Pause());
            UiKit.Place((RectTransform)pause.transform, new UiRect(700, 22, 172, 96));
            Button skip = UiKit.Button("StorySkip", story, "Lewati", UiKit.Chili, UiKit.Cream, 96, 34, () => session.FinishStory());
            UiKit.Place((RectTransform)skip.transform, new UiRect(610, 1420, 260, 96));
            story.gameObject.SetActive(false);
        }

        void BuildReady()
        {
            ready = Screen("Ready", 0.6f);
            readyTitle = UiKit.Display(UiKit.LabelAt("Title", ready, "", 84, UiKit.Marigold, 0, 640, 800, 110));
            readyRow = UiKit.LabelAt("Row", ready, "", 38, UiKit.Cream, 0, 560, 800, 56);
            readyGoal = UiKit.LabelAt("Goal", ready, "", 34, UiKit.Cream, 0, 440, 720, 170, false);
            UiKit.LabelAt("ShoeTitle", ready, "Pilih sepatu", 34, UiKit.Cream, 0, 318, 700, 48);
            int count = ShoeType.All.Length;
            shoeCards = new Image[count];
            for (int i = 0; i < count; i++)
            {
                ShoeType shoe = ShoeType.All[i];
                Button card = UiKit.Button("Shoe " + shoe.Kind, ready, null, UiKit.Cream, UiKit.Ink, 72, 30, () => { session.ChooseShoe(shoe.Kind); ShowShoe(); });
                UiKit.Center((RectTransform)card.transform, (i % ShoesPerRow - 1) * 276f, 130 - i / ShoesPerRow * 326f, 260, 310);
                var picture = UiKit.Node("Picture", card.transform).gameObject.AddComponent<RawImage>();
                picture.texture = Resources.Load<Texture2D>("Macet/Shoes/" + shoe.Kind);
                picture.raycastTarget = false;
                UiKit.Center(picture.rectTransform, 0, 58, 170, 170);
                UiKit.LabelAt("Name", card.transform, shoe.Name, 28, UiKit.Ink, 0, -52, 236, 38);
                UiKit.LabelAt("Note", card.transform, shoe.Note, 22, UiKit.Ink, 0, -104, 226, 62, false);
                shoeCards[i] = card.GetComponent<Image>();
            }
            Action(ready, "Mulai", -460, true, () => session.Begin());
        }

        void ShowShoe()
        {
            for (int i = 0; i < shoeCards.Length; i++)
                shoeCards[i].color = ShoeType.All[i] == session.Shoe ? UiKit.Marigold : UiKit.Cream;
            LevelDefinition level = session.Level;
            readyGoal.text = "Kenai mobil rombongan " + level.requiredHits + " kali.\nJatah " + session.Round.ShoesLeft + " lemparan."
                + (string.IsNullOrEmpty(level.newThreat) ? "" : "\n" + level.newThreat);
        }

        void BuildPaused()
        {
            paused = Screen("Paused", 0.72f);
            pausedTitle = UiKit.Display(UiKit.LabelAt("Title", paused, "Jeda", 84, UiKit.Marigold, 0, 470, 800, 110));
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
            stats = UiKit.LabelAt("Stats", paused, "", 24, UiKit.MutedOnDark, 0, -540, 800, 80, false);
        }

        void BuildResult()
        {
            result = Screen("Result", 0.72f);
            resultTitle = UiKit.Display(UiKit.LabelAt("Title", result, "", 76, UiKit.Marigold, 0, 620, 820, 110));
            resultScore = UiKit.Display(UiKit.LabelAt("Score", result, "", 130, UiKit.Cream, 0, 470, 800, 160));
            resultDetail = UiKit.LabelAt("Detail", result, "", 34, UiKit.Cream, 0, 315, 780, 150, false);
            Image press = UiKit.Capsule("Press", result, UiKit.Cream, 72);
            UiKit.Center(press.rectTransform, 0, 90, 760, 210);
            Image tag = UiKit.Capsule("Tag", press.transform, UiKit.Chili, 52);
            UiKit.Center(tag.rectTransform, 0, 105, 400, 52);
            UiKit.Label("Text", tag.transform, "Jumpa pers pejabat", 28, UiKit.Cream);
            resultPress = UiKit.LabelAt("Quote", press.transform, "", 34, UiKit.Ink, 0, -12, 680, 150);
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
                        levelScores[i].color = open ? UiKit.Marigold : UiKit.MutedOnDark;
                    }
                    break;
                case GamePhase.Ready:
                    readyTitle.text = "Level " + level.id;
                    readyRow.text = level.rowLabel;
                    ShowShoe();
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
                    resultPress.text = "“" + PressConference.Closing(r) + "”";
                    resultNext.gameObject.SetActive(r.HasNextLevel);
                    break;
            }
        }
    }
}
