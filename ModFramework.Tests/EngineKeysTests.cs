//----------------------------------------------------------------
//  EngineKeysTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-02: Covered the engine's fullscreen command going to the framework's fullscreen
//      Paulinchen  2026-11-15: Covered a moved F1 in the game's queue
//                            - Covered the engine's commands for the moved keys and a tapped F12
//                            - Covered the moved keys' messages in the game's queue
//                            - Covered the take-over of a start that jumps through an address
//      Paulinchen  2026-11-14: Created
//
//----------------------------------------------------------------

using System;
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;
using MGQParadox.ModFramework.Windows;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers how the framework answers the engine for its moved keys: the commands of the game
/// window, the engine's checks of F12, and the take-over of those checks.
/// </summary>
public sealed unsafe partial class EngineKeysTests
{
    /// <summary>
    /// Windows' code of F7, the key Back to Title is moved to.
    /// </summary>
    private const int F7 = 0x76;

    /// <summary>
    /// Windows' code of F8, the key Frame Rate is moved to.
    /// </summary>
    private const int F8 = 0x77;

    /// <summary>
    /// Windows' code of F9, the key Engine Display Mode is moved to.
    /// </summary>
    private const int F9 = 0x78;

    /// <summary>
    /// WM_KEYDOWN, WM_KEYUP and WM_SYSKEYDOWN.
    /// </summary>
    private const uint KeyDown = 0x0100, KeyUp = 0x0101, SystemKeyDown = 0x0104;

    /// <summary>
    /// The first value of a WM_COMMAND the engine's accelerator sends for F2.
    /// </summary>
    private const nint FrameRateCommand = (1 << 16) | EngineKeys.F2Command;

    /// <summary>
    /// The first value of a WM_COMMAND the engine's accelerator sends for Alt+Enter.
    /// </summary>
    private const nint FullscreenCommand = (1 << 16) | EngineKeys.AltEnterCommand;

    /// <summary>
    /// What the test's answer returns, apart from any real answer.
    /// </summary>
    private const int Answered = 42;

    /// <summary>
    /// Frame Rate moved to F8, Back to Title to F7 and Engine Display Mode to F9.
    /// </summary>
    private static readonly EngineKeys.Moves Moved = new(0, F8, F7, F9, false);

    /// <summary>
    /// Asserts the regression of a moved F2 that once in a while did not show the frame rate: the
    /// engine's accelerator, which matched the old key's message only while no other window held
    /// Shift, is skipped, as a new key going down hands the engine the old key's command itself; the
    /// accelerator's own command of a moved key is held back, and a new key stands for nothing while
    /// a field types or once nothing is moved.
    /// </summary>
    [Fact]
    public void Translate_HandsTheEngineTheOldKeysCommandAndHoldsBackTheAccelerators()
    {
        EngineKeys.Set(Moved);
        try
        {
            Assert.Equal((EngineKeys.Route.Command, FrameRateCommand), (EngineKeys.Translate(KeyDown, F8, 0x00420001, false, out nint frameRate), frameRate));
            Assert.Equal(EngineKeys.Route.Pass, EngineKeys.Translate(KeyUp, F8, unchecked((int)0xC0420001), false, out _));
            Assert.Equal(EngineKeys.Route.Pass, EngineKeys.Translate(KeyDown, F8, 0x00420001, true, out _));

            Assert.Equal(EngineKeys.Route.HoldBack, EngineKeys.Translate(EngineKeys.WindowCommand, FrameRateCommand, 0, false, out _));
        }
        finally
        {
            EngineKeys.Set(EngineKeys.Moves.None);
        }

        Assert.Equal(EngineKeys.Route.Pass, EngineKeys.Translate(EngineKeys.WindowCommand, FrameRateCommand, 0, false, out _));
        Assert.Equal(EngineKeys.Route.Pass, EngineKeys.Translate(KeyDown, F8, 0x00420001, false, out _));
    }

    /// <summary>
    /// Asserts that the engine's fullscreen goes to the framework's: Alt+Enter's command with no key
    /// moved, and the key Engine Display Mode is moved to going down with the command the engine gets
    /// where the framework does not take it; Alt+Enter's own command is held back once moved.
    /// </summary>
    [Fact]
    public void Translate_SendsTheEnginesFullscreenToTheFrameworks()
    {
        Assert.Equal((EngineKeys.Route.Fullscreen, (nint)0), (EngineKeys.Translate(EngineKeys.WindowCommand, FullscreenCommand, 0, false, out nint none), none));

        EngineKeys.Set(Moved);
        try
        {
            Assert.Equal((EngineKeys.Route.Fullscreen, FullscreenCommand), (EngineKeys.Translate(SystemKeyDown, F9, 0x20430001, false, out nint fullscreen), fullscreen));
            Assert.Equal(EngineKeys.Route.HoldBack, EngineKeys.Translate(EngineKeys.WindowCommand, FullscreenCommand, 0, false, out _));
        }
        finally
        {
            EngineKeys.Set(EngineKeys.Moves.None);
        }
    }

