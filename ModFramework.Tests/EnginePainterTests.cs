//----------------------------------------------------------------
//  EnginePainterTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-25: Created
//
//----------------------------------------------------------------

using System;
using System.Linq;
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;
using MGQParadox.ModFramework.Screen;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers the pictures the framework draws in the engine's place, called as the engine calls them:
/// a routine written into a buffer, then run with what the engine worked out.
/// </summary>
public sealed unsafe partial class EnginePainterTests
{
    /// <summary>The flags of a sprite drawn onto the screen.</summary>
    private const uint OntoScreen = 0x80000810;

    /// <summary>The pixels drawn onto: whole ones, a clear one and a soft one.</summary>
    private static readonly uint[] Below = [0xFF204060, 0xFFE0C0A0, 0x00000000, 0x60102030, 0xFF808080, 0xFF010203];

    /// <summary>The pixels drawn: whole ones, soft ones and a clear one.</summary>
    private static readonly uint[] Above = [0xFF112233, 0x80FF0000, 0x40336699, 0xC0A0B0C0, 0x00FFFFFF, 0xFF7F6E5D];

    /// <summary>
    /// Asserts that six pixels come out as the engine's own routines drew them, recorded from
    /// RGSS301.dll 3.0.1.1: onto a picture, onto the screen, added and taken away, whole and at an
    /// opacity of 200.
    /// </summary>
    [Fact]
    public void Pictures_DrawToTheLastBitAsTheEngineDrawsThem()
    {
        Assert.Equal([0xFF112233, 0xFFEF5F4F, 0x40336699, 0xD78F9FAF, 0xFF808080, 0xFF7F6E5D], Row(0x80000830, 255));
        Assert.Equal([0xFF14283C, 0xFFEC7460, 0x32336699, 0xBE8292A2, 0xFF808080, 0xFF635649], Row(0x80000830, 200));
        Assert.Equal([0xFF112233, 0xFFEF5F4F, 0x000C1926, 0x607C8C9C, 0xFF808080, 0xFF7F6E5D], Row(OntoScreen, 255));
        Assert.Equal([0xFF14283C, 0xFFEC7460, 0x000A141E, 0x60657585, 0xFF808080, 0xFF635649], Row(OntoScreen, 200));
        Assert.Equal([0xFF2D5A88, 0xFFFFC0A0, 0x000A141E, 0x606F88A2, 0xFF808080, 0xFF64584C], Row(OntoScreen | 1, 200));
        Assert.Equal([0xFF132638, 0xFF7CC0A0, 0x00000000, 0x60000000, 0xFF808080, 0xFF000000], Row(OntoScreen | 2, 200));
    }

    /// <summary>
    /// Asserts that a picture of rows of 6 pixels enlarged by a half takes the columns and rows the
    /// engine takes, recorded from it, and that one drawn onto itself two pixels to the right repeats
    /// its first two pixels, as the engine's pixel by pixel drawing does.
    /// </summary>
    [Fact]
    public void Pictures_StretchAndRepeatAsTheEngineDrawsThem()
    {
        uint[] picture = [.. Enumerable.Range(0, 64).Select(at => 0xFF000000 + (uint)at)];
        uint[] screen = new uint[27];
        var stretch = new EnginePainter.Stretch { ColumnParts = 0xAAAAAAAA, RowParts = 0xAAAAAAAA };
        Draw(EnginePainter.StretchedWriter, OntoScreen, picture, 0, screen, 0, 9, 3, 255, 6 * sizeof(uint), &stretch);
        Assert.Equal([0, 0, 1, 1, 2, 3, 3, 4, 5, 0, 0, 1, 1, 2, 3, 3, 4, 5, 6, 6, 7, 7, 8, 9, 9, 10, 11], screen);

        Draw(EnginePainter.PlainWriter, OntoScreen, picture, 0, picture, 2, 8, 1, 255, 0, null);
        Assert.Equal([0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 10], picture.Take(11).Select(pixel => pixel & 0xFF));
    }

    /// <summary>
    /// Draws the six pixels over the six others.
    /// </summary>
    /// <param name="flags">The drawing's flags.</param>
    /// <param name="opacity">The opacity.</param>
    /// <returns>What came out.</returns>
    private static uint[] Row(uint flags, uint opacity)
    {
        uint[] drawn = [.. Below];
        Draw(EnginePainter.PlainWriter, flags, Above, 0, drawn, 0, Above.Length, 1, opacity, 0, null);
        return drawn;
    }

    /// <summary>
    /// Has a writer write a routine and runs it.
    /// </summary>
    /// <param name="writer">The writer.</param>
    /// <param name="flags">The drawing's flags.</param>
    /// <param name="from">The picture.</param>
    /// <param name="first">Its first pixel drawn.</param>
    /// <param name="to">The pixels drawn onto, a row right after the other.</param>
    /// <param name="at">The first one of them.</param>
    /// <param name="width">The pixels across.</param>
    /// <param name="height">The pixels down.</param>
    /// <param name="opacity">The opacity.</param>
    /// <param name="pitch">The bytes from a row of the picture to the next.</param>
    /// <param name="stretch">The stretch, for a stretched one.</param>
    private static void Draw(nint writer, uint flags, uint[] from, int first, uint[] to, int at, int width, int height, uint opacity, int pitch, EnginePainter.Stretch* stretch)
    {
        const uint CommitAndReserve = 0x3000;
        const uint Runs = 0x40;
        const uint Release = 0x8000;
        nint routine = VirtualAlloc(0, 0x800, CommitAndReserve, Runs);
        try
        {
            ((delegate* unmanaged[Cdecl]<nint, uint, int, void>)writer)(routine, flags, 0);
            fixed (uint* picture = from, screen = to)
            {
                ((delegate* unmanaged[Cdecl]<EnginePainter.Drawn, void>)routine)(new EnginePainter.Drawn
                {
                    Flags = flags, To = (byte*)(screen + at), From = (byte*)(picture + first), FromPitch = pitch, Width = width, Height = height, Opacity = opacity, Stretch = stretch,
                });
            }
        }
        finally
        {
            VirtualFree(routine, 0, Release);
        }
    }

    /// <summary>
    /// Makes memory.
    /// </summary>
    /// <param name="address">Where, 0 for anywhere.</param>
    /// <param name="size">The bytes.</param>
    /// <param name="kind">What of it is made.</param>
    /// <param name="use">What it may be used for.</param>
    /// <returns>Where it lies.</returns>
    [LibraryImport("kernel32.dll")]
    private static partial nint VirtualAlloc(nint address, nuint size, uint kind, uint use);

    /// <summary>
    /// Frees memory.
    /// </summary>
    /// <param name="address">Where it lies.</param>
    /// <param name="size">0 for all of it.</param>
    /// <param name="kind">What is done with it.</param>
    /// <returns>Whether it is free.</returns>
    [LibraryImport("kernel32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool VirtualFree(nint address, nuint size, uint kind);
}
