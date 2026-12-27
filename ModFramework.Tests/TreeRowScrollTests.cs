//----------------------------------------------------------------
//  TreeRowScrollTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Linq;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Ui;
using MGQParadox.ModFramework.Ui.Tree;
using Xunit;
using static MGQParadox.ModFramework.Tests.TreeHarness;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// A box that scrolls 50,000 rows of unequal heights and holds only those the tree asks for, which
/// the test makes in the same frame as the scripts do.
/// </summary>
public sealed class TreeRowScrollTests
{
    /// <summary>The box's id.</summary>
    private const int Box = 2;

    /// <summary>The id of row 0; the other rows count on from it.</summary>
    private const int FirstRow = 100;

    /// <summary>The height of the box.</summary>
    private const int Room = 200;

    /// <summary>The tree.</summary>
    private readonly TreeHarness _tree = new();

    /// <summary>The rows the box holds.</summary>
    private readonly SortedSet<int> _held = [];

    /// <summary>The place of every row the tree told.</summary>
    private readonly Dictionary<int, int> _tops = [];

    /// <summary>How many rows there are.</summary>
    private int _total;

    /// <summary>The row three times as high as the box, null for none.</summary>
    private int? _high;

    /// <summary>
    /// Asserts that a box told to keep to its end opens there and keeps there as a row is added, that
    /// its dragged thumb reaches the first row and the wheel and Page Down go on from there, and that
    /// no frame shows a gap.
    /// </summary>
    [Fact]
    public void Scrolling_FromTheEndToTheFirstRow_NeverShowsAGap()
    {
        Open(50_000);
        Step(Set(Box, "scroll_end", true));
        Assert.Equal(Room, Bottom(49_999));
        Assert.True(_held.Count < 40);

        _total++;
        Step(Set(Box, "row_total", _total));
        Assert.Equal(Room, Bottom(50_000));

        _tree.Point(297, Room - 2);
        _tree.Input.Down.Add(LeftButton);
        Step();
        for (int y = Room - 2; y >= 0; y -= 20)
        {
            _tree.Point(297, y);
            Step();
        }

        _tree.Point(297, 0);
        Step();
        _tree.Input.Down.Clear();
        Step();
        Assert.Equal(0, _tops[0]);

        Drag(0, Room - 1);
        Assert.Equal(Room, Bottom(50_000));
        Drag(Room - 1, 0);
        Assert.Equal(0, _tops[0]);

        _tree.Input.Notches = -1;
        Step();
        _tree.Input.Down.Add(ComponentTree.PageDownKey);
        for (int page = 1; page <= 10; page++)
        {
            Step(buttons: Repeated(UiButton.R));
            Assert.Equal(Scroll.WheelPixels + page * Room, Place());
        }
    }

    /// <summary>
    /// Asserts that a row the scripts go to lies at the top, that one near the end stops with the last
    /// row's end in sight, and that LEFT and RIGHT are told to the scripts.
    /// </summary>
    [Fact]
    public void GoingToARow_PutsItAtTheTop_AndStopsAtTheEnd()
    {
        Open(50_000);
        Step(Set(Box, "scroll_row", 25_000));
        Assert.Equal(0, _tops[25_000]);
        Step(Set(Box, "scroll_row", 49_999));
        Assert.Equal(Room, Bottom(49_999));
        Assert.Contains("2 side -1", Events(_tree.Press(UiButton.Left)));
        Assert.Contains("2 side 1", Events(_tree.Press(UiButton.Right)));
    }

