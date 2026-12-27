//----------------------------------------------------------------
//  Scroll.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Scrolled a box by the number of its rows
//                            - Kept the thumb long enough to take
//                            - Moved a list or a box by a step and told how long a page is
//      Paulinchen  2026-12-22: Let a box that kept to its end go once the player scrolls it
//      Paulinchen  2026-11-15: Kept the heading rows after a list's last row in sight with the cursor on that row
//      Paulinchen  2026-11-09: Found rows and tracks inside what is left of a list's or a box's padding
//      Paulinchen  2026-11-01: Found where in its cell a point on a list lies
//      Paulinchen  2026-10-30: Kept a heading row in sight over the row under it and left heading rows to no point
//      Paulinchen  2026-10-29: Scrolled a list that shows its rows in columns by its lines, and found the row under a
//                              point in them
//      Paulinchen  2026-10-28: Created
//
//----------------------------------------------------------------

using System;
using MGQParadox.ModFramework.Ui.Layout;

namespace MGQParadox.ModFramework.Ui.Tree;

/// <summary>
/// The scrolling of lists and of boxes that scroll what they hold: where they start, the
/// scrollbar's thumb as the scripts draw it (Style.draw_scrollbar), and a list's cursor kept in sight.
/// A list scrolls by lines, a box by pixels; a list of one row a line scrolls by its rows. The
/// scrollbar of a box that knows how many rows there are counts in those, see <see cref="RowScroll"/>.
/// </summary>
internal static class Scroll
{
    /// <summary>
    /// Rows of a list one notch of the wheel scrolls, as the game's lists with the mouse rule do.
    /// </summary>
    public const int WheelRows = 1;

    /// <summary>
    /// Pixels of a box one notch of the wheel scrolls, one line.
    /// </summary>
    public const int WheelPixels = Node.DefaultRowHeight;

    /// <summary>
    /// Pixels at the right of a scrolling component a press takes the scrollbar in, wider than the
    /// bar the scripts draw so it is easy to hit.
    /// </summary>
    public const int BarGrab = 8;

    /// <summary>
    /// The thumb's least length, which the scripts read by <see cref="ComponentTree.ThumbTopic"/>.
    /// </summary>
    public const int ThumbLeast = 16;

    /// <summary>
    /// Pixels at the right of a list its rows, or of a text its lines, leave to the scrollbar while
    /// it scrolls, List::BAR_ROOM in the scripts.
    /// </summary>
    public const int BarRoom = 8;

    /// <summary>
    /// Keeps where a component starts within what it holds.
    /// </summary>
    /// <param name="node">The list or box.</param>
    /// <param name="top">Where it would start.</param>
    /// <returns>Where it starts.</returns>
    public static int Clamp(Node node, int top) => Math.Max(Math.Min(top, node.ScrollTotal - node.ScrollShown), 0);

    /// <summary>
    /// Scrolls a component to a start.
    /// </summary>
    /// <param name="node">The list, or the box that scrolls by pixels.</param>
    /// <param name="top">Where it would start.</param>
    /// <returns>Whether it moved.</returns>
    public static bool To(Node node, int top)
    {
        node.ScrollsToEnd = false;
        int kept = Clamp(node, top);
        if (kept == node.ScrollTop)
        {
            return false;
        }

        node.ScrollTop = kept;
        return true;
    }

    /// <summary>
    /// Scrolls a component by a step.
    /// </summary>
    /// <param name="node">The list or box.</param>
    /// <param name="step">The lines of a list or the pixels of a box, negative up.</param>
    /// <returns>Whether it moved.</returns>
    public static bool By(Node node, int step)
    {
        if (node.RowScroll is not { } rows)
        {
            return To(node, node.ScrollTop + step);
        }

        node.ScrollsToEnd = false;
        node.MarkDirty();
        return rows.By(step);
    }

    /// <summary>
    /// Tells the step of a page.
    /// </summary>
    /// <param name="node">The list or box, laid out.</param>
    /// <returns>The lines of a list or the pixels of a box.</returns>
    public static int PageStep(Node node) => Math.Max(node.RowScroll is null ? node.ScrollShown : node.Room.Inside(node.Rect ?? default).Height, 1);

    /// <summary>
    /// Tells where a component's scrollbar runs: a list's whole height, a box's inside its padding.
    /// </summary>
    /// <param name="node">The list or box, laid out.</param>
    /// <returns>The track.</returns>
    public static LayoutRect Track(Node node)
    {
        LayoutRect rect = node.Rect ?? default;
        return node.Kind == NodeKind.List ? rect : node.Room.Inside(rect) with { X = rect.X, Width = rect.Width };
    }

