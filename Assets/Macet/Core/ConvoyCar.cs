namespace Macet.Core
{
    /// <summary>The official's own cars around the target. The convoy grows with the levels.</summary>
    public sealed class ConvoyCar
    {
        /// <summary>Shown when a shoe hits it.</summary>
        public readonly string Remark;
        /// <summary>Height of what it carries on the roof.</summary>
        public readonly float LoadTop;

        ConvoyCar(string remark, float loadTop)
        {
            Remark = remark;
            LoadTop = loadTop;
        }

        /// <summary>The order matches the Load_ nodes in the Car_Convoy model.</summary>
        public static readonly ConvoyCar[] All =
        {
            new ConvoyCar("Itu mobil khusus payung", 2.45f),
            new ConvoyCar("Itu mobil khusus kursi", 2.55f),
            new ConvoyCar("Itu mobil cadangan", 1.85f),
            new ConvoyCar("Itu cadangannya cadangan", 1.85f)
        };
    }
}
