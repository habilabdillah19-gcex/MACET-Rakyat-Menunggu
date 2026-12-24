using Macet.Core;
using UnityEngine;
using UnityEngine.UI;

namespace Macet
{
    /// <summary>
    /// The party when a shoe lands: turning rays, letters that pop in one by one, confetti, and a
    /// badge with points and combo. Reduced motion keeps the words and drops the movement.
    /// </summary>
    public sealed class HitBurst : MonoBehaviour
    {
        public const float Seconds = 1.6f;
        const int MaxLetters = 6, Confetti = 48, Rays = 16, RaySize = 256;
        const float LetterDelay = 0.05f, LetterPop = 0.22f, FadeSeconds = 0.25f;

        static readonly Color[] Party =
        {
            new Color32(232, 53, 43, 255), new Color32(255, 194, 26, 255), new Color32(0, 158, 150, 255),
            new Color32(255, 243, 214, 255), new Color32(236, 64, 140, 255)
        };

        readonly Text[] letters = new Text[MaxLetters];
        readonly Image[] confetti = new Image[Confetti];
        readonly Vector2[] speed = new Vector2[Confetti];
        CanvasGroup group;
        Image flash;
        RawImage rays;
        RectTransform badge;
        Text badgeText;
        int used;
        float age = Seconds;

        public void Build()
        {
            group = gameObject.AddComponent<CanvasGroup>();
            group.interactable = group.blocksRaycasts = false;

            flash = UiKit.Node("Flash", transform).gameObject.AddComponent<Image>();
            flash.raycastTarget = false;
            UiKit.Center(flash.rectTransform, 0, -300, 2600, 3200);

            rays = UiKit.Node("Rays", transform).gameObject.AddComponent<RawImage>();
            rays.texture = RayTexture();
            rays.raycastTarget = false;
            UiKit.Center(rays.rectTransform, 0, 0, 900, 900);

            for (int i = 0; i < Confetti; i++)
            {
                confetti[i] = UiKit.Node("Confetti", transform).gameObject.AddComponent<Image>();
                confetti[i].raycastTarget = false;
                confetti[i].color = Party[i % Party.Length];
            }
            for (int i = 0; i < MaxLetters; i++)
            {
                letters[i] = UiKit.Display(UiKit.LabelAt("Letter", transform, "", 190, UiKit.Marigold, 0, 0, 260, 260));
                Border(letters[i], UiKit.Cream, 5f);
                Border(letters[i], UiKit.Ink, 9f);
            }
            Image plate = UiKit.Capsule("Badge", transform, UiKit.Chili, 84);
            badge = plate.rectTransform;
            UiKit.Center(badge, 0, -138, 460, 84);
            badgeText = UiKit.Display(UiKit.LabelAt("Text", badge, "", 38, UiKit.Cream, 0, 0, 420, 60));
            gameObject.SetActive(false);
        }

        static void Border(Text text, Color color, float width)
        {
            var line = text.gameObject.AddComponent<Outline>();
            line.effectColor = color;
            line.effectDistance = new Vector2(width, -width);
        }

        static Texture2D RayTexture()
        {
            var texture = new Texture2D(RaySize, RaySize, TextureFormat.RGBA32, false);
            var pixels = new Color32[RaySize * RaySize];
            for (int y = 0; y < RaySize; y++)
                for (int x = 0; x < RaySize; x++)
                {
                    float dx = (x + 0.5f) / RaySize * 2f - 1f, dy = (y + 0.5f) / RaySize * 2f - 1f;
                    float r = Mathf.Sqrt(dx * dx + dy * dy);
                    float wave = Mathf.Sin(Mathf.Atan2(dy, dx) * Rays) * r * RaySize / (2f * Rays);
                    float alpha = Mathf.Clamp01(wave + 0.5f) * Mathf.Clamp01((1f - r) * 2.2f);
                    pixels[y * RaySize + x] = new Color32(255, 255, 255, (byte)(255 * alpha));
                }
            texture.SetPixels32(pixels);
            texture.Apply(false, true);
            return texture;
        }

