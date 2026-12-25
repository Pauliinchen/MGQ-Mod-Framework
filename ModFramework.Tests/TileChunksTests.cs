//----------------------------------------------------------------
//  TileChunksTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-25: Checked the copies carried out on a chunk's pictures
//      Paulinchen  2026-12-02: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Screen;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers how a chunk of the map's tiles draws, as the framework's tilemap asks for it.
/// </summary>
public sealed class TileChunksTests
{
    /// <summary>The test map's width and height in tiles.</summary>
    private const int Width = 9, Height = 7;

    /// <summary>The tile side of the game's map grid.</summary>
    private const int Tile = 32;

    /// <summary>
    /// The SHA-256 of the copies the scripts' tilemap drew for the test map before the drawing moved
    /// here, square by square at the factors 1, 0.5, 0.75, 2.25 and 1.40625.
    /// </summary>
    private const string OldRedraw = "3458c39e300caf4793eb974183c0f2dded3644449377f13819e498c8ad013b8d";

    /// <summary>
    /// Asserts that a chunk of a map with every kind of tile (water, waterfalls, floors, counters,
    /// walls, wall tops, whole tiles above the characters, shadows and flashes) draws the very copies
    /// the scripts' whole redraw drew, at the factor 1 and at factors that round the pieces' edges.
    /// </summary>
    [Fact]
    public void Chunk_DrawsAsTheOldWholeRedraw()
    {
        var lines = new List<string>();
        foreach ((string name, double factor) in new[] { ("1", 1), ("0.5", 0.5), ("0.75", 0.75), ("2.25", 2.25), ("1.40625", 1.40625) })
        {
            int[] edges = Edges(factor);
            ChunkPlan plan = TileChunks.Plan(new TileShapes(Tile), edges, Flags(), Present(), Squares(), Width, Height, 0, 0, null);
            lines.Add($"factor {name}");
            lines.AddRange(Canonical(plan, edges[Tile]));
            lines.AddRange(plan.Moving.Select(square => (square % Width, square / Width)).Order().Select(square => $"slow {square.Item1} {square.Item2}"));
        }

        string hash = Convert.ToHexStringLower(SHA256.HashData(Encoding.UTF8.GetBytes(string.Join("\n", lines) + "\n")));
        Assert.Equal(OldRedraw, hash);
    }

    /// <summary>
    /// Asserts that at the next frame of the animation only the squares that move are drawn anew,
    /// each from its next frame on the sheet, as the scripts ask through the topic and read its
    /// copies as bytes; and that a missing sheet leaves its tiles out and counts them.
    /// </summary>
    [Fact]
    public void Chunk_DrawsTheMovingSquaresAtTheNextFrame()
    {
        int[] edges = Edges(0.5);
        bool[] present = Present();
        ChunkPlan whole = TileChunks.Plan(new TileShapes(Tile), edges, Flags(), present, Squares(), Width, Height, 0, 0, null);
        ChunkPlan next = TileChunks.Plan(new TileShapes(Tile), edges, Flags(), present, Squares(), Width, Height, 1, 1, whole.Moving);

        int side = edges[Tile];
        var drawn = next.Copies.Select(copy => (copy.Y / side * Width) + (copy.X / side)).Distinct().Order().ToList();
        Assert.Equal(whole.Moving.Order(), drawn);
        Assert.NotEqual(whole.Copies.Where(copy => whole.Moving.Contains((copy.Y / side * Width) + (copy.X / side))).Select(copy => copy.SourceX + copy.SourceY),
                        next.Copies.Select(copy => copy.SourceX + copy.SourceY));

        var ui = new UiContext();
        TileChunks.Register(ui.Context);
        byte[] squares = new byte[Squares().Length * 2];
        Buffer.BlockCopy(Squares(), 0, squares, 0, squares.Length);
        byte[] flags = new byte[Flags().Length * 2];
        Buffer.BlockCopy(Flags(), 0, flags, 0, flags.Length);
        var request = new RubyArray
        {
            Tile,
            new RubyArray(edges.Select(edge => (RubyValue)edge)),
            RubyString.Binary(flags),
            new RubyArray(present.Select(sheet => (RubyValue)sheet)),
            RubyString.Binary(squares),
            Width,
            Height,
            1,
            1,
            new RubyArray(whole.Moving.Select(square => (RubyValue)square)),
        };
        byte[] answered = ui.Value(TileChunks.Topic, request).AsArray()[0].AsBytes().ToArray();
        Assert.Equal(next.Copies.SelectMany(copy => new[] { copy.Layer, copy.Source, copy.SourceX, copy.SourceY, copy.SourceWidth, copy.SourceHeight, copy.X, copy.Y, copy.Width, copy.Height }),
                     Enumerable.Range(0, answered.Length / 2).Select(index => (int)BitConverter.ToInt16(answered, index * 2)));

        present[0] = false;
        ChunkPlan noWater = TileChunks.Plan(new TileShapes(Tile), edges, Flags(), present, Squares(), Width, Height, 0, 0, null);
        Assert.DoesNotContain(noWater.Copies, copy => copy.Source == 0);
        Assert.True(noWater.Missing[0] > 0);
    }

