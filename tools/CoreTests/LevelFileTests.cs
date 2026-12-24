using System.IO;
using System.Text.Json;
using System.Threading;
using System.Threading.Tasks;
using Macet.Core;
using NUnit.Framework;

namespace Macet.Tests
{
    /// <summary>Checks the shipped level file, including how hard it is for simulated players.</summary>
    public sealed class LevelFileTests
    {
        static LevelCatalog Load()
        {
            string json = File.ReadAllText(Path.Combine(TestContext.CurrentContext.TestDirectory, "levels.json"));
            return new LevelCatalog(JsonSerializer.Deserialize<LevelFile>(json, new JsonSerializerOptions { IncludeFields = true }));
        }

        [Test]
        public void TwentyLevelsMoveFromFrontToBack() // CAM-01, data half
        {
            LevelCatalog catalog = Load();
            Assert.AreEqual(20, catalog.Count);
            for (int i = 2; i <= 20; i++)
                Assert.Greater(catalog.Get(i).distance, catalog.Get(i - 1).distance);
        }

        [Test]
        public void ConvoyGrowsFromOneCar()
        {
            LevelCatalog catalog = Load();
            Assert.AreEqual(0, catalog.Get(1).convoy + catalog.Get(1).escorts);
            Assert.Greater(catalog.Get(20).convoy + catalog.Get(20).escorts, 2);
            for (int id = 2; id <= 20; id++)
            {
                Assert.GreaterOrEqual(catalog.Get(id).convoy, catalog.Get(id - 1).convoy);
                Assert.GreaterOrEqual(catalog.Get(id).escorts, catalog.Get(id - 1).escorts);
            }
        }

        static double WinRate(LevelDefinition level, float timingError, float powerError, ShoeType shoe = null)
        {
            const int games = 200;
            int wins = 0;
            Parallel.For(0, games, seed =>
            {
                var round = new ThrowRound(level, shoe ?? ShoeType.All[0]);
                var bot = new Bot(level, timingError, powerError, seed);
                for (int i = 0; i < 60 * 300 && !round.Finished; i++)
                {
                    bot.Act(round, 1f / 60f);
                    round.Tick(1f / 60f);
                }
                Assert.IsTrue(round.Finished, "level " + level.id + " never ends");
                if (round.Hits >= level.requiredHits) Interlocked.Increment(ref wins);
            });
            return (double)wins / games;
        }

        [Test]
        public void EveryShoeIsWorthTaking()
        {
            LevelCatalog catalog = Load();
            foreach (int id in new[] { 5, 11, 17 })
                foreach (ShoeType shoe in ShoeType.All)
                {
                    double skilled = WinRate(catalog.Get(id), 0.12f, 0.035f, shoe);
                    TestContext.WriteLine("Level {0,2} {1}: skilled {2:P0}", id, shoe.Kind, skilled);
                    Assert.GreaterOrEqual(skilled, 0.7, shoe.Kind + " on level " + id);
                }
        }

        [Test]
        public void DifficultyRisesAndStaysFair()
        {
            LevelCatalog catalog = Load();
            double early = 0, late = 0, hardest = 1;
            for (int id = 1; id <= 20; id++)
            {
                double beginner = WinRate(catalog.Get(id), 0.30f, 0.08f);
                double skilled = WinRate(catalog.Get(id), 0.12f, 0.035f);
                TestContext.WriteLine("Level {0,2}: beginner {1:P0}, skilled {2:P0}", id, beginner, skilled);
                if (id <= 5) early += beginner / 5;
                if (id > 15) late += beginner / 5;
                hardest = System.Math.Min(hardest, skilled);
            }
            Assert.GreaterOrEqual(hardest, 0.8, "a level is unfair even for a skilled player");
            Assert.Greater(early, 0.9, "the first levels must welcome a beginner");
            Assert.IsTrue(late > 0.4 && late < 0.8, "the last levels are a challenge for a beginner, not a wall");
        }
    }
}
