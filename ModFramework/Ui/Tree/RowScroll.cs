//----------------------------------------------------------------
//  RowScroll.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Linq;

namespace MGQParadox.ModFramework.Ui.Tree;

/// <summary>
/// The scrolling of a box that knows how many rows there are and holds only those around the ones in
/// sight: the row at the top of the sight, and which rows the scripts must make for it.
/// </summary>
/// <remarks>
/// A row's height is known only once it exists, so the place is a row and the pixels past its top,
/// never a pixel of the whole content.
/// </remarks>
internal sealed class RowScroll
{
    /// <summary>
    /// The parts of a row the scrollbar counts in, so its thumb moves within a high row too.
    /// </summary>
    public const int PartsPerRow = 100;

    /// <summary>The place the box goes to once the rows for it exist.</summary>
    private Spot _goal;

    /// <summary>The place the box shows.</summary>
    private Spot _shown;

    /// <summary>The rows the scripts were last asked for, null before the first time.</summary>
    private RowRange? _asked;

    /// <summary>The rows to ask the scripts for, null for none.</summary>
    private RowRange? _wanted;

    /// <summary>How high a row is on average, with the gap after it, by the rows that existed last.</summary>
    private int _rowHeight = Node.DefaultRowHeight;

    /// <summary>How many times as many rows as the average height asks for, for a place of lower rows.</summary>
    private int _stretch = 1;

    /// <summary>
    /// A place in the rows.
    /// </summary>
    /// <param name="Row">The row, counted from 0.</param>
    /// <param name="Past">The pixels from the row's top to the top of the sight, which may lie past the row or before it.</param>
    /// <param name="Thumb">Where the thumb was dragged, until the rows there exist; null for a place that is known.</param>
    private readonly record struct Spot(int Row, int Past, Dragged? Thumb = null);

    /// <summary>
    /// A dragged thumb.
    /// </summary>
    /// <param name="Y">The pointer's top on the track.</param>
    /// <param name="Grab">Where on the thumb the pointer took it, see <see cref="Scroll.Grab"/>.</param>
    /// <param name="Track">The track's height.</param>
    private readonly record struct Dragged(int Y, double Grab, int Track);

    /// <summary>Gets or sets how many rows there are.</summary>
    public int Total { get; set; }

    /// <summary>Gets whether the first row's top is in sight.</summary>
    public bool AtStart { get; private set; } = true;

    /// <summary>Gets whether the last row's end is in sight.</summary>
    public bool AtEnd { get; private set; }

    /// <summary>Gets where the sight starts, in parts of a row.</summary>
    public int Top { get; private set; }

    /// <summary>Gets how much is in sight, in parts of a row.</summary>
    public int Shown { get; private set; }

    /// <summary>
    /// Goes to a row, its top at the top of the sight where enough rows follow it.
    /// </summary>
    /// <param name="row">The row, counted from 0.</param>
    public void GoTo(int row) => _goal = new Spot(Math.Clamp(row, 0, Math.Max(Total - 1, 0)), 0);

    /// <summary>
    /// Goes where the thumb lies as it was dragged.
    /// </summary>
    /// <param name="share">How far down its way the thumb is, from 0 to 1, by its length before.</param>
    /// <param name="y">The pointer's top on the track.</param>
    /// <param name="grab">Where on the thumb the pointer took it, see <see cref="Scroll.Grab"/>.</param>
    /// <param name="track">The track's height.</param>
    public void Drag(double share, int y, double grab, int track) =>
        _goal = new Spot(Math.Clamp((int)(share * Total), 0, Math.Max(Total - 1, 0)), 0, new Dragged(y, grab, track));

    /// <summary>
    /// Moves on by pixels.
    /// </summary>
    /// <param name="pixels">The pixels, negative up.</param>
    /// <returns>Whether there is anything more that way.</returns>
    public bool By(int pixels)
    {
        if (pixels == 0 || (pixels < 0 ? AtStart : AtEnd))
        {
            return false;
        }

        _goal = _goal with { Past = _goal.Past + pixels, Thumb = null };
        return true;
    }

