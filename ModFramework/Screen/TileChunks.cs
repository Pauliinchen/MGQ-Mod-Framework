//----------------------------------------------------------------
//  TileChunks.cs
//
//  Changelog:
//      Paulinchen  2026-12-25: Drew a chunk's copies in one pass
//      Paulinchen  2026-12-02: Created
//
//----------------------------------------------------------------

using System;
using System.Buffers.Binary;
using System.Collections.Generic;
using System.Linq;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Ui.Pictures;

namespace MGQParadox.ModFramework.Screen;

/// <summary>
/// One copy of a tile chunk: the picture it goes on, the source (a tileset sheet, or the shadow) and
/// the boxes on both, the source's in its own pixels, the target's in the chunk's.
/// </summary>
/// <param name="Layer">The chunk's picture: <see cref="TileChunks.FirstWater"/> and the next two for the water's frames, <see cref="TileChunks.Ground"/> or <see cref="TileChunks.Above"/>.</param>
/// <param name="Source">The sheet's place in Tilemap#bitmaps, or <see cref="TileChunks.Shadow"/>.</param>
/// <param name="SourceX">The box's left on the source.</param>
/// <param name="SourceY">Its top.</param>
/// <param name="SourceWidth">Its width.</param>
/// <param name="SourceHeight">Its height.</param>
/// <param name="X">The box's left on the chunk.</param>
/// <param name="Y">Its top.</param>
/// <param name="Width">Its width.</param>
/// <param name="Height">Its height.</param>
internal readonly record struct ChunkCopy(int Layer, int Source, int SourceX, int SourceY, int SourceWidth, int SourceHeight, int X, int Y, int Width, int Height);

/// <summary>
/// A square's flash, the color it flashes in.
/// </summary>
/// <param name="Square">The square, row by row in the chunk.</param>
/// <param name="Red">The red, 0 to 255.</param>
/// <param name="Green">The green.</param>
/// <param name="Blue">The blue.</param>
internal readonly record struct ChunkFlash(int Square, int Red, int Green, int Blue);

/// <summary>
/// How a chunk of the map's tiles draws: its copies, its flashes, the squares whose tiles move
/// outside the water's own pictures, the tile ids that draw nothing and the tiles each missing sheet
/// left out.
/// </summary>
/// <param name="Copies">The copies, in the order they draw.</param>
/// <param name="Flashes">The flashes.</param>
/// <param name="Moving">The squares that draw anew at each frame of the animation.</param>
/// <param name="Blank">The tile ids that draw nothing.</param>
/// <param name="Missing">The tiles left out by sheet.</param>
internal sealed record ChunkPlan(IReadOnlyList<ChunkCopy> Copies, IReadOnlyList<ChunkFlash> Flashes, IReadOnlyList<int> Moving, IReadOnlyList<int> Blank, int[] Missing);

/// <summary>
/// The map's tiles of a chunk as they stack in the engine's Tilemap: two layers, the shadow, the
/// fronts of counters reaching in from above, the third layer and the flash; water drawn first in a
/// square goes onto each of the water's frame pictures. The scripts make the pictures a plan draws
/// on, and <see cref="DrawTopic"/> carries its copies out on them as the game's own blt would.
/// </summary>
internal static unsafe class TileChunks
{
    /// <summary>
    /// The topic that plans a chunk: [tile side, [the canvas' pixel of each of the tile's pixels 0 to
    /// the side], the tileset's flags (2 bytes an id, little-endian), [whether each of the 9 sheets is
    /// there], the squares (rows + 1 rows of columns, the first the row above the chunk; 5 values of 2
    /// bytes each: the three tile layers, the shadow and region layer and the flash color), columns,
    /// rows, the water's frame, the waterfalls' frame, [squares to draw] or nil for all]; answers
    /// [copies (10 whole numbers of 2 bytes each, little-endian: layer, source, its box, the chunk's
    /// box), flashes (4 each: square, red, green, blue), [the squares that move], [the tile ids that
    /// draw nothing], [the tiles left out by sheet], [the layers the copies go on]].
    /// </summary>
    /// <remarks>
    /// The copies and flashes cross as bytes, since Marshal reads a list of thousands of numbers one by
    /// one in the game's Ruby, where unpack reads them at once.
    /// </remarks>
    public const string Topic = "screen.tile_chunk";

