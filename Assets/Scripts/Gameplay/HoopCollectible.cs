using BounceLegacy.Utilities;
using UnityEngine;

namespace BounceLegacy.Gameplay
{
    [RequireComponent(typeof(Collider2D))]
    public sealed class HoopCollectible : MonoBehaviour
    {
        private bool _collected;

        private void Awake()
        {
            Collider2D collider = GetComponent<Collider2D>();
            collider.isTrigger = true;
            gameObject.tag = "Collectible";

            RuntimeSpriteLibrary.AttachColoredSprite(gameObject, new Color(0.35f, 0.92f, 1f, 1f), RuntimeSpriteLibrary.SpriteKind.Hoop);
        }

        private void OnTriggerEnter2D(Collider2D other)
        {
            if (_collected)
            {
                return;
            }

            if (!other.TryGetComponent<PlayerCoreController>(out PlayerCoreController player))
            {
                return;
            }

            _collected = true;
            player.CollectHoop();
            Destroy(gameObject);
        }
    }
}
