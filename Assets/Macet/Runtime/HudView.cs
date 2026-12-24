using Macet.Core;
using UnityEngine;
using UnityEngine.UI;

namespace Macet
{
    /// <summary>
    /// Gameplay HUD. Everything is drawn at fixed screen positions from <see cref="HudLayout"/>;
    /// it has no reference to the 3D scene.
    /// </summary>
    public sealed class HudView : MonoBehaviour
    {
        const int DashCount = 9;
        const float ToastSeconds = 0.8f;

        GameSession session;
        Text score, level, objective, cueLabel, row, dialogue, toastPoints, toastNote, exclamation;
        Image iconRing, pulse, progress, protestFace, token, povDot, traceRing;
        RectTransform toast, dashes, minimap;
        Button protest;
        float toastLeft, pulseClock;

        public Button ProtestButton { get { return protest; } }
        public Button PauseButton { get; private set; }
        public bool TokenVisible { get { return token.gameObject.activeInHierarchy; } }

        public void Build(GameSession gameSession, Sprite tokenSprite, System.Action toggleTrace)
        {
            session = gameSession;
            BuildHeader();
            BuildIcon(tokenSprite);
            BuildFooter(toggleTrace);
            BuildToast();
            session.Scored += ShowScore;
            session.CueMissed += ShowMiss;
        }

        void OnDestroy()
        {
            if (session == null) return;
            session.Scored -= ShowScore;
            session.CueMissed -= ShowMiss;
        }

        Image Pill(string label, UiRect rect, Color color)
        {
            Image pill = UiKit.Capsule(label, transform, color, rect.H);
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

            Image goal = Pill("Objective", HudLayout.Objective, UiKit.Ink);
            objective = UiKit.LabelAt("Text", goal.transform, "", 24, UiKit.OffWhite, 0, 0, 330, 44);
        }

        void BuildIcon(Sprite tokenSprite)
        {
            Image caption = Pill("CueLabel", HudLayout.CueLabel, UiKit.Ink);
            cueLabel = UiKit.Label("Text", caption.transform, "", 23, UiKit.Mint);

            dashes = UiKit.Fill("Trace", transform);
            for (int i = 0; i < DashCount; i++)
            {
                float t = (i + 0.5f) / DashCount;
                float x0, y0, x1, y1;
                HudLayout.TracePoint(t - 0.03f, out x0, out y0);
                HudLayout.TracePoint(t + 0.03f, out x1, out y1);
                Image dash = UiKit.Capsule("Dash", dashes, UiKit.Mint, 7);
                UiKit.Place(dash.rectTransform, new UiRect((x0 + x1) / 2 - 12, (y0 + y1) / 2 - 3.5f, 24, 7));
                dash.rectTransform.localRotation = Quaternion.Euler(0, 0, Mathf.Atan2(y0 - y1, x1 - x0) * Mathf.Rad2Deg);
            }

            RectTransform icon = UiKit.Node("SatireIcon", transform);
            UiKit.Place(icon, HudLayout.Icon);
            pulse = UiKit.Ring("Pulse", icon, UiKit.MintLight);
            Image face = UiKit.Capsule("Face", icon, UiKit.Ink, HudLayout.Icon.H);
            UiKit.Center(face.rectTransform, 0, 0, HudLayout.Icon.W, HudLayout.Icon.H);
            iconRing = UiKit.Ring("Ring", icon, UiKit.Mint);
            progress = UiKit.Ring("Progress", icon, UiKit.Amber);
            progress.rectTransform.offsetMin = Vector2.one * 14;
            progress.rectTransform.offsetMax = Vector2.one * -14;
            progress.type = Image.Type.Filled;
            progress.fillMethod = Image.FillMethod.Radial360;
            progress.fillOrigin = (int)Image.Origin360.Top;
            exclamation = UiKit.Label("Mark", icon, "!", 72, UiKit.Mint);

            token = UiKit.Node("Token", transform).gameObject.AddComponent<Image>();
            token.sprite = tokenSprite;
            token.preserveAspect = true;
            token.raycastTarget = false;
        }

        void BuildFooter(System.Action toggleTrace)
        {
            Image map = Pill("Minimap", HudLayout.Minimap, UiKit.Ink);
            minimap = map.rectTransform;
            UiKit.Ring("Ring", minimap, UiKit.Mint);
            Image cross = UiKit.Capsule("CrossStreet", minimap, UiKit.Muted, 18);
            UiKit.Center(cross.rectTransform, 0, 42, 136, 18);
            Image road = UiKit.Capsule("Road", minimap, UiKit.Muted, 18);
            UiKit.Center(road.rectTransform, 0, -14, 18, 112);
            povDot = UiKit.Capsule("Position", minimap, UiKit.Mint, 22);

            Image rowPill = Pill("Row", HudLayout.Row, UiKit.Ink);
            UiKit.LabelAt("Caption", rowPill.transform, "POSISI ANDA", 18, UiKit.Mint, 0, 20, 250, 24);
            row = UiKit.LabelAt("Value", rowPill.transform, "", 28, UiKit.OffWhite, 0, -14, 262, 38);

            Button trace = UiKit.Button("TraceToggle", transform, null, UiKit.Ink, UiKit.Mint, HudLayout.Trace.H, 30, toggleTrace);
            UiKit.Place((RectTransform)trace.transform, HudLayout.Trace);
            traceRing = UiKit.Ring("Ring", trace.transform, UiKit.Mint);
            UiKit.LabelAt("Text", trace.transform, "Jejak", 22, UiKit.OffWhite, 0, 0, 76, 30);

            protest = UiKit.Button("Protest", transform, null, UiKit.Mint, UiKit.InkText, HudLayout.Protest.H, 40, () => session.Press());
            UiKit.Place((RectTransform)protest.transform, HudLayout.Protest);
            protestFace = (Image)protest.targetGraphic;
            UiKit.LabelAt("Mark", protest.transform, "!", 76, UiKit.InkText, 0, 22, 100, 90);
            UiKit.LabelAt("Text", protest.transform, "Protes!", 30, UiKit.InkText, 0, -42, 140, 40);

            Image speech = Pill("Dialogue", HudLayout.Dialogue, UiKit.Forest);
            dialogue = UiKit.Label("Text", speech.transform, "", 28, UiKit.OffWhite, false);
            dialogue.rectTransform.offsetMin = new Vector2(30, 6);
            dialogue.rectTransform.offsetMax = new Vector2(-30, -6);
        }

