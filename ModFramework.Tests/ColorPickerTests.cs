//----------------------------------------------------------------
//  ColorPickerTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-03: Checked that a color picked from Recent stays at its place there
//      Paulinchen  2026-12-02: Checked the most colors a row holds in the answer of the rows
//                            - Created
//
//----------------------------------------------------------------

using System;
using System.Linq;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Topics;
using MGQParadox.ModFramework.Ui;
using MGQParadox.ModFramework.Ui.Pickers;
using static MGQParadox.ModFramework.Tests.TreeHarness;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers the hive color picker as a player uses it: its hexagons and greys, a walk over them by the
/// arrows and the pointer, and the jump key that leaves it; the color field of its spectrum; and the
/// Recent and Saved rows every picker shares.
/// </summary>
public sealed class ColorPickerTests
{
    /// <summary>
    /// Windows' code of the left Ctrl key, the jump key by default.
    /// </summary>
    private const int CtrlKey = 0x11;

    /// <summary>
    /// The tree run tick by tick.
    /// </summary>
    private readonly TreeHarness _tree = new();

    /// <summary>
    /// Asserts that a hive of 10 rings holds 331 hexagons and 21 greys, white in the middle, the
    /// full colors halfway out and dark ones at the edge, red at the top and cyan at the bottom; that
    /// the topic lays them out in thousandths of a pixel within the room asked.
    /// </summary>
    [Fact]
    public void Hive_HoldsItsRingsAndGreys()
    {
        HiveModel hive = HiveModel.Of(10);
        Assert.Equal(331, hive.HiveCount);
        Assert.Equal(352, hive.Count);
        Assert.Equal(1000, hive.Cells[0].Light);
        HiveCell top = hive.Cells.Take(hive.HiveCount).Where(cell => cell.Column == 10).MinBy(cell => cell.Y)!;
        HiveCell bottom = hive.Cells.Take(hive.HiveCount).Where(cell => cell.Column == 10).MaxBy(cell => cell.Y)!;
        Assert.Equal((0, 91), (top.Hue, top.Light));
        Assert.Equal((180, 91), (bottom.Hue, bottom.Light));
        Assert.Equal([255, 0], new[] { hive.Cells[hive.HiveCount].Grey, hive.Cells[^1].Grey });

        var ui = new UiContext();
        PickerTopics.Register(ui.Context);
        RubyHash laid = ui.Value(PickerTopics.HiveTopic, new RubyArray { 10, 480, 552 }).AsHash();
        RubyArray cells = laid["cells"].AsArray();
        Assert.Equal(352, cells.Count);
        Assert.Equal(new RubyArray { 240000, 252000, 0, 1000, -1 }, cells[0]);
        Assert.Equal(13856, laid["side"].AsInt());
    }

    /// <summary>
    /// Asserts that the arrows walk the hive: Up and Down in a column, Down past its bottom into the
    /// greys and Up back, Left and Right keep to the height the walk started at, and an arrow at an
    /// edge stays without a sound; that the jump key leaves the hive; that a press picks the
    /// hexagon under the pointer, a drag picks those it passes and the release tells done; and that
    /// the resting pointer tells the hexagon under it.
    /// </summary>
    [Fact]
    public void Hive_WalksByArrowsAndPicksByThePointer()
    {
        HiveModel hive = HiveModel.Of(2);
        RubyHash opened = _tree.Frame(Adds(
            Node(1, null, "window", ("layer", true), ("at", Pair(0, 0)), ("size", Pair(400, 400))),
            Node(2, 1, "plane", ("plane", new RubyArray { "hive", 2 }), ("number", 0), ("at", Pair(0, 0)), ("measured", Pair(110, 140))),
            Node(3, 1, "button", ("at", Pair(0, 200)), ("size", Pair(100, 24)))));
        _tree.Frame(new RubyHash { { "focus", 2 } });

        int? Moved(RubyHash report) => Events(report).Where(line => line.StartsWith("2 spot", StringComparison.Ordinal)).Select(line => (int?)int.Parse(line.Split(' ')[2])).FirstOrDefault();
        int Spot(RubyHash report) => Moved(report) ?? -1;
        int up = Spot(_tree.Repeat(UiButton.Up));
        Assert.Equal((2, 1), (hive.Cells[up].Column, hive.Cells[up].Row));
        int right = Spot(_tree.Repeat(UiButton.Right));
        int back = Spot(_tree.Repeat(UiButton.Right));
        Assert.Equal(hive.Cells[up].Y, hive.Cells[back].Y);
        Assert.Equal(hive.Cells[up].Y - 0.5, hive.Cells[right].Y);

        int grey = 0;
        for (int step = 0; step < 6; step++)
        {
            grey = Moved(_tree.Repeat(UiButton.Down)) ?? grey;
        }

        Assert.True(grey >= hive.HiveCount);
        RubyHash edge = _tree.Repeat(UiButton.Down);
        Assert.DoesNotContain(Events(edge), line => line.StartsWith("2 spot", StringComparison.Ordinal));
        Assert.Empty(Cues(edge));
        int column = hive.Cells[Spot(_tree.Repeat(UiButton.Up))].Column;
        Assert.Equal(hive.Cells[grey].Column, column);
        Assert.Equal(2, Focus(_tree.Repeat(UiButton.Up)) ?? 2);
        Assert.Contains("3 focus", Events(_tree.Press(UiButton.Down, CtrlKey)));

        int[] room = Rect(opened, 2);
        double unit = hive.CellHeight(room[2], room[3]);
        HiveCell middle = hive.Cells[0];
        HiveCell last = hive.Cells[hive.HiveCount - 1];
        _tree.Point(room[0] + (int)(hive.LeftIn(room[2], room[3]) + (middle.X * unit)), room[1] + (int)(middle.Y * unit));
        Assert.Contains("2 preview 0", Events(_tree.Frame()));
        _tree.Input.Down.Add(LeftButton);
        Assert.Contains("2 pick 0", Events(_tree.Frame()));
        _tree.Point(room[0] + (int)(hive.LeftIn(room[2], room[3]) + (last.X * unit)), room[1] + (int)(last.Y * unit));
        Assert.Equal([$"2 pick {hive.HiveCount - 1}"], Events(_tree.Frame()));
        _tree.Input.Down.Remove(LeftButton);
        Assert.Equal([$"2 done {hive.HiveCount - 1}"], Events(_tree.Frame()));
    }

