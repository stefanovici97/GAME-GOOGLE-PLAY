using BounceLegacy.Audio;
using BounceLegacy.Systems;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.UI;

namespace BounceLegacy.UI
{
    public sealed class MainMenuController : MonoBehaviour
    {
        [SerializeField] private string gameSceneName = "Game";
        [SerializeField] private Text statusText;
        [SerializeField] private Text coinsText;
        [SerializeField] private Button playButton;
        [SerializeField] private Button nextLevelButton;
        [SerializeField] private Button previousLevelButton;

        private void Start()
        {
            AudioService.Instance?.PlayMenuMusic();

            if (playButton != null)
            {
                playButton.onClick.AddListener(OnPlayPressed);
            }
            if (nextLevelButton != null)
            {
                nextLevelButton.onClick.AddListener(SelectNextLevel);
            }
            if (previousLevelButton != null)
            {
                previousLevelButton.onClick.AddListener(SelectPreviousLevel);
            }

            Refresh();
        }

        private void OnDestroy()
        {
            if (playButton != null)
            {
                playButton.onClick.RemoveListener(OnPlayPressed);
            }
            if (nextLevelButton != null)
            {
                nextLevelButton.onClick.RemoveListener(SelectNextLevel);
            }
            if (previousLevelButton != null)
            {
                previousLevelButton.onClick.RemoveListener(SelectPreviousLevel);
            }
        }

        public static void LoadLevel(int levelId)
        {
            var state = GameStateService.Instance;
            if (state != null)
            {
                state.SetSelectedLevel(levelId);
            }
            SceneManager.LoadScene("Game");
        }

        private void OnPlayPressed()
        {
            SceneManager.LoadScene(gameSceneName);
        }

        private void SelectNextLevel()
        {
            var state = GameStateService.Instance;
            if (state == null)
            {
                return;
            }

            var current = Mathf.Clamp(state.SelectedLevelId, 1, state.GetHighestUnlockedLevel());
            current = Mathf.Clamp(current + 1, 1, state.GetHighestUnlockedLevel());
            state.SetSelectedLevel(current);
            Refresh();
        }

        private void SelectPreviousLevel()
        {
            var state = GameStateService.Instance;
            if (state == null)
            {
                return;
            }

            var current = Mathf.Clamp(state.SelectedLevelId, 1, state.GetHighestUnlockedLevel());
            current = Mathf.Clamp(current - 1, 1, state.GetHighestUnlockedLevel());
            state.SetSelectedLevel(current);
            Refresh();
        }

        private void Refresh()
        {
            var state = GameStateService.Instance;
            if (state == null)
            {
                return;
            }

            if (statusText != null)
            {
                statusText.text = $"Selected L{state.SelectedLevelId:000} / Unlocked L{state.GetHighestUnlockedLevel():000}";
            }
            if (coinsText != null)
            {
                coinsText.text = $"Coins: {state.Save.coins}";
            }
        }
    }
}
