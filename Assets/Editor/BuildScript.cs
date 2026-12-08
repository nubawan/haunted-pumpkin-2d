using System.Linq;
using UnityEditor;
using UnityEditor.Build.Reporting;

// Command-line builds: Unity.exe -batchmode -quit -projectPath . -executeMethod BuildScript.Windows (or .Android)
public static class BuildScript
{
    public static void Windows() => Build("Builds/Windows/Pumpkin.exe", BuildTarget.StandaloneWindows64);

    public static void Android()
    {
        EditorUserBuildSettings.buildAppBundle = false; // .apk for sideloading, not .aab
        Build("Builds/Android/Pumpkin.apk", BuildTarget.Android);
    }

    static void Build(string path, BuildTarget target)
    {
        var scenes = EditorBuildSettings.scenes.Where(s => s.enabled).Select(s => s.path).ToArray();
        var report = BuildPipeline.BuildPlayer(scenes, path, target, BuildOptions.None);
        EditorApplication.Exit(report.summary.result == BuildResult.Succeeded ? 0 : 1);
    }
}