    /// <summary>
    /// Asserts that a row three times as high as the box scrolls through whole, down and up, by the
    /// line, the wheel and the page, each step as far as it is anywhere else.
    /// </summary>
    [Fact]
    public void ARowHigherThanTheBox_ScrollsThroughWhole()
    {
        _high = 20;
        Open(60);
        _tree.Point(100, 100);
        Walk(Scroll.WheelPixels, down => Step(buttons: Repeated(down ? UiButton.Down : UiButton.Up)));
        Walk(Scroll.WheelPixels, down =>
        {
            _tree.Input.Notches = down ? -1 : 1;
            Step();
        });
        Walk(Room, down =>
        {
            int key = down ? ComponentTree.PageDownKey : ComponentTree.PageUpKey;
            _tree.Input.Down.Add(key);
            Step(buttons: Repeated(down ? UiButton.R : UiButton.L));
            _tree.Input.Down.Remove(key);
        });
    }

    /// <summary>
    /// Asserts that the dragged thumb stays at the end as it is pulled past it, and that each pixel up to
    /// the first row and back to the last one's end moves on by less than the box shows, so a row three
    /// times as high shows whole on the way.
    /// </summary>
    [Fact]
    public void DraggingTheThumb_ShowsEveryPartOfTheRows()
    {
        _high = 5;
        Open(12);
        int end = Enumerable.Range(0, _total).Sum(HeightOf) - Room;
        Step(Set(Box, "scroll_end", true));
        Assert.Equal(end, Place());

        _tree.Point(297, Room - 2);
        _tree.Input.Down.Add(LeftButton);
        Step();
        _tree.Point(297, Room - 1);
        Step();
        Assert.Equal(end, Place());

        foreach (int way in new[] { -1, 1 })
        {
            for (int moved = 1; moved < Room; moved++)
            {
                int before = Place();
                _tree.Point(297, way < 0 ? Room - 1 - moved : moved);
                Step();
                Assert.InRange((Place() - before) * way, 0, Room - 1);
            }

            Assert.Equal(way < 0 ? 0 : end, Place());
        }
    }

    /// <summary>
    /// Asserts that rows that all fit are told as in sight once they exist, so the scripts learn which
    /// row is at the top though nothing scrolls.
    /// </summary>
    [Fact]
    public void RowsThatAllFit_AreToldOnceTheyExist()
    {
        RubyHash report = _tree.Frame(Adds(
            Node(1, null, "window", ("layer", true), ("at", Pair(0, 0)), ("size", Pair(300, Room))),
            Node(Box, 1, "box", ("scroll", true), ("grow", 1), ("row_total", 2))));
        Assert.Contains($"{Box} rows 0 2", Events(report));

        report = Make(0, 2);
        Assert.Equal([0, 200, 200], report["scroll"].AsHash()[Box].AsArray().Select(value => value.AsInt()));
    }

    /// <summary>
    /// Tells a row's height: every seventh is three times as high as the others, beside the high one.
    /// </summary>
    /// <param name="row">The row.</param>
    /// <returns>The pixels.</returns>
    private int HeightOf(int row) => row == _high ? 3 * Room : row % 7 == 0 ? 90 : 30;

    /// <summary>
    /// Steps from the first row to the end and back, and checks how far each step went.
    /// </summary>
    /// <param name="pixels">How far a step goes.</param>
    /// <param name="step">Takes a step, down or up.</param>
    private void Walk(int pixels, Action<bool> step)
    {
        int end = Enumerable.Range(0, _total).Sum(HeightOf) - Room;
        int at = 0;
        foreach (bool down in new[] { true, false })
        {
            while (at != (down ? end : 0))
            {
                at = Math.Clamp(at + (down ? pixels : -pixels), 0, end);
                step(down);
                Assert.Equal(at, Place());
            }
        }
    }

    /// <summary>
    /// Takes the thumb and drags it in one move.
    /// </summary>
    /// <param name="from">Where on the box's height it is taken.</param>
    /// <param name="to">Where it is let go.</param>
    private void Drag(int from, int to)
    {
        _tree.Point(297, from);
        Step();
        _tree.Input.Down.Add(LeftButton);
        Step();
        _tree.Point(297, to);
        Step();
        _tree.Input.Down.Clear();
        Step();
    }

