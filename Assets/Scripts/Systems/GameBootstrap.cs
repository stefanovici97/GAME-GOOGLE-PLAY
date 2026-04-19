using System;
using BounceLegacy.Audio;
using BounceLegacy.Gameplay;
using BounceLegacy.Monetization;
using UnityEngine;
using UnityEngine.SceneManagement;

namespace BounceLegacy.Systems
{
    /// <summary>
    /// Creates and persists core runtime services.
    /// </summary>
    public sealed class GameBootstrap : MonoBehaviour
    {
        private static GameBootstrap _instance;
        private static bool _created;

        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.BeforeSceneLoad)]
        private static void EnsureBootstrap()
        {
            if (_created)
            {
                return;
            }

            var root = new GameObject("GameBootstrap");
            DontDestroyOnLoad(root);
            _instance = root.AddComponent<GameBootstrap>();
            _created = true;
        }

        private void Awake()
        {
            if (_instance != null && _instance != this)
            {
                Destroy(gameObject);
                return;
            }

            _instance = this;
            DontDestroyOnLoad(gameObject);

            EnsureService<GameStateService>();
            EnsureService<LevelCatalogService>();
            EnsureService<GameRunContext>();
            EnsureService<AudioService>();
            EnsureService<AdManager>();
            EnsureService<IapManager>();
            EnsureService<LeaderboardService>();
            _ = EnsureTagExists("Player");

            SceneManager.sceneLoaded += OnSceneLoaded;
        }

        private void OnDestroy()
        {
            SceneManager.sceneLoaded -= OnSceneLoaded;
        }

        private T EnsureService<T>() where T : Component
        {
            T service = GetComponent<T>();
            if (service == null)
            {
                service = gameObject.AddComponent<T>();
            }

            return service;
        }

        private static void OnSceneLoaded(Scene scene, LoadSceneMode mode)
        {
            if (scene.name == "MainMenu")
            {
                AudioService.Instance?.PlayMenuMusic();
            }
            else
            {
                AudioService.Instance?.PlayGameMusic();
            }
        }

        private static bool EnsureTagExists(string tagName)
        {
            try
            {
                _ = GameObject.FindGameObjectWithTag(tagName);
                return true;
            }
            catch (UnityException)
            {
                Debug.LogWarning($"[GameBootstrap] Tag '{tagName}' is not defined in TagManager.");
                return false;
            }
        }
    }
}
