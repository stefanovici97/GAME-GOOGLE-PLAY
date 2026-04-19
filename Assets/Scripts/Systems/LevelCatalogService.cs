using System;
using System.Collections.Generic;
using BounceLegacy.Data;
using UnityEngine;

namespace BounceLegacy.Systems
{
    public sealed class LevelCatalogService : MonoBehaviour
    {
        public const int TotalLevels = 100;
        public static LevelCatalogService Instance { get; private set; }

        private readonly Dictionary<int, LevelData> _levels = new Dictionary<int, LevelData>(TotalLevels + 4);
        private readonly List<WorldDefinition> _worlds = new List<WorldDefinition>(9)
        {
            new WorldDefinition(1, "Bounce Meadows", "Tutorial / Nostalgia Zone", "NEON_VOID", 1, 12, "Giant Spider",
                "Basic bouncing", "Simple hoops", "Tutorial candles"),
            new WorldDefinition(2, "Crystal Caverns", "Dark crystal hazards", "ENERGY_GRID", 13, 24, "Crystal Golem",
                "Limited vision", "Crystal spikes", "Glowing spiders"),
            new WorldDefinition(3, "Sunken Ruins", "Water movement mastery", "AQUA_DEPTHS", 25, 36, "Leviathan",
                "Sink/float", "Currents", "Enlarge/Shrink"),
            new WorldDefinition(4, "Gear Fortress", "Speed and conveyors", "ENERGY_GRID", 37, 48, "Gear Guardian",
                "Speed pads", "Conveyors", "Timed doors"),
            new WorldDefinition(5, "Void Edge", "Anti-gravity chaos", "NEON_VOID", 49, 60, "Void Walker",
                "Gravity zones", "Reversed controls", "Gravity switches"),
            new WorldDefinition(6, "Magma Core", "Lava precision", "VOLCANIC_CORE", 61, 72, "Magma Worm",
                "Lava death", "Rising platforms", "Fire spiders"),
            new WorldDefinition(7, "Clockwork City", "Timing and rewind", "ENERGY_GRID", 73, 84, "Chrono Keeper",
                "Timed walls", "Teleporters", "Rewind mechanic"),
            new WorldDefinition(8, "Dreamshade", "Mirror illusion gauntlet", "AQUA_DEPTHS", 85, 96, "Reflection",
                "Illusions", "Fake hoops", "Mirror paths"),
            new WorldDefinition(9, "The Core", "Final challenge", "VOLCANIC_CORE", 97, 100, "The Red King",
                "All mechanics combined", "No checkpoints", "Final gauntlet")
        };

        public IReadOnlyList<WorldDefinition> Worlds => _worlds;

        private void Awake()
        {
            if (Instance != null && Instance != this)
            {
                Destroy(this);
                return;
            }

            Instance = this;
            DontDestroyOnLoad(gameObject);
            GenerateCatalogIfNeeded();
        }

        public void GenerateCatalogIfNeeded()
        {
            if (_levels.Count > 0)
            {
                return;
            }

            foreach (var world in _worlds)
            {
                for (var levelId = world.LevelStart; levelId <= world.LevelEnd; levelId++)
                {
                    var tier = GetDifficultyTier(levelId);
                    var rng = new System.Random((world.WorldId * 100_003) + (levelId * 9_173));
                    _levels[levelId] = BuildLevelData(world, levelId, tier, rng);
                }
            }
        }

        public LevelData GetLevel(int levelId)
        {
            var clamped = Mathf.Clamp(levelId, 1, TotalLevels);
            return _levels.TryGetValue(clamped, out var level) ? level : _levels[1];
        }

        public int GetNextLevel(int levelId)
        {
            return Mathf.Clamp(levelId + 1, 1, TotalLevels);
        }

        public WorldDefinition GetWorldForLevel(int levelId)
        {
            foreach (var world in _worlds)
            {
                if (levelId >= world.LevelStart && levelId <= world.LevelEnd)
                {
                    return world;
                }
            }

            return _worlds[0];
        }

        public List<LevelData> GetLevelsForWorld(int worldId)
        {
            var output = new List<LevelData>(12);
            foreach (var pair in _levels)
            {
                if (pair.Value.WorldId == worldId)
                {
                    output.Add(pair.Value);
                }
            }

            output.Sort((a, b) => a.Id.CompareTo(b.Id));
            return output;
        }

