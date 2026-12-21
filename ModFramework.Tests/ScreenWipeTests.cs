//----------------------------------------------------------------
//  ScreenWipeTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-21: Created
//
//----------------------------------------------------------------

using System;
using System.Linq;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Topics;
using MGQParadox.ModFramework.Ui.Pictures;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers a transition through a picture above 640x480 as the scripts run it: a burst picture, black
/// in its middle and white at its edges, stretched over a frozen picture twice its size; halfway
/// the middle shows the next screen, the corners still the frozen one, a row's alphas byte for byte,
/// the frozen picture's colors kept, the alphas point-symmetric about the middle; the last frame
/// leaves nothing of it and ends the transition. Both pictures lie in memory as RGSS3 keeps a Bitmap, their rows from the bottom up.
/// </summary>
public sealed class ScreenWipeTests : IDisposable
{
    /// <summary>The burst picture's width.</summary>
    private const int ShapeWidth = 8;

    /// <summary>Its height.</summary>
    private const int ShapeHeight = 6;

    /// <summary>The frozen picture's width, twice the burst's.</summary>
    private const int FrozenWidth = 16;

    /// <summary>Its height.</summary>
    private const int FrozenHeight = 12;

    /// <summary>The frames of the transition, as the game's battle start.</summary>
    private const int Frames = 60;

    /// <summary>The softness of the game's battle start.</summary>
    private const int Vague = 100;

    /// <summary>The frozen map's color, opaque.</summary>
    private const uint Map = 0xFF4A7A3C;

    /// <summary>
    /// The alphas of the frozen picture's second row halfway, each pixel blended a quarter or three
    /// quarters between two of the burst's.
    /// </summary>
    private static readonly uint[] SecondRowHalfway = [255, 255, 215, 161, 110, 72, 39, 24, 24, 39, 72, 110, 161, 215, 255, 255];

    /// <summary>The Bitmaps laid out, freed at the end.</summary>
    private readonly LaidBitmaps _bitmaps = new();

    /// <summary>
    /// Asserts the battle start's wipe halfway and at its end.
    /// </summary>
    [Fact]
    public void BurstWipe_OpensFromTheMiddleAndEndsWhole()
    {
        var ui = new UiContext();
        ScreenTopics.Register(ui.Context);
        nint shape = _bitmaps.Lay(ShapeWidth, ShapeHeight, (x, y) => Burst(x, y));
        nint frozen = _bitmaps.Lay(FrozenWidth, FrozenHeight, (_, _) => Map);

        bool started = ui.Value(ScreenTopics.WipeStartTopic, new RubyArray { (long)shape, ShapeWidth, ShapeHeight, FrozenWidth, FrozenHeight }).AsBool();
        bool halfway = ui.Value(ScreenTopics.WipeTopic, new RubyArray { (long)frozen, Frames / 2, Frames, Vague }).AsBool();
        uint[,] middle = LaidBitmaps.Read(frozen, FrozenWidth, FrozenHeight);

        Assert.True(started && halfway);
        Assert.Equal(SecondRowHalfway, Enumerable.Range(0, FrozenWidth).Select(x => Alpha(middle[x, 1])));
        Assert.Equal(0u, Alpha(middle[FrozenWidth / 2, FrozenHeight / 2]));
        Assert.All(new[] { middle[0, 0], middle[FrozenWidth - 1, 0], middle[0, FrozenHeight - 1], middle[FrozenWidth - 1, FrozenHeight - 1] }, corner => Assert.Equal(255u, Alpha(corner)));
        Assert.All(Flatten(middle), pixel => Assert.Equal(Map & 0x00FFFFFF, pixel & 0x00FFFFFF));
        for (int y = 0; y < FrozenHeight; y++)
        {
            for (int x = 0; x < FrozenWidth; x++)
            {
                Assert.Equal(Alpha(middle[x, y]), Alpha(middle[FrozenWidth - 1 - x, FrozenHeight - 1 - y]));
            }
        }

        bool last = ui.Value(ScreenTopics.WipeTopic, new RubyArray { (long)frozen, Frames, Frames, Vague }).AsBool();
        bool after = ui.Value(ScreenTopics.WipeTopic, new RubyArray { (long)frozen, Frames, Frames, Vague }).AsBool();

        Assert.True(last);
        Assert.All(Flatten(LaidBitmaps.Read(frozen, FrozenWidth, FrozenHeight)), pixel => Assert.Equal(0u, Alpha(pixel)));
        Assert.False(after);
    }

    /// <summary>
    /// Frees the laid-out Bitmaps.
    /// </summary>
    public void Dispose() => _bitmaps.Dispose();

    /// <summary>
    /// Tells the burst's pixel: its grey rises with the distance from the picture's middle, black
    /// there and white at the corners, as BattleStart's.
    /// </summary>
    /// <param name="x">The pixel's x.</param>
    /// <param name="y">The pixel's y.</param>
    /// <returns>The pixel, opaque.</returns>
    private static uint Burst(int x, int y)
    {
        double Distance(double across, double down) => Math.Sqrt((across * across) + (down * down));
        double corner = Distance(0.5 - (ShapeWidth / 2.0), 0.5 - (ShapeHeight / 2.0));
        uint grey = (uint)Math.Round(Distance(x + 0.5 - (ShapeWidth / 2.0), y + 0.5 - (ShapeHeight / 2.0)) / corner * 255);
        return 0xFF000000 | (grey << 16) | (grey << 8) | grey;
    }

    /// <summary>
    /// Tells a pixel's alpha.
    /// </summary>
    /// <param name="pixel">The pixel.</param>
    /// <returns>The alpha.</returns>
    private static uint Alpha(uint pixel) => pixel >> 24;

    /// <summary>
    /// Lists a picture's pixels.
    /// </summary>
    /// <param name="pixels">The pixels by x and y.</param>
    /// <returns>Each pixel.</returns>
    private static System.Collections.Generic.IEnumerable<uint> Flatten(uint[,] pixels)
    {
        foreach (uint pixel in pixels)
        {
            yield return pixel;
        }
    }
}
