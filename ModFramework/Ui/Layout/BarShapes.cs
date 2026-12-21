//----------------------------------------------------------------
//  BarShapes.cs
//
//  Changelog:
//      Paulinchen  2026-12-21: Moved into the Mod Framework's UI Additions
//                            - Kept the window icons' group as wide as its buttons, so it grows with every button a mod adds
//                            - Measured the quickslots' grid across for the scripts that draw it
//      Paulinchen  2026-11-18: Widened the window icon cells for the boxes the icons sit in
//      Paulinchen  2026-11-16: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;

namespace MGQParadox.ModFramework.Ui.Layout;

/// <summary>
/// The edges of the screen the Bar may lie against.
/// </summary>
internal enum BarEdge
{
    /// <summary>
    /// The top edge.
    /// </summary>
    Top,

    /// <summary>
    /// The bottom edge, the Bar's default.
    /// </summary>
    Bottom,

    /// <summary>
    /// The left edge.
    /// </summary>
    Left,

    /// <summary>
    /// The right edge.
    /// </summary>
    Right,
}

/// <summary>
/// One group of the Bar's boxes as a shape lays it out: as wide as its widest row and in its rows.
/// </summary>
/// <param name="Width">The group's width in pixels.</param>
/// <param name="Rows">Its rows, each 28 px high.</param>
internal readonly record struct BarGroup(int Width, int Rows);

/// <summary>
/// One arrangement of the Bar's boxes: the quickslots in a grid, the window icons and the party
/// frames beside the slots or under them, each group wrapping inside itself.
/// </summary>
/// <param name="Name">Its name for the logs and the kept place, such as "5x2 stacked".</param>
/// <param name="Width">The Bar's width with its frame.</param>
/// <param name="Height">The Bar's height with its frame.</param>
/// <param name="SlotColumns">The quickslots across.</param>
/// <param name="SlotRows">The quickslots' rows.</param>
/// <param name="Icons">The window icons' group.</param>
/// <param name="Frames">The party frames' group.</param>
/// <param name="Stacked">Whether the icons and frames go under the slots instead of to their right.</param>
/// <param name="Beside">In a stacked shape, whether the icons and frames stand side by side under the slots.</param>
internal sealed record BarShape(string Name, int Width, int Height, int SlotColumns, int SlotRows, BarGroup Icons, BarGroup Frames, bool Stacked, bool Beside)
{
    /// <summary>
    /// Gets the Bar's area, which orders the shapes from the smallest.
    /// </summary>
    public int Area => Width * Height;
}

/// <summary>
/// What the Bar holds: its quickslots, the widths of its window icons' cells in their order and its
/// party frames.
/// </summary>
/// <param name="Slots">The quickslots.</param>
/// <param name="IconCells">Each window icon's cell width, in the order the icons joined the Bar.</param>
/// <param name="Frames">The party frames' cells.</param>
internal sealed record BarContent(int Slots, IReadOnlyList<int> IconCells, int Frames);

/// <summary>
/// The shapes each edge offers and the default.
/// </summary>
/// <param name="Edges">The shapes of each edge, smallest first.</param>
/// <param name="Default">The shape the Bar takes at its default place on the bottom edge.</param>
internal sealed record BarOffer(IReadOnlyDictionary<BarEdge, IReadOnlyList<BarShape>> Edges, BarShape Default);

/// <summary>
/// The Bar's shapes: the arrangements in which all its boxes fit with no empty slot cell, those
/// offered at a screen size, and which of them each edge takes so that the room it leaves still
/// holds the game's least message. The shape list is logged once it changes.
/// </summary>
internal sealed class BarShapes
{
    /// <summary>
    /// A quickslot's side.
    /// </summary>
    public const int Slot = 26;

    /// <summary>
    /// The height of a row of boxes, and the step from a slot to the next.
    /// </summary>
    public const int Line = 28;

    /// <summary>
    /// A party frame's cell width.
    /// </summary>
    public const int Frame = 30;

    /// <summary>
    /// The room between two slots, and between two frames.
    /// </summary>
    public const int CellGap = 2;

    /// <summary>
    /// The Bar's frame and the room inside it at its left and right, on each side.
    /// </summary>
    public const int Border = 2 + 4;

    /// <summary>
    /// The Bar's frame at its top and bottom together.
    /// </summary>
    public const int BorderHeight = 2 * 2;

