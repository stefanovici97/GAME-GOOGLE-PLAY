using System.Collections.Generic;
using BounceLegacy.Systems;
using UnityEngine;

namespace BounceLegacy.Audio
{
    public sealed class AudioService : MonoBehaviour
    {
        public static AudioService Instance { get; private set; }

        public const string MusicMenu = "Audio/music_loop";
        public const string MusicGameplay = "Audio/music_loop";
        public const string SfxJump = "Audio/jump";
        public const string SfxImpact = "Audio/impact";
        public const string SfxFail = "Audio/fail";
        public const string SfxCollect = "Audio/collect";
        public const string SfxAbilityWater = "Audio/ability_water";
        public const string SfxAbilityFire = "Audio/ability_fire";
        public const string SfxAbilityEnergy = "Audio/ability_energy";

        private const int PoolSize = 12;

        private readonly Dictionary<string, AudioClip> _cache = new();
        private readonly List<AudioSource> _sfxPool = new();
        private AudioSource _musicSource;
        private string _activeMusicPath = string.Empty;

        private void Awake()
        {
            if (Instance != null && Instance != this)
            {
                Destroy(gameObject);
                return;
            }

            Instance = this;
            DontDestroyOnLoad(gameObject);
            BuildAudioSources();
            PrimeCache();
            RefreshVolumes();
        }

        private void OnEnable()
        {
            if (GameStateService.Instance != null)
            {
                GameStateService.Instance.SettingsChanged += RefreshVolumes;
            }
        }

        private void OnDisable()
        {
            if (GameStateService.Instance != null)
            {
                GameStateService.Instance.SettingsChanged -= RefreshVolumes;
            }
        }

        public void PlayMenuMusic() => PlayMusic(MusicMenu, true);
        public void PlayGameMusic() => PlayMusic(MusicGameplay, true);

        public void StopMusic()
        {
            if (_musicSource == null)
            {
                return;
            }

            _musicSource.Stop();
            _activeMusicPath = string.Empty;
        }

        public void PlayJump(float pitch = 1f) => PlaySfx(SfxJump, 1f, pitch);
        public void PlayImpact(float intensity = 1f) => PlaySfx(SfxImpact, Mathf.Lerp(0.7f, 1.2f, Mathf.Clamp01(intensity)), 1f);
        public void PlayFail() => PlaySfx(SfxFail);
        public void PlayCollect() => PlaySfx(SfxCollect);
        public void PlayAbilityWater() => PlaySfx(SfxAbilityWater);
        public void PlayAbilityFire() => PlaySfx(SfxAbilityFire);
        public void PlayAbilityEnergy() => PlaySfx(SfxAbilityEnergy);

        public void PlayMusic(string resourcePath, bool looped = true)
        {
            if (_musicSource == null || string.IsNullOrWhiteSpace(resourcePath))
            {
                return;
            }

            AudioClip clip = GetClip(resourcePath);
            if (clip == null)
            {
                return;
            }

            bool restart = _activeMusicPath != resourcePath;
            _activeMusicPath = resourcePath;
            _musicSource.loop = looped;
            _musicSource.clip = clip;
            if (restart || !_musicSource.isPlaying)
            {
                _musicSource.Play();
            }
        }

        public void PlaySfx(string resourcePath, float volumeScale = 1f, float pitch = 1f)
        {
            if (string.IsNullOrWhiteSpace(resourcePath))
            {
                return;
            }

            AudioClip clip = GetClip(resourcePath);
            if (clip == null)
            {
                return;
            }

            AudioSource source = TakeSfxSource();
            if (source == null)
            {
                return;
            }

            float setting = GameStateService.Instance != null ? GameStateService.Instance.GetSfxVolume() : 0.9f;
            source.clip = clip;
            source.pitch = Mathf.Clamp(pitch, 0.5f, 2f);
            source.volume = Mathf.Clamp01(setting * volumeScale);
            source.Play();
        }

        public void RefreshVolumes()
        {
            float music = GameStateService.Instance != null ? GameStateService.Instance.GetMusicVolume() : 0.75f;
            float sfx = GameStateService.Instance != null ? GameStateService.Instance.GetSfxVolume() : 0.9f;

            if (_musicSource != null)
            {
                _musicSource.volume = Mathf.Clamp01(music);
            }

            foreach (AudioSource source in _sfxPool)
            {
                if (source != null && !source.isPlaying)
                {
                    source.volume = Mathf.Clamp01(sfx);
                }
            }
        }

        private void BuildAudioSources()
        {
            _musicSource = gameObject.AddComponent<AudioSource>();
            _musicSource.playOnAwake = false;
            _musicSource.loop = true;
            _musicSource.spatialBlend = 0f;

            for (int i = 0; i < PoolSize; i++)
            {
                AudioSource source = gameObject.AddComponent<AudioSource>();
                source.playOnAwake = false;
                source.spatialBlend = 0f;
                _sfxPool.Add(source);
            }
        }

        private void PrimeCache()
        {
            string[] paths =
            {
                MusicMenu,
                MusicGameplay,
                SfxJump,
                SfxImpact,
                SfxFail,
                SfxCollect,
                SfxAbilityWater,
                SfxAbilityFire,
                SfxAbilityEnergy
            };

            foreach (string path in paths)
            {
                _ = GetClip(path);
            }
        }

        private AudioSource TakeSfxSource()
        {
            foreach (AudioSource source in _sfxPool)
            {
                if (source != null && !source.isPlaying)
                {
                    return source;
                }
            }

            return _sfxPool.Count > 0 ? _sfxPool[0] : _musicSource;
        }

        private AudioClip GetClip(string path)
        {
            if (_cache.TryGetValue(path, out AudioClip clip))
            {
                return clip;
            }

            clip = Resources.Load<AudioClip>(path);
            if (clip != null)
            {
                _cache[path] = clip;
            }
            return clip;
        }
    }
}
