//----------------------------------------------------------------
//  GamePicturesTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-10: Created
//
//----------------------------------------------------------------

using System;
using System.Runtime.InteropServices;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Topics;
using MGQParadox.ModFramework.Ui.Pictures;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers the greying of a game picture in place: a Bitmap laid out in memory as RGSS3 keeps one,
/// its rows from the bottom up, greyed at its own pixels and at the game's pixels of a Bitmap drawn
/// larger, a disposed one left alone, and the pixels JoiPlay's scripts hand over.
/// </summary>
public sealed unsafe class GamePicturesTests : IDisposable
{
    /// <summary>
    /// Opaque red.
    /// </summary>
    private const uint Red = 0xFFFF0000;

    /// <summary>
    /// Opaque light blue.
    /// </summary>
    private const uint Blue = 0xFF5AC8FA;

    /// <summary>
    /// A red that is wholly see-through.
    /// </summary>
    private const uint Hidden = 0x00FF0000;

    /// <summary>
    /// Opaque black.
    /// </summary>
    private const uint Black = 0xFF000000;

    /// <summary>
    /// The Bitmap's Ruby object, its data and its picture, each with the address of the next.
    /// </summary>
    private readonly nint[] _steps = new nint[3];

    /// <summary>
    /// The Bitmap's pixels: 3 across, 2 down, the bottom row first.
    /// </summary>
    private readonly uint* _pixels = (uint*)NativeMemory.Alloc(6 * sizeof(uint));

    /// <summary>
    /// Lays the Bitmap out: its top row red, blue and hidden, its bottom row black.
    /// </summary>
    public GamePicturesTests()
    {
        for (int at = 0; at < _steps.Length; at++)
        {
            _steps[at] = (nint)NativeMemory.AllocZeroed(32);
        }

        Link(_steps[0], GamePictures.DataAt, _steps[1]);
        Link(_steps[1], GamePictures.PictureAt, _steps[2]);
        Link(_steps[2], GamePictures.PixelsAt, (nint)_pixels);
        new Span<uint>(_pixels, 6).Fill(Black);
        _pixels[3] = Red;
        _pixels[4] = Blue;
        _pixels[5] = Hidden;
    }

    /// <summary>
    /// Asserts that the Bitmap greys at its own pixels, each on its own, rows from the bottom up as
    /// RGSS3 keeps them, the hidden pixel kept.
    /// </summary>
    [Fact]
    public void Bitmap_GreysAtItsOwnPixels()
    {
        Assert.True(Grey(RubyNil.Value, RubyNil.Value).AsBool());

        Assert.Equal([0xFF101010u, 0xFF101010u, 0xFF101010u, 0xFF373737u, 0xFF676767u, Hidden], Pixels());
    }

    /// <summary>
    /// Asserts that a Bitmap drawn larger than the game's pixels greys as the scripts' get_pixel and
    /// set_pixel see it: two of the game's pixels across, the first read from the blue and filling
    /// two columns of both rows, the second read from the hidden pixel and left alone.
    /// </summary>
    [Fact]
    public void LargerBitmap_GreysAtTheGamesPixels()
    {
        Assert.True(Grey(new RubyArray { 1, 0, 2, 2, 2, 1 }, new RubyArray { 0, 0, 2 }).AsBool());

        Assert.Equal([0xFF676767u, 0xFF676767u, Black, 0xFF676767u, 0xFF676767u, Hidden], Pixels());
    }

    /// <summary>
    /// Asserts that a Bitmap drawn smaller than the game's pixels, whose last game's pixels start at
    /// its edge, greys the top row inside it and cuts the rest, as fill_rect cuts them.
    /// </summary>
    [Fact]
    public void SmallerBitmap_CutsThePixelPastItsEdge()
    {
        Assert.True(Grey(new RubyArray { 1, 0, 2, 2, 3, 1 }, new RubyArray { 0, 0, 1, 0, 2, 1 }).AsBool());

        Assert.Equal([Black, Black, Black, 0xFF676767u, 0xFF676767u, Hidden], Pixels());
    }

    /// <summary>
    /// Asserts that a disposed Bitmap, whose data is gone, answers false and keeps its pixels, and
    /// that a game's pixel outside the Bitmap is refused before anything is written.
    /// </summary>
    [Fact]
    public void DisposedOrOutside_ChangesNothing()
    {
        var ui = new UiContext();
        PictureTopics.Register(ui.Context);

        RubyHash? outside = ui.Call(PictureTopics.GreyTopic, Request(new RubyArray { 3, 0, 1 }, new RubyArray { 0, 0, 2 }));
        Link(_steps[0], GamePictures.DataAt, 0);

        Assert.False(outside!["ok"].AsBool());
        Assert.False(Grey(RubyNil.Value, RubyNil.Value).AsBool());
        Assert.Equal([Black, Black, Black, Red, Blue, Hidden], Pixels());
    }

    /// <summary>
    /// Asserts that the pixels JoiPlay's scripts read with the engine's own calls come back greyed as
    /// a Bitmap's do.
    /// </summary>
    [Fact]
    public void HandedPixels_ComeBackGreyed()
    {
        var ui = new UiContext();
        PictureTopics.Register(ui.Context);
        byte[] given = MemoryMarshal.AsBytes(new uint[] { Red, Hidden }.AsSpan()).ToArray();

        RubyValue answer = ui.Value(PictureTopics.GreyTopic, new RubyHash { { "pixels", RubyString.Binary(given) }, { "back", Back() } });

        Assert.Equal([0xFF373737u, Hidden], MemoryMarshal.Cast<byte, uint>(answer.AsBytes().Span).ToArray());
    }

    /// <summary>
    /// Frees the Bitmap's memory.
    /// </summary>
    public void Dispose()
    {
        foreach (nint step in _steps)
        {
            NativeMemory.Free((void*)step);
        }

        NativeMemory.Free(_pixels);
    }

    /// <summary>
    /// Writes the address of the next step into a step.
    /// </summary>
    /// <param name="step">The step.</param>
    /// <param name="offset">The byte that holds the address.</param>
    /// <param name="next">The next step, 0 for none.</param>
    private static void Link(nint step, int offset, nint next) => *(nint*)(step + offset) = next;

    /// <summary>
    /// Writes Monarch's dark back as the scripts send it.
    /// </summary>
    /// <returns>[r, g, b].</returns>
    private static RubyArray Back() => new() { 32, 32, 40 };

    /// <summary>
    /// Greys the Bitmap through the topic as the scripts ask.
    /// </summary>
    /// <param name="across">The game's pixels across, or nil.</param>
    /// <param name="down">The game's pixels down, or nil.</param>
    /// <returns>The topic's value.</returns>
    private RubyValue Grey(RubyValue across, RubyValue down)
    {
        var ui = new UiContext();
        PictureTopics.Register(ui.Context);
        return ui.Value(PictureTopics.GreyTopic, Request(across, down));
    }

    /// <summary>
    /// Writes the request that greys the Bitmap.
    /// </summary>
    /// <param name="across">The game's pixels across, or nil.</param>
    /// <param name="down">The game's pixels down, or nil.</param>
    /// <returns>The request.</returns>
    private RubyHash Request(RubyValue across, RubyValue down) => new()
    {
        { "bitmap", (long)_steps[0] },
        { "size", new RubyArray { 3, 2 } },
        { "back", Back() },
        { "across", across },
        { "down", down },
    };

    /// <summary>
    /// Reads the Bitmap's pixels as memory holds them.
    /// </summary>
    /// <returns>The bottom row, then the top row.</returns>
    private uint[] Pixels() => new Span<uint>(_pixels, 6).ToArray();
}
