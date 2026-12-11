//----------------------------------------------------------------
//  AutoScroll.cs
//
//  Changelog:
//      Paulinchen  2026-12-11: Created
//
//----------------------------------------------------------------

using System;

namespace MGQParadox.ModFramework.Ui.Tree;

/// <summary>
/// Where a component that scrolls by itself is in its loop, see <see cref="AutoScroll"/>.
/// </summary>
internal sealed class AutoScrollState
{
    /// <summary>Gets or sets where it is, in pixels and parts of one.</summary>
    public double At { get; set; }

    /// <summary>Gets or sets the ticks it still waits before it moves.</summary>
    public int Wait { get; set; } = AutoScroll.DelayTicks;

    /// <summary>Gets or sets where a turn of the wheel started it from.</summary>
    public int EaseFrom { get; set; }

    /// <summary>Gets or sets where a turn of the wheel moves it to.</summary>
    public int EaseTo { get; set; }

    /// <summary>Gets or sets the ticks a turn of the wheel moved it so far, <see cref="AutoScroll.WheelTicks"/> once it arrived.</summary>
    public int EaseTick { get; set; } = AutoScroll.WheelTicks;

    /// <summary>Gets whether a turn of the wheel still moves it.</summary>
    public bool Easing => EaseTick < AutoScroll.WheelTicks;

    /// <summary>
    /// Starts the loop again at the top, as for a new text.
    /// </summary>
    public void Restart()
    {
        At = 0;
        Wait = AutoScroll.DelayTicks;
        EaseTick = AutoScroll.WheelTicks;
    }
}

/// <summary>
/// Scrolls the lines of a text that outgrow it by themselves, as Jetpack Compose's basicMarquee
/// scrolls a text: they wait at the top, move at a steady speed until the last shows, wait there
/// and go back to the top. While the pointer is on the text, they stop and the wheel and its
/// scrollbar move them by hand; once the pointer leaves, they wait and go on from where they are.
/// </summary>
/// <remarks>
/// WCAG 2.2.2 asks that moving text can be paused, which the pointer on it does.
/// </remarks>
internal static class AutoScroll
{
    /// <summary>
    /// The ticks of a second: the scripts tick the tree once a frame of the game, which draws 60 a second.
    /// </summary>
    public const int TicksPerSecond = 60;

    /// <summary>
    /// The ticks it waits at its top before it moves and at its end before it goes back:
    /// basicMarquee's initial and repeat delay of 1200 ms.
    /// </summary>
    public const int DelayTicks = 1200 * TicksPerSecond / 1000;

    /// <summary>
    /// The pixels it moves a second: basicMarquee's velocity of 30 dp a second, in the UI's pixels.
    /// </summary>
    public const double PixelsPerSecond = 30;

    /// <summary>
    /// The ticks a turn of the wheel takes to move it, easing out: 150 ms.
    /// </summary>
    public const int WheelTicks = 150 * TicksPerSecond / 1000;

    /// <summary>
    /// Has a turn of the wheel move it by pixels, from where an earlier turn was taking it.
    /// </summary>
    /// <param name="node">The text.</param>
    /// <param name="pixels">The pixels, negative up.</param>
    public static void Wheel(Node node, int pixels)
    {
        AutoScrollState state = node.AutoScrolling;
        int goal = Scroll.Clamp(node, (state.Easing ? state.EaseTo : node.ScrollTop) + pixels);
        (state.EaseFrom, state.EaseTo, state.EaseTick) = (node.ScrollTop, goal, 0);
    }

    /// <summary>
    /// Moves its lines by one tick: along a turn of the wheel, else not while the pointer holds them,
    /// else on in their loop; only they move, so the text is not laid out again.
    /// </summary>
    /// <param name="node">The text, laid out and outgrown by its lines.</param>
    /// <param name="held">Whether the pointer is on it or drags its scrollbar.</param>
    /// <returns>Whether it moved.</returns>
    public static bool Step(Node node, bool held)
    {
        AutoScrollState state = node.AutoScrolling;
        int top = node.ScrollTop;
        if (state.Easing)
        {
            state.EaseTick++;
            double share = 1 - Math.Pow(1 - ((double)state.EaseTick / WheelTicks), 3);
            bool eased = node.ScrollLinesTo(Scroll.Clamp(node, state.EaseFrom + (int)Math.Round((state.EaseTo - state.EaseFrom) * share, MidpointRounding.AwayFromZero)));
            (state.At, state.Wait) = (node.ScrollTop, DelayTicks);
            return eased;
        }

        if (held)
        {
            (state.At, state.Wait) = (top, DelayTicks);
            return false;
        }

        if ((int)state.At != top)
        {
            state.At = top;
        }

        if (state.Wait > 0)
        {
            state.Wait--;
            return false;
        }

        int end = node.ScrollTotal - node.ScrollShown;
        if (state.At >= end)
        {
            state.Restart();
            return node.ScrollLinesTo(0);
        }

        state.At = Math.Min(state.At + (PixelsPerSecond / TicksPerSecond), end);
        state.Wait = state.At >= end ? DelayTicks : 0;
        return node.ScrollLinesTo((int)state.At);
    }
}
