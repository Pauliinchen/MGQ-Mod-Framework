//----------------------------------------------------------------
//  EngineKeys.cs
//
//  Changelog:
//      Paulinchen  2026-12-02: Sent the engine's fullscreen command and its moved key to the framework's fullscreen
//      Paulinchen  2026-11-18: Told the key the engine's fullscreen is moved to
//      Paulinchen  2026-11-15: Handed a moved F1 to the engine's message loop, which reads it from the game's queue
//                            - Sent the engine its own command for a moved F1, F2 and Alt+Enter and held a tapped F12 until the engine read it
//                            - Held back and added the moved keys' messages in the game's queue, where the engine reads F2
//      Paulinchen  2026-11-14: Created
//
//----------------------------------------------------------------

using System;
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;
using System.Threading;
using MGQParadox.ModFramework.Runtime;

namespace MGQParadox.ModFramework.Windows;

/// <summary>
/// The engine's own keys the player moved to keys of their own: F1 (the key settings), F2 (the
/// frame rate), F12 (back to the title) and Alt+Enter (the engine's fullscreen). Each goes where the
/// engine reads it: its message loop opens the key settings for an F1 going down that it takes from
/// the game's queue, so the framework's hook of the queue holds back the old F1 and adds an F1 of its
/// own after the new key; the engine's accelerator table turns F2 and Alt+Enter into commands to the
/// game's window, so the window procedure holds back the old keys' commands and hands the engine the
/// command of a new key as it goes down; the engine reads F12 by GetKeyState once a frame, so its key
/// checks read the old F12 up and F12 held while its new key is held or was tapped since the last check.
/// The engine's fullscreen command, by Alt+Enter or the key it is moved to, goes to the framework's
/// fullscreen where the framework took it (<see cref="Screen.ScreenWindow.SwitchForEngine"/>).
/// </summary>
/// <remarks>
/// The accelerator table matches a key only while the thread's real Shift, Ctrl and Alt are as it
/// asks, so an old key's message handed to the engine missed while another window held Shift and
/// never made Alt+Enter.
/// </remarks>
internal static unsafe class EngineKeys
{
    /// <summary>
    /// Windows' code of F1, the engine's key settings.
    /// </summary>
    public const int F1Key = 0x70;

    /// <summary>
    /// Windows' code of F2, the frame rate in the window's title.
    /// </summary>
    public const int F2Key = 0x71;

    /// <summary>
    /// Windows' code of F12, back to the title.
    /// </summary>
    public const int F12Key = 0x7B;

    /// <summary>
    /// The second value of the F1 going down that the framework adds to the game's queue: one press
    /// of F1's scan code.
    /// </summary>
    public const nint F1Down = 0x003B0001;

    /// <summary>
    /// The command F2 makes in RGSS301.dll's accelerator table (resource 101): the frame rate in the title.
    /// </summary>
    public const int F2Command = 2002;

    /// <summary>
    /// The command Alt+Enter makes in the engine's accelerator table: the engine's fullscreen.
    /// </summary>
    public const int AltEnterCommand = 2003;

    /// <summary>
    /// WM_COMMAND, the message an accelerator sends the window.
    /// </summary>
    public const uint WindowCommand = 0x0111;

    /// <summary>
    /// WM_KEYDOWN, a key going down.
    /// </summary>
    public const uint KeyDown = 0x0100;

    /// <summary>
    /// WM_SYSKEYDOWN, a key going down while Alt is held.
    /// </summary>
    private const uint SystemKeyDown = 0x0104;

    /// <summary>
    /// The high word of a WM_COMMAND's first value that tells it came from an accelerator.
    /// </summary>
    private const int FromAccelerator = 1;

    /// <summary>
    /// Set in GetAsyncKeyState's answer while the key is held.
    /// </summary>
    private const short AsyncHeld = unchecked((short)0x8000);

    /// <summary>
    /// What GetKeyState answers for a key held, besides the bit of a toggled key.
    /// </summary>
    private const short StateHeld = unchecked((short)0xFF80);

