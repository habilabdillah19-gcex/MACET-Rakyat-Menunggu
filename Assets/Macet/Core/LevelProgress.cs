using System;

namespace Macet.Core
{
    [Serializable]
    public sealed class GameSettings
    {
        /// <summary>0 = low, 1 = medium, 2 = high.</summary>
        public int quality = 1;
        public bool reducedMotion;
        /// <summary>Index into <see cref="ShoeType.All"/>.</summary>
        public int shoe;
    }

    /// <summary>Local save. Holds no personal data.</summary>
    [Serializable]
    public sealed class SaveData
    {
        public const int CurrentSchema = 1;

        public int schemaVersion = CurrentSchema;
        public int maxUnlockedLevel = 1;
        public int[] bestScoreByLevel = new int[0];
        public GameSettings settings = new GameSettings();
    }

    /// <summary>Unlocking and best scores, on top of a <see cref="SaveData"/>.</summary>
    public sealed class LevelProgress
    {
        readonly int levelCount;

        /// <summary>Accepts any save, including null or a damaged one, and repairs it.</summary>
        public LevelProgress(SaveData data, int levelCount)
        {
            this.levelCount = levelCount;
            bool usable = data != null && data.schemaVersion == SaveData.CurrentSchema;
            Data = usable ? data : new SaveData();
            Data.maxUnlockedLevel = Math.Max(1, Math.Min(levelCount, Data.maxUnlockedLevel));
            var best = new int[levelCount];
            if (Data.bestScoreByLevel != null)
                Array.Copy(Data.bestScoreByLevel, best, Math.Min(levelCount, Data.bestScoreByLevel.Length));
            for (int i = 0; i < best.Length; i++) best[i] = Math.Max(0, best[i]);
            Data.bestScoreByLevel = best;
            if (Data.settings == null) Data.settings = new GameSettings();
            Data.settings.shoe = Math.Max(0, Math.Min(ShoeType.All.Length - 1, Data.settings.shoe));
            Data.settings.quality = Math.Max(0, Math.Min(2, Data.settings.quality));
        }

        public SaveData Data { get; private set; }
        public int MaxUnlocked { get { return Data.maxUnlockedLevel; } }

        public bool IsUnlocked(int level) { return level >= 1 && level <= Data.maxUnlockedLevel; }
        public int BestScore(int level) { return Data.bestScoreByLevel[level - 1]; }

        /// <summary>Records a finished attempt. Returns whether it is a new best score.</summary>
        public bool Record(int level, int score, bool passed)
        {
            if (passed && level == Data.maxUnlockedLevel && level < levelCount) Data.maxUnlockedLevel = level + 1;
            if (score <= Data.bestScoreByLevel[level - 1]) return false;
            Data.bestScoreByLevel[level - 1] = score;
            return true;
        }
    }
}
