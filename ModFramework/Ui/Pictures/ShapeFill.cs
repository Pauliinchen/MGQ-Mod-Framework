//----------------------------------------------------------------
//  ShapeFill.cs
//
//  Changelog:
//      Paulinchen  2026-12-22: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Screen;

namespace MGQParadox.ModFramework.Ui.Pictures;

/// <summary>
/// One corner of a shape's outline, in the real pixels of the Bitmap it is filled on.
/// </summary>
/// <param name="X">Its x.</param>
/// <param name="Y">Its y.</param>
internal readonly record struct ShapeCorner(double X, double Y);

/// <summary>
/// One color of a layer at an x, which runs evenly into the next one's, as an animated color's bands.
/// </summary>
/// <param name="X">Its x, in the real pixels of the Bitmap the layer is filled on.</param>
/// <param name="Color">The color: blue, green, red and alpha from the lowest byte up.</param>
internal readonly record struct ShapeStop(double X, uint Color);

/// <summary>
/// One layer of a shape: its outlines filled in a color, or in colors that change along x, or a
/// hole that keeps what the picture holds.
/// </summary>
/// <param name="Stops">The colors by x, from the left; one for a plain color; null for a hole.</param>
/// <param name="Outlines">The outlines, each its corners in order.</param>
internal sealed record ShapeLayer(IReadOnlyList<ShapeStop>? Stops, IReadOnlyList<IReadOnlyList<ShapeCorner>> Outlines)
{
    /// <summary>
    /// Makes a layer filled in one color.
    /// </summary>
    /// <param name="color">The color: blue, green, red and alpha from the lowest byte up.</param>
    /// <param name="outlines">The outlines, each its corners in order.</param>
    public ShapeLayer(uint color, IReadOnlyList<IReadOnlyList<ShapeCorner>> outlines)
        : this([new ShapeStop(0, color)], outlines)
    {
    }

    /// <summary>
    /// Tells the layer's color at an x: mixed evenly between the stops around it, the first's left of
    /// them all and the last's right of them.
    /// </summary>
    /// <param name="x">The x.</param>
    /// <returns>The color; 0 for a hole.</returns>
    public uint ColorAt(double x)
    {
        if (Stops is not { Count: > 0 } stops)
        {
            return 0;
        }

        int after = 0;
        while (after < stops.Count && stops[after].X <= x)
        {
            after++;
        }

        if (after == 0 || after == stops.Count)
        {
            return stops[after == 0 ? 0 : stops.Count - 1].Color;
        }

        ShapeStop from = stops[after - 1];
        ShapeStop to = stops[after];
        double share = (x - from.X) / (to.X - from.X);
        uint mixed = 0;
        for (int channel = 0; channel < 4; channel++)
        {
            double near = (from.Color >> (channel * 8)) & 0xFF;
            double far = (to.Color >> (channel * 8)) & 0xFF;
            mixed |= (uint)Math.Round(near + ((far - near) * share)) << (channel * 8);
        }

        return mixed;
    }
}

/// <summary>
/// Fills shapes on the game's pictures with soft edges: each pixel takes the shape's color by the
/// share of its area the shape covers, the one coverage rule every rounded or slanted edge of the
/// framework's drawing takes at the screen's real pixels, in a plain color or an animated one.
/// </summary>
/// <remarks>
/// The coverage is the signed area each edge leaves to its right, summed along each row, as font
/// renderers do it. A framed shape is one call of layers lying each inside the one before, since
/// layers filled one after another blend each edge pixel twice and let the picture show through
/// where two of them meet; shapes side by side, such as the lit and the shaded half of a bevelled
/// frame, are stacks of such layers in the same call.
/// </remarks>
internal static unsafe class ShapeFill
{
    /// <summary>
    /// Fills shapes on a picture: [the picture's object_id * 2, its own width, its own height, the
    /// parts of a pixel the corners count in, [[[[red, green, blue, alpha], or [[x, red, green, blue,
    /// alpha], ...] colors by x from the left, or nil for a hole, [[x, y, x, y, ...], ...] the corners
    /// of each outline; every x and y in those parts of its real pixels], ...]
    /// each stack's layers from the outside in, ...] stacks that do not overlap]; answers whether it
    /// filled, false where the pixels were not found.
    /// </summary>
    public const string Topic = "ui.shape.fill";

