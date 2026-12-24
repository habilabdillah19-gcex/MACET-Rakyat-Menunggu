using System.Collections.Generic;

namespace Macet.Core
{
    /// <summary>Scores each cue at most once. The first hit gives 100, each hit in a streak 150.</summary>
    public sealed class ScoreService
    {
        public const int BaseScore = 100;
        public const int ComboBonus = 50;

        readonly HashSet<int> granted = new HashSet<int>();

        public int Score { get; private set; }
        public int Combo { get; private set; }
        public int BestCombo { get; private set; }
        public int Hits { get { return granted.Count; } }

        /// <summary>Returns the points added, or 0 if this cue was already scored.</summary>
        public int Grant(int cueIndex)
        {
            if (!granted.Add(cueIndex)) return 0;
            Combo++;
            if (Combo > BestCombo) BestCombo = Combo;
            int points = Combo > 1 ? BaseScore + ComboBonus : BaseScore;
            Score += points;
            return points;
        }

        public void BreakCombo() { Combo = 0; }
    }
}
