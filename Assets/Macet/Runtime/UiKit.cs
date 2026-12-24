using System;
using Macet.Core;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.UI;

namespace Macet
{
    /// <summary>Palette and small builders for the code-made interface: circles, capsules, text.</summary>
    public static class UiKit
    {
        public static readonly Color Ink = new Color32(42, 16, 32, 255);
        public static readonly Color Cream = new Color32(255, 243, 214, 255);
        /// <summary>Panels over the 3D street. Slightly see-through.</summary>
        public static readonly Color Panel = new Color32(255, 243, 214, 240);
        public static readonly Color Chili = new Color32(232, 53, 43, 255);
        public static readonly Color Marigold = new Color32(255, 194, 26, 255);
        /// <summary>Secondary text on panels, and on the dark screens.</summary>
        public static readonly Color Muted = new Color32(123, 92, 90, 255), MutedOnDark = new Color32(216, 190, 176, 255);

        const int ShapeSize = 256;
        static Sprite disc, ring;
        static Font regular, bold, display;

        static Sprite Disc { get { return disc != null ? disc : disc = Shape(false); } }
        static Sprite RingSprite { get { return ring != null ? ring : ring = Shape(true); } }
        static Font Regular { get { return regular != null ? regular : regular = Resources.Load<Font>("Macet/Fonts/Archivo-Regular"); } }
        static Font Bold { get { return bold != null ? bold : bold = Resources.Load<Font>("Macet/Fonts/Archivo-Bold"); } }
        static Font DisplayFont { get { return display != null ? display : display = Resources.Load<Font>("Macet/Fonts/Bungee-Regular"); } }

        static Sprite Shape(bool outline)
        {
            var texture = new Texture2D(ShapeSize, ShapeSize, TextureFormat.RGBA32, false);
            var pixels = new Color32[ShapeSize * ShapeSize];
            float radius = ShapeSize / 2f - 1f;
            for (int y = 0; y < ShapeSize; y++)
                for (int x = 0; x < ShapeSize; x++)
                {
                    float dx = x + 0.5f - ShapeSize / 2f, dy = y + 0.5f - ShapeSize / 2f;
                    float d = Mathf.Sqrt(dx * dx + dy * dy);
                    float a = Mathf.Clamp01(radius - d + 0.5f);
                    if (outline) a *= Mathf.Clamp01(d - (radius - 9f) + 0.5f);
                    pixels[y * ShapeSize + x] = new Color32(255, 255, 255, (byte)(255 * a));
                }
            texture.SetPixels32(pixels);
            texture.Apply(false, true);
            float border = ShapeSize / 2f - 1f;
            return Sprite.Create(texture, new Rect(0, 0, ShapeSize, ShapeSize), new Vector2(0.5f, 0.5f), 100f, 0,
                SpriteMeshType.FullRect, outline ? Vector4.zero : new Vector4(border, border, border, border));
        }

        public static RectTransform Node(string name, Transform parent)
        {
            var node = new GameObject(name, typeof(RectTransform)).GetComponent<RectTransform>();
            node.SetParent(parent, false);
            return node;
        }

        public static RectTransform Fill(string name, Transform parent)
        {
            RectTransform node = Node(name, parent);
            node.anchorMin = Vector2.zero;
            node.anchorMax = Vector2.one;
            node.offsetMin = node.offsetMax = Vector2.zero;
            return node;
        }

        /// <summary>
        /// Positions a node by its reference rectangle. The parent is 900 wide. The upper part
        /// sticks to the top edge and the lower part to the bottom edge.
        /// </summary>
        public static void Place(RectTransform node, UiRect r)
        {
            bool top = r.CenterY < 900f;
            node.anchorMin = node.anchorMax = new Vector2(0f, top ? 1f : 0f);
            node.pivot = new Vector2(0.5f, 0.5f);
            node.sizeDelta = new Vector2(r.W, r.H);
            node.anchoredPosition = new Vector2(r.CenterX, top ? -r.CenterY : HudLayout.Height - r.CenterY);
        }

        /// <summary>Positions a node relative to the centre of its parent.</summary>
        public static void Center(RectTransform node, float x, float y, float w, float h)
        {
            node.anchorMin = node.anchorMax = node.pivot = new Vector2(0.5f, 0.5f);
            node.sizeDelta = new Vector2(w, h);
            node.anchoredPosition = new Vector2(x, y);
        }

