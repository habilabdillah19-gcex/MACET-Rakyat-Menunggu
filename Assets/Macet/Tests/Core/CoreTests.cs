using System;
using System.Collections.Generic;
using Macet.Core;
using NUnit.Framework;

namespace Macet.Tests
{
    static class Make
    {
        public static LevelDefinition Level(int id = 1)
        {
            return new LevelDefinition
            {
                id = id, distance = 14f, speed = 5f, chargeSeconds = 1.5f,
                shoes = 4, passes = 5, requiredHits = 2, playsStory = id == 1
            };
        }

        public static GameSession Session(SaveData save = null, int levels = 3)
        {
            var file = new LevelFile { schemaVersion = LevelCatalog.SupportedSchema, levels = new LevelDefinition[levels] };
            for (int i = 0; i < levels; i++) file.levels[i] = Level(i + 1);
            return new GameSession(new LevelCatalog(file), new LevelProgress(save, levels));
        }

        /// <summary>Level 2 has no story, so this lands directly in play.</summary>
        public static GameSession Playing()
        {
            GameSession s = Session(new SaveData { maxUnlockedLevel = 2 });
            Assert.IsTrue(s.StartLevel(2));
            Assert.IsTrue(s.Begin());
            return s;
        }

        public static void Finish(GameSession s, bool win)
        {
            var player = new Bot(s.Level, 0f, 0f, 1);
            for (int i = 0; i < 60 * 200 && s.Phase == GamePhase.Playing; i++)
            {
                if (win) player.Act(s.Round, 1f / 60f);
                s.Tick(1f / 60f);
            }
        }
    }

    /// <summary>
    /// A simulated player. It aims for the car body and errs by a normally distributed amount
    /// in timing (seconds) and power, which stands in for skill.
    /// </summary>
    sealed class Bot
    {
        readonly LevelDefinition level;
        readonly Random random;
        readonly float timingError, powerError;
        float hold = -1f, until, held;

        public Bot(LevelDefinition level, float timingError, float powerError, int seed)
        {
            this.level = level;
            this.timingError = timingError;
            this.powerError = powerError;
            random = new Random(seed);
        }

        float Noise() { return (float)(Math.Sqrt(-2 * Math.Log(1 - random.NextDouble())) * Math.Cos(2 * Math.PI * random.NextDouble())); }

        readonly Dictionary<int, float> seen = new Dictionary<int, float>();

        /// <summary>
        /// Watches where the outriders are drifting and picks the part of the car they will leave open,
        /// in metres ahead of its centre.
        /// </summary>
        float ExposedEnd(ThrowRound round, Mover target, float lead, float dt)
        {
            float best = 0f, room = -1f;
            foreach (float spot in new[] { 0f, 1.4f, -1.4f })
            {
                float free = 9f;
                foreach (Mover m in round.Movers)
                {
                    if (m.Kind != MoverKind.Escort) continue;
                    float offset = (m.X - target.X) * m.Direction, before;
                    float drift = seen.TryGetValue(m.Id, out before) ? (offset - before) / dt : 0f;
                    free = Math.Min(free, Math.Abs(offset + 0.7f * drift * lead - spot) - m.HalfLength);
                }
                if (free > 0.4f && room < 0.4f || free > room && room < 0.4f) { best = spot; room = free; }
            }
            return best;
        }

        public void Act(ThrowRound round, float dt)
        {
            Aim(round, dt);
            Mover target = null;
            foreach (Mover m in round.Movers) if (m.Kind == MoverKind.Target) target = m;
            foreach (Mover m in round.Movers)
                if (m.Kind == MoverKind.Escort && target != null) seen[m.Id] = (m.X - target.X) * m.Direction;
        }

