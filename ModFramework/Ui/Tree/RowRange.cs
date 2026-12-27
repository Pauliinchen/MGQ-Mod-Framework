//----------------------------------------------------------------
//  RowRange.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Created
//
//----------------------------------------------------------------

using System;

namespace MGQParadox.ModFramework.Ui.Tree;

/// <summary>
/// Rows that follow one another.
/// </summary>
/// <param name="First">The first one's number, counted from 0.</param>
/// <param name="Count">How many there are.</param>
internal readonly record struct RowRange(int First, int Count)
{
    /// <summary>
    /// No rows.
    /// </summary>
    public static readonly RowRange None;

    /// <summary>Gets the number after the last row's.</summary>
    public int End => First + Count;

    /// <summary>
    /// Makes the rows between two numbers, those there are.
    /// </summary>
    /// <param name="start">The first row's number, which may lie before the first row there is.</param>
    /// <param name="end">The number after the last row's, which may lie past the last row there is.</param>
    /// <param name="total">How many rows there are.</param>
    /// <returns>The rows.</returns>
    public static RowRange Between(int start, int end, int total)
    {
        int first = Math.Clamp(start, 0, total);
        return new RowRange(first, Math.Clamp(end, first, total) - first);
    }

    /// <summary>
    /// Tells whether a row is among them.
    /// </summary>
    /// <param name="row">The row.</param>
    /// <returns>Whether it is.</returns>
    public bool Holds(int row) => row >= First && row < End;

    /// <summary>
    /// Tells whether other rows are all among them.
    /// </summary>
    /// <param name="other">The other rows.</param>
    /// <returns>Whether they are.</returns>
    public bool Holds(RowRange other) => other.First >= First && other.End <= End;
}
