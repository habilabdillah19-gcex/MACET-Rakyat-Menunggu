using System;
using System.IO;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEngine;

namespace Macet.Editor
{
    /// <summary>Debug APK, from the menu or from CI. Release signing is deliberately not handled here.</summary>
    public static class AndroidBuild
    {
        const string DefaultPath = "build/Android/Nimpuk-Nimpuk-debug.apk";

        [MenuItem("MACET/Build Debug APK")]
        static void FromMenu()
        {
            BuildReport report = Build(DefaultPath);
            if (report.summary.result == BuildResult.Succeeded) EditorUtility.RevealInFinder(DefaultPath);
        }

        /// <summary>CI entry point: -executeMethod Macet.Editor.AndroidBuild.Ci</summary>
        public static void Ci()
        {
            try
            {
                BuildReport report = Build(Argument("-customBuildPath") ?? DefaultPath);
                EditorApplication.Exit(report.summary.result == BuildResult.Succeeded ? 0 : 1);
            }
            catch (Exception e)
            {
                Debug.LogException(e);
                EditorApplication.Exit(1);
            }
        }

        static BuildReport Build(string path)
        {
            ProjectBuilder.EnsureScenes();
            NamedBuildTarget android = NamedBuildTarget.Android;
            PlayerSettings.SetScriptingBackend(android, ScriptingImplementation.IL2CPP);
            PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64;
            PlayerSettings.Android.useCustomKeystore = false;
            EditorUserBuildSettings.buildAppBundle = false;

            Directory.CreateDirectory(Path.GetDirectoryName(Path.GetFullPath(path)));
            BuildReport report = BuildPipeline.BuildPlayer(new BuildPlayerOptions
            {
                scenes = new[] { ProjectBuilder.GameScene, ProjectBuilder.StoryScene },
                locationPathName = path,
                targetGroup = BuildTargetGroup.Android,
                target = BuildTarget.Android,
                options = BuildOptions.Development
            });
            Debug.Log("MACET build " + report.summary.result + ", " + report.summary.totalErrors + " errors, "
                + report.summary.totalSize / (1024 * 1024) + " MB, " + path);
            return report;
        }

        static string Argument(string name)
        {
            string[] args = Environment.GetCommandLineArgs();
            int i = Array.IndexOf(args, name);
            return i >= 0 && i + 1 < args.Length ? args[i + 1] : null;
        }
    }
}
