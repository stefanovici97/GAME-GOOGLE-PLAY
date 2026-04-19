using BounceLegacy.Gameplay;
using BounceLegacy.Utilities;
using UnityEngine;

namespace BounceLegacy.Hazards
{
    [RequireComponent(typeof(Collider2D))]
    public sealed class CheckpointNode : MonoBehaviour
    {
        [SerializeField] private string checkpointId = "checkpoint";

        public void Configure(string id)
        {
            checkpointId = string.IsNullOrWhiteSpace(id) ? "checkpoint" : id;
        }

        private void Awake()
        {
            var col = GetComponent<Collider2D>();
            col.isTrigger = true;
            gameObject.tag = "Checkpoint";
            RuntimeSpriteLibrary.AttachColoredSprite(gameObject, new Color(1f, 0.92f, 0.35f, 0.9f), RuntimeSpriteLibrary.SpriteKind.Diamond);
        }

        private void OnTriggerEnter2D(Collider2D other)
        {
            if (!other.TryGetComponent<PlayerCoreController>(out var player))
            {
                return;
            }

            var run = GameRunContext.Instance;
            run?.SetCheckpoint(transform.position, checkpointId);
            player.SetCheckpoint(transform.position);
        }
    }
}