        void Aim(ThrowRound round, float dt)
        {
            if (round.Charging)
            {
                held += dt;
                if (held >= hold) round.Release();
                return;
            }
            if (!round.CanCharge) return;
            Mover target = null;
            foreach (Mover m in round.Movers) if (m.Kind == MoverKind.Target) target = m;
            if (target == null || target.X * target.Direction > 0f) { until = 0f; return; }
            float power = ThrowPhysics.PowerFor(level.distance, 1.05f);
            if (until == 0f)
            {
                hold = Math.Max(0.02f, Math.Min(0.99f, power + powerError * Noise()) * level.chargeSeconds * round.Shoe.ChargeFactor);
                until = 1f + timingError * Noise();
            }
            float arrival = -target.X * target.Direction / level.speed;
            float lead = level.chargeSeconds * round.Shoe.ChargeFactor * power + ThrowPhysics.TimeTo(level.distance, power);
            if (arrival - ExposedEnd(round, target, lead, dt) / level.speed > lead + until - 1f) return;
            until = 0f;
            held = 0f;
            round.BeginCharge();
        }
    }

    public sealed class PhysicsTests
    {
        [Test]
        public void MorePowerFliesFarther()
        {
            float near, far, z;
            ThrowPhysics.Position(0.3f, 0.5f, out near, out z);
            ThrowPhysics.Position(0.8f, 0.5f, out far, out z);
            Assert.Greater(z, 8f);
            Assert.Greater(far, near);
        }

        [Test]
        public void PowerForHitsTheRequestedPoint()
        {
            foreach (float distance in new[] { 12f, 20f, 30f })
            {
                float power = ThrowPhysics.PowerFor(distance, 1f), y, z;
                Assert.IsTrue(power > 0.05f && power < 0.95f, distance + " m needs power " + power);
                ThrowPhysics.Position(power, ThrowPhysics.TimeTo(distance, power), out y, out z);
                Assert.AreEqual(1f, y, 0.01f);
                Assert.AreEqual(distance, z, 0.01f);
            }
        }
    }

    public sealed class ThrowTests
    {
        static ThrowRound WithTargetAt(float x, LevelDefinition level)
        {
            var round = new ThrowRound(level);
            for (int i = 0; i < 20000 && !(round.Movers.Count > 0 && round.Movers[0].X >= x); i++) round.Tick(1f / 120f);
            Assert.IsTrue(round.Movers.Count > 0);
            return round;
        }

        static ThrowResult Throw(ThrowRound round, LevelDefinition level, float power)
        {
            var results = new List<ThrowResult>();
            round.Resolved += results.Add;
            Assert.IsTrue(round.BeginCharge());
            for (float t = 0f; t < power * level.chargeSeconds * round.Shoe.ChargeFactor - 0.004f; t += 1f / 120f) round.Tick(1f / 120f);
            Assert.IsTrue(round.Release());
            for (int i = 0; i < 600 && results.Count == 0; i++) round.Tick(1f / 120f);
            Assert.AreEqual(1, results.Count, "one throw gives one result");
            return results[0];
        }

        static float Lead(LevelDefinition l, float power) { return l.speed * (power * l.chargeSeconds + ThrowPhysics.TimeTo(l.distance, power)); }

        [Test]
        public void RightPowerAndTimingHitsTheCar()
        {
            LevelDefinition l = Make.Level();
            float power = ThrowPhysics.PowerFor(l.distance, 1f);
            ThrowRound round = WithTargetAt(-Lead(l, power), l);
            ThrowResult r = Throw(round, l, power);
            Assert.AreEqual(ThrowOutcome.Hit, r.Outcome);
            Assert.AreEqual(100, r.Points);
            Assert.AreEqual(100, round.Score);
            Assert.AreEqual(3, round.ShoesLeft);
        }

        [Test]
        public void ThroughTheRoofIsWorthMore()
        {
            LevelDefinition l = Make.Level();
            float power = ThrowPhysics.PowerFor(l.distance, 2.05f);
            ThrowResult r = Throw(WithTargetAt(-Lead(l, power), l), l, power);
            Assert.AreEqual(ThrowOutcome.Bullseye, r.Outcome);
            Assert.AreEqual(250, r.Points);
        }