    /// <summary>
    /// Tells whether a point lies on a component's scrollbar.
    /// </summary>
    /// <param name="node">The list or box.</param>
    /// <param name="x">The point's left.</param>
    /// <param name="y">The point's top.</param>
    /// <returns>Whether it does; never while all it holds shows.</returns>
    public static bool OnBar(Node node, int x, int y)
    {
        LayoutRect track = Track(node);
        return node.Overflows && track.Contains(x, y) && x >= track.X + track.Width - BarGrab;
    }

    /// <summary>
    /// Tells where the thumb is, as the scripts draw it.
    /// </summary>
    /// <param name="node">The list or box.</param>
    /// <returns>The thumb's top on the screen and its length.</returns>
    public static (int Top, int Length) Thumb(Node node)
    {
        LayoutRect track = Track(node);
        int length = (int)ThumbLength(track.Height, node.ScrollShown, node.ScrollTotal);
        return (track.Y + (int)ThumbTop(track.Height, length, node.ScrollTop, node.ScrollShown, node.ScrollTotal), length);
    }

    /// <summary>
    /// Tells where on a component's thumb a point takes it.
    /// </summary>
    /// <param name="node">The list or box.</param>
    /// <param name="y">The point's top.</param>
    /// <returns>The share of the thumb over the point, from 0 to 1, since the thumb of unequal rows changes its length on the way.</returns>
    public static double Grab(Node node, int y)
    {
        LayoutRect track = Track(node);
        double length = ThumbLength(track.Height, node.ScrollShown, node.ScrollTotal);
        return (y - track.Y - ThumbTop(track.Height, length, node.ScrollTop, node.ScrollShown, node.ScrollTotal)) / length;
    }

    /// <summary>
    /// Tells where on its track the taken place of a thumb lies.
    /// </summary>
    /// <param name="track">The track's height.</param>
    /// <param name="grab">The share of the thumb over the place, see <see cref="Grab"/>.</param>
    /// <param name="top">Where the scrolling starts.</param>
    /// <param name="shown">How much is in sight.</param>
    /// <param name="total">How much there is.</param>
    /// <returns>The pixels from the track's top.</returns>
    public static double Taken(int track, double grab, int top, int shown, int total)
    {
        double length = ThumbLength(track, shown, total);
        return ThumbTop(track, length, top, shown, total) + grab * length;
    }

    /// <summary>
    /// Scrolls a component to where its thumb is dragged.
    /// </summary>
    /// <param name="node">The list or box.</param>
    /// <param name="y">The pointer's top.</param>
    /// <param name="grab">Where on the thumb the pointer took it, see <see cref="Grab"/>.</param>
    /// <returns>Whether it moved.</returns>
    public static bool DragThumb(Node node, int y, double grab)
    {
        LayoutRect track = Track(node);
        double length = ThumbLength(track.Height, node.ScrollShown, node.ScrollTotal);
        double room = track.Height - length;
        double share = room > 0 ? Math.Clamp((y - track.Y - grab * length) / room, 0, 1) : 0;
        if (node.RowScroll is not { } rows)
        {
            return To(node, (int)Math.Round(share * (node.ScrollTotal - node.ScrollShown), MidpointRounding.AwayFromZero));
        }

        node.ScrollsToEnd = false;
        node.MarkDirty();
        rows.Drag(share, y - track.Y, grab, track.Height);
        return true;
    }

    /// <summary>
    /// Tells the thumb's length.
    /// </summary>
    /// <param name="track">The track's height.</param>
    /// <param name="shown">How much is in sight.</param>
    /// <param name="total">How much there is.</param>
    /// <returns>The pixels.</returns>
    private static double ThumbLength(int track, int shown, int total) => Math.Min(Math.Max((double)track * shown / Math.Max(total, 1), ThumbLeast), track);

    /// <summary>
    /// Tells where on its track the thumb's top lies.
    /// </summary>
    /// <param name="track">The track's height.</param>
    /// <param name="length">The thumb's length.</param>
    /// <param name="top">Where the scrolling starts.</param>
    /// <param name="shown">How much is in sight.</param>
    /// <param name="total">How much there is.</param>
    /// <returns>The pixels from the track's top.</returns>
    private static double ThumbTop(int track, double length, int top, int shown, int total)
    {
        int over = total - shown;
        return over > 0 ? (track - length) * Math.Clamp(top, 0, over) / over : 0;
    }

