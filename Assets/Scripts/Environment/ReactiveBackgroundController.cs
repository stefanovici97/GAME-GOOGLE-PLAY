using UnityEngine;

namespace BounceLegacy.Environment
{
    /// <summary>
    /// Adds gentle parallax and breathing motion to background layers.
    /// </summary>
    public sealed class ReactiveBackgroundController : MonoBehaviour
    {
        [SerializeField] private Transform[] layers = System.Array.Empty<Transform>();
        [SerializeField] private float[] factors = System.Array.Empty<float>();
        [SerializeField] private float waveSpeed = 0.35f;
        [SerializeField] private float waveAmplitude = 0.2f;

        private Camera _camera;
        private Vector3 _cameraStart;
        private Vector3[] _base = System.Array.Empty<Vector3>();

        private void Awake()
        {
            _camera = Camera.main;
            if (_camera != null)
            {
                _cameraStart = _camera.transform.position;
            }

            _base = new Vector3[layers.Length];
            for (int i = 0; i < layers.Length; i++)
            {
                _base[i] = layers[i] == null ? Vector3.zero : layers[i].localPosition;
            }
        }

        private void LateUpdate()
        {
            if (_camera == null || layers.Length == 0)
            {
                return;
            }

            Vector3 delta = _camera.transform.position - _cameraStart;
            float t = Time.time * waveSpeed;
            for (int i = 0; i < layers.Length; i++)
            {
                Transform layer = layers[i];
                if (layer == null)
                {
                    continue;
                }

                float factor = i < factors.Length ? factors[i] : Mathf.Lerp(0.06f, 0.32f, i / Mathf.Max(1f, layers.Length - 1f));
                Vector3 p = _base[i];
                p.x += delta.x * factor;
                p.y += Mathf.Sin(t + i * 0.75f) * waveAmplitude * (0.45f + factor);
                layer.localPosition = p;
            }
        }
    }
}
