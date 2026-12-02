//----------------------------------------------------------------
//  HiveModel.cs
//
//  Changelog:
//      Paulinchen  2026-12-02: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Linq;

namespace MGQParadox.ModFramework.Ui.Pickers;

/// <summary>
/// One hexagon of a hive.
/// </summary>
/// <param name="Column">Its column, from 0 at the left.</param>
/// <param name="Row">Its place in its column, from the top, for the hive's cells; -1 for a grey.</param>
/// <param name="X">Its middle's left, in hexagon heights from the hive's left.</param>
/// <param name="Y">Its middle's top, in hexagon heights from the hive's top.</param>
/// <param name="Hue">Its hue in degrees, 0 red at the top, growing clockwise; 0 for the middle and the greys.</param>
/// <param name="Light">Its lightness in tenths of a percent, 1000 white; -1 for a grey.</param>
/// <param name="Grey">Its grey from 255 white to 0 black; -1 for a cell of the hive.</param>
internal sealed record HiveCell(int Column, int Row, double X, double Y, int Hue, int Light, int Grey);

/// <summary>
/// The hive color picker's hexagons, after the Office Colors dialog: flat-topped hexagons in one big
/// point-topped hexagon, white in the middle, each ring outward darker, the hue the direction from
/// the middle; and a band of greys under it, white to black. It owns their places, their colors,
/// the hexagon an arrow moves to and the hexagon under the pointer; the scripts draw from it.
/// </summary>
internal sealed class HiveModel : PlaneShape
{
    /// <summary>
    /// The most rings a hive takes.
    /// </summary>
    public const int MostRings = 24;

    /// <summary>
    /// The room between the hive and its greys, in hexagon heights.
    /// </summary>
    private const double GreysGap = 0.5;

    /// <summary>
    /// The width of a hexagon, corner to corner, in hexagon heights (flat side to flat side).
    /// </summary>
    private static readonly double CellWidth = 2 / Math.Sqrt(3);

    /// <summary>
    /// The room between two columns' middles, in hexagon heights.
    /// </summary>
    private static readonly double ColumnStep = 0.75 * CellWidth;

    /// <summary>
    /// The hives made, by their rings.
    /// </summary>
    private static readonly ConcurrentDictionary<int, HiveModel> Made = new();

    /// <summary>
    /// The hive's cell of each column and place in it, for the arrows.
    /// </summary>
    private readonly Dictionary<(int Column, int Row), int> _byPlace = [];

    /// <summary>
    /// The first and last place of each column.
    /// </summary>
    private readonly (int Top, int Bottom)[] _columns;

    /// <summary>
    /// Initializes a new instance of the <see cref="HiveModel"/> class.
    /// </summary>
    /// <param name="rings">The rings around the middle hexagon.</param>
    private HiveModel(int rings)
    {
        Rings = rings;
        int across = (2 * rings) + 1;
        _columns = new (int, int)[across];
        var cells = new List<HiveCell>();
        double middleX = CellWidth / 2 + (rings * ColumnStep);
        double middleY = rings + 0.5;
        for (int ring = 0; ring <= rings; ring++)
        {
            var round = new List<(int Q, int R, double X, double Y, double Angle)>();
            foreach ((int q, int r) in Ring(ring))
            {
                double x = middleX + (q * ColumnStep);
                double y = middleY + r + (q / 2.0);
                round.Add((q, r, x, y, Angle(x - middleX, y - middleY)));
            }

            int light = 1000 - (1000 * ring / (rings + 1));
            int rank = 0;
            foreach ((int q, int r, double x, double y, double _) in round.OrderBy(cell => cell.Angle))
            {
                int hue = ring == 0 ? 0 : (int)Math.Round(360.0 * rank / round.Count) % 360;
                cells.Add(new HiveCell(q + rings, r - Math.Max(-rings, -q - rings), x, y, hue, light, -1));
                rank++;
            }
        }

        for (int index = 0; index < cells.Count; index++)
        {
            _byPlace[(cells[index].Column, cells[index].Row)] = index;
        }

        for (int column = 0; column < across; column++)
        {
            _columns[column] = (0, cells.Where(cell => cell.Column == column).Max(cell => cell.Row));
        }

        HiveCount = cells.Count;
        double greysTop = (2 * rings) + 1 + GreysGap + 0.5;
        for (int column = 0; column < across; column++)
        {
            int grey = 255 - (255 * column / Math.Max(across - 1, 1));
            cells.Add(new HiveCell(column, -1, CellWidth / 2 + (column * ColumnStep), greysTop + (column % 2 == 0 ? 0 : 0.5), 0, -1, grey));
        }

        Cells = cells;
        Width = CellWidth + (2 * rings * ColumnStep);
        Height = greysTop + 1;
    }

