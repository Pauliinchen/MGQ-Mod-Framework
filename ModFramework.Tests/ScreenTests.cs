//----------------------------------------------------------------
//  ScreenTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-21: Checked that a window keeps its place on the monitor it moved to as the scaling changes
//                            - Checked that a canvas following a big window stops at the largest size offered
//                            - Checked that it takes the window's real pixels without a largest size
//      Paulinchen  2026-12-03: Checked that fullscreen fills a 1440 monitor at 1920x1440 without the Resolution cap
//      Paulinchen  2026-12-02: Checked that 640x480 leaves an engine never lifted untouched
//      Paulinchen  2026-11-18: Created
//
//----------------------------------------------------------------

using System;
using System.Buffers.Binary;
using System.Collections.Generic;
using MGQParadox.ModFramework.Screen;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers the screen size above 640x480: the patch of the engine's limit and the sizes of the
/// game's window on a monitor.
/// </summary>
public sealed class ScreenTests
{
    /// <summary>
    /// Asserts that the patch refuses an engine whose bytes it does not know and changes nothing
    /// there; that on RGSS301.dll's stock bytes 640x480 writes nothing, and a bigger canvas lifts the
    /// clamp and sets both drawing areas to it, and back to 640x480; that a second patch, as of a game started again, finds its
    /// own bytes and writes nothing for the same canvas; and that an area holding unknown bytes is
    /// refused and named in the log.
    /// </summary>
    [Fact]
    public void EnginePatch_LiftsTheClampAndSetsTheAreasOnlyOnKnownBytes()
    {
        var memory = new FakeMemory();
        var lines = new List<string>();
        var patch = new EnginePatch(memory, lines.Add);

        Assert.False(patch.Known());
        Assert.False(patch.SetCanvas(1280, 960));
        Assert.Contains(lines, line => line.Contains("unknown bytes", StringComparison.Ordinal));
        Assert.Equal(0, memory.Writes);

        memory.PutStock();
        Assert.True(patch.Known());
        Assert.True(patch.SetCanvas(640, 480));
        Assert.Equal(0, memory.Writes);
        Assert.True(patch.SetCanvas(1280, 960));
        Assert.Equal([0xEB, 0xEB], new[] { memory.At(EnginePatch.ClampOffset + 0x07), memory.At(EnginePatch.ClampOffset + 0x17) });
        Assert.Equal((1280, 960), memory.Area(EnginePatch.PlaneAreaOffset));
        Assert.Equal((1280, 960), memory.Area(EnginePatch.TextSurfaceOffset));
        Assert.Equal(3, memory.Writes);

        var again = new EnginePatch(memory, lines.Add);
        Assert.True(again.Known());
        Assert.True(again.SetCanvas(1280, 960));
        Assert.Equal(3, memory.Writes);
        Assert.False(again.SetCanvas(1280, 720));
        Assert.True(again.SetCanvas(640, 480));
        Assert.Equal((640, 480), memory.Area(EnginePatch.TextSurfaceOffset));

        memory.Put(EnginePatch.PlaneAreaOffset + 1, 0x90);
        Assert.False(again.Known());
        Assert.Contains(lines, line => line.Contains("unknown bytes in the Plane area", StringComparison.Ordinal));
        Assert.False(again.SetCanvas(1280, 960));
        Assert.Equal((640, 480), memory.Area(EnginePatch.TextSurfaceOffset));
    }

    /// <summary>
    /// Asserts that the sizes offered are those whose window, with the frame of a DPI, fits the work
    /// area, in their order; that fullscreen takes the largest 4:3 size of a monitor's height,
    /// rounded down to a multiple of 3 and past the 960 a window offers, none at 640x480, centered
    /// on the whole monitor at its full height; that a canvas following Fullscreen++'s window of
    /// ratio 3 at 125% on a 1440 monitor fits its work area and stops at the largest size offered,
    /// the inside kept, or without one is the inside, and a small window's canvas is its inside; and
    /// that a window larger than the work area keeps its title bar on the monitor.
    /// </summary>
    [Fact]
    public void WindowMath_FitsTheMonitorAndItsFullscreen()
    {
        ScreenSize[] sizes = [new(800, 600), new(1024, 768), new(1280, 960), new(1600, 1200)];
        Assert.Equal([new(800, 600), new(1024, 768), new(1280, 960)], ScreenMath.Fitting(sizes, new ScreenSize(16, 39), new ScreenSize(1920, 1032)));
        Assert.Equal([new(800, 600)], ScreenMath.Fitting(sizes, new ScreenSize(16, 39), new ScreenSize(1366, 728)));
        Assert.Equal([new(800, 600), new(1024, 768)], ScreenMath.Fitting(sizes, new ScreenSize(22, 59), new ScreenSize(1920, 1000)));

        Assert.Equal(new ScreenSize(1440, 1080), ScreenMath.FullCanvas(new ScreenSize(1920, 1080)));
        Assert.Equal(new ScreenSize(964, 723), ScreenMath.FullCanvas(new ScreenSize(1366, 725)));
        Assert.Equal(new ScreenSize(1080, 810), ScreenMath.FullCanvas(new ScreenSize(1080, 1920)));
        Assert.Null(ScreenMath.FullCanvas(new ScreenSize(640, 480)));

        var largest = new ScreenSize(1280, 960);
        var room = new ScreenSize(2560 - 20, 1392 - 49);
        ScreenSize ratio3 = ScreenMath.Scaled(new ScreenSize(1920, 1440), 120);
        Assert.Equal((largest, new ScreenSize(1788, 1341)), ScreenMath.FollowCanvas(ratio3, room, largest));
        Assert.Equal((new ScreenSize(1788, 1341), new ScreenSize(1788, 1341)), ScreenMath.FollowCanvas(ratio3, room, null));
        Assert.Equal((new ScreenSize(800, 600), new ScreenSize(800, 600)), ScreenMath.FollowCanvas(ScreenMath.Scaled(new ScreenSize(640, 480), 120), room, largest));
        Assert.Null(ScreenMath.FollowCanvas(new ScreenSize(640, 480), room, largest));

        var monitor = new Box(0, 0, 2560, 1440);
        Assert.Equal(new Box(320, 0, 1920, 1440), ScreenMath.Centered(ScreenMath.FullCanvas(monitor.Size)!.Value, monitor));

        Assert.Equal(new Box(-1887, 0, 1300, 1000), ScreenMath.Centered(new ScreenSize(1300, 1000), new Box(-1920, 0, 1366, 728)));
        Assert.Equal(new Box(560, 220, 800, 600), ScreenMath.Centered(new ScreenSize(800, 600), new Box(0, 0, 1920, 1040)));
    }

