using BounceLegacy.Systems;
using UnityEngine;
using UnityEngine.UI;

namespace BounceLegacy.UI
{
    public sealed class SettingsMenuController : MonoBehaviour
    {
        [SerializeField] private Slider musicSlider;
        [SerializeField] private Slider sfxSlider;
        [SerializeField] private Toggle vibrationToggle;
        [SerializeField] private Toggle shakeToggle;
        [SerializeField] private Toggle assistToggle;

        private void Start()
        {
            var state = GameStateService.Instance;
            if (state == null)
            {
                return;
            }

            if (musicSlider != null)
            {
                musicSlider.SetValueWithoutNotify(state.GetMusicVolume());
            }
            if (sfxSlider != null)
            {
                sfxSlider.SetValueWithoutNotify(state.GetSfxVolume());
            }
            if (vibrationToggle != null)
            {
                vibrationToggle.SetIsOnWithoutNotify(state.GetBoolSetting("vibration", true));
            }
            if (shakeToggle != null)
            {
                shakeToggle.SetIsOnWithoutNotify(state.GetBoolSetting("screen_shake", true));
            }
            if (assistToggle != null)
            {
                assistToggle.SetIsOnWithoutNotify(state.GetBoolSetting("assist_mode", false));
            }
        }

        public void SetMusic(float value) => GameStateService.Instance?.SetMusicVolume(value);
        public void SetSfx(float value) => GameStateService.Instance?.SetSfxVolume(value);
        public void SetVibration(bool value) => GameStateService.Instance?.SetBoolSetting("vibration", value);
        public void SetShake(bool value) => GameStateService.Instance?.SetBoolSetting("screen_shake", value);
        public void SetAssist(bool value) => GameStateService.Instance?.SetBoolSetting("assist_mode", value);

        public void ResetProgress()
        {
            GameStateService.Instance?.ResetProgress();
        }
    }
}
