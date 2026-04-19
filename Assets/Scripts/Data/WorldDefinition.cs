using System;

namespace BounceLegacy.Data
{
    [Serializable]
    public sealed class WorldDefinition
    {
        public int WorldId;
        public string Name = "World";
        public string Vibe = string.Empty;
        public string Biome = "NEON_VOID";
        public int LevelStart;
        public int LevelEnd;
        public string Boss = string.Empty;
        public string[] Mechanics = Array.Empty<string>();

        public WorldDefinition()
        {
        }

        public WorldDefinition(int worldId, string name, string vibe, string biome, int levelStart, int levelEnd, string boss, params string[] mechanics)
        {
            WorldId = worldId;
            Name = name;
            Vibe = vibe;
            Biome = biome;
            LevelStart = levelStart;
            LevelEnd = levelEnd;
            Boss = boss;
            Mechanics = mechanics ?? Array.Empty<string>();
        }
    }
}