    /// <summary>
    /// The gap with an upright divider between the slots and the icons.
    /// </summary>
    public const int FirstGap = 10;

    /// <summary>
    /// The gap with an upright divider between the icons and the frames.
    /// </summary>
    public const int SecondGap = 9;

    /// <summary>
    /// The gap with a flat divider between two groups one under the other.
    /// </summary>
    public const int FlatGap = 8;

    /// <summary>
    /// How close in both width and height a larger shape may lie to a smaller one and still be
    /// offered: two shapes as near as this cannot both be reached by dragging.
    /// </summary>
    public const int Near = 16;

    /// <summary>
    /// What starts the Bar's lines in the log.
    /// </summary>
    private const string LogTag = "bar: ";

    /// <summary>
    /// The edges in the order the offers name them.
    /// </summary>
    private static readonly BarEdge[] AllEdges = [BarEdge.Top, BarEdge.Bottom, BarEdge.Left, BarEdge.Right];

    /// <summary>
    /// Writes a line into the log.
    /// </summary>
    private readonly Action<string> log;

    /// <summary>
    /// The last ask, so a change of the list is logged once.
    /// </summary>
    private string? asked;

    /// <summary>
    /// Initializes the shapes' log.
    /// </summary>
    /// <param name="log">Writes a line into the log.</param>
    public BarShapes(Action<string> log) => this.log = log ?? throw new ArgumentNullException(nameof(log));

    /// <summary>
    /// Lists every candidate shape: each count of slot rows that leaves no empty slot cell, with the
    /// icons and frames to the right of the slots ("side") or under them ("stacked").
    /// </summary>
    /// <param name="content">What the Bar holds.</param>
    /// <returns>The candidates, the fewest slot rows first.</returns>
    public static IReadOnlyList<BarShape> Candidates(BarContent content)
    {
        ArgumentNullException.ThrowIfNull(content);
        int[] icons = [.. content.IconCells];
        List<BarShape> shapes = [];
        foreach (int rows in Enumerable.Range(1, Math.Max(content.Slots, 1)).Where(rows => content.Slots % rows == 0))
        {
            int columns = content.Slots / rows;
            shapes.Add(Side(columns, rows, icons, content.Frames));
            shapes.Add(Stacked(columns, rows, icons, content.Frames));
        }

        return shapes;
    }

    /// <summary>
    /// Works out the shapes each edge offers at a screen size: those that fit on the screen, are not
    /// mostly empty and lie no nearer than <see cref="Near"/> to a smaller one, on an edge only where
    /// they leave the least message. The default is the one row of every box where the bottom edge
    /// offers it, else the bottom edge's lowest. Where no edge offers any, the bottom edge offers the
    /// one row anyway. The list is logged once it changes.
    /// </summary>
    /// <param name="content">What the Bar holds.</param>
    /// <param name="screen">The screen's width and height.</param>
    /// <param name="message">The least room the game's message needs, its width and height.</param>
    /// <returns>The offer.</returns>
    public BarOffer Offered(BarContent content, (int Width, int Height) screen, (int Width, int Height) message)
    {
        ArgumentNullException.ThrowIfNull(content);
        IReadOnlyList<BarShape> candidates = Candidates(content);
        List<BarShape> kept = [];
        foreach (BarShape shape in candidates.OrderBy(shape => shape.Area).ThenBy(shape => shape.Width))
        {
            bool fits = shape.Width <= screen.Width && shape.Height <= screen.Height;
            bool near = kept.Any(other => Math.Abs(other.Width - shape.Width) <= Near && Math.Abs(other.Height - shape.Height) <= Near);
            if (fits && Filled(shape) && !near)
            {
                kept.Add(shape);
            }
        }

        Dictionary<BarEdge, IReadOnlyList<BarShape>> edges = AllEdges.ToDictionary(
            edge => edge, edge => (IReadOnlyList<BarShape>)[.. kept.Where(shape => LeavesMessage(shape, edge, screen, message))]);
        bool lastResort = edges.Values.All(list => list.Count == 0);
        BarShape fallback = candidates[0];
        if (lastResort)
        {
            edges[BarEdge.Bottom] = [fallback];
        }

        IReadOnlyList<BarShape> bottom = edges[BarEdge.Bottom];
        BarShape standard = bottom.FirstOrDefault(shape => shape.Name == fallback.Name)
            ?? bottom.OrderBy(shape => shape.Height).ThenBy(shape => shape.Width).FirstOrDefault()
            ?? fallback;
        Note(content, screen, message, edges, lastResort);
        return new BarOffer(edges, standard);
    }

