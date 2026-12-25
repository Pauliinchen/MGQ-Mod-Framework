//----------------------------------------------------------------
//  EnginePatch.cs
//
//  Changelog:
//      Paulinchen  2026-12-25: Had the engine ask the framework for the routines that draw a picture over another
//      Paulinchen  2026-12-24: Had the engine paint in strips as wide as the canvas and 120 pixels tall
//      Paulinchen  2026-12-02: Left the size limit unlifted for a canvas of 640x480
//      Paulinchen  2026-11-18: Created
//
//----------------------------------------------------------------

using System;
using System.Buffers.Binary;
using System.Globalization;
using System.Runtime.InteropServices;
using MGQParadox.ModFramework.Windows;

namespace MGQParadox.ModFramework.Screen;

/// <summary>
/// Reads and writes the memory of the loaded engine library and calls its methods.
/// </summary>
internal interface IEngineMemory
{
    /// <summary>
    /// Gets where the engine library lies.
    /// </summary>
    nint Base { get; }

    /// <summary>
    /// Reads bytes.
    /// </summary>
    /// <param name="address">Where.</param>
    /// <param name="into">Where the bytes go, as many as it holds.</param>
    /// <returns>Whether every byte was read.</returns>
    bool Read(nint address, Span<byte> into);

    /// <summary>
    /// Writes bytes, making their place writable for the write.
    /// </summary>
    /// <param name="address">Where.</param>
    /// <param name="bytes">The bytes.</param>
    /// <returns>Whether the bytes are there now.</returns>
    bool Write(nint address, ReadOnlySpan<byte> bytes);

    /// <summary>
    /// Calls a method of one of the engine's objects that takes no argument (thiscall).
    /// </summary>
    /// <param name="method">Where the method starts.</param>
    /// <param name="self">The object.</param>
    /// <returns>What it answers.</returns>
    int Call(nint method, nint self);

    /// <summary>
    /// Calls a method of one of the engine's objects that takes one argument (thiscall).
    /// </summary>
    /// <param name="method">Where the method starts.</param>
    /// <param name="self">The object.</param>
    /// <param name="argument">The argument.</param>
    /// <returns>What it answers.</returns>
    int Call(nint method, nint self, int argument);
}

/// <summary>
/// Lifts the engine's 640x480 limit in the loaded RGSS301.dll 3.0.1.1 and has it paint in taller
/// strips and draw its pictures by <see cref="EnginePainter"/>, in memory only, after checking every
/// byte it changes.
/// </summary>
/// <param name="memory">The engine library's memory.</param>
/// <param name="log">Where each change and refusal is written.</param>
internal sealed class EnginePatch(IEngineMemory memory, Action<string> log)
{
    /// <summary>The engine library patched.</summary>
    public const string Library = "RGSS301.dll";

    /// <summary>Where the clamp of the screen size starts, relative to the library's base.</summary>
    public const int ClampOffset = 0x20F3;

    /// <summary>Where the pushes of the Plane area lie, relative to the library's base.</summary>
    public const int PlaneAreaOffset = 0x1C5E2;

    /// <summary>Where the pushes of the draw_text surface lie, relative to the library's base.</summary>
    public const int TextSurfaceOffset = 0x1F476;

    /// <summary>Where the pushes of the strip lie, relative to the library's base.</summary>
    public const int StripAreaOffset = 0x10F947;

    /// <summary>Where the engine's method that makes its screen's strip where it has none starts, relative to the library's base.</summary>
    public const int MakeStripOffset = 0x10F8C0;

    /// <summary>Where the engine's method that frees a strip starts, relative to the library's base.</summary>
    public const int FreeStripOffset = 0x10B280;

    /// <summary>What <see cref="FreeStripOffset"/>'s method is told to free the object with what it holds.</summary>
    public const int FreeObjectToo = 1;

    /// <summary>Where the engine's writer of the routines that draw a picture at its own size starts, relative to the library's base.</summary>
    public const int PlainWriterOffset = 0x11EDD0;

    /// <summary>Where its writer of the routines that draw a stretched picture starts, relative to the library's base.</summary>
    public const int StretchedWriterOffset = 0x11F070;