    /// <summary>
    /// The bit of GetKeyState's answer and of GetKeyboardState's bytes set for a toggled key.
    /// </summary>
    private const int Toggled = 0x01;

    /// <summary>
    /// The bit of a byte of GetKeyboardState set while the key is held.
    /// </summary>
    private const byte BoardHeld = 0x80;

    /// <summary>
    /// The moved keys now, none until the scripts tell.
    /// </summary>
    private static Moves current = Moves.None;

    /// <summary>
    /// 1 from a press of F12's new key until a check of F12 read it, 0 otherwise.
    /// </summary>
    /// <remarks>
    /// The engine reads F12 once a frame, so a tap that goes up between two checks would never reset the game.
    /// </remarks>
    private static int tapped;

    /// <summary>
    /// The framework's F1 presses in the game's queue that the engine's message loop has not taken
    /// yet, which pass where the old F1 is held back.
    /// </summary>
    private static int ownF1;

    /// <summary>
    /// GetAsyncKeyState, GetKeyState and GetKeyboardState as they were before the take-over, 0 for a
    /// function left alone.
    /// </summary>
    private static nint realAsync, realState, realBoard;

    /// <summary>
    /// Whether the take-over was tried, once per process.
    /// </summary>
    private static bool installed;

    /// <summary>
    /// Where a message of the game's window goes.
    /// </summary>
    public enum Route
    {
        /// <summary>The engine gets it as it is.</summary>
        Pass,

        /// <summary>The engine never gets it: the old F1 going down, or the command of a moved engine key's old key.</summary>
        HoldBack,

        /// <summary>The engine gets the old key's command the new key stands for, then the message.</summary>
        Command,

        /// <summary>The engine gets the message, then F1 going down added to the game's queue.</summary>
        AddF1,

        /// <summary>
        /// The engine's fullscreen command, or the key going down it is moved to: the framework's
        /// fullscreen switches in its place where it took the switch, else it goes as
        /// <see cref="Pass"/> for the command and as <see cref="Command"/> for the key.
        /// </summary>
        Fullscreen,
    }

    /// <summary>
    /// Gets whether any engine key is moved now.
    /// </summary>
    public static bool AnyMoved => Volatile.Read(ref current).AnyMoved;

    /// <summary>
    /// Takes the keys the engine's keys are moved to, and takes over the engine's checks of the
    /// keyboard the first time one is moved; until then the game runs untouched.
    /// </summary>
    /// <param name="moves">The keys and whether they are quiet now.</param>
    /// <returns>Whether the engine's checks of F12 are answered; true while none is moved.</returns>
    public static bool Set(Moves moves)
    {
        ArgumentNullException.ThrowIfNull(moves);
        if (Volatile.Read(ref current) != moves)
        {
            Volatile.Write(ref tapped, 0);
            ownF1 = 0;
        }

        Volatile.Write(ref current, moves);
        if (moves.AnyMoved && !installed)
        {
            installed = true;
            Install();
        }

        if (moves.F1 != 0 && OnWindows())
        {
            GameWindow.HookQueue();
        }

        return !moves.AnyMoved || (realAsync != 0 && realState != 0 && realBoard != 0);
    }

