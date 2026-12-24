//----------------------------------------------------------------
//  FakeInput.cs
//
//  Changelog:
//      Paulinchen  2026-12-24: Handed out the keys whose character came and typed by a layout a test sets
//      Paulinchen  2026-11-15: Reported a gamepad plugged in and idle until a test holds its buttons or unplugs it
//      Paulinchen  2026-11-11: Handed out the key messages a test notes
//      Paulinchen  2026-11-04: Added the key settings of F1 with one key bound otherwise and a keyboard that types
//      Paulinchen  2026-10-31: Answered the key settings of F1 a test sets
//      Paulinchen  2026-10-28: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Linq;
using MGQParadox.ModFramework.Input;
using MGQParadox.ModFramework.Ui.Text;
using MGQParadox.ModFramework.Windows;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// The operating system's input as a test sets it.
/// </summary>
internal sealed class FakeInput : IInputSource
{
    /// <summary>
    /// Gets or sets whether the game's window is in front.
    /// </summary>
    public bool Front { get; set; } = true;

    /// <summary>
    /// Gets or sets where the pointer is.
    /// </summary>
    public ClientPointer? Pointer { get; set; } = new ClientPointer(0, 0, 640, 480);

    /// <summary>
    /// Gets the codes of the keys and physical buttons held.
    /// </summary>
    public HashSet<int> Down { get; } = [];

    /// <summary>
    /// Gets the keys that sent the game's window a key message, which the next take hands out.
    /// </summary>
    public KeyPresses Presses { get; } = new();

    /// <summary>
    /// Gets what keys type by the keyboard's layout, by Windows' code; a key it lacks types the
    /// character its code stands for.
    /// </summary>
    public Dictionary<int, string> Types { get; } = [];

    /// <summary>
    /// Gets or sets whether the mouse buttons are swapped.
    /// </summary>
    public bool Swapped { get; set; }

    /// <summary>
    /// Gets or sets the notches the next take hands out.
    /// </summary>
    public int Notches { get; set; }

    /// <summary>
    /// Gets or sets the gamepads' report, a pad plugged in with nothing held unless a test sets it.
    /// </summary>
    public PadState? Pad { get; set; } = PadState.Idle;

    /// <inheritdoc />
    /// <summary>
    /// Gets or sets the key settings of F1 the source answers, null for none.
    /// </summary>
    public byte[]? Assign { get; set; }

    /// <summary>
    /// Makes the key settings of F1 with one key bound to another button than the game binds it to.
    /// </summary>
    /// <param name="place">The key's place among the bytes, <see cref="ButtonAssignment.PadButtons"/> and the key's place among the keys.</param>
    /// <param name="button">The button's number: 12 for cancel, 13 for confirm.</param>
    /// <returns>The bytes.</returns>
    public static byte[] Bound(int place, byte button)
    {
        var bytes = (byte[])ButtonAssignment.DefaultBytes.Clone();
        bytes[place] = button;
        return bytes;
    }

    /// <inheritdoc />
    public bool GameInFront() => Front;

    /// <inheritdoc />
    ClientPointer? IInputSource.Pointer() => Pointer;

    /// <inheritdoc />
    public bool KeyDown(int code) => Down.Contains(code);

    /// <inheritdoc />
    public bool ButtonsSwapped() => Swapped;

    /// <inheritdoc />
    /// <inheritdoc />
    public byte[]? ButtonAssign() => Assign;

    /// <inheritdoc />
    public int TakeWheel()
    {
        var notches = Notches;
        Notches = 0;
        return notches;
    }

    /// <inheritdoc />
    public bool HasKeyMessages => true;

    /// <inheritdoc />
    public void TakeKeyPresses(Span<ulong> into) => Presses.Take(into);

    /// <inheritdoc />
    public void TakeTypedKeys(Span<ulong> into) => Presses.TakeTyped(into);

    /// <inheritdoc />
    public string? CharacterOf(int code) => Types.GetValueOrDefault(code);

    /// <inheritdoc />
    public PadState? ReadPad() => Pad;

    /// <summary>
    /// Makes the report of the plugged pad holding the buttons the game's default F1 settings bind to
    /// some of the game's buttons, a direction by the hat.
    /// </summary>
    /// <param name="buttons">The game's buttons, such as "C", or a direction, such as "DOWN".</param>
    /// <returns>The report.</returns>
    public static PadState Holding(params string[] buttons)
    {
        PadState pad = PadState.Idle;
        foreach (string button in buttons)
        {
            int number = ButtonAssignment.Buttons.FirstOrDefault(pair => pair.Value == button).Key;
            pad = HatOf.TryGetValue(button, out int hat)
                ? pad with { Hat = hat }
                : pad with { Joystick = pad.Joystick | (1u << Array.IndexOf(ButtonAssignment.DefaultBytes, (byte)number)) };
        }

        return pad;
    }

    /// <summary>
    /// The hat's place that points each direction.
    /// </summary>
    private static readonly Dictionary<string, int> HatOf = new() { ["UP"] = 0, ["RIGHT"] = 9000, ["DOWN"] = 18000, ["LEFT"] = 27000 };
}

/// <summary>
/// A keyboard that hands out what a test queued, one take each.
/// </summary>
internal sealed class FakeTyping : ITypedText
{
    /// <summary>
    /// Gets the takes to hand out.
    /// </summary>
    public Queue<(string Text, int Keys)> Typed { get; } = new();

    /// <summary>
    /// Gets whether the text box wants what is typed.
    /// </summary>
    public bool Active { get; private set; }

    /// <summary>
    /// Gets the text Ctrl+V pastes.
    /// </summary>
    public string Clipboard { get; init; } = "";

    /// <inheritdoc />
    public void SetActive(bool on) => Active = on;

    /// <inheritdoc />
    public (string Text, int Keys) Take() => Typed.Count > 0 ? Typed.Dequeue() : (string.Empty, 0);

    /// <inheritdoc />
    public string WithPaste(string typed) => typed.Replace("\u0016", Clipboard, StringComparison.Ordinal);
}
