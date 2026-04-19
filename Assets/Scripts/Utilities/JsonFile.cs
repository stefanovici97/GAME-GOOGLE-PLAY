using System.IO;
using System.Text;
using UnityEngine;

namespace BounceLegacy.Utilities
{
    public static class JsonFile
    {
        public static T ReadOrDefault<T>(string path, T fallback) where T : class
        {
            if (!TryRead(path, out var json))
            {
                return fallback;
            }

            try
            {
                var parsed = JsonUtility.FromJson<T>(json);
                return parsed ?? fallback;
            }
            catch
            {
                Debug.LogWarning($"[JsonFile] Failed to parse JSON at path: {path}");
                return fallback;
            }
        }

        public static bool TryRead(string path, out string json)
        {
            json = string.Empty;
            if (!File.Exists(path))
            {
                return false;
            }

            json = File.ReadAllText(path, Encoding.UTF8);
            return true;
        }

        public static void Write<T>(string path, T value)
        {
            var json = JsonUtility.ToJson(value, true);
            WriteRaw(path, json);
        }

        public static void WriteRaw(string path, string json)
        {
            var dir = Path.GetDirectoryName(path);
            if (!string.IsNullOrEmpty(dir) && !Directory.Exists(dir))
            {
                Directory.CreateDirectory(dir);
            }

            File.WriteAllText(path, json, Encoding.UTF8);
        }
    }
}
