using UnityEngine;

namespace Macet
{
    /// <summary>Two short motorbike beeps, calculated instead of recorded.</summary>
    static class HornSound
    {
        const int Rate = 22050;
        const float Beep = 0.16f, Gap = 0.08f;

        public static AudioClip Create()
        {
            var samples = new float[(int)(Rate * (2f * Beep + Gap))];
            for (int i = 0; i < samples.Length; i++)
            {
                float t = (float)i / Rate % (Beep + Gap);
                if (t >= Beep) continue;
                float edge = Mathf.Clamp01(Mathf.Min(t, Beep - t) / 0.008f), tone = 0f;
                for (int harmonic = 1; harmonic <= 5; harmonic += 2)
                    tone += (Mathf.Sin(2f * Mathf.PI * 415f * harmonic * t) + Mathf.Sin(2f * Mathf.PI * 523f * harmonic * t)) / harmonic;
                samples[i] = 0.18f * edge * tone;
            }
            AudioClip clip = AudioClip.Create("Horn", samples.Length, 1, Rate, false);
            clip.SetData(samples, 0);
            return clip;
        }
    }
}
