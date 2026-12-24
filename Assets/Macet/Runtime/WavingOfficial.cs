using System;
using UnityEngine;

namespace Macet
{
    /// <summary>
    /// The grand parade wave of the passenger in the open roof: big sweeps of the forearm while he turns
    /// from one side of the street to the other, as if the traffic jam were a crowd of fans.
    /// </summary>
    sealed class WavingOfficial
    {
        const float SweepDegrees = 34f, SweepRate = 5.2f, TurnDegrees = 38f, TurnRate = 0.9f, CalmShare = 0.35f;

        readonly Transform car, body, arm;
        readonly Quaternion bodyRest, armRest;

        /// <summary>Call with the model in its imported pose. The arm turns at the elbow.</summary>
        public WavingOfficial(Transform car, Transform body)
        {
            this.car = car;
            this.body = body;
            foreach (Transform t in body.GetComponentsInChildren<Transform>(true)) if (t.name == "WaveArm") arm = t;
            if (arm == null) throw new InvalidOperationException("'WaveArm' is missing from " + car.name + ".");
            bodyRest = Quaternion.Inverse(car.rotation) * body.rotation;
            armRest = Quaternion.Inverse(car.rotation) * arm.rotation;
        }

        /// <param name="audience">Direction to the waiting queue, where he looks most of the time.</param>
        public void Pose(float clock, Vector3 audience, bool calm)
        {
            float size = calm ? CalmShare : 1f;
            float side = Vector3.SignedAngle(car.forward, audience, Vector3.up);
            float turn = side * 0.6f + TurnDegrees * size * Mathf.Sin(clock * TurnRate);
            Quaternion facing = Quaternion.AngleAxis(turn, Vector3.up) * car.rotation;
            body.rotation = facing * bodyRest;
            // A slow swell on top of the sweep keeps it from looking like a wiper.
            float sweep = SweepDegrees * size * (0.75f + 0.25f * Mathf.Sin(clock * 0.8f)) * Mathf.Sin(clock * SweepRate * (calm ? 0.5f : 1f));
            arm.rotation = facing * Quaternion.AngleAxis(sweep, Vector3.forward) * armRest;
        }
    }
}