    /// <summary>
    /// The most pixels a shape's box may hold, which no part of the screen comes near.
    /// </summary>
    private const long MostPixels = 4096L * 4096L;

    /// <summary>
    /// The largest channel value.
    /// </summary>
    private const double Full = 255.0;

    /// <summary>
    /// Registers the topic on a context.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    public static void Register(BridgeContext context)
    {
        ArgumentNullException.ThrowIfNull(context);
        context.Register(Topic, (_, request) => Answer(request.AsArray()));
    }

    /// <summary>
    /// Fills stacks of layers on a picture's own pixels, each layer inside the one before in its
    /// stack and the stacks side by side: each pixel takes each layer's color by the share of it that
    /// layer covers and the next one leaves free, and keeps what it holds by the share the outermost
    /// layers leave free and the holes take, so a pixel one layer covers whole takes its color as
    /// Bitmap#fill_rect sets it.
    /// </summary>
    /// <param name="picture">The picture's Bitmap: its object_id * 2.</param>
    /// <param name="size">Its own pixels.</param>
    /// <param name="stacks">The stacks, each its layers from the outside in.</param>
    /// <returns>Whether it filled; false where the pixels were not found.</returns>
    public static bool Fill(nuint picture, ScreenSize size, IReadOnlyList<IReadOnlyList<ShapeLayer>> stacks)
    {
        var layers = new List<ShapeLayer>();
        var outermost = new List<int>();
        foreach (IReadOnlyList<ShapeLayer> stack in stacks)
        {
            outermost.Add(layers.Count);
            layers.AddRange(stack);
        }

        Box? reach = Reach(layers, size);
        if (reach is not Box box)
        {
            return GamePictures.Pixels(picture, size.Width, size.Height, false) != null;
        }

        uint* pixels = GamePictures.Pixels(picture, size.Width, size.Height, true);
        if (pixels == null)
        {
            return false;
        }

        float[][] covered = new float[layers.Count][];
        for (int index = 0; index < layers.Count; index++)
        {
            covered[index] = Coverage(layers[index].Outlines, box);
        }

        var nested = new bool[layers.Count];
        for (int index = 1; index < layers.Count; index++)
        {
            nested[index - 1] = !outermost.Contains(index);
        }

        uint[]?[] colors = new uint[]?[layers.Count];
        for (int index = 0; index < layers.Count; index++)
        {
            colors[index] = layers[index].Stops == null ? null : ColumnColors(layers[index], box);
        }

        double[] shares = new double[layers.Count];
        for (int y = 0; y < box.Height; y++)
        {
            int row = box.Y + y;
            if (row >= size.Height)
            {
                break;
            }

            uint* line = GamePictures.Row(pixels, size.Width, size.Height, row);
            for (int x = 0; x < box.Width; x++)
            {
                int column = box.X + x;
                int at = (y * box.Width) + x;
                if (column >= 0 && column < size.Width && outermost.Exists(first => covered[first][at] > 0))
                {
                    line[column] = Compose(line[column], colors, nested, covered, at, x, shares);
                }
            }
        }

        return true;
    }

    /// <summary>
    /// Tells the share of each pixel of a box that the outlines cover, row by row from its top.
    /// </summary>
    /// <param name="outlines">The outlines, each its corners in order.</param>
    /// <param name="box">The box, in the picture's pixels.</param>
    /// <returns>Each pixel's share, 0 to 1.</returns>
    public static float[] Coverage(IReadOnlyList<IReadOnlyList<ShapeCorner>> outlines, Box box)
    {
        int across = box.Width + 1;
        double[] steps = new double[across * box.Height];
        foreach (IReadOnlyList<ShapeCorner> outline in outlines)
        {
            for (int index = 0; index < outline.Count; index++)
            {
                ShapeCorner from = outline[index];
                ShapeCorner to = outline[(index + 1) % outline.Count];
                Edge(steps, across, box.Height, from.X - box.X, from.Y - box.Y, to.X - box.X, to.Y - box.Y);
            }
        }

        float[] covered = new float[box.Width * box.Height];
        for (int y = 0; y < box.Height; y++)
        {
            double sum = 0;
            for (int x = 0; x < box.Width; x++)
            {
                sum += steps[(y * across) + x];
                covered[(y * box.Width) + x] = (float)Math.Min(Math.Abs(sum), 1.0);
            }
        }

        return covered;
    }

