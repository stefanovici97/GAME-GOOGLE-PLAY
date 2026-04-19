using System;
using System.Collections.Generic;
using UnityEngine;

namespace BounceLegacy.Monetization
{
    /// <summary>
    /// Wiring seam for Google Play Billing / Unity IAP.
    /// Current implementation is a safe mock fallback.
    /// </summary>
    public sealed class GooglePlayBillingBridge : MonoBehaviour
    {
        private bool _isReady;

        public void Initialize(Action onReady, Action onFallback)
        {
            // Replace with production billing SDK bootstrap.
            _isReady = true;
            onReady?.Invoke();
            if (!_isReady)
            {
                onFallback?.Invoke();
            }
        }

        public void QueryProducts(List<string> productIds, Action<Dictionary<string, string>> onSuccess, Action<string> onError)
        {
            if (!_isReady)
            {
                onError?.Invoke("billing_not_ready");
                return;
            }

            var prices = new Dictionary<string, string>();
            for (int i = 0; i < productIds.Count; i++)
            {
                prices[productIds[i]] = "$0.99";
            }
            onSuccess?.Invoke(prices);
        }

        public void RequestPurchase(string productId, Action<string> onSuccess, Action<string> onError)
        {
            if (!_isReady)
            {
                onError?.Invoke(productId);
                return;
            }

            onSuccess?.Invoke(productId);
        }

        public void RestorePurchases(Func<string, bool> onRestoreGrant)
        {
            if (!_isReady || onRestoreGrant == null)
            {
                return;
            }

            // Hook actual owned products here.
            _ = onRestoreGrant.Invoke(IapManager.ProductRemoveAds);
        }
    }
}
