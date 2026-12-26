//----------------------------------------------------------------
//  PictureScale.cs
//
//  Changelog:
//      Paulinchen  2026-12-26: Weighed each pixel a shrunk smooth pixel covers by how much of it lies under it
//      Paulinchen  2026-12-24: Enlarged a smooth picture in one pass too, blended to the last bit as the game's copies blend
//      Paulinchen  2026-12-21: Shrank a smooth picture in one pass, each pixel the average of the pixels it covers
//                            - Copied a part of a sharp picture scaled in one pass into another, each pixel its nearest
//                            - Shared where a smooth scaled pixel lies between two lines with the screen transitions
//      Paulinchen  2026-11-09: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Linq;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Screen;

namespace MGQParadox.ModFramework.Ui.Pictures;

/// <summary>
/// How a picture fills its room.
/// </summary>
internal enum PictureFit
{
    /// <summary>All of it shows, as large as the room lets it be.</summary>
    Contain,

    /// <summary>It fills the room; what sticks out is cut.</summary>
    Cover,

    /// <summary>It is stretched to the room.</summary>
    Fill,
}

/// <summary>
/// How a picture's pixels scale.
/// </summary>
internal enum PictureSampling
{
    /// <summary>Each pixel takes the nearest pixel of the picture, so pixel art stays crisp.</summary>
    Sharp,

    /// <summary>Each pixel blends the pixels it lies between.</summary>
    Smooth,
}

/// <summary>
/// How one side of a picture is scaled.
/// </summary>
internal enum ScaleWay
{
    /// <summary>The side keeps its length and is copied.</summary>
    Copy,

    /// <summary>Each pixel of the side is taken from the samples.</summary>
    Samples,

    /// <summary>The side is shrunk in one stretch, which the game smooths.</summary>
    Stretch,
}

/// <summary>
/// One pixel of a scaled side: the line of the picture it takes, and the line it blends toward at a
/// weight from 0 (none of it) to 255.
/// </summary>
/// <param name="From">The line it takes.</param>
/// <param name="Toward">The line it blends toward.</param>
/// <param name="Weight">How much of that line it takes, 0 to 255.</param>
internal readonly record struct ScaleSample(int From, int Toward, int Weight);

/// <summary>
/// One line of a picture under a pixel of a shrunk side.
/// </summary>
/// <param name="Line">The line.</param>
/// <param name="Share">How much of it lies under the pixel, in parts of the side's shrunk length.</param>
internal readonly record struct CoveredLine(int Line, int Share);

/// <summary>
/// How one side of a picture is scaled.
/// </summary>
/// <param name="Way">The way.</param>
/// <param name="Samples">Each pixel's sample with <see cref="ScaleWay.Samples"/>, else none.</param>
internal sealed record SideScale(ScaleWay Way, IReadOnlyList<ScaleSample> Samples);

/// <summary>
/// How a picture is scaled into its room.
/// </summary>
/// <param name="Width">Its scaled width.</param>
/// <param name="Height">Its scaled height.</param>
/// <param name="Across">How its width scales, column by column.</param>
/// <param name="Down">How its height scales, row by row.</param>
internal sealed record PictureScalePlan(int Width, int Height, SideScale Across, SideScale Down);

/// <summary>
/// Plans how a picture scales into its room at any factor, keeping its proportions unless it is
/// stretched, with its pixels sharp or smooth; the scripts carry the plan out with the game's
/// copies, or have it carried out here in one pass, see <see cref="CopyTopic"/>.
/// </summary>
internal static unsafe class PictureScale
{
    /// <summary>
    /// Plans a picture's scaling: [width, height, room width, room height, fit ("contain", "cover"
    /// or "fill"), sampling ("sharp" or "smooth")]; answers [width, height, across, down], each side
    /// [way ("copy", "samples" or "stretch"), [[from, toward, weight], ...]], nil without a picture
    /// or a room.
    /// </summary>
    public const string Topic = "ui.picture.scale";

    /// <summary>
    /// Copies a part of a picture scaled into a whole other picture by the plan of
    /// <see cref="Topic"/>: [the picture's object_id * 2, its width, its height, the part's x, y,
    /// width and height, the copy's object_id * 2, its width, its height, sampling]; answers whether
    /// it copied, false for a smooth picture that grows on one side and shrinks on the other, where the
    /// part lies outside the picture or where the pixels were not found.
    /// </summary>
    public const string CopyTopic = "ui.picture.scaled_copy";

