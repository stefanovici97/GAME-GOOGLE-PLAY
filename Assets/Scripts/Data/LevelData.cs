using System;
using System.Collections.Generic;
using UnityEngine;

namespace BounceLegacy.Data
{
    [Serializable]
    public sealed class LevelData
    {
        public int Id;
        public string Name = "Level";
        public int WorldId;
        public string WorldName = "World";
        public string Biome = "NEON_VOID";
        public string Tier = "basic";
        public float ParTimeSeconds = 16f;
        public int HoopTarget = 10;
        public float CheckpointIntervalSeconds = 40f;
        public List<CoreType> AllowedCores = new();
        public List<string> HazardPool = new();
        public LevelLayout Layout = new();
        public List<LevelMission> Missions = new();
        public bool HasSecretExit;
        public bool UnlocksChallengeLevel;
        public bool UnlocksNostalgiaLevel;
    }

    [Serializable]
    public sealed class LevelMission
    {
        public string Id = "complete";
        public string Description = "Reach the exit.";
        public float Goal = 1f;
    }

    [Serializable]
    public sealed class LevelLayout
    {
        public Vector2 Spawn = new(0f, 3.2f);
        public Vector2 Exit = new(46f, 4f);
        public float TrackLength = 52f;
        public List<PlatformSpawnData> Platforms = new();
        public List<HazardSpawnData> Hazards = new();
        public List<EnemySpawnData> Enemies = new();
        public List<PowerupSpawnData> Powerups = new();
        public List<Vector2> Hoops = new();
        public List<Vector2> Checkpoints = new();
    }

    [Serializable]
    public sealed class PlatformSpawnData
    {
        public string Kind = "static";
        public string Section = "challenge";
        public Vector2 Position;
        public Vector2 Size = new(4.5f, 0.6f);
        public string MoveAxis = "x";
        public float MoveDistance = 1.2f;
        public float MoveSpeed = 1f;
    }

    [Serializable]
    public sealed class HazardSpawnData
    {
        public string Type = "spikes";
        public Vector2 Position;
        public Vector2 Size = new(1.6f, 0.6f);
        public Vector2 From;
        public Vector2 To;
        public float Cycle = 1.6f;
        public CoreType AllowedCore = CoreType.Water;
        public float Radius = 2f;
        public float Speed = 2.2f;
    }

    [Serializable]
    public sealed class EnemySpawnData
    {
        public string Type = "spider";
        public Vector2 Position;
        public Vector2 From;
        public Vector2 To;
        public float Speed = 2.5f;
    }

    [Serializable]
    public sealed class PowerupSpawnData
    {
        public string Type = "speed";
        public Vector2 Position;
        public float Duration = 4f;
    }

    [Serializable]
    public sealed class RunResult
    {
        public int LevelId;
        public float Time;
        public int Deaths;
        public int HoopsCollected;
        public CoreType Core;
        public int BestCombo;
    }
}
