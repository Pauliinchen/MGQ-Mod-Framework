//----------------------------------------------------------------
//  GameWindow.cs
//
//  Changelog:
//      Paulinchen  2026-12-24: Noted the keys whose character came
//      Paulinchen  2026-12-02: Switched the framework's fullscreen in place of the engine's where the framework took it
//      Paulinchen  2026-11-15: Hooked the game's message queue again for a moved F1, which the engine's message loop reads there
//                            - Handed the engine the command of a moved engine key and held back the old key's, in place of the queue hook
//                            - Hooked the game's message queue for the moved engine keys, as the engine reads F2 in its message loop
//      Paulinchen  2026-11-14: Held back the key messages of a moved engine key and handed the engine its new key's as the old key's
//                            - Told the engine's DLL, the module of the window procedure it replaced
//      Paulinchen  2026-11-11: Noted every key that went down, typing or not, for the input model
//      Paulinchen  2026-11-09: Noted a failure of the window procedure without making objects
//      Paulinchen  2026-11-07: Used the bridge and the runtime under the framework's namespace
//      Paulinchen  2026-10-28: Moved into the Mod Framework
//                            - Hooked the window as the framework starts and kept the game running only when asked
//                            - Logged the module of the window procedure it replaced
//      Paulinchen  2026-10-12: Gathered the mouse wheel's turns for the game script
//      Paulinchen  2026-10-11: Told the Alt guard which character came with Alt
//      Paulinchen  2026-10-08: Kept Alt from opening the window's menu while a text screen wants the keyboard
//                            - Kept the window's menu closed for an Alt press that began while typing
//      Paulinchen  2026-10-07: Logged why the game cannot keep running in the background
//                            - Caught and logged failures of the window procedure's own work
//                            - Let the clipboard find the game's window
//      Paulinchen  2026-09-29: Passed key presses and typed characters on to Keyboard while a text screen wants them
//      Paulinchen  2026-09-28: Created
//
//----------------------------------------------------------------

using System;
using System.IO;
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;
using System.Threading;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Runtime;
using MGQParadox.ModFramework.Screen;

namespace MGQParadox.ModFramework.Windows;

/// <summary>
/// The game's window, whose one hook the framework owns: it feeds the keyboard, the keys that went
/// down, the mouse wheel and the Alt guard, keeps the game running while another application is active when asked to,
/// hands the engine the commands of its moved keys and switches the framework's fullscreen in place
/// of the engine's; a hook of the game's message queue carries a moved F1 (<see cref="EngineKeys"/>).
/// </summary>
internal static unsafe partial class GameWindow
{
    /// <summary>
    /// The index of a window's procedure among its values.
    /// </summary>
    private const int ProcedureIndex = -4;

    /// <summary>
    /// WM_ACTIVATEAPP, which tells a window that its application became active or inactive.
    /// </summary>
    private const uint ActivateApp = 0x1C;

    /// <summary>
    /// WM_KEYDOWN, a key going down.
    /// </summary>
    private const uint KeyDown = 0x0100;

    /// <summary>
    /// WM_CHAR, a character Windows made from a key press.
    /// </summary>
    private const uint Character = 0x0102;

    /// <summary>
    /// WM_SYSKEYDOWN, a key going down while Alt is held, as with AltGr.
    /// </summary>
    private const uint SystemKeyDown = 0x0104;

    /// <summary>
    /// WM_SYSCOMMAND, a command of the window's menu.
    /// </summary>
    private const uint SystemCommand = 0x0112;

    /// <summary>
    /// SC_KEYMENU, the command Alt sends to open the window's menu by keyboard.
    /// </summary>
    private const nint KeyMenu = 0xF100;

    /// <summary>
    /// WM_MOUSEWHEEL, the mouse wheel turned.
    /// </summary>
    private const uint MouseWheelTurned = 0x020A;

    /// <summary>
    /// Keeps Alt from opening the window's menu while the player types, and as Alt is released after.
    /// </summary>
    private static readonly AltMenuGuard altMenu = new();

    /// <summary>
    /// WH_GETMESSAGE, a hook that sees each message the thread takes from its queue.
    /// </summary>
    private const int GetMessageHook = 3;

    /// <summary>
    /// PM_REMOVE, what a queue hook is told while the message leaves the queue.
    /// </summary>
    private const nint RemovedFromQueue = 1;

    /// <summary>
    /// WM_NULL, a message that does nothing.
    /// </summary>
    private const uint NoMessage = 0;

    /// <summary>
    /// The game's window once hooked, 0 before.
    /// </summary>
    private static nint hooked;

