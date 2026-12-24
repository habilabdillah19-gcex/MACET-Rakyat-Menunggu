using System;
using System.Collections.Generic;
using Macet.Core;
using UnityEngine;

namespace Macet
{
    /// <summary>
    /// Shows a <see cref="ThrowRound"/> in the 3D street: vehicles, shoe, flight path and impact.
    /// The round decides everything; this class only draws it.
    /// </summary>
    public sealed class WorldSceneController : MonoBehaviour
    {
        const float CameraSmoothTime = 0.55f;
        const float EyeHeight = 1.7f;
        const int PathPoints = 40;
        /// <summary>The throw is drawn from the right hand and meets the aim line at the lane.</summary>
        const float HandOffset = 0.26f;
        const float UmbrellaLean = 50f;
        const float NearDistance = 12f, FarDistance = 30f;
        const float NearFieldOfView = 58f, FarFieldOfView = 44f;

        public Transform city;
        public Camera view;
        public Transform cockpit;
        public Transform shoe;
        public LineRenderer path;
        public Transform landingRing;
        public ParticleSystem impact;
        public GameObject targetPrefab;
        public GameObject[] decoyPrefabs;
        public GameObject busPrefab;

        sealed class Vehicle
        {
            public GameObject Object;
            public Transform Passenger, Umbrella;
            public Vector3 PassengerRest;
            public Quaternion UmbrellaRest;
            public readonly List<Transform> Wheels = new List<Transform>();
            public float LastX;
            public string Pool;
        }

        readonly Dictionary<int, Vehicle> active = new Dictionary<int, Vehicle>();
        readonly List<Vehicle> idle = new List<Vehicle>();
        readonly List<int> gone = new List<int>();
        readonly Vector3[] points = new Vector3[PathPoints];
        Vector3 lane, forward, right, armRest, shoeRest;
        Transform throwArm, heldShoe;
        float velocity, clock, shake;

        /// <summary>Metres between the camera and the target's lane.</summary>
        public float CurrentDistance { get; private set; }
        public float TargetDistance { get; private set; }
        public int VisibleVehicles { get { return active.Count; } }

        void Awake()
        {
            Transform laneMarker = Require(city, "LaneMarker"), queueMarker = Require(city, "QueueMarker");
            lane = laneMarker.position;
            forward = Vector3.ProjectOnPlane(lane - queueMarker.position, Vector3.up).normalized;
            right = Vector3.Cross(Vector3.up, forward);
            throwArm = Require(cockpit, "ThrowArm");
            heldShoe = Require(cockpit, "HeldShoe");
            armRest = throwArm.localPosition;
            shoeRest = heldShoe.localPosition;
            path.positionCount = 0;
            Place(NearDistance);
        }

        /// <summary>Converts the round's aiming frame to a world position.</summary>
        Vector3 ToWorld(float x, float y, float z)
        {
            return lane + right * x + Vector3.up * y + forward * (z - CurrentDistance);
        }

        public void SetDistance(float metres, bool instant)
        {
            TargetDistance = metres;
            if (!instant) return;
            velocity = 0f;
            Place(metres);
        }

        /// <summary>Removes all vehicles, for a new attempt.</summary>
        public void ClearRound()
        {
            foreach (Vehicle v in active.Values) Park(v);
            active.Clear();
            shoe.gameObject.SetActive(false);
            path.positionCount = 0;
            landingRing.gameObject.SetActive(false);
        }

        public void Tick(float dt, bool reducedMotion)
        {
            clock += dt;
            shake = Mathf.MoveTowards(shake, 0f, dt * 2.5f);
            if (reducedMotion) { velocity = 0f; shake = 0f; }
            Place(reducedMotion ? TargetDistance : Mathf.SmoothDamp(CurrentDistance, TargetDistance, ref velocity, CameraSmoothTime, 24f, dt));
            if (shake > 0f)
                view.transform.position += new Vector3(Mathf.Sin(clock * 71f), Mathf.Sin(clock * 53f), 0f) * (0.05f * shake);
            if (!reducedMotion)
                cockpit.position += Vector3.up * (Mathf.Sin(clock * 38f) * 0.0012f);
        }

        public void Draw(ThrowRound round, LevelDefinition level, float dt)
        {
            DrawVehicles(round, dt);
            DrawHand(round);

            shoe.gameObject.SetActive(round.Flying);
            if (round.Flying)
            {
                shoe.position = ToWorld(HandX(round.ShoeZ), round.ShoeY, round.ShoeZ);
                shoe.Rotate(right, 720f * dt, Space.World);
            }

            path.positionCount = round.Charging ? PathPoints : 0;
            landingRing.gameObject.SetActive(round.Charging);
            if (!round.Charging) return;
            float power = round.Power;
            float landing = LandingTime(power);
            float y, z;
            for (int i = 0; i < PathPoints; i++)
            {
                // Starts a little ahead of the eye so the line does not fill the screen.
                float t = landing * Mathf.Lerp(0.06f, level.previewShare, i / (PathPoints - 1f));
                ThrowPhysics.Position(power, t, out y, out z);
                points[i] = ToWorld(HandX(z), y, z);
            }
            path.SetPositions(points);
            path.material.mainTextureOffset = new Vector2(-clock * 1.5f, 0f);
            // The ring shows where the visible part ends: on the road at first, in the air later.
            landingRing.position = points[PathPoints - 1] + Vector3.up * 0.04f;
            landingRing.rotation = Quaternion.LookRotation(forward, Vector3.up);
        }

        float HandX(float z) { return HandOffset * Mathf.Max(0f, 1f - z / CurrentDistance); }

