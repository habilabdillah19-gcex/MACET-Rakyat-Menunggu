using System;
using System.Collections.Generic;
using UnityEngine;

namespace Macet
{
    /// <summary>
    /// Scenery only: moves the camera along the queue and lets generic traffic pass.
    /// Nothing here is read by the cue or the score.
    /// </summary>
    public sealed class WorldSceneController : MonoBehaviour
    {
        const float TrafficHalfLength = 28f;
        const float TrafficSpeed = 3.2f;
        const float CameraSmoothTime = 0.55f;

        public Transform city;
        public Camera view;
        public Transform cockpit;

        Transform front, rear, lookFront, lookRear;
        readonly List<Transform> cars = new List<Transform>();
        float velocity, clock;

        /// <summary>0 = front of the queue, 1 = back.</summary>
        public float CurrentView { get; private set; }
        public float TargetView { get; private set; }

        void Awake()
        {
            front = Require("CameraFrontMarker");
            rear = Require("CameraRearMarker");
            lookFront = Require("LookFrontMarker");
            lookRear = Require("LookRearMarker");
            foreach (Transform t in city.GetComponentsInChildren<Transform>(true))
                if (t.name.StartsWith("AmbientCar_", StringComparison.Ordinal)) cars.Add(t);
            Place(0f);
        }

        public void SetView(float normalized, bool instant)
        {
            TargetView = Mathf.Clamp01(normalized);
            if (!instant) return;
            velocity = 0f;
            Place(TargetView);
        }

        public void Tick(float dt, bool reducedMotion)
        {
            clock += dt;
            // The models' front is -X after the FBX axis conversion.
            Vector3 along = -city.right;
            foreach (Transform car in cars)
            {
                float x = Vector3.Dot(car.position - city.position, along);
                float next = x + TrafficSpeed * dt;
                if (next > TrafficHalfLength) next -= 2f * TrafficHalfLength;
                car.position += along * (next - x);
            }
            if (reducedMotion) velocity = 0f;
            Place(reducedMotion ? TargetView : Mathf.SmoothDamp(CurrentView, TargetView, ref velocity, CameraSmoothTime, 1.2f, dt));
            if (cockpit != null && !reducedMotion)
                cockpit.position += Vector3.up * (Mathf.Sin(clock * 38f) * 0.0012f);
        }

        void Place(float t)
        {
            CurrentView = Mathf.Clamp01(t);
            Vector3 position = Vector3.Lerp(front.position, rear.position, CurrentView);
            Vector3 look = Vector3.Lerp(lookFront.position, lookRear.position, CurrentView);
            view.transform.SetPositionAndRotation(position, Quaternion.LookRotation(look - position, Vector3.up));
            if (cockpit != null) cockpit.position = position;
        }

        Transform Require(string label)
        {
            foreach (Transform t in city.GetComponentsInChildren<Transform>(true))
                if (t.name == label) return t;
            throw new InvalidOperationException("Marker '" + label + "' is missing from the imported city model.");
        }
    }
}