    /// <summary>Where the code that calls <see cref="PlainWriterOffset"/>'s writer holds its address, relative to the library's base.</summary>
    public const int PlainWriterField = 0x11F92E;

    /// <summary>Where that code holds the address of <see cref="StretchedWriterOffset"/>'s writer, relative to the library's base.</summary>
    public const int StretchedWriterField = 0x11F922;

    /// <summary>Where the pointer to the engine's main object lies, relative to the library's base.</summary>
    public const int MainOffset = 0x25EB00;

    /// <summary>Where the class table of the engine's screen lies, relative to the library's base.</summary>
    public const int ScreenTableOffset = 0x22F24C;

    /// <summary>Where the class table of a strip lies, relative to the library's base; its first method frees the strip.</summary>
    public const int StripTableOffset = 0x22F134;

    /// <summary>Where the main object holds its screen.</summary>
    public const int ScreenField = 0x244;

    /// <summary>Where the screen holds its strip.</summary>
    public const int StripField = 0x98;

    /// <summary>Where a strip holds its bitmap's header.</summary>
    public const int HeaderField = 0x20;

    /// <summary>Where a bitmap's header holds the width, the height right after it.</summary>
    public const int HeaderSizeField = 4;

    /// <summary>
    /// The height of the strips.
    /// </summary>
    /// <remarks>
    /// The engine walks every object of the picture once per strip, so taller strips cost less, and
    /// 120 is a height its one-byte push still takes.
    /// </remarks>
    public const int StripHeight = 120;

    /// <summary>The tallest canvas a drawing area takes, a 4K monitor's 4:3 size in fullscreen twice over.</summary>
    public const int MostHeight = 4320;

    /// <summary>The x86 opcode of push imm32.</summary>
    private const byte Push = 0x68;

    /// <summary>The x86 opcode of push imm8.</summary>
    private const byte ShortPush = 0x6A;

    /// <summary>The bytes of a push imm32: the opcode and the number.</summary>
    private const int PushLength = 5;

    /// <summary>The bytes of a push imm8.</summary>
    private const int ShortPushLength = 2;

    /// <summary>The x86 opcode of a short jmp, which replaces a short jle.</summary>
    private const byte Jump = 0xEB;

    /// <summary>
    /// The clamp as RGSS301.dll 3.0.1.1 holds it: a width above 640 becomes 640, a height above 480
    /// becomes 480 (cmp [ebp+8],0x280; jle; mov [ebp+8],0x280; cmp [ebp+0xC],0x1E0; jle; mov).
    /// </summary>
    private static readonly byte[] ClampStock =
    [
        0x81, 0x7D, 0x08, 0x80, 0x02, 0x00, 0x00, 0x7E, 0x07, 0xC7, 0x45, 0x08, 0x80, 0x02, 0x00, 0x00,
        0x81, 0x7D, 0x0C, 0xE0, 0x01, 0x00, 0x00, 0x7E, 0x07, 0xC7, 0x45, 0x0C, 0xE0, 0x01, 0x00, 0x00,
    ];

    /// <summary>The places in the clamp whose jle becomes a jmp, so neither limit applies.</summary>
    private static readonly int[] Jumps = [0x07, 0x17];

    /// <summary>The clamp once lifted.</summary>
    private static readonly byte[] ClampLifted = LiftedClamp();

    /// <summary>
    /// The drawing areas the engine makes at a fixed size: a Plane draws nothing beyond its area, and
    /// Bitmap#draw_text draws a line on a scratch surface of this size.
    /// </summary>
    private static readonly Area[] Areas =
    [
        new("the Plane area", PlaneAreaOffset, false, KnownArea),
        new("the draw_text surface", TextSurfaceOffset, false, KnownArea),
    ];

    /// <summary>The strip as the engine makes it.</summary>
    private static readonly ScreenSize StockStrip = new(ScreenMath.LogicalWidth, 8);

    /// <summary>The strip the engine paints the picture in, one after another over the whole canvas.</summary>
    private static readonly Area Strip = new("the strip", StripAreaOffset, true, KnownStrip);