        /// <summary>Pulls the arm back while power builds. The shoe leaves the hand and returns after the throw.</summary>
        void DrawHand(ThrowRound round)
        {
            heldShoe.gameObject.SetActive(!round.Flying && round.ShoesLeft > 0);
            Vector3 pull = (Vector3.down * 0.05f - forward * 0.10f) * round.Power;
            if (round.Flying) pull = forward * 0.12f + Vector3.up * 0.04f;
            throwArm.localPosition = armRest + throwArm.parent.InverseTransformVector(pull);
            heldShoe.localPosition = shoeRest + heldShoe.parent.InverseTransformVector(pull);
        }

        static float LandingTime(float power)
        {
            float t = 0f, y, z;
            do { t += 0.01f; ThrowPhysics.Position(power, t, out y, out z); } while (y > 0.03f);
            return t;
        }

        public void ShowResult(ThrowResult result, bool reducedMotion)
        {
            impact.transform.position = ToWorld(result.X + HandX(result.Z), Mathf.Max(0.1f, result.Y), result.Z);
            impact.Play();
            if (result.Success && !reducedMotion) shake = 1f;
        }

        void DrawVehicles(ThrowRound round, float dt)
        {
            foreach (Mover m in round.Movers)
            {
                Vehicle v;
                if (!active.TryGetValue(m.Id, out v))
                {
                    v = Take(m);
                    active.Add(m.Id, v);
                }
                v.Object.transform.SetPositionAndRotation(ToWorld(m.X, 0f, m.Z), Quaternion.LookRotation(right * m.Direction, Vector3.up));
                float roll = Mathf.Abs(m.X - v.LastX) / 0.33f * Mathf.Rad2Deg;
                v.LastX = m.X;
                foreach (Transform wheel in v.Wheels) wheel.Rotate(v.Object.transform.right, roll, Space.World);
                if (v.Passenger != null)
                {
                    float down = m.Ducking > 0f ? -0.62f : 0f;
                    Vector3 wanted = v.PassengerRest + v.Passenger.parent.InverseTransformVector(Vector3.up * down);
                    v.Passenger.localPosition = Vector3.Lerp(v.Passenger.localPosition, wanted, 1f - Mathf.Exp(-14f * dt));
                }
                if (v.Umbrella != null)
                {
                    float open = Mathf.MoveTowards(v.Umbrella.localScale.x, m.UmbrellaOpen ? 1f : 0.02f, dt * 6f);
                    v.Umbrella.localScale = Vector3.one * open;
                    // Leans toward the player, where the rules let it stop the shoe.
                    v.Umbrella.rotation = Quaternion.AngleAxis(-UmbrellaLean, right) * v.Object.transform.rotation * v.UmbrellaRest;
                }
            }
            gone.Clear();
            foreach (int id in active.Keys)
            {
                bool present = false;
                foreach (Mover m in round.Movers) present |= m.Id == id;
                if (!present) gone.Add(id);
            }
            foreach (int id in gone)
            {
                Park(active[id]);
                active.Remove(id);
            }
        }

        void Park(Vehicle v)
        {
            v.Object.SetActive(false);
            idle.Add(v);
        }

        Vehicle Take(Mover m)
        {
            GameObject prefab = m.Kind == MoverKind.Target ? targetPrefab
                : m.Kind == MoverKind.Blocker ? busPrefab : decoyPrefabs[m.Variant % decoyPrefabs.Length];
            Vehicle v = idle.Find(x => x.Pool == prefab.name);
            if (v != null) idle.Remove(v);
            else
            {
                v = new Vehicle { Pool = prefab.name, Object = Instantiate(prefab, transform) };
                foreach (Transform t in v.Object.GetComponentsInChildren<Transform>(true))
                {
                    if (t.name == "Passenger") { v.Passenger = t; v.PassengerRest = t.localPosition; }
                    else if (t.name == "Umbrella") { v.Umbrella = t; v.UmbrellaRest = Quaternion.Inverse(v.Object.transform.rotation) * t.rotation; }
                    else if (t.name.StartsWith("Wheel_", StringComparison.Ordinal)) v.Wheels.Add(t);
                }
            }
            v.Object.SetActive(true);
            v.LastX = m.X;
            if (v.Passenger != null) v.Passenger.localPosition = v.PassengerRest;
            if (v.Umbrella != null) v.Umbrella.localScale = Vector3.one * 0.02f;
            return v;
        }

        void Place(float distance)
        {
            CurrentDistance = distance;
            Vector3 position = lane - forward * distance + Vector3.up * EyeHeight;
            // Looks slightly down when close so the handlebar and the lane both stay in view.
            Vector3 look = lane + Vector3.up * 1.5f;
            view.transform.SetPositionAndRotation(position, Quaternion.LookRotation(look - position, Vector3.up));
            float far = Mathf.InverseLerp(NearDistance, FarDistance, distance);
            view.fieldOfView = Mathf.Lerp(NearFieldOfView, FarFieldOfView, far);
            // The lens narrows with distance; scaling the cockpit keeps it the same size on screen.
            float zoom = Mathf.Tan(view.fieldOfView * 0.5f * Mathf.Deg2Rad) / Mathf.Tan(NearFieldOfView * 0.5f * Mathf.Deg2Rad);
            cockpit.position = position;
            cockpit.localScale = new Vector3(zoom, zoom, 1f);
        }

        static Transform Require(Transform model, string label)
        {
            foreach (Transform t in model.GetComponentsInChildren<Transform>(true))
                if (t.name == label) return t;
            throw new InvalidOperationException("'" + label + "' is missing from the imported model " + model.name + ".");
        }
    }
}