    /// <summary>
    /// The topic that carries a plan's copies out: [the copies as <see cref="Topic"/> answers them,
    /// [each layer's picture: its object_id * 2, nil for one no copy goes on], the pictures' side in
    /// pixels, [each source: [its object_id * 2, its width, its height], nil for one that is not
    /// there]]; answers whether every picture's and source's pixels were found. A copy from a source
    /// that is not there is left out.
    /// </summary>
    public const string DrawTopic = "screen.tile_chunk_draw";

    /// <summary>The first of the three pictures of the water's frames.</summary>
    public const int FirstWater = 0;

    /// <summary>The picture of the tiles below the characters.</summary>
    public const int Ground = 3;

    /// <summary>The picture of the tiles above the characters.</summary>
    public const int Above = 4;

    /// <summary>The source that is the shadow, after the 9 sheets.</summary>
    public const int Shadow = 9;

    /// <summary>The water's frames, each with a picture of its own.</summary>
    private const int WaterFrames = 3;

    /// <summary>The engine's tileset sheets.</summary>
    private const int Sheets = 9;

    /// <summary>The values of a square: the three tile layers, the shadow and region layer and the flash.</summary>
    private const int Values = 5;

    /// <summary>The tile layers.</summary>
    private const int TileLayers = 3;

    /// <summary>The value of the shadow and region layer and the one of the flash.</summary>
    private const int ShadowValue = 3, FlashValue = 4;

    /// <summary>The layer the shadow is drawn after.</summary>
    private const int ShadowAfter = 1;

    /// <summary>The bits of the shadow in its layer, a bit per quarter.</summary>
    private const int ShadowBits = 0x0F;

    /// <summary>The bits of a flash color per channel and a channel's largest value.</summary>
    private const int FlashBits = 4, FlashMax = 15;

    /// <summary>The whole numbers of a copy in the answer.</summary>
    private const int CopySize = 10;

    /// <summary>The shapes by tile side.</summary>
    private static readonly Dictionary<int, TileShapes> ShapesBySide = [];

    /// <summary>
    /// Registers the topic on a context.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    public static void Register(BridgeContext context)
    {
        ArgumentNullException.ThrowIfNull(context);
        context.Register(Topic, (_, request) => Answer(request.AsArray()));
        context.Register(DrawTopic, (_, request) =>
        {
            RubyArray values = request.AsArray();
            return Draw(Shorts(values[0].AsBytes().Span), values[1].AsArray(), values[2].AsInt(), values[3].AsArray());
        });
    }