    /// <summary>
    /// The hook of the game's message queue once put on, 0 before.
    /// </summary>
    private static nint queueHook;

    /// <summary>
    /// The window procedure that was in place before, which gets every message on.
    /// </summary>
    private static nint previousProcedure;

    /// <summary>
    /// Whether the game keeps running while another application is active.
    /// </summary>
    private static bool keepRunning;

    /// <summary>
    /// Gets the engine's DLL, the module of the window procedure the framework replaced while that
    /// is an RGSS DLL; 0 before the window is hooked or when another hook lay in between.
    /// </summary>
    public static nint EngineModule { get; private set; }

    /// <summary>
    /// The mouse wheel's turns over the window, which the game script takes.
    /// </summary>
    public static MouseWheel Wheel { get; } = new();

    /// <summary>
    /// The keys that went down in the window, typing or not, which the input model takes each tick.
    /// </summary>
    public static KeyPresses KeyPresses { get; } = new();

    /// <summary>
    /// Hooks the game's window, once.
    /// </summary>
    /// <returns><see langword="true"/> when the window is hooked.</returns>
    public static bool Hook()
    {
        if (hooked != 0)
        {
            return true;
        }

        var window = GameWindowFinder.Find();
        if (window == 0)
        {
            Log.Write("game window: none of this game found, so it stays unhooked");
            return false;
        }

        var procedure = (nint)(delegate* unmanaged[Stdcall]<nint, uint, nint, nint, nint>)&Procedure;
        previousProcedure = SetWindowLongW(window, ProcedureIndex, procedure);
        if (previousProcedure == 0)
        {
            Log.Write($"game window: could not be hooked, Windows error {Marshal.GetLastPInvokeError()}");
            return false;
        }

        hooked = window;
        string module = ModuleOf(previousProcedure);
        if (module.StartsWith("RGSS", StringComparison.OrdinalIgnoreCase) && NativeMethods.ModuleContaining(previousProcedure) is var engine and not 0)
        {
            EngineModule = engine;
        }

        Log.Write($"game window: hooked, the procedure before is in {module}");
        return true;
    }

    /// <summary>
    /// Keeps the game running while another application is active, or lets it pause there again as
    /// RGSS does on its own.
    /// </summary>
    /// <remarks>
    /// RGSS301.dll learns of it only from WM_ACTIVATEAPP, and its frame loop waits while the last
    /// one said inactive.
    /// </remarks>
    /// <param name="on">Whether the game keeps running.</param>
    /// <returns>Whether the game keeps running now; <see langword="false"/> while the window is not hooked.</returns>
    public static bool KeepRunning(bool on)
    {
        if (hooked == 0)
        {
            Log.Write("game window: the game cannot keep running in the background, its window is not hooked");
            return false;
        }

        if (Volatile.Read(ref keepRunning) == on)
        {
            return on;
        }

        Volatile.Write(ref keepRunning, on);
        Log.Write(on ? "game window: the game keeps running in the background" : "game window: the game pauses in the background again");

        // The game may have started behind another application, which RGSS remembers until told
        // otherwise; turned off, it learns where it stands now.
        PostMessageW(hooked, ActivateApp, on || GetForegroundWindow() == hooked ? 1 : 0, 0);
        return on;
    }

