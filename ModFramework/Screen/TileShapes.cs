//----------------------------------------------------------------
//  TileShapes.cs
//
//  Changelog:
//      Paulinchen  2026-12-02: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;

namespace MGQParadox.ModFramework.Screen;

/// <summary>
/// How a tile moves: not at all, as water whose frames lie side by side on its sheet, or as a
/// waterfall whose frames lie one under another.
/// </summary>
internal enum TileAnimation
{
    /// <summary>The tile stands still.</summary>
    None,

    /// <summary>The tile moves as water.</summary>
    Water,

    /// <summary>The tile moves as a waterfall.</summary>
    Fall,
}

/// <summary>
/// A piece of a tile: where it lies on its sheet and where it goes in the tile, in the game's pixels.
/// </summary>
/// <param name="SheetX">Its left on the sheet.</param>
/// <param name="SheetY">Its top on the sheet.</param>
/// <param name="Width">Its width.</param>
/// <param name="Height">Its height.</param>
/// <param name="X">Its left in the tile.</param>
/// <param name="Y">Its top in the tile.</param>
internal readonly record struct TilePiece(int SheetX, int SheetY, int Width, int Height, int X, int Y);

/// <summary>
/// How a tile draws: its sheet, its pieces, how it moves and whether it lies above the characters.
/// </summary>
/// <param name="Sheet">Its place in the engine's Tilemap#bitmaps.</param>
/// <param name="Pieces">Its pieces.</param>
/// <param name="Animation">How it moves.</param>
/// <param name="Star">Whether it lies above the characters.</param>
internal sealed record TileShape(int Sheet, IReadOnlyList<TilePiece> Pieces, TileAnimation Animation, bool Star);

/// <summary>
/// The shapes of the tiles a tileset draws from, as the engine's Tilemap of RGSS3 lays them out:
/// where each piece of a tile lies on its sheet and where it goes in the tile, for a tile side the
/// scripts give, since they own the map's grid.
/// </summary>
internal sealed class TileShapes
{
    /// <summary>The sides an autotile is open on, as bits.</summary>
    private const int Left = 1, Top = 2, Right = 4, Bottom = 8;

    /// <summary>The quarters of a tile, as bits.</summary>
    private const int TopLeft = 1, TopRight = 2, BottomLeft = 4, BottomRight = 8;

    /// <summary>The tileset flags of a tile drawn above the characters and of an A2 tile drawn as a counter.</summary>
    private const int StarFlag = 0x10, CounterFlag = 0x80;

    /// <summary>The tile ids where A5, A1, A2, A3 and A4 start; B to E come before A5.</summary>
    private const int A5First = 1536, A1First = 2048, A2First = 2816, A3First = 4352, A4First = 5888;

    /// <summary>The tile id after A5's last.</summary>
    private const int A5End = 1664;

    /// <summary>The tiles of one of B to E.</summary>
    private const int SheetTiles = 256;

    /// <summary>The shapes of one autotile, and the shape drawn as its sheet's first tile.</summary>
    private const int Shapes = 48, IconShape = 47;

    /// <summary>The places of A1 to A5 and of B in Tilemap#bitmaps, C to E following B.</summary>
    private const int A1 = 0, A2 = 1, A3 = 2, A4 = 3, A5 = 4, B = 5;

    /// <summary>The autotile kinds a sheet's row holds.</summary>
    private const int KindsPerRow = 8;

    /// <summary>The A1 kinds from which on every odd one is a waterfall.</summary>
    private const int FirstFallKind = 5;

    /// <summary>The tile id after A4's last, and so after every id that draws.</summary>
    public const int IdEnd = 8192;

    /// <summary>Each quarter's column and row in a tile: top left, top right, bottom left, bottom right.</summary>
    private static readonly (int Column, int Row)[] Quarters = [(0, 0), (1, 0), (0, 1), (1, 1)];

    /// <summary>Each A1 kind's corner on its sheet, in tiles.</summary>
    private static readonly (int Column, int Row)[] A1Origins =
    [
        (0, 0), (0, 3), (6, 0), (6, 3), (8, 0), (14, 0), (8, 3), (14, 3),
        (0, 6), (6, 6), (0, 9), (6, 9), (8, 6), (14, 6), (8, 9), (14, 9),
    ];

