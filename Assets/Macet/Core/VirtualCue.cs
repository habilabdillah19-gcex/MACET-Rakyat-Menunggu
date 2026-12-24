using System;

namespace Macet.Core
{
    public enum CueStatus { Waiting, Active, Animating, Feedback, Finished }

    /// <summary>
    /// The on-screen satire icon. It knows only its own timing: no world position, person or vehicle.
    /// Deterministic, advanced by <see cref="Tick"/>.
    /// </summary>
    public sealed class VirtualCue
    {
        public const float AnimationSeconds = 0.7f;
        public const float FeedbackSeconds = 0.35f;

        readonly CuePattern pattern;
        readonly int totalCues;
        float elapsed;

        public VirtualCue(CuePattern pattern, int totalCues)
        {
            if (pattern == null) throw new ArgumentNullException("pattern");
            if (totalCues < 1) throw new ArgumentOutOfRangeException("totalCues");
            this.pattern = pattern;
            this.totalCues = totalCues;
        }

        public CueStatus Status { get; private set; }
        /// <summary>Zero-based index of the current cue. Used as the scoring key.</summary>
        public int CueIndex { get; private set; }
        public int TotalCues { get { return totalCues; } }

        /// <summary>Progress through the current status, 0 to 1.</summary>
        public float Progress
        {
            get { return Status == CueStatus.Finished ? 1f : Math.Min(1f, elapsed / Duration); }
        }

        /// <summary>The token reached the icon. Argument: cue index.</summary>
        public event Action<int> Landed;
        /// <summary>The active window closed without a press. Argument: cue index.</summary>
        public event Action<int> Missed;

        CueBeat Beat { get { return pattern.beats[CueIndex % pattern.beats.Length]; } }

        float Duration
        {
            get
            {
                switch (Status)
                {
                    case CueStatus.Waiting: return Beat.wait;
                    case CueStatus.Active: return Beat.active;
                    case CueStatus.Animating: return AnimationSeconds;
                    default: return FeedbackSeconds;
                }
            }
        }

        /// <summary>Accepts a press only while the cue is active. Returns whether it was accepted.</summary>
        public bool TryPress()
        {
            if (Status != CueStatus.Active) return false;
            Enter(CueStatus.Animating);
            return true;
        }

        public void Tick(float dt)
        {
            if (dt <= 0f || Status == CueStatus.Finished) return;
            elapsed += dt;
            while (Status != CueStatus.Finished && elapsed >= Duration)
            {
                float rest = elapsed - Duration;
                Advance();
                elapsed = rest;
            }
        }

        void Advance()
        {
            int index = CueIndex;
            switch (Status)
            {
                case CueStatus.Waiting:
                    Enter(CueStatus.Active);
                    break;
                case CueStatus.Active:
                    NextCue();
                    if (Missed != null) Missed(index);
                    break;
                case CueStatus.Animating:
                    Enter(CueStatus.Feedback);
                    if (Landed != null) Landed(index);
                    break;
                case CueStatus.Feedback:
                    NextCue();
                    break;
            }
        }

        void NextCue()
        {
            if (CueIndex + 1 >= totalCues) { Enter(CueStatus.Finished); return; }
            CueIndex++;
            Enter(CueStatus.Waiting);
        }

        void Enter(CueStatus next)
        {
            Status = next;
            elapsed = 0f;
        }
    }
}