        [Test]
        public void MissesSayWhatWentWrong()
        {
            LevelDefinition l = Make.Level();
            float good = ThrowPhysics.PowerFor(l.distance, 1f);
            Assert.AreEqual(ThrowOutcome.TooShort, Throw(WithTargetAt(-Lead(l, 0.1f), l), l, 0.1f).Outcome);
            Assert.AreEqual(ThrowOutcome.TooFar, Throw(WithTargetAt(-Lead(l, 0.8f), l), l, 0.8f).Outcome);
            Assert.AreEqual(ThrowOutcome.TooEarly, Throw(WithTargetAt(-Lead(l, good) - 5f, l), l, good).Outcome);
            Assert.AreEqual(ThrowOutcome.TooLate, Throw(WithTargetAt(-Lead(l, good) + 5f, l), l, good).Outcome);
        }

        [Test]
        public void RapidTapsThrowOneShoeAtATime()
        {
            LevelDefinition l = Make.Level();
            ThrowRound round = WithTargetAt(-10f, l);
            int thrown = 0;
            for (int i = 0; i < 20; i++)
            {
                round.BeginCharge();
                if (round.Release()) thrown++;
                round.Tick(0.01f);
            }
            Assert.AreEqual(1, thrown);
            Assert.AreEqual(l.shoes - 1, round.ShoesLeft);
        }

        [Test]
        public void MeterRisesAndFallsBack()
        {
            LevelDefinition l = Make.Level();
            var round = new ThrowRound(l);
            round.BeginCharge();
            round.Tick(l.chargeSeconds * 0.5f);
            Assert.AreEqual(0.5f, round.Power, 0.02f);
            round.Tick(l.chargeSeconds * 0.5f);
            Assert.AreEqual(1f, round.Power, 0.02f);
            round.Tick(l.chargeSeconds * 0.5f);
            Assert.AreEqual(0.5f, round.Power, 0.02f);
        }

        [Test]
        public void OpenUmbrellaProtectsTheRoof()
        {
            LevelDefinition l = Make.Level();
            l.umbrellaShare = 1f;
            float power = ThrowPhysics.PowerFor(l.distance, 2.05f);
            Assert.AreEqual(ThrowOutcome.Blocked, Throw(WithTargetAt(-Lead(l, power), l), l, power).Outcome);
        }

        [Test]
        public void BootGoesThroughTheUmbrella()
        {
            LevelDefinition l = Make.Level();
            l.umbrellaShare = 1f;
            ShoeType boot = ShoeType.All[(int)ShoeKind.Boot];
            float power = ThrowPhysics.PowerFor(l.distance, 2.05f);
            float charge = l.chargeSeconds * boot.ChargeFactor;
            var round = new ThrowRound(l, boot);
            float start = -l.speed * (power * charge + ThrowPhysics.TimeTo(l.distance, power));
            for (int i = 0; i < 20000 && !(round.Movers.Count > 0 && round.Movers[0].X >= start); i++) round.Tick(1f / 120f);
            ThrowResult result = default(ThrowResult);
            round.Resolved += r => result = r;
            round.BeginCharge();
            for (float t = 0f; t < power * charge - 0.004f; t += 1f / 120f) round.Tick(1f / 120f);
            round.Release();
            for (int i = 0; i < 600 && round.Flying; i++) round.Tick(1f / 120f);
            Assert.IsTrue(result.Success, result.Outcome.ToString());
        }

        [Test]
        public void ShoesChangeTheNumberOfThrows()
        {
            LevelDefinition l = Make.Level();
            Assert.AreEqual(l.shoes, new ThrowRound(l).ShoesLeft);
            Assert.AreEqual(l.shoes + 3, new ThrowRound(l, ShoeType.All[(int)ShoeKind.Sandal]).ShoesLeft);
            Assert.AreEqual(l.shoes - 1, new ThrowRound(l, ShoeType.All[(int)ShoeKind.Boot]).ShoesLeft);
        }

