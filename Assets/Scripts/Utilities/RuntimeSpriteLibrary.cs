using UnityEngine;

namespace BounceLegacy.Utilities
{
    public static class RuntimeSpriteLibrary
    {
        public enum SpriteKind
        {
            Square = 0,
            Diamond = 1,
            Hoop = 2
        }

        private static Sprite _squareSprite;
        private static Sprite _diamondSprite;
        private static Sprite _hoopSprite;

        public static Sprite GetWhiteSprite()
        {
            return GetSprite(SpriteKind.Square);
        }

        public static Sprite GetSprite(SpriteKind kind)
        {
            switch (kind)
            {
                case SpriteKind.Diamond:
                    if (_diamondSprite == null)
                    {
                        _diamondSprite = CreateDiamondSprite();
                    }
                    return _diamondSprite;
                case SpriteKind.Hoop:
                    if (_hoopSprite == null)
                    {
                        _hoopSprite = CreateHoopSprite();
                    }
                    return _hoopSprite;
                default:
                    if (_squareSprite == null)
                    {
                        _squareSprite = CreateSquareSprite();
                    }
                    return _squareSprite;
            }
        }

        public static SpriteRenderer AttachColoredSprite(GameObject target, Color color, SpriteKind kind = SpriteKind.Square)
        {
            SpriteRenderer renderer = target.GetComponent<SpriteRenderer>();
            if (renderer == null)
            {
                renderer = target.AddComponent<SpriteRenderer>();
            }

            renderer.sprite = GetSprite(kind);
            renderer.color = color;
            return renderer;
        }

        private static Sprite CreateSquareSprite()
        {
            Texture2D tex = new Texture2D(2, 2, TextureFormat.RGBA32, false);
            Color[] pixels = { Color.white, Color.white, Color.white, Color.white };
            tex.SetPixels(pixels);
            tex.Apply();
            return Sprite.Create(tex, new Rect(0f, 0f, tex.width, tex.height), new Vector2(0.5f, 0.5f), 100f);
        }

        private static Sprite CreateDiamondSprite()
        {
            const int size = 32;
            Texture2D tex = new Texture2D(size, size, TextureFormat.RGBA32, false);
            Color clear = new Color(1f, 1f, 1f, 0f);
            Color[] pixels = new Color[size * size];
            for (int i = 0; i < pixels.Length; i++)
            {
                pixels[i] = clear;
            }

            Vector2 center = new Vector2((size - 1) * 0.5f, (size - 1) * 0.5f);
            float radius = size * 0.45f;
            for (int y = 0; y < size; y++)
            {
                for (int x = 0; x < size; x++)
                {
                    float dx = Mathf.Abs(x - center.x);
                    float dy = Mathf.Abs(y - center.y);
                    if ((dx + dy) <= radius)
                    {
                        pixels[(y * size) + x] = Color.white;
                    }
                }
            }

            tex.SetPixels(pixels);
            tex.Apply();
            return Sprite.Create(tex, new Rect(0f, 0f, size, size), new Vector2(0.5f, 0.5f), 100f);
        }

        private static Sprite CreateHoopSprite()
        {
            const int size = 64;
            Texture2D tex = new Texture2D(size, size, TextureFormat.RGBA32, false);
            Color clear = new Color(1f, 1f, 1f, 0f);
            Color[] pixels = new Color[size * size];
            for (int i = 0; i < pixels.Length; i++)
            {
                pixels[i] = clear;
            }

            Vector2 center = new Vector2((size - 1) * 0.5f, (size - 1) * 0.5f);
            float outer = size * 0.45f;
            float inner = size * 0.30f;
            float outerSq = outer * outer;
            float innerSq = inner * inner;
            for (int y = 0; y < size; y++)
            {
                for (int x = 0; x < size; x++)
                {
                    float dx = x - center.x;
                    float dy = y - center.y;
                    float sq = (dx * dx) + (dy * dy);
                    if (sq <= outerSq && sq >= innerSq)
                    {
                        pixels[(y * size) + x] = Color.white;
                    }
                }
            }

            tex.SetPixels(pixels);
            tex.Apply();
            return Sprite.Create(tex, new Rect(0f, 0f, size, size), new Vector2(0.5f, 0.5f), 100f);
        }
    }
}
