using System.IO;
using System.Text.Json;
using Macet.Core;
using NUnit.Framework;

namespace Macet.Tests
{
    /// <summary>Checks the shipped level file itself.</summary>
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
            Assert.AreEqual(0f, catalog.Get(1).scenicView);
            Assert.AreEqual(1f, catalog.Get(20).scenicView);
            for (int i = 2; i <= 20; i++)
                Assert.Greater(catalog.Get(i).scenicView, catalog.Get(i - 1).scenicView);
        }

        /// <summary>A player who presses 0.35 s after the icon lights up can finish all 20 levels.</summary>
        [Test]
        public void EveryLevelCanBeFinishedInOrder()
        {
            LevelCatalog catalog = Load();
            var session = new GameSession(catalog, new LevelProgress(null, catalog.Count));
            for (int id = 1; id <= catalog.Count; id++)
            {
                if (id == 1) Assert.IsTrue(session.StartLevel(1)); else Assert.IsTrue(session.NextLevel(), "level " + id);
                session.FinishStory();
                session.Begin();
                float lit = 0f, total = 0f;
                while (session.Phase == GamePhase.Playing)
                {
                    session.Tick(1f / 30f);
                    total += 1f / 30f;
                    lit = session.CanPress ? lit + 1f / 30f : 0f;
                    if (lit >= 0.35f) session.Press();
                    Assert.Less(total, 180f, "level " + id + " takes too long");
                }
                Assert.IsTrue(session.Result.Passed, "level " + id);
                Assert.AreEqual(session.Level.totalCues, session.Result.Hits);
                TestContext.WriteLine("Level {0}: {1:0} s, {2} points", id, total, session.Result.Score);
            }
        }
    }
}