    /// <summary>
    /// Decides where a message of the game's window goes: the engine's command of a moved F2's or
    /// Alt+Enter's old key is held back; F2's new key going down, unless quiet, goes on after the old
    /// key's command, and F12's new key going down is noted as a tap; the engine's fullscreen
    /// command and Alt+Enter's new key going down, unless quiet, go to <see cref="Route.Fullscreen"/>.
    /// </summary>
    /// <param name="message">The message.</param>
    /// <param name="wParam">Its first value, the key's code or the command.</param>
    /// <param name="lParam">Its second value.</param>
    /// <param name="typing">Whether a text field takes the keys, which quiets the new keys.</param>
    /// <param name="command">The first value of the WM_COMMAND the engine gets first, for <see cref="Route.Command"/>.</param>
    /// <returns>Where it goes.</returns>
    public static Route Translate(uint message, nint wParam, nint lParam, bool typing, out nint command)
    {
        command = 0;
        Moves moves = Volatile.Read(ref current);
        if (message == WindowCommand)
        {
            int which = (int)(wParam & 0xFFFF);
            if (lParam != 0 || (int)((uint)wParam >> 16) != FromAccelerator)
            {
                return Route.Pass;
            }

            return OldKeyMoved(moves, which) ? Route.HoldBack : which == AltEnterCommand ? Route.Fullscreen : Route.Pass;
        }

        if (!moves.AnyMoved || message is not (KeyDown or SystemKeyDown) || moves.Quiet || typing)
        {
            return Route.Pass;
        }

        int key = (int)wParam & 0xFF;
        if (key == moves.F12)
        {
            Volatile.Write(ref tapped, 1);
            return Route.Pass;
        }

        int stands = key == moves.F2 ? F2Command : key == moves.AltEnter ? AltEnterCommand : 0;
        command = (FromAccelerator << 16) | stands;
        return stands switch
        {
            0 => Route.Pass,
            AltEnterCommand => Route.Fullscreen,
            _ => Route.Command,
        };
    }

    /// <summary>
    /// Decides where a key message goes that the engine's message loop takes from the game's queue,
    /// for a moved F1: the old F1 going down is held back unless the framework added it, and its new
    /// key going down, unless quiet, is followed by an F1 the framework adds as it leaves the queue.
    /// </summary>
    /// <param name="message">The message.</param>
    /// <param name="wParam">Its first value, the key's code.</param>
    /// <param name="typing">Whether a text field takes the keys, which quiets the new keys.</param>
    /// <param name="removed">Whether the message leaves the queue, not only looked at.</param>
    /// <returns>Where it goes; after <see cref="Route.AddF1"/> the caller tells <see cref="NoteAddedF1"/> once it added the F1.</returns>
    public static Route Queued(uint message, nint wParam, bool typing, bool removed)
    {
        Moves moves = Volatile.Read(ref current);
        if (moves.F1 == 0 || message is not (KeyDown or SystemKeyDown))
        {
            return Route.Pass;
        }

        int key = (int)wParam & 0xFF;
        if (key != F1Key)
        {
            return key == moves.F1 && removed && !moves.Quiet && !typing ? Route.AddF1 : Route.Pass;
        }

        if (ownF1 == 0)
        {
            return Route.HoldBack;
        }

        ownF1 -= removed ? 1 : 0;
        return Route.Pass;
    }

    /// <summary>
    /// Notes an F1 the framework added to the game's queue, which <see cref="Queued"/> lets pass.
    /// </summary>
    public static void NoteAddedF1() => ownF1++;

    /// <summary>
    /// Answers a key the engine checks by the moved keys: F12, moved, reads held while its new key is
    /// held or was tapped since a check took the tap, and up otherwise or while quiet.
    /// </summary>
    /// <typeparam name="TReader">How the keys' real states are read.</typeparam>
    /// <param name="moves">The moved keys.</param>
    /// <param name="quiet">Whether the new keys stand for nothing now.</param>
    /// <param name="key">Windows' code of the key checked.</param>
    /// <param name="reader">Reads a key's real state.</param>
    /// <param name="takesTap">Whether this check asks for F12 alone, as the engine does, and so uses the tap up.</param>
    /// <returns>Whether the engine reads it held; null for the real answer.</returns>
    public static bool? Answer<TReader>(Moves moves, bool quiet, int key, TReader reader, bool takesTap)
        where TReader : struct, IKeyHeld
    {
        ArgumentNullException.ThrowIfNull(moves);
        if (key != F12Key || moves.F12 == 0)
        {
            return null;
        }

        bool tap = takesTap ? Interlocked.Exchange(ref tapped, 0) != 0 : Volatile.Read(ref tapped) != 0;
        return !quiet && (tap || reader.Held(moves.F12));
    }

