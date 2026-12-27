//----------------------------------------------------------------
//  CrashReport.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using MGQParadox.ModFramework.Runtime;

namespace MGQParadox.ModFramework.Windows;

/// <summary>
/// The words the scripts hand over for the report and the message, a %s standing for what each names.
/// </summary>
/// <param name="Folder">The folder of the crash reports, relative to the game folder.</param>
/// <param name="ReportTitle">What the first line of a report starts with.</param>
/// <param name="Title">The message's title.</param>
/// <param name="Closes">That the game has to close.</param>
/// <param name="CameIn">Which file the error came in.</param>
/// <param name="LittleMemory">How little memory was left.</param>
/// <param name="Report">Where the report is.</param>
internal sealed record CrashWords(string Folder, string ReportTitle, string Title, string Closes, string CameIn, string LittleMemory, string Report);

/// <summary>
/// What is known of an error of the game's own program.
/// </summary>
/// <param name="What">What failed and where, such as "access violation (0xC0000005) writing to 0x00000010, at RGSS301.dll+0x1234".</param>
/// <param name="Module">The file the error came in, such as "RGSS301.dll"; <see langword="null"/> for no file's code.</param>
/// <param name="Trace">The places in the files' code the failed thread came through, the last first.</param>
/// <param name="GameThread">Whether the game's own thread failed.</param>
/// <param name="Memory">The game's memory; <see langword="null"/> when it could not be read.</param>
/// <param name="Versions">The versions of the game and the mods, as lines.</param>
/// <param name="At">When it failed, in local time.</param>
internal sealed unsafe record CrashReport(string What, string? Module, IReadOnlyList<string> Trace, bool GameThread, MemoryReading? Memory, string Versions, DateTime At)
{
    /// <summary>
    /// How many of the log's last lines the report holds.
    /// </summary>
    public const int LogLines = 30;

    /// <summary>
    /// The most places the trace lists.
    /// </summary>
    private const int TracePlaces = 24;

    /// <summary>
    /// How much of the failed thread's stack is searched for the trace, in values of 4 bytes.
    /// </summary>
    private const int StackValues = 2048;

    /// <summary>
    /// Where the stack's address lies in the registers Windows keeps of a 32-bit thread (CONTEXT.Esp).
    /// </summary>
    private const int StackPointerAt = 0xC4;

    /// <summary>
    /// STATUS_ACCESS_VIOLATION.
    /// </summary>
    private const uint AccessViolation = 0xC0000005;

    /// <summary>
    /// Gets the name of the report's file, after the time as the scripts name theirs.
    /// </summary>
    public string FileName => At.ToString("yyyy-MM-dd HH-mm-ss", CultureInfo.InvariantCulture) + " program.txt";

    /// <summary>
    /// Reads an error while the thread it came in waits.
    /// </summary>
    /// <param name="error">The error.</param>
    /// <param name="gameThread">Whether the game's own thread failed.</param>
    /// <param name="versions">The versions of the game and the mods, as lines.</param>
    /// <returns>The report.</returns>
    public static CrashReport Of(ExceptionPointers* error, bool gameThread, string versions)
    {
        var record = error->Record;
        var module = NativeMethods.FileOfModuleContaining(record->Address) is { } file ? Path.GetFileName(file) : null;
        var stack = sizeof(nint) == 4 && error->Context != null ? *(uint*)(error->Context + StackPointerAt) : 0;
        return new CrashReport($"{Named(record)}, at {PlaceOf(record->Address)}", module, TraceOf(stack), gameThread, MemoryUsage.Read(), versions, DateTime.Now);
    }

    /// <summary>
    /// Reports that the engine closes the game itself while the thread that does waits.
    /// </summary>
    /// <param name="code">The error code it gives.</param>
    /// <param name="stack">An address on the thread's stack inside the last call.</param>
    /// <param name="gameThread">Whether it is the game's own thread.</param>
    /// <param name="versions">The versions of the game and the mods, as lines.</param>
    /// <returns>The report.</returns>
    public static CrashReport OfExit(uint code, uint stack, bool gameThread, string versions) =>
        new($"the engine gave up and closed the game (exit code {code})", KeyCheckTakeOver.EngineFile, TraceOf(stack), gameThread, MemoryUsage.Read(), versions, DateTime.Now);

    /// <summary>
    /// Words the message.
    /// </summary>
    /// <param name="words">The words.</param>
    /// <param name="file">The report's file; <see langword="null"/> when it could not be written.</param>
    /// <returns>The text.</returns>
    public string Message(CrashWords words, string? file)
    {
        var lines = new List<string> { words.Closes };
        if (Module is not null)
        {
            lines.Add(Fill(words.CameIn, Module));
        }

        if (Memory is { Short: true } memory)
        {
            lines.Add(Fill(words.LittleMemory, memory.FreeMb.ToString(CultureInfo.InvariantCulture)));
        }

        if (file is not null)
        {
            lines.Add(Fill(words.Report, file));
        }

        return string.Join("\n\n", lines);
    }

    /// <summary>
    /// Writes the report.
    /// </summary>
    /// <param name="words">The words.</param>
    /// <param name="log">The log's last lines.</param>
    /// <returns>The text.</returns>
    public string Text(CrashWords words, IReadOnlyList<string> log)
    {
        var text = new StringBuilder();
        text.Append(CultureInfo.InvariantCulture, $"{words.ReportTitle}, {At:yyyy-MM-dd HH:mm:ss}\r\n\r\n");
        text.Append($"What failed:    {What}\r\n");
        text.Append($"Thread:         {(GameThread ? "the game's own" : "one beside the game's own")}\r\n");
        text.Append($"Memory:         {(Memory is { } memory ? $"{memory.UsedMb} MB used, {memory.FreeMb} MB free" : "not known")}\r\n");
        text.Append("Guard:          Closed the game, since the error came outside its scripts.\r\n\r\n");
        if (Versions.Length > 0)
        {
            text.Append(Versions).Append("\r\n");
        }

        Listed(text, "Trace, some places may be left over from earlier calls", Trace);
        text.Append("\r\n");
        Listed(text, "Log before the error", log);
        return text.ToString();
    }

