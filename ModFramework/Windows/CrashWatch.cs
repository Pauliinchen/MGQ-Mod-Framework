//----------------------------------------------------------------
//  CrashWatch.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Created
//
//----------------------------------------------------------------

using System;
using System.IO;
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;
using System.Threading;
using MGQParadox.ModFramework.Runtime;

namespace MGQParadox.ModFramework.Windows;

/// <summary>
/// Tells the player when the game's own program fails, such as in the engine or a graphics driver,
/// which no script can catch: a crash report and a message, before Windows closes the game.
/// </summary>
/// <remarks>
/// The failed thread only wakes a thread made at the start and waits for it, since its own stack may
/// be used up and the lock it held may be the one a message needs.
/// </remarks>
internal static unsafe partial class CrashWatch
{
    /// <summary>
    /// The address space kept free for the report and the message, which a full memory leaves no other room for.
    /// </summary>
    private const nuint KeptBytes = 16 * 1024 * 1024;

    /// <summary>
    /// The stack kept for the filter on the game's thread after a stack overflow.
    /// </summary>
    private const uint KeptStackBytes = 64 * 1024;

    /// <summary>
    /// How long the failed thread waits before it looks whether the message shows, in milliseconds.
    /// </summary>
    private const uint LookMs = 10_000;

    /// <summary>
    /// MEM_RESERVE, address space without memory behind it.
    /// </summary>
    private const uint Reserve = 0x2000;

    /// <summary>
    /// PAGE_NOACCESS.
    /// </summary>
    private const uint NoAccess = 0x01;

    /// <summary>
    /// MEM_RELEASE, which gives reserved address space back.
    /// </summary>
    private const uint Release = 0x8000;

    /// <summary>
    /// INFINITE, a wait without an end.
    /// </summary>
    private const uint Forever = 0xFFFFFFFF;

    /// <summary>
    /// MB_ICONERROR, MB_TASKMODAL and MB_TOPMOST, as the game's own error window has them.
    /// </summary>
    private const uint ErrorBox = 0x00042010;

    /// <summary>
    /// The first exit code of a script error the engine told in a window of its own: the script's number times this, plus the line.
    /// </summary>
    private const uint ScriptErrorCodes = 0x10000;

    /// <summary>
    /// The DLL of the calls the engine ends the game with.
    /// </summary>
    private const string Kernel = "kernel32.dll";

    /// <summary>
    /// The window class of a message box.
    /// </summary>
    private const string BoxClass = "#32770";

    /// <summary>
    /// EXCEPTION_CONTINUE_SEARCH, which leaves the error to Windows: it notes the crash and closes the game.
    /// </summary>
    private const int LeaveToWindows = 0;

    /// <summary>
    /// The words of the report and the message.
    /// </summary>
    private static CrashWords? _words;

    /// <summary>
    /// The versions the report lists, empty until the scripts told them.
    /// </summary>
    private static string _about = "";

    /// <summary>
    /// The message's title and its first sentence, kept outside the managed memory for a message that cannot be worded any more.
    /// </summary>
    private static nint _title, _plainText;

    /// <summary>
    /// The address space given back before the report is written.
    /// </summary>
    private static nint _kept;

    /// <summary>
    /// The events that wake the waiting thread and tell that it is done.
    /// </summary>
    private static nint _failedEvent, _doneEvent;

    /// <summary>
    /// The filter that was set before.
    /// </summary>
    private static nint _before;

    /// <summary>
    /// Windows' id of the waiting thread.
    /// </summary>
    private static uint _watcher;

    /// <summary>
    /// 1 once an error is being told.
    /// </summary>
    private static int _telling;

    /// <summary>
    /// The error, which stays readable while the failed thread waits; <see langword="null"/> when the engine closes the game itself.
    /// </summary>
    private static ExceptionPointers* _error;

    /// <summary>
    /// The code the engine closes the game with, and where the calls that led there lie on the thread's stack.
    /// </summary>
    private static uint _exitCode, _exitStack;

