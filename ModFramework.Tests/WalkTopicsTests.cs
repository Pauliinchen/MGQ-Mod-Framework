//----------------------------------------------------------------
//  WalkTopicsTests.cs
//
//  Changelog:
//      Paulinchen  2026-11-18: Added a walk across the edge of a looping map
//      Paulinchen  2026-11-16: Created
//
//----------------------------------------------------------------

using System;
using System.Linq;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Topics;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers the path of a walk to a tile, as the scripts ask for it.
/// </summary>
public sealed class WalkTopicsTests
{
    /// <summary>
    /// Asserts that the path into a room takes the door it can pass, not the nearer one whose tile
    /// opens only toward the room, and of the shortest paths the one with the fewest turns; and
    /// that a goal walled in answers none.
    /// </summary>
    [Fact]
    public void Path_GoesThroughTheDoorItCanPassWithTheFewestTurns()
    {
        var ui = new UiContext();
        WalkTopics.Register(ui.Context);
        string[] room =
        [
            "S.......",
            "#n####.#",
            "#......#",
            "#..G...#",
            "########",
        ];
        Assert.Equal(Directions("666666222444"), Walk(ui, room, (3, 3)));

        string[] walledIn =
        [
            "S..#.",
            "...#G",
            "...##",
        ];
        Assert.True(Walk(ui, walledIn, (4, 1)).IsNil);
    }

    /// <summary>
    /// Asserts that on a map that loops horizontally the window reaches across the left edge to a
    /// goal just beyond it, so the path takes the three steps over the edge, not the long way.
    /// </summary>
    [Fact]
    public void Path_CrossesTheEdgeOfALoopingMap()
    {
        var ui = new UiContext();
        WalkTopics.Register(ui.Context);
        const int mapWidth = 30, mapHeight = 5;
        var place = new RubyArray { mapWidth, mapHeight, true, false, new RubyArray { 1, 2 }, new RubyArray { new RubyArray { 28, 2 } } };
        RubyArray window = ui.Value(WalkTopics.WindowTopic, place).AsArray();

        int top = window[1].AsInt(), width = window[2].AsInt(), height = window[3].AsInt();
        var tiles = new byte[width * height];
        for (int y = 0; y < height; y++)
        {
            byte open = top + y >= 0 && top + y < mapHeight ? (byte)15 : (byte)0;
            Array.Fill(tiles, open, y * width, width);
        }

        var request = new RubyArray { width, height, RubyString.Binary(tiles), window[4], window[5] };
        Assert.Equal(Directions("444"), ui.Value(WalkTopics.PathTopic, request));
    }

    /// <summary>
    /// Asks the topic for the path from S to a goal over a map drawn in text: "." opens every side,
    /// "#" none, "n" only its lower side.
    /// </summary>
    /// <param name="ui">The context the topic is registered on.</param>
    /// <param name="rows">The map, one text a row.</param>
    /// <param name="goal">The goal's tile.</param>
    /// <returns>The topic's answer.</returns>
    private static RubyValue Walk(UiContext ui, string[] rows, (int X, int Y) goal)
    {
        int width = rows[0].Length;
        var tiles = new byte[width * rows.Length];
        (int X, int Y) start = (0, 0);
        for (int y = 0; y < rows.Length; y++)
        {
            for (int x = 0; x < width; x++)
            {
                char mark = rows[y][x];
                tiles[y * width + x] = mark switch { '#' => 0, 'n' => 1, _ => 15 };
                if (mark == 'S')
                {
                    start = (x, y);
                }
            }
        }

        var request = new RubyArray
        {
            width,
            rows.Length,
            RubyString.Binary(tiles),
            new RubyArray { start.X, start.Y },
            new RubyArray { new RubyArray { goal.X, goal.Y } },
        };
        return ui.Value(WalkTopics.PathTopic, request);
    }

    /// <summary>
    /// Makes the topic's answer of a text of the game's directions.
    /// </summary>
    /// <param name="steps">The directions, such as "6622".</param>
    /// <returns>The answer.</returns>
    private static RubyValue Directions(string steps) => new RubyArray(steps.Select(step => (RubyValue)(step - '0')));
}
