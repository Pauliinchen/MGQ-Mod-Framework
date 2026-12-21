//----------------------------------------------------------------
//  UnitFrameSteps.cs
//
//  Changelog:
//      Paulinchen  2026-12-21: Moved into the Mod Framework as the steps of its unit frame, which any hud draws a character in
//                            - Left 1 px between the level bars of the Small look at the three narrow steps
//      Paulinchen  2026-11-16: Offered the steps of each box apart, the party box limit only where their rows meet
//                            - Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;

namespace MGQParadox.ModFramework.Ui.Layout;

/// <summary>
/// The two looks of a unit frame.
/// </summary>
internal enum UnitFrameLook
{
    /// <summary>
    /// The map sprite and the bars without text.
    /// </summary>
    Small,

    /// <summary>
    /// The face and the bars with their names and numbers.
    /// </summary>
    Large,
}

/// <summary>
/// What a unit frame's look follows: its width, or one look at every step.
/// </summary>
internal enum UnitFrameOption
{
    /// <summary>
    /// The look follows the width: Small below <see cref="UnitFrameSteps.LargeFrom"/>, Large from it.
    /// </summary>
    Auto,

    /// <summary>
    /// The Small look at every step.
    /// </summary>
    Small,

    /// <summary>
    /// The Large look at every step.
    /// </summary>
    Large,
}

/// <summary>
/// One of a unit frame's six widths with the sizes of everything it draws there, in pixels.
/// </summary>
/// <param name="Number">The step, 1 the narrowest.</param>
/// <param name="Width">The frame's width.</param>
/// <param name="NameFont">The font of the name.</param>
/// <param name="LevelFont">The font of the level text.</param>
/// <param name="BarFont">The font of the HP and MP bars' names and numbers in the Large look.</param>
/// <param name="SmallBar">The height of the HP and MP bars in the Small look, which carry no text.</param>
/// <param name="LevelBar">The height of each level bar.</param>
/// <param name="SmallLevelGap">The room between the level bars in the Small look.</param>
/// <param name="LargeLevelGap">The room between the level bars in the Large look.</param>
/// <param name="PictureGap">The room between the picture and the text column.</param>
/// <param name="RowGap">The room between the rows of the text column.</param>
internal sealed record UnitFrameStep(int Number, int Width, int NameFont, int LevelFont, int BarFont, int SmallBar, int LevelBar,
                                     int SmallLevelGap, int LargeLevelGap, int PictureGap, int RowGap)
{
    /// <summary>
    /// Tells the room between the level bars in a look.
    /// </summary>
    /// <param name="look">The look.</param>
    /// <returns>The pixels.</returns>
    public int LevelGap(UnitFrameLook look) => look == UnitFrameLook.Large ? LargeLevelGap : SmallLevelGap;
}

/// <summary>
/// The unit frame's steps: the six widths a hud that holds one snaps to, and the look at each.
/// </summary>
internal static class UnitFrameSteps
{
    /// <summary>
    /// The narrowest width with the Large look while the option is Auto.
    /// </summary>
    public const int LargeFrom = 240;

    /// <summary>
    /// The six steps.
    /// </summary>
    public static readonly IReadOnlyList<UnitFrameStep> All =
    [
        new(1, 170, 14, 14, 14, 8, 4, 1, 2, 6, 2),
        new(2, 204, 16, 14, 14, 10, 4, 1, 2, 6, 2),
        new(3, 240, 16, 14, 14, 12, 4, 1, 2, 6, 2),
        new(4, 288, 18, 16, 16, 14, 5, 2, 2, 8, 2),
        new(5, 336, 20, 18, 18, 16, 6, 2, 4, 8, 4),
        new(6, 384, 24, 20, 20, 18, 7, 2, 4, 10, 4),
    ];

    /// <summary>
    /// Finds the step nearest a width, the narrower of two equally near.
    /// </summary>
    /// <param name="width">The frame's width.</param>
    /// <returns>The step.</returns>
    public static UnitFrameStep StepOf(int width) => All.OrderBy(step => Math.Abs(step.Width - width)).First();

    /// <summary>
    /// Tells the look at a step.
    /// </summary>
    /// <param name="step">The step.</param>
    /// <param name="option">What the look follows.</param>
    /// <returns>The look.</returns>
    public static UnitFrameLook LookOf(UnitFrameStep step, UnitFrameOption option)
    {
        ArgumentNullException.ThrowIfNull(step);
        return option switch
        {
            UnitFrameOption.Small => UnitFrameLook.Small,
            UnitFrameOption.Large => UnitFrameLook.Large,
            _ => step.Width >= LargeFrom ? UnitFrameLook.Large : UnitFrameLook.Small,
        };
    }

    /// <summary>
    /// Tells the width a frame takes while the player kept none: step 1 for the Small look, step 3
    /// otherwise.
    /// </summary>
    /// <param name="option">What the look follows.</param>
    /// <returns>The width.</returns>
    public static int DefaultWidth(UnitFrameOption option) => option == UnitFrameOption.Small ? All[0].Width : All[2].Width;

    /// <summary>
    /// Describes a step for the log, such as "step 4 (288 px), Large (Auto)".
    /// </summary>
    /// <param name="step">The step.</param>
    /// <param name="option">What the look follows.</param>
    /// <returns>The text.</returns>
    public static string Describe(UnitFrameStep step, UnitFrameOption option)
    {
        ArgumentNullException.ThrowIfNull(step);
        return string.Create(CultureInfo.InvariantCulture, $"step {step.Number} ({step.Width} px), {LookOf(step, option)} ({option})");
    }
}
