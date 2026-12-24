using Macet.Core;
using UnityEngine;

namespace Macet
{
    /// <summary>The noise of a blocked junction, and the convoy's siren that swells as it comes closer.</summary>
    public sealed class StreetSound : MonoBehaviour
    {
        const float StreetVolume = 0.85f, MenuShare = 0.4f, ConvoyVolume = 0.6f, FadePerSecond = 1.6f;

        AudioSource street, convoy;

        public void Build()
        {
            street = Loop("Street");
            convoy = Loop("Convoy");
        }

        AudioSource Loop(string clip)
        {
            var source = gameObject.AddComponent<AudioSource>();
            source.clip = Resources.Load<AudioClip>("Macet/Audio/" + clip);
            source.loop = true;
            source.volume = 0f;
            source.Play();
            return source;
        }

        /// <param name="nearness">0 when the convoy is out of sight, 1 when it is right in front.</param>
        public void Render(GamePhase phase, float nearness, float dt)
        {
            bool inStreet = phase == GamePhase.Playing || phase == GamePhase.StoryCutscene;
            float level = phase == GamePhase.Paused ? 0f : inStreet || phase == GamePhase.Ready ? 1f : MenuShare;
            street.volume = Mathf.MoveTowards(street.volume, StreetVolume * level, FadePerSecond * dt);
            convoy.volume = Mathf.MoveTowards(convoy.volume, inStreet ? ConvoyVolume * nearness * nearness : 0f, FadePerSecond * dt);
        }
    }
}