    /// <summary>
    /// The code around the strip's pushes that tells the two methods <see cref="Remake"/> calls: the
    /// one that makes a strip answers at once where the screen holds one, else stores the new one in
    /// the screen, has it take the size pushed and lets go of it where it cannot; the one that frees it.
    /// </summary>
    private static readonly (int Offset, byte[] Bytes)[] StripCode =
    [
        (MakeStripOffset, [0x55, 0x8B, 0xEC, 0x6A, 0xFF, 0x68]),
        (MakeStripOffset + 0x25, [0x89, 0x4D, 0xE0, 0x8B, 0x45, 0xE0, 0x83, 0xB8, StripField, 0x00, 0x00, 0x00, 0x00, 0x74, 0x0A]),
        (MakeStripOffset + 0x81, [0x89, 0x82, StripField, 0x00, 0x00, 0x00]),
        (MakeStripOffset + 0x8E,
        [
            0x8B, 0x4D, 0xE0, 0x8B, 0x91, StripField, 0x00, 0x00, 0x00, 0x8B, 0x45, 0xE0, 0x8B, 0x88, StripField, 0x00, 0x00, 0x00,
            0x8B, 0x12, 0x8B, 0x42, 0x04, 0xFF, 0xD0, 0x85, 0xC0, 0x75,
        ]),
        (FreeStripOffset, [0x55, 0x8B, 0xEC, 0x51, 0x89, 0x4D, 0xFC, 0x8B, 0x4D, 0xFC, 0xE8]),
    ];

    /// <summary>
    /// The start of both of the engine's writers, which holds the first instructions of the routines
    /// they write.
    /// </summary>
    private static readonly byte[] WriterStart =
    [
        0x55, 0x8B, 0xEC, 0x83, 0xEC, 0x10, 0x53, 0x56, 0x57, 0xEB, 0x13, 0x53, 0x55, 0x56, 0x57, 0x0F,
        0xEF, 0xC0, 0x8B, 0x74, 0x24, 0x1C, 0x8B, 0x7C, 0x24, 0x18,
    ];

    /// <summary>
    /// The code around the addresses of the writers, which tells what they and the routines they write
    /// are handed: the writer picked and called with the buffer, the flags and whether the picture is
    /// mirrored; the routine called with everything <see cref="EnginePainter.Drawn"/> names; and the
    /// start of both writers.
    /// </summary>
    private static readonly (int Offset, byte[] Bytes)[] WriterCode =
    [
        (0x11F916, [0x83, 0x7D, 0x84, 0x00, 0x74, 0x0C, 0xC7, 0x85, 0x6C, 0xFF, 0xFF, 0xFF]),
        (0x11F926, [0xEB, 0x0A, 0xC7, 0x85, 0x6C, 0xFF, 0xFF, 0xFF]),
        (0x11F932,
        [
            0x8B, 0x45, 0x90, 0x50, 0x8B, 0x4D, 0xFC, 0x51, 0x8B, 0x55, 0xA8, 0x52, 0xFF, 0x95, 0x6C, 0xFF,
            0xFF, 0xFF, 0x83, 0xC4, 0x0C,
        ]),
        (0x11F96B,
        [
            0x8B, 0x45, 0xE4, 0x50, 0x8D, 0x4D, 0xE0, 0x51, 0x8B, 0x55, 0x8C, 0xC1, 0xE2, 0x08, 0x81, 0xC2,
        ]),
        (0x11F97F,
        [
            0x52, 0x8B, 0x45, 0x18, 0x8B, 0x48, 0x2C, 0x51, 0x8B, 0x55, 0x18, 0x8B, 0x42, 0x04, 0x50, 0x8B,
            0x4D, 0x18, 0x8B, 0x51, 0x28, 0x52, 0x8B, 0x41, 0x24, 0x50, 0x8B, 0x4D, 0x18, 0x8B, 0x51, 0x20,
            0x52, 0x8B, 0x41, 0x1C, 0x50, 0x8B, 0x4D, 0x18, 0x8B, 0x51, 0x08, 0x52, 0x8B, 0x45, 0x8C, 0x50,
            0x8B, 0x4D, 0xDC, 0x51, 0x8B, 0x55, 0xD8, 0x52, 0x8B, 0x45, 0xD0, 0x50, 0x8B, 0x4D, 0xD4, 0x51,
            0x8B, 0x55, 0x88, 0x52, 0x8B, 0x45, 0xCC, 0x50, 0x8B, 0x4D, 0xF8, 0x51, 0x8B, 0x55, 0xFC, 0x52,
            0xFF, 0x55, 0xA8, 0x83, 0xC4, 0x4C,
        ]),
        (PlainWriterOffset, WriterStart),
        (StretchedWriterOffset, WriterStart),
    ];