    /// <summary>
    /// Asserts that a color field's arrows step a few cells and stop at its edge, and that a press
    /// picks the cell under the pointer.
    /// </summary>
    [Fact]
    public void Field_StepsByArrowsAndPicksByThePointer()
    {
        RubyHash opened = _tree.Frame(Adds(
            Node(1, null, "window", ("layer", true), ("at", Pair(0, 0)), ("size", Pair(400, 300))),
            Node(2, 1, "plane", ("plane", new RubyArray { "grid", 361, 101, 5 }), ("number", (101 * 361) - 1), ("at", Pair(0, 0)), ("measured", Pair(361, 101)))));
        _tree.Frame(new RubyHash { { "focus", 2 } });
        Assert.Equal([$"2 spot {(101 * 361) - 6}"], Events(_tree.Repeat(UiButton.Left)));
        Assert.Empty(Events(_tree.Repeat(UiButton.Down)));
        Assert.Equal([$"2 spot {(96 * 361) - 6}"], Events(_tree.Repeat(UiButton.Up)));

        int[] room = Rect(opened, 2);
        _tree.Point(room[0] + 90, room[1] + 20);
        _tree.Frame();
        Assert.Contains($"2 pick {(20 * 101 / room[3] * 361) + (90 * 361 / room[2])}", Events(_tree.Click()));
    }

    /// <summary>
    /// Asserts that Recent keeps the newest color first, keeps a color picked again at its place and
    /// drops the oldest past eleven; that Saved keeps a color once and a 12th drops the oldest; and
    /// that the rows kept in the settings come back, what is no color left out.
    /// </summary>
    [Fact]
    public void Rows_KeepRecentNewestFirstAndDropTheOldestSaved()
    {
        var ui = new UiContext();
        PickerTopics.Register(ui.Context);
        for (int color = 1; color <= 12; color++)
        {
            ui.Value(PickerTopics.RowsTopic, new RubyHash { { "use", $"#0000{color:X2}" } });
        }

        RubyArray rows = ui.Value(PickerTopics.RowsTopic, new RubyHash { { "use", "#00000a" } }).AsArray();
        Assert.Equal(["#00000C", "#00000B", "#00000A"], rows[0].AsArray().Take(3).Select(color => color.AsText()));
        Assert.Equal(11, rows[0].AsArray().Count);
        Assert.DoesNotContain(rows[0].AsArray(), color => color.AsText() == "#000001");

        for (int color = 1; color <= 12; color++)
        {
            rows = ui.Value(PickerTopics.RowsTopic, new RubyHash { { "save", $"#FF00{color:X2}" } }).AsArray();
        }

        rows = ui.Value(PickerTopics.RowsTopic, new RubyHash { { "save", "#FF0005" } }).AsArray();
        Assert.Equal(["#FF0002", "#FF000C"], new[] { rows[1].AsArray()[0].AsText(), rows[1].AsArray()[^1].AsText() });
        Assert.Equal(11, rows[1].AsArray().Count);
        Assert.Equal("red is no color; give \"#RRGGBB\".", ui.Value(PickerTopics.RowsTopic, new RubyHash { { "save", "red" } }).AsText());

        rows = ui.Value(PickerTopics.RowsTopic, new RubyHash { { "restore", new RubyArray { new RubyArray { "#123456", "nope" }, new RubyArray { "#ABCDEF" } } } }).AsArray();
        Assert.Equal(new RubyArray { new RubyArray { "#123456" }, new RubyArray { "#ABCDEF" }, SwatchRows.Most }, rows);
    }
}