    /// <summary>
    /// Finds where the rows that exist go: at the place the box goes to, or where they were while the
    /// rows for that place are still missing, and notes which rows the scripts must make.
    /// </summary>
    /// <param name="first">The number of the first row that exists.</param>
    /// <param name="heights">The heights of the rows that exist, in their order.</param>
    /// <param name="gap">The room between two rows.</param>
    /// <param name="room">The height of the sight.</param>
    /// <returns>The pixels from the top of the first row that exists to the top of the sight.</returns>
    public int Fit(int first, int[] heights, int gap, int room)
    {
        var tops = new int[heights.Length];
        for (int index = 1; index < heights.Length; index++)
        {
            tops[index] = tops[index - 1] + Step(heights[index - 1], gap);
        }

        if (heights.Length == 0)
        {
            (AtStart, AtEnd, Top, Shown) = (true, Total == 0, 0, 0);
            Ask(RowRange.None, _goal.Row, room);
            return 0;
        }

        _rowHeight = Math.Max((tops[^1] + heights[^1] + gap) / heights.Length, 1);
        var rows = new RowRange(first, heights.Length);
        int end = tops[^1] + heights[^1];
        if (_goal.Thumb is { } thumb && TopAt(thumb, rows, tops, heights, Math.Max(end - room, 0), room) is { } found)
        {
            _goal = SpotAt(first, tops, heights, found);
        }

        bool there = Reach(_goal, rows, tops, end, room, out int top) && _goal.Thumb is null;
        if (!there)
        {
            top = Reach(_shown, rows, tops, end, room, out int kept) ? kept : Math.Clamp(top, 0, Math.Max(end - room, 0));
        }

        _shown = SpotAt(first, tops, heights, top);
        _goal = there ? _shown : rows.Holds(_goal.Row) && _goal.Thumb is null ? SpotAt(first, tops, heights, tops[_goal.Row - first] + _goal.Past) : _goal;
        _stretch = there ? 1 : rows == _asked && rows.Holds(_goal.Row) ? _stretch * 2 : _stretch;
        AtStart = first == 0 && top <= 0;
        AtEnd = rows.End >= Total && top + room >= end;
        Top = AtStart ? 0 : PartAt(first, tops, heights, top);
        Shown = Math.Max((AtEnd ? Total * PartsPerRow : PartAt(first, tops, heights, top + room)) - Top, 1);
        Ask(there ? rows : RowRange.None, rows.Holds(_goal.Row) ? RowAt(_goal, heights[_goal.Row - first]) : _goal.Row, room);
        return top;
    }

    /// <summary>
    /// Tells how far a row's top is from the next one's: a row without height takes no gap either.
    /// </summary>
    /// <param name="height">The row's height.</param>
    /// <param name="gap">The room between two rows.</param>
    /// <returns>The pixels.</returns>
    public static int Step(int height, int gap) => height > 0 ? height + gap : 0;

    /// <summary>
    /// Takes the rows the scripts must make, once.
    /// </summary>
    /// <returns>The rows, null while those that exist are enough.</returns>
    public RowRange? TakeWanted()
    {
        RowRange? wanted = _wanted;
        _asked = wanted ?? _asked;
        _wanted = null;
        return wanted;
    }

    /// <summary>
    /// Finds the top of the sight at a place, kept within the rows there are.
    /// </summary>
    /// <param name="spot">The place.</param>
    /// <param name="rows">The rows that exist.</param>
    /// <param name="tops">Their tops.</param>
    /// <param name="end">The last one's end.</param>
    /// <param name="room">The height of the sight.</param>
    /// <param name="top">The top of the sight, from the first row that exists.</param>
    /// <returns>Whether the rows that exist fill the sight there.</returns>
    private bool Reach(Spot spot, RowRange rows, int[] tops, int end, int room, out int top)
    {
        int row = Math.Clamp(spot.Row, rows.First, rows.End - 1);
        top = tops[row - rows.First] + spot.Past;
        if (rows.End >= Total)
        {
            top = Math.Min(top, end - room);
        }

        if (rows.First == 0)
        {
            top = Math.Max(top, 0);
        }

        return row == Math.Min(spot.Row, Total - 1) && top >= 0 && (top + room <= end || rows.End >= Total);
    }

