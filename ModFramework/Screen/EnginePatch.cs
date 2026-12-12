//----------------------------------------------------------------
//  EnginePatch.cs
//
//  Changelog:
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
/// Reads and writes the memory of the loaded engine library.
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
    /// Writes bytes into code, making it writable for the write.
    /// </summary>
    /// <param name="address">Where.</param>
    /// <param name="bytes">The bytes.</param>
    /// <returns>Whether the bytes are there now.</returns>
    bool Write(nint address, ReadOnlySpan<byte> bytes);
}

/// <summary>
/// Lifts the engine's 640x480 limit in the loaded RGSS301.dll 3.0.1.1, in memory only, after
/// checking every byte it changes.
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

    /// <summary>The tallest canvas a drawing area takes, a 4K monitor's 4:3 size in fullscreen twice over.</summary>
    public const int MostHeight = 4320;

    /// <summary>The x86 opcode of push imm32.</summary>
    private const byte Push = 0x68;

    /// <summary>The x86 opcode of a short jmp, which replaces a short jle.</summary>
    private const byte Jump = 0xEB;

    /// <summary>The bytes of an area: push height (opcode and 4 bytes), push width.</summary>
    private const int AreaLength = 10;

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
    /// The drawing areas the engine makes at a fixed size, each by "push height; push width": a
    /// Plane draws nothing beyond its area, and Bitmap#draw_text draws a line on a scratch surface
    /// of this size.
    /// </summary>
    private static readonly (string Name, int Offset)[] Areas = [("the Plane area", PlaneAreaOffset), ("the draw_text surface", TextSurfaceOffset)];

    /// <summary>
    /// Tells, by reading only, whether the loaded library holds the bytes <see cref="SetCanvas"/>
    /// changes, unchanged or changed by it; logs where it does not.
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

        foreach ((string name, int offset) in Areas)
        {
            if (ReadArea(start + offset) is null)
            {
                log($"screen: only 640x480 is offered: {Library} holds unknown bytes in {name} at {Hex(start + offset)}");
                return false;
            }
        }

        return true;
    }

    /// <summary>
    /// Sets the engine's fixed drawing areas to a canvas, so a Plane made afterwards covers it and
    /// draw_text draws a line as wide, after lifting the limit of Graphics.resize_screen for a canvas
    /// above 640x480; 640x480 leaves the limit as it is, so an engine never lifted stays untouched.
    /// </summary>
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

        return (Logical(width, height) || Lift()) && Widen(width, height);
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
    /// Sets every drawing area to a canvas, skipping an area that holds it already, and stops at
    /// the first area it cannot set.
    /// </summary>
    /// <param name="width">The canvas' width.</param>
    /// <param name="height">The canvas' height.</param>
    /// <returns>Whether every area holds the canvas now.</returns>
    private bool Widen(int width, int height)
    {
        nint start = memory.Base;
        Span<byte> pushes = stackalloc byte[AreaLength];
        foreach ((string name, int offset) in Areas)
        {
            nint at = start + offset;
            if (ReadArea(at) is not ScreenSize found)
            {
                byte[] bytes = new byte[AreaLength];
                string shown = memory.Read(at, bytes) ? Convert.ToHexStringLower(bytes) : "unreadable";
                log($"screen: refused to set {name}: unknown bytes at {Hex(at)}: {shown}");
                return false;
            }

            if (found.Width == width && found.Height == height)
            {
                continue;
            }

            pushes[0] = Push;
            BinaryPrimitives.WriteInt32LittleEndian(pushes[1..], height);
            pushes[5] = Push;
            BinaryPrimitives.WriteInt32LittleEndian(pushes[6..], width);
            bool written = memory.Write(at, pushes);
            log(string.Create(CultureInfo.InvariantCulture, $"screen: {(written ? "set" : "refused: could not set")} {name} at {Hex(at)} from {found} to {width}x{height}"));
            if (!written)
            {
                return false;
            }
        }

        return true;
    }

    /// <summary>
    /// Reads a drawing area's size where its two pushes hold a known size.
    /// </summary>
    /// <param name="at">Where the pushes lie.</param>
    /// <returns>The size; <see langword="null"/> for unknown bytes.</returns>
    private ScreenSize? ReadArea(nint at)
    {
        Span<byte> bytes = stackalloc byte[AreaLength];
        if (!memory.Read(at, bytes) || bytes[0] != Push || bytes[5] != Push)
        {
            return null;
        }

        int height = BinaryPrimitives.ReadInt32LittleEndian(bytes[1..]);
        int width = BinaryPrimitives.ReadInt32LittleEndian(bytes[6..]);
        return KnownArea(width, height) ? new ScreenSize(width, height) : null;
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
