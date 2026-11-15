//----------------------------------------------------------------
//  ButtonAssignment.cs
//
//  Changelog:
//      Paulinchen  2026-11-15: Kept the game buttons F1 binds the gamepad's ten buttons to
//      Paulinchen  2026-11-14: Added the WASD layout, which also puts keys on the four directions
//      Paulinchen  2026-10-31: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Linq;

namespace MGQParadox.ModFramework.Input;

/// <summary>
/// The keyboard's keys the game reads as each of its buttons: as the player bound them in the
/// game's F1 settings, which RGSS3 keeps as ButtonAssign under HKCU\Software\Enterbrain\RGSS3, or
/// the fixed WASD layout the player picks in Controls instead.
/// </summary>
internal sealed class ButtonAssignment
{
    /// <summary>
    /// The bytes of ButtonAssign: ten for the gamepad's buttons, then one per keyboard key of
    /// <see cref="KeyboardKeys"/>.
    /// </summary>
    public const int Length = 25;

    /// <summary>
    /// The bytes before the keyboard's, those of the gamepad's ten buttons.
    /// </summary>
    public const int PadButtons = 10;

    /// <summary>
    /// The game's buttons by the number ButtonAssign holds for them, Input::A (11) to Input::R (18).
    /// </summary>
    public static readonly IReadOnlyDictionary<int, string> Buttons = new Dictionary<int, string>
    {
        [11] = "A", [12] = "B", [13] = "C", [14] = "X", [15] = "Y", [16] = "Z", [17] = "L", [18] = "R",
    };

    /// <summary>
    /// Windows' codes of the keyboard's keys in the order of ButtonAssign: Space, Enter, Esc, the
    /// numpad's 0 (with Num Lock on and off), Shift, Z, X, C, V, B, A, S, D, Q and W.
    /// </summary>
    public static readonly IReadOnlyList<int[]> KeyboardKeys =
    [
        [0x20], [0x0D], [0x1B], [0x60, 0x2D], [0x10], [0x5A], [0x58], [0x43], [0x56], [0x42], [0x41], [0x53], [0x44], [0x51], [0x57],
    ];

    /// <summary>
    /// What RGSS3 binds the keyboard's keys to until the player changes them.
    /// </summary>
    public static readonly byte[] DefaultBytes = [11, 12, 13, 14, 15, 16, 17, 18, 0, 0, 13, 13, 12, 12, 11, 13, 12, 0, 0, 0, 14, 15, 16, 17, 18];

    /// <summary>
    /// The four directions by the names <see cref="KeysOf"/> takes them, which F1 binds no key to.
    /// </summary>
    public static readonly IReadOnlyList<string> Directions = ["UP", "DOWN", "LEFT", "RIGHT"];

    /// <summary>
    /// The keys no setting changes: Page Up is always the game's L and Page Down its R.
    /// </summary>
    private static readonly IReadOnlyDictionary<string, int[]> FixedKeys = new Dictionary<string, int[]> { ["L"] = [0x21], ["R"] = [0x22] };

    /// <summary>
    /// The keys of each button in WASD: W A S D move, E, Space and Enter confirm, Esc and the numpad's
    /// 0 cancel, Shift is A, Q and R page, and the number row's 1, 2 and 3 are X, Y and Z.
    /// </summary>
    private static readonly IReadOnlyDictionary<string, int[]> WasdKeys = new Dictionary<string, int[]>
    {
        ["UP"] = [0x57], ["DOWN"] = [0x53], ["LEFT"] = [0x41], ["RIGHT"] = [0x44], ["C"] = [0x45, 0x20, 0x0D], ["B"] = [0x1B, 0x60, 0x2D],
        ["A"] = [0x10], ["X"] = [0x31], ["Y"] = [0x32], ["Z"] = [0x33], ["L"] = [0x51, 0x21], ["R"] = [0x52, 0x22],
    };

    /// <summary>
    /// The keys of each button.
    /// </summary>
    private readonly Dictionary<string, int[]> _keys;