    /// <summary>
    /// Hands every message on, telling the game its application is active whenever Windows says
    /// either while it keeps running, passing what is typed to <see cref="Keyboard"/> while it wants
    /// it, noting each key that went down and typed in <see cref="KeyPresses"/>, gathering the mouse wheel's
    /// turns in <see cref="Wheel"/>, and routing the commands and keys of a moved engine key as
    /// <see cref="EngineKeys.Translate"/> says, the engine's fullscreen to the framework's where
    /// <see cref="ScreenWindow.SwitchForEngine"/> takes it.
    /// </summary>
    /// <remarks>
    /// Nothing may throw out of it, since an exception crossing into the game ends it.
    /// </remarks>
    /// <param name="window">The game's window.</param>
    /// <param name="message">The message.</param>
    /// <param name="wParam">The message's first value.</param>
    /// <param name="lParam">The message's second value.</param>
    /// <returns>What the previous procedure returned.</returns>
    [UnmanagedCallersOnly(CallConvs = [typeof(CallConvStdcall)])]
    private static nint Procedure(nint window, uint message, nint wParam, nint lParam)
    {
        var route = EngineKeys.Route.Pass;
        nint command = 0;
        try
        {
            var typing = Keyboard.Active;
            if (message is KeyDown or SystemKeyDown)
            {
                KeyPresses.Note((int)wParam & 0xFF);
            }
            else if (message == Character)
            {
                KeyPresses.NoteCharacter();
            }

            if (message == SystemKeyDown)
            {
                altMenu.SystemKeyDown(typing, (uint)wParam, lParam);
            }

            if (message == MouseWheelTurned)
            {
                Wheel.Turn((short)((uint)wParam >> 16));
            }

            if (message == ActivateApp)
            {
                if (Volatile.Read(ref keepRunning))
                {
                    wParam = 1;
                }
            }
            else if (message == SystemCommand && (wParam & 0xFFF0) == KeyMenu)
            {
                // Text fields and Alt-drags take Alt, whose release would open the window's menu, in
                // which the game waits.
                if (altMenu.SwallowsKeyMenu(typing, lParam))
                {
                    return 0;
                }
            }
            else if (typing)
            {
                if (message == Character)
                {
                    Keyboard.TakeCharacter((char)wParam);
                }
                else if (message is KeyDown or SystemKeyDown)
                {
                    Keyboard.TakeKey((uint)wParam, (uint)(lParam >> 16) & 0xFF);
                }
            }

            route = EngineKeys.Translate(message, wParam, lParam, typing, out command);
            if (route == EngineKeys.Route.Fullscreen)
            {
                route = ScreenWindow.SwitchForEngine()
                    ? (message == EngineKeys.WindowCommand ? EngineKeys.Route.HoldBack : EngineKeys.Route.Pass)
                    : (command == 0 ? EngineKeys.Route.Pass : EngineKeys.Route.Command);
            }
        }
        catch (Exception ex)
        {
            ExportFaults.Note("the game window's procedure", ex);
        }

        if (route == EngineKeys.Route.HoldBack)
        {
            return 0;
        }

        // Handed below this procedure, the command never comes back here to be held back as the old key's.
        if (route == EngineKeys.Route.Command)
        {
            CallWindowProcW(previousProcedure, window, EngineKeys.WindowCommand, command, 0);
        }

        return CallWindowProcW(previousProcedure, window, message, wParam, lParam);
    }

    /// <summary>
    /// Hooks the message queue of the game window's thread, once, so a moved F1 reaches the engine's
    /// message loop, which reads F1 from the queue; logs how it went.
    /// </summary>
    /// <returns><see langword="true"/> when the queue is hooked.</returns>
    public static bool HookQueue()
    {
        if (queueHook != 0)
        {
            return true;
        }

        uint thread = hooked == 0 ? 0 : GetWindowThreadProcessId(hooked, 0);
        if (thread == 0)
        {
            Log.Write("engine keys: the game's message queue is left alone, since the game's window is not hooked, so F1 stays on F1 for the engine");
            return false;
        }

        queueHook = SetWindowsHookExW(GetMessageHook, (nint)(delegate* unmanaged[Stdcall]<int, nint, nint, nint>)&QueueProcedure, 0, thread);
        Log.Write(queueHook != 0
            ? "engine keys: the game's message queue hooked, where the engine reads F1"
            : $"engine keys: hooking the game's message queue FAILED, Windows error {Marshal.GetLastPInvokeError()}, so F1 stays on F1 for the engine");
        return queueHook != 0;
    }

    /// <summary>
    /// Routes a key message of the game's window as the game's thread takes it from its queue, as
    /// <see cref="EngineKeys.Queued"/> says: a held back one turns into no message, and after one
    /// that adds F1 the framework posts F1 going down.
    /// </summary>
    /// <remarks>
    /// Nothing may throw out of it, since an exception crossing into the game ends it.
    /// </remarks>
    /// <param name="code">Whether the hook may act on the message: 0 or more.</param>
    /// <param name="removal">PM_REMOVE while the message leaves the queue.</param>
    /// <param name="queued">The MSG, which the hook may change.</param>
    /// <returns>What the next hook returned.</returns>
    [UnmanagedCallersOnly(CallConvs = [typeof(CallConvStdcall)])]
    private static nint QueueProcedure(int code, nint removal, nint queued)
    {
        try
        {
            var message = (QueuedMessage*)queued;
            if (code >= 0 && message != null && message->Window == hooked)
            {
                var route = EngineKeys.Queued(message->Message, message->WParam, Keyboard.Active, removal == RemovedFromQueue);
                if (route == EngineKeys.Route.HoldBack)
                {
                    message->Message = NoMessage;
                }
                else if (route == EngineKeys.Route.AddF1 && PostMessageW(hooked, EngineKeys.KeyDown, EngineKeys.F1Key, EngineKeys.F1Down))
                {
                    EngineKeys.NoteAddedF1();
                }
            }
        }
        catch (Exception ex)
        {
            ExportFaults.Note("the game's message queue hook", ex);
        }

        return CallNextHookEx(0, code, removal, queued);
    }