    /// <summary>
    /// Adds lines under a heading.
    /// </summary>
    /// <param name="text">The report.</param>
    /// <param name="heading">The heading.</param>
    /// <param name="lines">The lines.</param>
    private static void Listed(StringBuilder text, string heading, IReadOnlyList<string> lines)
    {
        text.Append(heading).Append("\r\n");
        foreach (var line in lines)
        {
            text.Append("  ").Append(line).Append("\r\n");
        }
    }

    /// <summary>
    /// Puts what a text names in its place.
    /// </summary>
    /// <param name="text">The text.</param>
    /// <param name="value">What it names.</param>
    /// <returns>The text with it.</returns>
    private static string Fill(string text, string value) => text.Replace("%s", value, StringComparison.Ordinal);

    /// <summary>
    /// Names an error in words with its code and, for an access violation, the address.
    /// </summary>
    /// <param name="record">The error.</param>
    /// <returns>Such as "access violation (0xC0000005) writing to 0x00000010".</returns>
    private static string Named(ExceptionRecord* record)
    {
        var name = record->Code switch
        {
            AccessViolation => "access violation",
            0xC0000006 => "a file's page could not be read",
            0xC000001D => "code the processor does not know",
            0xC0000094 => "division by zero",
            0xC00000FD => "stack overflow",
            0xC0000374 => "damaged memory",
            0xC0000409 => "damaged stack",
            0xE06D7363 => "a C++ error nothing caught",
            0x40000015 => "the program gave up",
            _ => "error",
        };
        var detail = record->Code == AccessViolation && record->ParameterCount >= 2
            ? $" {(record->Kind switch { 0 => "reading from", 1 => "writing to", _ => "running code at" })} 0x{record->Target:X8}"
            : "";
        return $"{name} (0x{record->Code:X8}){detail}";
    }

    /// <summary>
    /// Names a place in a file's code.
    /// </summary>
    /// <param name="address">The address.</param>
    /// <returns>Such as "RGSS301.dll+0x1234", the bare address outside every file.</returns>
    private static string PlaceOf(nint address) =>
        NativeMethods.FileOfModuleContaining(address) is { } file
            ? $"{Path.GetFileName(file)}+0x{address - NativeMethods.ModuleContaining(address):X}"
            : $"0x{address:X8}";

    /// <summary>
    /// Lists the places calls would return to on the failed thread's stack.
    /// </summary>
    /// <param name="top">The stack's address in the last call, 0 when it is not known.</param>
    /// <returns>The places, the last call first.</returns>
    private static List<string> TraceOf(uint top)
    {
        var places = new List<string>();
        var stack = (uint*)top;
        for (var at = 0; at < StackValues && places.Count < TracePlaces; at++)
        {
            if (!MemoryUsage.Accessible((nuint)(stack + at), sizeof(uint), false))
            {
                break;
            }

            var value = (nint)stack[at];
            if (NativeMethods.ModuleContaining(value) != 0 && FollowsCall(value))
            {
                places.Add(PlaceOf(value));
            }
        }

        return places;
    }

    /// <summary>
    /// Tells whether the code before an address is a call: a near one, or one through a register or an address.
    /// </summary>
    /// <param name="address">The address.</param>
    /// <returns>Whether it is.</returns>
    private static bool FollowsCall(nint address)
    {
        if (!MemoryUsage.Accessible((nuint)(address - 6), 6, false))
        {
            return false;
        }

        var code = (byte*)address;
        return code[-5] == 0xE8 || (code[-6] == 0xFF && code[-5] == 0x15) || (code[-2] == 0xFF && (code[-1] & 0x38) == 0x10) || (code[-3] == 0xFF && (code[-2] & 0x38) == 0x10);
    }
}

/// <summary>
/// What Windows hands a filter: the error and the registers (EXCEPTION_POINTERS).
/// </summary>
[StructLayout(LayoutKind.Sequential)]
internal unsafe struct ExceptionPointers
{
    /// <summary>
    /// The error.
    /// </summary>
    public ExceptionRecord* Record;

    /// <summary>
    /// The failed thread's registers.
    /// </summary>
    public byte* Context;
}

/// <summary>
/// An error as Windows describes it (EXCEPTION_RECORD).
/// </summary>
[StructLayout(LayoutKind.Sequential)]
internal struct ExceptionRecord
{
    /// <summary>
    /// The error's code.
    /// </summary>
    public uint Code;

    /// <summary>
    /// Whether the program can go on.
    /// </summary>
    public uint Flags;

    /// <summary>
    /// The error it came from, 0 for none.
    /// </summary>
    public nint Inner;

    /// <summary>
    /// The address it came at.
    /// </summary>
    public nint Address;

    /// <summary>
    /// How many parameters follow.
    /// </summary>
    public uint ParameterCount;

    /// <summary>
    /// The first parameter: for an access violation 0 for reading, 1 for writing, 8 for running code.
    /// </summary>
    public nuint Kind;

    /// <summary>
    /// The second parameter: for an access violation the address that was not there.
    /// </summary>
    public nuint Target;
}
