using System;
using System.Collections.Generic;
using BounceLegacy.Systems;
using UnityEngine;

namespace BounceLegacy.Monetization
{
    public sealed class IapManager : MonoBehaviour
    {
        public const string ProductRemoveAds = "remove_ads_299";
        public const string ProductAssistMode = "assist_mode_299";
        public const string ProductSeasonPass = "season_pass_499";
        public const string ProductLifeRefill = "life_refill_099";
        public const string ProductInfiniteLives24h = "infinite_lives_24h_199";
        public const string ProductLevelSkipToken = "level_skip_099";
        public const string ProductTimeCrystalPack = "time_crystal_pack_199";

        private static readonly Dictionary<string, string> SkinProductMap = new()
        {
            { "golden_ball", "skin_gold_099" },
            { "crystal_ball", "skin_crystal_099" },
            { "flame_ball", "skin_flame_099" },
            { "galaxy_ball", "skin_galaxy_099" },
            { "retro_ball", "skin_retro_099" }
        };

        public static IapManager Instance { get; private set; } = null!;

        public event Action<string>? PurchaseCompleted;
        public event Action<string>? PurchaseFailed;
        public event Action<string>? BillingProviderChanged;

        private GooglePlayBillingBridge? _billingBridge;
        private bool _queriedProducts;

        private void Awake()
        {
            if (Instance != null && Instance != this)
            {
                Destroy(gameObject);
                return;
            }

            Instance = this;
            DontDestroyOnLoad(gameObject);

            _billingBridge = GetComponent<GooglePlayBillingBridge>();
            if (_billingBridge == null)
            {
                _billingBridge = gameObject.AddComponent<GooglePlayBillingBridge>();
            }

            _billingBridge.Initialize(
                onReady: () =>
                {
                    BillingProviderChanged?.Invoke("google_play_billing");
                    QueryProducts();
                },
                onFallback: () =>
                {
                    _billingBridge = null;
                    BillingProviderChanged?.Invoke("mock");
                });
        }

        public List<string> GetAllProductIds()
        {
            var ids = new List<string>
            {
                ProductRemoveAds,
                ProductAssistMode,
                ProductSeasonPass,
                ProductLifeRefill,
                ProductInfiniteLives24h,
                ProductLevelSkipToken,
                ProductTimeCrystalPack
            };
            ids.AddRange(SkinProductMap.Values);
            return ids;
        }

        public void QueryProducts()
        {
            if (_queriedProducts || _billingBridge == null)
            {
                return;
            }

            _queriedProducts = true;
            _billingBridge.QueryProducts(GetAllProductIds(), _ => { }, _ => { });
        }

        public void RestorePurchases()
        {
            if (_billingBridge == null)
            {
                BillingProviderChanged?.Invoke("mock");
                return;
            }
            _billingBridge.RestorePurchases(ApplyGrant);
        }

        public void Purchase(string productId)
        {
            if (_billingBridge != null)
            {
                _billingBridge.RequestPurchase(productId, OnStorePurchaseSuccess, OnStorePurchaseFailed);
                return;
            }

            if (ApplyGrant(productId))
            {
                PurchaseCompleted?.Invoke(productId);
            }
            else
            {
                PurchaseFailed?.Invoke(productId);
            }
        }

        private void OnStorePurchaseSuccess(string productId)
        {
            if (ApplyGrant(productId))
            {
                PurchaseCompleted?.Invoke(productId);
            }
            else
            {
                PurchaseFailed?.Invoke(productId);
            }
        }

        private void OnStorePurchaseFailed(string productId)
        {
            PurchaseFailed?.Invoke(productId);
        }

        private bool ApplyGrant(string productId)
        {
            var state = GameStateService.Instance;
            if (state == null)
            {
                return false;
            }

            switch (productId)
            {
                case ProductRemoveAds:
                    state.Save.hasRemoveAds = true;
                    state.SaveGame();
                    return true;
                case ProductAssistMode:
                    state.Save.assistModeEnabled = true;
                    state.Save.settings.assistMode = true;
                    state.SaveGame();
                    return true;
                case ProductSeasonPass:
                    state.Save.seasonPass.active = true;
                    state.Save.seasonPass.tier = Mathf.Max(1, state.Save.seasonPass.tier);
                    state.SaveGame();
                    return true;
                case ProductLifeRefill:
                    state.Save.utilityInventory.lifeRefill += 5;
                    state.SaveGame();
                    return true;
                case ProductInfiniteLives24h:
                    state.Save.utilityInventory.infiniteLivesMinutes += 24 * 60;
                    state.SaveGame();
                    return true;
                case ProductLevelSkipToken:
                    state.Save.utilityInventory.levelSkipToken += 1;
                    state.SaveGame();
                    return true;
                case ProductTimeCrystalPack:
                    state.AddCurrency("time_crystals", 50);
                    state.SaveGame();
                    return true;
            }

            foreach (KeyValuePair<string, string> pair in SkinProductMap)
            {
                if (pair.Value != productId)
                {
                    continue;
                }

                state.UnlockSkin(pair.Key);
                return true;
            }

            return false;
        }
    }
}
