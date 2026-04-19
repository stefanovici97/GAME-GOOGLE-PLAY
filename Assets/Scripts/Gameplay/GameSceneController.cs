using BounceLegacy.Audio;
using BounceLegacy.Data;
using BounceLegacy.Hazards;
using BounceLegacy.Monetization;
using BounceLegacy.Systems;
using BounceLegacy.UI;
using BounceLegacy.Utilities;
using BounceLegacy.Utilities;
using UnityEngine;
using UnityEngine.SceneManagement;

namespace BounceLegacy.Gameplay
{
    public sealed class GameSceneController : MonoBehaviour
    {
        [SerializeField] private string mainMenuScene = "MainMenu";
        [SerializeField] private float restartDelaySeconds = 0.35f;
        [SerializeField] private HudController hud;
        [SerializeField] private PlayerCoreController player;
        [SerializeField] private Transform runtimeRoot;

        private LevelData _level;
        private GameRunContext _run;
        private float _runStartTime;
        private float _restartAt = -1f;
        private int _deaths;
        private int _targetHoops;
        private bool _ended;

        private void Awake()
        {
            if (player == null)
            {
                player = FindObjectOfType<PlayerCoreController>();
            }
            if (hud == null)
            {
                hud = FindObjectOfType<HudController>();
            }
            if (runtimeRoot == null)
            {
                runtimeRoot = transform;
            }

            _run = FindObjectOfType<GameRunContext>();
            if (_run == null)
            {
                var go = new GameObject("GameRunContext");
                _run = go.AddComponent<GameRunContext>();
            }
        }

        private void Start()
        {
            GameStateService state = GameStateService.Instance;
            LevelCatalogService catalog = LevelCatalogService.Instance;
            if (state == null || catalog == null || player == null)
            {
                return;
            }

            int levelId = state.SelectedLevelId <= 0 ? 1 : state.SelectedLevelId;
            _level = catalog.GetLevel(levelId);
            _targetHoops = Mathf.Max(1, _level.HoopTarget);
            _runStartTime = Time.time;
            _deaths = 0;
            _ended = false;

            BuildLevel(_level);
            BindPlayerSignals();
            _run.StartLevel(_level, player.transform.position);
            hud?.SetLevel(_level.Id, _level.WorldName);
            hud?.SetHoops(0, _targetHoops);
            hud?.SetCombo(0);
            hud?.SetDeaths(0);
            hud?.SetCore(player.CurrentCore);
            AudioService.Instance?.PlayGameMusic();
        }

        private void Update()
        {
            if (_ended)
            {
                return;
            }

            float elapsed = Time.time - _runStartTime;
            hud?.SetTime(elapsed, _level.ParTimeSeconds);
            hud?.SetProgress(player.transform.position.x, _level.Layout.TrackLength);

            if (_restartAt > 0f && Time.time >= _restartAt)
            {
                _restartAt = -1f;
                player.Respawn();
            }

            if (Input.GetKeyDown(KeyCode.Escape))
            {
                BackToMenu();
            }
        }

