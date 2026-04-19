using BounceLegacy.Systems;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.UI;

namespace BounceLegacy.UI
{
    public sealed class SkinsMenuController : MonoBehaviour
    {
        [SerializeField] private Text selectedSkinLabel;
        [SerializeField] private Text coinsLabel;
        [SerializeField] private Button equipNextButton;
        [SerializeField] private Button backButton;
        [SerializeField] private string menuScene = "MainMenu";

        private int _index;

        private void OnEnable()
        {
            if (equipNextButton != null)
            {
                equipNextButton.onClick.AddListener(EquipNext);
            }

            if (backButton != null)
            {
                backButton.onClick.AddListener(BackToMenu);
            }

            Refresh();
        }

        private void OnDisable()
        {
            if (equipNextButton != null)
            {
                equipNextButton.onClick.RemoveListener(EquipNext);
            }

            if (backButton != null)
            {
                backButton.onClick.RemoveListener(BackToMenu);
            }
        }

        private void EquipNext()
        {
            var state = GameStateService.Instance;
            if (state == null)
            {
                return;
            }

            var catalog = state.GetSkinCatalog();
            if (catalog.Count == 0)
            {
                return;
            }

            _index = (_index + 1) % catalog.Count;
            var skin = catalog[_index];
            if (!state.HasSkin(skin.id))
            {
                _ = state.BuySkin(skin.id);
            }

            _ = state.EquipSkin(skin.id);
            Refresh();
        }

        private void BackToMenu()
        {
            SceneManager.LoadScene(menuScene);
        }

        private void Refresh()
        {
            var state = GameStateService.Instance;
            if (state == null)
            {
                return;
            }

            if (selectedSkinLabel != null)
            {
                selectedSkinLabel.text = $"Skin: {state.Save.selectedSkin}";
            }

            if (coinsLabel != null)
            {
                coinsLabel.text = $"Coins: {state.Save.coins}";
            }
        }
    }
}
