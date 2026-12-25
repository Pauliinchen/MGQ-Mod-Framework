//----------------------------------------------------------------
//  ScreenTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-25: Checked that the engine asks the framework for its drawing routines only where it is known
//      Paulinchen  2026-12-24: Checked the strips the engine paints in, known, unknown and refused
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
    /// Asserts that the engine paints in strips as wide as the canvas and 120 pixels tall, made anew by
    /// its own methods, the old one freed: at the first 640x480, not again at the same canvas, by a
    /// game started again neither, and at a bigger one; that it keeps the strip in use, and the size
    /// in its code, where it cannot make one; and that with other code, or no strip where it is looked for, nothing of the
    /// strips changes and the canvas is still taken.
    /// </summary>
    [Fact]
    public void EnginePatch_HasTheEnginePaintInTallStripsOnlyWhereItKnowsThem()
    {
        var memory = new FakeMemory();
        var lines = new List<string>();
        var patch = new EnginePatch(memory, lines.Add);
        memory.PutStock();
        memory.PutStrip();

        Assert.True(patch.SetCanvas(640, 480));
        Assert.Equal((640, 120), memory.Strip);
        Assert.True(patch.SetCanvas(640, 480));
        Assert.True(new EnginePatch(memory, lines.Add).SetCanvas(640, 480));
        Assert.Equal((1, 1), (memory.Made, memory.Freed));
        Assert.True(patch.SetCanvas(1280, 960));
        Assert.Equal((1280, 120), memory.Strip);
        Assert.Equal((2, 2), (memory.Made, memory.Freed));

        memory.WidestStrip = 1280;
        Assert.True(patch.SetCanvas(1440, 1080));
        Assert.Equal((1280, 120), memory.Strip);
        Assert.Equal((1280, 120), memory.StripPushes);
        Assert.Equal((2, 2), (memory.Made, memory.Freed));
        Assert.Contains(lines, line => line.Contains("could not make a strip of 1440x120, so it goes on painting in strips of 1280x120", StringComparison.Ordinal));

        int writes = memory.Writes;
        memory.Put(EnginePatch.StripAreaOffset + 1, 0x10);
        Assert.True(patch.Known());
        Assert.True(patch.SetCanvas(1440, 1080));
        memory.PutStrip();
        memory.Put(EnginePatch.MainOffset, 0, 0, 0, 0);
        Assert.True(patch.SetCanvas(1440, 1080));
        Assert.Equal((640, 8), memory.Strip);
        Assert.Equal(writes, memory.Writes);
        Assert.Equal(2, lines.FindAll(line => line.Contains("left the engine's strips as they are", StringComparison.Ordinal)).Count);
    }

    /// <summary>
    /// Asserts that the engine is set to ask the framework for the routines that draw a picture, once
    /// and not by a game started again; and that with other code around the call nothing of it changes
    /// while the canvas and the tall strips are still taken.
    /// </summary>
    [Fact]
    public void EnginePatch_DrawsTheEnginesPicturesOnlyWhereItKnowsTheCall()
    {
        var memory = new FakeMemory();
        var lines = new List<string>();
        memory.PutStock();
        memory.PutStrip();
        memory.PutWriters();
        memory.Put(EnginePatch.PlainWriterField + 0x40, 0x90);
        Assert.True(new EnginePatch(memory, lines.Add).SetCanvas(640, 480));
        Assert.Equal((640, 120), memory.Strip);
        Assert.Equal((memory.Base + EnginePatch.PlainWriterOffset, memory.Base + EnginePatch.StretchedWriterOffset), memory.Writers);
        Assert.Contains(lines, line => line.Contains("left the drawing of pictures to the engine: unknown bytes", StringComparison.Ordinal));

        memory.PutWriters();
        Assert.True(new EnginePatch(memory, lines.Add).SetCanvas(640, 480));
        Assert.Equal((EnginePainter.PlainWriter, EnginePainter.StretchedWriter), memory.Writers);
        int writes = memory.Writes;
        Assert.True(new EnginePatch(memory, lines.Add).SetCanvas(640, 480));
        Assert.Equal(writes, memory.Writes);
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
        private readonly byte[] _image = new byte[0x260000];

        /// <summary>Where the engine's main object lies here, from the base.</summary>
        private const int MainAt = 0x1000;

        /// <summary>Where the engine's screen lies here.</summary>
        private const int ScreenAt = 0x1800;

        /// <summary>Where the engine's first strip lies here, each later one <see cref="StripRoom"/> after the one before.</summary>
        private const int FirstStripAt = 0x3000;

        /// <summary>The room of a strip here.</summary>
        private const int StripRoom = 0x100;

        /// <summary>Where the header of a strip's bitmap lies here, from the strip.</summary>
        private const int HeaderAt = 0x40;

        /// <summary>
        /// Where the next strip lies here.
        /// </summary>
        private int _nextStrip = FirstStripAt;

        /// <inheritdoc />
        public nint Base => 0x10000000;

        /// <summary>
        /// Gets the writes made.
        /// </summary>
        public int Writes { get; private set; }

        /// <summary>
        /// Gets the strips made.
        /// </summary>
        public int Made { get; private set; }

        /// <summary>
        /// Gets the strips freed.
        /// </summary>
        public int Freed { get; private set; }

        /// <summary>
        /// Gets or sets the width of the widest strip the engine can make.
        /// </summary>
        public int WidestStrip { get; set; } = int.MaxValue;

        /// <summary>
        /// Gets the size of the strip the engine's screen holds.
        /// </summary>
        public (int Width, int Height) Strip
        {
            get
            {
                int size = Number(ScreenAt + EnginePatch.StripField) - (int)Base + HeaderAt + EnginePatch.HeaderSizeField;
                return (Number(size), Number(size + 4));
            }
        }

        /// <summary>
        /// Gets the size the strip's pushes hold.
        /// </summary>
        public (int Width, int Height) StripPushes => (Number(EnginePatch.StripAreaOffset + 3), At(EnginePatch.StripAreaOffset + 1));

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

        /// <inheritdoc />
        /// <remarks>
        /// Makes a strip as the engine's method does: none where the screen holds one, at the size the
        /// pushes hold, and no strip where it is too wide.
        /// </remarks>
        public int Call(nint method, nint self)
        {
            Assert.Equal((Base + EnginePatch.MakeStripOffset, Base + ScreenAt), (method, self));
            Assert.Equal(0, Number(ScreenAt + EnginePatch.StripField));
            (int width, int height) = StripPushes;
            if (width > WidestStrip)
            {
                return 0;
            }

            Made++;
            HoldStrip(width, height);
            return 1;
        }

        /// <inheritdoc />
        /// <remarks>
        /// Frees a strip, not the one the screen holds and none twice, and wipes it.
        /// </remarks>
        public int Call(nint method, nint self, int argument)
        {
            int strip = (int)(self - Base);
            Assert.Equal((Base + EnginePatch.FreeStripOffset, 1), (method, argument));
            Assert.NotEqual((int)self, Number(ScreenAt + EnginePatch.StripField));
            Assert.Equal((int)Base + EnginePatch.StripTableOffset, Number(strip));
            _image.AsSpan(strip, StripRoom).Clear();
            Freed++;
            return 0;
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
        /// Puts RGSS301.dll 3.0.1.1's methods that make and free its strip, and its screen holding the
        /// strip of 640x8 the engine starts with.
        /// </summary>
        public void PutStrip()
        {
            Put(EnginePatch.MakeStripOffset, Convert.FromHexString(
                "558BEC6AFF685B0B1A1064A1000000005083EC1CA11CD2251033C5508D45F464A300000000894DE08B45E083B89800000000740AB801000000E9B5000000"
                + "6A58E874F0060083C4048945ECC745FC00000000837DEC00740F6A208B4DECE8FEB7FFFF8945DCEB07C745DC000000008B4DDC894DF0C745FCFFFFFFFF"
                + "8B55E08B45F08982980000006A0868800200008B4DE08B91980000008B45E08B88980000008B128B4204FFD085C07543"));
            Put(EnginePatch.FreeStripOffset, 0x55, 0x8B, 0xEC, 0x51, 0x89, 0x4D, 0xFC, 0x8B, 0x4D, 0xFC, 0xE8);
            PutNumber(EnginePatch.StripTableOffset, (int)Base + EnginePatch.FreeStripOffset);
            PutNumber(EnginePatch.MainOffset, (int)Base + MainAt);
            PutNumber(MainAt + EnginePatch.ScreenField, (int)Base + ScreenAt);
            PutNumber(ScreenAt, (int)Base + EnginePatch.ScreenTableOffset);
            HoldStrip(640, 8);
        }

        /// <summary>
        /// Gets the writers the engine calls for its drawing routines, without and with a stretch.
        /// </summary>
        public (nint Plain, nint Stretched) Writers => (Number(EnginePatch.PlainWriterField), Number(EnginePatch.StretchedWriterField));

        /// <summary>
        /// Puts RGSS301.dll 3.0.1.1's call of its writers and of the routine they wrote, and the start of both.
        /// </summary>
        public void PutWriters()
        {
            Put(EnginePatch.StretchedWriterField - 12, Convert.FromHexString(
                "837D8400740CC7856CFFFFFF70F01110EB0AC7856CFFFFFFD0ED11108B4590508B4DFC518B55A852FF956CFFFFFF83C40C8B8570FFFFFF8B4D848948"
                + "248B9570FFFFFF8B45FC8942208B8D70FFFFFF8B55908951288B45E4508D4DE0518B558CC1E20881C250942810528B45188B482C518B55188B420450"
                + "8B4D188B5128528B4124508B4D188B5120528B411C508B4D188B5108528B458C508B4DDC518B55D8528B45D0508B4DD4518B5588528B45CC508B4DF8"
                + "518B55FC52FF55A883C44C"));
            foreach (int writer in new[] { EnginePatch.PlainWriterOffset, EnginePatch.StretchedWriterOffset })
            {
                Put(writer, Convert.FromHexString("558BEC83EC10535657EB13535556570FEFC08B74241C8B7C2418"));
            }
        }

        /// <summary>
        /// Changes bytes.
        /// </summary>
        /// <param name="offset">Where, from the base.</param>
        /// <param name="bytes">The bytes.</param>
        public void Put(int offset, params byte[] bytes) => bytes.CopyTo(_image, offset);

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
            (Number(offset + 6), Number(offset + 1));

        /// <summary>
        /// Puts a new strip and has the engine's screen hold it.
        /// </summary>
        /// <param name="width">Its width.</param>
        /// <param name="height">Its height.</param>
        private void HoldStrip(int width, int height)
        {
            int strip = _nextStrip;
            _nextStrip += StripRoom;
            PutNumber(strip, (int)Base + EnginePatch.StripTableOffset);
            PutNumber(strip + EnginePatch.HeaderField, (int)Base + strip + HeaderAt);
            PutNumber(strip + HeaderAt + EnginePatch.HeaderSizeField, width);
            PutNumber(strip + HeaderAt + EnginePatch.HeaderSizeField + 4, height);
            PutNumber(ScreenAt + EnginePatch.StripField, (int)Base + strip);
        }

        /// <summary>
        /// Reads a 32-bit number.
        /// </summary>
        /// <param name="offset">Where, from the base.</param>
        /// <returns>The number.</returns>
        private int Number(int offset) => BinaryPrimitives.ReadInt32LittleEndian(_image.AsSpan(offset));

        /// <summary>
        /// Puts a 32-bit number.
        /// </summary>
        /// <param name="offset">Where, from the base.</param>
        /// <param name="value">The number.</param>
        private void PutNumber(int offset, int value) => BinaryPrimitives.WriteInt32LittleEndian(_image.AsSpan(offset), value);
    }
}
