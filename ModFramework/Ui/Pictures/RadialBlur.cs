//----------------------------------------------------------------
//  RadialBlur.cs
//
//  Changelog:
//      Paulinchen  2026-12-24: Created
//
//----------------------------------------------------------------

using System;
using System.Threading.Tasks;

namespace MGQParadox.ModFramework.Ui.Pictures;

/// <summary>
/// The engine's Bitmap#radial_blur: each pixel becomes the mean of copies of the picture turned around
/// its middle, their angles spread evenly over the blur's; a turned pixel off the picture is mirrored
/// back onto it.
/// </summary>
/// <remarks>The engine works the same sums on one core with a call for each step, 70 ms for 640x480.</remarks>
internal static unsafe class RadialBlur
{
    /// <summary>The smallest side the engine blurs.</summary>
    private const int LeastSide = 3;

    /// <summary>The largest angle, in degrees.</summary>
    private const int MostAngle = 360;

    /// <summary>The fewest copies.</summary>
    private const int LeastCopies = 2;

    /// <summary>The most copies.</summary>
    private const int MostCopies = 100;

    /// <summary>A full turn in radians, as the engine rounds it.</summary>
    private const double Turn = 6.28318;

    /// <summary>The rows a core works at a time.</summary>
    private const int BandRows = 16;

    /// <summary>The most cores, so the sound and the DLL's own threads keep theirs.</summary>
    private const int MostCores = 4;

    /// <summary>
    /// Blurs a Bitmap in place.
    /// </summary>
    /// <param name="bitmap">The Bitmap's object_id * 2.</param>
    /// <param name="width">The pixels it holds across.</param>
    /// <param name="height">The pixels it holds down.</param>
    /// <param name="angle">How far it turns, in degrees; the engine's limits hold.</param>
    /// <param name="copies">How many copies it blends; the engine's limits hold.</param>
    /// <returns>Whether it blurred; false when its pixels were not found.</returns>
    public static bool Blur(nuint bitmap, int width, int height, int angle, int copies)
    {
        uint* pixels = GamePictures.Pixels(bitmap, width, height, true);
        if (pixels == null)
        {
            return false;
        }

        Blur(pixels, width, height, angle, copies);
        return true;
    }

    /// <summary>
    /// Blurs pixels in place.
    /// </summary>
    /// <param name="pixels">The first pixel, the rows from the bottom up.</param>
    /// <param name="width">The pixels across.</param>
    /// <param name="height">The pixels down.</param>
    /// <param name="angle">How far they turn, in degrees.</param>
    /// <param name="copies">How many copies are blended.</param>
    internal static void Blur(uint* pixels, int width, int height, int angle, int copies)
    {
        if (width < LeastSide || height < LeastSide)
        {
            return;
        }

        copies = Math.Clamp(copies, LeastCopies, MostCopies);
        double whole = Turn * Math.Clamp(angle, 0, MostAngle) / MostAngle;
        double step = whole / (copies - 1);
        double half = (copies - 1) * step / 2;
        var turns = new (double Cos, double Sin)[copies];
        for (int copy = 0; copy < copies; copy++)
        {
            turns[copy] = (Math.Cos((copy * step) - half), Math.Sin((copy * step) - half));
        }

        uint[] picture = new Span<uint>(pixels, checked(width * height)).ToArray();
        int bands = (height + BandRows - 1) / BandRows;
        var cores = new ParallelOptions { MaxDegreeOfParallelism = Math.Clamp(Environment.ProcessorCount, 1, MostCores) };
        Parallel.For(0, bands, cores, band =>
        {
            int end = Math.Min((band + 1) * BandRows, height);
            for (int y = band * BandRows; y < end; y++)
            {
                Row(picture, GamePictures.Row(pixels, width, height, y), width, height, y, turns);
            }
        });
    }

    /// <summary>
    /// Blurs a row.
    /// </summary>
    /// <param name="picture">The picture before the blur, its rows from the bottom up.</param>
    /// <param name="row">The row's first pixel.</param>
    /// <param name="width">The pixels across.</param>
    /// <param name="height">The pixels down.</param>
    /// <param name="y">The row, counted from the top.</param>
    /// <param name="turns">The cosine and sine of each copy's angle.</param>
    private static void Row(uint[] picture, uint* row, int width, int height, int y, (double Cos, double Sin)[] turns)
    {
        double middleX = width / 2, middleY = height / 2;
        double down = y - middleY;
        for (int x = 0; x < width; x++)
        {
            double right = x - middleX;
            uint blue = 0, green = 0, red = 0, alpha = 0;
            foreach ((double cos, double sin) in turns)
            {
                int fromX = Mirrored((int)((right * cos) + middleX - (down * sin) + 0.5), width);
                int fromY = Mirrored((int)((right * sin) + middleY + (down * cos) + 0.5), height);
                uint pixel = picture[((height - 1 - fromY) * width) + fromX];
                blue += pixel & 0xFF;
                green += (pixel >> 8) & 0xFF;
                red += (pixel >> 16) & 0xFF;
                alpha += pixel >> 24;
            }

            uint count = (uint)turns.Length;
            row[x] = (blue / count) | ((green / count) << 8) | ((red / count) << 16) | ((alpha / count) << 24);
        }
    }

    /// <summary>
    /// Mirrors a place off a side back onto it.
    /// </summary>
    /// <param name="at">The place.</param>
    /// <param name="length">The side's pixels.</param>
    /// <returns>The place on the side.</returns>
    private static int Mirrored(int at, int length)
    {
        while ((uint)at >= (uint)length)
        {
            at = at < 0 ? -at : (2 * length) - 1 - at;
        }

        return at;
    }
}
