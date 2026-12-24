using System;
using System.Collections.Generic;
using UnityEngine;

namespace Macet
{
    /// <summary>Animates the story scene: the official's car rolls past the queue. No input, score or HUD.</summary>
    public sealed class StoryStage : MonoBehaviour
    {
        public const float Duration = 7f;
        const float Speed = 1.6f, WheelRadius = 0.375f;

        public Camera view;
        public Transform lane, queue, car, passenger;

        readonly List<Transform> wheels = new List<Transform>();
        Vector3 forward, right;
        Quaternion passengerRest;

        public float Clock { get; private set; }

        void Awake()
        {
            forward = Vector3.ProjectOnPlane(lane.position - queue.position, Vector3.up).normalized;
            right = Vector3.Cross(Vector3.up, forward);
            car.rotation = Quaternion.LookRotation(right, Vector3.up);
            passengerRest = passenger.rotation;
            foreach (Transform t in car.GetComponentsInChildren<Transform>())
                if (t.name.StartsWith("Wheel_", StringComparison.Ordinal)) wheels.Add(t);
            Pose();
        }

        public void Tick(float dt)
        {
            Clock += dt;
            foreach (Transform wheel in wheels) wheel.Rotate(car.right, Speed * dt / WheelRadius * Mathf.Rad2Deg, Space.World);
            Pose();
        }

        void Pose()
        {
            float x = Speed * (Clock - Duration * 0.5f);
            car.position = lane.position + right * x;
            // Turns toward the queue and sways a little while waving.
            passenger.rotation = Quaternion.AngleAxis(48f + 7f * Mathf.Sin(Clock * 2.2f), Vector3.up) * passengerRest;
            Vector3 eye = lane.position - forward * 6.6f + right * (x * 0.45f + 2.2f) + Vector3.up * 2f;
            Vector3 look = car.position + Vector3.up * 1.75f;
            view.transform.SetPositionAndRotation(eye, Quaternion.LookRotation(look - eye, Vector3.up));
        }
    }
}