    /// <summary>The A1 kinds that do not move.</summary>
    private static readonly int[] A1Still = [2, 3];

    /// <summary>
    /// The rows of the A4 kinds' corners on their sheet, in tiles, by row of kinds: wall tops drawn as
    /// floors, then wall sides, in turn.
    /// </summary>
    private static readonly int[] A4Rows = [0, 3, 5, 8, 10, 13];

    /// <summary>
    /// The floor shapes, each (open sides, inner corners), by shape: closed on every side with inner
    /// corners, open on one side, two, three or all four.
    /// </summary>
    private static readonly (int Sides, int Inner)[] Floors = FloorShapes();

    /// <summary>The shapes found so far by tile id and flags.</summary>
    private readonly Dictionary<(int Id, bool Flag), TileShape?> found = [];

    /// <summary>
    /// Takes the tile side the shapes are laid out for.
    /// </summary>
    /// <param name="tile">The pixels of a tile's side; even.</param>
    public TileShapes(int tile)
    {
        Tile = tile;
        Half = tile / 2;
        CounterDrop = tile / 4;
    }

    /// <summary>Gets the pixels of a tile's side.</summary>
    public int Tile { get; }

    /// <summary>Gets the pixels of a quarter's side; autotiles are drawn by quarters.</summary>
    public int Half { get; }

    /// <summary>Gets how far the front of a counter reaches into the tile below.</summary>
    public int CounterDrop { get; }

    /// <summary>Gets the pixels between two frames of water on the sheet, sideways.</summary>
    public int WaterShift => 2 * Tile;

    /// <summary>Gets the pixels between two frames of a waterfall on the sheet, downward.</summary>
    public int FallShift => Tile;

    /// <summary>
    /// Tells how a tile draws.
    /// </summary>
    /// <param name="id">The tile id.</param>
    /// <param name="flags">Its tileset flags.</param>
    /// <returns>How it draws, null for an id that draws nothing.</returns>
    public TileShape? Shape(int id, int flags)
    {
        bool flag = id < A5End ? (flags & StarFlag) != 0 : (flags & CounterFlag) != 0;
        if (!found.TryGetValue((id, flag), out TileShape? shape))
        {
            shape = Make(id, flag);
            found[(id, flag)] = shape;
        }

        return shape;
    }

    /// <summary>
    /// Tells whether a tile reaches into the tile below, as a counter's front does.
    /// </summary>
    /// <param name="shape">The tile.</param>
    /// <returns>Whether it does.</returns>
    public bool ReachesBelow(TileShape shape)
    {
        foreach (TilePiece piece in shape.Pieces)
        {
            if (piece.Y + piece.Height > Tile)
            {
                return true;
            }
        }

        return false;
    }

    /// <summary>
    /// Makes how a tile draws.
    /// </summary>
    /// <param name="id">The tile id.</param>
    /// <param name="flag">Whether a whole tile lies above the characters, or an A2 tile is a counter.</param>
    /// <returns>How it draws, null for an id that draws nothing.</returns>
    private TileShape? Make(int id, bool flag)
    {
        if (id <= 0 || id >= IdEnd || (id >= SheetTiles * 4 && id < A5First) || (id >= A5End && id < A1First))
        {
            return null;
        }

        return id < A5End ? Whole(id, flag) : Autotile(id, flag);
    }

    /// <summary>
    /// Tells how a whole tile of A5 or B to E draws.
    /// </summary>
    /// <param name="id">The tile id.</param>
    /// <param name="star">Whether it lies above the characters.</param>
    /// <returns>How it draws.</returns>
    private TileShape Whole(int id, bool star)
    {
        int sheet, column, row;
        if (id >= A5First)
        {
            int place = id - A5First;
            (sheet, column, row) = (A5, place % KindsPerRow, place / KindsPerRow);
        }
        else
        {
            int place = id % SheetTiles;
            sheet = B + (id / SheetTiles);
            column = (place % KindsPerRow) + (place / (SheetTiles / 2) * KindsPerRow);
            row = place / KindsPerRow % (SheetTiles / 2 / KindsPerRow);
        }

        return new TileShape(sheet, [new TilePiece(column * Tile, row * Tile, Tile, Tile, 0, 0)], TileAnimation.None, star);
    }