    /// <summary>
    /// The game's button each of the gamepad's ten buttons is bound to, null for none.
    /// </summary>
    private readonly string?[] _padButtons = new string?[PadButtons];

    /// <summary>
    /// Builds the assignment of ButtonAssign's bytes.
    /// </summary>
    /// <param name="bytes">The bytes, <see cref="Length"/> of them.</param>
    private ButtonAssignment(byte[] bytes)
    {
        _keys = Buttons.Values.ToDictionary(button => button, button =>
            KeyboardKeys.Where((_, place) => Buttons.TryGetValue(bytes[PadButtons + place], out var bound) && bound == button)
                .SelectMany(codes => codes).Concat(FixedKeys.GetValueOrDefault(button, [])).ToArray());
        for (int place = 0; place < PadButtons; place++)
        {
            _padButtons[place] = Buttons.GetValueOrDefault(bytes[place]);
        }
    }

    /// <summary>
    /// Builds an assignment of fixed keys.
    /// </summary>
    /// <param name="keys">The keys of each button.</param>
    private ButtonAssignment(IReadOnlyDictionary<string, int[]> keys)
    {
        _keys = keys.ToDictionary(pair => pair.Key, pair => pair.Value);
    }

    /// <summary>
    /// Gets the game's own assignment, which the game keeps until the player changes one in F1.
    /// </summary>
    public static ButtonAssignment Default { get; } = new(DefaultBytes);

    /// <summary>
    /// Gets the WASD layout, the same however F1 binds the keys.
    /// </summary>
    public static ButtonAssignment Wasd { get; } = new(WasdKeys);

    /// <summary>
    /// Reads ButtonAssign's bytes.
    /// </summary>
    /// <param name="bytes">The bytes, null when none could be read.</param>
    /// <param name="why">Why the game's defaults stand instead, null when the bytes were read.</param>
    /// <returns>The assignment, <see cref="Default"/> for bytes of another length or none.</returns>
    public static ButtonAssignment Read(byte[]? bytes, out string? why)
    {
        why = bytes is null ? "the game keeps no key settings of F1 on this PC" : bytes.Length != Length ? $"its key settings of F1 hold {bytes.Length} bytes, not {Length}" : null;
        return why is null ? new ButtonAssignment(bytes!) : Default;
    }

    /// <summary>
    /// Tells the keyboard's keys the game reads as one of its buttons.
    /// </summary>
    /// <param name="button">The button's name, such as "B", or a direction of <see cref="Directions"/>.</param>
    /// <returns>Windows' codes of the keys, none for a button no key is bound to and for a direction
    /// in F1's settings, whose arrow keys no setting changes.</returns>
    public IReadOnlyList<int> KeysOf(string button) => _keys.TryGetValue(button, out var keys) ? keys : [];

    /// <summary>
    /// Tells the game's button one of the gamepad's buttons is bound to.
    /// </summary>
    /// <param name="place">The pad's button, 0 for button 1, below <see cref="PadButtons"/>.</param>
    /// <returns>The button's name, such as "C"; null for none and in the WASD layout, which binds no pad.</returns>
    public string? PadButton(int place) => _padButtons[place];

    /// <summary>
    /// Tells whether two assignments bind every button to the same keys.
    /// </summary>
    /// <param name="other">The other assignment.</param>
    /// <returns>Whether they do.</returns>
    public bool SameAs(ButtonAssignment other)
    {
        ArgumentNullException.ThrowIfNull(other);
        return _keys.All(pair => pair.Value.SequenceEqual(other.KeysOf(pair.Key)));
    }

    /// <summary>
    /// Describes the assignment for the log.
    /// </summary>
    /// <returns>Each button with its keys' codes, such as "B: 1B 60 2D 58".</returns>
    public override string ToString() =>
        string.Join(", ", _keys.Select(pair => $"{pair.Key}: {(pair.Value.Length == 0 ? "none" : string.Join(" ", pair.Value.Select(code => code.ToString("X2"))))}"));
}