    /// <summary>
    /// Carries a plan's copies out.
    /// </summary>
    /// <param name="copies">The copies, <see cref="CopySize"/> whole numbers each.</param>
    /// <param name="layers">The layers' pictures, see <see cref="DrawTopic"/>.</param>
    /// <param name="side">The pictures' side.</param>
    /// <param name="sources">The sources.</param>
    /// <returns>Whether all pixels were found; nothing is drawn else.</returns>
    /// <exception cref="BridgeRequestException">A copy names a picture or a source not handed over.</exception>
    private static bool Draw(short[] copies, RubyArray layers, int side, RubyArray sources)
    {
        uint** pictures = stackalloc uint*[Shadow];
        uint** sheets = stackalloc uint*[Shadow + 1];
        var sizes = new ScreenSize[Shadow + 1];
        if (layers.Count > Shadow || sources.Count > Shadow + 1)
        {
            throw new BridgeRequestException($"{layers.Count} pictures and {sources.Count} sources are more than a chunk has.");
        }

        for (int layer = 0; layer < layers.Count; layer++)
        {
            pictures[layer] = layers[layer].IsNil ? null : GamePictures.Pixels((uint)layers[layer].AsLong(), side, side, true);
            if (pictures[layer] == null && !layers[layer].IsNil)
            {
                return false;
            }
        }

        for (int source = 0; source < sources.Count; source++)
        {
            if (sources[source].IsNil)
            {
                continue;
            }

            RubyArray sheet = sources[source].AsArray();
            sizes[source] = new ScreenSize(sheet[1].AsInt(), sheet[2].AsInt());
            sheets[source] = GamePictures.Pixels((uint)sheet[0].AsLong(), sizes[source].Width, sizes[source].Height, false);
            if (sheets[source] == null)
            {
                return false;
            }
        }

        var size = new ScreenSize(side, side);
        for (int at = 0; at <= copies.Length - CopySize; at += CopySize)
        {
            ReadOnlySpan<short> copy = copies.AsSpan(at, CopySize);
            if (copy[0] < 0 || copy[0] >= layers.Count || pictures[copy[0]] == null || copy[1] < 0 || copy[1] >= sources.Count)
            {
                throw new BridgeRequestException($"A copy goes from the source {copy[1]} onto the picture {copy[0]}, which was not handed over.");
            }

            if (sheets[copy[1]] != null)
            {
                EnginePainter.Copy(pictures[copy[0]], size, new Box(copy[6], copy[7], copy[8], copy[9]), sheets[copy[1]], sizes[copy[1]], new Box(copy[2], copy[3], copy[4], copy[5]));
            }
        }

        return true;
    }

    /// <summary>
    /// Plans a chunk.
    /// </summary>
    /// <param name="shapes">The tile shapes.</param>
    /// <param name="edges">The canvas' pixel of each of a tile's pixels, 0 to the side.</param>
    /// <param name="flags">The tileset's flags by tile id.</param>
    /// <param name="present">Whether each sheet is there.</param>
    /// <param name="squares">The squares' values, see <see cref="Topic"/>.</param>
    /// <param name="columns">The chunk's columns.</param>
    /// <param name="rows">Its rows.</param>
    /// <param name="waterFrame">The water's frame.</param>
    /// <param name="fallFrame">The waterfalls' frame.</param>
    /// <param name="only">The squares to draw, null for all.</param>
    /// <returns>The plan.</returns>
    public static ChunkPlan Plan(TileShapes shapes, int[] edges, ReadOnlySpan<short> flags, bool[] present, ReadOnlySpan<short> squares, int columns, int rows,
                                 int waterFrame, int fallFrame, IReadOnlyList<int>? only)
    {
        var painter = new Painter(shapes, edges, flags, present, waterFrame, fallFrame);
        int count = columns * rows;
        for (int index = 0; index < (only?.Count ?? count); index++)
        {
            int square = only is null ? index : only[index];
            if (square < 0 || square >= count)
            {
                throw new BridgeRequestException($"The chunk has no square {square}.");
            }

            int column = square % columns, row = square / columns;
            painter.Square(square, column * edges[shapes.Tile], row * edges[shapes.Tile], squares.Slice((((row + 1) * columns) + column) * Values, Values),
                           squares.Slice(((row * columns) + column) * Values, Values));
        }

        return painter.Plan();
    }