    /// <summary>
    /// Asserts that a window whose monitor's scaling changed keeps its middle at its new size: one
    /// let go across two monitors, mostly on the second one at 96 DPI, shrinks onto that monitor's
    /// work area, never back to the primary one, and one let go inside the primary monitor at 120
    /// DPI grows in place.
    /// </summary>
    [Fact]
    public void WindowMath_KeepsTheWindowWhereThePlayerLeftItAsTheScalingChanges()
    {
        var second = new Box(2560, 365, 1920, 1040);
        var smaller = new ScreenSize(1286, 995);
        Assert.Equal(new Box(2560, 365, 1286, 995), ScreenMath.Within(ScreenMath.Around(new Box(2100, 100, 1606, 1235), smaller), second));

        var primary = new Box(0, 0, 2560, 1380);
        Assert.Equal(new Box(640, 80, 1606, 1235), ScreenMath.Within(ScreenMath.Around(new Box(800, 200, 1286, 995), new ScreenSize(1606, 1235)), primary));
    }

    /// <summary>
    /// An engine library in a byte array.
    /// </summary>
    private sealed class FakeMemory : IEngineMemory
    {
        /// <summary>
        /// The bytes, from the library's base on.
        /// </summary>
        private readonly byte[] _image = new byte[0x20000];

        /// <inheritdoc />
        public nint Base => 0x10000000;

        /// <summary>
        /// Gets the writes made.
        /// </summary>
        public int Writes { get; private set; }

        /// <inheritdoc />
        public bool Read(nint address, Span<byte> into)
        {
            _image.AsSpan((int)(address - Base), into.Length).CopyTo(into);
            return true;
        }

        /// <inheritdoc />
        public bool Write(nint address, ReadOnlySpan<byte> bytes)
        {
            Writes++;
            bytes.CopyTo(_image.AsSpan((int)(address - Base)));
            return true;
        }

        /// <summary>
        /// Puts RGSS301.dll 3.0.1.1's bytes at the clamp and both areas.
        /// </summary>
        public void PutStock()
        {
            byte[] clamp =
            [
                0x81, 0x7D, 0x08, 0x80, 0x02, 0x00, 0x00, 0x7E, 0x07, 0xC7, 0x45, 0x08, 0x80, 0x02, 0x00, 0x00,
                0x81, 0x7D, 0x0C, 0xE0, 0x01, 0x00, 0x00, 0x7E, 0x07, 0xC7, 0x45, 0x0C, 0xE0, 0x01, 0x00, 0x00,
            ];
            clamp.CopyTo(_image, EnginePatch.ClampOffset);
            byte[] area = [0x68, 0xE0, 0x01, 0x00, 0x00, 0x68, 0x80, 0x02, 0x00, 0x00];
            area.CopyTo(_image, EnginePatch.PlaneAreaOffset);
            area.CopyTo(_image, EnginePatch.TextSurfaceOffset);
        }

        /// <summary>
        /// Changes one byte.
        /// </summary>
        /// <param name="offset">Where, from the base.</param>
        /// <param name="value">The byte.</param>
        public void Put(int offset, byte value) => _image[offset] = value;

        /// <summary>
        /// Reads one byte.
        /// </summary>
        /// <param name="offset">Where, from the base.</param>
        /// <returns>The byte.</returns>
        public byte At(int offset) => _image[offset];

        /// <summary>
        /// Reads the size an area's pushes hold.
        /// </summary>
        /// <param name="offset">Where the pushes lie, from the base.</param>
        /// <returns>The width and height.</returns>
        public (int Width, int Height) Area(int offset) =>
            (BinaryPrimitives.ReadInt32LittleEndian(_image.AsSpan(offset + 6)), BinaryPrimitives.ReadInt32LittleEndian(_image.AsSpan(offset + 1)));
    }
}