    /// <summary>
    /// The weight of a line taken whole.
    /// </summary>
    private const int Whole = 255;

    /// <summary>
    /// Registers the topic on a context.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    public static void Register(BridgeContext context)
    {
        ArgumentNullException.ThrowIfNull(context);
        context.Register(Topic, (_, request) => Answer(request.AsArray()));
        context.Register(CopyTopic, (_, request) => CopyAnswer(request.AsArray()));
    }

    /// <summary>
    /// Copies a part of a picture scaled into a whole other picture: sharp, each pixel taking its
    /// nearest pixel of the part as <see cref="Side"/> plans it; smooth and no larger on either
    /// side, each pixel the average of the pixels it covers (<see cref="Average"/>); smooth and no
    /// smaller on either, each pixel blended as the game's line by line copies do (<see cref="Enlarge"/>).
    /// </summary>
    /// <param name="picture">The picture's Bitmap: its object_id * 2.</param>
    /// <param name="size">The picture's pixels.</param>
    /// <param name="part">The part of it.</param>
    /// <param name="copy">The copy's Bitmap: its object_id * 2.</param>
    /// <param name="copySize">The copy's pixels, the size the part scales to.</param>
    /// <param name="sampling">How the pixels scale.</param>
    /// <returns>Whether it copied; false for a smooth picture that grows on one side and shrinks on
    /// the other, where the part lies outside the picture or where the pixels were not found.</returns>
    public static bool Copy(nuint picture, ScreenSize size, Box part, nuint copy, ScreenSize copySize, PictureSampling sampling)
    {
        bool smooth = sampling == PictureSampling.Smooth;
        bool shrinks = copySize.Width <= part.Width && copySize.Height <= part.Height;
        bool grows = copySize.Width >= part.Width && copySize.Height >= part.Height;
        if ((smooth && !shrinks && !grows) || part.Width <= 0 || part.Height <= 0 || part.X < 0 || part.Y < 0 || part.X + part.Width > size.Width || part.Y + part.Height > size.Height)
        {
            return false;
        }

        uint* from = GamePictures.Pixels(picture, size.Width, size.Height, false);
        uint* to = GamePictures.Pixels(copy, copySize.Width, copySize.Height, true);
        if (from == null || to == null)
        {
            return false;
        }

        if (smooth && shrinks)
        {
            Average(from, size, part, to, copySize);
            return true;
        }

        ScaleSample[] across = Lines(part.Width, copySize.Width, sampling);
        ScaleSample[] down = Lines(part.Height, copySize.Height, sampling);
        if (smooth)
        {
            Enlarge(from, size, part, to, copySize, across, down);
            return true;
        }

        for (int y = 0; y < copySize.Height; y++)
        {
            uint* source = GamePictures.Row(from, size.Width, size.Height, part.Y + down[y].From) + part.X;
            uint* row = GamePictures.Row(to, copySize.Width, copySize.Height, y);
            for (int x = 0; x < copySize.Width; x++)
            {
                row[x] = source[across[x].From];
            }
        }

        return true;
    }

    /// <summary>
    /// Enlarges a part of a picture into a whole other picture, each row blended from two rows of the
    /// part and each of its pixels then from two pixels of that row, as the game's copies of the rows
    /// and then of the columns draw them.
    /// </summary>
    /// <param name="from">The picture's first pixel.</param>
    /// <param name="size">The picture's pixels.</param>
    /// <param name="part">The part of it, no larger than the copy on either side.</param>
    /// <param name="to">The copy's first pixel.</param>
    /// <param name="copySize">The copy's pixels.</param>
    /// <param name="across">Each column's sample.</param>
    /// <param name="down">Each row's sample.</param>
    private static void Enlarge(uint* from, ScreenSize size, Box part, uint* to, ScreenSize copySize, ScaleSample[] across, ScaleSample[] down) =>
        PictureRows.Each(copySize.Height, (first, end) =>
        {
            var line = new uint[part.Width];
            for (int y = first; y < end; y++)
            {
                uint* upper = GamePictures.Row(from, size.Width, size.Height, part.Y + down[y].From) + part.X;
                uint* lower = GamePictures.Row(from, size.Width, size.Height, part.Y + down[y].Toward) + part.X;
                for (int x = 0; x < line.Length; x++)
                {
                    line[x] = Blended(upper[x], lower[x], down[y].Weight);
                }

                uint* row = GamePictures.Row(to, copySize.Width, copySize.Height, y);
                for (int x = 0; x < across.Length; x++)
                {
                    row[x] = Blended(line[across[x].From], line[across[x].Toward], across[x].Weight);
                }
            }
        });

