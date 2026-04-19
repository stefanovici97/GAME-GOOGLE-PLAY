using System;
using System.Collections.Generic;
using BounceLegacy.Data;
using UnityEngine;

namespace BounceLegacy.Systems
{
    [Serializable]
    public sealed class SaveData
    {
        public int version = 1;
        public int highestUnlockedLevel = 1;
        public CoreType selectedCore = CoreType.Water;
        public string selectedSkin = "default_water";
        public List<string> ownedSkins = new() { "default_water", "default_fire", "default_energy" };

        public List<LevelBestTimeRecord> levelBestTimes = new();
        public List<int> completedLevels = new();
        public List<int> perfectLevels = new();

        public int deaths;
        public int coins = 120;
        public int timeCrystals;
        public bool hasRemoveAds;
        public bool assistModeEnabled;

        public SettingsData settings = new();
        public SeasonPassData seasonPass = new();
        public UtilityInventoryData utilityInventory = new();
        public SessionData session = new();
        public Dictionary<string, float> missionProgress = new();

        public static SaveData CreateDefault() => new();

        public float GetBestTime(int levelId)
        {
            foreach (var record in levelBestTimes)
            {
                if (record.levelId == levelId)
                {
                    return record.time;
                }
            }
            return -1f;
        }

        public void SetBestTime(int levelId, float clearTime)
        {
            foreach (var record in levelBestTimes)
            {
                if (record.levelId != levelId)
                {
                    continue;
                }

                if (clearTime < record.time)
                {
                    record.time = clearTime;
                }
                return;
            }

            levelBestTimes.Add(new LevelBestTimeRecord
            {
                levelId = levelId,
                time = clearTime
            });
        }

        public void MarkCompleted(int levelId)
        {
            if (!completedLevels.Contains(levelId))
            {
                completedLevels.Add(levelId);
            }
        }

        public void MarkPerfect(int levelId)
        {
            if (!perfectLevels.Contains(levelId))
            {
                perfectLevels.Add(levelId);
            }
        }

        public void Sanitize()
        {
            version = Mathf.Max(1, version);
            highestUnlockedLevel = Mathf.Clamp(highestUnlockedLevel, 1, LevelCatalogService.TotalLevels);
            coins = Mathf.Max(0, coins);
            timeCrystals = Mathf.Max(0, timeCrystals);
            deaths = Mathf.Max(0, deaths);
            selectedSkin = string.IsNullOrWhiteSpace(selectedSkin) ? "default_water" : selectedSkin;

            if (ownedSkins == null || ownedSkins.Count == 0)
            {
                ownedSkins = new List<string> { "default_water", "default_fire", "default_energy" };
            }

            settings ??= new SettingsData();
            seasonPass ??= new SeasonPassData();
            utilityInventory ??= new UtilityInventoryData();
            session ??= new SessionData();
            missionProgress ??= new Dictionary<string, float>();
            levelBestTimes ??= new List<LevelBestTimeRecord>();
            completedLevels ??= new List<int>();
            perfectLevels ??= new List<int>();
        }
    }

    [Serializable]
    public sealed class LevelBestTimeRecord
    {
        public int levelId;
        public float time;
    }

    [Serializable]
    public sealed class SettingsData
    {
        [Range(0f, 1f)] public float musicVolume = 0.75f;
        [Range(0f, 1f)] public float sfxVolume = 0.9f;
        public bool vibration = true;
        public bool motionBlur = true;
        public bool screenShake = true;
        public bool showDamageFlash = true;
        public bool assistMode;
    }

    [Serializable]
    public sealed class SeasonPassData
    {
        public bool active;
        public int tier;
        public int xp;
        public string seasonId = "S1";
    }

    [Serializable]
    public sealed class UtilityInventoryData
    {
        public int lifeRefill;
        public int infiniteLivesMinutes;
        public int levelSkipToken;
        public int timeCrystalPack;
    }

    [Serializable]
    public sealed class SessionData
    {
        public string lastDailyStamp = "";
        public int runsToday;
        public int activeCombo;
        public int bestCombo;
    }
}
