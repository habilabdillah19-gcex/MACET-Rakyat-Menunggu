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
        const float ToastSeconds = 1.1f, AnswerSeconds = 2.6f;
        /// <summary>What Minimap.png shows, from render_minimap.py: metres across, and the metres ahead of the lane at its centre.</summary>
        const float MapSpan = 150f, MapAhead = 8f, MapAside = 5f;

        GameSession session;
        Text score, level, objective, shoes, row, dialogue, toastTitle, toastNote, throwText;
        Text hornCount;
        Image throwFace, throwRing, powerFill, powerMark, hornRing;
        HitBurst burst;
        RectTransform toast, povDot, povHalo, powerTrack;
        float toastLeft, answerLeft, clock;
        string answer;

        public HoldButton ThrowButton { get; private set; }
        public Button PauseButton { get; private set; }
        public Button HornButton { get; private set; }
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
            Image title = Pill("Title", HudLayout.Title, UiKit.Panel);
            Image badge = UiKit.Capsule("Badge", title.transform, UiKit.Chili, 56);
            UiKit.Center(badge.rectTransform, -178, 0, 56, 56);
            UiKit.Label("Mark", badge.transform, "!", 38, UiKit.Cream);
            UiKit.LabelAt("Name", title.transform, "MACET", 24, UiKit.Chili, 36, 18, 340, 32, true, TextAnchor.MiddleLeft);
            UiKit.LabelAt("Tagline", title.transform, "Rakyat Menunggu", 28, UiKit.Ink, 36, -14, 340, 38, true, TextAnchor.MiddleLeft);

            Image scorePill = Pill("Score", HudLayout.Score, UiKit.Panel);
            UiKit.LabelAt("Caption", scorePill.transform, "SKOR", 18, UiKit.Muted, 0, 22, 130, 24);
            score = UiKit.Display(UiKit.LabelAt("Value", scorePill.transform, "0", 34, UiKit.Chili, 0, -10, 130, 44));

            Image levelDisc = Pill("Level", HudLayout.Level, UiKit.Panel);
            UiKit.Ring("Ring", levelDisc.transform, UiKit.Chili);
            UiKit.LabelAt("Caption", levelDisc.transform, "LV", 16, UiKit.Muted, 0, 18, 60, 22);
            level = UiKit.Display(UiKit.LabelAt("Value", levelDisc.transform, "01", 28, UiKit.Ink, 0, -8, 60, 38));

            PauseButton = UiKit.Button("Pause", transform, null, UiKit.Panel, UiKit.Ink, HudLayout.Pause.H, 30, () => session.Pause());
            UiKit.Place((RectTransform)PauseButton.transform, HudLayout.Pause);
            for (int side = -1; side <= 1; side += 2)
            {
                Image bar = UiKit.Capsule("Bar", PauseButton.transform, UiKit.Ink, 10);
                UiKit.Center(bar.rectTransform, side * 10, 0, 10, 36);
            }

            Image traffic = Pill("Traffic", HudLayout.Traffic, UiKit.Panel);
            Image lamp = UiKit.Capsule("Lamp", traffic.transform, UiKit.Chili, 18);
            UiKit.Center(lamp.rectTransform, -152, 0, 18, 18);
            UiKit.LabelAt("Text", traffic.transform, "Lalu lintas berhenti", 26, UiKit.Ink, 16, 0, 296, 44, true, TextAnchor.MiddleLeft);

            objective = UiKit.LabelAt("Text", Pill("Objective", HudLayout.Objective, UiKit.Panel).transform, "", 26, UiKit.Ink, 0, 0, 330, 44);
            shoes = UiKit.LabelAt("Text", Pill("Shoes", HudLayout.Shoes, UiKit.Panel).transform, "", 26, UiKit.Chili, 0, 0, 330, 44);
        }

        void BuildFooter()
        {
            RectTransform minimap = UiKit.Node("Minimap", transform);
            UiKit.Place(minimap, HudLayout.Minimap);
            var map = minimap.gameObject.AddComponent<RawImage>();
            map.texture = Resources.Load<Texture2D>("Macet/Minimap");
            map.raycastTarget = false;
            UiKit.Ring("Ring", minimap, UiKit.Cream);
            povHalo = UiKit.Capsule("Accuracy", minimap, new Color(0.10f, 0.45f, 0.91f, 0.22f), 44).rectTransform;
            povDot = UiKit.Capsule("Position", minimap, Color.white, 26).rectTransform;
            UiKit.Center(UiKit.Capsule("Blue", povDot, new Color32(26, 115, 232, 255), 18).rectTransform, 0, 0, 18, 18);

            Image rowPill = Pill("Row", HudLayout.Row, UiKit.Panel);
            UiKit.LabelAt("Caption", rowPill.transform, "POSISI ANDA", 18, UiKit.Chili, 0, 20, 250, 24);
            row = UiKit.LabelAt("Value", rowPill.transform, "", 28, UiKit.Ink, 0, -14, 262, 38);

            Image track = Pill("Power", HudLayout.Power, UiKit.Panel);
            powerTrack = track.rectTransform;
            powerFill = UiKit.Capsule("Fill", powerTrack, UiKit.Marigold, 40);
            powerMark = UiKit.Capsule("Mark", powerTrack, UiKit.Ink, 8);

            ThrowButton = Pill("Throw", HudLayout.Throw, UiKit.Chili).gameObject.AddComponent<HoldButton>();
            throwFace = ThrowButton.GetComponent<Image>();
            throwFace.raycastTarget = true;
            throwRing = UiKit.Ring("Ring", ThrowButton.transform, UiKit.Marigold);
            throwText = UiKit.LabelAt("Text", ThrowButton.transform, "Lempar", 38, UiKit.Cream, 0, 12, 170, 54);
            UiKit.LabelAt("Hint", ThrowButton.transform, "tahan, lepas", 22, UiKit.Cream, 0, -30, 160, 32, false);
            ThrowButton.Pressed += () => session.Press();
            ThrowButton.Released += () => session.Release();

            HornButton = UiKit.Button("Horn", transform, null, UiKit.Marigold, UiKit.Ink, HudLayout.Horn.H, 28, () => session.Horn());
            UiKit.Place((RectTransform)HornButton.transform, HudLayout.Horn);
            hornRing = UiKit.Ring("Ring", HornButton.transform, UiKit.Cream);
            UiKit.LabelAt("Text", HornButton.transform, "Klakson", 26, UiKit.Ink, 0, 14, 124, 38);
            hornCount = UiKit.LabelAt("Count", HornButton.transform, "", 20, UiKit.Ink, 0, -20, 122, 32, false);

            dialogue = UiKit.Label("Text", Pill("Dialogue", HudLayout.Dialogue, UiKit.Panel).transform, "", 26, UiKit.Ink, false);
            dialogue.rectTransform.offsetMin = new Vector2(30, 6);
            dialogue.rectTransform.offsetMax = new Vector2(-30, -6);
        }

        void BuildToast()
        {
            toast = Pill("Toast", HudLayout.Toast, UiKit.Panel).rectTransform;
            toastTitle = UiKit.Display(UiKit.LabelAt("Title", toast, "", 52, UiKit.Ink, 0, 24, 460, 84));
            toastNote = UiKit.LabelAt("Note", toast, "", 30, UiKit.Ink, 0, -46, 460, 44);
            toast.gameObject.SetActive(false);
            burst = UiKit.Node("HitBurst", transform).gameObject.AddComponent<HitBurst>();
            UiKit.Place((RectTransform)burst.transform, HudLayout.Toast);
            burst.Build();
            burst.transform.SetAsFirstSibling();
        }

        void Toast(string title, string note, Color color)
        {
            toastTitle.text = title;
            toastTitle.color = color;
            toastNote.text = note;
            toastLeft = ToastSeconds;
        }

        /// <summary>A hit gets the whole party instead of a plain message.</summary>
        void Cheer(string title, ThrowResult r)
        {
            toastTitle.text = title;
            toastLeft = 0f;
            burst.Play(title, r.Points, r.Combo);
        }

        void ShowResult(ThrowResult r)
        {
            if (r.Success)
            {
                answer = PressConference.Hit(session.Level.id, session.Round.Hits);
                answerLeft = AnswerSeconds;
            }
            switch (r.Outcome)
            {
                case ThrowOutcome.Screened: Toast("Kena tirai!", "Lempar lewat celahnya", UiKit.Chili); break;
                case ThrowOutcome.ConvoyCar: Toast("Bukan yang itu", ConvoyCar.All[r.Variant].Remark, UiKit.Chili); break;
                case ThrowOutcome.Hit: Cheer("HIT!", r); break;
                case ThrowOutcome.Bullseye: Cheer("TEPAT!", r); break;
                case ThrowOutcome.Blocked: Toast("Terhalang", "Tunggu celahnya", UiKit.Chili); break;
                case ThrowOutcome.WrongVehicle: Toast("Salah mobil!", r.Points < 0 ? r.Points.ToString() : "Itu mobil warga", UiKit.Chili); break;
                case ThrowOutcome.TooShort: Toast("Kurang kuat", "Tahan lebih lama", UiKit.Ink); break;
                case ThrowOutcome.TooFar: Toast("Terlalu kuat", "Lepas lebih cepat", UiKit.Ink); break;
                case ThrowOutcome.TooEarly: Toast("Terlalu cepat", "Tunggu mobil lebih dekat", UiKit.Ink); break;
                case ThrowOutcome.TooLate: Toast("Terlambat", "Lempar lebih awal", UiKit.Ink); break;
            }
        }

        void ShowEscape() { Toast("Lolos", "Tunggu rombongan berikutnya", UiKit.Ink); }

        /// <summary>Call when an attempt starts, so the last toast of the previous one is gone.</summary>
        public void ResetAttempt()
        {
            toastLeft = answerLeft = 0f;
            burst.Stop();
        }

        /// <summary>dt is 0 while paused, which freezes every HUD animation.</summary>
        public void Render(float dt, GameSettings settings)
        {
            ThrowRound round = session.Round;
            LevelDefinition current = session.Level;
            clock += dt;

            score.text = round.Score.ToString();
            level.text = current.id.ToString("00");
            objective.text = "Kena " + round.Hits + " dari " + current.requiredHits;
            shoes.text = round.Shoe.Name + " " + round.ShoesLeft;
            row.text = current.rowLabel;
            answerLeft = Mathf.Max(0f, answerLeft - dt);
            dialogue.text = answerLeft > 0f ? "Pejabat: “" + answer + "”" : "“" + current.dialogue + "”";
            dialogue.color = answerLeft > 0f ? UiKit.Chili : UiKit.Ink;
            float mapScale = HudLayout.Minimap.W / MapSpan;
            float mapX = -MapAside * mapScale, mapY = (-current.distance - MapAhead) * mapScale;
            float pulse = settings.reducedMotion ? 44f : 44f + 8f * Mathf.Sin(clock * 2.5f);
            UiKit.Center(povHalo, mapX, mapY, pulse, pulse);
            UiKit.Center(povDot, mapX, mapY, 26, 26);

            bool ready = round.CanCharge || round.Charging;
            throwFace.color = ready ? UiKit.Chili : new Color(0.62f, 0.42f, 0.4f, 0.8f);
            throwText.text = round.Charging ? "Lepas!" : "Lempar";
            float wave = settings.reducedMotion ? 0f : 0.03f * Mathf.Sin(clock * 7f);
            throwRing.transform.localScale = Vector3.one * (round.Charging ? 1.12f + wave : 1.04f);

            float height = HudLayout.Power.H - 16f, power = round.Power;
            float fill = Mathf.Max(40f, height * power);
            UiKit.Center(powerFill.rectTransform, 0, (fill - height) / 2f, 40, fill);
            powerFill.enabled = round.Charging;
            powerFill.color = Color.Lerp(UiKit.Marigold, UiKit.Chili, Mathf.InverseLerp(0.55f, 1f, power));
            UiKit.Center(powerMark.rectTransform, 0, height * (power - 0.5f), 56, 8);

            bool honking = round.HornTime > 0f;
            HornButton.interactable = !round.Finished;
            hornCount.text = honking ? "mereka kaget" : round.HornCalm > 0f ? "mereka kebal" : "bikin kaget";
            hornRing.transform.localScale = Vector3.one * (honking ? 1.15f + wave * 2f : 1.04f);

            burst.Render(dt, settings.reducedMotion);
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