    /// <summary>
    /// Windows' ExitProcess, which the engine's calls reach through <see cref="EngineExit"/>.
    /// </summary>
    private static nint _exitProcess;

    /// <summary>
    /// Windows' id of the failed thread.
    /// </summary>
    private static uint _failedThread;

    /// <summary>
    /// Windows' id of the game's thread.
    /// </summary>
    private static uint _gameThread;

    /// <summary>
    /// Watches for errors of the game's program from now on, called on the game's thread; only the first call acts, and none on JoiPlay.
    /// </summary>
    /// <param name="words">The words of the report and the message.</param>
    public static void Start(CrashWords words)
    {
        if (_words is not null || Platforms.Current == GamePlatform.JoiPlay)
        {
            return;
        }

        _words = words;
        _title = Marshal.StringToHGlobalUni(words.Title);
        _plainText = Marshal.StringToHGlobalUni(words.Closes);
        _failedEvent = CreateEventW(0, 1, 0, 0);
        _doneEvent = CreateEventW(0, 1, 0, 0);
        _gameThread = GetCurrentThreadId();
        if (_failedEvent == 0 || _doneEvent == 0 || !Threads.TryStart("crash watch", Watch))
        {
            Log.Write("crash watch: not started, so an error of the game's own program closes the game without a message");
            return;
        }

        _kept = VirtualAlloc(0, KeptBytes, Reserve, NoAccess);
        var stack = KeptStackBytes;
        SetThreadStackGuarantee(&stack);
        _before = SetUnhandledExceptionFilter((nint)(delegate* unmanaged[Stdcall]<ExceptionPointers*, int>)&Failed);
        Log.Write($"crash watch: started{(FollowEngine() ? "" : "; the engine can close the game itself without a message")}");
    }

    /// <summary>
    /// Takes the versions the report lists.
    /// </summary>
    /// <param name="versions">The lines, each with its line break.</param>
    public static void About(string versions) => _about = versions;

    /// <summary>
    /// Follows the engine's calls that end the game past the filter: its abort takes the filter out
    /// first, and a fatal error of its Ruby closes the game with an error code.
    /// </summary>
    /// <returns>Whether both calls were found.</returns>
    private static bool FollowEngine()
    {
        try
        {
            var kept = KeyCheckTakeOver.ReplaceImport(Kernel, "SetUnhandledExceptionFilter", (nint)(delegate* unmanaged[Stdcall]<nint, nint>)&KeptFilter);
            var followed = KeyCheckTakeOver.ReplaceImport(Kernel, "ExitProcess", (nint)(delegate* unmanaged[Stdcall]<uint, void>)&EngineExit, real => _exitProcess = real);
            return kept > 0 && followed > 0;
        }
        catch (InvalidOperationException ex)
        {
            Log.Write($"crash watch: {ex.Message}");
            return false;
        }
    }

    /// <summary>
    /// Answers the engine's SetUnhandledExceptionFilter without setting anything.
    /// </summary>
    /// <param name="filter">The filter the engine wants to set.</param>
    /// <returns>0, no filter before.</returns>
    [UnmanagedCallersOnly(CallConvs = [typeof(CallConvStdcall)])]
    private static nint KeptFilter(nint filter) => 0;

    /// <summary>
    /// Closes the game as the engine asks, telling the player first when it gives up on itself.
    /// </summary>
    /// <param name="code">The code, 0 for a game that ends as it should.</param>
    [UnmanagedCallersOnly(CallConvs = [typeof(CallConvStdcall)])]
    private static void EngineExit(uint code)
    {
        if (code is > 0 and < ScriptErrorCodes)
        {
            _exitCode = code;
            _exitStack = (uint)(nint)(&code);
            TellAndWait(null);
        }

        ((delegate* unmanaged[Stdcall]<uint, void>)_exitProcess)(code);
    }

