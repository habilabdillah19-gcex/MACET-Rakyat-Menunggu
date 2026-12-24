using System;
using Macet.Core;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.UI;

namespace Macet
{
    /// <summary>Gameplay HUD: score, shoes, power meter and the hold-to-throw button.</summary>
    public sealed class HudView : MonoBehaviour
    {
        const float ToastSeconds = 1.1f;

        GameSession session;
        Text score, level, objective, shoes, row, dialogue, toastTitle, toastNote, throwText;
        Image throwFace, throwRing, powerFill, powerMark;
        RectTransform toast, minimap, povDot, powerTrack;
        float toastLeft, clock;

        public HoldButton ThrowButton { get; private set; }
        public Button PauseButton { get; private set; }
        public string ToastTitle { get { return toastTitle.text; } }

        public void Build(GameSession gameSession)
        {
            session = gameSession;
            BuildHeader();
            BuildFooter();
            BuildToast();
            session.ThrowResolved += ShowResult;
            session.TargetEscaped += ShowEscape;
        }

        void OnDestroy()
        {
            if (session == null) return;
            session.ThrowResolved -= ShowResult;
            session.TargetEscaped -= ShowEscape;
        }

        Image Pill(string label, UiRect rect, Color color)
        {
            Image pill = UiKit.Capsule(label, transform, color, Mathf.Min(rect.W, rect.H));
            UiKit.Place(pill.rectTransform, rect);
            return pill;
        }

        void BuildHeader()
        {
            Image title = Pill("Title", HudLayout.Title, UiKit.Ink);
            Image badge = UiKit.Capsule("Badge", title.transform, UiKit.Mint, 56);
            UiKit.Center(badge.rectTransform, -178, 0, 56, 56);
            UiKit.Label("Mark", badge.transform, "!", 38, UiKit.InkText);
            UiKit.LabelAt("Name", title.transform, "MACET", 24, UiKit.Mint, 36, 18, 340, 32, true, TextAnchor.MiddleLeft);
            UiKit.LabelAt("Tagline", title.transform, "Rakyat Menunggu", 28, UiKit.OffWhite, 36, -14, 340, 38, true, TextAnchor.MiddleLeft);

            Image scorePill = Pill("Score", HudLayout.Score, UiKit.Ink);
            UiKit.LabelAt("Caption", scorePill.transform, "SKOR", 18, UiKit.Muted, 0, 22, 130, 24);
            score = UiKit.LabelAt("Value", scorePill.transform, "0", 36, UiKit.Mint, 0, -10, 130, 44);

            Image levelDisc = Pill("Level", HudLayout.Level, UiKit.Ink);
            UiKit.Ring("Ring", levelDisc.transform, UiKit.Mint);
            UiKit.LabelAt("Caption", levelDisc.transform, "LV", 16, UiKit.Muted, 0, 18, 60, 22);
            level = UiKit.LabelAt("Value", levelDisc.transform, "01", 30, UiKit.OffWhite, 0, -8, 60, 38);

            PauseButton = UiKit.Button("Pause", transform, null, UiKit.Ink, UiKit.Mint, HudLayout.Pause.H, 30, () => session.Pause());
            UiKit.Place((RectTransform)PauseButton.transform, HudLayout.Pause);
            for (int side = -1; side <= 1; side += 2)
            {
                Image bar = UiKit.Capsule("Bar", PauseButton.transform, UiKit.OffWhite, 10);
                UiKit.Center(bar.rectTransform, side * 10, 0, 10, 36);
            }

            Image traffic = Pill("Traffic", HudLayout.Traffic, UiKit.Ink);
            Image lamp = UiKit.Capsule("Lamp", traffic.transform, UiKit.Coral, 18);
            UiKit.Center(lamp.rectTransform, -152, 0, 18, 18);
            UiKit.LabelAt("Text", traffic.transform, "Lalu lintas berhenti", 26, UiKit.OffWhite, 16, 0, 296, 44, true, TextAnchor.MiddleLeft);

            objective = UiKit.LabelAt("Text", Pill("Objective", HudLayout.Objective, UiKit.Ink).transform, "", 26, UiKit.OffWhite, 0, 0, 330, 44);
            shoes = UiKit.LabelAt("Text", Pill("Shoes", HudLayout.Shoes, UiKit.Ink).transform, "", 26, UiKit.Amber, 0, 0, 330, 44);
        }