    /// <summary>
    /// Takes over RGSS301's three checks of the keyboard, each the first way that works, and logs how.
    /// </summary>
    private static void Install()
    {
        if (!OnWindows())
        {
            Log.Write("engine keys: the engine's key checks are left alone off Windows, so F12 stays on F12 for the engine");
            return;
        }

        try
        {
            KeyCheckTakeOver.Take("GetAsyncKeyState", (nint)(delegate* unmanaged[Stdcall]<int, short>)&AsyncKeyState, real => realAsync = real);
            KeyCheckTakeOver.Take("GetKeyState", (nint)(delegate* unmanaged[Stdcall]<int, short>)&KeyState, real => realState = real);
            KeyCheckTakeOver.Take("GetKeyboardState", (nint)(delegate* unmanaged[Stdcall]<byte*, int>)&KeyboardState, real => realBoard = real);
        }
        catch (Exception ex)
        {
            Log.Write($"engine keys: taking over the engine's key checks FAILED, so F12 stays on F12 for the engine: {ex.Message}");
        }
    }

    /// <summary>
    /// Answers RGSS's GetAsyncKeyState by the moved keys.
    /// </summary>
    /// <remarks>
    /// Nothing may throw out of it, since an exception crossing into the engine ends the game.
    /// </remarks>
    /// <param name="key">Windows' code of the key.</param>
    /// <returns>The key's state.</returns>
    [UnmanagedCallersOnly(CallConvs = [typeof(CallConvStdcall)])]
    private static short AsyncKeyState(int key)
    {
        var real = (delegate* unmanaged[Stdcall]<int, short>)realAsync;
        try
        {
            Moves moves = Volatile.Read(ref current);
            if (moves.AnyMoved && Answer(moves, Quiet(moves), key & 0xFF, new AsyncReader(real), true) is bool held)
            {
                return held ? AsyncHeld : (short)0;
            }
        }
        catch
        {
        }

        return real(key);
    }

    /// <summary>
    /// Answers RGSS's GetKeyState by the moved keys, keeping the bit of a toggled key.
    /// </summary>
    /// <remarks>
    /// Nothing may throw out of it, since an exception crossing into the engine ends the game.
    /// </remarks>
    /// <param name="key">Windows' code of the key.</param>
    /// <returns>The key's state.</returns>
    [UnmanagedCallersOnly(CallConvs = [typeof(CallConvStdcall)])]
    private static short KeyState(int key)
    {
        var real = (delegate* unmanaged[Stdcall]<int, short>)realState;
        short answer = real(key);
        try
        {
            Moves moves = Volatile.Read(ref current);
            if (moves.AnyMoved && Answer(moves, Quiet(moves), key & 0xFF, new StateReader(real), true) is bool held)
            {
                return (short)((held ? StateHeld : 0) | (answer & Toggled));
            }
        }
        catch
        {
        }

        return answer;
    }

    /// <summary>
    /// Answers RGSS's GetKeyboardState by the moved keys: the real state, with F12 changed.
    /// </summary>
    /// <remarks>
    /// Nothing may throw out of it, since an exception crossing into the engine ends the game.
    /// </remarks>
    /// <param name="state">The 256 bytes the state goes into.</param>
    /// <returns>Non-zero when the state was read.</returns>
    [UnmanagedCallersOnly(CallConvs = [typeof(CallConvStdcall)])]
    private static int KeyboardState(byte* state)
    {
        int read = ((delegate* unmanaged[Stdcall]<byte*, int>)realBoard)(state);
        try
        {
            Moves moves = Volatile.Read(ref current);
            if (read != 0 && state != null && moves.AnyMoved)
            {
                AnswerBoard(moves, Quiet(moves), state);
            }
        }
        catch
        {
        }

        return read;
    }