    /// <summary>
    /// Tells, by reading only, whether the loaded library holds the bytes <see cref="SetCanvas"/>
    /// needs, unchanged or changed by it; logs where it does not. The strip is left out, since a canvas
    /// works without it.
    /// </summary>
    /// <returns>Whether it does.</returns>
    public bool Known()
    {
        nint start = memory.Base;
        if (start == 0)
        {
            log($"screen: only 640x480 is offered: {Library} is not loaded");
            return false;
        }

        Span<byte> clamp = stackalloc byte[ClampStock.Length];
        if (!memory.Read(start + ClampOffset, clamp) || !(clamp.SequenceEqual(ClampStock) || clamp.SequenceEqual(ClampLifted)))
        {
            log($"screen: only 640x480 is offered: {Library} holds unknown bytes in the size limit at {Hex(start + ClampOffset)}");
            return false;
        }

        foreach (Area area in Areas)
        {
            if (ReadArea(area) is null)
            {
                log($"screen: only 640x480 is offered: {Library} holds unknown bytes in {area.Name} at {Hex(start + area.Offset)}");
                return false;
            }
        }

        return true;
    }

    /// <summary>
    /// Sets the engine's fixed drawing areas to a canvas, so a Plane made afterwards covers it and
    /// draw_text draws a line as wide, after lifting the limit of Graphics.resize_screen for a canvas
    /// above 640x480; 640x480 leaves the limit as it is. Then has the engine draw its pictures by
    /// <see cref="EnginePainter"/> and paint in strips as wide as the canvas, each of which it does
    /// without where its code is not the known one.
    /// </summary>
    /// <remarks>
    /// Called on the game's thread between two frames, since the engine paints in the strip replaced.
    /// </remarks>
    /// <param name="width">The canvas' width.</param>
    /// <param name="height">The canvas' height.</param>
    /// <returns>Whether resize_screen takes the canvas and every area holds it now.</returns>
    public bool SetCanvas(int width, int height)
    {
        if (!KnownArea(width, height))
        {
            log(string.Create(CultureInfo.InvariantCulture, $"screen: refused the canvas {width}x{height}: it is neither 640x480 nor a 4:3 size up to {MostHeight} tall"));
            return false;
        }

        if (!(Logical(width, height) || Lift()) || !Widen(width, height))
        {
            return false;
        }

        // The strip made next takes its routines from the writers set here.
        SetWriters();
        SetStrip(new ScreenSize(width, StripHeight));
        return true;
    }

    /// <summary>
    /// Tells whether a drawing area may hold a size: 640x480, or a 4:3 canvas above it up to
    /// <see cref="MostHeight"/>.
    /// </summary>
    /// <remarks>
    /// An area takes only such a size, so a second copy of the framework, or a game started again,
    /// finds its own bytes again.
    /// </remarks>
    /// <param name="width">The width.</param>
    /// <param name="height">The height.</param>
    /// <returns>Whether it may.</returns>
    internal static bool KnownArea(int width, int height) =>
        Logical(width, height)
        || (height > ScreenMath.LogicalHeight && height <= MostHeight && width * 3 == height * 4);

    /// <summary>
    /// Tells whether the strip may hold a size: the engine's own, or <see cref="StripHeight"/> at a
    /// known canvas' width.
    /// </summary>
    /// <param name="width">The width.</param>
    /// <param name="height">The height.</param>
    /// <returns>Whether it may.</returns>
    private static bool KnownStrip(int width, int height) =>
        new ScreenSize(width, height) == StockStrip
        || (height == StripHeight && KnownArea(width, width * 3 / 4));

