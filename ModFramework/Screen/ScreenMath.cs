//----------------------------------------------------------------
//  ScreenMath.cs
//
//  Changelog:
//      Paulinchen  2026-12-21: Kept a window's middle at a new size and moved a window into an area
//                            - Told the canvas of a window that shows 640x480 at its real pixels, up to the largest size offered
//                            - Turned sizes between a monitor's real and unscaled pixels
//                            - Told the canvas of such a window without a largest size too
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
    /// Tells the largest 4:3 canvas inside an area, such as the monitor of fullscreen, that the
    /// engine's drawing areas take, past the largest size the Resolution row offers.
    /// </summary>
    /// <remarks>
    /// The height is a multiple of 3, so the width is a whole number of pixels.
    /// </remarks>
    /// <param name="monitor">The area's width and height.</param>
    /// <returns>The canvas; <see langword="null"/> when it is not above 640x480.</returns>
    public static ScreenSize? FullCanvas(ScreenSize monitor)
    {
        int height = Math.Min(Math.Min(monitor.Height, monitor.Width * 3 / 4), EnginePatch.MostHeight);
        height -= height % 3;
        return height > LogicalHeight ? new ScreenSize(height * 4 / 3, height) : null;
    }

    /// <summary>
    /// Tells the canvas of a window's inside that shows 640x480 at its real pixels: the largest 4:3
    /// size of the inside asked for that fits the room, up to the largest canvas offered, which
    /// the engine stretches over the rest of the inside.
    /// </summary>
    /// <param name="asked">The inside asked for, in real pixels.</param>
    /// <param name="room">The most the inside may take, in real pixels.</param>
    /// <param name="largest">The largest canvas offered; <see langword="null"/> for none, the canvas the inside.</param>
    /// <returns>The canvas and the inside; <see langword="null"/> when the inside is not above 640x480.</returns>
    public static (ScreenSize Canvas, ScreenSize Inside)? FollowCanvas(ScreenSize asked, ScreenSize room, ScreenSize? largest)
    {
        if (FullCanvas(new ScreenSize(Math.Min(asked.Width, room.Width), Math.Min(asked.Height, room.Height))) is not ScreenSize inside)
        {
            return null;
        }

        return (largest is ScreenSize limit && inside.Height > limit.Height ? limit : inside, inside);
    }

    /// <summary>
    /// Takes a monitor's scaling out of a box of its real pixels.
    /// </summary>
    /// <param name="box">The box.</param>
    /// <param name="dpi">The monitor's DPI.</param>
    /// <returns>The box in unscaled pixels.</returns>
    public static Box Told(Box box, int dpi) =>
        new(box.X * ScreenDpi.Base / dpi, box.Y * ScreenDpi.Base / dpi, box.Width * ScreenDpi.Base / dpi, box.Height * ScreenDpi.Base / dpi);

    /// <summary>
    /// Takes a monitor's scaling out of a size of its real pixels.
    /// </summary>
    /// <param name="size">The size.</param>
    /// <param name="dpi">The monitor's DPI.</param>
    /// <returns>The size in unscaled pixels.</returns>
    public static ScreenSize Told(ScreenSize size, int dpi) => new(size.Width * ScreenDpi.Base / dpi, size.Height * ScreenDpi.Base / dpi);

    /// <summary>
    /// Puts a monitor's scaling onto a size in unscaled pixels, as Windows shows it on the monitor.
    /// </summary>
    /// <param name="size">The size.</param>
    /// <param name="dpi">The monitor's DPI.</param>
    /// <returns>The size in real pixels.</returns>
    public static ScreenSize Scaled(ScreenSize size, int dpi) => new(size.Width * dpi / ScreenDpi.Base, size.Height * dpi / ScreenDpi.Base);

    /// <summary>
    /// Tells the box of a size centered in an area, its top left kept inside the area so a title
    /// bar shows.
    /// </summary>
    /// <param name="size">The size.</param>
    /// <param name="area">The area.</param>
    /// <returns>The box.</returns>
    public static Box Centered(ScreenSize size, Box area) =>
        new(Math.Max(area.X + ((area.Width - size.Width) / 2), area.X), Math.Max(area.Y + ((area.Height - size.Height) / 2), area.Y), size.Width, size.Height);

    /// <summary>
    /// Tells the box of a size around another box's middle.
    /// </summary>
    /// <param name="box">The box whose middle is kept.</param>
    /// <param name="size">The size.</param>
    /// <returns>The box.</returns>
    public static Box Around(Box box, ScreenSize size) =>
        new(box.X + ((box.Width - size.Width) / 2), box.Y + ((box.Height - size.Height) / 2), size.Width, size.Height);

    /// <summary>
    /// Moves a box into an area as far as needed, its top left kept inside the area so a title bar
    /// shows.
    /// </summary>
    /// <param name="box">The box.</param>
    /// <param name="area">The area.</param>
    /// <returns>The box moved.</returns>
    public static Box Within(Box box, Box area) => box with
    {
        X = Math.Max(Math.Min(box.X, area.X + area.Width - box.Width), area.X),
        Y = Math.Max(Math.Min(box.Y, area.Y + area.Height - box.Height), area.Y),
    };
}