    /// <summary>
    /// Changes F12 in a keyboard state as the moved keys answer it, leaving a tap for the engine's
    /// own check of F12.
    /// </summary>
    /// <remarks>
    /// The game's gamepad script reads the whole keyboard every frame through this function before the
    /// engine checks F12.
    /// </remarks>
    /// <param name="moves">The moved keys.</param>
    /// <param name="quiet">Whether the new keys stand for nothing now.</param>
    /// <param name="state">The 256 bytes of the state.</param>
    internal static void AnswerBoard(Moves moves, bool quiet, byte* state)
    {
        if (Answer(moves, quiet, F12Key, new BoardReader(state), false) is bool held)
        {
            state[F12Key] = (byte)((held ? BoardHeld : 0) | (state[F12Key] & Toggled));
        }
    }

    /// <summary>
    /// Tells whether the game runs on Windows or Wine, where the engine's key checks and the game's
    /// queue can be taken over.
    /// </summary>
    /// <returns>Whether it does.</returns>
    private static bool OnWindows() => OperatingSystem.IsWindows() && Platforms.Current != GamePlatform.JoiPlay;

    /// <summary>
    /// Tells whether the new keys stand for nothing now: the scripts say so, or a text field takes
    /// the keys.
    /// </summary>
    /// <param name="moves">The moved keys.</param>
    /// <returns>Whether they do.</returns>
    private static bool Quiet(Moves moves) => moves.Quiet || Keyboard.Active;

    /// <summary>
    /// Tells whether an accelerator command of the engine is that of a moved F2's or Alt+Enter's old key.
    /// </summary>
    /// <param name="moves">The moved keys.</param>
    /// <param name="command">The command.</param>
    /// <returns>Whether it is.</returns>
    private static bool OldKeyMoved(Moves moves, int command) => command switch
    {
        F2Command => moves.F2 != 0,
        AltEnterCommand => moves.AltEnter != 0,
        _ => false,
    };

    /// <summary>
    /// Reads whether a key is held.
    /// </summary>
    internal interface IKeyHeld
    {
        /// <summary>
        /// Tells whether a key is held.
        /// </summary>
        /// <param name="key">Windows' code of the key.</param>
        /// <returns>Whether it is.</returns>
        bool Held(int key);
    }

    /// <summary>
    /// The keys the engine's keys are moved to, each 0 while not moved, and whether they are quiet
    /// now, as while a text field types or a key row waits for its key.
    /// </summary>
    /// <param name="F1">The key of the key settings.</param>
    /// <param name="F2">The key of the frame rate.</param>
    /// <param name="F12">The key of back to the title.</param>
    /// <param name="AltEnter">The key of the engine's fullscreen.</param>
    /// <param name="Quiet">Whether the new keys stand for nothing now.</param>
    internal sealed record Moves(int F1, int F2, int F12, int AltEnter, bool Quiet)
    {
        /// <summary>
        /// No key moved.
        /// </summary>
        public static readonly Moves None = new(0, 0, 0, 0, false);

        /// <summary>
        /// Gets whether any key is moved.
        /// </summary>
        public bool AnyMoved => F1 != 0 || F2 != 0 || F12 != 0 || AltEnter != 0;
    }

    /// <summary>
    /// Reads a key's real state with GetAsyncKeyState as it was.
    /// </summary>
    /// <param name="real">The function.</param>
    private readonly struct AsyncReader(delegate* unmanaged[Stdcall]<int, short> real) : IKeyHeld
    {
        /// <inheritdoc />
        public bool Held(int key) => (real(key) & AsyncHeld) != 0;
    }

    /// <summary>
    /// Reads a key's real state with GetKeyState as it was.
    /// </summary>
    /// <param name="real">The function.</param>
    private readonly struct StateReader(delegate* unmanaged[Stdcall]<int, short> real) : IKeyHeld
    {
        /// <inheritdoc />
        public bool Held(int key) => real(key) < 0;
    }

    /// <summary>
    /// Reads a key's state from a keyboard state as GetKeyboardState wrote it.
    /// </summary>
    /// <param name="state">The 256 bytes of the state.</param>
    internal readonly struct BoardReader(byte* state) : IKeyHeld
    {
        /// <inheritdoc />
        public bool Held(int key) => (state[key] & BoardHeld) != 0;
    }
}
