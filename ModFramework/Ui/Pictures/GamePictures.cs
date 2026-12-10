//----------------------------------------------------------------
//  GamePictures.cs
//
//  Changelog:
//      Paulinchen  2026-12-10: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Runtime;
using MGQParadox.ModFramework.Ui.Theme;

namespace MGQParadox.ModFramework.Ui.Pictures;

/// <summary>
/// One of the game's pixels along a side of a Bitmap that holds more pixels than the game's, as the
/// scripts' get_pixel and set_pixel see it: the line of the Bitmap it is read from and the lines it
/// is written to.
/// </summary>
/// <param name="Read">The line it is read from.</param>
/// <param name="First">The first line it is written to.</param>
/// <param name="Count">The lines it is written to.</param>
internal readonly record struct GamePixel(int Read, int First, int Count);

/// <summary>
/// The pixels of the game's pictures, its Bitmaps, read and written where the engine keeps them, in
/// one pass rather than through a script's call per pixel. The scripts name a Bitmap by its address,
/// the Ruby object's object_id * 2; a DLL of a mod finds the pixels through mf_picture_pixels.
/// </summary>
/// <remarks>
/// Only RGSS3 keeps its pixels where these steps lead, on Windows and under Wine alike; JoiPlay's
/// engine keeps them elsewhere, so there the reader finds none and the scripts take the engine's
/// own pixel calls.
/// </remarks>
internal static unsafe class GamePictures
{
    /// <summary>
    /// The bytes within the Ruby object of a Bitmap that hold its data.
    /// </summary>
    internal const int DataAt = 16;

    /// <summary>
    /// The bytes within a Bitmap's data that hold its picture.
    /// </summary>
    internal const int PictureAt = 8;

    /// <summary>
    /// The bytes within a Bitmap's picture that hold its pixels.
    /// </summary>
    internal const int PixelsAt = 16;

    /// <summary>
    /// Finds a Bitmap's pixels, every step checked before it is read.
    /// </summary>
    /// <param name="bitmap">The Bitmap's Ruby object: its object_id * 2.</param>
    /// <param name="width">The pixels it holds across, which may be more than the game's.</param>
    /// <param name="height">The pixels it holds down.</param>
    /// <param name="written">Whether the pixels are written to.</param>
    /// <returns>Its first pixel, blue, green, red and alpha from the lowest byte up, the rows running
    /// from the bottom up; null on JoiPlay, for no size, a disposed Bitmap or memory that may not be
    /// touched that way.</returns>
    public static uint* Pixels(nuint bitmap, int width, int height, bool written)
    {
        if (Platforms.Current == GamePlatform.JoiPlay || bitmap == 0 || width <= 0 || height <= 0)
        {
            return null;
        }

        byte* data = Step((byte*)bitmap, DataAt);
        byte* picture = Step(data, PictureAt);
        byte* pixels = Step(picture, PixelsAt);
        return pixels != null && MemoryUsage.Accessible((nuint)pixels, (long)width * height * sizeof(uint), written) ? (uint*)pixels : null;
    }

    /// <summary>
    /// Tells the first pixel of a row of the pixels <see cref="Pixels"/> finds.
    /// </summary>
    /// <param name="pixels">The Bitmap's first pixel.</param>
    /// <param name="width">The pixels it holds across.</param>
    /// <param name="height">The pixels it holds down.</param>
    /// <param name="y">The row, counted from the top.</param>
    /// <returns>The row's first pixel.</returns>
    public static uint* Row(uint* pixels, int width, int height, int y) => pixels + (long)(height - 1 - y) * width;