    /// <summary>
    /// Adds one edge of an outline to the steps of coverage along each row it crosses: the area it
    /// leaves to its right in the pixels it passes, and its whole height from the next pixel on.
    /// </summary>
    /// <param name="steps">The steps, each row a pixel longer than the box.</param>
    /// <param name="across">A row's length in the steps.</param>
    /// <param name="height">The rows.</param>
    /// <param name="x0">The edge's start x, inside the box's left and right.</param>
    /// <param name="y0">Its start y.</param>
    /// <param name="x1">Its end x.</param>
    /// <param name="y1">Its end y.</param>
    private static void Edge(double[] steps, int across, int height, double x0, double y0, double x1, double y1)
    {
        if (y0 == y1)
        {
            return;
        }

        double way = y0 < y1 ? 1 : -1;
        if (y0 > y1)
        {
            (x0, y0, x1, y1) = (x1, y1, x0, y0);
        }

        double slope = (x1 - x0) / (y1 - y0);
        int first = Math.Max((int)Math.Floor(y0), 0);
        int last = Math.Min((int)Math.Ceiling(y1), height);
        for (int row = first; row < last; row++)
        {
            double top = Math.Max(row, y0);
            double bottom = Math.Min(row + 1, y1);
            double rise = (bottom - top) * way;
            double left = x0 + ((top - y0) * slope);
            double right = x0 + ((bottom - y0) * slope);
            Row(steps, row * across, across, Math.Min(left, right), Math.Max(left, right), rise);
        }
    }

    /// <summary>
    /// Adds the part of an edge inside one row to the row's steps: each pixel it passes gains the
    /// share of its area right of the edge, and the pixel after them the rest of the edge's height.
    /// </summary>
    /// <param name="steps">The steps.</param>
    /// <param name="start">Where the row starts in the steps.</param>
    /// <param name="across">The row's length in the steps.</param>
    /// <param name="from">The edge's least x in the row.</param>
    /// <param name="to">Its greatest x.</param>
    /// <param name="rise">The row's height it spans, negative for an edge going up.</param>
    private static void Row(double[] steps, int start, int across, double from, double to, double rise)
    {
        int last = across - 1;
        int firstPixel = Math.Clamp((int)Math.Floor(from), 0, last);
        int lastPixel = Math.Clamp((int)Math.Floor(to), 0, last);
        double before = 0;
        for (int pixel = firstPixel; pixel <= lastPixel; pixel++)
        {
            double right = RightOf(from, to, pixel);
            steps[start + pixel] += rise * (right - before);
            before = right;
        }

        if (lastPixel < last)
        {
            steps[start + lastPixel + 1] += rise * (1 - before);
        }
    }

    /// <summary>
    /// Tells the share of a pixel's width right of an edge that runs evenly from one x to another
    /// across the row, averaged over the row.
    /// </summary>
    /// <param name="from">The edge's least x.</param>
    /// <param name="to">Its greatest x.</param>
    /// <param name="pixel">The pixel's left.</param>
    /// <returns>The share, 0 to 1.</returns>
    private static double RightOf(double from, double to, int pixel)
    {
        double width = to - from;
        if (width < 1e-9)
        {
            return Math.Clamp(pixel + 1 - from, 0, 1);
        }

        double whole = Math.Max(Math.Min(to, pixel) - from, 0);
        double a = Math.Max(from, pixel);
        double b = Math.Min(to, pixel + 1);
        double part = b > a ? ((pixel + 1) * (b - a)) - (((b * b) - (a * a)) / 2) : 0;
        return (whole + part) / width;
    }