        [Test]
        public void HornNeverRunsOutButTheConvoyGetsUsedToIt()
        {
            LevelDefinition l = Make.Level();
            ThrowRound loud = WithTargetAt(-8f, l), quiet = WithTargetAt(-8f, l);
            Assert.IsTrue(loud.Horn());
            for (int i = 0; i < 50; i++) Assert.IsTrue(loud.Horn(), "it can always be heard");
            loud.Tick(1.5f);
            quiet.Tick(1.5f);
            Assert.Less(loud.Movers[0].X, quiet.Movers[0].X - 1.5f);
            loud.Tick(ThrowRound.HornSeconds);
            Assert.IsTrue(loud.Horn());
            Assert.AreEqual(0f, loud.HornTime, "no second brake right after the first");
            loud.Tick(ThrowRound.HornCalmSeconds);
            Assert.IsTrue(loud.Horn());
            Assert.Greater(loud.HornTime, 0f, "startled again after a quiet while");
        }

        /// <summary>Throws at the moment the outrider will be at the given distance from the car's centre.</summary>
        static ThrowOutcome ThrowPastOutrider(float height, bool covered)
        {
            LevelDefinition l = Make.Level();
            l.escorts = 1;
            l.passes = 40;
            float power = ThrowPhysics.PowerFor(l.distance, height), lead = Lead(l, power);
            var round = new ThrowRound(l);
            for (int tries = 0; tries < 40; tries++)
            {
                Func<MoverKind, Mover> find = kind => { foreach (Mover m in round.Movers) if (m.Kind == kind) return m; return null; };
                while (find(MoverKind.Target) == null || find(MoverKind.Target).X < -lead) round.Tick(1f / 120f);
                // Looks ahead in a second, identical round.
                var future = new ThrowRound(l);
                while (future.PassesStarted < round.PassesStarted) future.Tick(1f / 120f);
                Func<MoverKind, Mover> later = kind => { foreach (Mover m in future.Movers) if (m.Kind == kind) return m; return null; };
                // The shoe passes the rider a moment before it reaches the car.
                while (later(MoverKind.Target).X < -0.7f) future.Tick(1f / 120f);
                float gap = Math.Abs(later(MoverKind.Escort).X);
                if (covered ? gap < 0.5f : gap > 1.8f) return Throw(round, l, power).Outcome;
                while (find(MoverKind.Target) != null) round.Tick(1f / 120f);
            }
            throw new InvalidOperationException("the outrider never got there");
        }

        [Test]
        public void EscortRiderCatchesOnlyLowThrows()
        {
            Assert.AreEqual(ThrowOutcome.Guarded, ThrowPastOutrider(0.3f, true));
            Assert.AreEqual(ThrowOutcome.Hit, ThrowPastOutrider(0.3f, false));
            Assert.AreEqual(ThrowOutcome.Hit, ThrowPastOutrider(1.4f, true), "over the helmet");
        }

        [Test]
        public void OnlyTheOfficialAndHisEscortPass()
        {
            LevelDefinition l = Make.Level();
            l.convoy = 3;
            l.passes = 20;
            float power = ThrowPhysics.PowerFor(l.distance, 1f);
            var round = new ThrowRound(l);
            Mover car = null;
            while (car == null || car.X < -Lead(l, power))
            {
                round.Tick(1f / 120f);
                car = null;
                foreach (Mover m in round.Movers) if (m.Kind == MoverKind.Convoy && m.X < 0f && (car == null || m.X > car.X)) car = m;
            }
            Assert.AreEqual(4, round.Movers.Count);
            ThrowResult r = Throw(round, l, power);
            Assert.AreEqual(ThrowOutcome.EscortCar, r.Outcome);
            Assert.AreEqual(0, r.Points);
        }

