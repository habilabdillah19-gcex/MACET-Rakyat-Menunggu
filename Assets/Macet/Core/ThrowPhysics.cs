using System;

namespace Macet.Core
{
    /// <summary>
    /// Shoe flight in the aiming frame: X along the street (right is positive), Y up, Z from the
    /// player towards the street. The aim line is fixed at X = 0, so the player controls power and timing.
    /// </summary>
    public static class ThrowPhysics
    {
        public const float Gravity = 9.81f;
        public const float HandHeight = 1.55f;
        public const float MinSpeed = 8f;
        public const float MaxSpeed = 25f;
        const float Elevation = 22f * (float)Math.PI / 180f;
        static readonly float Sin = (float)Math.Sin(Elevation);
        static readonly float Cos = (float)Math.Cos(Elevation);

        public static float Speed(float power) { return MinSpeed + (MaxSpeed - MinSpeed) * power; }

        /// <summary>Position after t seconds for a throw of the given power (0 to 1).</summary>
        public static void Position(float power, float t, out float y, out float z)
        {
            float v = Speed(power);
            y = HandHeight + v * Sin * t - 0.5f * Gravity * t * t;
            z = v * Cos * t;
        }

        /// <summary>Seconds until the shoe has covered this distance.</summary>
        public static float TimeTo(float distance, float power) { return distance / (Speed(power) * Cos); }

        /// <summary>Power that passes through the given height at the given distance, or -1 if out of reach.</summary>
        public static float PowerFor(float distance, float height)
        {
            float drop = HandHeight + distance * Sin / Cos - height;
            if (drop <= 0f) return -1f;
            float v = distance * (float)Math.Sqrt(Gravity / (2f * Cos * Cos * drop));
            float power = (v - MinSpeed) / (MaxSpeed - MinSpeed);
            return power < 0f || power > 1f ? -1f : power;
        }
    }
}