    /// <summary>
    /// Tells how an autotile of A1 to A4 draws.
    /// </summary>
    /// <param name="id">The tile id.</param>
    /// <param name="counter">Whether an A2 tile is drawn as a counter.</param>
    /// <returns>How it draws, null for a shape its kind lacks.</returns>
    private TileShape? Autotile(int id, bool counter)
    {
        int shape = (id - A1First) % Shapes;
        if (id < A2First)
        {
            int kind = (id - A1First) / Shapes;
            (int column, int row) = A1Origins[kind];
            int x = column * Tile, y = row * Tile;
            if (kind >= FirstFallKind && kind % 2 == 1)
            {
                return Fall(x, y, shape);
            }

            return new TileShape(A1, Floor(x, y, shape, false), Array.IndexOf(A1Still, kind) >= 0 ? TileAnimation.None : TileAnimation.Water, false);
        }

        if (id < A3First)
        {
            int kind = (id - A2First) / Shapes;
            return new TileShape(A2, Floor(kind % KindsPerRow * 2 * Tile, kind / KindsPerRow * 3 * Tile, shape, counter), TileAnimation.None, false);
        }

        if (id < A4First)
        {
            int kind = (id - A3First) / Shapes;
            TilePiece[]? pieces = Wall(kind % KindsPerRow * 2 * Tile, kind / KindsPerRow * 2 * Tile, shape);
            return pieces is null ? null : new TileShape(A3, pieces, TileAnimation.None, false);
        }

        int a4Kind = (id - A4First) / Shapes;
        int kindRow = a4Kind / KindsPerRow;
        int left = a4Kind % KindsPerRow * 2 * Tile, top = A4Rows[kindRow] * Tile;
        TilePiece[]? a4Pieces = kindRow % 2 == 0 ? Floor(left, top, shape, false) : Wall(left, top, shape);
        return a4Pieces is null ? null : new TileShape(A4, a4Pieces, TileAnimation.None, false);
    }

    /// <summary>
    /// Tells the pieces of a floor autotile; a counter draws its lower quarters closed and its front
    /// CounterDrop lower, over the tile below.
    /// </summary>
    /// <param name="x">The block's left on the sheet.</param>
    /// <param name="y">Its top.</param>
    /// <param name="shape">The shape.</param>
    /// <param name="counter">Whether it draws as a counter.</param>
    /// <returns>The pieces.</returns>
    private TilePiece[] Floor(int x, int y, int shape, bool counter)
    {
        if (shape == IconShape)
        {
            return Array.ConvertAll(Quarters, quarter => new TilePiece(x + (quarter.Column * Half), y + (quarter.Row * Half), Half, Half, quarter.Column * Half, quarter.Row * Half));
        }

        (int sides, int inner) = Floors[shape];
        var pieces = new List<TilePiece>(6);
        foreach ((int column, int row) in Quarters)
        {
            (int placeColumn, int placeRow) = FloorQuarter(sides, inner, column, row);
            if (counter && row == 1)
            {
                (placeColumn, placeRow) = ((sides & (column == 0 ? Left : Right)) != 0 ? 3 * column : 2 - column, 3);
            }

            pieces.Add(new TilePiece(x + (placeColumn * Half), y + (placeRow * Half), Half, Half, column * Half, row * Half));
        }

        if (counter)
        {
            for (int column = 0; column < 2; column++)
            {
                if ((sides & Bottom) == 0 && (inner & (BottomLeft << column)) == 0)
                {
                    continue;
                }

                (int placeColumn, int placeRow) = FloorQuarter(sides, inner, column, 1);
                pieces.Add(new TilePiece(x + (placeColumn * Half), y + (placeRow * Half), Half, Half, column * Half, Half + CounterDrop));
            }
        }

        return [.. pieces];
    }

    /// <summary>
    /// Tells where a floor quarter lies in its block, in quarters: an inner corner, else the side,
    /// corner or middle its open sides pick, from the side of the block across from it.
    /// </summary>
    /// <param name="sides">The open sides.</param>
    /// <param name="inner">The inner corners.</param>
    /// <param name="column">The quarter's column, 0 or 1.</param>
    /// <param name="row">Its row, 0 or 1.</param>
    /// <returns>Its column and row in the block.</returns>
    private static (int Column, int Row) FloorQuarter(int sides, int inner, int column, int row)
    {
        if ((inner & (1 << ((row * 2) + column))) != 0)
        {
            return (2 + column, row);
        }

        bool across = (sides & (column == 0 ? Left : Right)) != 0;
        bool down = (sides & (row == 0 ? Top : Bottom)) != 0;
        return (across ? 3 * column : 2 - column, down ? 2 + (3 * row) : 4 - row);
    }