    /// <summary>
    /// Tells whether a size is the game's 640x480.
    /// </summary>
    /// <param name="width">The width.</param>
    /// <param name="height">The height.</param>
    /// <returns>Whether it is.</returns>
    private static bool Logical(int width, int height) => width == ScreenMath.LogicalWidth && height == ScreenMath.LogicalHeight;

    /// <summary>
    /// Builds the lifted clamp from the stock one.
    /// </summary>
    /// <returns>The lifted clamp.</returns>
    private static byte[] LiftedClamp()
    {
        byte[] lifted = [.. ClampStock];
        foreach (int at in Jumps)
        {
            lifted[at] = Jump;
        }

        return lifted;
    }

    /// <summary>
    /// Writes an address as the log shows it.
    /// </summary>
    /// <param name="address">The address.</param>
    /// <returns>Such as "0x100020F3".</returns>
    private static string Hex(nint address) => "0x" + ((ulong)(nuint)address).ToString("X8", CultureInfo.InvariantCulture);

    /// <summary>
    /// Lifts the clamp unless it is lifted already.
    /// </summary>
    /// <returns>Whether resize_screen takes sizes above 640x480 now.</returns>
    private bool Lift()
    {
        nint start = memory.Base;
        if (start == 0)
        {
            log($"screen: refused: {Library} is not loaded");
            return false;
        }

        nint clamp = start + ClampOffset;
        byte[] found = new byte[ClampStock.Length];
        if (!memory.Read(clamp, found))
        {
            log($"screen: refused: could not read {Library} at {Hex(clamp)}");
            return false;
        }

        if (found.AsSpan().SequenceEqual(ClampLifted))
        {
            return true;
        }

        if (!found.AsSpan().SequenceEqual(ClampStock))
        {
            log($"screen: refused: {Library} holds unknown bytes at {Hex(clamp)}: {Convert.ToHexStringLower(found)}");
            return false;
        }

        bool lifted = memory.Write(clamp, ClampLifted);
        log($"screen: {(lifted ? "lifted" : "refused: could not lift")} the size limit of {Library} at {Hex(clamp)}: "
            + $"{Convert.ToHexStringLower(found)} became {Convert.ToHexStringLower(ClampLifted)}");
        return lifted;
    }

    /// <summary>
    /// Sets every drawing area to a canvas and stops at the first area it cannot set.
    /// </summary>
    /// <param name="width">The canvas' width.</param>
    /// <param name="height">The canvas' height.</param>
    /// <returns>Whether every area holds the canvas now.</returns>
    private bool Widen(int width, int height)
    {
        foreach (Area area in Areas)
        {
            if (!SetArea(area, new ScreenSize(width, height)))
            {
                return false;
            }
        }

        return true;
    }

    /// <summary>
    /// Sets an area to a size unless it holds it already.
    /// </summary>
    /// <param name="area">The area.</param>
    /// <param name="size">The size.</param>
    /// <returns>Whether it holds the size now.</returns>
    private bool SetArea(Area area, ScreenSize size)
    {
        nint at = memory.Base + area.Offset;
        if (ReadArea(area) is not ScreenSize found)
        {
            byte[] bytes = new byte[area.Length];
            string shown = memory.Read(at, bytes) ? Convert.ToHexStringLower(bytes) : "unreadable";
            log($"screen: refused to set {area.Name}: unknown bytes at {Hex(at)}: {shown}");
            return false;
        }

        if (found == size)
        {
            return true;
        }

        bool written = memory.Write(at, area.Pushes(size));
        log($"screen: {(written ? "set" : "refused: could not set")} {area.Name} at {Hex(at)} from {found} to {size}");
        return written;
    }

    /// <summary>
    /// Reads an area's size where its two pushes hold a known size.
    /// </summary>
    /// <param name="area">The area.</param>
    /// <returns>The size; <see langword="null"/> for unknown bytes.</returns>
    private ScreenSize? ReadArea(Area area)
    {
        Span<byte> bytes = stackalloc byte[area.Length];
        return memory.Read(memory.Base + area.Offset, bytes) ? area.SizeOf(bytes) : null;
    }