        private static LevelData BuildLevelData(WorldDefinition world, int levelId, string tier, System.Random rng)
        {
            var layout = GenerateLayout(world.WorldId, levelId, tier, rng);
            var missions = BuildMissions(world.WorldId, levelId, tier);
            var hasSecretExit = levelId == world.LevelStart + 3 || levelId == world.LevelEnd - 1;
            var nostalgiaUnlock = hasSecretExit && world.WorldId <= 3;
            var challengeUnlock = hasSecretExit && world.WorldId > 3;

            return new LevelData
            {
                Id = levelId,
                Name = $"Level {levelId:000}",
                WorldId = world.WorldId,
                WorldName = world.Name,
                Biome = world.Biome,
                Tier = tier,
                ParTimeSeconds = GetParTime(tier) + ((levelId % 5) * 0.35f),
                HoopTarget = GetHoopTarget(tier),
                CheckpointIntervalSeconds = tier == "mastery" ? 45f : 32f,
                AllowedCores = GetAllowedCores(levelId),
                HazardPool = GetHazards(levelId, world.WorldId),
                Layout = layout,
                Missions = missions,
                HasSecretExit = hasSecretExit,
                UnlocksChallengeLevel = challengeUnlock,
                UnlocksNostalgiaLevel = nostalgiaUnlock
            };
        }

        private static LevelLayout GenerateLayout(int worldId, int levelId, string tier, System.Random rng)
        {
            var layout = new LevelLayout
            {
                Spawn = new Vector2(2.8f, 3.4f),
                Exit = new Vector2(42f, 3.6f),
                TrackLength = 45f + (levelId % 6) * 1.5f
            };

            var cursorX = 4.2f;
            var currentY = 3.3f;
            layout.Platforms.Add(new PlatformSpawnData
            {
                Kind = "entry",
                Section = "entry",
                Position = new Vector2(2.5f, currentY),
                Size = new Vector2(5.6f, 0.8f)
            });

            var sections = new (string name, int count, float hazardChance)[]
            {
                ("challenge_a", 4, 0.20f),
                ("challenge_b", 4, 0.30f),
                ("challenge_c", 5, 0.38f),
                ("rest", 2, 0.05f),
                ("challenge_d", 5, 0.48f),
                ("final_gauntlet", 6, 0.58f)
            };

            var hazardPool = GetHazards(levelId, worldId);
            foreach (var (sectionName, platformCount, chance) in sections)
            {
                for (var i = 0; i < platformCount; i++)
                {
                    cursorX += Range(rng, 2.4f, 3.8f);
                    currentY += Range(rng, -1.5f, 1.2f);
                    currentY = Mathf.Clamp(currentY, 1.8f, 6.8f);

                    var width = Range(rng, 2.8f, 5f);
                    var kind = rng.NextDouble() < 0.28 ? "moving" : "static";
                    layout.Platforms.Add(new PlatformSpawnData
                    {
                        Kind = kind,
                        Section = sectionName,
                        Position = new Vector2(cursorX, currentY),
                        Size = new Vector2(width, 0.7f),
                        MoveAxis = rng.NextDouble() < 0.5 ? "x" : "y",
                        MoveDistance = Range(rng, 0.9f, 2.1f),
                        MoveSpeed = Range(rng, 0.7f, 1.9f)
                    });

                    layout.Hoops.Add(new Vector2(cursorX + width * 0.4f, currentY + 1.2f));

                    if (rng.NextDouble() < chance)
                    {
                        var hazardType = hazardPool[rng.Next(hazardPool.Count)];
                        layout.Hazards.Add(BuildHazard(hazardType, cursorX + width * 0.45f, currentY, rng));
                    }
                }
            }

            layout.Exit = new Vector2(cursorX + 3.4f, currentY + 0.8f);
            if (tier == "mastery" && worldId == 9)
            {
                layout.Checkpoints.Add(new Vector2(cursorX * 0.52f, 3.4f));
            }
            else
            {
                layout.Checkpoints.Add(new Vector2(14f, 3.4f));
                layout.Checkpoints.Add(new Vector2(28f, 3.4f));
            }

            layout.Enemies.Add(new EnemySpawnData
            {
                Type = worldId % 2 == 0 ? "chaser" : "spider",
                Position = new Vector2(20f, 3.6f),
                From = new Vector2(19f, 3.6f),
                To = new Vector2(22f, 3.6f),
                Speed = 2f + (worldId * 0.25f)
            });
            layout.Powerups.Add(new PowerupSpawnData
            {
                Type = worldId == 5 ? "anti_gravity" : worldId == 3 ? "enlarge_shrink" : "speed",
                Position = new Vector2(26f, 4.8f),
                Duration = 4f + (worldId * 0.1f)
            });

            return layout;
        }