    /// <summary>
    /// Asserts that a plan's copies go onto the chunk's picture as the scripts ask: a piece of a sheet
    /// stretched by a half to its nearest pixels, the shadow blended over a part of it, a piece whose
    /// second column lies beyond its sheet cut there, one of a sheet that is not there left out; and
    /// that nothing is drawn once a picture's pixels are gone.
    /// </summary>
    [Fact]
    public void Chunk_CarriesTheCopiesOutOnItsPicture()
    {
        using var bitmaps = new LaidBitmaps();
        nint sheet = bitmaps.Lay(4, 2, (x, y) => 0xFF000000 + (uint)((y * 4) + x + 1) * 0x10);
        nint shadow = bitmaps.Lay(4, 4, (_, _) => 0x80000000);
        nint ground = bitmaps.Lay(4, 4, (_, _) => 0);
        short[] copies =
        [
            TileChunks.Ground, 5, 2, 0, 2, 2, 0, 0, 3, 3,
            TileChunks.Ground, TileChunks.Shadow, 0, 0, 2, 1, 1, 0, 2, 1,
            TileChunks.Ground, 5, 3, 0, 2, 1, 0, 3, 2, 1,
            TileChunks.Ground, 6, 0, 0, 4, 4, 0, 0, 4, 4,
        ];
        RubyArray Request(nint picture) => new()
        {
            RubyString.Binary(MemoryMarshal.AsBytes(copies.AsSpan()).ToArray()),
            new RubyArray { RubyNil.Value, RubyNil.Value, RubyNil.Value, (long)picture, RubyNil.Value },
            4,
            new RubyArray(Enumerable.Range(0, 10).Select(source => source switch
            {
                5 => new RubyArray { (long)sheet, 4, 2 },
                TileChunks.Shadow => new RubyArray { (long)shadow, 4, 4 },
                _ => (RubyValue)RubyNil.Value,
            })),
        };
        var ui = new UiContext();
        TileChunks.Register(ui.Context);

        Assert.True(ui.Value(TileChunks.DrawTopic, Request(ground)).AsBool());
        uint[,] read = LaidBitmaps.Read(ground, 4, 4);
        uint[,] expected =
        {
            { 0xFF000030, 0xFF000017, 0xFF00001F, 0 },
            { 0xFF000030, 0xFF000030, 0xFF000040, 0 },
            { 0xFF000070, 0xFF000070, 0xFF000080, 0 },
            { 0xFF000040, 0, 0, 0 },
        };
        for (int y = 0; y < 4; y++)
        {
            Assert.Equal(Enumerable.Range(0, 4).Select(x => expected[y, x]), Enumerable.Range(0, 4).Select(x => read[x, y]));
        }

        Assert.False(ui.Value(TileChunks.DrawTopic, Request(0)).AsBool());
    }

    /// <summary>
    /// Writes the copies of a chunk one per line, by square and picture in their order of drawing,
    /// each box from the square's corner.
    /// </summary>
    /// <param name="plan">The chunk's plan.</param>
    /// <param name="side">A square's side on the chunk.</param>
    /// <returns>The lines.</returns>
    private static IEnumerable<string> Canonical(ChunkPlan plan, int side)
    {
        string[] layers = ["water0", "water1", "water2", "ground", "above"];
        var entries = new List<(string Key, string Line)>();
        foreach (ChunkCopy copy in plan.Copies)
        {
            int column = copy.X / side, row = copy.Y / side;
            string key = $"{layers[copy.Layer]} {column} {row}";
            string source = copy.Source == TileChunks.Shadow ? "shadow" : copy.Source.ToString(CultureInfo.InvariantCulture);
            entries.Add((key, $"{key} {source} {copy.SourceX} {copy.SourceY} {copy.SourceWidth} {copy.SourceHeight} {copy.X - (column * side)} {copy.Y - (row * side)} {copy.Width} {copy.Height}"));
        }

        foreach (ChunkFlash flash in plan.Flashes)
        {
            string key = $"flash {flash.Square % Width} {flash.Square / Width}";
            entries.Add((key, $"{key} fill {flash.Red} {flash.Green} {flash.Blue} 0 0 {side} {side}"));
        }

        return entries.GroupBy(entry => entry.Key).OrderBy(group => group.Key, StringComparer.Ordinal).SelectMany(group => group.Select(entry => entry.Line));
    }

