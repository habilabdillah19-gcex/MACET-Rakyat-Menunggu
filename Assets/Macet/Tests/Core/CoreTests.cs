using System;
using System.Collections.Generic;
using Macet.Core;
using NUnit.Framework;

namespace Macet.Tests
{
    static class Make
    {
        /// <summary>Cue waits 1 s, then is active for 1 s.</summary>
        public static LevelCatalog Catalog(int levels = 3, int cues = 3, int required = 2)
        {
            var file = new LevelFile
            {
                schemaVersion = 1,
                patterns = new[] { new CuePattern { id = "p", beats = new[] { new CueBeat { wait = 1f, active = 1f } } } },
                levels = new LevelDefinition[levels]
            };
            for (int i = 0; i < levels; i++)
                file.levels[i] = new LevelDefinition { id = i + 1, cuePatternId = "p", totalCues = cues, requiredHits = required, playsStory = i == 0 };
            return new LevelCatalog(file);
        }

        public static GameSession Session(SaveData save = null, int levels = 3)
        {
            return new GameSession(Catalog(levels), new LevelProgress(save, levels));
        }

        /// <summary>Level 2 has no story, so this lands directly in play.</summary>
        public static GameSession Playing()
        {
            GameSession s = Session(new SaveData { maxUnlockedLevel = 2 });
            Assert.IsTrue(s.StartLevel(2));
            Assert.IsTrue(s.Begin());
            return s;
        }

        public static void HitNext(GameSession s)
        {
            s.Tick(1.01f);
            Assert.IsTrue(s.Press());
            s.Tick(VirtualCue.AnimationSeconds + VirtualCue.FeedbackSeconds + 0.001f);
        }
    }

    public sealed class CueTests
    {
        [Test]
        public void PressOnInactiveIconDoesNothing() // CUE-01
        {
            GameSession s = Make.Playing();
            Assert.AreEqual(CueStatus.Waiting, s.Cue.Status);
            Assert.IsFalse(s.CanPress);
            Assert.IsFalse(s.Press());
            s.Tick(0.5f);
            Assert.AreEqual(CueStatus.Waiting, s.Cue.Status);
            Assert.AreEqual(0, s.Score.Score);
        }

        [Test]
        public void ValidPressScoresOnceWhenTheTokenLands() // CUE-02
        {
            GameSession s = Make.Playing();
            var scored = new List<int>();
            s.Scored += (points, combo) => scored.Add(points);
            s.Tick(1.1f);
            Assert.IsTrue(s.Press());
            Assert.AreEqual(CueStatus.Animating, s.Cue.Status);
            Assert.AreEqual(0, s.Score.Score, "points arrive with the token, not with the tap");
            s.Tick(VirtualCue.AnimationSeconds + 0.01f);
            Assert.AreEqual(100, s.Score.Score);
            s.Tick(VirtualCue.FeedbackSeconds);
            CollectionAssert.AreEqual(new[] { 100 }, scored);
        }

        [Test]
        public void RapidTapsStartOneAnimation() // CUE-03
        {
            GameSession s = Make.Playing();
            s.Tick(1.1f);
            int accepted = 0;
            for (int i = 0; i < 40; i++)
            {
                if (s.Press()) accepted++;
                s.Tick(0.025f);
            }
            Assert.AreEqual(1, accepted);
            Assert.AreEqual(100, s.Score.Score);
        }

        [Test]
        public void MissedCueBreaksTheCombo()
        {
            GameSession s = Make.Playing();
            Make.HitNext(s);
            Assert.AreEqual(1, s.Score.Combo);
            int missed = 0;
            s.CueMissed += () => missed++;
            s.Tick(2.01f);
            Assert.AreEqual(1, missed);
            Assert.AreEqual(0, s.Score.Combo);
            Make.HitNext(s);
            Assert.AreEqual(200, s.Score.Score);
        }

        [Test]
        public void ResultDoesNotDependOnFrameRate()
        {
            Func<float, int> cuesSeen = step =>
            {
                var cue = new VirtualCue(new CuePattern { id = "p", beats = new[] { new CueBeat { wait = 0.7f, active = 0.9f }, new CueBeat { wait = 0.5f, active = 0.6f } } }, 100);
                for (int i = 0; i < 20f / step + 0.5f; i++) cue.Tick(step);
                return cue.CueIndex;
            };
            Assert.AreEqual(cuesSeen(1f / 60f), cuesSeen(1f / 20f));
        }