    /// <summary>
    /// Gets the rings around the middle hexagon.
    /// </summary>
    public int Rings { get; }

    /// <summary>
    /// Gets the hexagons: the middle first, then ring by ring clockwise from the top, then the greys
    /// from white to black.
    /// </summary>
    public IReadOnlyList<HiveCell> Cells { get; }

    /// <summary>
    /// Gets how many hexagons the hive holds, without its greys.
    /// </summary>
    public int HiveCount { get; }

    /// <summary>
    /// Gets the width of the hive, in hexagon heights.
    /// </summary>
    public double Width { get; }

    /// <summary>
    /// Gets the height of the hive with its greys, in hexagon heights.
    /// </summary>
    public double Height { get; }

    /// <summary>
    /// Gets the side of a hexagon, its middle to a corner, in hexagon heights.
    /// </summary>
    public static double Side => CellWidth / 2;

    /// <inheritdoc />
    public override int Count => Cells.Count;

    /// <summary>
    /// Hands out the hive of some rings, made once.
    /// </summary>
    /// <param name="rings">The rings, kept within 1 and <see cref="MostRings"/>.</param>
    /// <returns>The hive.</returns>
    public static HiveModel Of(int rings) => Made.GetOrAdd(Math.Clamp(rings, 1, MostRings), count => new HiveModel(count));

    /// <summary>
    /// Tells the height of a hexagon in a room: the largest at which the hive fits it whole.
    /// </summary>
    /// <param name="width">The room's width.</param>
    /// <param name="height">The room's height.</param>
    /// <returns>The hexagon's height, flat side to flat side.</returns>
    public double CellHeight(int width, int height) => Math.Max(Math.Min(width / Width, height / Height), 0.0);

    /// <summary>
    /// Tells where the hive lies in a room: in the middle across, at its top.
    /// </summary>
    /// <param name="width">The room's width.</param>
    /// <param name="height">The room's height.</param>
    /// <returns>The hive's left in the room.</returns>
    public double LeftIn(int width, int height) => (width - (Width * CellHeight(width, height))) / 2;

    /// <inheritdoc />
    public override int Step(int spot, int across, int down, ref double anchor)
    {
        if (spot < 0 || spot >= Cells.Count)
        {
            anchor = Cells[0].Y;
            return 0;
        }

        HiveCell cell = Cells[spot];
        if (double.IsNaN(anchor))
        {
            anchor = cell.Y;
        }

        int next = cell.Grey >= 0 ? StepGrey(spot, cell, across, down) : StepHive(cell, across, down, anchor);
        if (down != 0)
        {
            anchor = Cells[next].Y;
        }

        return next;
    }

    /// <inheritdoc />
    public override int? SpotAt(double x, double y, int width, int height)
    {
        double unit = CellHeight(width, height);
        if (unit <= 0)
        {
            return null;
        }

        double localX = (x - LeftIn(width, height)) / unit;
        double localY = y / unit;
        int nearest = -1;
        double best = double.MaxValue;
        for (int index = 0; index < Cells.Count; index++)
        {
            double off = Math.Pow(Cells[index].X - localX, 2) + Math.Pow(Cells[index].Y - localY, 2);
            if (off < best)
            {
                (best, nearest) = (off, index);
            }
        }

        return nearest >= 0 && Math.Sqrt(best) <= Side ? nearest : null;
    }