    /// <summary>
    /// Tells the box of a picture's pixels the layers reach, nil where they reach none of them.
    /// </summary>
    /// <param name="layers">The layers.</param>
    /// <param name="size">The picture's pixels.</param>
    /// <returns>The box, the whole width of the outlines and the rows of them inside the picture.</returns>
    /// <exception cref="BridgeRequestException">The box holds more than <see cref="MostPixels"/>.</exception>
    private static Box? Reach(IReadOnlyList<ShapeLayer> layers, ScreenSize size)
    {
        double left = double.MaxValue, top = double.MaxValue, right = double.MinValue, bottom = double.MinValue;
        foreach (ShapeLayer layer in layers)
        {
            foreach (IReadOnlyList<ShapeCorner> outline in layer.Outlines)
            {
                foreach (ShapeCorner corner in outline)
                {
                    left = Math.Min(left, corner.X);
                    top = Math.Min(top, corner.Y);
                    right = Math.Max(right, corner.X);
                    bottom = Math.Max(bottom, corner.Y);
                }
            }
        }

        int x = (int)Math.Floor(left);
        int y = Math.Max((int)Math.Floor(top), 0);
        int width = (int)Math.Ceiling(right) - x;
        int height = Math.Min((int)Math.Ceiling(bottom), size.Height) - y;
        if (left > right || width <= 0 || height <= 0 || x >= size.Width || x + width <= 0)
        {
            return null;
        }

        return (long)width * height > MostPixels
            ? throw new BridgeRequestException($"A shape of {width}x{height} pixels is larger than any part of the screen.")
            : new Box(x, y, width, height);
    }

    /// <summary>
    /// Tells a layer's color in each column of a box, at the column's middle.
    /// </summary>
    /// <param name="layer">The layer, not a hole.</param>
    /// <param name="box">The box.</param>
    /// <returns>The colors from the box's left.</returns>
    private static uint[] ColumnColors(ShapeLayer layer, Box box)
    {
        uint[] colors = new uint[box.Width];
        for (int x = 0; x < box.Width; x++)
        {
            colors[x] = layer.ColorAt(box.X + x + 0.5);
        }

        return colors;
    }

    /// <summary>
    /// Mixes a pixel with the colors of the layers by their shares of it, each color weighed by its
    /// alpha, so a see-through pixel adds no color.
    /// </summary>
    /// <param name="pixel">The pixel.</param>
    /// <param name="colors">Each layer's color in each column of the box, the stacks' layers one
    /// after another, each stack from the outside in; null for a hole.</param>
    /// <param name="nested">Whether the layer after each lies inside it, in the same stack.</param>
    /// <param name="covered">Each layer's share of each pixel of the box.</param>
    /// <param name="at">The pixel's place in the box.</param>
    /// <param name="x">The pixel's column in the box.</param>
    /// <param name="shares">Room for each layer's share of the pixel.</param>
    /// <returns>The mixed pixel.</returns>
    private static uint Compose(uint pixel, uint[]?[] colors, bool[] nested, float[][] covered, int at, int x, double[] shares)
    {
        double kept = 1 - covered[0][at];
        for (int index = 0; index < colors.Length; index++)
        {
            if (index > 0 && !nested[index - 1])
            {
                kept -= covered[index][at];
            }

            double next = nested[index] ? covered[index + 1][at] : 0;
            shares[index] = Math.Max(covered[index][at] - next, 0);
            if (colors[index] is not uint[] row)
            {
                kept += shares[index];
            }
            else if (shares[index] >= 1)
            {
                return row[x];
            }
        }

        double alpha = (pixel >> 24) / Full * Math.Max(kept, 0);
        double[] channels = new double[3];
        Add(channels, pixel, alpha);
        for (int index = 0; index < colors.Length; index++)
        {
            if (colors[index] is uint[] row && shares[index] > 0)
            {
                uint color = row[x];
                double weight = (color >> 24) / Full * shares[index];
                alpha += weight;
                Add(channels, color, weight);
            }
        }

        if (alpha <= 0)
        {
            return 0;
        }

        uint result = (uint)Math.Round(Math.Min(alpha, 1) * Full) << 24;
        for (int channel = 0; channel < 3; channel++)
        {
            result |= (uint)Math.Clamp(Math.Round(channels[channel] / alpha), 0, Full) << (channel * 8);
        }

        return result;
    }

    /// <summary>
    /// Adds a pixel's blue, green and red, weighed, to sums.
    /// </summary>
    /// <param name="channels">The sums of blue, green and red.</param>
    /// <param name="pixel">The pixel.</param>
    /// <param name="weight">Its weight.</param>
    private static void Add(double[] channels, uint pixel, double weight)
    {
        for (int channel = 0; channel < 3; channel++)
        {
            channels[channel] += ((pixel >> (channel * 8)) & 0xFF) * weight;
        }
    }

