using System;
using System.Collections.Generic;

namespace Macet.Core
{
    /// <summary>One step of a cue pattern: how long the icon waits, then how long it stays active.</summary>
    [Serializable]
    public sealed class CueBeat
    {
        public float wait;
        public float active;
    }

    [Serializable]
    public sealed class CuePattern
    {
        public string id;
        public CueBeat[] beats;
    }

    /// <summary>
    /// Level data. scenicView only moves the camera; difficulty comes from the cue pattern alone.
    /// </summary>
    [Serializable]
    public sealed class LevelDefinition
    {
        public int id;
        public string cuePatternId;
        public int totalCues;
        public int requiredHits;
        /// <summary>0 = front of the queue, 1 = back of the queue.</summary>
        public float scenicView;
        public string rowLabel;
        public string dialogue;
        public bool playsStory;
    }

    [Serializable]
    public sealed class LevelFile
    {
        public int schemaVersion;
        public CuePattern[] patterns;
        public LevelDefinition[] levels;
    }

    /// <summary>Validated, read-only access to the level file.</summary>
    public sealed class LevelCatalog
    {
        public const int SupportedSchema = 1;

        readonly LevelDefinition[] levels;
        readonly Dictionary<string, CuePattern> patterns = new Dictionary<string, CuePattern>();

        public LevelCatalog(LevelFile file)
        {
            if (file == null || file.levels == null || file.patterns == null)
                throw new ArgumentException("Level file is empty.");
            if (file.schemaVersion != SupportedSchema)
                throw new ArgumentException("Unsupported level schema " + file.schemaVersion + ".");
            foreach (CuePattern p in file.patterns)
            {
                if (string.IsNullOrEmpty(p.id) || p.beats == null || p.beats.Length == 0)
                    throw new ArgumentException("Cue pattern '" + p.id + "' has no beats.");
                foreach (CueBeat b in p.beats)
                    if (!(b.wait > 0f) || !(b.active > 0f))
                        throw new ArgumentException("Cue pattern '" + p.id + "' has a beat without duration.");
                patterns.Add(p.id, p);
            }
            for (int i = 0; i < file.levels.Length; i++)
            {
                LevelDefinition l = file.levels[i];
                if (l.id != i + 1)
                    throw new ArgumentException("Levels must be numbered 1, 2, 3 without gaps.");
                if (string.IsNullOrEmpty(l.cuePatternId) || !patterns.ContainsKey(l.cuePatternId))
                    throw new ArgumentException("Level " + l.id + " uses unknown pattern '" + l.cuePatternId + "'.");
                if (l.requiredHits < 1 || l.requiredHits > l.totalCues)
                    throw new ArgumentException("Level " + l.id + " has an impossible objective.");
                if (l.scenicView < 0f || l.scenicView > 1f)
                    throw new ArgumentException("Level " + l.id + " has a camera position outside the queue.");
            }
            if (file.levels.Length == 0)
                throw new ArgumentException("Level file has no levels.");
            levels = file.levels;
        }

        public int Count { get { return levels.Length; } }

        public LevelDefinition Get(int id)
        {
            if (id < 1 || id > levels.Length) throw new ArgumentOutOfRangeException("id");
            return levels[id - 1];
        }

        public CuePattern PatternOf(LevelDefinition level) { return patterns[level.cuePatternId]; }
    }
}