        public void Play(string title, int points, int combo)
        {
            age = 0f;
            used = Mathf.Min(title.Length, MaxLetters);
            float size = used > 4 ? 122f : 190f, step = size * 0.78f;
            for (int i = 0; i < MaxLetters; i++)
            {
                letters[i].gameObject.SetActive(i < used);
                if (i >= used) continue;
                letters[i].text = title[i].ToString();
                letters[i].resizeTextMaxSize = letters[i].fontSize = (int)size;
                letters[i].color = i % 2 == 0 ? UiKit.Marigold : UiKit.Chili;
                letters[i].rectTransform.anchoredPosition = new Vector2((i - (used - 1) / 2f) * step, i % 2 == 0 ? 8f : -8f);
            }
            badgeText.text = "+" + points + (combo > 1 ? "  KOMBO x" + combo : "");
            var random = new System.Random(points * 31 + combo);
            for (int i = 0; i < Confetti; i++)
            {
                float angle = Mathf.PI * 2f * (i + (float)random.NextDouble()) / Confetti;
                float push = 500f + 900f * (float)random.NextDouble();
                speed[i] = new Vector2(Mathf.Cos(angle) * push, Mathf.Sin(angle) * push + 420f);
                confetti[i].rectTransform.sizeDelta = new Vector2(14f + 12f * (float)random.NextDouble(), 24f + 14f * (float)random.NextDouble());
            }
            gameObject.SetActive(true);
            Render(0f, false);
        }

        public void Stop()
        {
            age = Seconds;
            gameObject.SetActive(false);
        }

        public void Render(float dt, bool reducedMotion)
        {
            if (!gameObject.activeSelf) return;
            age += dt;
            if (age >= Seconds)
            {
                Stop();
                return;
            }
            group.alpha = Mathf.Clamp01((Seconds - age) / FadeSeconds);
            flash.color = new Color(1f, 0.95f, 0.8f, reducedMotion ? 0f : 0.55f * Mathf.Clamp01(1f - age / 0.16f));
            rays.color = new Color(1f, 0.76f, 0.1f, 0.85f);
            rays.transform.localScale = Vector3.one * (reducedMotion ? 1f : Pop(age / 0.25f));
            rays.transform.localRotation = Quaternion.Euler(0f, 0f, reducedMotion ? 0f : age * 40f);
            for (int i = 0; i < used; i++)
            {
                float t = reducedMotion ? 1f : (age - i * LetterDelay) / LetterPop;
                letters[i].transform.localScale = Vector3.one * Pop(t);
                float tilt = (i % 2 == 0 ? 7f : -7f) + (reducedMotion ? 0f : 4f * Mathf.Sin(age * 14f + i));
                letters[i].transform.localRotation = Quaternion.Euler(0f, 0f, tilt);
            }
            badge.localScale = Vector3.one * (reducedMotion ? 1f : Pop((age - 0.22f) / LetterPop));
            for (int i = 0; i < Confetti; i++)
            {
                confetti[i].enabled = !reducedMotion;
                RectTransform piece = confetti[i].rectTransform;
                float drag = (1f - Mathf.Exp(-2.2f * age)) / 2.2f;
                piece.anchoredPosition = speed[i] * drag + Vector2.down * (620f * age * age);
                piece.localRotation = Quaternion.Euler(0f, 0f, i * 47f + age * (i % 2 == 0 ? 420f : -360f));
                piece.localScale = new Vector3(Mathf.Cos(age * 9f + i), 1f, 1f);
            }
        }

        /// <summary>0 to 1 with an overshoot of about a quarter.</summary>
        static float Pop(float t)
        {
            t = Mathf.Clamp01(t) - 1f;
            return 1f + 2.7f * t * t * t + 1.7f * t * t;
        }
    }
}