    /// <summary>
    /// Asserts the regression of a moved F1 that never opened the engine's key settings: the engine
    /// opens them for an F1 its message loop takes from the game's queue, not for a command, so the
    /// old F1 is held back there, a press of the new key adds one F1 as it leaves the queue, the
    /// added F1 passes once, and nothing is added while a field types or once F1 is back on F1.
    /// </summary>
    [Fact]
    public void Queued_HoldsBackTheOldF1AndAddsOneForItsNewKey()
    {
        EngineKeys.Set(new EngineKeys.Moves(F7, 0, 0, 0, false));
        try
        {
            Assert.Equal(EngineKeys.Route.Pass, EngineKeys.Translate(KeyDown, F7, 0x00410001, false, out _));
            Assert.Equal(EngineKeys.Route.HoldBack, EngineKeys.Queued(KeyDown, EngineKeys.F1Key, false, true));

            Assert.Equal(EngineKeys.Route.Pass, EngineKeys.Queued(KeyDown, F7, false, false));
            Assert.Equal(EngineKeys.Route.Pass, EngineKeys.Queued(KeyDown, F7, true, true));
            Assert.Equal(EngineKeys.Route.AddF1, EngineKeys.Queued(KeyDown, F7, false, true));
            EngineKeys.NoteAddedF1();
            Assert.Equal(EngineKeys.Route.Pass, EngineKeys.Queued(KeyDown, EngineKeys.F1Key, false, false));
            Assert.Equal(EngineKeys.Route.Pass, EngineKeys.Queued(KeyDown, EngineKeys.F1Key, false, true));
            Assert.Equal(EngineKeys.Route.HoldBack, EngineKeys.Queued(KeyDown, EngineKeys.F1Key, false, true));
        }
        finally
        {
            EngineKeys.Set(EngineKeys.Moves.None);
        }

        Assert.Equal(EngineKeys.Route.Pass, EngineKeys.Queued(KeyDown, EngineKeys.F1Key, false, true));
        Assert.Equal(EngineKeys.Route.Pass, EngineKeys.Queued(KeyDown, F7, false, true));
    }

    /// <summary>
    /// Asserts how the engine reads a moved F12, which it checks once a frame: up while only F12 is
    /// held, held while F7 is, with its toggle bit kept; a tap of F7 that went up before the check
    /// reads held to the engine's check once, while the gamepad script's read of the whole keyboard
    /// before it leaves the tap; and nothing reads held while the new keys are quiet.
    /// </summary>
    [Fact]
    public void Answer_ReadsF12FromItsNewKeyAndATapOnce()
    {
        EngineKeys.Set(Moved);
        try
        {
            Assert.Equal(0x81, Board(false, EngineKeys.F12Key, F7)[EngineKeys.F12Key]);
            Assert.Equal(0x01, Board(false, EngineKeys.F12Key, EngineKeys.F12Key)[EngineKeys.F12Key]);

            EngineKeys.Translate(KeyDown, F7, 0x00410001, false, out _);
            Assert.Equal(0x81, Board(false, EngineKeys.F12Key)[EngineKeys.F12Key]);
            Assert.Equal((true, false), (Check(false), Check(false)));

            Assert.Equal((false, 0x01), (Check(true, F7), Board(true, EngineKeys.F12Key, F7)[EngineKeys.F12Key]));
        }
        finally
        {
            EngineKeys.Set(EngineKeys.Moves.None);
        }
    }

    /// <summary>
    /// Answers the engine's check of F12 alone, as GetKeyState does, with keys held.
    /// </summary>
    /// <param name="quiet">Whether the new keys stand for nothing.</param>
    /// <param name="held">The keys held.</param>
    /// <returns>Whether F12 reads held.</returns>
    private static bool Check(bool quiet, params int[] held)
    {
        byte[] state = Board(quiet, 0, held);
        fixed (byte* start = state)
        {
            return EngineKeys.Answer(Moved, quiet, EngineKeys.F12Key, new EngineKeys.BoardReader(start), true) == true;
        }
    }

    /// <summary>
    /// Answers a read of the whole keyboard, as GetKeyboardState does.
    /// </summary>
    /// <param name="quiet">Whether the new keys stand for nothing.</param>
    /// <param name="toggled">A key whose toggle bit is on, 0 for none.</param>
    /// <param name="held">The keys held.</param>
    /// <returns>The 256 bytes as the engine reads them.</returns>
    private static byte[] Board(bool quiet, int toggled, params int[] held)
    {
        var state = new byte[256];
        state[toggled] |= 0x01;
        foreach (int key in held)
        {
            state[key] |= 0x80;
        }

        fixed (byte* start = state)
        {
            EngineKeys.AnswerBoard(Moved, quiet, start);
        }

        return state;
    }