    /// <summary>
    /// Has the engine ask <see cref="EnginePainter"/> for the routines that draw a picture over another
    /// in place of its own writers of them, unless it does so already or its code is not the known one.
    /// </summary>
    private void SetWriters()
    {
        nint start = memory.Base;
        nint plain = ReadNumber(start + PlainWriterField);
        nint stretched = ReadNumber(start + StretchedWriterField);
        if (plain == EnginePainter.PlainWriter && stretched == EnginePainter.StretchedWriter)
        {
            return;
        }

        string? unknown = UnknownBytes(WriterCode);
        if (unknown is null && (plain != start + PlainWriterOffset || stretched != start + StretchedWriterOffset))
        {
            unknown = $"unknown writers {Hex(plain)} and {Hex(stretched)}";
        }

        if (unknown is not null)
        {
            log($"screen: left the drawing of pictures to the engine: {unknown}");
            return;
        }

        EnginePainter.Take(plain, stretched);
        bool set = WriteNumber(start + PlainWriterField, EnginePainter.PlainWriter) && WriteNumber(start + StretchedWriterField, EnginePainter.StretchedWriter);
        log($"screen: {(set ? "the framework draws the engine's pictures" : "refused: could not set who draws the engine's pictures")} at {Hex(start + StretchedWriterField)}");
    }

    /// <summary>
    /// Has the engine paint in strips of a size: sets the size it makes its strip at and has it make
    /// the strip anew. Leaves a strip of that size, one it does not know, and the one in use where
    /// the engine cannot make another, as it is.
    /// </summary>
    /// <param name="size">The size.</param>
    private void SetStrip(ScreenSize size)
    {
        if (UnknownStripCode() is string unknown)
        {
            log($"screen: left the engine's strips as they are: {unknown}");
            return;
        }

        if (FindStrip() is not (nint screen, nint strip, ScreenSize before))
        {
            log("screen: left the engine's strips as they are: its screen holds no strip where 3.0.1.1 holds it");
            return;
        }

        if (before == size || !SetArea(Strip, size))
        {
            return;
        }

        if (Remake(screen, strip, size))
        {
            log($"screen: the engine paints in strips of {size} instead of {before}");
            return;
        }

        SetArea(Strip, before);
        log($"screen: the engine could not make a strip of {size}, so it goes on painting in strips of {before}");
    }

    /// <summary>
    /// Tells what of the engine's code for its strip is not as 3.0.1.1 holds it.
    /// </summary>
    /// <returns>What and where, for the log; <see langword="null"/> where all of it is known.</returns>
    private string? UnknownStripCode()
    {
        nint start = memory.Base;
        if (UnknownBytes(StripCode) is string unknown)
        {
            return unknown;
        }

        if (ReadArea(Strip) is null)
        {
            return $"unknown bytes in its size at {Hex(start + Strip.Offset)}";
        }

        return ReadNumber(start + StripTableOffset) == start + FreeStripOffset
            ? null
            : $"an unknown class table at {Hex(start + StripTableOffset)}";
    }

    /// <summary>
    /// Tells which of the engine's code is not as 3.0.1.1 holds it.
    /// </summary>
    /// <param name="code">The bytes of 3.0.1.1 and where they lie, relative to the library's base.</param>
    /// <returns>What and where, for the log; <see langword="null"/> where all of it is known.</returns>
    private string? UnknownBytes((int Offset, byte[] Bytes)[] code)
    {
        foreach ((int offset, byte[] bytes) in code)
        {
            byte[] found = new byte[bytes.Length];
            if (!memory.Read(memory.Base + offset, found) || !found.AsSpan().SequenceEqual(bytes))
            {
                return $"unknown bytes at {Hex(memory.Base + offset)}: {Convert.ToHexStringLower(found)}";
            }
        }

        return null;
    }

