//----------------------------------------------------------------
//  PlaneShape.cs
//
//  Changelog:
//      Paulinchen  2026-12-02: Created
//
//----------------------------------------------------------------

using System;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;

namespace MGQParadox.ModFramework.Ui.Pickers;

/// <summary>
/// The spots of a plane, a part the player picks a spot of by the arrows or the pointer, such as
/// the hexagons of a hive or the cells of a color field.
/// </summary>
internal abstract class PlaneShape
{
    /// <summary>
    /// Gets how many spots it has, numbered from 0.
    /// </summary>
    public abstract int Count { get; }

    /// <summary>
    /// Reads a plane's shape as the scripts give it: ["hive", rings] or ["grid", columns, rows, key
    /// step].
    /// </summary>
    /// <param name="value">The shape, nil for none.</param>
    /// <returns>The shape, null for nil.</returns>
    /// <exception cref="BridgeRequestException">The shape is none of them.</exception>
    public static PlaneShape? Read(RubyValue value)
    {
        if (value.IsNil)
        {
            return null;
        }

        RubyArray parts = value.AsArray();
        return parts[0].AsText() switch
        {
            "hive" => HiveModel.Of(parts[1].AsInt()),
            "grid" => new GridShape(parts[1].AsInt(), parts[2].AsInt(), parts.Count > 3 ? parts[3].AsInt() : 1),
            string other => throw new BridgeRequestException($"No plane is shaped {other}; give hive or grid."),
        };
    }

    /// <summary>
    /// Tells the spot an arrow moves to, the spot itself at an edge it cannot pass.
    /// </summary>
    /// <param name="spot">The spot now, below 0 for none.</param>
    /// <param name="across">-1 left, 1 right, 0 neither.</param>
    /// <param name="down">-1 up, 1 down, 0 neither.</param>
    /// <param name="anchor">The height a walk across keeps nearest to, NaN for none; a move up or
    /// down sets it.</param>
    /// <returns>The spot.</returns>
    public abstract int Step(int spot, int across, int down, ref double anchor);

    /// <summary>
    /// Finds the spot at a place within the plane's room.
    /// </summary>
    /// <param name="x">The left from the room's left.</param>
    /// <param name="y">The top from the room's top.</param>
    /// <param name="width">The room's width.</param>
    /// <param name="height">The room's height.</param>
    /// <returns>The spot, null where none lies.</returns>
    public abstract int? SpotAt(double x, double y, int width, int height);

    /// <summary>
    /// Tells the height of a spot that a walk across keeps nearest to.
    /// </summary>
    /// <param name="spot">The spot.</param>
    /// <returns>Its height, in the shape's own measure.</returns>
    public abstract double HeightOf(int spot);

    /// <summary>
    /// Keeps a number within bounds.
    /// </summary>
    /// <param name="value">The number.</param>
    /// <param name="least">The least.</param>
    /// <param name="most">The most.</param>
    /// <returns>The number within them.</returns>
    protected static int Within(int value, int least, int most) => Math.Clamp(value, least, Math.Max(least, most));
}

/// <summary>
/// A plane of columns and rows of cells, such as a color field, whose arrows step a few cells at a
/// time and whose pointer picks the cell under it.
/// </summary>
/// <param name="columns">The columns.</param>
/// <param name="rows">The rows.</param>
/// <param name="keyStep">The cells an arrow steps.</param>
internal sealed class GridShape(int columns, int rows, int keyStep) : PlaneShape
{
    /// <summary>
    /// Gets the columns, at least one.
    /// </summary>
    public int Columns { get; } = Math.Max(columns, 1);

    /// <summary>
    /// Gets the rows, at least one.
    /// </summary>
    public int Rows { get; } = Math.Max(rows, 1);

    /// <summary>
    /// Gets the cells an arrow steps, at least one.
    /// </summary>
    public int KeyStep { get; } = Math.Max(keyStep, 1);

    /// <inheritdoc />
    public override int Count => Columns * Rows;

    /// <inheritdoc />
    public override int Step(int spot, int across, int down, ref double anchor)
    {
        if (spot < 0)
        {
            return 0;
        }

        int column = Within((spot % Columns) + (across * KeyStep), 0, Columns - 1);
        int row = Within((spot / Columns) + (down * KeyStep), 0, Rows - 1);
        return (row * Columns) + column;
    }

    /// <inheritdoc />
    public override int? SpotAt(double x, double y, int width, int height)
    {
        int column = Within((int)Math.Floor(x * Columns / Math.Max(width, 1)), 0, Columns - 1);
        int row = Within((int)Math.Floor(y * Rows / Math.Max(height, 1)), 0, Rows - 1);
        return (row * Columns) + column;
    }

    /// <inheritdoc />
    public override double HeightOf(int spot) => spot / Columns;
}
