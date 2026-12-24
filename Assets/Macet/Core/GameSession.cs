using System;

namespace Macet.Core
{
    public enum GamePhase { MainMenu, LevelSelect, StoryCutscene, Ready, Playing, Paused, Result }

    public sealed class LevelResult
    {
        public int Level;
        public bool Passed;
        public int Score;
        public int BestScore;
        public bool NewBest;
        public int Hits;
        public int RequiredHits;
        public int Shoes;
        public int BestCombo;
        public bool HasNextLevel;
    }

    /// <summary>
    /// The whole game flow without any Unity type. Every command is ignored unless the current
    /// phase allows it, so a stray tap can never score or skip a screen.
    /// </summary>
    public sealed class GameSession
    {
        GamePhase resumePhase;

        public GameSession(LevelCatalog catalog, LevelProgress progress)
        {
            Catalog = catalog;
            Progress = progress;
            Level = catalog.Get(progress.MaxUnlocked);
            ResetAttempt();
        }

        public LevelCatalog Catalog { get; private set; }
        public LevelProgress Progress { get; private set; }
        public GamePhase Phase { get; private set; }
        public LevelDefinition Level { get; private set; }
        public ThrowRound Round { get; private set; }
        public ShoeType Shoe { get { return ShoeType.Get(Progress.Data.settings.shoe); } }
        public LevelResult Result { get; private set; }

        /// <summary>True while the story owns the screen, including when the story is paused.</summary>
        public bool InStory
        {
            get { return Phase == GamePhase.StoryCutscene || (Phase == GamePhase.Paused && resumePhase == GamePhase.StoryCutscene); }
        }

        public event Action<GamePhase> PhaseChanged;
        public event Action<ThrowResult> ThrowResolved;
        public event Action TargetEscaped;
        public event Action HornSounded;
        /// <summary>The save data changed and should be written.</summary>
        public event Action ProgressChanged;

        public bool OpenLevelSelect()
        {
            if (Phase != GamePhase.MainMenu && Phase != GamePhase.Result && Phase != GamePhase.Paused) return false;
            Go(GamePhase.LevelSelect);
            return true;
        }

        public bool OpenMenu()
        {
            if (Phase != GamePhase.LevelSelect && Phase != GamePhase.Result && Phase != GamePhase.Paused) return false;
            Go(GamePhase.MainMenu);
            return true;
        }

        /// <summary>Starts from the menu or the level list. Plays the story first if the level has one.</summary>
        public bool StartLevel(int id)
        {
            if (Phase != GamePhase.MainMenu && Phase != GamePhase.LevelSelect) return false;
            return Prepare(id, true);
        }

        public bool NextLevel()
        {
            if (Phase != GamePhase.Result || !Result.HasNextLevel) return false;
            return Prepare(Level.id + 1, true);
        }

        /// <summary>Restarts the current level without replaying the story.</summary>
        public bool Retry()
        {
            if (Phase != GamePhase.Result && !(Phase == GamePhase.Paused && resumePhase == GamePhase.Playing)) return false;
            return Prepare(Level.id, false);
        }

        /// <summary>The story ended or was skipped.</summary>
        public bool FinishStory()
        {
            if (Phase != GamePhase.StoryCutscene) return false;
            Go(GamePhase.Ready);
            return true;
        }

        /// <summary>Picks what to throw. Only before the level starts, and it is remembered.</summary>
        public bool ChooseShoe(ShoeKind kind)
        {
            if (Phase != GamePhase.Ready) return false;
            Progress.Data.settings.shoe = (int)kind;
            ResetAttempt();
            if (ProgressChanged != null) ProgressChanged();
            return true;
        }

        public bool Horn()
        {
            if (Phase != GamePhase.Playing || !Round.Horn()) return false;
            if (HornSounded != null) HornSounded();
            return true;
        }

        public bool Begin()
        {
            if (Phase != GamePhase.Ready) return false;
            Go(GamePhase.Playing);
            return true;
        }

        public bool Pause()
        {
            if (Phase != GamePhase.Playing && Phase != GamePhase.StoryCutscene) return false;
            resumePhase = Phase;
            Round.CancelCharge();
            Go(GamePhase.Paused);
            return true;
        }

        public bool Resume()
        {
            if (Phase != GamePhase.Paused) return false;
            Go(resumePhase);
            return true;
        }

        /// <summary>Finger down: start charging.</summary>
        public bool Press() { return Phase == GamePhase.Playing && Round.BeginCharge(); }

        /// <summary>Finger up: throw.</summary>
        public bool Release() { return Phase == GamePhase.Playing && Round.Release(); }

        public void Tick(float dt)
        {
            if (Phase != GamePhase.Playing) return;
            Round.Tick(dt);
            if (Round.Finished) Finish();
        }

        bool Prepare(int id, bool withStory)
        {
            if (!Progress.IsUnlocked(id)) return false;
            Level = Catalog.Get(id);
            ResetAttempt();
            Go(withStory && Level.playsStory ? GamePhase.StoryCutscene : GamePhase.Ready);
            return true;
        }

        void ResetAttempt()
        {
            Result = null;
            Round = new ThrowRound(Level, Shoe);
            Round.Resolved += result => { if (ThrowResolved != null) ThrowResolved(result); };
            Round.TargetEscaped += () => { if (TargetEscaped != null) TargetEscaped(); };
        }

        void Finish()
        {
            bool passed = Round.Hits >= Level.requiredHits;
            bool newBest = Progress.Record(Level.id, Round.Score, passed);
            Result = new LevelResult
            {
                Level = Level.id,
                Passed = passed,
                Score = Round.Score,
                BestScore = Progress.BestScore(Level.id),
                NewBest = newBest,
                Hits = Round.Hits,
                RequiredHits = Level.requiredHits,
                Shoes = Level.shoes,
                BestCombo = Round.BestCombo,
                HasNextLevel = Level.id < Catalog.Count && Progress.IsUnlocked(Level.id + 1)
            };
            if (ProgressChanged != null) ProgressChanged();
            Go(GamePhase.Result);
        }

        void Go(GamePhase next)
        {
            Phase = next;
            if (PhaseChanged != null) PhaseChanged(next);
        }
    }
}