    /// <summary>
    /// Answers a plan.
    /// </summary>
    /// <param name="request">See <see cref="Topic"/>.</param>
    /// <returns>The answer.</returns>
    /// <exception cref="BridgeRequestException">A value does not fit the others.</exception>
    private static RubyValue Answer(RubyArray request)
    {
        int tile = request[0].AsInt();
        if (tile <= 0 || tile % 4 != 0)
        {
            throw new BridgeRequestException($"A tile's side of {tile} has no quarters.");
        }

        int[] edges = [.. request[1].AsArray().Select(edge => edge.AsInt())];
        bool[] present = [.. request[3].AsArray().Select(sheet => sheet.AsBool())];
        int columns = request[5].AsInt(), rows = request[6].AsInt();
        short[] squares = Shorts(request[4].AsBytes().Span);
        if (edges.Length != tile + 1 || present.Length != Sheets || columns <= 0 || rows <= 0 || squares.Length != (rows + 1) * columns * Values)
        {
            throw new BridgeRequestException($"The edges, sheets or squares do not fit a chunk of {columns}x{rows} tiles of {tile} pixels.");
        }

        List<int>? only = request[9].IsNil ? null : [.. request[9].AsArray().Select(square => square.AsInt())];
        if (!ShapesBySide.TryGetValue(tile, out TileShapes? shapes))
        {
            shapes = new TileShapes(tile);
            ShapesBySide[tile] = shapes;
        }

        ChunkPlan plan = Plan(shapes, edges, Shorts(request[2].AsBytes().Span), present, squares, columns, rows, request[7].AsInt(), request[8].AsInt(), only);
        var copies = new List<int>(plan.Copies.Count * CopySize);
        foreach (ChunkCopy copy in plan.Copies)
        {
            copies.AddRange([copy.Layer, copy.Source, copy.SourceX, copy.SourceY, copy.SourceWidth, copy.SourceHeight, copy.X, copy.Y, copy.Width, copy.Height]);
        }

        var flashes = new List<int>(plan.Flashes.Count * 4);
        foreach (ChunkFlash flash in plan.Flashes)
        {
            flashes.AddRange([flash.Square, flash.Red, flash.Green, flash.Blue]);
        }

        return new RubyArray
        {
            RubyString.Binary(Bytes(copies)),
            RubyString.Binary(Bytes(flashes)),
            new RubyArray(plan.Moving.Select(square => (RubyValue)square)),
            new RubyArray(plan.Blank.Select(id => (RubyValue)id)),
            new RubyArray(plan.Missing.Select(tiles => (RubyValue)tiles)),
            new RubyArray(plan.Copies.Select(copy => copy.Layer).Distinct().Select(layer => (RubyValue)layer)),
        };
    }

    /// <summary>
    /// Writes whole numbers as 2-byte little-endian ones.
    /// </summary>
    /// <param name="values">The numbers, each within 2 bytes.</param>
    /// <returns>The bytes.</returns>
    private static byte[] Bytes(List<int> values)
    {
        var bytes = new byte[values.Count * 2];
        for (int index = 0; index < values.Count; index++)
        {
            BinaryPrimitives.WriteInt16LittleEndian(bytes.AsSpan(index * 2, 2), checked((short)values[index]));
        }

        return bytes;
    }

    /// <summary>
    /// Reads 2-byte little-endian whole numbers.
    /// </summary>
    /// <param name="bytes">The bytes.</param>
    /// <returns>The numbers.</returns>
    private static short[] Shorts(ReadOnlySpan<byte> bytes)
    {
        var values = new short[bytes.Length / 2];
        for (int index = 0; index < values.Length; index++)
        {
            values[index] = BinaryPrimitives.ReadInt16LittleEndian(bytes.Slice(index * 2, 2));
        }

        return values;
    }

    /// <summary>
    /// Draws the squares of one chunk into copies.
    /// </summary>
    private sealed class Painter
    {
        /// <summary>The tile shapes.</summary>
        private readonly TileShapes shapes;

        /// <summary>The canvas' pixel of each of a tile's pixels.</summary>
        private readonly int[] edges;

        /// <summary>The tileset's flags by tile id.</summary>
        private readonly short[] flags;

        /// <summary>Whether each sheet is there.</summary>
        private readonly bool[] present;

        /// <summary>The water's frame and the waterfalls'.</summary>
        private readonly int waterFrame, fallFrame;

        /// <summary>The copies so far.</summary>
        private readonly List<ChunkCopy> copies = [];

        /// <summary>The flashes so far.</summary>
        private readonly List<ChunkFlash> flashes = [];

        /// <summary>The squares that move so far.</summary>
        private readonly List<int> moving = [];

        /// <summary>The tile ids that drew nothing so far.</summary>
        private readonly SortedSet<int> blank = [];

