using UnityEngine;

namespace Macet
{
    /// <summary>Animates the separate story scene. It has no input, score or HUD.</summary>
    public sealed class StoryStage : MonoBehaviour
    {
        public const float Duration = 7f;

        public Camera view;
        public Transform cameraStart, cameraEnd, look, arm, forearm;

        Quaternion armRest, forearmRest;

        public float Clock { get; private set; }

        void Awake()
        {
            armRest = arm.localRotation;
            forearmRest = forearm.localRotation;
            Pose();
        }

        public void Tick(float dt)
        {
            Clock += dt;
            Pose();
        }

        void Pose()
        {
            Vector3 position = Vector3.Lerp(cameraStart.position, cameraEnd.position, Clock / Duration);
            view.transform.SetPositionAndRotation(position, Quaternion.LookRotation(look.position - position, Vector3.up));
            arm.localRotation = armRest * Quaternion.Euler(0f, 7f - 5f * Mathf.Sin(Clock * 3.6f), 0f);
            forearm.localRotation = forearmRest * Quaternion.Euler(0f, -15f * Mathf.Sin(Clock * 6.5f), 0f);
        }
    }
}
