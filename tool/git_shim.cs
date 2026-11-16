using System;
using System.Diagnostics;
using System.Linq;

internal static class GitShim
{
    private const string GitPath =
        @"C:\Program Files\Microsoft Visual Studio\18\Insiders\Common7\IDE\CommonExtensions\Microsoft\TeamFoundation\Team Explorer\Git\cmd\git.exe";

    private static string Quote(string value)
    {
        if (value.Length == 0)
        {
            return "\"\"";
        }

        if (!value.Any(character => char.IsWhiteSpace(character) || character == '"'))
        {
            return value;
        }

        return "\"" + value.Replace("\\", "\\\\").Replace("\"", "\\\"") + "\"";
    }

    public static int Main(string[] args)
    {
        var startInfo = new ProcessStartInfo
        {
            FileName = GitPath,
            Arguments =
                "-c safe.directory=C:/flutter " + string.Join(" ", args.Select(Quote)),
            UseShellExecute = false,
        };

        using (var process = Process.Start(startInfo))
        {
            process.WaitForExit();
            return process.ExitCode;
        }
    }
}