        private static HazardSpawnData BuildHazard(string hazardType, float x, float y, System.Random rng)
        {
            switch (hazardType)
            {
                case "spikes":
                    return new HazardSpawnData
                    {
                        Type = "spikes",
                        Position = new Vector2(x, y + 0.5f),
                        Size = new Vector2(Range(rng, 1.2f, 2.4f), 0.5f)
                    };
                case "lasers":
                    return new HazardSpawnData
                    {
                        Type = "laser",
                        From = new Vector2(x - 1.5f, y + 1.4f),
                        To = new Vector2(x + 1.5f, y + 1.4f),
                        Cycle = Range(rng, 1.2f, 2.4f),
                        Position = new Vector2(x, y + 1.4f),
                        Size = new Vector2(3f, 0.2f)
                    };
                case "gravity_zone":
                    return new HazardSpawnData
                    {
                        Type = "gravity_zone",
                        Position = new Vector2(x, y + 0.3f),
                        Size = new Vector2(3f, 2f),
                        Cycle = Range(rng, 0.35f, 1.8f)
                    };
                case "phase_wall":
                    return new HazardSpawnData
                    {
                        Type = "phase_wall",
                        Position = new Vector2(x, y + 0.4f),
                        Size = new Vector2(0.8f, 2.2f),
                        AllowedCore = rng.NextDouble() < 0.33 ? CoreType.Water : rng.NextDouble() < 0.5 ? CoreType.Fire : CoreType.Energy
                    };
                case "rotating_blade":
                    return new HazardSpawnData
                    {
                        Type = "rotating_blade",
                        Position = new Vector2(x, y + 0.8f),
                        Radius = Range(rng, 0.9f, 1.8f),
                        Speed = Range(rng, 1.4f, 3.5f),
                        Size = new Vector2(1f, 1f)
                    };
                case "collapsing_floor":
                    return new HazardSpawnData
                    {
                        Type = "collapse_trigger",
                        Position = new Vector2(x, y - 0.05f),
                        Size = new Vector2(2.4f, 0.35f)
                    };
                case "lava_flow":
                    return new HazardSpawnData
                    {
                        Type = "lava",
                        Position = new Vector2(x, y - 1.2f),
                        Size = new Vector2(2.8f, 0.6f)
                    };
                case "water_current":
                    return new HazardSpawnData
                    {
                        Type = "water_current",
                        Position = new Vector2(x, y + 0.2f),
                        Size = new Vector2(3.2f, 1.8f),
                        Cycle = Range(rng, 0.4f, 0.8f)
                    };
                default:
                    return new HazardSpawnData
                    {
                        Type = "spikes",
                        Position = new Vector2(x, y + 0.5f),
                        Size = new Vector2(1.6f, 0.5f)
                    };
            }
        }

        private static List<LevelMission> BuildMissions(int worldId, int levelId, string tier)
        {
            var missions = new List<LevelMission>
            {
                new LevelMission { Id = "complete", Description = "Reach the exit core.", Goal = 1f },
                new LevelMission { Id = "collect_hoops", Description = "Collect all target hoops.", Goal = GetHoopTarget(tier) }
            };

            if (levelId >= 12)
            {
                missions.Add(new LevelMission { Id = "no_death", Description = "Finish without dying.", Goal = 1f });
            }
            if (levelId >= 30)
            {
                missions.Add(new LevelMission { Id = "time_attack", Description = "Beat the par time.", Goal = GetParTime(tier) });
            }
            if (levelId >= 45)
            {
                missions.Add(new LevelMission { Id = "combo_chain", Description = "Reach combo streak of 8.", Goal = 8f });
            }
            if (worldId >= 7)
            {
                missions.Add(new LevelMission { Id = "mastery", Description = "No checkpoint clears x2.", Goal = 2f });
            }

            return missions;
        }

        private static string GetDifficultyTier(int levelId)
        {
            if (levelId <= 10) return "basic";
            if (levelId <= 30) return "hazard_intro";
            if (levelId <= 60) return "mechanic_combo";
            return "mastery";
        }

        private static float GetParTime(string tier)
        {
            switch (tier)
            {
                case "basic":
                    return 12f;
                case "hazard_intro":
                    return 16f;
                case "mechanic_combo":
                    return 22f;
                default:
                    return 28f;
            }
        }

        private static int GetHoopTarget(string tier)
        {
            switch (tier)
            {
                case "basic":
                    return 10;
                case "hazard_intro":
                    return 18;
                case "mechanic_combo":
                    return 27;
                default:
                    return 34;
            }
        }

        private static List<CoreType> GetAllowedCores(int levelId)
        {
            if (levelId < 10) return new List<CoreType> { CoreType.Water };
            if (levelId < 25) return new List<CoreType> { CoreType.Water, CoreType.Fire };
            if (levelId < 60) return new List<CoreType> { CoreType.Water, CoreType.Fire, CoreType.Energy };
            if (levelId < 80) return new List<CoreType> { CoreType.Fire, CoreType.Energy };
            return new List<CoreType> { CoreType.Water, CoreType.Fire, CoreType.Energy };
        }

        private static List<string> GetHazards(int levelId, int worldId)
        {
            var hazards = new List<string> { "spikes", "lasers" };
            if (levelId >= 20) hazards.Add("gravity_zone");
            if (levelId >= 30) hazards.Add("phase_wall");
            if (levelId >= 45) hazards.Add("rotating_blade");
            if (levelId >= 58) hazards.Add("collapsing_floor");
            if (worldId == 3 || worldId == 8) hazards.Add("water_current");
            if (worldId == 6 || worldId == 9) hazards.Add("lava_flow");
            return hazards;
        }

        private static float Range(System.Random rng, float min, float max)
        {
            return min + ((float)rng.NextDouble() * (max - min));
        }
    }
}
