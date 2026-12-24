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
        public static readonly UiRect CueLabel = new UiRect(584, 268, 260, 50);
        public static readonly UiRect Icon = new UiRect(642, 336, 144, 144);
        public static readonly UiRect Toast = new UiRect(250, 690, 400, 150);
        public static readonly UiRect Dialogue = new UiRect(130, 1060, 640, 84);

        public static readonly UiRect Minimap = new UiRect(32, 1316, 196, 196);
        public static readonly UiRect Row = new UiRect(246, 1370, 300, 88);
        public static readonly UiRect Trace = new UiRect(566, 1366, 96, 96);
        public static readonly UiRect Protest = new UiRect(690, 1312, 180, 180);

        /// <summary>Fixed path of the token, from its rest position to the icon, on the HUD layer.</summary>
        public static readonly float[] TracePath = { 800f, 740f, 880f, 520f, 756f, 440f };

        /// <summary>Elements that take taps.</summary>
        public static readonly UiRect[] TouchTargets = { Pause, Trace, Protest };
        /// <summary>Elements that are always visible while playing.</summary>
        public static readonly UiRect[] Persistent =
            { Title, Score, Level, Pause, Traffic, Objective, CueLabel, Icon, Minimap, Row, Trace, Protest };

        /// <summary>Invisible margin a button of this size needs on each side.</summary>
        public static float TouchMargin(float size) { return size < MinTouch ? (MinTouch - size) / 2f : 0f; }

        /// <summary>Quadratic curve through <see cref="TracePath"/>. t runs from 0 to 1.</summary>
        public static void TracePoint(float t, out float x, out float y)
        {
            float a = (1 - t) * (1 - t), b = 2 * (1 - t) * t, c = t * t;
            x = a * TracePath[0] + b * TracePath[2] + c * TracePath[4];
            y = a * TracePath[1] + b * TracePath[3] + c * TracePath[5];
        }
    }
}