    /// <summary>
    /// Lays a shape out with the icons and frames to the right of the slots: each group in the fewest
    /// columns that fit it into the slots' rows.
    /// </summary>
    /// <param name="columns">The slots across.</param>
    /// <param name="rows">The slots' rows.</param>
    /// <param name="icons">The icon cells' widths.</param>
    /// <param name="frames">The frame cells.</param>
    /// <returns>The shape.</returns>
    private static BarShape Side(int columns, int rows, int[] icons, int frames)
    {
        BarGroup iconGroup = InColumns(icons, Ceiling(icons.Length, rows));
        int frameColumns = Ceiling(frames, rows);
        BarGroup frameGroup = new(Across(frameColumns, Frame), Ceiling(frames, frameColumns));
        int width = (2 * Border) + Across(columns, Slot) + FirstGap + iconGroup.Width + (frames > 0 ? SecondGap + frameGroup.Width : 0);
        return new BarShape(NameOf(columns, rows, false), width, BorderHeight + (Line * rows), columns, rows, iconGroup, frameGroup, false, false);
    }

    /// <summary>
    /// Lays a shape out with the icons and frames under the slots: side by side where both fit in one
    /// row under them, else the frames under the icons, each group wrapping in rows as wide as the
    /// slots or as its widest cell.
    /// </summary>
    /// <param name="columns">The slots across.</param>
    /// <param name="rows">The slots' rows.</param>
    /// <param name="icons">The icon cells' widths.</param>
    /// <param name="frames">The frame cells.</param>
    /// <returns>The shape.</returns>
    private static BarShape Stacked(int columns, int rows, int[] icons, int frames)
    {
        int slots = Across(columns, Slot);
        int iconLine = icons.Sum();
        int frameLine = Across(frames, Frame);
        int height = BorderHeight + (Line * rows) + FlatGap;
        if (iconLine + FirstGap + frameLine <= slots)
        {
            return new BarShape(NameOf(columns, rows, true), (2 * Border) + slots, height + Line, columns, rows, new BarGroup(iconLine, 1),
                                new BarGroup(frameLine, 1), true, true);
        }

        int iconWidth = Math.Max(slots, icons.DefaultIfEmpty(0).Max());
        BarGroup iconGroup = new(iconWidth, Wrapped(icons, iconWidth).Count);
        int frameWidth = Math.Max(slots, Frame);
        int perRow = Math.Max((frameWidth + CellGap) / (Frame + CellGap), 1);
        BarGroup frameGroup = new(frameWidth, Ceiling(frames, perRow));
        int under = (Line * iconGroup.Rows) + (frames > 0 ? FlatGap + (Line * frameGroup.Rows) : 0);
        return new BarShape(NameOf(columns, rows, true), (2 * Border) + Math.Max(iconWidth, frameWidth), height + under, columns, rows, iconGroup,
                            frameGroup, true, false);
    }

    /// <summary>
    /// Tells whether a shape is more than mostly empty room: beside the slots, the group of the most
    /// rows takes at least a third of the slots' rows; under them, the widest row of the groups takes
    /// at least a third of the slots' width.
    /// </summary>
    /// <param name="shape">The shape.</param>
    /// <returns>Whether it is.</returns>
    private static bool Filled(BarShape shape)
    {
        if (!shape.Stacked)
        {
            return 3 * Math.Max(shape.Icons.Rows, shape.Frames.Rows) >= shape.SlotRows;
        }

        int widest = shape.Beside ? shape.Icons.Width + FirstGap + shape.Frames.Width : Math.Max(shape.Icons.Width, shape.Frames.Width);
        return 3 * widest >= Across(shape.SlotColumns, Slot);
    }

    /// <summary>
    /// Tells whether the room a shape leaves on an edge still holds the game's least message.
    /// </summary>
    /// <param name="shape">The shape.</param>
    /// <param name="edge">The edge it lies against.</param>
    /// <param name="screen">The screen's width and height.</param>
    /// <param name="message">The least message's width and height.</param>
    /// <returns>Whether it does.</returns>
    private static bool LeavesMessage(BarShape shape, BarEdge edge, (int Width, int Height) screen, (int Width, int Height) message) =>
        edge is BarEdge.Top or BarEdge.Bottom ? screen.Height - shape.Height >= message.Height : screen.Width - shape.Width >= message.Width;