    /// <summary>
    /// Takes an error nothing in the program caught and tells the player before Windows closes the game.
    /// </summary>
    /// <param name="error">The error.</param>
    /// <returns>What the filter before answers, else <see cref="LeaveToWindows"/>.</returns>
    [UnmanagedCallersOnly(CallConvs = [typeof(CallConvStdcall)])]
    private static int Failed(ExceptionPointers* error)
    {
        TellAndWait(error);
        return _before == 0 ? LeaveToWindows : ((delegate* unmanaged[Stdcall]<ExceptionPointers*, int>)_before)(error);
    }

    /// <summary>
    /// Wakes the waiting thread and waits until the player closed its message.
    /// </summary>
    /// <param name="error">The error; <see langword="null"/> when the engine closes the game itself.</param>
    private static void TellAndWait(ExceptionPointers* error)
    {
        var thread = GetCurrentThreadId();
        if (thread == _watcher)
        {
            return;
        }

        if (Interlocked.Exchange(ref _telling, 1) == 0)
        {
            _error = error;
            _failedThread = thread;
            SetEvent(_failedEvent);
        }

        // The report or the message may hang on a lock the failed thread holds, and the game must not hang with it.
        while (WaitForSingleObject(_doneEvent, LookMs) != 0 && BoxShows())
        {
        }
    }

    /// <summary>
    /// Tells whether the message shows.
    /// </summary>
    /// <returns>Whether a message box of the waiting thread is open.</returns>
    private static bool BoxShows()
    {
        fixed (char* boxClass = BoxClass)
        {
            var box = FindWindowW(boxClass, (char*)_title);
            return box != 0 && GetWindowThreadProcessId(box, null) == _watcher;
        }
    }

    /// <summary>
    /// Waits for an error and tells it, on the thread made for it.
    /// </summary>
    private static void Watch()
    {
        _watcher = GetCurrentThreadId();
        WaitForSingleObject(_failedEvent, Forever);
        if (_kept != 0)
        {
            VirtualFree(_kept, 0, Release);
        }

        try
        {
            var gameThread = _failedThread == _gameThread;
            var report = _error == null ? CrashReport.OfExit(_exitCode, _exitStack, gameThread, _about) : CrashReport.Of(_error, gameThread, _about);
            var text = Tell(_words!, report, ModFolder.GameRoot);
            fixed (char* start = text)
            {
                MessageBoxW(0, start, (char*)_title, ErrorBox);
            }
        }
        catch
        {
            // Memory may have run out, and the plain message needs none.
            MessageBoxW(0, (char*)_plainText, (char*)_title, ErrorBox);
        }

        SetEvent(_doneEvent);
    }

    /// <summary>
    /// Writes the report into its file and words the message.
    /// </summary>
    /// <param name="words">The words.</param>
    /// <param name="report">The report.</param>
    /// <param name="gameRoot">Full path of the game folder.</param>
    /// <returns>The message.</returns>
    internal static string Tell(CrashWords words, CrashReport report, string gameRoot)
    {
        Log.Write($"crash watch: the game's own program failed: {report.What}");
        var file = Write(words, report, gameRoot);
        Log.FlushAtClose();
        return report.Message(words, file);
    }

    /// <summary>
    /// Writes the report into a file named after the time.
    /// </summary>
    /// <param name="words">The words.</param>
    /// <param name="report">The report.</param>
    /// <param name="gameRoot">Full path of the game folder.</param>
    /// <returns>The file relative to the game folder; <see langword="null"/> when it could not be written.</returns>
    private static string? Write(CrashWords words, CrashReport report, string gameRoot)
    {
        try
        {
            var name = Path.Combine(words.Folder.Replace('/', '\\'), report.FileName);
            Directory.CreateDirectory(Path.Combine(gameRoot, words.Folder));
            File.WriteAllText(Path.Combine(gameRoot, name), report.Text(words, Log.Tail(CrashReport.LogLines)));
            Log.Write($"crash watch: the crash report is in {name}");
            return name;
        }
        catch (Exception ex)
        {
            Log.Write($"crash watch: the crash report could not be written: {ex.GetType().Name}: {ex.Message}");
            return null;
        }
    }

