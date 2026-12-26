//----------------------------------------------------------------
//  PictureScaleTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-26: Checked a pixel lying partly under two shrunk pixels counted in both by its share
//      Paulinchen  2026-12-24: Checked a smooth face enlarged in one pass to the last bit as the engine's copies draw it
//      Paulinchen  2026-12-21: Checked a smooth face shrunk in one pass, each pixel the average of the pixels it covers
//                            - Checked an icon with soft edges copied scaled in one pass byte for byte as the nearest at every factor
//      Paulinchen  2026-11-09: Created
//
//----------------------------------------------------------------

using System;
using System.Linq;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Ui.Pictures;
using static MGQParadox.ModFramework.Tests.TreeHarness;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers a picture that scales to its room: a map figure and a face in the items of a grid, each as
/// high as its item's width lets it be, and the plan of their pixels, sharp and smooth, larger and
/// smaller; and an icon of the game's iconset copied scaled in one pass.
/// </summary>
public sealed class PictureScaleTests
{
    /// <summary>A see-through pixel: blue, green, red and alpha from the lowest byte up.</summary>
    private const uint Clear = 0;

    /// <summary>
    /// Asserts that a figure of 12 by 30 pixels and a face of 96 that keep their proportions take
    /// their grid item's width and the height it gives them, also as the window narrows; that the
    /// figure enlarged sharp takes each pixel's nearest pixel, in whole blocks at a whole factor and
    /// shrunk too; that the face enlarged smooth blends between two pixels and shrinks in one
    /// stretch; that cover keeps the proportions past the room and fill takes the room; and that the
    /// topic answers the plan, nil without room.
    /// </summary>
    [Fact]
    public void Picture_ScalesToItsRoomSharpOrSmooth()
    {
        var tree = new TreeHarness();
        RubyHash report = tree.Frame(Adds(
            Node(10, null, "window", ("size", new RubyArray { 150, RubyNil.Value })),
            Node(11, 10, "grid", ("layout", "grid"), ("columns", 12), ("gap", 6)),
            Node(12, 11, "stack", ("span", 6)),
            Node(13, 11, "stack", ("span", 6)),
            Node(22, 12, "picture", Measured(12, 30), ("aspect", true)),
            Node(23, 13, "picture", Measured(96, 96), ("aspect", true))));

        Assert.Equal([0, 0, 72, 180], Rect(report, 22));
        Assert.Equal([78, 0, 72, 72], Rect(report, 23));
        report = tree.Frame(Set(10, "size", new RubyArray { 102, RubyNil.Value }));
        Assert.Equal([0, 0, 48, 120], Rect(report, 22));

        PictureScalePlan figure = PictureScale.Plan(12, 30, 72, 180, PictureFit.Contain, PictureSampling.Sharp)!;
        Assert.Equal((72, 180, ScaleWay.Samples), (figure.Width, figure.Height, figure.Across.Way));
        Assert.Equal([0, 0, 0, 0, 0, 0, 1], figure.Across.Samples.Take(7).Select(sample => sample.From));
        Assert.All(figure.Down.Samples, sample => Assert.Equal((sample.From, 0), (sample.Toward, sample.Weight)));
        PictureScalePlan small = PictureScale.Plan(12, 30, 72, 20, PictureFit.Contain, PictureSampling.Sharp)!;
        Assert.Equal((8, 20), (small.Width, small.Height));
        Assert.Equal([0, 2, 3, 5, 6, 8, 9, 11], small.Across.Samples.Select(sample => sample.From));

        PictureScalePlan face = PictureScale.Plan(96, 96, 200, 192, PictureFit.Contain, PictureSampling.Smooth)!;
        Assert.Equal((192, 192), (face.Width, face.Height));
        Assert.Equal([new ScaleSample(0, 1, 0), new ScaleSample(0, 1, 64), new ScaleSample(0, 1, 191), new ScaleSample(1, 2, 64)], face.Down.Samples.Take(4));
        Assert.Equal(new ScaleSample(95, 95, 0), face.Down.Samples[^1]);
        PictureScalePlan shrunk = PictureScale.Plan(96, 96, 48, 48, PictureFit.Contain, PictureSampling.Smooth)!;
        Assert.Equal((48, ScaleWay.Stretch, ScaleWay.Stretch), (shrunk.Width, shrunk.Across.Way, shrunk.Down.Way));
        Assert.Equal(ScaleWay.Copy, PictureScale.Plan(96, 96, 96, 200, PictureFit.Contain, PictureSampling.Smooth)!.Down.Way);

        PictureScalePlan cover = PictureScale.Plan(12, 30, 72, 72, PictureFit.Cover, PictureSampling.Sharp)!;
        Assert.Equal((72, 180), (cover.Width, cover.Height));
        PictureScalePlan fill = PictureScale.Plan(12, 30, 72, 72, PictureFit.Fill, PictureSampling.Smooth)!;
        Assert.Equal((72, 72, ScaleWay.Samples, ScaleWay.Samples), (fill.Width, fill.Height, fill.Across.Way, fill.Down.Way));

        var ui = new UiContext();
        PictureScale.Register(ui.Context);
        RubyArray answer = ui.Value(PictureScale.Topic, new RubyArray { 12, 30, 72, 180, "contain", "sharp" }).AsArray();
        Assert.Equal((72, 180, "samples", 72), (answer[0].AsInt(), answer[1].AsInt(), answer[2].AsArray()[0].AsText(), answer[2].AsArray()[1].AsArray().Count));
        Assert.True(ui.Value(PictureScale.Topic, new RubyArray { 12, 30, 0, 180, "contain", "sharp" }).IsNil);
    }