    /// <summary>
    /// Finds the engine's screen and the strip it holds, checking the class of both.
    /// </summary>
    /// <returns>The screen, the strip and its size; <see langword="null"/> where either is not there.</returns>
    private (nint Screen, nint Strip, ScreenSize Size)? FindStrip()
    {
        nint start = memory.Base;
        nint main = ReadNumber(start + MainOffset);
        nint screen = main == 0 ? 0 : ReadNumber(main + ScreenField);
        if (screen == 0 || ReadNumber(screen) != start + ScreenTableOffset)
        {
            return null;
        }

        nint strip = ReadNumber(screen + StripField);
        return StripSize(strip) is ScreenSize size ? (screen, strip, size) : null;
    }

    /// <summary>
    /// Tells the size of a strip, checking its class.
    /// </summary>
    /// <param name="strip">The strip, or 0 for none.</param>
    /// <returns>The size; <see langword="null"/> without a strip of a known size there.</returns>
    private ScreenSize? StripSize(nint strip)
    {
        nint header = strip != 0 && ReadNumber(strip) == memory.Base + StripTableOffset ? ReadNumber(strip + HeaderField) : 0;
        if (header == 0)
        {
            return null;
        }

        nint at = header + HeaderSizeField;
        var size = new ScreenSize((int)ReadNumber(at), (int)ReadNumber(at + sizeof(int)));
        return KnownStrip(size.Width, size.Height) ? size : null;
    }

    /// <summary>
    /// Has the engine make its screen's strip anew at the size its code holds now, then free the one
    /// before, both by its own methods; where it makes none of that size, the screen gets the one
    /// before back.
    /// </summary>
    /// <remarks>
    /// The one before is freed last, since the engine's painting ends the game on a screen without a
    /// strip.
    /// </remarks>
    /// <param name="screen">The screen.</param>
    /// <param name="before">The strip it holds.</param>
    /// <param name="size">The size the new strip must have.</param>
    /// <returns>Whether the screen holds the new strip now.</returns>
    private bool Remake(nint screen, nint before, ScreenSize size)
    {
        nint field = screen + StripField;
        if (!WriteNumber(field, 0))
        {
            return false;
        }

        memory.Call(memory.Base + MakeStripOffset, screen);
        nint made = ReadNumber(field);
        bool taken = StripSize(made) == size;
        if (!taken && !WriteNumber(field, before))
        {
            return false;
        }

        nint dropped = taken ? before : made;
        if (dropped != 0)
        {
            memory.Call(memory.Base + FreeStripOffset, dropped, FreeObjectToo);
        }

        return taken;
    }

    /// <summary>
    /// Writes a 32-bit number or pointer.
    /// </summary>
    /// <param name="address">Where.</param>
    /// <param name="value">The number.</param>
    /// <returns>Whether it is there now.</returns>
    private bool WriteNumber(nint address, nint value)
    {
        Span<byte> bytes = stackalloc byte[sizeof(int)];
        BinaryPrimitives.WriteInt32LittleEndian(bytes, (int)value);
        return memory.Write(address, bytes);
    }

    /// <summary>
    /// Reads a 32-bit number or pointer.
    /// </summary>
    /// <param name="address">Where.</param>
    /// <returns>The number; 0 where it cannot be read.</returns>
    private nint ReadNumber(nint address)
    {
        Span<byte> bytes = stackalloc byte[sizeof(int)];
        return memory.Read(address, bytes) ? BinaryPrimitives.ReadInt32LittleEndian(bytes) : 0;
    }

    /// <summary>
    /// A drawing area the engine makes at a fixed size, which its code holds as "push height; push
    /// width".
    /// </summary>
    /// <param name="Name">The area's name in the log.</param>
    /// <param name="Offset">Where the pushes lie, relative to the library's base.</param>
    /// <param name="Short">Whether the height's push holds one signed byte.</param>
    /// <param name="Known">Tells whether the area may hold a width and a height.</param>
    private sealed record Area(string Name, int Offset, bool Short, Func<int, int, bool> Known)
    {
        /// <summary>
        /// Gets how many bytes the two pushes take.
        /// </summary>
        public int Length => WidthAt + PushLength;