    /// <summary>
    /// Blends a pixel toward another as a sample tells.
    /// </summary>
    /// <param name="from">The pixel it takes.</param>
    /// <param name="toward">The pixel it blends toward.</param>
    /// <param name="weight">How much of that pixel it takes, 0 to 255.</param>
    /// <returns>The blended pixel, the first whole at no weight.</returns>
    private static uint Blended(uint from, uint toward, int weight) => weight == 0 ? from : EngineBlend.Over(from, toward, (uint)weight);

    /// <summary>
    /// Shrinks a part of a picture into a whole other picture, each pixel the average of the pixels
    /// it covers, each by the share of it covered: its colors weighed by their alpha, so a
    /// see-through pixel adds no color.
    /// </summary>
    /// <param name="from">The picture's first pixel.</param>
    /// <param name="size">The picture's pixels.</param>
    /// <param name="part">The part of it, no smaller than the copy on either side.</param>
    /// <param name="to">The copy's first pixel.</param>
    /// <param name="copySize">The copy's pixels.</param>
    private static void Average(uint* from, ScreenSize size, Box part, uint* to, ScreenSize copySize)
    {
        CoveredLine[][] across = CoveredLines(part.Width, copySize.Width);
        CoveredLine[][] down = CoveredLines(part.Height, copySize.Height);
        long whole = (long)part.Width * part.Height;
        for (int y = 0; y < copySize.Height; y++)
        {
            uint* row = GamePictures.Row(to, copySize.Width, copySize.Height, y);
            for (int x = 0; x < copySize.Width; x++)
            {
                long blue = 0, green = 0, red = 0, alpha = 0;
                foreach (CoveredLine line in down[y])
                {
                    uint* source = GamePictures.Row(from, size.Width, size.Height, part.Y + line.Line) + part.X;
                    foreach (CoveredLine column in across[x])
                    {
                        uint pixel = source[column.Line];
                        long weight = (pixel >> 24) * (long)line.Share * column.Share;
                        blue += (pixel & 0xFF) * weight;
                        green += ((pixel >> 8) & 0xFF) * weight;
                        red += ((pixel >> 16) & 0xFF) * weight;
                        alpha += weight;
                    }
                }

                row[x] = alpha == 0 ? 0 : (uint)(blue / alpha) | ((uint)(green / alpha) << 8) | ((uint)(red / alpha) << 16) | ((uint)(alpha / whole) << 24);
            }
        }
    }

    /// <summary>
    /// Tells the lines of the picture each pixel of a shrunk side covers.
    /// </summary>
    /// <param name="from">The side's length in the picture.</param>
    /// <param name="to">Its shrunk length.</param>
    /// <returns>Each pixel's lines, their shares adding up to the side's length in the picture.</returns>
    private static CoveredLine[][] CoveredLines(int from, int to)
    {
        var lines = new CoveredLine[to][];
        for (int at = 0; at < to; at++)
        {
            long start = (long)at * from;
            long end = start + from;
            int first = (int)(start / to);
            int last = (int)((end - 1) / to);
            lines[at] = [.. Enumerable.Range(first, last - first + 1)
                                      .Select(line => new CoveredLine(line, (int)(Math.Min(end, (line + 1L) * to) - Math.Max(start, (long)line * to))))];
        }

        return lines;
    }