    /// <summary>
    /// Tells the pieces of a wall autotile, whose 2x2 tile block holds its sides, corners and middle.
    /// </summary>
    /// <param name="x">The block's left on the sheet.</param>
    /// <param name="y">Its top.</param>
    /// <param name="shape">The shape, its open sides as bits.</param>
    /// <returns>The pieces, null for a shape walls lack.</returns>
    private TilePiece[]? Wall(int x, int y, int shape)
    {
        if (shape > (Left | Top | Right | Bottom))
        {
            return null;
        }

        return Array.ConvertAll(Quarters, quarter =>
        {
            bool across = (shape & (quarter.Column == 0 ? Left : Right)) != 0;
            bool down = (shape & (quarter.Row == 0 ? Top : Bottom)) != 0;
            return new TilePiece(x + ((across ? 3 * quarter.Column : 2 - quarter.Column) * Half), y + ((down ? 3 * quarter.Row : 2 - quarter.Row) * Half),
                                 Half, Half, quarter.Column * Half, quarter.Row * Half);
        });
    }

    /// <summary>
    /// Tells how a waterfall draws: its left and right halves, each a column of the frame.
    /// </summary>
    /// <param name="x">The block's left on the sheet.</param>
    /// <param name="y">Its top.</param>
    /// <param name="shape">The shape: bit 1 open on the left, bit 2 on the right.</param>
    /// <returns>How it draws, null for a shape waterfalls lack.</returns>
    private TileShape? Fall(int x, int y, int shape)
    {
        if (shape > 3)
        {
            return null;
        }

        int left = (shape & 1) != 0 ? 0 : 2 * Half;
        int right = (shape & 2) != 0 ? 3 * Half : Half;
        return new TileShape(A1, [new TilePiece(x + left, y, Half, Tile, 0, 0), new TilePiece(x + right, y, Half, Tile, Half, 0)], TileAnimation.Fall, false);
    }

    /// <summary>
    /// Tells the quarters whose bits are set, in the order of the bits.
    /// </summary>
    /// <param name="bits">The bits.</param>
    /// <param name="corners">A quarter's bit for each bit.</param>
    /// <returns>The quarters, as bits.</returns>
    private static int Corners(int bits, int[] corners)
    {
        int picked = 0;
        for (int index = 0; index < corners.Length; index++)
        {
            if ((bits & (1 << index)) != 0)
            {
                picked |= corners[index];
            }
        }

        return picked;
    }

    /// <summary>
    /// Lists the floor shapes, see <see cref="Floors"/>.
    /// </summary>
    /// <returns>The shapes.</returns>
    private static (int Sides, int Inner)[] FloorShapes()
    {
        var shapes = new List<(int Sides, int Inner)>(Shapes);
        for (int bits = 0; bits < 16; bits++)
        {
            shapes.Add((0, Corners(bits, [TopLeft, TopRight, BottomRight, BottomLeft])));
        }

        foreach ((int side, int[] inner) in new[] { (Left, new[] { TopRight, BottomRight }), (Top, [BottomRight, BottomLeft]), (Right, [BottomLeft, TopLeft]), (Bottom, [TopLeft, TopRight]) })
        {
            for (int bits = 0; bits < 4; bits++)
            {
                shapes.Add((side, Corners(bits, inner)));
            }
        }

        shapes.Add((Left | Right, 0));
        shapes.Add((Top | Bottom, 0));
        foreach ((int sides, int inner) in new[] { (Top | Left, BottomRight), (Top | Right, BottomLeft), (Bottom | Right, TopLeft), (Bottom | Left, TopRight) })
        {
            shapes.Add((sides, 0));
            shapes.Add((sides, inner));
        }

        shapes.Add((Top | Left | Right, 0));
        shapes.Add((Top | Left | Bottom, 0));
        shapes.Add((Left | Bottom | Right, 0));
        shapes.Add((Top | Right | Bottom, 0));
        shapes.Add((Left | Top | Right | Bottom, 0));
        return [.. shapes];
    }
}
