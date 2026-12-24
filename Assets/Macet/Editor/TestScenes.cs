using UnityEngine.TestTools;

namespace Macet.Editor
{
    /// <summary>Makes sure the scenes exist before Play Mode tests load them.</summary>
    public sealed class TestScenes : IPrebuildSetup
    {
        public void Setup() { ProjectBuilder.EnsureScenes(); }
    }
}