    /// <summary>
    /// Tells the canvas' pixel of each of a tile's pixels at a factor, as the scripts' Layer.real.
    /// </summary>
    /// <param name="factor">The factor.</param>
    /// <returns>The edges.</returns>
    private static int[] Edges(double factor) =>
        [.. Enumerable.Range(0, Tile + 1).Select(pixel => (int)Math.Round(pixel * factor, MidpointRounding.AwayFromZero))];

    /// <summary>
    /// Tells the test tileset's flags: every 7th id above the characters, every 5th a counter.
    /// </summary>
    /// <returns>The flags by id.</returns>
    private static short[] Flags() =>
        [.. Enumerable.Range(0, 8192).Select(id => (short)((id % 7 == 0 ? 0x10 : 0) | (id % 5 == 0 ? 0x80 : 0) | (id % 11 == 0 ? 0x01 : 0)))];

    /// <summary>
    /// Tells that every sheet is there.
    /// </summary>
    /// <returns>Whether each of the 9 sheets is.</returns>
    private static bool[] Present() => [.. Enumerable.Repeat(true, 9)];

    /// <summary>
    /// Tells the test map's squares as the scripts send a chunk of the whole map: the row above the
    /// first, which the map repeats, then every row.
    /// </summary>
    /// <returns>The squares' values.</returns>
    private static short[] Squares()
    {
        int[] ground =
        [
            A1(0, 0), A1(0, 5), A1(2, 46), A1(5, 1), A1(7, 3), A2(0, 0), A2(3, 20), A2(9, 33), A2(1, 47),
            A3(0, 0), A3(2, 9), A3(4, 15), A3(1, 30), A4(0, 7), A4(8, 12), A4(17, 40), A4(9, 3), 1536 + 5, 1536 + 77, 0,
        ];
        int[] middle = [0, 0, 5, 300, A1(0, 10), 0, 777, 0, A2(2, 24), 0, 9000, 1600];
        int[] top = [0, 0, 0, 260, 0, 1100, 0, 17];
        var values = new List<short>();
        for (int row = -1; row < Height; row++)
        {
            int y = (row + Height) % Height;
            for (int x = 0; x < Width; x++)
            {
                int index = x + (y * Width);
                int flash = ((x * 3) + y) % 4 == 0 ? ((x * 0x123) + (y * 0x45)) & 0xFFF : 0;
                values.AddRange([(short)ground[index % ground.Length], (short)middle[index * 5 % middle.Length], (short)top[index * 3 % top.Length],
                                 (short)((index * 7 % 16) + (index % 3 << 8)), (short)flash]);
            }
        }

        return [.. values];
    }

    /// <summary>Tells an A1 tile id.</summary>
    /// <param name="kind">Its kind.</param>
    /// <param name="shape">Its shape.</param>
    /// <returns>The id.</returns>
    private static int A1(int kind, int shape) => 2048 + (kind * 48) + shape;

    /// <summary>Tells an A2 tile id.</summary>
    /// <param name="kind">Its kind.</param>
    /// <param name="shape">Its shape.</param>
    /// <returns>The id.</returns>
    private static int A2(int kind, int shape) => 2816 + (kind * 48) + shape;

    /// <summary>Tells an A3 tile id.</summary>
    /// <param name="kind">Its kind.</param>
    /// <param name="shape">Its shape.</param>
    /// <returns>The id.</returns>
    private static int A3(int kind, int shape) => 4352 + (kind * 48) + shape;

    /// <summary>Tells an A4 tile id.</summary>
    /// <param name="kind">Its kind.</param>
    /// <param name="shape">Its shape.</param>
    /// <returns>The id.</returns>
    private static int A4(int kind, int shape) => 5888 + (kind * 48) + shape;
}
