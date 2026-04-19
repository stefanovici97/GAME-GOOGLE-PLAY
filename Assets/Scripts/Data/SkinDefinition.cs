using System;

namespace BounceLegacy.Data
{
    [Serializable]
    public sealed class SkinDefinition
    {
        public string id = "default_water";
        public string displayName = "Water Core";
        public CoreType core = CoreType.Water;
        public int priceCoins = 0;
        public int unlockLevel = 1;

        public SkinDefinition()
        {
        }

        public SkinDefinition(string id, string displayName, CoreType core, int priceCoins, int unlockLevel)
        {
            this.id = id;
            this.displayName = displayName;
            this.core = core;
            this.priceCoins = priceCoins;
            this.unlockLevel = unlockLevel;
        }
    }
}
