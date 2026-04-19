using BounceLegacy.Gameplay;
using BounceLegacy.Utilities;
using UnityEngine;

namespace BounceLegacy.Hazards
{
    [RequireComponent(typeof(Collider2D))]
    public sealed class HazardBehaviour : MonoBehaviour
    {
        [SerializeField] private string hazardType = "spikes";
        [SerializeField] private float pulseAmplitude = 0.1f;
        [SerializeField] private float pulseSpeed = 3.2f;
        [SerializeField] private float laserCycleSeconds = 1.4f;

        private Vector3 _baseScale;
        private Collider2D _collider;
        private SpriteRenderer _sprite;
        private bool _laserActive = true;
        private float _timer;

        public void Configure(string type)
        {
            hazardType = string.IsNullOrWhiteSpace(type) ? "spikes" : type.ToLowerInvariant();
            ApplyProfile();
        }

        private void Awake()
        {
            _baseScale = transform.localScale;
            _collider = GetComponent<Collider2D>();
            _sprite = GetComponent<SpriteRenderer>();
            if (_sprite == null)
            {
                _sprite = gameObject.AddComponent<SpriteRenderer>();
            }
            if (_sprite.sprite == null)
            {
                _sprite.sprite = RuntimeSpriteLibrary.GetSquareSprite();
            }
            ApplyProfile();
        }

        private void Update()
        {
            var pulse = 1f + Mathf.Sin(Time.time * pulseSpeed + GetHashCode() * 0.001f) * pulseAmplitude;
            transform.localScale = new Vector3(_baseScale.x * pulse, _baseScale.y * (1f + (pulse - 1f) * 0.8f), 1f);

            if (hazardType != "laser")
            {
                return;
            }

            _timer += Time.deltaTime;
            if (_timer < laserCycleSeconds)
            {
                return;
            }

            _timer = 0f;
            _laserActive = !_laserActive;
            _collider.enabled = _laserActive;
            var color = _sprite.color;
            color.a = _laserActive ? 0.95f : 0.2f;
            _sprite.color = color;
        }

        private void OnTriggerEnter2D(Collider2D other)
        {
            if (other.TryGetComponent<PlayerCoreController>(out var player))
            {
                player.Kill(hazardType);
            }
        }

        private void OnCollisionEnter2D(Collision2D collision)
        {
            if (collision.collider.TryGetComponent<PlayerCoreController>(out var player))
            {
                player.Kill(hazardType);
            }
        }

        private void ApplyProfile()
        {
            if (_sprite == null)
            {
                return;
            }

            switch (hazardType)
            {
                case "laser":
                    _sprite.color = new Color(1f, 0.35f, 0.35f, 0.95f);
                    break;
                case "gravity_zone":
                    _sprite.color = new Color(0.55f, 0.6f, 1f, 0.65f);
                    break;
                case "phase_wall":
                    _sprite.color = new Color(0.35f, 0.95f, 1f, 0.8f);
                    break;
                case "rotating_blade":
                    _sprite.color = new Color(0.95f, 0.95f, 0.95f, 0.9f);
                    break;
                case "collapse_trigger":
                    _sprite.color = new Color(0.85f, 0.65f, 0.45f, 0.95f);
                    break;
                case "lava":
                    _sprite.color = new Color(1f, 0.48f, 0.2f, 0.95f);
                    break;
                case "water_current":
                    _sprite.color = new Color(0.2f, 0.7f, 1f, 0.7f);
                    break;
                default:
                    _sprite.color = new Color(1f, 0.25f, 0.25f, 0.95f);
                    break;
            }
        }
    }
}