    /// <summary>
    /// Scrolls a list so its cursor's line shows, with the heading row right over it in a list of
    /// one row a line, and on the last row that takes the cursor the heading rows after it too, such
    /// as a note at the list's end.
    /// </summary>
    /// <param name="list">The list.</param>
    public static void ShowCursor(Node list)
    {
        if (list.Cursor < 0)
        {
            return;
        }

        int line = list.Cursor / list.RowCells;
        int top = list.RowCells == 1 && list.HeadingRows.Contains(list.Cursor - 1) ? line - 1 : line;
        int bottom = StopFrom(list, list.Cursor + 1, 1) is null ? Math.Min((list.Rows - 1) / list.RowCells, line + list.ScrollShown - 1) : line;
        if (top < list.ScrollTop)
        {
            To(list, top);
        }
        else if (list.ScrollShown > 0 && bottom >= list.ScrollTop + list.ScrollShown)
        {
            To(list, bottom - list.ScrollShown + 1);
        }
    }

    /// <summary>
    /// Moves a list's cursor onto the lines it shows, in the same column, after the list scrolled
    /// away from it.
    /// </summary>
    /// <param name="list">The list.</param>
    /// <returns>The row the cursor moves to, null when it stays.</returns>
    public static int? CursorInSight(Node list)
    {
        if (list.Cursor < 0 || list.ScrollShown <= 0)
        {
            return null;
        }

        int line = Math.Min(Math.Max(list.Cursor / list.RowCells, list.ScrollTop), list.ScrollTop + list.ScrollShown - 1);
        int row = Math.Min(line * list.RowCells + list.Cursor % list.RowCells, list.Rows - 1);
        int toward = row < list.Cursor ? 1 : -1;
        row = StopFrom(list, row, toward) ?? StopFrom(list, row, -toward) ?? list.Cursor;
        return row == list.Cursor ? null : row;
    }

    /// <summary>
    /// Tells which row of a list lies under a point: its line by the point's top and, in a list of
    /// several rows a line, its column by the point's left, the room the scrollbar takes left out.
    /// </summary>
    /// <param name="list">The list, laid out.</param>
    /// <param name="x">The point's left.</param>
    /// <param name="y">The point's top.</param>
    /// <returns>The row, null outside the rows and on a heading row.</returns>
    public static int? RowAt(Node list, int x, int y)
    {
        LayoutRect inner = list.Room.Inside(list.Rect ?? default);
        if (y < inner.Y || y >= inner.Y + inner.Height)
        {
            return null;
        }

        int line = list.ScrollTop + (y - inner.Y) / list.RowHeight;
        int width = inner.Width - (list.Overflows ? BarRoom : 0);
        int column = list.RowCells == 1 || width <= 0 ? 0 : Math.Min(Math.Max((x - inner.X) * list.RowCells / width, 0), list.RowCells - 1);
        int row = line * list.RowCells + column;
        return row < list.Rows && !list.HeadingRows.Contains(row) ? row : null;
    }

    /// <summary>
    /// Finds where in its cell a point on a list lies, from the cell's left.
    /// </summary>
    /// <param name="list">The list, laid out.</param>
    /// <param name="x">The point's left.</param>
    /// <returns>The pixels from the left of the cell under the point.</returns>
    public static int XInCell(Node list, int x)
    {
        LayoutRect inner = list.Room.Inside(list.Rect ?? default);
        int width = inner.Width - (list.Overflows ? BarRoom : 0);
        int local = x - inner.X;
        return list.RowCells == 1 || width <= 0 ? local : local - Math.Min(Math.Max(local * list.RowCells / width, 0), list.RowCells - 1) * width / list.RowCells;
    }

    /// <summary>
    /// Finds the first row of a list that takes the cursor, from a row on by a step of rows: the row
    /// itself unless it is a heading.
    /// </summary>
    /// <param name="list">The list.</param>
    /// <param name="row">The row to start at.</param>
    /// <param name="step">The rows to step by, negative up; never 0.</param>
    /// <returns>The row, null when only headings or no rows lie that way.</returns>
    public static int? StopFrom(Node list, int row, int step)
    {
        for (int at = row; at >= 0 && at < list.Rows; at += step)
        {
            if (!list.HeadingRows.Contains(at))
            {
                return at;
            }
        }

        return null;
    }
}
