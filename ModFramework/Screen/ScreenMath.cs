//----------------------------------------------------------------
//  ScreenMath.cs
//
//  Changelog:
//      Paulinchen  2026-12-03: Sized the Borderless picture to the largest 4:3 size of its monitor
//      Paulinchen  2026-11-18: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;

namespace MGQParadox.ModFramework.Screen;

/// <summary>
/// A width and a height in pixels.
/// </summary>
/// <param name="Width">The width.</param>
/// <param name="Height">The height.</param>
internal readonly record struct ScreenSize(int Width, int Height)
{
    /// <summary>
    /// Gets whether either side is 0.
    /// </summary>
    public bool Empty => Width == 0 || Height == 0;

    /// <summary>
    /// Adds the sides of two sizes, such as a canvas and the frame around it.
    /// </summary>
    /// <param name="size">The first size.</param>
    /// <param name="more">The size added.</param>
    /// <returns>The sum.</returns>
    public static ScreenSize operator +(ScreenSize size, ScreenSize more) => new(size.Width + more.Width, size.Height + more.Height);

    /// <summary>
    /// Writes the size as the log shows it.
    /// </summary>
    /// <returns>Such as "1280x960".</returns>
    public override string ToString() => string.Create(CultureInfo.InvariantCulture, $"{Width}x{Height}");
}

/// <summary>
/// A box on the screen.
/// </summary>
/// <param name="X">Its left edge.</param>
/// <param name="Y">Its top edge.</param>
/// <param name="Width">Its width.</param>
/// <param name="Height">Its height.</param>
internal readonly record struct Box(int X, int Y, int Width, int Height)
{
    /// <summary>
    /// Gets the box's width and height.
    /// </summary>
    public ScreenSize Size => new(Width, Height);

    /// <summary>
    /// Writes the box as the log shows it.
    /// </summary>
    /// <returns>Such as "0,0 2560x1440".</returns>
    public override string ToString() => string.Create(CultureInfo.InvariantCulture, $"{X},{Y} {Width}x{Height}");
}

/// <summary>
/// The sizes of the game's window that need no Windows: what fits a monitor, the canvas of
/// fullscreen and where a window lies centered.
/// </summary>
internal static class ScreenMath
{
    /// <summary>The screen's width the game is made for.</summary>
    public const int LogicalWidth = 640;

    /// <summary>The screen's height the game is made for.</summary>
    public const int LogicalHeight = 480;

    /// <summary>
    /// Gets the screen size the game is made for.
    /// </summary>
    public static ScreenSize Logical => new(LogicalWidth, LogicalHeight);

    /// <summary>
    /// Lists the canvases whose window, with a frame around it, fits a work area.
    /// </summary>
    /// <param name="canvases">The canvases.</param>
    /// <param name="frame">The width and height the title bar and frame add.</param>
    /// <param name="work">The work area's width and height.</param>
    /// <returns>Those that fit, in their order.</returns>
    public static List<ScreenSize> Fitting(IEnumerable<ScreenSize> canvases, ScreenSize frame, ScreenSize work) =>
        [.. canvases.Where(canvas => canvas.Width + frame.Width <= work.Width && canvas.Height + frame.Height <= work.Height)];

    /// <summary>
    /// Tells the canvas of fullscreen: the largest 4:3 size of a monitor's height that the engine's
    /// drawing areas take, past the largest size a window offers.
    /// </summary>
    /// <remarks>
    /// The height is a multiple of 3, so the width is a whole number of pixels.
    /// </remarks>
    /// <param name="monitor">The monitor's width and height.</param>
    /// <returns>The canvas; <see langword="null"/> when it is not above 640x480.</returns>
    public static ScreenSize? FullCanvas(ScreenSize monitor)
    {
        int height = Math.Min(Math.Min(monitor.Height, monitor.Width * 3 / 4), EnginePatch.MostHeight);
        height -= height % 3;
        return height > LogicalHeight ? new ScreenSize(height * 4 / 3, height) : null;
    }

    /// <summary>
    /// Tells the box of a size centered in an area, its top left kept inside the area so a title
    /// bar shows.
    /// </summary>
    /// <param name="size">The size.</param>
    /// <param name="area">The area.</param>
    /// <returns>The box.</returns>
    public static Box Centered(ScreenSize size, Box area) =>
        new(Math.Max(area.X + ((area.Width - size.Width) / 2), area.X), Math.Max(area.Y + ((area.Height - size.Height) / 2), area.Y), size.Width, size.Height);
}
