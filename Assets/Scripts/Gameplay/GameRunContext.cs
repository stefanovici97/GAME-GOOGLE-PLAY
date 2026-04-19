using BounceLegacy.Data;
using UnityEngine;

namespace BounceLegacy.Gameplay
{
    /// <summary>
    /// Lightweight runtime container for per-run telemetry.
    /// </summary>
    public sealed class GameRunContext : MonoBehaviour
    {
        public static GameRunContext Instance { get; private set; } = null!;

        public LevelData ActiveLevel { get; private set; } = null!;
        public int HoopsCollected { get; private set; }
        public int BestCombo { get; private set; }
        public int Deaths { get; private set; }
        public Vector2 LastCheckpoint { get; private set; }

        private void Awake()
        {
            if (Instance != null && Instance != this)
            {
                Destroy(gameObject);
                return;
            }

            Instance = this;
            DontDestroyOnLoad(gameObject);
        }

        public void StartLevel(LevelData level, Vector2 spawnPoint)
        {
            ActiveLevel = level;
            HoopsCollected = 0;
            BestCombo = 0;
            Deaths = 0;
            LastCheckpoint = spawnPoint;
        }

        public void RegisterHoop()
        {
            HoopsCollected += 1;
        }

        public void RegisterCombo(int combo)
        {
            BestCombo = Mathf.Max(BestCombo, combo);
        }

        public void RegisterDeath()
        {
            Deaths += 1;
        }

        public void SetCheckpoint(Vector2 point, string checkpointId = "")
        {
            LastCheckpoint = point;
        }
    }
}