        void BuildToast()
        {
            Image pill = Pill("Toast", HudLayout.Toast, UiKit.Forest);
            toast = pill.rectTransform;
            toastPoints = UiKit.LabelAt("Points", toast, "", 60, UiKit.Mint, 0, 22, 360, 72);
            toastNote = UiKit.LabelAt("Note", toast, "", 28, UiKit.OffWhite, 0, -42, 360, 40);
            toast.gameObject.SetActive(false);
        }

        void ShowScore(int points, int combo)
        {
            toastPoints.text = "+" + points;
            toastNote.text = combo > 1 ? "Kombo " + combo : "Mantap!";
            toastLeft = ToastSeconds;
        }

        void ShowMiss()
        {
            toastPoints.text = "Lewat";
            toastNote.text = "Kombo mulai lagi";
            toastLeft = ToastSeconds;
        }

        /// <summary>Call when an attempt starts, so the last toast of the previous one is gone.</summary>
        public void ResetAttempt() { toastLeft = 0f; }

        /// <summary>dt is 0 while paused, which freezes every HUD animation.</summary>
        public void Render(float dt, GameSettings settings)
        {
            VirtualCue cue = session.Cue;
            LevelDefinition current = session.Level;
            bool active = cue.Status == CueStatus.Active;
            bool animating = cue.Status == CueStatus.Animating;

            score.text = session.Score.Score.ToString();
            level.text = current.id.ToString("00");
            objective.text = "Target " + session.Score.Hits + "/" + current.requiredHits
                + " · Sisa " + (cue.Status == CueStatus.Finished ? 0 : cue.TotalCues - cue.CueIndex);
            row.text = current.rowLabel;
            dialogue.text = "“" + current.dialogue + "”";
            UiKit.Center(povDot.rectTransform, 0, Mathf.Lerp(18f, -58f, current.scenicView), 22, 22);

            cueLabel.text = active ? "Ikon satire · aktif" : "Ikon satire · tunggu";
            Color state = active ? UiKit.Mint : UiKit.Muted;
            cueLabel.color = exclamation.color = iconRing.color = state;
            progress.enabled = active;
            progress.fillAmount = 1f - cue.Progress;
            protest.interactable = session.CanPress;

            pulseClock += dt;
            float wave = settings.reducedMotion ? 0f : 0.5f + 0.5f * Mathf.Sin(pulseClock * 5f);
            float burst = cue.Status == CueStatus.Feedback ? cue.Progress : -1f;
            if (burst >= 0f)
            {
                pulse.transform.localScale = Vector3.one * (settings.reducedMotion ? 1.15f : 1f + 0.8f * burst);
                pulse.color = new Color(UiKit.MintLight.r, UiKit.MintLight.g, UiKit.MintLight.b, 1f - burst);
            }
            else
            {
                pulse.transform.localScale = Vector3.one * (1.08f + 0.08f * wave);
                pulse.color = new Color(UiKit.Mint.r, UiKit.Mint.g, UiKit.Mint.b, active ? 0.45f : 0f);
            }

            bool trace = settings.showTrace;
            dashes.gameObject.SetActive(trace);
            traceRing.color = trace ? UiKit.Mint : UiKit.Muted;
            token.gameObject.SetActive(trace || animating);
            float x, y, t = animating ? cue.Progress : 0f;
            HudLayout.TracePoint(t, out x, out y);
            UiKit.Place(token.rectTransform, new UiRect(x - 42, y - 42, 84, 84));
            token.rectTransform.localScale = Vector3.one * Mathf.Lerp(1f, 0.55f, t);
            token.rectTransform.localRotation = Quaternion.Euler(0, 0, settings.reducedMotion ? 0f : -220f * t);

            toastLeft = Mathf.Max(0f, toastLeft - dt);
            toast.gameObject.SetActive(toastLeft > 0f);
            float pop = settings.reducedMotion ? 1f : Mathf.Lerp(1f, 1.12f, Mathf.InverseLerp(ToastSeconds - 0.15f, ToastSeconds, toastLeft));
            toast.localScale = Vector3.one * pop;
        }
    }
}