    /// <inheritdoc />
    public override double HeightOf(int spot) => spot >= 0 && spot < Cells.Count ? Cells[spot].Y : double.NaN;

    /// <summary>
    /// Lists a ring's hexagons by their axial places from the middle.
    /// </summary>
    /// <param name="ring">The ring, 0 for the middle.</param>
    /// <returns>Each hexagon's column and row offset.</returns>
    private static IEnumerable<(int Q, int R)> Ring(int ring)
    {
        for (int q = -ring; q <= ring; q++)
        {
            for (int r = Math.Max(-ring, -q - ring); r <= Math.Min(ring, -q + ring); r++)
            {
                if (Math.Max(Math.Abs(q), Math.Max(Math.Abs(r), Math.Abs(-q - r))) == ring)
                {
                    yield return (q, r);
                }
            }
        }
    }

    /// <summary>
    /// Tells the direction of a place from the middle, clockwise from the top.
    /// </summary>
    /// <param name="x">Right of the middle.</param>
    /// <param name="y">Down from the middle.</param>
    /// <returns>The angle, from 0 up to a whole turn.</returns>
    private static double Angle(double x, double y)
    {
        double angle = Math.Atan2(x, -y);
        return angle < -1e-9 ? angle + (2 * Math.PI) : Math.Max(angle, 0);
    }

    /// <summary>
    /// Moves within the hive: up and down in the column, down past its bottom into the greys; left
    /// and right into the next column, to the neighbour above or below, whichever lies nearer the
    /// height the walk across started at.
    /// </summary>
    /// <param name="cell">The hexagon now.</param>
    /// <param name="across">-1 left, 1 right, 0 neither.</param>
    /// <param name="down">-1 up, 1 down, 0 neither.</param>
    /// <param name="anchor">The height a walk across keeps nearest to.</param>
    /// <returns>The hexagon.</returns>
    private int StepHive(HiveCell cell, int across, int down, double anchor)
    {
        int here = _byPlace[(cell.Column, cell.Row)];
        if (down != 0)
        {
            if (_byPlace.TryGetValue((cell.Column, cell.Row + down), out int below))
            {
                return below;
            }

            return down > 0 ? HiveCount + cell.Column : here;
        }

        if (across == 0)
        {
            return here;
        }

        int column = cell.Column + across;
        if (column < 0 || column >= _columns.Length)
        {
            return here;
        }

        int[] near = [.. Enumerable.Range(0, _columns[column].Bottom + 1)
            .Select(row => _byPlace[(column, row)])
            .Where(index => Math.Abs(Cells[index].Y - cell.Y) is > 0.4 and < 0.6)
            .OrderBy(index => Math.Abs(Cells[index].Y - anchor))
            .ThenBy(index => Cells[index].Y)];
        return near.Length > 0 ? near[0] : here;
    }

    /// <summary>
    /// Moves within the greys: left and right along them, up into the bottom of the hive's column.
    /// </summary>
    /// <param name="spot">The grey now.</param>
    /// <param name="cell">Its hexagon.</param>
    /// <param name="across">-1 left, 1 right, 0 neither.</param>
    /// <param name="down">-1 up, 1 down, 0 neither.</param>
    /// <returns>The hexagon.</returns>
    private int StepGrey(int spot, HiveCell cell, int across, int down)
    {
        if (down < 0)
        {
            return _byPlace[(cell.Column, _columns[cell.Column].Bottom)];
        }

        int next = spot + across;
        return across != 0 && next >= HiveCount && next < Cells.Count ? next : spot;
    }
}
