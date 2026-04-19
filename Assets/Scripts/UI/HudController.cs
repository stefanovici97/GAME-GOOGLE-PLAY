using BounceLegacy.Data;
using UnityEngine;
using UnityEngine.UI;

namespace BounceLegacy.UI
{
    /// <summary>
    /// Minimal HUD binding with safe null checks so it can run
    /// even before full UI prefabs are authored.
    /// </summary>
    public sealed class HudController : MonoBehaviour
    {
        [SerializeField] private Text levelText;
        [SerializeField] private Text worldText;
        [SerializeField] private Text coreText;
        [SerializeField] private Text timerText;
        [SerializeField] private Text deathsText;
        [SerializeField] private Text comboText;
        [SerializeField] private Text hoopsText;
        [SerializeField] private Slider progressSlider;

        public void SetLevel(int levelId, string worldName)
        {
            if (levelText != null)
            {
                levelText.text = $"LEVEL {levelId:000}";
            }

            if (worldText != null)
            {
                worldText.text = worldName;
            }
        }

        public void SetCore(CoreType core)
        {
            if (coreText == null)
            {
                return;
            }

            coreText.text = core switch
            {
                CoreType.Water => "CORE: WATER",
                CoreType.Fire => "CORE: FIRE",
                _ => "CORE: ENERGY"
            };
        }

        public void SetTime(float elapsed, float parTime)
        {
            if (timerText != null)
            {
                timerText.text = $"{elapsed:0.00}s / {parTime:0.00}s";
            }
        }

        public void SetDeaths(int deaths)
        {
            if (deathsText != null)
            {
                deathsText.text = $"DEATHS {Mathf.Max(0, deaths)}";
            }
        }

        public void SetCombo(int combo)
        {
            if (comboText != null)
            {
                comboText.text = $"COMBO x{Mathf.Max(0, combo)}";
            }
        }

        public void SetHoops(int collected, int target)
        {
            if (hoopsText != null)
            {
                hoopsText.text = $"HOOPS {Mathf.Max(0, collected)}/{Mathf.Max(1, target)}";
            }
        }

        public void SetProgress(float progress, float maxProgress)
        {
            if (progressSlider == null)
            {
                return;
            }

            progressSlider.minValue = 0f;
            progressSlider.maxValue = Mathf.Max(1f, maxProgress);
            progressSlider.value = Mathf.Clamp(progress, 0f, progressSlider.maxValue);
        }
    }
}