        /// <summary>Capsule, or a circle when the size is square. Size must be set by the caller.</summary>
        public static Image Capsule(string name, Transform parent, Color color, float height)
        {
            var image = Node(name, parent).gameObject.AddComponent<Image>();
            image.sprite = Disc;
            image.type = Image.Type.Sliced;
            image.pixelsPerUnitMultiplier = (ShapeSize / 2f - 1f) / (height / 2f);
            image.color = color;
            image.raycastTarget = false;
            return image;
        }

        public static Image Ring(string name, Transform parent, Color color)
        {
            var image = Fill(name, parent).gameObject.AddComponent<Image>();
            image.sprite = RingSprite;
            image.color = color;
            image.raycastTarget = false;
            return image;
        }

        public static Text Label(string name, Transform parent, string text, int size, Color color,
            bool strong = true, TextAnchor align = TextAnchor.MiddleCenter)
        {
            var label = Fill(name, parent).gameObject.AddComponent<Text>();
            label.font = strong ? Bold : Regular;
            label.text = text;
            label.fontSize = size;
            label.alignment = align;
            label.color = color;
            label.raycastTarget = false;
            label.resizeTextForBestFit = true;
            label.resizeTextMinSize = 14;
            label.resizeTextMaxSize = size;
            return label;
        }

        /// <summary>Switches a label to the loud sign-painter font: titles, numbers and hits.</summary>
        public static Text Display(Text label)
        {
            label.font = DisplayFont;
            return label;
        }

        /// <summary>Text at a fixed place inside its parent, relative to the parent's centre.</summary>
        public static Text LabelAt(string name, Transform parent, string text, int size, Color color,
            float x, float y, float w, float h, bool strong = true, TextAnchor align = TextAnchor.MiddleCenter)
        {
            Text label = Label(name, parent, text, size, color, strong, align);
            Center(label.rectTransform, x, y, w, h);
            return label;
        }

        public static Button Button(string name, Transform parent, string text, Color fill, Color textColor,
            float height, int fontSize, Action onClick)
        {
            Image image = Capsule(name, parent, fill, height);
            image.raycastTarget = true;
            image.raycastPadding = Vector4.one * -HudLayout.TouchMargin(height);
            var button = image.gameObject.AddComponent<Button>();
            button.targetGraphic = image;
            ColorBlock colors = button.colors;
            colors.disabledColor = new Color(0.62f, 0.55f, 0.55f, 0.6f);
            colors.pressedColor = new Color(0.9f, 0.84f, 0.8f, 1f);
            button.colors = colors;
            Navigation none = button.navigation;
            none.mode = Navigation.Mode.None;
            button.navigation = none;
            button.onClick.AddListener(() => onClick());
            image.gameObject.AddComponent<PressScale>();
            if (!string.IsNullOrEmpty(text))
            {
                Text label = Label("Label", image.transform, text, fontSize, textColor);
                label.rectTransform.offsetMin = new Vector2(18f, 4f);
                label.rectTransform.offsetMax = new Vector2(-18f, -4f);
            }
            return button;
        }
    }

    /// <summary>Shrinks a button slightly while a finger is on it.</summary>
    public sealed class PressScale : MonoBehaviour, IPointerDownHandler, IPointerUpHandler
    {
        public void OnPointerDown(PointerEventData e) { transform.localScale = Vector3.one * 0.94f; }
        public void OnPointerUp(PointerEventData e) { transform.localScale = Vector3.one; }
        void OnDisable() { transform.localScale = Vector3.one; }
    }

    /// <summary>Keeps a full-screen rect inside the notch and navigation bar.</summary>
    public sealed class SafeArea : MonoBehaviour
    {
        Rect applied;
        Vector2Int screen;

        void OnEnable() { Apply(); }
        void Update() { Apply(); }

        void Apply()
        {
            var size = new Vector2Int(Screen.width, Screen.height);
            if (size.x <= 0 || size.y <= 0 || (applied == Screen.safeArea && screen == size)) return;
            applied = Screen.safeArea;
            screen = size;
            var rect = (RectTransform)transform;
            rect.anchorMin = new Vector2(applied.xMin / size.x, applied.yMin / size.y);
            rect.anchorMax = new Vector2(applied.xMax / size.x, applied.yMax / size.y);
            rect.offsetMin = rect.offsetMax = Vector2.zero;
        }
    }
}