    /// <summary>
    /// Names the module a window procedure lies in, which tells the game's own from another mod's hook.
    /// </summary>
    /// <param name="procedure">The procedure.</param>
    /// <returns>The module's file name, such as "RGSS301.dll", or a note that it lies in none.</returns>
    private static string ModuleOf(nint procedure) =>
        NativeMethods.FileOfModuleContaining(procedure) is { } file ? Path.GetFileName(file) : $"no module (0x{procedure:X})";

    /// <summary>
    /// Replaces one of a window's values.
    /// </summary>
    /// <remarks>
    /// The 32-bit user32.dll exports no SetWindowLongPtrW, and a pointer fits a LONG in a 32-bit process.
    /// </remarks>
    /// <param name="window">The window.</param>
    /// <param name="index">Which value.</param>
    /// <param name="value">The new value.</param>
    /// <returns>The previous value, or 0 when it failed.</returns>
    [LibraryImport("user32.dll", SetLastError = true)]
    private static partial nint SetWindowLongW(nint window, int index, nint value);

    /// <summary>
    /// Hands a message to a window procedure.
    /// </summary>
    /// <param name="procedure">The window procedure.</param>
    /// <param name="window">The window.</param>
    /// <param name="message">The message.</param>
    /// <param name="wParam">The message's first value.</param>
    /// <param name="lParam">The message's second value.</param>
    /// <returns>What the procedure returned.</returns>
    [LibraryImport("user32.dll")]
    private static partial nint CallWindowProcW(nint procedure, nint window, uint message, nint wParam, nint lParam);

    /// <summary>
    /// Queues a message for a window.
    /// </summary>
    /// <param name="window">The window.</param>
    /// <param name="message">The message.</param>
    /// <param name="wParam">The message's first value.</param>
    /// <param name="lParam">The message's second value.</param>
    /// <returns><see langword="true"/> when it was queued.</returns>
    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool PostMessageW(nint window, uint message, nint wParam, nint lParam);

    /// <summary>
    /// Finds the window the player works in now.
    /// </summary>
    /// <returns>The window, or 0 when none is active.</returns>
    [LibraryImport("user32.dll")]
    private static partial nint GetForegroundWindow();

    /// <summary>
    /// Finds the thread that made a window.
    /// </summary>
    /// <param name="window">The window.</param>
    /// <param name="process">Where the process's id would go, 0 for nowhere.</param>
    /// <returns>The thread's id, 0 when the window is gone.</returns>
    [LibraryImport("user32.dll")]
    private static partial uint GetWindowThreadProcessId(nint window, nint process);

    /// <summary>
    /// Puts a hook on a thread.
    /// </summary>
    /// <param name="kind">The hook's kind, such as <see cref="GetMessageHook"/>.</param>
    /// <param name="procedure">The hook's procedure.</param>
    /// <param name="module">The module the procedure lies in, 0 for one of this process.</param>
    /// <param name="thread">The thread.</param>
    /// <returns>The hook, 0 when it failed.</returns>
    [LibraryImport("user32.dll", SetLastError = true)]
    private static partial nint SetWindowsHookExW(int kind, nint procedure, nint module, uint thread);

    /// <summary>
    /// Hands a hook's call on to the next hook.
    /// </summary>
    /// <param name="hook">Ignored.</param>
    /// <param name="code">The hook's code.</param>
    /// <param name="wParam">The call's first value.</param>
    /// <param name="lParam">The call's second value.</param>
    /// <returns>What the next hook returned.</returns>
    [LibraryImport("user32.dll")]
    private static partial nint CallNextHookEx(nint hook, int code, nint wParam, nint lParam);

    /// <summary>
    /// A message as the queue hands it out, MSG, of which the hook reads and changes the first four
    /// values.
    /// </summary>
    [StructLayout(LayoutKind.Sequential)]
    private struct QueuedMessage
    {
        /// <summary>The window it goes to.</summary>
        public nint Window;

        /// <summary>The message.</summary>
        public uint Message;

        /// <summary>The message's first value.</summary>
        public nint WParam;

        /// <summary>The message's second value.</summary>
        public nint LParam;
    }
}
