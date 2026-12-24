namespace Macet.Core
{
    public enum ShoeKind { Sneaker, Sandal, Boot }

    /// <summary>What the player chose to throw. Every shoe has one strength and one weakness.</summary>
    public sealed class ShoeType
    {
        public static readonly ShoeType[] All =
        {
            new ShoeType(ShoeKind.Sneaker, "Sneakers", "Seimbang", 0.14f, 0, 1f, false),
            new ShoeType(ShoeKind.Sandal, "Sandal jepit", "+3 lemparan, tapi kecil", 0.06f, 3, 1f, false),
            new ShoeType(ShoeKind.Boot, "Sepatu bot", "Tembus payung, tenaga cepat naik", 0.24f, -1, 0.75f, true)
        };

        public readonly ShoeKind Kind;
        public readonly string Name, Note;
        /// <summary>Half the size that counts for a hit, in metres.</summary>
        public readonly float Radius;
        /// <summary>Added to the number of throws a level gives.</summary>
        public readonly int ExtraThrows;
        /// <summary>Multiplies the time the power meter needs. Below 1 is harder to control.</summary>
        public readonly float ChargeFactor;
        public readonly bool PiercesUmbrella;

        ShoeType(ShoeKind kind, string name, string note, float radius, int extraThrows, float chargeFactor, bool piercesUmbrella)
        {
            Kind = kind;
            Name = name;
            Note = note;
            Radius = radius;
            ExtraThrows = extraThrows;
            ChargeFactor = chargeFactor;
            PiercesUmbrella = piercesUmbrella;
        }

        /// <summary>Accepts any saved number.</summary>
        public static ShoeType Get(int index) { return All[index >= 0 && index < All.Length ? index : 0]; }
    }
}
