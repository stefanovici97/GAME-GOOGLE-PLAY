using System;
using System.Collections.Generic;
using BounceLegacy.Data;
using BounceLegacy.Utilities;
using UnityEngine;

namespace BounceLegacy.Systems
{
    public sealed class GameStateService : MonoBehaviour
    {
        private const string SaveFileName = "bounce_legacy_save.json";
        private const int PerfectBonusCoins = 15;
        private const int BaseClearCoins = 10;

        private static GameStateService _instance;

        private readonly List<SkinDefinition> _skinCatalog = new()
        {
            new SkinDefinition("default_water", "Water Core", CoreType.Water, 0, 1),
            new SkinDefinition("default_fire", "Fire Core", CoreType.Fire, 0, 8),
            new SkinDefinition("default_energy", "Energy Core", CoreType.Energy, 0, 18),
            new SkinDefinition("ice_core", "Ice Core", CoreType.Water, 99, 28),
            new SkinDefinition("plasma_core", "Plasma Core", CoreType.Energy, 99, 42),
            new SkinDefinition("gold_core", "Gold Core", CoreType.Fire, 99, 100),
            new SkinDefinition("glitch_core", "Glitch Core", CoreType.Energy, 149, 65),
            new SkinDefinition("golden_ball", "Golden Ball", CoreType.Fire, 99, 100),
            new SkinDefinition("crystal_ball", "Crystal Ball", CoreType.Water, 99, 40),
            new SkinDefinition("flame_ball", "Flame Ball", CoreType.Fire, 99, 50),
            new SkinDefinition("galaxy_ball", "Galaxy Ball", CoreType.Energy, 99, 70),
            new SkinDefinition("retro_ball", "Retro Ball", CoreType.Water, 99, 30)
        };

        public static GameStateService Instance => _instance;

        public event Action SaveChanged;
        public event Action SettingsChanged;

        public SaveData Save { get; private set; } = SaveData.CreateDefault();
        public int SelectedLevelId { get; private set; } = 1;

        private void Awake()
        {
            if (_instance != null && _instance != this)
            {
                Destroy(gameObject);
                return;
            }

            _instance = this;
            DontDestroyOnLoad(gameObject);
            Load();
            RefreshDailyMissions();
        }

        public IReadOnlyList<SkinDefinition> GetSkinCatalog()
        {
            return _skinCatalog;
        }

        public string GetSavePath()
        {
            return System.IO.Path.Combine(Application.persistentDataPath, SaveFileName);
        }

        public void Load()
        {
            Save = JsonFile.ReadOrDefault(GetSavePath(), SaveData.CreateDefault());
            Save.Sanitize();
            EnsureUnlockedSkinsByProgress();
            SaveChanged?.Invoke();
        }

        public void SaveGame()
        {
            JsonFile.Write(GetSavePath(), Save);
            SaveChanged?.Invoke();
        }

        public int GetHighestUnlockedLevel()
        {
            return Mathf.Clamp(Save.highestUnlockedLevel, 1, LevelCatalogService.TotalLevels);
        }

        public bool IsLevelUnlocked(int levelId)
        {
            return levelId <= GetHighestUnlockedLevel();
        }

        public void SetSelectedLevel(int levelId)
        {
            SelectedLevelId = Mathf.Clamp(levelId, 1, LevelCatalogService.TotalLevels);
        }

        public CoreType GetSelectedCore()
        {
            return Save.selectedCore;
        }

        public void SetSelectedCore(CoreType core)
        {
            Save.selectedCore = core;
            SaveGame();
        }

        public int CompleteLevel(int levelId, float clearTimeSeconds, bool perfect, int coinsReward = BaseClearCoins)
        {
            Save.MarkCompleted(levelId);
            Save.SetBestTime(levelId, clearTimeSeconds);

            if (perfect)
            {
                Save.MarkPerfect(levelId);
                AddCoins(PerfectBonusCoins);
            }

            AddCoins(coinsReward);
            Save.highestUnlockedLevel = Mathf.Clamp(
                Mathf.Max(Save.highestUnlockedLevel, levelId + 1),
                1,
                LevelCatalogService.TotalLevels);
            EnsureUnlockedSkinsByProgress();
            SaveGame();
            return Save.highestUnlockedLevel;
        }

        public void RegisterDeath()
        {
            Save.deaths += 1;
            SaveGame();
        }

        public void AddCoins(int amount)
        {
            Save.coins = Mathf.Max(0, Save.coins + amount);
        }

        public bool SpendCoins(int amount)
        {
            if (Save.coins < amount)
            {
                return false;
            }

            Save.coins -= amount;
            SaveGame();
            return true;
        }