    /// <summary>
    /// Lays cells out row by row, a given count to a row.
    /// </summary>
    /// <param name="cells">The cells' widths.</param>
    /// <param name="columns">The cells to a row.</param>
    /// <returns>The group, as wide as its widest row.</returns>
    private static BarGroup InColumns(int[] cells, int columns)
    {
        int across = Math.Max(columns, 1);
        int[][] rows = [.. cells.Chunk(across)];
        return new BarGroup(rows.Select(row => row.Sum()).DefaultIfEmpty(0).Max(), rows.Length);
    }

    /// <summary>
    /// Wraps cells into rows of a width, as the framework's wrapped row does: each cell on the row
    /// while it fits, else on a new one.
    /// </summary>
    /// <param name="cells">The cells' widths.</param>
    /// <param name="width">The rows' width.</param>
    /// <returns>Each row's width.</returns>
    private static List<int> Wrapped(int[] cells, int width)
    {
        List<int> rows = [];
        foreach (int cell in cells)
        {
            if (rows.Count > 0 && rows[^1] + cell <= width)
            {
                rows[^1] += cell;
            }
            else
            {
                rows.Add(cell);
            }
        }

        return rows;
    }

    /// <summary>
    /// Measures the quickslots' grid across.
    /// </summary>
    /// <param name="columns">The slots across.</param>
    /// <returns>The grid's width.</returns>
    public static int SlotsAcross(int columns) => Across(columns, Slot);

    /// <summary>
    /// Measures cells of one width in a row with <see cref="CellGap"/> between them.
    /// </summary>
    /// <param name="count">The cells.</param>
    /// <param name="cell">A cell's width.</param>
    /// <returns>The row's width, 0 for no cell.</returns>
    private static int Across(int count, int cell) => count > 0 ? (count * cell) + ((count - 1) * CellGap) : 0;

    /// <summary>
    /// Divides and rounds up.
    /// </summary>
    /// <param name="count">What is divided.</param>
    /// <param name="by">What it is divided by; fewer than one counts as one.</param>
    /// <returns>The quotient rounded up.</returns>
    private static int Ceiling(int count, int by) => (Math.Max(count, 0) + Math.Max(by, 1) - 1) / Math.Max(by, 1);

    /// <summary>
    /// Names a shape, such as "5x2 stacked": the slots across, their rows and where the other groups go.
    /// </summary>
    /// <param name="columns">The slots across.</param>
    /// <param name="rows">The slots' rows.</param>
    /// <param name="stacked">Whether the other groups go under the slots.</param>
    /// <returns>The name.</returns>
    private static string NameOf(int columns, int rows, bool stacked) =>
        string.Create(CultureInfo.InvariantCulture, $"{columns}x{rows} {(stacked ? "stacked" : "side")}");

    /// <summary>
    /// Logs the shape list once it changes, and the last resort once a screen leaves no shape the
    /// least message.
    /// </summary>
    /// <param name="content">What the Bar holds.</param>
    /// <param name="screen">The screen's width and height.</param>
    /// <param name="message">The least message's width and height.</param>
    /// <param name="edges">The shapes of each edge.</param>
    /// <param name="lastResort">Whether no shape left the least message on any edge.</param>
    private void Note(BarContent content, (int Width, int Height) screen, (int Width, int Height) message,
                      Dictionary<BarEdge, IReadOnlyList<BarShape>> edges, bool lastResort)
    {
        string line = string.Create(
            CultureInfo.InvariantCulture,
            $"{edges[BarEdge.Bottom].Count} {(edges[BarEdge.Bottom].Count == 1 ? "shape" : "shapes")} on the top and bottom edges, {edges[BarEdge.Left].Count} on the left and right, for {content.Slots} slots, " +
            $"{content.IconCells.Count} {(content.IconCells.Count == 1 ? "icon cell" : "icon cells")}, {content.Frames} frames at {screen.Width} x {screen.Height}, least message {message.Width} x {message.Height}");
        if (line == asked)
        {
            return;
        }

        asked = line;
        log(LogTag + line);
        if (lastResort)
        {
            log(string.Create(CultureInfo.InvariantCulture, $"{LogTag}no shape leaves the least message at {screen.Width} x {screen.Height}, the message may cover the Bar"));
        }
    }
}
