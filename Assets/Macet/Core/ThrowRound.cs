using System;
using System.Collections.Generic;

namespace Macet.Core
{
    public enum MoverKind { Target, Decoy, Blocker }

    /// <summary>A vehicle crossing in front of the player. The view places a model at the same spot.</summary>
    public sealed class Mover
    {
        public int Id;
        public MoverKind Kind;
        /// <summary>Which model to show for this kind.</summary>
        public int Variant;
        public float X, Z;
        public float HalfLength, HalfWidth, Height;
        /// <summary>+1 drives to the right, -1 to the left.</summary>
        public int Direction;
        /// <summary>Target only: seconds left in which the passenger ducks.</summary>
        public float Ducking;
        public bool UmbrellaOpen;
    }

    public enum ThrowOutcome { Hit, Bullseye, Blocked, WrongVehicle, TooShort, TooFar, TooEarly, TooLate }

    public struct ThrowResult
    {
        public ThrowOutcome Outcome;
        public int Points;
        public int Combo;
        public float X, Y, Z;
        public int MoverId;
        public bool Success { get { return Outcome == ThrowOutcome.Hit || Outcome == ThrowOutcome.Bullseye; } }
    }

    /// <summary>
    /// One attempt at a level: vehicles pass, the player holds to charge and releases to throw.
    /// Runs in fixed steps, so the result does not depend on the frame rate.
    /// </summary>
    public sealed class ThrowRound
    {
        public const float ReloadSeconds = 0.45f;
        public const int HitScore = 100;
        public const int BullseyeScore = 250;
        public const int ComboBonus = 50;
        public const int SpareShoeBonus = 50;
        public const int WrongVehiclePenalty = 50;
        const float Step = 1f / 120f;
        /// <summary>The horn makes the convoy brake for a moment.</summary>
        public const int HornsPerRound = 3;
        public const float HornSeconds = 1.8f;
        const float HornSpeed = 0.45f, BrakePerSecond = 2.2f;

        /// <summary>The passenger standing in the open roof, relative to the target's centre.</summary>
        public const float RoofOpeningHalfLength = 0.55f, RoofOpeningTop = 2.21f, CarHeight = 1.48f;

        readonly LevelDefinition level;
        readonly List<Mover> movers = new List<Mover>();
        readonly Random random;
        float accumulator, chargeTime, reload, flight, passGap, clock;
        float shoePower, pace = 1f;
        int nextId;

        public ThrowRound(LevelDefinition level) : this(level, ShoeType.All[0]) { }

        public ThrowRound(LevelDefinition level, ShoeType shoe)
        {
            this.level = level;
            Shoe = shoe;
            random = new Random(level.id * 7919);
            ShoesLeft = Math.Max(level.requiredHits, level.shoes + shoe.ExtraThrows);
            HornsLeft = HornsPerRound;
            passGap = 0.8f;
        }

        public IList<Mover> Movers { get { return movers; } }
        public ShoeType Shoe { get; private set; }
        public int ShoesLeft { get; private set; }
        public int HornsLeft { get; private set; }
        /// <summary>Seconds the horn still slows the convoy.</summary>
        public float HornTime { get; private set; }
        public int PassesStarted { get; private set; }
        public int Hits { get; private set; }
        public int Score { get; private set; }
        public int Combo { get; private set; }
        public int BestCombo { get; private set; }
        public bool Finished { get; private set; }

        public bool Charging { get; private set; }
        public bool Flying { get; private set; }
        public float ShoeY { get; private set; }
        public float ShoeZ { get; private set; }

        public bool CanCharge { get { return !Finished && !Charging && !Flying && reload <= 0f && ShoesLeft > 0; } }

        /// <summary>Rises to 1 and falls back to 0 for as long as the button is held.</summary>
        public float Power { get { return Charging ? PowerAfter(chargeTime) : 0f; } }