        public void AddCurrency(string currencyId, int amount)
        {
            switch (currencyId)
            {
                case "time_crystals":
                    Save.timeCrystals = Mathf.Max(0, Save.timeCrystals + amount);
                    break;
                case "coins":
                    AddCoins(amount);
                    break;
            }
        }

        public bool HasSkin(string skinId)
        {
            return Save.ownedSkins.Contains(skinId);
        }

        public void UnlockSkin(string skinId)
        {
            if (Save.ownedSkins.Contains(skinId))
            {
                return;
            }

            Save.ownedSkins.Add(skinId);
            SaveGame();
        }

        public bool EquipSkin(string skinId)
        {
            if (!HasSkin(skinId))
            {
                return false;
            }

            Save.selectedSkin = skinId;
            SaveGame();
            return true;
        }

        public bool BuySkin(string skinId)
        {
            SkinDefinition skin = _skinCatalog.Find(s => s.id == skinId);
            if (skin == null)
            {
                return false;
            }

            if (HasSkin(skinId))
            {
                return true;
            }

            if (skin.priceCoins > 0 && !SpendCoins(skin.priceCoins))
            {
                return false;
            }

            Save.ownedSkins.Add(skinId);
            SaveGame();
            return true;
        }

        public float GetMusicVolume()
        {
            return Mathf.Clamp01(Save.settings.musicVolume);
        }

        public float GetSfxVolume()
        {
            return Mathf.Clamp01(Save.settings.sfxVolume);
        }

        public void SetMusicVolume(float value)
        {
            Save.settings.musicVolume = Mathf.Clamp01(value);
            SaveGame();
            SettingsChanged?.Invoke();
        }

        public void SetSfxVolume(float value)
        {
            Save.settings.sfxVolume = Mathf.Clamp01(value);
            SaveGame();
            SettingsChanged?.Invoke();
        }

        public bool GetVibrationEnabled()
        {
            return Save.settings.vibration;
        }

        public bool GetScreenShakeEnabled()
        {
            return Save.settings.screenShake;
        }

        public bool GetAssistModeEnabled()
        {
            return Save.settings.assistMode;
        }

        public bool GetBoolSetting(string key, bool fallback)
        {
            return key switch
            {
                "vibration" => Save.settings.vibration,
                "motion_blur" => Save.settings.motionBlur,
                "screen_shake" => Save.settings.screenShake,
                "show_damage_flash" => Save.settings.showDamageFlash,
                "assist_mode" => Save.settings.assistMode,
                _ => fallback
            };
        }

        public void SetVibration(bool value) => SetBoolSetting("vibration", value);
        public void SetScreenShake(bool value) => SetBoolSetting("screen_shake", value);
        public void SetAssistMode(bool value) => SetBoolSetting("assist_mode", value);

        public void SetBoolSetting(string key, bool value)
        {
            switch (key)
            {
                case "vibration":
                    Save.settings.vibration = value;
                    break;
                case "motion_blur":
                    Save.settings.motionBlur = value;
                    break;
                case "screen_shake":
                    Save.settings.screenShake = value;
                    break;
                case "show_damage_flash":
                    Save.settings.showDamageFlash = value;
                    break;
                case "assist_mode":
                    Save.settings.assistMode = value;
                    Save.assistModeEnabled = value;
                    break;
            }

            SaveGame();
            SettingsChanged?.Invoke();
        }

        public void SetCombo(int combo)
        {
            Save.session.activeCombo = Mathf.Max(0, combo);
            Save.session.bestCombo = Mathf.Max(Save.session.bestCombo, Save.session.activeCombo);
        }

        public void ResetRunCounters()
        {
            Save.session.activeCombo = 0;
            Save.session.bestCombo = 0;
        }

        public void ResetProgress()
        {
            Save = SaveData.CreateDefault();
            EnsureUnlockedSkinsByProgress();
            SaveGame();
            SettingsChanged?.Invoke();
        }

        private void EnsureUnlockedSkinsByProgress()
        {
            int highest = GetHighestUnlockedLevel();
            foreach (SkinDefinition skin in _skinCatalog)
            {
                if (highest >= skin.unlockLevel && !Save.ownedSkins.Contains(skin.id))
                {
                    Save.ownedSkins.Add(skin.id);
                }
            }
        }

        private void RefreshDailyMissions()
        {
            string today = DateTime.UtcNow.ToString("yyyy-MM-dd");
            if (Save.session.lastDailyStamp == today)
            {
                return;
            }

            Save.session.lastDailyStamp = today;
            Save.missionProgress.Clear();
            SaveGame();
        }
    }
}
