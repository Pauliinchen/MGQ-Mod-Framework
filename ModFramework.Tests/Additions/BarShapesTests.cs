//----------------------------------------------------------------
//  BarShapesTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-21: Moved into the Mod Framework's UI Additions
//                            - Measured the shapes with five window icons and with a single one, the group as wide as its buttons
//      Paulinchen  2026-11-18: Measured the shapes with the window icon cells widened for their boxes
//      Paulinchen  2026-11-16: Created
//
//----------------------------------------------------------------

using System.Linq;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Topics;

namespace MGQParadox.ModFramework.Tests.Additions;

/// <summary>
/// Covers the Bar's shapes as additions_bar.rbx asks them: the shapes each edge offers at 640 x 480, the
/// layout of each, a sixth window icon widening them, a single one narrowing them and a screen too
/// small for any of them.
/// </summary>
public sealed class BarShapesTests
{
    /// <summary>
    /// The window icons of five windows: the first with its badge's room, then four without.
    /// </summary>
    private static readonly RubyArray OwnIcons = [29, 22, 22, 22, 22];

    /// <summary>
    /// The context the topics answer on.
    /// </summary>
    private readonly UiContext _topics = new();

    /// <summary>
    /// Registers the topics.
    /// </summary>
    public BarShapesTests()
    {
        BarTopics.Register(_topics.Context);
    }

    /// <summary>
    /// Asserts a player's way through the shapes: at 640 x 480 the top and bottom edges offer the
    /// four shapes that fit with every box and leave the least message, the near and the too tall
    /// ones dropped; the left and right edges only the three narrow ones; each shape lays its groups
    /// out as the mockups draw them; a sixth icon widens the one row and a single one narrows it, the
    /// group as wide as its buttons; a low screen
    /// without room for the one row starts in the lowest shape it offers; a screen with no room for
    /// the message offers the one row on the bottom edge alone.
    /// </summary>
    [Fact]
    public void Shapes_FitEveryBoxAndLeaveTheMessage()
    {
        RubyHash offer = Shapes(OwnIcons, [640, 480]);
        string[][] wide = [["10x1 side", "520x32"], ["5x2 side", "304x60"], ["5x2 stacked", "150x132"], ["1x10 side", "116x284"]];
        Assert.Equal(wide, Edge(offer, "bottom"));
        Assert.Equal(wide, Edge(offer, "top"));
        string[][] narrow = [["5x2 stacked", "150x132"], ["2x5 stacked", "66x328"], ["1x10 side", "116x284"]];
        Assert.Equal(narrow, Edge(offer, "left"));
        Assert.Equal(narrow, Edge(offer, "right"));
        Assert.Equal("10x1 side", offer["default"].AsArray()[2].AsText());

        RubyHash shapes = offer["shapes"].AsHash();
        Assert.Equal((5, 2, 73, 2, 62, 2, false), Layout(shapes["5x2 side"].AsHash()));
        Assert.Equal((5, 2, 138, 1, 138, 1, true), Layout(shapes["5x2 stacked"].AsHash()));
        Assert.Equal((2, 5, 54, 3, 54, 3, true), Layout(shapes["2x5 stacked"].AsHash()));
        Assert.Equal((1, 10, 29, 5, 30, 3, false), Layout(shapes["1x10 side"].AsHash()));

        RubyHash six = Shapes([29, 22, 22, 22, 22, 22], [640, 480]);
        Assert.Equal(["10x1 side", "542x32"], Edge(six, "bottom")[0]);
        RubyHash one = Shapes([22], [640, 480]);
        Assert.Equal(["10x1 side", "425x32"], Edge(one, "bottom")[0]);

        RubyHash low = Shapes(OwnIcons, [320, 240]);
        Assert.Equal(("5x2 side", "5x2 side"), (Edge(low, "bottom")[0][0], low["default"].AsArray()[2].AsText()));
        RubyHash small = Shapes(OwnIcons, [320, 180]);
        Assert.Equal([["10x1 side", "520x32"]], Edge(small, "bottom"));
        Assert.Empty(Edge(small, "left"));

        Assert.Equal(
            [
                "bar: 4 shapes on the top and bottom edges, 3 on the left and right, for 10 slots, 5 icon cells, 3 frames at 640 x 480, least message 376 x 168",
                "bar: 4 shapes on the top and bottom edges, 3 on the left and right, for 10 slots, 6 icon cells, 3 frames at 640 x 480, least message 376 x 168",
                "bar: 6 shapes on the top and bottom edges, 5 on the left and right, for 10 slots, 1 icon cell, 3 frames at 640 x 480, least message 376 x 168",
                "bar: 1 shape on the top and bottom edges, 0 on the left and right, for 10 slots, 5 icon cells, 3 frames at 320 x 240, least message 376 x 168",
                "bar: 1 shape on the top and bottom edges, 0 on the left and right, for 10 slots, 5 icon cells, 3 frames at 320 x 180, least message 376 x 168",
                "bar: no shape leaves the least message at 320 x 180, the message may cover the Bar",
            ],
            _topics.Log.Lines.Where(line => line.StartsWith("bar:", System.StringComparison.Ordinal)));
    }

    /// <summary>
    /// Asks the shapes of a Bar of ten slots and three frames with the least message of the newest
    /// translation.
    /// </summary>
    /// <param name="icons">The icon cells' widths.</param>
    /// <param name="screen">The screen's size.</param>
    /// <returns>The answer.</returns>
    private RubyHash Shapes(RubyArray icons, RubyArray screen) =>
        _topics.Value(BarTopics.Shapes, new RubyHash { { "slots", 10 }, { "icons", icons }, { "frames", 3 }, { "screen", screen }, { "message", new RubyArray { 376, 168 } } })
            .AsHash();

    /// <summary>
    /// Lists an edge's shapes by name and size.
    /// </summary>
    /// <param name="offer">The answer.</param>
    /// <param name="edge">The edge, such as "left".</param>
    /// <returns>Each shape's name and "WxH".</returns>
    private static string[][] Edge(RubyHash offer, string edge) =>
        [.. offer["edges"].AsHash()[edge].AsArray().Select(size => new[] { size.AsArray()[2].AsText(), $"{size.AsArray()[0].AsInt()}x{size.AsArray()[1].AsInt()}" })];

    /// <summary>
    /// Reads how a shape lays its groups out.
    /// </summary>
    /// <param name="shape">The shape's layout.</param>
    /// <returns>The slots across and their rows, the icons' width and rows, the frames' width and rows, and whether it is stacked.</returns>
    private static (int, int, int, int, int, int, bool) Layout(RubyHash shape)
    {
        RubyArray slots = shape["slots"].AsArray();
        RubyArray icons = shape["icons"].AsArray();
        RubyArray frames = shape["frames"].AsArray();
        return (slots[0].AsInt(), slots[1].AsInt(), icons[0].AsInt(), icons[1].AsInt(), frames[0].AsInt(), frames[1].AsInt(), shape["stacked"].AsBool());
    }
}