    /// <summary>
    /// Plans how a picture scales into a room.
    /// </summary>
    /// <param name="width">The picture's width.</param>
    /// <param name="height">Its height.</param>
    /// <param name="roomWidth">The room's width.</param>
    /// <param name="roomHeight">Its height.</param>
    /// <param name="fit">How it fills the room.</param>
    /// <param name="sampling">How its pixels scale.</param>
    /// <returns>The plan, null without a picture or a room.</returns>
    public static PictureScalePlan? Plan(int width, int height, int roomWidth, int roomHeight, PictureFit fit, PictureSampling sampling)
    {
        if (width <= 0 || height <= 0 || roomWidth <= 0 || roomHeight <= 0)
        {
            return null;
        }

        (int scaledWidth, int scaledHeight) = Fitted(width, height, roomWidth, roomHeight, fit);
        return new PictureScalePlan(scaledWidth, scaledHeight, Side(width, scaledWidth, sampling), Side(height, scaledHeight, sampling));
    }

    /// <summary>
    /// Tells a picture's size in a room: by one factor for both sides with <see cref="PictureFit.Contain"/>
    /// and <see cref="PictureFit.Cover"/>, so its proportions stay, the room's own with
    /// <see cref="PictureFit.Fill"/>.
    /// </summary>
    /// <param name="width">The picture's width.</param>
    /// <param name="height">Its height.</param>
    /// <param name="roomWidth">The room's width.</param>
    /// <param name="roomHeight">Its height.</param>
    /// <param name="fit">How it fills the room.</param>
    /// <returns>The width and height, each at least a pixel.</returns>
    private static (int Width, int Height) Fitted(int width, int height, int roomWidth, int roomHeight, PictureFit fit)
    {
        if (fit == PictureFit.Fill)
        {
            return (roomWidth, roomHeight);
        }

        double across = (double)roomWidth / width;
        double down = (double)roomHeight / height;
        double factor = fit == PictureFit.Cover ? Math.Max(across, down) : Math.Min(across, down);
        return (Math.Max(Round(width * factor), 1), Math.Max(Round(height * factor), 1));
    }

    /// <summary>
    /// Plans one side: a copy at its own length; sharp, each pixel the nearest line; smooth, a
    /// shrink in one stretch and an enlargement blending the two lines each pixel's middle lies
    /// between.
    /// </summary>
    /// <param name="from">The side's length in the picture.</param>
    /// <param name="to">Its scaled length.</param>
    /// <param name="sampling">How its pixels scale.</param>
    /// <returns>The side's plan.</returns>
    private static SideScale Side(int from, int to, PictureSampling sampling)
    {
        if (from == to)
        {
            return new SideScale(ScaleWay.Copy, []);
        }

        if (sampling == PictureSampling.Smooth && to < from)
        {
            return new SideScale(ScaleWay.Stretch, []);
        }

        var samples = new ScaleSample[to];
        for (int at = 0; at < to; at++)
        {
            samples[at] = sampling == PictureSampling.Sharp ? Nearest(at, from, to) : Blended(at, from, to);
        }

        return new SideScale(ScaleWay.Samples, samples);
    }

    /// <summary>
    /// Tells the line a scaled pixel takes whole: the one under its middle.
    /// </summary>
    /// <param name="at">The pixel.</param>
    /// <param name="from">The side's length in the picture.</param>
    /// <param name="to">Its scaled length.</param>
    /// <returns>The sample.</returns>
    private static ScaleSample Nearest(int at, int from, int to)
    {
        int line = (int)Math.Min(((2L * at) + 1) * from / (2L * to), from - 1);
        return new ScaleSample(line, line, 0);
    }

    /// <summary>
    /// Tells the two lines a scaled pixel's middle lies between and how far toward the second.
    /// </summary>
    /// <param name="at">The pixel.</param>
    /// <param name="from">The side's length in the picture.</param>
    /// <param name="to">Its scaled length.</param>
    /// <returns>The first line, the second and how far toward it, from 0 up to but not including 1;
    /// 0 where both are the side's first or last line.</returns>
    public static (int Line, int Toward, double Past) Between(int at, int from, int to)
    {
        double middle = Math.Clamp(((at + 0.5) * from / to) - 0.5, 0, from - 1);
        int line = (int)Math.Floor(middle);
        return (line, Math.Min(line + 1, from - 1), middle - line);
    }

    /// <summary>
    /// Tells the sample of a smooth scaled pixel, blending the two lines it lies between.
    /// </summary>
    /// <param name="at">The pixel.</param>
    /// <param name="from">The side's length in the picture.</param>
    /// <param name="to">Its scaled length.</param>
    /// <returns>The sample.</returns>
    private static ScaleSample Blended(int at, int from, int to)
    {
        (int line, int toward, double past) = Between(at, from, to);
        return new ScaleSample(line, toward, Round(past * Whole));
    }

