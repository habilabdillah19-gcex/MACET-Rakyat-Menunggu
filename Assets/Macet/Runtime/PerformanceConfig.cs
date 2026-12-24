using UnityEngine;

namespace Macet
{
    /// <summary>Quality presets. The values are starting points, not measured on a device yet.</summary>
    public static class PerformanceConfig
    {
        public static readonly string[] Names = { "Rendah", "Sedang", "Tinggi" };

        public static void Apply(int quality)
        {
            QualitySettings.vSyncCount = 0;
            QualitySettings.shadows = quality == 0 ? ShadowQuality.Disable : ShadowQuality.All;
            QualitySettings.shadowDistance = quality == 2 ? 80f : 50f;
            QualitySettings.shadowResolution = quality == 2 ? ShadowResolution.High : ShadowResolution.Medium;
            QualitySettings.shadowCascades = quality == 2 ? 2 : 1;
            QualitySettings.antiAliasing = quality == 0 ? 0 : quality == 1 ? 2 : 4;
            QualitySettings.pixelLightCount = 1;
            Application.targetFrameRate = quality == 2 ? 60 : 30;
        }
    }
}