    /// <summary>
    /// Sets the filter Windows asks about an error nothing caught.
    /// </summary>
    /// <param name="filter">The filter.</param>
    /// <returns>The filter before, 0 for none.</returns>
    [LibraryImport("kernel32.dll")]
    private static partial nint SetUnhandledExceptionFilter(nint filter);

    /// <summary>
    /// Keeps a part of the calling thread's stack for the filter after a stack overflow.
    /// </summary>
    /// <param name="bytes">The bytes to keep; the bytes kept before afterwards.</param>
    /// <returns>Non-zero when they are kept.</returns>
    [LibraryImport("kernel32.dll")]
    private static partial int SetThreadStackGuarantee(uint* bytes);

    /// <summary>
    /// Tells Windows' id of the calling thread.
    /// </summary>
    /// <returns>The id.</returns>
    [LibraryImport("kernel32.dll")]
    private static partial uint GetCurrentThreadId();

    /// <summary>
    /// Makes an event.
    /// </summary>
    /// <param name="security">Who may use it, 0 for the default.</param>
    /// <param name="manual">Non-zero when it stays set.</param>
    /// <param name="set">Non-zero when it starts set.</param>
    /// <param name="name">Its name, 0 for none.</param>
    /// <returns>The event, 0 when it failed.</returns>
    [LibraryImport("kernel32.dll")]
    private static partial nint CreateEventW(nint security, int manual, int set, nint name);

    /// <summary>
    /// Sets an event.
    /// </summary>
    /// <param name="handle">The event.</param>
    /// <returns>Non-zero when it was set.</returns>
    [LibraryImport("kernel32.dll")]
    private static partial int SetEvent(nint handle);

    /// <summary>
    /// Waits for an event without running the thread's window messages meanwhile.
    /// </summary>
    /// <param name="handle">The event.</param>
    /// <param name="ms">The longest wait in milliseconds.</param>
    /// <returns>0 once it is set.</returns>
    [LibraryImport("kernel32.dll")]
    private static partial uint WaitForSingleObject(nint handle, uint ms);

    /// <summary>
    /// Reserves address space.
    /// </summary>
    /// <param name="address">Where, 0 for anywhere.</param>
    /// <param name="size">Its bytes.</param>
    /// <param name="kind">How, such as <see cref="Reserve"/>.</param>
    /// <param name="protection">Its protection.</param>
    /// <returns>The address, 0 when it failed.</returns>
    [LibraryImport("kernel32.dll")]
    private static partial nint VirtualAlloc(nint address, nuint size, uint kind, uint protection);

    /// <summary>
    /// Gives address space back.
    /// </summary>
    /// <param name="address">The address.</param>
    /// <param name="size">0 for all of it.</param>
    /// <param name="kind">How, such as <see cref="Release"/>.</param>
    /// <returns>Non-zero when it was given back.</returns>
    [LibraryImport("kernel32.dll")]
    private static partial int VirtualFree(nint address, nuint size, uint kind);

    /// <summary>
    /// Shows a message and waits until it is closed.
    /// </summary>
    /// <param name="owner">The window it belongs to, 0 for none.</param>
    /// <param name="text">Its text.</param>
    /// <param name="title">Its title.</param>
    /// <param name="kind">Its buttons and picture, such as <see cref="ErrorBox"/>.</param>
    /// <returns>The button pressed.</returns>
    [LibraryImport("user32.dll")]
    private static partial int MessageBoxW(nint owner, char* text, char* title, uint kind);

    /// <summary>
    /// Finds a window by its class and title.
    /// </summary>
    /// <param name="windowClass">The class.</param>
    /// <param name="title">The title.</param>
    /// <returns>The window, 0 for none.</returns>
    [LibraryImport("user32.dll")]
    private static partial nint FindWindowW(char* windowClass, char* title);

    /// <summary>
    /// Tells the thread a window belongs to.
    /// </summary>
    /// <param name="window">The window.</param>
    /// <param name="process">Takes the id of its process, may be <see langword="null"/>.</param>
    /// <returns>The id of its thread.</returns>
    [LibraryImport("user32.dll")]
    private static partial uint GetWindowThreadProcessId(nint window, uint* process);
}