        /// <summary>The tiles left out so far by sheet.</summary>
        private readonly int[] missing = new int[Sheets];

        /// <summary>The square drawn now: its left and top on the chunk.</summary>
        private int left, top;

        /// <summary>
        /// Takes what every square draws from.
        /// </summary>
        /// <param name="shapes">The tile shapes.</param>
        /// <param name="edges">The canvas' pixel of each of a tile's pixels.</param>
        /// <param name="flags">The tileset's flags.</param>
        /// <param name="present">Whether each sheet is there.</param>
        /// <param name="waterFrame">The water's frame.</param>
        /// <param name="fallFrame">The waterfalls' frame.</param>
        public Painter(TileShapes shapes, int[] edges, ReadOnlySpan<short> flags, bool[] present, int waterFrame, int fallFrame)
        {
            this.shapes = shapes;
            this.edges = edges;
            this.flags = flags.ToArray();
            this.present = present;
            this.waterFrame = waterFrame;
            this.fallFrame = fallFrame;
        }

        /// <summary>
        /// Draws a square as the engine stacks it.
        /// </summary>
        /// <param name="square">The square, row by row in the chunk.</param>
        /// <param name="x">Its left on the chunk.</param>
        /// <param name="y">Its top.</param>
        /// <param name="values">Its values.</param>
        /// <param name="above">The values of the square above it.</param>
        public void Square(int square, int x, int y, ReadOnlySpan<short> values, ReadOnlySpan<short> above)
        {
            left = x;
            top = y;
            Span<int> ids = [values[0], values[1], values[2]];
            int water = WaterLayers(ids);
            bool moves = false;
            for (int z = 0; z < TileLayers; z++)
            {
                if (z == ShadowAfter + 1)
                {
                    DrawShadow(values[ShadowValue] & ShadowBits);
                    for (int under = 0; under < z; under++)
                    {
                        if (Shape(above[under]) is { } reaching && shapes.ReachesBelow(reaching))
                        {
                            DrawFront(reaching);
                        }
                    }
                }

                if (Shape(ids[z]) is not { } shape)
                {
                    continue;
                }

                if (z < water)
                {
                    for (int frame = 0; frame < WaterFrames; frame++)
                    {
                        DrawTile(FirstWater + frame, shape, frame, 0);
                    }
                }
                else
                {
                    DrawTile(shape.Star ? Above : Ground, shape, waterFrame, fallFrame);
                    moves |= shape.Animation != TileAnimation.None;
                }
            }

            int color = (ushort)values[FlashValue];
            if (color != 0)
            {
                flashes.Add(new ChunkFlash(square, Channel(color, 2), Channel(color, 1), Channel(color, 0)));
            }

            if (moves)
            {
                moving.Add(square);
            }
        }

        /// <summary>
        /// Hands out the plan drawn so far.
        /// </summary>
        /// <returns>The plan.</returns>
        public ChunkPlan Plan() => new([.. copies], [.. flashes], [.. moving], [.. blank], missing);

        /// <summary>
        /// Tells a flash color's channel at the canvas' depth.
        /// </summary>
        /// <param name="color">The color, 4 bits a channel.</param>
        /// <param name="shift">The channel: 2 red, 1 green, 0 blue.</param>
        /// <returns>The channel, 0 to 255.</returns>
        private static int Channel(int color, int shift) => ((color >> (shift * FlashBits)) & FlashMax) * 255 / FlashMax;

        /// <summary>
        /// Tells how a tile draws, noting an id that draws nothing.
        /// </summary>
        /// <param name="id">The tile id.</param>
        /// <returns>How it draws, null for nothing.</returns>
        private TileShape? Shape(int id)
        {
            if (id <= 0 || id >= TileShapes.IdEnd)
            {
                return null;
            }

            TileShape? shape = shapes.Shape(id, id < flags.Length ? flags[id] : 0);
            if (shape is null)
            {
                blank.Add(id);
            }

            return shape;
        }

