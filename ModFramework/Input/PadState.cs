//----------------------------------------------------------------
//  PadState.cs
//
//  Changelog:
//      Paulinchen  2026-11-15: Created
//
//----------------------------------------------------------------

using System.Collections.Generic;

namespace MGQParadox.ModFramework.Input;

/// <summary>
/// The gamepads the game reads, as they report at a tick: XInput's first pad, which the
/// translation's gamepad plugin reads, and winmm's first joystick, which the engine reads through
/// the pad's buttons of F1.
/// </summary>
/// <param name="XInput">The XINPUT_GAMEPAD bits held on XInput's first pad, null while none is plugged in.</param>
/// <param name="Stick">That pad's left stick, -32768 to 32767 on each axis, up positive.</param>
/// <param name="Joystick">The buttons held on winmm's first joystick, bit 0 for button 1, null while none is plugged in.</param>
/// <param name="Axes">That joystick's x and y axes, 0 to 65535, up at 0.</param>
/// <param name="Hat">That joystick's point of view hat in hundredths of a degree clockwise from up, <see cref="HatAtRest"/> at rest.</param>
internal readonly record struct PadState(int? XInput, (int X, int Y) Stick, uint? Joystick, (int X, int Y) Axes, int Hat)
{
    /// <summary>
    /// What winmm's hat reads at rest.
    /// </summary>
    public const int HatAtRest = 0xFFFF;

    /// <summary>
    /// The middle of a winmm axis.
    /// </summary>
    public const int AxisMiddle = 0x7FFF;

    /// <summary>
    /// How far from its middle a stick or axis counts as a direction, half of its throw as the
    /// gamepad plugin counts its sticks.
    /// </summary>
    private const int HalfThrow = 0x4000;

    /// <summary>
    /// The hundredths of a degree of an eighth of a turn of the hat, from one slant to the next side.
    /// </summary>
    private const int EighthTurn = 4500;

    /// <summary>
    /// The hundredths of a degree of a full turn of the hat.
    /// </summary>
    private const int FullTurn = 8 * EighthTurn;

    /// <summary>
    /// The XINPUT_GAMEPAD bits the gamepad plugin reads as each of the game's buttons.
    /// </summary>
    private static readonly IReadOnlyDictionary<string, int> PluginButtons = new Dictionary<string, int>
    {
        ["A"] = 0x1000, ["B"] = 0x2000, ["C"] = 0x4000, ["X"] = 0x8000, ["Y"] = 0x8000,
        ["UP"] = 0x0001, ["DOWN"] = 0x0002, ["LEFT"] = 0x0004, ["RIGHT"] = 0x0008,
    };

    /// <summary>
    /// Gets the report with no gamepad plugged in.
    /// </summary>
    public static PadState None { get; } = new(null, (0, 0), null, (AxisMiddle, AxisMiddle), HatAtRest);

    /// <summary>
    /// Gets the report of a pad plugged in with nothing held, as both XInput's and winmm's first.
    /// </summary>
    public static PadState Idle { get; } = None with { XInput = 0, Joystick = 0 };

    /// <summary>
    /// Tells whether a plugged gamepad holds a button the game reads as one of its buttons: XInput's
    /// as the gamepad plugin maps them, the joystick's as F1 binds them, and either's directions.
    /// </summary>
    /// <param name="button">The game's button, such as "C", or a direction, such as "UP".</param>
    /// <param name="assignment">F1's settings, whose pad buttons the engine reads.</param>
    /// <returns>Whether one does.</returns>
    public bool Holds(string button, ButtonAssignment assignment)
    {
        if (XInput is int held && ((PluginButtons.GetValueOrDefault(button) & held) != 0 || Points(button, Stick.X, Stick.Y)))
        {
            return true;
        }

        if (Joystick is not uint buttons)
        {
            return false;
        }

        for (int place = 0; place < ButtonAssignment.PadButtons; place++)
        {
            if ((buttons & (1u << place)) != 0 && assignment.PadButton(place) == button)
            {
                return true;
            }
        }

        return Points(button, Axes.X - AxisMiddle, AxisMiddle - Axes.Y) || HatPoints(button);
    }

    /// <summary>
    /// Tells whether a stick points a direction.
    /// </summary>
    /// <param name="direction">The direction, such as "UP"; any other button points none.</param>
    /// <param name="x">Its offset from the middle, right positive.</param>
    /// <param name="y">Its offset from the middle, up positive.</param>
    /// <returns>Whether it does.</returns>
    private static bool Points(string direction, int x, int y) => direction switch
    {
        "UP" => y >= HalfThrow,
        "DOWN" => y <= -HalfThrow,
        "LEFT" => x <= -HalfThrow,
        "RIGHT" => x >= HalfThrow,
        _ => false,
    };

    /// <summary>
    /// Tells whether the joystick's hat points a direction, a slant pointing both its sides.
    /// </summary>
    /// <param name="direction">The direction, such as "UP"; any other button points none.</param>
    /// <returns>Whether it does.</returns>
    private bool HatPoints(string direction)
    {
        if (Hat is < 0 or >= FullTurn)
        {
            return false;
        }

        return direction switch
        {
            "UP" => Hat <= EighthTurn || Hat >= 7 * EighthTurn,
            "RIGHT" => Hat is >= EighthTurn and <= 3 * EighthTurn,
            "DOWN" => Hat is >= 3 * EighthTurn and <= 5 * EighthTurn,
            "LEFT" => Hat is >= 5 * EighthTurn and <= 7 * EighthTurn,
            _ => false,
        };
    }
}
