using BounceLegacy.Gameplay;
using BounceLegacy.Utilities;
using UnityEngine;

namespace BounceLegacy.Hazards
{
    [RequireComponent(typeof(Collider2D))]
    public sealed class ExitGate : MonoBehaviour
    {
        private void Awake()
        {
            Collider2D collider = GetComponent<Collider2D>();
            collider.isTrigger = true;
            gameObject.tag = "Exit";
            RuntimeSpriteLibrary.AttachColoredSprite(gameObject, new Color(0.2f, 1f, 0.6f, 0.92f), RuntimeSpriteLibrary.SpriteKind.Diamond);
        }

        private void OnTriggerEnter2D(Collider2D other)
        {
            if (!other.TryGetComponent<PlayerCoreController>(out PlayerCoreController player))
            {
                return;
            }

            player.TriggerExit();
        }
    }
}