        private void BuildLevel(LevelData level)
        {
            foreach (Transform child in runtimeRoot)
            {
                if (child == player.transform)
                {
                    continue;
                }
                Destroy(child.gameObject);
            }

            for (int i = 0; i < level.Layout.Platforms.Count; i++)
            {
                PlatformSpawnData platform = level.Layout.Platforms[i];
                var go = new GameObject($"Platform_{i:000}");
                go.transform.SetParent(runtimeRoot, false);
                go.transform.position = new Vector3(platform.Position.x, platform.Position.y, 0f);
                var box = go.AddComponent<BoxCollider2D>();
                box.size = platform.Size;
                RuntimeSpriteLibrary.AttachColoredSprite(go, new Color(0.17f, 0.21f, 0.35f, 1f), RuntimeSpriteLibrary.SpriteKind.Square);
            }

            for (int i = 0; i < level.Layout.Hazards.Count; i++)
            {
                HazardSpawnData hazard = level.Layout.Hazards[i];
                var go = new GameObject($"Hazard_{hazard.Type}_{i:000}");
                go.transform.SetParent(runtimeRoot, false);
                go.transform.position = new Vector3(hazard.Position.x, hazard.Position.y, 0f);
                var collider = go.AddComponent<BoxCollider2D>();
                collider.isTrigger = true;
                collider.size = hazard.Size;
                HazardBehaviour hb = go.AddComponent<HazardBehaviour>();
                RuntimeSpriteLibrary.AttachColoredSprite(go, Color.white, RuntimeSpriteLibrary.SpriteKind.Square);
                hb.Configure(hazard.Type);
            }

            for (int i = 0; i < level.Layout.Hoops.Count; i++)
            {
                Vector2 hoopPos = level.Layout.Hoops[i];
                var hoop = new GameObject($"Hoop_{i:000}");
                hoop.transform.SetParent(runtimeRoot, false);
                hoop.transform.position = new Vector3(hoopPos.x, hoopPos.y, 0f);
                var trigger = hoop.AddComponent<CircleCollider2D>();
                trigger.isTrigger = true;
                trigger.radius = 0.45f;
                RuntimeSpriteLibrary.AttachColoredSprite(hoop, new Color(0.45f, 0.95f, 1f, 0.95f), RuntimeSpriteLibrary.SpriteKind.Hoop);
                hoop.transform.localScale = new Vector3(0.5f, 0.5f, 1f);
                hoop.AddComponent<HoopCollectible>();
            }

            for (int i = 0; i < level.Layout.Checkpoints.Count; i++)
            {
                Vector2 checkpoint = level.Layout.Checkpoints[i];
                var cp = new GameObject($"Checkpoint_{i:000}");
                cp.transform.SetParent(runtimeRoot, false);
                cp.transform.position = new Vector3(checkpoint.x, checkpoint.y, 0f);
                var trigger = cp.AddComponent<CircleCollider2D>();
                trigger.isTrigger = true;
                trigger.radius = 0.35f;
                RuntimeSpriteLibrary.AttachColoredSprite(cp, new Color(1f, 0.9f, 0.3f, 0.92f), RuntimeSpriteLibrary.SpriteKind.Diamond);
                cp.transform.localScale = new Vector3(0.35f, 0.35f, 1f);
                var node = cp.AddComponent<CheckpointNode>();
                node.Configure($"cp_{i:000}");
            }

            var exit = new GameObject("ExitGate");
            exit.transform.SetParent(runtimeRoot, false);
            exit.transform.position = new Vector3(level.Layout.Exit.x, level.Layout.Exit.y, 0f);
            var exitCol = exit.AddComponent<BoxCollider2D>();
            exitCol.size = new Vector2(1.2f, 1.6f);
            exitCol.isTrigger = true;
            RuntimeSpriteLibrary.AttachColoredSprite(exit, new Color(0.2f, 1f, 0.6f, 0.92f), RuntimeSpriteLibrary.SpriteKind.Diamond);
            exit.transform.localScale = new Vector3(0.9f, 1.2f, 1f);
            exit.AddComponent<ExitGate>();

            player.transform.position = new Vector3(level.Layout.Spawn.x, level.Layout.Spawn.y, 0f);
            player.SetCheckpoint(player.transform.position);
        }

        private void BindPlayerSignals()
        {
            player.OnDied += HandleDeath;
            player.OnReachedExit += HandleExit;
            player.OnComboChanged += HandleComboChanged;
            player.OnCoreChanged += HandleCoreChanged;
            player.OnHoopCollected += HandleHoopCollected;
        }

        private void UnbindPlayerSignals()
        {
            if (player == null)
            {
                return;
            }

            player.OnDied -= HandleDeath;
            player.OnReachedExit -= HandleExit;
            player.OnComboChanged -= HandleComboChanged;
            player.OnCoreChanged -= HandleCoreChanged;
            player.OnHoopCollected -= HandleHoopCollected;
        }

        private void HandleDeath(string reason)
        {
            if (_ended)
            {
                return;
            }

            _deaths += 1;
            _run.RegisterDeath();
            hud?.SetDeaths(_deaths);
            GameStateService.Instance?.RegisterDeath();
            bool removeAds = GameStateService.Instance?.Save.hasRemoveAds ?? false;
            AdManager.Instance?.RegisterFailure(removeAds);
            _restartAt = Time.time + restartDelaySeconds;
        }

        private void HandleExit()
        {
            if (_ended)
            {
                return;
            }

            _ended = true;
            float elapsed = Time.time - _runStartTime;
            bool perfect = _deaths == 0 && _run.HoopsCollected >= _targetHoops;
            GameStateService state = GameStateService.Instance;
            if (state != null)
            {
                state.CompleteLevel(_level.Id, elapsed, perfect);
            }

            LeaderboardService.Instance?.SubmitScore("global_best_times", $"L{_level.Id:000}", elapsed);
            BackToMenu();
        }

        private void HandleComboChanged(int combo)
        {
            _run.RegisterCombo(combo);
            hud?.SetCombo(combo);
        }

        private void HandleCoreChanged(CoreType core)
        {
            hud?.SetCore(core);
        }

        private void HandleHoopCollected()
        {
            _run.RegisterHoop();
            hud?.SetHoops(_run.HoopsCollected, _targetHoops);
        }

        private void BackToMenu()
        {
            UnbindPlayerSignals();
            SceneManager.LoadScene(mainMenuScene);
        }
    }
}