        public event Action<ThrowResult> Resolved;
        /// <summary>A target left without being hit.</summary>
        public event Action TargetEscaped;

        float PowerAfter(float held)
        {
            float phase = held / (level.chargeSeconds * Shoe.ChargeFactor) % 2f;
            return phase <= 1f ? phase : 2f - phase;
        }

        public bool BeginCharge()
        {
            if (!CanCharge) return false;
            Charging = true;
            chargeTime = 0f;
            return true;
        }

        /// <summary>Sounds the horn. Works while charging too, so both thumbs have a job.</summary>
        public bool Horn()
        {
            if (Finished || HornsLeft == 0 || HornTime > 0f) return false;
            HornsLeft--;
            HornTime = HornSeconds;
            return true;
        }

        public void CancelCharge() { Charging = false; }

        public bool Release()
        {
            if (!Charging) return false;
            shoePower = Power;
            Charging = false;
            Flying = true;
            flight = 0f;
            ShoesLeft--;
            ShoeY = ThrowPhysics.HandHeight;
            ShoeZ = 0f;
            return true;
        }

        public void Tick(float dt)
        {
            if (Finished || dt <= 0f) return;
            accumulator += dt;
            while (accumulator >= Step && !Finished)
            {
                accumulator -= Step;
                Advance();
            }
        }

        void Advance()
        {
            clock += Step;
            if (Charging) chargeTime += Step;
            if (reload > 0f) reload -= Step;
            MoveTraffic();
            if (Flying) MoveShoe();
            if (Finished || Flying) return;
            bool noMoreCars = PassesStarted >= level.passes && movers.Count == 0;
            if (ShoesLeft == 0 || noMoreCars) End();
        }

        void MoveTraffic()
        {
            HornTime = Math.Max(0f, HornTime - Step);
            float wanted = HornTime > 0f ? HornSpeed : 1f;
            pace += Math.Max(-BrakePerSecond * Step, Math.Min(BrakePerSecond * Step, wanted - pace));
            float speed = pace * level.speed * (1f + level.speedChange * (float)Math.Sin(clock * 1.9f));
            for (int i = movers.Count - 1; i >= 0; i--)
            {
                Mover m = movers[i];
                m.X += m.Direction * (m.Kind == MoverKind.Blocker ? level.speed * 0.8f : speed) * Step;
                if (m.Ducking > 0f) m.Ducking -= Step;
                if (m.Kind == MoverKind.Target)
                    m.UmbrellaOpen = level.umbrellaShare > 0f && clock * 0.55f % 1f < level.umbrellaShare;
                if (m.X * m.Direction <= Edge + m.HalfLength) continue;
                movers.RemoveAt(i);
                if (m.Kind == MoverKind.Target && !wasHit.Remove(m.Id))
                {
                    Combo = 0;
                    if (TargetEscaped != null) TargetEscaped();
                }
            }
            if (movers.Count > 0 || PassesStarted >= level.passes) return;
            passGap -= Step;
            if (passGap <= 0f) StartPass();
        }

        readonly HashSet<int> wasHit = new HashSet<int>();

        /// <summary>Half the street length that is simulated. Wider than the view at any row.</summary>
        public float Edge { get { return 10f + level.distance * 0.75f; } }

        void StartPass()
        {
            PassesStarted++;
            passGap = 1.1f;
            int direction = level.bothDirections && random.Next(2) == 0 ? -1 : 1;
            int slots = 1 + level.decoys;
            int targetSlot = random.Next(slots);
            for (int i = 0; i < slots; i++)
            {
                bool target = i == targetSlot;
                Add(target ? MoverKind.Target : MoverKind.Decoy, random.Next(3), direction,
                    -direction * (Edge + i * 7.2f), level.distance, 2.35f, 0.95f, target ? CarHeight : 1.7f);
            }
            // The bus comes every second pass. It sometimes covers the target and sometimes clears the lane just in time.
            if (level.blockers && PassesStarted % 2 == 0)
                Add(MoverKind.Blocker, 0, -direction, direction * (Edge + 5f - (float)random.NextDouble() * 24f), level.distance - 4.2f, 5.6f, 1.25f, 3.1f);
        }

