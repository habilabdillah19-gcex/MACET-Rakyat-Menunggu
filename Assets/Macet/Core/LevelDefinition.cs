using System;

namespace Macet.Core
{
    [Serializable]
    public sealed class LevelDefinition
    {
        public int id;
        public string rowLabel;
        public string newThreat;
        public bool playsStory;
        /// <summary>Metres from the player to the target's lane. Also places the camera in the queue.</summary>
        public float distance;
        /// <summary>Target speed in metres per second.</summary>
        public float speed;
        /// <summary>How much the speed swings around its average, 0 to 0.6.</summary>
        public float speedChange;
        public bool bothDirections;
        /// <summary>Black escort cars that drive in the same row as the official.</summary>
        public int convoy;
        /// <summary>Escort motorbikes that ride between the player and the target.</summary>
        public int escorts;
        /// <summary>Share of the time a guard's umbrella covers the roof, 0 to 0.8.</summary>
        public float umbrellaShare;
        /// <summary>Seconds for the power meter to go from empty to full.</summary>
        public float chargeSeconds;
        public int shoes;
        public int passes;
        public int requiredHits;
    }

    [Serializable]
    public sealed class LevelFile
    {
        public int schemaVersion;
        public LevelDefinition[] levels;
    }

    /// <summary>Validated, read-only access to the level file.</summary>
    public sealed class LevelCatalog
    {
        public const int SupportedSchema = 3;

        readonly LevelDefinition[] levels;

        public LevelCatalog(LevelFile file)
        {
            if (file == null || file.levels == null || file.levels.Length == 0)
                throw new ArgumentException("Level file is empty.");
            if (file.schemaVersion != SupportedSchema)
                throw new ArgumentException("Unsupported level schema " + file.schemaVersion + ".");
            for (int i = 0; i < file.levels.Length; i++)
            {
                LevelDefinition l = file.levels[i];
                string name = "Level " + l.id;
                if (l.id != i + 1) throw new ArgumentException("Levels must be numbered 1, 2, 3 without gaps.");
                if (l.requiredHits < 1 || l.requiredHits > l.shoes) throw new ArgumentException(name + " has an impossible objective.");
                if (l.passes < 1 || !(l.speed > 0f) || !(l.chargeSeconds > 0f)) throw new ArgumentException(name + " never moves.");
                if (l.convoy < 0 || l.escorts < 0) throw new ArgumentException(name + " has an unknown convoy.");
                if (ThrowPhysics.PowerFor(l.distance, 1f) < 0f) throw new ArgumentException(name + " is out of throwing range.");
            }
            levels = file.levels;
            NearestDistance = FarthestDistance = levels[0].distance;
            foreach (LevelDefinition l in levels)
            {
                NearestDistance = Math.Min(NearestDistance, l.distance);
                FarthestDistance = Math.Max(FarthestDistance, l.distance);
            }
        }

        public int Count { get { return levels.Length; } }
        public float NearestDistance { get; private set; }
        public float FarthestDistance { get; private set; }

        public LevelDefinition Get(int id)
        {
            if (id < 1 || id > levels.Length) throw new ArgumentOutOfRangeException("id");
            return levels[id - 1];
        }
    }
}