    /// <summary>
    /// Tells how far the box is scrolled.
    /// </summary>
    /// <returns>The pixels from the first row's top to the top of the box.</returns>
    private int Place() => Enumerable.Range(0, TopRow()).Sum(HeightOf) - _tops[TopRow()];

    /// <summary>
    /// Tells the row at the top of the box.
    /// </summary>
    /// <returns>The row.</returns>
    private int TopRow() => _held.First(row => Bottom(row) > 0);

    /// <summary>
    /// Tells where a row the box holds ends.
    /// </summary>
    /// <param name="row">The row.</param>
    /// <returns>The pixels from the box's top.</returns>
    private int Bottom(int row) => _tops[row] + HeightOf(row);

    /// <summary>
    /// Makes the rows the tree asked for and takes the others out, as the scripts do before a frame
    /// shows.
    /// </summary>
    /// <param name="first">The first row.</param>
    /// <param name="count">How many rows.</param>
    /// <returns>What changed.</returns>
    private RubyHash Make(int first, int count)
    {
        var adds = new RubyArray();
        foreach (int row in Enumerable.Range(first, count).Where(row => !_held.Contains(row)))
        {
            RubyArray node = Node(FirstRow + row, Box, "stack", ("row_number", row), Measured(200, HeightOf(row)));
            adds.Add(new RubyArray { node[0], node[1], node[2], _held.Count > 0 && row < _held.Min ? row - first : RubyNil.Value, node[4] });
        }

        int[] gone = [.. _held.Where(row => row < first || row >= first + count)];
        _held.UnionWith(Enumerable.Range(first, count));
        _held.ExceptWith(gone);
        foreach (int row in gone)
        {
            _tops.Remove(row);
        }

        return _tree.Ui.Value(ComponentTree.LayoutTopic, new RubyHash { { "add", adds }, { "remove", new RubyArray(gone.Select(row => (RubyValue)(FirstRow + row))) } }).AsHash();
    }

    /// <summary>
    /// Takes the places of the rows a report tells.
    /// </summary>
    /// <param name="report">The report.</param>
    private void Take(RubyHash report)
    {
        if (report["rects"].IsNil)
        {
            return;
        }

        foreach ((RubyValue id, RubyValue rect) in report["rects"].AsHash())
        {
            _tops[id.AsInt() - FirstRow] = rect.AsArray()[1].AsInt();
        }
    }

    /// <summary>
    /// Opens a window with the box, the focus on it.
    /// </summary>
    /// <param name="total">How many rows there are.</param>
    private void Open(int total)
    {
        _total = total;
        Step(Adds(
            Node(1, null, "window", ("layer", true), ("at", Pair(0, 0)), ("size", Pair(300, Room))),
            Node(Box, 1, "box", ("scroll", true), ("grow", 1), ("focusable", true), ("keep_ends", true), ("sides", true), ("padding", new RubyArray { 0, 10, 0, 0 }), ("row_total", total))));
        Step(new RubyHash { { "focus", Box } });
    }

    /// <summary>
    /// Runs a frame, makes the rows the tree asks for before it shows, and checks that the rows fill
    /// the box.
    /// </summary>
    /// <param name="input">The tree's input, null for none.</param>
    /// <param name="buttons">The game's buttons.</param>
    private void Step(RubyHash? input = null, int buttons = 0)
    {
        RubyHash report = _tree.Frame(input, buttons);
        Take(report);
        while (Events(report).Select(text => text.Split(' ')).LastOrDefault(words => words[1] == "rows") is { } asked)
        {
            report = Make(int.Parse(asked[2]), int.Parse(asked[3]));
            Take(report);
        }

        int row = TopRow();
        for (int y = _tops[row]; y < Room && row < _total; row++)
        {
            Assert.Equal(y, _tops[row]);
            y += HeightOf(row);
        }

        Assert.True(row > 0 && Bottom(row - 1) >= Room);
    }
}