    /// <summary>
    /// Checks that a sharp icon of 8 by 4 pixels with soft alpha edges, beside another on its sheet,
    /// copies scaled in one pass byte for byte as the game's nearest copies drew it, each pixel its
    /// nearest pixel of the icon whole, at its own size, between whole factors and at twice it; that
    /// a smooth one that grows across and shrinks down is left to the game's copies; and that a part
    /// outside the sheet is not copied.
    /// </summary>
    [Fact]
    public void SoftIcon_CopiesAsTheNearestAtEveryFactor()
    {
        using var bitmaps = new LaidBitmaps();
        uint[] alphas = [0x00, 0x01, 0x40, 0x80, 0xC8, 0xFF];
        Func<int, int, uint> soft = (x, y) => (alphas[(x + y) % alphas.Length] << 24) | (uint)(0x123456 * (x + 1) * (y + 3)) & 0xFFFFFF;
        nint sheet = bitmaps.Lay(10, 4, (x, y) => x < 2 ? 0xFF808080 : soft(x - 2, y));
        var ui = new UiContext();
        PictureScale.Register(ui.Context);

        foreach ((int width, int height) in new[] { (8, 4), (10, 5), (12, 6), (16, 8) })
        {
            nint copy = bitmaps.Lay(width, height, (_, _) => Clear);
            Assert.True(Copy(ui, sheet, 2, copy, width, height, "sharp"));
            uint[,] read = LaidBitmaps.Read(copy, width, height);
            for (int y = 0; y < height; y++)
            {
                for (int x = 0; x < width; x++)
                {
                    Assert.Equal(soft((int)((x + 0.5) * 8 / width), (int)((y + 0.5) * 4 / height)), read[x, y]);
                }
            }
        }

        nint other = bitmaps.Lay(12, 3, (_, _) => Clear);
        Assert.False(Copy(ui, sheet, 2, other, 12, 3, "smooth"));
        Assert.False(Copy(ui, sheet, 4, other, 12, 3, "sharp"));
    }