        [Test]
        public void TheDrawnLineEndsWhereTheShoeEnds()
        {
            LevelDefinition l = Make.Level();
            int hits = 0, roofs = 0, misses = 0;
            foreach (ShoeType shoe in ShoeType.All)
                for (float power = 0.05f; power < 1f; power += 0.05f)
                {
                    float charge = power * l.chargeSeconds * shoe.ChargeFactor;
                    float lead = l.speed * (charge + ThrowPhysics.TimeTo(l.distance, power));
                    var round = new ThrowRound(l, shoe);
                    while (round.Movers.Count == 0 || round.Movers[0].X < -lead) round.Tick(1f / 120f);
                    ThrowResult result = default(ThrowResult);
                    round.Resolved += r => result = r;
                    round.BeginCharge();
                    for (float t = 0f; t < charge - 0.004f; t += 1f / 120f) round.Tick(1f / 120f);
                    round.Release();
                    AimPoint end = round.Aim(round.AimPower);
                    for (int i = 0; i < 900 && round.Flying; i++) round.Tick(1f / 120f);
                    string name = shoe.Kind + " at " + power;
                    Assert.AreEqual(end.Z, result.Z, 0.15f, name);
                    Assert.AreEqual(end.Y, result.Y, 0.15f, name);
                    Assert.AreEqual(end.OnTarget, result.Success, name);
                    Assert.AreEqual(end.ThroughRoof, result.Outcome == ThrowOutcome.Bullseye, name);
                    if (end.ThroughRoof) roofs++; else if (end.OnTarget) hits++; else misses++;
                }
            Assert.IsTrue(hits > 0 && roofs > 0 && misses > 0, hits + " " + roofs + " " + misses);
        }

        [Test]
        public void SomeShoesEarnMore()
        {
            LevelDefinition l = Make.Level();
            Assert.AreEqual(150, PointsWith(l, ShoeKind.Clog, 1f));
            Assert.AreEqual(500, PointsWith(l, ShoeKind.Heel, 2.05f));
            Assert.AreEqual(100, PointsWith(l, ShoeKind.Loafer, 1f));
        }

        static int PointsWith(LevelDefinition l, ShoeKind kind, float height)
        {
            var round = new ThrowRound(l, ShoeType.All[(int)kind]);
            float power = ThrowPhysics.PowerFor(l.distance, height);
            float lead = l.speed * (power * l.chargeSeconds * round.Shoe.ChargeFactor + ThrowPhysics.TimeTo(l.distance, power));
            while (round.Movers.Count == 0 || round.Movers[0].X < -lead) round.Tick(1f / 120f);
            return Throw(round, l, power).Points;
        }

        [Test]
        public void OfficialAlwaysHasAnAnswerThatFits()
        {
            foreach (string line in PressConference.AfterHit) Assert.LessOrEqual(line.Length, 44, line);
            foreach (string[] lines in new[] { PressConference.AfterPass, PressConference.AfterFail })
                foreach (string line in lines) Assert.LessOrEqual(line.Length, 90, line);
            Assert.AreNotEqual(PressConference.Hit(1, 1), PressConference.Hit(1, 2));
            Assert.IsNotEmpty(PressConference.Closing(new LevelResult { Level = 20, Score = 2350, Passed = true }));
            Assert.IsNotEmpty(PressConference.Closing(new LevelResult { Level = 20, Passed = false }));
        }

        [Test]
        public void ResultDoesNotDependOnFrameRate()
        {
            Func<float, string> play = step =>
            {
                LevelDefinition l = Make.Level(3);
                var round = new ThrowRound(l);
                round.Tick(2f);
                float held = 0f;
                round.BeginCharge();
                while (held < 0.5f) { round.Tick(step); held += step; }
                float before = round.Movers[0].X;
                return before.ToString("0.0") + " " + round.Power.ToString("0.00");
            };
            Assert.AreEqual(play(1f / 60f), play(1f / 20f));
        }
    }

    public sealed class FlowTests
    {
        [Test]
        public void PauseFreezesTrafficAndDropsTheCharge() // PAUSE-01
        {
            GameSession s = Make.Playing();
            s.Tick(2f);
            float x = s.Round.Movers[0].X;
            Assert.IsTrue(s.Press());
            Assert.IsTrue(s.Pause());
            s.Tick(30f);
            Assert.IsFalse(s.Press());
            Assert.IsFalse(s.Release(), "lifting the finger while paused must not throw");
            Assert.AreEqual(x, s.Round.Movers[0].X);
            Assert.IsTrue(s.Resume());
            Assert.IsFalse(s.Round.Charging);
            Assert.AreEqual(4, s.Round.ShoesLeft);
        }

