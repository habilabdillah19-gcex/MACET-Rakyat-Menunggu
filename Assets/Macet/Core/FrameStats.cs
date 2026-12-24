using System;

namespace Macet.Core
{
    /// <summary>Average FPS and 95th percentile frame time over the most recent frames.</summary>
    public sealed class FrameStats
    {
        readonly float[] samples;
        readonly float[] sorted;
        int next;

        public FrameStats(int capacity = 600)
        {
            samples = new float[capacity];
            sorted = new float[capacity];
        }

        public int Count { get; private set; }

        public void Add(float seconds)
        {
            if (seconds <= 0f) return;
            samples[next] = seconds;
            next = (next + 1) % samples.Length;
            if (Count < samples.Length) Count++;
        }

        public float AverageFps
        {
            get
            {
                float sum = 0f;
                for (int i = 0; i < Count; i++) sum += samples[i];
                return sum > 0f ? Count / sum : 0f;
            }
        }

        public float P95Milliseconds
        {
            get
            {
                if (Count == 0) return 0f;
                Array.Copy(samples, sorted, Count);
                Array.Sort(sorted, 0, Count);
                return sorted[(int)Math.Ceiling(Count * 0.95) - 1] * 1000f;
            }
        }
    }
}
