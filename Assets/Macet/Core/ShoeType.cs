namespace Macet.Core
{
    public enum ShoeKind { Sneaker, Sandal, Boot, Clog, Loafer, Heel }

    /// <summary>What the player chose to throw. Every shoe has one strength and one weakness.</summary>
    public sealed class ShoeType
    {
        public static readonly ShoeType[] All =
        {
            new ShoeType(ShoeKind.Sneaker, "Sneakers", "Seimbang", 0.14f, 0, 1f),
            new ShoeType(ShoeKind.Sandal, "Sandal jepit", "+3 lemparan, tapi kecil", 0.06f, 3, 1f),
            new ShoeType(ShoeKind.Boot, "Sepatu bot", "Tembus payung, tenaga cepat naik", 0.24f, -1, 0.75f) { PiercesUmbrella = true },
            new ShoeType(ShoeKind.Clog, "Bakiak", "+50 poin tiap kena, -1 lemparan", 0.15f, -1, 1f) { HitBonus = 50 },
            new ShoeType(ShoeKind.Loafer, "Pantofel", "Tenaga naik pelan, tapi agak kecil", 0.09f, 0, 1.35f),
            new ShoeType(ShoeKind.Heel, "Hak tinggi", "Poin TEPAT dua kali lipat, tapi kecil", 0.07f, 0, 1f) { BullseyeFactor = 2 }
        };

        public readonly ShoeKind Kind;
        public readonly string Name, Note;
        /// <summary>Half the size that counts for a hit, in metres.</summary>
        public readonly float Radius;
        /// <summary>Added to the number of throws a level gives.</summary>
        public readonly int ExtraThrows;
        /// <summary>Multiplies the time the power meter needs. Below 1 is harder to control.</summary>
        public readonly float ChargeFactor;
        public bool PiercesUmbrella { get; private set; }
        /// <summary>Points on top of every hit.</summary>
        public int HitBonus { get; private set; }
        /// <summary>Multiplies the points of a throw through the roof.</summary>
        public int BullseyeFactor { get; private set; }

        ShoeType(ShoeKind kind, string name, string note, float radius, int extraThrows, float chargeFactor)
        {
            Kind = kind;
            Name = name;
            Note = note;
            Radius = radius;
            ExtraThrows = extraThrows;
            ChargeFactor = chargeFactor;
            BullseyeFactor = 1;
        }

        /// <summary>Accepts any saved number.</summary>
        public static ShoeType Get(int index) { return All[index >= 0 && index < All.Length ? index : 0]; }
    }
}
