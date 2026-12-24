namespace Macet.Core
{
    /// <summary>Rectangle in the 900 x 1600 portrait reference space, origin top left.</summary>
    public struct UiRect
    {
        public readonly float X, Y, W, H;
        public UiRect(float x, float y, float w, float h) { X = x; Y = y; W = w; H = h; }
        public float CenterX { get { return X + W / 2f; } }
        public float CenterY { get { return Y + H / 2f; } }
        public bool Overlaps(UiRect o) { return X < o.X + o.W && o.X < X + W && Y < o.Y + o.H && o.Y < Y + H; }
    }

    /// <summary>
    /// Fixed gameplay HUD positions. The top group is anchored to the top of the safe area and the
    /// bottom group to the bottom, so taller phones only gain free space in between.
    /// </summary>
    public static class HudLayout
    {
        public const float Width = 900f;
        public const float Height = 1600f;
        /// <summary>48 dp on a phone that is 360 dp wide. Smaller buttons get an invisible margin.</summary>
        public const float MinTouch = 120f;

        public static readonly UiRect Title = new UiRect(28, 28, 440, 84);
        public static readonly UiRect Score = new UiRect(482, 28, 164, 84);
        public static readonly UiRect Level = new UiRect(660, 26, 88, 88);
        public static readonly UiRect Pause = new UiRect(776, 22, 96, 96);
        public static readonly UiRect Traffic = new UiRect(28, 132, 370, 56);
        public static readonly UiRect Objective = new UiRect(28, 204, 370, 56);
        public static readonly UiRect Shoes = new UiRect(28, 276, 370, 56);
        public static readonly UiRect Toast = new UiRect(200, 380, 500, 170);
        /// <summary>Under the left thumb, so it can be used while the right one holds the throw.</summary>
        public static readonly UiRect Horn = new UiRect(28, 1032, 140, 140);
        /// <summary>The official's answer, only for a moment after a hit.</summary>
        public static readonly UiRect Dialogue = new UiRect(28, 1190, 520, 84);

        public static readonly UiRect Minimap = new UiRect(32, 1316, 196, 196);
        public static readonly UiRect Row = new UiRect(246, 1370, 300, 88);
        public static readonly UiRect Power = new UiRect(816, 872, 56, 392);
        public static readonly UiRect Throw = new UiRect(670, 1292, 200, 200);

        /// <summary>Elements that take taps.</summary>
        public static readonly UiRect[] TouchTargets = { Pause, Horn, Throw };
        /// <summary>Elements that are always visible while playing.</summary>
        public static readonly UiRect[] Persistent =
            { Title, Score, Level, Pause, Traffic, Objective, Shoes, Minimap, Row, Power, Horn, Throw };

        /// <summary>Invisible margin a button of this size needs on each side.</summary>
        public static float TouchMargin(float size) { return size < MinTouch ? (MinTouch - size) / 2f : 0f; }
    }
}