    /// <summary>
    /// Finds the top of the sight whose thumb lies where it was dragged.
    /// </summary>
    /// <remarks>
    /// The thumb's place and length depend on the rows in sight there, so it is searched for among the
    /// rows; the taken place of the thumb only moves down on the way down.
    /// </remarks>
    /// <param name="thumb">The dragged thumb.</param>
    /// <param name="rows">The rows that exist.</param>
    /// <param name="tops">Their tops.</param>
    /// <param name="heights">Their heights.</param>
    /// <param name="last">The lowest top of a sight that they fill.</param>
    /// <param name="room">The height of the sight.</param>
    /// <returns>The top, from the first row that exists; null while the rows there are missing.</returns>
    private int? TopAt(Dragged thumb, RowRange rows, int[] tops, int[] heights, int last, int room)
    {
        double At(int y)
        {
            int part = PartAt(rows.First, tops, heights, y);
            return Scroll.Taken(thumb.Track, thumb.Grab, part, PartAt(rows.First, tops, heights, y + room) - part, Total * PartsPerRow);
        }

        if ((rows.First > 0 && At(0) > thumb.Y) || (rows.End < Total && At(last) < thumb.Y))
        {
            return null;
        }

        int low = 0;
        while (low < last)
        {
            int middle = (low + last) / 2;
            (low, last) = At(middle) < thumb.Y ? (middle + 1, last) : (low, middle);
        }

        return low;
    }

    /// <summary>
    /// Finds the place at a height, measured from the rows that exist: past them it counts from the
    /// first or the last of them.
    /// </summary>
    /// <param name="first">The number of the first row that exists.</param>
    /// <param name="tops">The tops of the rows that exist.</param>
    /// <param name="heights">Their heights.</param>
    /// <param name="y">The height, from the top of the first row that exists.</param>
    /// <returns>The place.</returns>
    private static Spot SpotAt(int first, int[] tops, int[] heights, int y)
    {
        int at = 0;
        while (at < heights.Length - 1 && tops[at] + heights[at] <= y)
        {
            at++;
        }

        return new Spot(first + at, y - tops[at]);
    }

    /// <summary>
    /// Tells which row lies at a place, by the average height only for the pixels past its row.
    /// </summary>
    /// <param name="spot">The place.</param>
    /// <param name="height">The height of its row.</param>
    /// <returns>The row, which may lie before the first or past the last there is.</returns>
    private int RowAt(Spot spot, int height) =>
        spot.Past < 0 ? spot.Row + (int)Math.Floor((double)spot.Past / _rowHeight)
        : spot.Past < height ? spot.Row
        : spot.Row + 1 + (spot.Past - height) / _rowHeight;

    /// <summary>
    /// Notes the rows to ask for while those that exist end less than half a sight from the place the
    /// box goes to: those in sight there, a sight above and below them, and the row the place counts
    /// from, without which it could not be found.
    /// </summary>
    /// <param name="rows">The rows that exist, none while they do not reach that place.</param>
    /// <param name="top">The row at the top of the sight there, as far as it is known.</param>
    /// <param name="room">The height of the sight.</param>
    private void Ask(RowRange rows, int top, int room)
    {
        int page = (int)Math.Min((long)(room / _rowHeight + 1) * _stretch, Math.Max(Total, 1));
        int start = Math.Clamp(top, 0, Math.Max(Total - page, 0));
        RowRange near = RowRange.Between(start - page / 2, start + page + page / 2, Total);
        RowRange wanted = RowRange.Between(Math.Min(start - page, _goal.Row), Math.Max(start + 2 * page, _goal.Row + 1), Total);
        _wanted = near.Count == 0 || rows.Holds(near) || wanted == _asked ? null : wanted;
    }

    /// <summary>
    /// Tells which part of a row lies at a height.
    /// </summary>
    /// <param name="first">The number of the first row that exists.</param>
    /// <param name="tops">The tops of the rows that exist.</param>
    /// <param name="heights">Their heights.</param>
    /// <param name="y">The height, from the top of the first row that exists.</param>
    /// <returns>The part, counted over all rows.</returns>
    private static int PartAt(int first, int[] tops, int[] heights, int y)
    {
        int index = Array.FindLastIndex(tops, start => start <= y);
        return index < 0 ? first * PartsPerRow : (first + index) * PartsPerRow + Math.Min((y - tops[index]) * PartsPerRow / Math.Max(heights[index], 1), PartsPerRow);
    }
}
