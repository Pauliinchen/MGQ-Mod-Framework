//----------------------------------------------------------------
//  CrashWatchTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Created
//
//----------------------------------------------------------------

using System;
using System.IO;
using System.Runtime.InteropServices;
using MGQParadox.ModFramework.Runtime;
using MGQParadox.ModFramework.Tests.Mods;
using MGQParadox.ModFramework.Windows;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers what the player and a bug report get to read of an error of the game's own program.
/// </summary>
public sealed unsafe class CrashWatchTests
{
    /// <summary>
    /// The words the tests hand over.
    /// </summary>
    private static readonly CrashWords Words =
        new("Logs/Crashes", "Crash report", "Game", "The game has to close.", "It came in %s.", "Only %s MB were left.", "The report is in %s.");

    /// <summary>
    /// Asserts that an access violation in a loaded file is named with the file and the address, that
    /// the report lists it with the versions, and that the message names the file and the report.
    /// </summary>
    [Fact]
    public void Tell_NamesTheFileTheErrorCameIn()
    {
        using var game = new TempFolder();
        var inside = NativeLibrary.GetExport(NativeLibrary.Load("kernel32.dll"), "GetTickCount");
        var record = new ExceptionRecord { Code = 0xC0000005, Address = inside, ParameterCount = 2, Kind = 1, Target = 0x10 };
        var error = new ExceptionPointers { Record = &record };

        var report = CrashReport.Of(&error, true, "Versions\r\n  Level_Cap 1.2.0, on\r\n") with { Memory = new MemoryReading(1900, 140, 1500) };
        var message = CrashWatch.Tell(Words, report, game.Path);

        var file = Path.Combine("Logs", "Crashes", report.FileName);
        Assert.Equal($"The game has to close.\n\nIt came in {report.Module}.\n\nOnly 140 MB were left.\n\nThe report is in {file}.", message);
        Assert.Matches("(?i)^kernel(32|base)\\.dll$", report.Module);
        var text = File.ReadAllText(Path.Combine(game.Path, file));
        Assert.StartsWith("Crash report, ", text, StringComparison.Ordinal);
        Assert.Contains($"access violation (0xC0000005) writing to 0x00000010, at {report.Module}+0x", text, StringComparison.Ordinal);
        Assert.Contains("1900 MB used, 140 MB free", text, StringComparison.Ordinal);
        Assert.Contains("Level_Cap 1.2.0, on", text, StringComparison.Ordinal);
    }

    /// <summary>
    /// Asserts that a report that cannot be written still gives a message, which then names no file.
    /// </summary>
    [Fact]
    public void Tell_WithoutARoomForTheReport_StillWordsTheMessage()
    {
        using var game = new TempFolder();
        game.Put("Logs", [1]);
        var report = new CrashReport("error (0x00000001), at 0x00000000", null, [], false, null, "", DateTime.Now);

        Assert.Equal("The game has to close.", CrashWatch.Tell(Words, report, game.Path));
    }
}
