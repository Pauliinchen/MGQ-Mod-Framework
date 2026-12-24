//----------------------------------------------------------------
//  ShapeFillTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-22: Created
//
//----------------------------------------------------------------

using System;
using System.Linq;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Screen;
using MGQParadox.ModFramework.Ui.Pictures;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers shapes filled with soft edges on a picture laid out as RGSS3 keeps one: a box on whole
/// pixels filled as fill_rect fills it, a slanted and a round edge blending by the area they cover,
/// a framed shape whose layers meet without the picture showing between them, shapes side by side
/// that meet so too, a ring that leaves
/// its inside alone, and the topic the scripts call.
/// </summary>
public sealed class ShapeFillTests : IDisposable
{
    /// <summary>Opaque white: blue, green, red and alpha from the lowest byte up.</summary>
    private const uint White = 0xFFFFFFFF;

    /// <summary>Opaque black.</summary>
    private const uint Black = 0xFF000000;

    /// <summary>A see-through pixel.</summary>
    private const uint Clear = 0;

    /// <summary>The pictures the tests lay out.</summary>
    private readonly LaidBitmaps _bitmaps = new();

    /// <summary>
    /// Asserts that a box whose corners lie on whole pixels takes exactly its pixels in the color, a
    /// box whose sides lie on half pixels blends its edge pixels halfway with what they held, and
    /// that the coverage of a triangle and of a circle adds up to their areas.
    /// </summary>
    [Fact]
    public void Fill_BlendsEachPixelByTheAreaItCovers()
    {
        nint picture = _bitmaps.Lay(8, 6, (_, _) => Clear);
        Assert.True(ShapeFill.Fill((nuint)picture, new ScreenSize(8, 6), [[Layer(White, Box(2, 1, 5, 4))]]));
        uint[,] filled = LaidBitmaps.Read(picture, 8, 6);
        Assert.All(Pixels(8, 6), spot => Assert.Equal(spot.X is >= 2 and < 5 && spot.Y is >= 1 and < 4 ? White : Clear, filled[spot.X, spot.Y]));

        nint dark = _bitmaps.Lay(8, 6, (_, _) => Black);
        ShapeFill.Fill((nuint)dark, new ScreenSize(8, 6), [[Layer(White, Box(2.5, 1, 5.5, 4))]]);
        uint[,] halved = LaidBitmaps.Read(dark, 8, 6);
        Assert.Equal((0xFF808080u, White, 0xFF808080u, Black), (halved[2, 2], halved[3, 2], halved[5, 2], halved[6, 2]));
        nint clear = _bitmaps.Lay(8, 6, (_, _) => Clear);
        ShapeFill.Fill((nuint)clear, new ScreenSize(8, 6), [[Layer(White, Box(2.5, 1, 5.5, 4))]]);
        Assert.Equal(0x80FFFFFFu, LaidBitmaps.Read(clear, 8, 6)[2, 2]);

        ShapeCorner[] triangle = [new(1.3, 0.2), new(9.7, 3.1), new(4.4, 8.9)];
        double triangleArea = Math.Abs(((9.7 - 1.3) * (8.9 - 0.2)) - ((4.4 - 1.3) * (3.1 - 0.2))) / 2;
        Assert.Equal(triangleArea, ShapeFill.Coverage([triangle], new Box(1, 0, 9, 9)).Sum(), 3);
        ShapeCorner[] circle = Enumerable.Range(0, 400).Select(step => new ShapeCorner(10 + (7.5 * Math.Cos(step * Math.PI / 200)), 10 + (7.5 * Math.Sin(step * Math.PI / 200)))).ToArray();
        float[] round = ShapeFill.Coverage([circle], new Box(2, 2, 16, 16));
        Assert.Equal(Math.PI * 7.5 * 7.5, round.Sum(), 0);
        Assert.Contains(round, share => share is > 0.1f and < 0.9f);
    }