        [Test]
        public void OneLongFrameDoesNotSkipTheEnd()
        {
            GameSession s = Make.Playing();
            s.Tick(100f);
            Assert.AreEqual(GamePhase.Result, s.Phase);
            Assert.AreEqual(0, s.Result.Hits);
        }
    }

    public sealed class ScoreTests
    {
        [Test]
        public void SameCueNeverScoresTwice()
        {
            var score = new ScoreService();
            Assert.AreEqual(100, score.Grant(4));
            Assert.AreEqual(0, score.Grant(4));
            Assert.AreEqual(100, score.Score);
            Assert.AreEqual(1, score.Combo);
        }

        [Test]
        public void ComboAddsBonusFromTheSecondHit()
        {
            var score = new ScoreService();
            score.Grant(0); score.Grant(1); score.Grant(2);
            Assert.AreEqual(400, score.Score);
            score.BreakCombo();
            score.Grant(3);
            Assert.AreEqual(500, score.Score);
            Assert.AreEqual(3, score.BestCombo);
        }
    }

    public sealed class FlowTests
    {
        [Test]
        public void PauseFreezesTheCueAndBlocksScoring() // PAUSE-01
        {
            GameSession s = Make.Playing();
            s.Tick(1.5f);
            float progress = s.Cue.Progress;
            Assert.IsTrue(s.Pause());
            s.Tick(30f);
            Assert.IsFalse(s.Press());
            Assert.AreEqual(progress, s.Cue.Progress);
            Assert.AreEqual(CueStatus.Active, s.Cue.Status);
            Assert.IsTrue(s.Resume());
            Assert.IsTrue(s.Press());
        }

        [Test]
        public void PauseDuringTheTokenAnimationStillScoresOnce()
        {
            GameSession s = Make.Playing();
            s.Tick(1.1f);
            s.Press();
            s.Tick(0.3f);
            s.Pause();
            s.Tick(5f);
            Assert.AreEqual(0, s.Score.Score);
            s.Resume();
            s.Tick(0.5f);
            Assert.AreEqual(100, s.Score.Score);
        }

        [Test]
        public void StoryCannotScoreAndCanBeSkippedOrPaused() // STORY-01
        {
            GameSession s = Make.Session();
            s.StartLevel(1);
            Assert.AreEqual(GamePhase.StoryCutscene, s.Phase);
            s.Tick(1.5f);
            Assert.AreEqual(CueStatus.Waiting, s.Cue.Status, "the arcade clock must not run during the story");
            Assert.IsFalse(s.Press());
            Assert.IsFalse(s.Begin());
            s.Pause();
            Assert.IsTrue(s.InStory);
            Assert.IsFalse(s.Retry());
            s.Resume();
            Assert.AreEqual(GamePhase.StoryCutscene, s.Phase);
            Assert.IsTrue(s.FinishStory());
            Assert.AreEqual(GamePhase.Ready, s.Phase);
            Assert.IsFalse(s.InStory);
            Assert.AreEqual(0, s.Score.Score);
        }

        [Test]
        public void PassingUnlocksTheNextLevelAndSavesTheBest() // SAVE-01
        {
            GameSession s = Make.Playing();
            int saves = 0;
            s.ProgressChanged += () => saves++;
            for (int i = 0; i < 3; i++) Make.HitNext(s);
            Assert.AreEqual(GamePhase.Result, s.Phase);
            Assert.IsTrue(s.Result.Passed);
            Assert.IsTrue(s.Result.NewBest);
            Assert.AreEqual(400, s.Result.Score);
            Assert.AreEqual(3, s.Progress.MaxUnlocked);
            Assert.AreEqual(1, saves);
            Assert.IsTrue(s.NextLevel());
            Assert.AreEqual(3, s.Level.id);
            Assert.AreEqual(0, s.Score.Score);
        }

        [Test]
        public void FailingDoesNotUnlockAndRetryStartsClean()
        {
            GameSession s = Make.Playing();
            Make.HitNext(s);
            s.Tick(10f);
            Assert.IsFalse(s.Result.Passed);
            Assert.IsFalse(s.Result.HasNextLevel);
            Assert.IsFalse(s.NextLevel());
            Assert.AreEqual(2, s.Progress.MaxUnlocked);
            Assert.IsTrue(s.Retry());
            Assert.AreEqual(GamePhase.Ready, s.Phase);
            Assert.AreEqual(0, s.Score.Hits);
            Assert.AreEqual(0, s.Cue.CueIndex);
        }