        [Test]
        public void PausingAFlyingShoeStillScoresOnce()
        {
            GameSession s = Make.Playing();
            int results = 0;
            s.ThrowResolved += r => results++;
            s.Press();
            s.Tick(0.3f);
            s.Release();
            s.Tick(0.1f);
            s.Pause();
            s.Tick(5f);
            Assert.AreEqual(0, results);
            s.Resume();
            s.Tick(3f);
            Assert.AreEqual(1, results);
        }

        [Test]
        public void StoryCannotScoreAndCanBeSkippedOrPaused() // STORY-01
        {
            GameSession s = Make.Session();
            s.StartLevel(1);
            Assert.AreEqual(GamePhase.StoryCutscene, s.Phase);
            s.Tick(5f);
            Assert.AreEqual(0, s.Round.PassesStarted, "the arcade clock must not run during the story");
            Assert.IsFalse(s.Press());
            Assert.IsFalse(s.Begin());
            s.Pause();
            Assert.IsTrue(s.InStory);
            Assert.IsFalse(s.Retry());
            s.Resume();
            Assert.AreEqual(GamePhase.StoryCutscene, s.Phase);
            Assert.IsTrue(s.FinishStory());
            Assert.AreEqual(GamePhase.Ready, s.Phase);
        }

        [Test]
        public void PassingUnlocksTheNextLevelAndSavesTheBest() // SAVE-01
        {
            GameSession s = Make.Playing();
            int saves = 0;
            s.ProgressChanged += () => saves++;
            Make.Finish(s, true);
            Assert.AreEqual(GamePhase.Result, s.Phase);
            Assert.IsTrue(s.Result.Passed);
            Assert.IsTrue(s.Result.NewBest);
            Assert.Greater(s.Result.Score, 0);
            Assert.AreEqual(3, s.Progress.MaxUnlocked);
            Assert.AreEqual(1, saves);
            Assert.IsTrue(s.NextLevel());
            Assert.AreEqual(3, s.Level.id);
            Assert.AreEqual(0, s.Round.Score);
        }

        [Test]
        public void LettingEveryCarPassFailsTheLevel()
        {
            GameSession s = Make.Playing();
            int escaped = 0;
            s.TargetEscaped += () => escaped++;
            Make.Finish(s, false);
            Assert.AreEqual(5, escaped);
            Assert.IsFalse(s.Result.Passed);
            Assert.IsFalse(s.NextLevel());
            Assert.AreEqual(2, s.Progress.MaxUnlocked);
            Assert.IsTrue(s.Retry());
            Assert.AreEqual(4, s.Round.ShoesLeft);
        }

        [Test]
        public void ShoeIsChosenBeforeTheLevelAndRemembered()
        {
            GameSession s = Make.Session();
            Assert.IsFalse(s.ChooseShoe(ShoeKind.Sandal), "only on the start card");
            s.StartLevel(1);
            s.FinishStory();
            Assert.IsTrue(s.ChooseShoe(ShoeKind.Sandal));
            Assert.AreEqual(ShoeKind.Sandal, s.Round.Shoe.Kind);
            Assert.IsFalse(s.Horn());
            s.Begin();
            Assert.IsTrue(s.Horn());
            Assert.IsFalse(s.ChooseShoe(ShoeKind.Boot));
            s.Pause();
            s.Retry();
            Assert.AreEqual(ShoeKind.Sandal, s.Round.Shoe.Kind);
            Assert.AreEqual((int)ShoeKind.Sandal, s.Progress.Data.settings.shoe);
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
        }

        [Test]
        public void LastLevelHasNoNext()
        {
            GameSession s = Make.Session(new SaveData { maxUnlockedLevel = 3 });
            s.StartLevel(3);
            s.Begin();
            Make.Finish(s, true);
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