    /// <summary>
    /// Checks that a smooth picture of 8 by 4 pixels shrunk to 4 by 2 and to 3 by 2 takes in each
    /// pixel the average of what it covers, a pixel of the picture under two of them counted in both
    /// by its share, its colors weighed by their alpha, so a see-through pixel adds no color, and a
    /// see-through block stays see-through.
    /// </summary>
    [Fact]
    public void SmoothFace_ShrinksToTheAverageOfThePixelsEachCovers()
    {
        using var bitmaps = new LaidBitmaps();
        uint[,] face =
        {
            { 0xFF0000FF, 0xFF0000FF, 0xFFFF0000, 0x00FFFFFF, 0, 0, 0xFF101010, 0xFF303030 },
            { 0xFF0000FF, 0xFF0000FF, 0xFFFF0000, 0xFFFF0000, 0, 0, 0xFF202020, 0xFF404040 },
            { 0x80FFFFFF, 0x80FFFFFF, 0xFF00FF00, 0xFF00FF00, 0, 0, 0xFF000000, 0xFF000000 },
            { 0x80FFFFFF, 0x80FFFFFF, 0xFF00FF00, 0xFF00FF00, 0, 0, 0xFF000000, 0xFF000000 },
        };
        nint sheet = bitmaps.Lay(10, 4, (x, y) => x < 2 ? 0xFF808080 : face[y, x - 2]);
        var ui = new UiContext();
        PictureScale.Register(ui.Context);

        nint half = bitmaps.Lay(4, 2, (_, _) => Clear);
        Assert.True(Copy(ui, sheet, 2, half, 4, 2, "smooth"));
        uint[,] halved = LaidBitmaps.Read(half, 4, 2);
        Assert.Equal([0xFF0000FF, 0xBFFF0000, 0x00000000, 0xFF282828, 0x80FFFFFF, 0xFF00FF00, 0x00000000, 0xFF000000],
                     new[] { halved[0, 0], halved[1, 0], halved[2, 0], halved[3, 0], halved[0, 1], halved[1, 1], halved[2, 1], halved[3, 1] });

        nint third = bitmaps.Lay(3, 2, (_, _) => Clear);
        Assert.True(Copy(ui, sheet, 2, third, 3, 2, "smooth"));
        uint[,] thirds = LaidBitmaps.Read(third, 3, 2);
        Assert.Equal([0xFF3F00BF, 0x4FFF0000, 0xBF282828], new[] { thirds[0, 0], thirds[1, 0], thirds[2, 0] });
    }

    /// <summary>
    /// Checks that a smooth picture of 4 by 2 pixels with soft and clear ones, beside another on its
    /// sheet, enlarges to 6 by 3 as the engine draws it line by line: the rows copied and blended
    /// toward the next at its weight, then the columns. The expected pixels are worked out with the
    /// engine's own blend tables.
    /// </summary>
    [Fact]
    public void SmoothFace_EnlargesToTheLastBitAsTheEngineBlends()
    {
        using var bitmaps = new LaidBitmaps();
        uint[,] face =
        {
            { 0xFFE02010, 0xFF20C040, 0x8040A0F0, 0x00FFFFFF },
            { 0xC8102030, 0xFF8090A0, 0x01FF0080, 0xFFFFFFFF },
        };
        uint[,] enlarged =
        {
            { 0xFFE02010, 0xFF7F7028, 0xFF22BD4F, 0xFF2DB28A, 0x8040A0F0, 0x00FFFFFF },
            { 0xFF8D201C, 0xFF6E6446, 0xFF4EA67B, 0xFF49A3A5, 0x9F8DC5F5, 0x80FFFFFF },
            { 0xC8102030, 0xE34F5F6F, 0xFF8090A0, 0xFF808E9F, 0x80FFFEFE, 0xFFFFFFFF },
        };
        nint sheet = bitmaps.Lay(6, 2, (x, y) => x < 2 ? 0xFF808080 : face[y, x - 2]);
        nint copy = bitmaps.Lay(6, 3, (_, _) => Clear);
        var ui = new UiContext();
        PictureScale.Register(ui.Context);

        Assert.True(ui.Value(PictureScale.CopyTopic, new RubyArray { (long)sheet, 6, 2, 2, 0, 4, 2, (long)copy, 6, 3, "smooth" }).AsBool());
        uint[,] read = LaidBitmaps.Read(copy, 6, 3);
        for (int y = 0; y < 3; y++)
        {
            Assert.Equal(Enumerable.Range(0, 6).Select(x => enlarged[y, x]), Enumerable.Range(0, 6).Select(x => read[x, y]));
        }
    }

    /// <summary>
    /// Copies an icon of 8 by 4 pixels from its sheet of 10 by 4 into a whole Bitmap through the topic.
    /// </summary>
    /// <param name="ui">The context the topic is registered on.</param>
    /// <param name="sheet">The sheet's Ruby object.</param>
    /// <param name="x">The icon's x on the sheet.</param>
    /// <param name="copy">The copy's Ruby object.</param>
    /// <param name="width">The copy's width.</param>
    /// <param name="height">Its height.</param>
    /// <param name="sampling">"sharp" or "smooth".</param>
    /// <returns>Whether it copied.</returns>
    private static bool Copy(UiContext ui, nint sheet, int x, nint copy, int width, int height, string sampling) =>
        ui.Value(PictureScale.CopyTopic, new RubyArray { (long)sheet, 10, 4, x, 0, 8, 4, (long)copy, width, height, sampling }).AsBool();
}