        /// <summary>
        /// Gets where the push of the width starts.
        /// </summary>
        private int WidthAt => Short ? ShortPushLength : PushLength;

        /// <summary>
        /// Writes the pushes of a size.
        /// </summary>
        /// <param name="size">The size.</param>
        /// <returns>The bytes.</returns>
        public byte[] Pushes(ScreenSize size)
        {
            byte[] bytes = new byte[Length];
            if (Short)
            {
                bytes[0] = ShortPush;
                bytes[1] = checked((byte)(sbyte)size.Height);
            }
            else
            {
                bytes[0] = Push;
                BinaryPrimitives.WriteInt32LittleEndian(bytes.AsSpan(1), size.Height);
            }

            bytes[WidthAt] = Push;
            BinaryPrimitives.WriteInt32LittleEndian(bytes.AsSpan(WidthAt + 1), size.Width);
            return bytes;
        }

        /// <summary>
        /// Reads the size two pushes hold.
        /// </summary>
        /// <param name="bytes">The bytes, as many as <see cref="Length"/>.</param>
        /// <returns>The size; <see langword="null"/> for other code or a size not known.</returns>
        public ScreenSize? SizeOf(ReadOnlySpan<byte> bytes)
        {
            if (bytes[0] != (Short ? ShortPush : Push) || bytes[WidthAt] != Push)
            {
                return null;
            }

            int height = Short ? (sbyte)bytes[1] : BinaryPrimitives.ReadInt32LittleEndian(bytes[1..]);
            int width = BinaryPrimitives.ReadInt32LittleEndian(bytes[(WidthAt + 1)..]);
            return Known(width, height) ? new ScreenSize(width, height) : null;
        }
    }
}

/// <summary>
/// The memory of the engine library loaded into the game's process.
/// </summary>
internal sealed unsafe partial class ProcessMemory : IEngineMemory
{
    /// <summary>PAGE_EXECUTE_READWRITE.</summary>
    private const uint Writable = 0x40;

    /// <inheritdoc />
    public nint Base => KeyCheckTakeOver.GetModuleHandleW(EnginePatch.Library);

    /// <inheritdoc />
    /// <remarks>
    /// ReadProcessMemory answers false where a plain copy would end the game on memory not there.
    /// </remarks>
    public bool Read(nint address, Span<byte> into)
    {
        fixed (byte* buffer = into)
        {
            return ReadProcessMemory(KeyCheckTakeOver.GetCurrentProcess(), address, buffer, (nuint)into.Length, out nuint read) && read == (nuint)into.Length;
        }
    }

    /// <inheritdoc />
    public bool Write(nint address, ReadOnlySpan<byte> bytes)
    {
        if (!KeyCheckTakeOver.VirtualProtect(address, (nuint)bytes.Length, Writable, out uint before))
        {
            return false;
        }

        try
        {
            bytes.CopyTo(new Span<byte>((void*)address, bytes.Length));
        }
        finally
        {
            KeyCheckTakeOver.VirtualProtect(address, (nuint)bytes.Length, before, out _);
            KeyCheckTakeOver.FlushInstructionCache(KeyCheckTakeOver.GetCurrentProcess(), address, (nuint)bytes.Length);
        }

        Span<byte> check = stackalloc byte[bytes.Length];
        return Read(address, check) && check.SequenceEqual(bytes);
    }

    /// <inheritdoc />
    public int Call(nint method, nint self) => ((delegate* unmanaged[Thiscall]<nint, int>)method)(self);

    /// <inheritdoc />
    public int Call(nint method, nint self, int argument) => ((delegate* unmanaged[Thiscall]<nint, int, int>)method)(self, argument);

    /// <summary>
    /// Reads memory of a process.
    /// </summary>
    /// <param name="process">The process.</param>
    /// <param name="address">Where.</param>
    /// <param name="buffer">Where the bytes go.</param>
    /// <param name="size">How many.</param>
    /// <param name="read">How many were read.</param>
    /// <returns><see langword="true"/> when it read.</returns>
    [LibraryImport("kernel32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool ReadProcessMemory(nint process, nint address, byte* buffer, nuint size, out nuint read);
}
