using System;
using UnityEngine;

namespace BounceLegacy.Monetization
{
    /// <summary>
    /// Rewarded/interstitial facade with mock provider fallback.
    /// Replace MockAdBridge with a real mediation SDK adapter.
    /// </summary>
    public sealed class AdManager : MonoBehaviour
    {
        public enum RewardType
        {
            Continue,
            Checkpoint
        }

        public static AdManager Instance { get; private set; }

        public event Action<string> RewardGranted;
        public event Action InterstitialShown;
        public event Action<string> ProviderChanged;

        [SerializeField] private int interstitialEveryFailures = 4;

        private int _failuresSinceInterstitial;
        private IAdBridge _bridge;

        private void Awake()
        {
            if (Instance != null && Instance != this)
            {
                Destroy(gameObject);
                return;
            }

            Instance = this;
            DontDestroyOnLoad(gameObject);
            InitializeBridge();
        }

        public void RegisterFailure(bool removeAdsOwned)
        {
            if (removeAdsOwned)
            {
                return;
            }

            _failuresSinceInterstitial += 1;
            if (_failuresSinceInterstitial >= interstitialEveryFailures)
            {
                ShowInterstitial(removeAdsOwned);
            }
        }

        public void ShowInterstitial(bool removeAdsOwned)
        {
            _failuresSinceInterstitial = 0;
            if (removeAdsOwned)
            {
                return;
            }

            _bridge.ShowInterstitial();
            InterstitialShown?.Invoke();
        }

        public void ShowRewarded(RewardType rewardType)
        {
            string rewardId = rewardType switch
            {
                RewardType.Continue => "continue_after_death",
                RewardType.Checkpoint => "checkpoint_unlock",
                _ => "unknown_reward"
            };

            _bridge.ShowRewarded(rewardId, () => RewardGranted?.Invoke(rewardId));
        }

        private void InitializeBridge()
        {
            _bridge = new MockAdBridge();
            _bridge.Initialize();
            ProviderChanged?.Invoke(_bridge.ProviderId);
        }

        private interface IAdBridge
        {
            string ProviderId { get; }
            void Initialize();
            void ShowInterstitial();
            void ShowRewarded(string rewardId, Action onRewarded);
        }

        private sealed class MockAdBridge : IAdBridge
        {
            public string ProviderId => "mock";

            public void Initialize()
            {
                Debug.Log("[AdManager] Mock bridge initialized.");
            }

            public void ShowInterstitial()
            {
                Debug.Log("[AdManager] Mock interstitial shown.");
            }

            public void ShowRewarded(string rewardId, Action onRewarded)
            {
                Debug.Log($"[AdManager] Mock rewarded shown for {rewardId}");
                onRewarded?.Invoke();
            }
        }
    }
}
