//----------------------------------------------------------------
//  LaidBitmaps.cs
//
//  Changelog:
//      Paulinchen  2026-12-21: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using MGQParadox.ModFramework.Ui.Pictures;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Bitmaps laid out in memory as RGSS3 keeps them, for the code that reads and writes the game's
/// pixels in one pass: the Ruby object, data and picture each hold the address of the next, and the
/// pixels run from the bottom row up. Frees them all when disposed.
/// </summary>
internal sealed unsafe class LaidBitmaps : IDisposable
{
    /// <summary>The memory each Bitmap took.</summary>
    private readonly List<nint> _memory = [];

    /// <summary>
    /// Lays a Bitmap out.
    /// </summary>
    /// <param name="width">Its width.</param>
    /// <param name="height">Its height.</param>
    /// <param name="pixel">Its pixel at x and y, counted from the top.</param>
    /// <returns>The Ruby object's address, as the scripts send object_id * 2.</returns>
    public nint Lay(int width, int height, Func<int, int, uint> pixel)
    {
        nint[] steps = [(nint)NativeMemory.AllocZeroed(32), (nint)NativeMemory.AllocZeroed(32), (nint)NativeMemory.AllocZeroed(32)];
        uint* pixels = (uint*)NativeMemory.Alloc((nuint)(width * height * sizeof(uint)));
        _memory.AddRange(steps);
        _memory.Add((nint)pixels);
        *(nint*)(steps[0] + GamePictures.DataAt) = steps[1];
        *(nint*)(steps[1] + GamePictures.PictureAt) = steps[2];
        *(nint*)(steps[2] + GamePictures.PixelsAt) = (nint)pixels;
        for (int y = 0; y < height; y++)
        {
            for (int x = 0; x < width; x++)
            {
                GamePictures.Row(pixels, width, height, y)[x] = pixel(x, y);
            }
        }

        return steps[0];
    }

    /// <summary>
    /// Reads a Bitmap's pixels by x and y, counted from the top.
    /// </summary>
    /// <param name="bitmap">The Bitmap's Ruby object.</param>
    /// <param name="width">Its width.</param>
    /// <param name="height">Its height.</param>
    /// <returns>The pixels.</returns>
    public static uint[,] Read(nint bitmap, int width, int height)
    {
        uint* pixels = GamePictures.Pixels((nuint)bitmap, width, height, false);
        var read = new uint[width, height];
        for (int y = 0; y < height; y++)
        {
            for (int x = 0; x < width; x++)
            {
                read[x, y] = GamePictures.Row(pixels, width, height, y)[x];
            }
        }

        return read;
    }

    /// <summary>
    /// Frees the Bitmaps.
    /// </summary>
    public void Dispose()
    {
        foreach (nint block in _memory)
        {
            NativeMemory.Free((void*)block);
        }

        _memory.Clear();
    }
}