    /// <summary>
    /// Fills a shape as <see cref="Topic"/> asks.
    /// </summary>
    /// <param name="request">See <see cref="Topic"/>.</param>
    /// <returns>Whether it filled.</returns>
    /// <exception cref="BridgeRequestException">The parts of a pixel are not positive, a stack has no layer, or an outline has an odd count.</exception>
    private static RubyValue Answer(RubyArray request)
    {
        int parts = request[3].AsInt();
        if (parts <= 0)
        {
            throw new BridgeRequestException($"A pixel cannot be counted in {parts} parts.");
        }

        var stacks = new List<IReadOnlyList<ShapeLayer>>();
        foreach (RubyValue givenStack in request[4].AsArray())
        {
            var layers = new List<ShapeLayer>();
            foreach (RubyValue given in givenStack.AsArray())
            {
                RubyArray layer = given.AsArray();
                layers.Add(new ShapeLayer(layer[0].IsNil ? null : StopsOf(layer[0].AsArray(), parts), OutlinesOf(layer[1].AsArray(), parts)));
            }

            stacks.Add(layers.Count == 0 ? throw new BridgeRequestException("A stack of shapes needs a layer.") : layers);
        }

        return stacks.Count == 0
            ? throw new BridgeRequestException("Shapes need a stack.")
            : Fill((nuint)(uint)request[0].AsLong(), new ScreenSize(request[1].AsInt(), request[2].AsInt()), stacks);
    }

    /// <summary>
    /// Reads a layer's look the scripts send: one color, or colors by x.
    /// </summary>
    /// <param name="look">Red, green, blue and alpha; or each stop as x, red, green, blue and alpha.</param>
    /// <param name="parts">The parts of a pixel the stops' x count in.</param>
    /// <returns>The stops, from the left.</returns>
    private static List<ShapeStop> StopsOf(RubyArray look, int parts)
    {
        if (look.Count == 0 || look[0] is not RubyArray)
        {
            return [new ShapeStop(0, ColorOf(look, 0))];
        }

        var stops = new List<ShapeStop>();
        foreach (RubyValue each in look)
        {
            RubyArray stop = each.AsArray();
            stops.Add(new ShapeStop(stop[0].AsInt() / (double)parts, ColorOf(stop, 1)));
        }

        return stops;
    }

    /// <summary>
    /// Reads a color the scripts send.
    /// </summary>
    /// <param name="color">Red, green, blue and alpha, from a place on.</param>
    /// <param name="from">Where red lies.</param>
    /// <returns>The color: blue, green, red and alpha from the lowest byte up.</returns>
    private static uint ColorOf(RubyArray color, int from) =>
        ((uint)Math.Clamp(color[from + 3].AsInt(), 0, 255) << 24) | ((uint)Math.Clamp(color[from].AsInt(), 0, 255) << 16) |
        ((uint)Math.Clamp(color[from + 1].AsInt(), 0, 255) << 8) | (uint)Math.Clamp(color[from + 2].AsInt(), 0, 255);

    /// <summary>
    /// Reads the outlines the scripts send.
    /// </summary>
    /// <param name="given">Each outline's corners as x and y, one after another.</param>
    /// <param name="parts">The parts of a pixel they count in.</param>
    /// <returns>The outlines.</returns>
    /// <exception cref="BridgeRequestException">An outline has an odd count.</exception>
    private static List<IReadOnlyList<ShapeCorner>> OutlinesOf(RubyArray given, int parts)
    {
        var outlines = new List<IReadOnlyList<ShapeCorner>>();
        foreach (RubyValue each in given)
        {
            RubyArray numbers = each.AsArray();
            if (numbers.Count % 2 != 0)
            {
                throw new BridgeRequestException("An outline needs an x and a y for each corner.");
            }

            var corners = new ShapeCorner[numbers.Count / 2];
            for (int index = 0; index < corners.Length; index++)
            {
                corners[index] = new ShapeCorner(numbers[2 * index].AsInt() / (double)parts, numbers[(2 * index) + 1].AsInt() / (double)parts);
            }

            outlines.Add(corners);
        }

        return outlines;
    }
}