    /// <summary>
    /// Asserts how a key check is taken over: an import slot is a value of the function's address
    /// beside another of its DLL, not a lone value; a hot-patch start and Windows's start of a jump
    /// through an address (GetKeyboardState on current Windows) take the jump while a relative
    /// jump does not; and a function patched at either start answers from the framework for callers
    /// in the span and from itself for every other caller.
    /// </summary>
    [Fact]
    public void TakeOver_FindsImportSlotsAndPatchesAHotPatchOrIndirectJumpStart()
    {
        uint[] image = [0x7000_1000, 0x7000_2000, 0x7000_3000, 0, 0x7000_2000, 0, 0x7000_2000, 0x1234];
        Assert.Equal(new[] { 4 }, KeyCheckTakeOver.FindSlots(MemoryMarshal.AsBytes(image.AsSpan()), 0x7000_2000, 0x7000_0000, 0x7100_0000));

        Assert.Equal(KeyCheckTakeOver.StartVerdict.HotPatch, KeyCheckTakeOver.Judge([0xCC, 0xCC, 0x90, 0x90, 0xCC, 0x8B, 0xFF]));
        Assert.Equal(KeyCheckTakeOver.StartVerdict.IndirectJump, KeyCheckTakeOver.Judge([0xCC, 0xCC, 0xCC, 0xCC, 0xCC, 0xFF, 0x25]));
        Assert.Equal(KeyCheckTakeOver.StartVerdict.Jump, KeyCheckTakeOver.Judge([0xCC, 0xCC, 0xCC, 0xCC, 0xCC, 0xE9, 0x10]));
        Assert.Equal(KeyCheckTakeOver.StartVerdict.Unknown, KeyCheckTakeOver.Judge([0x00, 0xCC, 0xCC, 0xCC, 0xCC, 0x8B, 0xFF]));

        nint answer = (nint)(delegate* unmanaged[Stdcall]<int, int>)&Answer;
        foreach ((nint inSpan, nint outside, KeyCheckTakeOver.StartVerdict verdict) in new[]
        {
            (FakeFunction(), FakeFunction(), KeyCheckTakeOver.StartVerdict.HotPatch),
            (Forwarder(FakeFunction()), Forwarder(FakeFunction()), KeyCheckTakeOver.StartVerdict.IndirectJump),
        })
        {
            nint real = 0;
            KeyCheckTakeOver.PatchStart(inSpan, verdict, answer, 0, uint.MaxValue, taken => real = taken);
            KeyCheckTakeOver.PatchStart(outside, verdict, answer, 0, 0, _ => { });
            Assert.Equal(Answered, ((delegate* unmanaged[Stdcall]<int, int>)inSpan)(5));
            Assert.Equal(6, ((delegate* unmanaged[Stdcall]<int, int>)outside)(5));
            Assert.Equal(6, ((delegate* unmanaged[Stdcall]<int, int>)real)(5));
        }
    }

    /// <summary>
    /// The framework's answer of the patched fake function.
    /// </summary>
    /// <param name="value">The fake function's argument.</param>
    /// <returns><see cref="Answered"/>.</returns>
    [UnmanagedCallersOnly(CallConvs = [typeof(CallConvStdcall)])]
    private static int Answer(int value) => Answered;

    /// <summary>
    /// Makes a stdcall function of one argument that answers it plus one, with a hot-patch start.
    /// </summary>
    /// <returns>The function.</returns>
    private static nint FakeFunction()
    {
        // int3 x5, mov edi, edi; push ebp; mov ebp, esp; mov eax, [ebp+8]; inc eax; pop ebp; ret 4
        byte[] code = [0xCC, 0xCC, 0xCC, 0xCC, 0xCC, 0x8B, 0xFF, 0x55, 0x8B, 0xEC, 0x8B, 0x45, 0x08, 0x40, 0x5D, 0xC2, 0x04, 0x00];
        nint memory = VirtualAlloc(0, 4096, 0x3000, 0x40);
        Assert.NotEqual(0, memory);
        Marshal.Copy(code, 0, memory, code.Length);
        return memory + 5;
    }

    /// <summary>
    /// Makes a function that only jumps through an address to another, as Windows's forwarders do:
    /// int3 filler, then jmp [address], with the address in memory of its own.
    /// </summary>
    /// <param name="target">The function it jumps to.</param>
    /// <returns>The forwarder.</returns>
    private static nint Forwarder(nint target)
    {
        nint memory = VirtualAlloc(0, 4096, 0x3000, 0x40);
        Assert.NotEqual(0, memory);
        nint slot = memory + 64;
        *(uint*)slot = (uint)target;
        byte[] code = [0xCC, 0xCC, 0xCC, 0xCC, 0xCC, 0xFF, 0x25, 0, 0, 0, 0, 0xCC];
        BitConverter.TryWriteBytes(code.AsSpan(7), (uint)slot);
        Marshal.Copy(code, 0, memory, code.Length);
        return memory + 5;
    }

    /// <summary>
    /// Makes new memory.
    /// </summary>
    /// <param name="address">Where, 0 for anywhere.</param>
    /// <param name="size">Its bytes.</param>
    /// <param name="kind">How.</param>
    /// <param name="protection">Its protection.</param>
    /// <returns>The memory, 0 when it failed.</returns>
    [LibraryImport("kernel32.dll")]
    private static partial nint VirtualAlloc(nint address, nuint size, uint kind, uint protection);
}