        void BuildFooter()
        {
            minimap = Pill("Minimap", HudLayout.Minimap, UiKit.Ink).rectTransform;
            UiKit.Ring("Ring", minimap, UiKit.Mint);
            Image cross = UiKit.Capsule("CrossStreet", minimap, UiKit.Muted, 18);
            UiKit.Center(cross.rectTransform, 0, 42, 136, 18);
            Image road = UiKit.Capsule("Road", minimap, UiKit.Muted, 18);
            UiKit.Center(road.rectTransform, 0, -14, 18, 112);
            povDot = UiKit.Capsule("Position", minimap, UiKit.Mint, 22).rectTransform;

            Image rowPill = Pill("Row", HudLayout.Row, UiKit.Ink);
            UiKit.LabelAt("Caption", rowPill.transform, "POSISI ANDA", 18, UiKit.Mint, 0, 20, 250, 24);
            row = UiKit.LabelAt("Value", rowPill.transform, "", 28, UiKit.OffWhite, 0, -14, 262, 38);

            Image track = Pill("Power", HudLayout.Power, UiKit.Ink);
            powerTrack = track.rectTransform;
            powerFill = UiKit.Capsule("Fill", powerTrack, UiKit.Mint, 40);
            powerMark = UiKit.Capsule("Mark", powerTrack, UiKit.OffWhite, 8);

            ThrowButton = Pill("Throw", HudLayout.Throw, UiKit.Mint).gameObject.AddComponent<HoldButton>();
            throwFace = ThrowButton.GetComponent<Image>();
            throwFace.raycastTarget = true;
            throwRing = UiKit.Ring("Ring", ThrowButton.transform, UiKit.OffWhite);
            throwText = UiKit.LabelAt("Text", ThrowButton.transform, "Lempar", 38, UiKit.InkText, 0, 12, 170, 54);
            UiKit.LabelAt("Hint", ThrowButton.transform, "tahan, lepas", 22, UiKit.InkText, 0, -30, 160, 32, false);
            ThrowButton.Pressed += () => session.Press();
            ThrowButton.Released += () => session.Release();

            dialogue = UiKit.Label("Text", Pill("Dialogue", HudLayout.Dialogue, UiKit.Forest).transform, "", 26, UiKit.OffWhite, false);
            dialogue.rectTransform.offsetMin = new Vector2(30, 6);
            dialogue.rectTransform.offsetMax = new Vector2(-30, -6);
        }

        void BuildToast()
        {
            toast = Pill("Toast", HudLayout.Toast, UiKit.Forest).rectTransform;
            toastTitle = UiKit.LabelAt("Title", toast, "", 72, UiKit.Mint, 0, 24, 460, 84);
            toastNote = UiKit.LabelAt("Note", toast, "", 30, UiKit.OffWhite, 0, -46, 460, 44);
            toast.gameObject.SetActive(false);
        }

        void Toast(string title, string note, Color color)
        {
            toastTitle.text = title;
            toastTitle.color = color;
            toastNote.text = note;
            toastLeft = ToastSeconds;
        }