    /// <summary>
    /// Asserts that a framed box, a white edge with a black fill inside it on half pixels, mixes
    /// only the two where they meet, with nothing of the red picture between them, as do two stacks
    /// side by side that meet along a slanted line; that a ring, a
    /// layer with a hole inside it, fills its band and leaves its inside as it was; and that the topic
    /// fills layers given in parts of a pixel, one in colors that run from black to white along x, and
    /// answers false where the pixels are not found.
    /// </summary>
    [Fact]
    public void Layers_MeetWithoutASeamAndKeepAHole()
    {
        const uint red = 0xFFFF0000;
        nint framed = _bitmaps.Lay(10, 10, (_, _) => red);
        ShapeFill.Fill((nuint)framed, new ScreenSize(10, 10), [[Layer(White, Box(1, 1, 9, 9)), Layer(Black, Box(2.5, 2.5, 7.5, 7.5))]]);
        uint[,] meeting = LaidBitmaps.Read(framed, 10, 10);
        Assert.Equal((White, 0xFF808080u, Black, red), (meeting[1, 5], meeting[2, 5], meeting[4, 5], meeting[0, 5]));

        nint halves = _bitmaps.Lay(10, 10, (_, _) => red);
        ShapeFill.Fill((nuint)halves, new ScreenSize(10, 10), [[Layer(White, [new(1, 1), new(9, 1), new(1, 9)])], [Layer(Black, [new(9, 1), new(9, 9), new(1, 9)])]]);
        uint[,] split = LaidBitmaps.Read(halves, 10, 10);
        Assert.Equal((White, 0xFF808080u, Black, red), (split[3, 5], split[4, 5], split[5, 5], split[0, 5]));

        nint picture = _bitmaps.Lay(10, 10, (_, _) => Black);
        RubyArray layers =
        [
            new RubyArray { new RubyArray { 255, 255, 255, 255 }, new RubyArray { Numbers(Box(1, 1, 9, 9)) } },
            new RubyArray { RubyNil.Value, new RubyArray { Numbers(Box(3, 3, 7, 7)) } },
        ];
        var ui = new UiContext();
        ShapeFill.Register(ui.Context);

        Assert.True(ui.Value(ShapeFill.Topic, new RubyArray { (long)picture, 10, 10, 4, new RubyArray { layers } }).AsBool());
        uint[,] ring = LaidBitmaps.Read(picture, 10, 10);
        Assert.Equal((White, White, Black, Black), (ring[1, 1], ring[2, 5], ring[4, 4], ring[0, 0]));
        Assert.False(ui.Value(ShapeFill.Topic, new RubyArray { 0, 10, 10, 4, new RubyArray { layers } }).AsBool());

        nint band = _bitmaps.Lay(10, 4, (_, _) => Clear);
        RubyArray stops = [new RubyArray { 0, 0, 0, 0, 255 }, new RubyArray { 32, 255, 255, 255, 255 }];
        RubyArray animated = [new RubyArray { stops, new RubyArray { Numbers(Box(0, 0, 10, 4)) } }];
        Assert.True(ui.Value(ShapeFill.Topic, new RubyArray { (long)band, 10, 4, 4, new RubyArray { animated } }).AsBool());
        uint[,] running = LaidBitmaps.Read(band, 10, 4);
        Assert.Equal((0xFF101010u, 0xFF707070u, White), (running[0, 1], running[3, 1], running[9, 1]));
    }

    /// <summary>
    /// Frees the pictures.
    /// </summary>
    public void Dispose() => _bitmaps.Dispose();

    /// <summary>
    /// Tells the corners of a box going round it clockwise.
    /// </summary>
    /// <param name="left">Its left.</param>
    /// <param name="top">Its top.</param>
    /// <param name="right">Its right.</param>
    /// <param name="bottom">Its bottom.</param>
    /// <returns>The corners.</returns>
    private static ShapeCorner[] Box(double left, double top, double right, double bottom) =>
        [new(left, top), new(right, top), new(right, bottom), new(left, bottom)];

    /// <summary>
    /// Makes a layer of one outline in a color.
    /// </summary>
    /// <param name="color">The color.</param>
    /// <param name="corners">The outline's corners.</param>
    /// <returns>The layer.</returns>
    private static ShapeLayer Layer(uint color, ShapeCorner[] corners) => new(color, [corners]);

    /// <summary>
    /// Writes corners as the scripts send them: x and y in quarters of a pixel, one after another.
    /// </summary>
    /// <param name="corners">The corners.</param>
    /// <returns>The numbers.</returns>
    private static RubyArray Numbers(ShapeCorner[] corners)
    {
        var numbers = new RubyArray();
        foreach (ShapeCorner corner in corners)
        {
            numbers.Add((long)(corner.X * 4));
            numbers.Add((long)(corner.Y * 4));
        }

        return numbers;
    }

    /// <summary>
    /// Lists every pixel of a picture.
    /// </summary>
    /// <param name="width">Its width.</param>
    /// <param name="height">Its height.</param>
    /// <returns>Each pixel's x and y.</returns>
    private static (int X, int Y)[] Pixels(int width, int height) =>
        Enumerable.Range(0, width * height).Select(at => (at % width, at / width)).ToArray();
}