        /// <summary>
        /// Tells how many layers from the bottom go onto the water's pictures: those under the shadow
        /// that hold water or nothing.
        /// </summary>
        /// <param name="ids">The square's tile ids by layer.</param>
        /// <returns>The layers.</returns>
        private int WaterLayers(ReadOnlySpan<int> ids)
        {
            int count = 0;
            for (int z = 0; z <= ShadowAfter; z++)
            {
                TileShape? shape = Shape(ids[z]);
                if (shape is not null && shape.Animation != TileAnimation.Water)
                {
                    break;
                }

                if (shape is not null)
                {
                    count = z + 1;
                }
            }

            return count;
        }

        /// <summary>
        /// Draws a tile into the square, cut to the square.
        /// </summary>
        /// <param name="layer">The picture.</param>
        /// <param name="shape">The tile.</param>
        /// <param name="water">The water's frame.</param>
        /// <param name="fall">The waterfalls' frame.</param>
        private void DrawTile(int layer, TileShape shape, int water, int fall)
        {
            if (!present[shape.Sheet])
            {
                missing[shape.Sheet]++;
                return;
            }

            int shiftX = shape.Animation == TileAnimation.Water ? water * shapes.WaterShift : 0;
            int shiftY = shape.Animation == TileAnimation.Fall ? fall * shapes.FallShift : 0;
            foreach (TilePiece piece in shape.Pieces)
            {
                int height = Math.Min(piece.Height, shapes.Tile - piece.Y);
                Copy(layer, shape.Sheet, piece.SheetX + shiftX, piece.SheetY + shiftY, piece.Width, height, piece.X, piece.Y);
            }
        }

        /// <summary>
        /// Draws the part of a counter's front that reaches into the square below it.
        /// </summary>
        /// <param name="shape">The counter above.</param>
        private void DrawFront(TileShape shape)
        {
            if (!present[shape.Sheet])
            {
                missing[shape.Sheet]++;
                return;
            }

            foreach (TilePiece piece in shape.Pieces)
            {
                if (piece.Y + piece.Height <= shapes.Tile)
                {
                    continue;
                }

                int inside = shapes.Tile - piece.Y;
                Copy(Ground, shape.Sheet, piece.SheetX, piece.SheetY + inside, piece.Width, piece.Height - inside, piece.X, 0);
            }
        }

        /// <summary>
        /// Draws the shadowed quarters of the square, each the shadow's whole quarter cut to the square.
        /// </summary>
        /// <param name="bits">The quarters, bit 1 top left, 2 top right, 4 bottom left, 8 bottom right.</param>
        private void DrawShadow(int bits)
        {
            int side = edges[shapes.Tile], quarter = edges[shapes.Half];
            for (int index = 0; index < 4; index++)
            {
                if ((bits & (1 << index)) == 0)
                {
                    continue;
                }

                int x = edges[index % 2 * shapes.Half], y = edges[index / 2 * shapes.Half];
                int width = Math.Min(quarter, side - x), height = Math.Min(quarter, side - y);
                copies.Add(new ChunkCopy(Ground, Shadow, 0, 0, width, height, left + x, top + y, width, height));
            }
        }

        /// <summary>
        /// Copies a piece of a sheet into the square at the canvas' pixels, by the piece's edges, so the
        /// pieces of a tile meet without gaps.
        /// </summary>
        /// <param name="layer">The picture.</param>
        /// <param name="sheet">The sheet.</param>
        /// <param name="sourceX">The piece's left on the sheet.</param>
        /// <param name="sourceY">Its top.</param>
        /// <param name="width">Its width.</param>
        /// <param name="height">Its height.</param>
        /// <param name="x">Where it goes in the tile, in the game's pixels.</param>
        /// <param name="y">Its top in the tile.</param>
        private void Copy(int layer, int sheet, int sourceX, int sourceY, int width, int height, int x, int y) =>
            copies.Add(new ChunkCopy(layer, sheet, sourceX, sourceY, width, height, left + edges[x], top + edges[y], edges[x + width] - edges[x], edges[y + height] - edges[y]));
    }
}