        void ShowResult(ThrowResult r)
        {
            string combo = r.Combo > 1 ? "  ·  kombo " + r.Combo : "";
            switch (r.Outcome)
            {
                case ThrowOutcome.Hit: Toast("HIT!", "+" + r.Points + combo, UiKit.Mint); break;
                case ThrowOutcome.Bullseye: Toast("TEPAT!", "Masuk lewat atap  +" + r.Points + combo, UiKit.Amber); break;
                case ThrowOutcome.Blocked: Toast("Terhalang", "Tunggu celahnya", UiKit.Coral); break;
                case ThrowOutcome.WrongVehicle: Toast("Salah mobil!", r.Points < 0 ? r.Points.ToString() : "Itu mobil warga", UiKit.Coral); break;
                case ThrowOutcome.TooShort: Toast("Kurang kuat", "Tahan lebih lama", UiKit.OffWhite); break;
                case ThrowOutcome.TooFar: Toast("Terlalu kuat", "Lepas lebih cepat", UiKit.OffWhite); break;
                case ThrowOutcome.TooEarly: Toast("Terlalu cepat", "Tunggu mobil lebih dekat", UiKit.OffWhite); break;
                case ThrowOutcome.TooLate: Toast("Terlambat", "Lempar lebih awal", UiKit.OffWhite); break;
            }
        }

        void ShowEscape() { Toast("Lolos", "Tunggu rombongan berikutnya", UiKit.OffWhite); }

        /// <summary>Call when an attempt starts, so the last toast of the previous one is gone.</summary>
        public void ResetAttempt() { toastLeft = 0f; }

        /// <summary>dt is 0 while paused, which freezes every HUD animation.</summary>
        public void Render(float dt, GameSettings settings)
        {
            ThrowRound round = session.Round;
            LevelDefinition current = session.Level;
            clock += dt;

            score.text = round.Score.ToString();
            level.text = current.id.ToString("00");
            objective.text = "Kena " + round.Hits + " dari " + current.requiredHits;
            shoes.text = "Sepatu " + round.ShoesLeft;
            row.text = current.rowLabel;
            dialogue.text = "“" + current.dialogue + "”";
            float back = Mathf.InverseLerp(session.Catalog.NearestDistance, session.Catalog.FarthestDistance, current.distance);
            UiKit.Center(povDot, 0, Mathf.Lerp(18f, -58f, back), 22, 22);

            bool ready = round.CanCharge || round.Charging;
            throwFace.color = ready ? UiKit.Mint : new Color(0.35f, 0.55f, 0.5f, 0.75f);
            throwText.text = round.Charging ? "Lepas!" : "Lempar";
            float wave = settings.reducedMotion ? 0f : 0.03f * Mathf.Sin(clock * 7f);
            throwRing.transform.localScale = Vector3.one * (round.Charging ? 1.12f + wave : 1.04f);

            float height = HudLayout.Power.H - 16f, power = round.Power;
            float fill = Mathf.Max(40f, height * power);
            UiKit.Center(powerFill.rectTransform, 0, (fill - height) / 2f, 40, fill);
            powerFill.enabled = round.Charging;
            powerFill.color = Color.Lerp(UiKit.Mint, UiKit.Coral, Mathf.InverseLerp(0.55f, 1f, power));
            UiKit.Center(powerMark.rectTransform, 0, height * (power - 0.5f), 56, 8);

            toastLeft = Mathf.Max(0f, toastLeft - dt);
            toast.gameObject.SetActive(toastLeft > 0f);
            float pop = settings.reducedMotion ? 1f : Mathf.Lerp(1f, 1.25f, Mathf.InverseLerp(ToastSeconds - 0.15f, ToastSeconds, toastLeft));
            toast.localScale = Vector3.one * pop;
        }
    }

    /// <summary>Reports finger down and up. Sliding off the button still counts as a release.</summary>
    public sealed class HoldButton : MonoBehaviour, IPointerDownHandler, IPointerUpHandler
    {
        int finger;
        bool held;

        public event Action Pressed;
        public event Action Released;

        public void OnPointerDown(PointerEventData e)
        {
            if (held) return;
            held = true;
            finger = e.pointerId;
            transform.localScale = Vector3.one * 0.95f;
            if (Pressed != null) Pressed();
        }

        public void OnPointerUp(PointerEventData e)
        {
            if (!held || e.pointerId != finger) return;
            held = false;
            transform.localScale = Vector3.one;
            if (Released != null) Released();
        }

        void OnDisable()
        {
            held = false;
            transform.localScale = Vector3.one;
        }
    }
}
