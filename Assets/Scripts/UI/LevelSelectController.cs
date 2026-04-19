using BounceLegacy.Systems;
using UnityEngine;
using UnityEngine.UI;

namespace BounceLegacy.UI
{
    public sealed class LevelSelectController : MonoBehaviour
    {
        [SerializeField] private Transform levelContainer;
        [SerializeField] private Button levelButtonTemplate;
        [SerializeField] private int visibleLevels = LevelCatalogService.TotalLevels;

        private void Start()
        {
            Rebuild();
        }

        public void Rebuild()
        {
            if (levelContainer == null || levelButtonTemplate == null || GameStateService.Instance == null)
            {
                return;
            }

            for (var i = levelContainer.childCount - 1; i >= 0; i--)
            {
                var child = levelContainer.GetChild(i);
                if (child != levelButtonTemplate.transform)
                {
                    Destroy(child.gameObject);
                }
            }

            levelButtonTemplate.gameObject.SetActive(false);
            for (var levelId = 1; levelId <= visibleLevels; levelId++)
            {
                var unlocked = GameStateService.Instance.IsLevelUnlocked(levelId);
                var button = Instantiate(levelButtonTemplate, levelContainer);
                button.gameObject.SetActive(true);
                button.interactable = unlocked;
                var captured = levelId;
                button.onClick.AddListener(() => MainMenuController.LoadLevel(captured));

                var label = button.GetComponentInChildren<Text>();
                if (label != null)
                {
                    label.text = unlocked ? $"LV {levelId:000}" : $"LV {levelId:000} LOCKED";
                }
            }
        }
    }
}