        void Add(MoverKind kind, int variant, int direction, float x, float z, float halfLength, float halfWidth, float height)
        {
            movers.Add(new Mover
            {
                Id = ++nextId, Kind = kind, Variant = variant, Direction = direction, X = x, Z = z,
                HalfLength = halfLength, HalfWidth = halfWidth, Height = height
            });
        }

        void MoveShoe()
        {
            flight += Step;
            float y, z;
            ThrowPhysics.Position(shoePower, flight, out y, out z);
            ShoeY = y;
            ShoeZ = z;
            foreach (Mover m in movers)
            {
                float dz = Math.Abs(z - m.Z), dx = Math.Abs(m.X);
                if (m.UmbrellaOpen && !Shoe.PiercesUmbrella && dx < 1.05f && Math.Abs(z - (m.Z - 0.75f)) < 0.35f && y > 1.21f && y < 2.66f)
                {
                    Resolve(ThrowOutcome.Blocked, m);
                    return;
                }
                if (m.Kind == MoverKind.Target && dx < RoofOpeningHalfLength && dz < 0.6f && y > CarHeight && y < RoofOpeningTop)
                {
                    Resolve(ThrowOutcome.Bullseye, m);
                    return;
                }
                if (dx >= m.HalfLength + Shoe.Radius || dz >= m.HalfWidth + Shoe.Radius || y >= m.Height + Shoe.Radius) continue;
                Resolve(m.Kind == MoverKind.Target ? ThrowOutcome.Hit : m.Kind == MoverKind.Decoy ? ThrowOutcome.WrongVehicle : ThrowOutcome.Blocked, m);
                return;
            }
            if (y <= 0.05f) Resolve(Diagnose(z), null);
        }

        /// <summary>Tells the player what to change after a miss.</summary>
        ThrowOutcome Diagnose(float landing)
        {
            if (landing < level.distance - 1f) return ThrowOutcome.TooShort;
            // The shoe lands a little behind the car when it flies over the lane at body height.
            float ideal = ThrowPhysics.PowerFor(level.distance, CarHeight + 0.2f);
            if (ideal >= 0f && shoePower > ideal + 0.03f) return ThrowOutcome.TooFar;
            foreach (Mover m in movers)
                if (m.Kind == MoverKind.Target) return m.X * m.Direction < 0f ? ThrowOutcome.TooEarly : ThrowOutcome.TooLate;
            return ThrowOutcome.TooLate;
        }

        void Resolve(ThrowOutcome outcome, Mover mover)
        {
            Flying = false;
            reload = ReloadSeconds;
            int points = 0;
            if (outcome == ThrowOutcome.Hit || outcome == ThrowOutcome.Bullseye)
            {
                Hits++;
                Combo++;
                BestCombo = Math.Max(BestCombo, Combo);
                points = (outcome == ThrowOutcome.Bullseye ? BullseyeScore : HitScore) + (Combo - 1) * ComboBonus;
                mover.Ducking = 1.4f;
                wasHit.Add(mover.Id);
            }
            else
            {
                Combo = 0;
                if (outcome == ThrowOutcome.WrongVehicle) points = -Math.Min(Score, WrongVehiclePenalty);
            }
            Score += points;
            var result = new ThrowResult
            {
                Outcome = outcome, Points = points, Combo = Combo, X = 0f, Y = ShoeY, Z = ShoeZ,
                MoverId = mover == null ? 0 : mover.Id
            };
            if (Resolved != null) Resolved(result);
            if (Hits >= level.requiredHits) End();
        }

        void End()
        {
            if (Hits >= level.requiredHits) Score += ShoesLeft * SpareShoeBonus;
            Charging = false;
            Finished = true;
        }
    }
}
