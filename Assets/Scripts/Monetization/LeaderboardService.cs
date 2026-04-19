using System;
using System.Collections.Generic;
using UnityEngine;

namespace BounceLegacy.Monetization
{
    public sealed class LeaderboardService : MonoBehaviour
    {
        public static LeaderboardService Instance { get; private set; }

        private readonly Dictionary<string, Dictionary<string, float>> _fallbackScores = new();
        private GooglePlayGamesBridge _bridge;

        private void Awake()
        {
            if (Instance != null && Instance != this)
            {
                Destroy(gameObject);
                return;
            }

            Instance = this;
            DontDestroyOnLoad(gameObject);
            _bridge = GetComponent<GooglePlayGamesBridge>() ?? gameObject.AddComponent<GooglePlayGamesBridge>();
            _bridge.Initialize(() => { }, () => { });
        }

        public void SubmitScore(string board, string key, float score)
        {
            _bridge.SubmitScore(board, key, score);

            if (!_fallbackScores.TryGetValue(board, out Dictionary<string, float> boardScores))
            {
                boardScores = new Dictionary<string, float>();
                _fallbackScores[board] = boardScores;
            }

            if (!boardScores.TryGetValue(key, out float best) || score < best)
            {
                boardScores[key] = score;
            }
        }

        public void GetBestScore(string board, string key, Action<float> onResult)
        {
            _bridge.GetBestScore(board, key, remoteScore =>
            {
                if (remoteScore >= 0f)
                {
                    onResult?.Invoke(remoteScore);
                    return;
                }

                if (_fallbackScores.TryGetValue(board, out Dictionary<string, float> boardScores) &&
                    boardScores.TryGetValue(key, out float localBest))
                {
                    onResult?.Invoke(localBest);
                    return;
                }

                onResult?.Invoke(-1f);
            });
        }
    }
}