    /// <summary>
    /// Answers a plan.
    /// </summary>
    /// <param name="request">See <see cref="Topic"/>.</param>
    /// <returns>The answer, nil without a picture or a room.</returns>
    /// <exception cref="BridgeRequestException">The fit or the sampling is unknown.</exception>
    private static RubyValue Answer(RubyArray request)
    {
        PictureScalePlan? plan = Plan(request[0].AsInt(), request[1].AsInt(), request[2].AsInt(), request[3].AsInt(), FitOf(request[4].AsText()),
                                      SamplingOf(request[5].AsText()));
        return plan is null ? RubyNil.Value : new RubyArray { plan.Width, plan.Height, SideOf(plan.Across), SideOf(plan.Down) };
    }

    /// <summary>
    /// Copies a part as <see cref="CopyTopic"/> asks.
    /// </summary>
    /// <param name="request">See <see cref="CopyTopic"/>.</param>
    /// <returns>Whether it copied.</returns>
    /// <exception cref="BridgeRequestException">The sampling is unknown.</exception>
    private static RubyValue CopyAnswer(RubyArray request) =>
        Copy((nuint)(uint)request[0].AsLong(), new ScreenSize(request[1].AsInt(), request[2].AsInt()),
             new Box(request[3].AsInt(), request[4].AsInt(), request[5].AsInt(), request[6].AsInt()),
             (nuint)(uint)request[7].AsLong(), new ScreenSize(request[8].AsInt(), request[9].AsInt()), SamplingOf(request[10].AsText()));

    /// <summary>
    /// Tells the sample of each pixel of a side that is sharp or does not shrink, a side of the same
    /// length taking its own lines.
    /// </summary>
    /// <param name="from">The side's length in the picture.</param>
    /// <param name="to">Its scaled length.</param>
    /// <param name="sampling">How its pixels scale.</param>
    /// <returns>The samples.</returns>
    private static ScaleSample[] Lines(int from, int to, PictureSampling sampling)
    {
        SideScale side = Side(from, to, sampling);
        return side.Way == ScaleWay.Copy ? [.. Enumerable.Range(0, from).Select(line => new ScaleSample(line, line, 0))] : [.. side.Samples];
    }

    /// <summary>
    /// Writes a side's plan as the scripts read it.
    /// </summary>
    /// <param name="side">The side.</param>
    /// <returns>[way, [[from, toward, weight], ...]].</returns>
    private static RubyArray SideOf(SideScale side) =>
        new()
        {
            side.Way.ToString().ToLowerInvariant(),
            new RubyArray(side.Samples.Select(sample => (RubyValue)new RubyArray { sample.From, sample.Toward, sample.Weight })),
        };

    /// <summary>
    /// Reads a fit by its name.
    /// </summary>
    /// <param name="name">"contain", "cover" or "fill".</param>
    /// <returns>The fit.</returns>
    /// <exception cref="BridgeRequestException">No fit is named so.</exception>
    private static PictureFit FitOf(string name) => name switch
    {
        "contain" => PictureFit.Contain,
        "cover" => PictureFit.Cover,
        "fill" => PictureFit.Fill,
        _ => throw new BridgeRequestException($"No fit is named {name}."),
    };

    /// <summary>
    /// Reads a sampling by its name.
    /// </summary>
    /// <param name="name">"sharp" or "smooth".</param>
    /// <returns>The sampling.</returns>
    /// <exception cref="BridgeRequestException">No sampling is named so.</exception>
    private static PictureSampling SamplingOf(string name) => name switch
    {
        "sharp" => PictureSampling.Sharp,
        "smooth" => PictureSampling.Smooth,
        _ => throw new BridgeRequestException($"No sampling is named {name}."),
    };

    /// <summary>
    /// Rounds as Ruby's <c>Float#round</c> does, halves away from zero.
    /// </summary>
    /// <param name="value">The value.</param>
    /// <returns>The whole number.</returns>
    private static int Round(double value) => (int)Math.Round(value, MidpointRounding.AwayFromZero);
}