    /// <summary>
    /// Greys a Bitmap in place. With the game's pixels along each side given, each of them is read
    /// and written as the scripts' get_pixel and set_pixel do, row by row from the top, the lines
    /// written cut at the Bitmap's edge as fill_rect cuts them; else every pixel of the Bitmap greys
    /// on its own.
    /// </summary>
    /// <param name="bitmap">The Bitmap's object_id * 2.</param>
    /// <param name="width">The pixels it holds across.</param>
    /// <param name="height">The pixels it holds down.</param>
    /// <param name="greyed">The look it greys to.</param>
    /// <param name="across">The game's pixels across, null for the Bitmap's own.</param>
    /// <param name="down">The game's pixels down, null for the Bitmap's own.</param>
    /// <returns>Whether it greyed; false when its pixels were not found.</returns>
    /// <exception cref="BridgeRequestException">A game's pixel lies outside the Bitmap.</exception>
    public static bool Grey(nuint bitmap, int width, int height, Greyed greyed, IReadOnlyList<GamePixel>? across, IReadOnlyList<GamePixel>? down)
    {
        Check(across, width);
        Check(down, height);
        uint* pixels = Pixels(bitmap, width, height, true);
        if (pixels == null)
        {
            return false;
        }

        if (across is null || down is null)
        {
            greyed.Pixels(new Span<uint>(pixels, checked(width * height)));
            return true;
        }

        foreach (GamePixel row in down)
        {
            uint* read = Row(pixels, width, height, row.Read);
            foreach (GamePixel column in across)
            {
                uint pixel = read[column.Read];
                if (pixel >> 24 == 0)
                {
                    continue;
                }

                uint grey = greyed.Pixel(pixel);
                int right = Math.Min(column.First + column.Count, width);
                int bottom = Math.Min(row.First + row.Count, height);
                for (int y = row.First; y < bottom && right > column.First; y++)
                {
                    new Span<uint>(Row(pixels, width, height, y) + column.First, right - column.First).Fill(grey);
                }
            }
        }

        return true;
    }

    /// <summary>
    /// Finds a Bitmap's pixels for a DLL of a mod (mf_picture_pixels, 'llll'), as
    /// <see cref="Pixels"/> does.
    /// </summary>
    /// <param name="bitmap">The Bitmap's object_id * 2.</param>
    /// <param name="width">The pixels it holds across.</param>
    /// <param name="height">The pixels it holds down.</param>
    /// <param name="written">1 when the pixels are written to, else 0.</param>
    /// <returns>The first pixel's address, 0 when they were not found.</returns>
    [UnmanagedCallersOnly(EntryPoint = "mf_picture_pixels", CallConvs = [typeof(CallConvStdcall)])]
    public static nint PixelsExport(int bitmap, int width, int height, int written)
    {
        try
        {
            return (nint)Pixels((uint)bitmap, width, height, written != 0);
        }
        catch (Exception e)
        {
            ExportFaults.Note("mf_picture_pixels", e);
            return 0;
        }
    }

    /// <summary>
    /// Checks that each of the game's pixels along a side is read inside the Bitmap; the lines it is
    /// written to may reach past the edge, as a Bitmap drawn smaller than the game's pixels has them.
    /// </summary>
    /// <param name="side">The game's pixels, null for none.</param>
    /// <param name="length">The Bitmap's pixels along the side.</param>
    /// <exception cref="BridgeRequestException">One lies outside.</exception>
    private static void Check(IReadOnlyList<GamePixel>? side, int length)
    {
        if (side is null)
        {
            return;
        }

        foreach (GamePixel pixel in side)
        {
            if (pixel.Read < 0 || pixel.Read >= length || pixel.First < 0 || pixel.Count < 0)
            {
                throw new BridgeRequestException($"The pixel {pixel} lies outside the Bitmap's {length} pixels.");
            }
        }
    }

    /// <summary>
    /// Reads the address one step of a Bitmap's way holds, checked before it is read.
    /// </summary>
    /// <remarks>A disposed Bitmap has an empty step.</remarks>
    /// <param name="at">The step's object, null for an empty step.</param>
    /// <param name="offset">The byte within it that holds the address.</param>
    /// <returns>The address it holds, null when the step is empty or may not be read.</returns>
    private static byte* Step(byte* at, int offset) =>
        at == null || !MemoryUsage.Accessible((nuint)(at + offset), sizeof(nint), false) ? null : *(byte**)(at + offset);
}