        [Test]
        public void RetryDoesNotReplayTheStory()
        {
            GameSession s = Make.Session();
            s.StartLevel(1);
            s.FinishStory();
            s.Begin();
            s.Pause();
            Assert.IsTrue(s.Retry());
            Assert.AreEqual(GamePhase.Ready, s.Phase);
        }

        [Test]
        public void LockedLevelsDoNotStart()
        {
            GameSession s = Make.Session();
            s.OpenLevelSelect();
            Assert.IsFalse(s.StartLevel(2));
            Assert.AreEqual(GamePhase.LevelSelect, s.Phase);
        }

        [Test]
        public void LastLevelHasNoNext()
        {
            GameSession s = Make.Session(new SaveData { maxUnlockedLevel = 3 });
            s.StartLevel(3);
            s.Begin();
            for (int i = 0; i < 3; i++) Make.HitNext(s);
            Assert.IsTrue(s.Result.Passed);
            Assert.IsFalse(s.Result.HasNextLevel);
        }
    }

    public sealed class ProgressTests
    {
        [Test]
        public void DamagedSaveIsRepaired()
        {
            var data = new SaveData { maxUnlockedLevel = 999, bestScoreByLevel = new[] { -5, 300 }, settings = null };
            var p = new LevelProgress(data, 20);
            Assert.AreEqual(20, p.MaxUnlocked);
            Assert.AreEqual(0, p.BestScore(1));
            Assert.AreEqual(300, p.BestScore(2));
            Assert.AreEqual(0, p.BestScore(20));
            Assert.IsNotNull(p.Data.settings);
            Assert.AreEqual(1, new LevelProgress(null, 20).MaxUnlocked);
            Assert.AreEqual(1, new LevelProgress(new SaveData { schemaVersion = 9, maxUnlockedLevel = 7 }, 20).MaxUnlocked);
        }

        [Test]
        public void ReplayingAnOldLevelDoesNotSkipAhead()
        {
            var p = new LevelProgress(new SaveData { maxUnlockedLevel = 5 }, 20);
            p.Record(2, 500, true);
            Assert.AreEqual(5, p.MaxUnlocked);
            Assert.IsFalse(p.Record(2, 400, true));
            Assert.AreEqual(500, p.BestScore(2));
        }
    }

    public sealed class HudLayoutTests
    {
        [Test]
        public void NothingOverlapsOrLeavesTheScreen() // UI-01
        {
            UiRect[] all = HudLayout.Persistent;
            for (int i = 0; i < all.Length; i++)
            {
                UiRect r = all[i];
                Assert.IsTrue(r.X >= 0 && r.Y >= 0 && r.X + r.W <= HudLayout.Width && r.Y + r.H <= HudLayout.Height, "element " + i + " leaves the screen");
                for (int j = i + 1; j < all.Length; j++)
                    Assert.IsFalse(r.Overlaps(all[j]), "elements " + i + " and " + j + " overlap");
            }
        }

        [Test]
        public void TouchAreasAreLargeEnoughAndSeparate()
        {
            UiRect[] targets = HudLayout.TouchTargets;
            var areas = new UiRect[targets.Length];
            for (int i = 0; i < targets.Length; i++)
            {
                UiRect r = targets[i];
                float m = HudLayout.TouchMargin(r.H);
                areas[i] = new UiRect(r.X - m, r.Y - m, r.W + 2 * m, r.H + 2 * m);
                Assert.GreaterOrEqual(Math.Min(areas[i].W, areas[i].H), HudLayout.MinTouch);
                for (int j = 0; j < i; j++) Assert.IsFalse(areas[i].Overlaps(areas[j]));
            }
        }

        [Test]
        public void TokenPathEndsInsideTheIcon()
        {
            float x, y;
            HudLayout.TracePoint(1f, out x, out y);
            UiRect icon = HudLayout.Icon;
            Assert.IsTrue(x > icon.X && x < icon.X + icon.W && y > icon.Y && y < icon.Y + icon.H);
        }
    }

    public sealed class FrameStatsTests
    {
        [Test]
        public void ReportsAverageAndP95()
        {
            var stats = new FrameStats(100);
            for (int i = 0; i < 94; i++) stats.Add(0.02f);
            for (int i = 0; i < 6; i++) stats.Add(0.05f);
            Assert.AreEqual(50f, stats.P95Milliseconds, 0.01f);
            Assert.AreEqual(100f / (94 * 0.02f + 6 * 0.05f), stats.AverageFps, 0.01f);
        }
    }
}
