using System;
using UnityEngine;

namespace BounceLegacy.Monetization
{
    /// <summary>
    /// Production seam for Google Play Games Services integration.
    /// Replace internals with plugin calls.
    /// </summary>
    public sealed class GooglePlayGamesBridge : MonoBehaviour
    {
        private bool _ready;

        public void Initialize(Action onReady, Action onFallback)
        {
            // TODO: real Play Games sign-in / init.
            _ready = true;
            onReady?.Invoke();
        }

        public void SubmitScore(string board, string key, float score)
        {
            if (!_ready)
            {
                return;
            }

            // TODO: real score submit.
            Debug.Log($"[GooglePlayGamesBridge] submit {board}/{key}:{score}");
        }

        public void GetBestScore(string board, string key, Action<float> onResult)
        {
            if (!_ready)
            {
                onResult?.Invoke(-1f);
                return;
            }

            // TODO: real best score query.
            onResult?.Invoke(-1f);
        }
    }
}
