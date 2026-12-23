//----------------------------------------------------------------
//  MessageTopicsTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-23: Covered the pick of a screen half for a speaker's bubble under its new name
//      Paulinchen  2026-12-22: Created
//
//----------------------------------------------------------------

using System.Linq;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Topics;
using MGQParadox.ModFramework.Ui.Messages;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers what the speech of the game's message asks C#: who speaks, whether a full-body picture
/// shows, the half of the screen a speaker's bubble stands in, and the Message log the story's lines feed.
/// </summary>
public sealed class MessageTopicsTests
{
    /// <summary>
    /// Asserts that a name box with the game's codes and an affection remark reads as the plain
    /// name for the chip, and finds the party member of that name in any case.
    /// </summary>
    [Fact]
    public void Speaker_ReadsTheNameBehindTheCodesAndTheRemark()
    {
        var ui = Context();
        var members = new RubyArray { new RubyArray { "Luka", true }, new RubyArray { "Alice", false } };

        RubyHash alice = ui.Value(MessageTopics.SpeakerTopic, new RubyHash { { "name", "\u001bC[2]alice\u001bC[0] (Affection: 12)" }, { "members", members } }).AsHash();

        Assert.Equal("alice", alice["name"].AsText());
        Assert.Equal(1, alice["member"].AsInt());
    }

    /// <summary>
    /// Asserts the speakers of the bunny scene's map in the decided order: the running event that
    /// shows its figure; the figure drawn with the actor sheet of the line's face, also for a line
    /// of "？？？", and past a flame that names itself; the nearest figure that names itself; a party
    /// member the map shows, and one it does not show for the plate; a villager who never names a
    /// figure for the box.
    /// </summary>
    [Fact]
    public void Speaker_FindsTheFigureInTheDecidedOrder()
    {
        var ui = Context();
        ui.Value(MessageTopics.ActorsTopic, new RubyArray
        {
            new RubyArray { "Ilias", "iriasu_fc4", 0, "Main02_cip", 5 },
            new RubyArray { "Rami", "rami_fc1", 0, "Evil01_cip", 5 },
        });
        var members = new RubyArray { new RubyArray { "Luka", true }, new RubyArray { "Alice", false } };
        var events = new RubyArray
        {
            new RubyArray { "Bunny Slime", "Monster01_cip", 2, true },
            new RubyArray { "Ilias", "", 0, false },
            new RubyArray { "", "Main02_cip", 5, true },
            new RubyArray { "Rami", "!Flame", 0, false },
            new RubyArray { "", "Evil01_cip", 5, true },
            new RubyArray { "Slime Girl A", "Slime01_cip", 0, true },
            new RubyArray { "", "People7", 6, true },
        };
        (int, int) Who(string name, string face, int running)
        {
            RubyHash found = ui.Value(MessageTopics.SpeakerTopic, new RubyHash
            {
                { "name", name }, { "face", face }, { "face_index", 0 }, { "members", members }, { "running", running }, { "events", events },
            }).AsHash();
            return (found["member"].AsInt(), found["event"].AsInt());
        }

        Assert.Equal((-1, 0), Who("Bunny Slime", "", 0));
        Assert.Equal((-1, 2), Who("Ilias", "iriasu_fc4", 1));
        Assert.Equal((-1, 2), Who("？？？", "iriasu_fc4", 1));
        Assert.Equal((-1, 4), Who("Rami", "rami_fc1", 3));
        Assert.Equal((-1, 5), Who("Slime Girl A", "", 0));
        Assert.Equal((0, -1), Who("Luka", "luka_fc1", 0));
        Assert.Equal((1, -1), Who("Alice", "alice_fc5", 0));
        Assert.Equal((-1, -1), Who("Hans", "", 0));
    }

    /// <summary>
    /// Asserts that the bunny scene's full-body picture makes a full-body scene in which the bunny
    /// slime's face is pictured but Luka's is not, and that a map with no such picture is none.
    /// </summary>
    [Fact]
    public void Picture_TellsAFullBodySceneAndWhoseFaceItShows()
    {
        var ui = Context();
        var shown = new RubyArray { "80_bunnyslime_st01", "light_02" };

        RubyHash bunny = ui.Value(MessageTopics.PictureTopic, new RubyHash { { "pictures", shown }, { "face", "bunnyslime_fc1" } }).AsHash();
        RubyHash luka = ui.Value(MessageTopics.PictureTopic, new RubyHash { { "pictures", shown }, { "face", "ruka_fc1" } }).AsHash();
        RubyHash map = ui.Value(MessageTopics.PictureTopic, new RubyHash { { "pictures", new RubyArray { "light_02" } }, { "face", "ruka_fc1" } }).AsHash();

        Assert.True(bunny["full_body"].AsBool());
        Assert.True(bunny["pictured"].AsBool());
        Assert.True(luka["full_body"].AsBool());
        Assert.False(luka["pictured"].AsBool());
        Assert.False(map["full_body"].AsBool());
    }

    /// <summary>
    /// Asserts that a bubble stands in the half that covers fewer characters, and with none covered
    /// on either side in the half away from the leader.
    /// </summary>
    [Fact]
    public void HalfSide_TakesTheHalfThatCoversFewerCharacters()
    {
        var ui = Context();
        var left = new RubyArray { 100, 200, 160, 80 };
        var right = new RubyArray { 450, 200, 160, 80 };
        var crowdOnTheRight = new RubyArray { Box(470, 210), Box(520, 230), Box(150, 400) };

        Assert.Equal("left", ui.Value(MessageTopics.HalfSideTopic, new RubyArray { left, right, crowdOnTheRight, 300, 354 }).AsText());
        Assert.Equal("right", ui.Value(MessageTopics.HalfSideTopic, new RubyArray { left, right, new RubyArray(), 300, 354 }).AsText());
    }

    /// <summary>
    /// Walks the Message log through a trip: a place shows above the first line said there, a battle
    /// on the same map and the return from it show no second marker, a new place with a line shows
    /// one, a line without text is left out, and the box over the Bar reads the two lines before
    /// the current one.
    /// </summary>
    [Fact]
    public void Log_ShowsAPlaceOnlyAboveTheLinesSaidThere()
    {
        var ui = Context();
        ui.Value(MessageTopics.PlaceTopic, "Iliasville Mountains");
        Line(ui, "Slime Girl A", "Yay, more food\u266a");
        Line(ui, "Luka", "Crap, guess I have to fight them!");
        ui.Value(MessageTopics.PlaceTopic, "Iliasville Mountains");
        ui.Value(MessageTopics.PlaceTopic, "Iliasville Mountains");
        Line(ui, "Bunny Slime", "\u001bC[2]Waaah...\u001bC[0]");
        ui.Value(MessageTopics.PlaceTopic, "Iliasville");
        Assert.Equal("", Line(ui, "Hans", "\u001b|").AsText());
        Line(ui, "Hans", "Hey Luka, I can't thank you enough for saving me.");

        string[] rows = ui.Value(MessageTopics.RowsTopic).AsArray().Select(Show).ToArray();
        string[] peek = ui.Value(MessageTopics.LastTopic, new RubyArray { 2, 1 }).AsArray().Select(Show).ToArray();

        Assert.Equal(["place Iliasville Mountains", "Slime Girl A", "Luka", "Bunny Slime: Waaah...", "place Iliasville", "Hans"],
                     rows.Select(row => row.StartsWith("place") || row.StartsWith("Bunny") ? row : row.Split(':')[0]).ToArray());
        Assert.Equal(["Luka", "Bunny Slime"], peek.Select(row => row.Split(':')[0]).ToArray());
    }

    /// <summary>
    /// Asserts that a full log drops its oldest lines and keeps the marker of the place their
    /// section's remaining lines were said at, a regression of the marker going with the oldest line.
    /// </summary>
    [Fact]
    public void Log_KeepsTheOldestPlaceWhileALineOfItIsLeft()
    {
        var ui = Context();
        ui.Value(MessageTopics.PlaceTopic, "Iliasville");
        for (int line = 0; line < MessageLog.MostLines + 2; line++)
        {
            Line(ui, "Hans", $"Line {line}");
        }

        string[] rows = ui.Value(MessageTopics.RowsTopic).AsArray().Select(Show).ToArray();

        Assert.Equal("place Iliasville", rows[0]);
        Assert.Equal("Hans: Line 2", rows[1]);
        Assert.Equal(MessageLog.MostLines + 1, rows.Length);
    }

    /// <summary>
    /// Asserts that a new game empties the log.
    /// </summary>
    [Fact]
    public void Log_StartsEmptyAfterClear()
    {
        var ui = Context();
        ui.Value(MessageTopics.PlaceTopic, "Iliasville");
        Line(ui, "Hans", "Thanks, Luka!");

        ui.Value(MessageTopics.ClearTopic);

        Assert.Empty(ui.Value(MessageTopics.RowsTopic).AsArray());
    }

    /// <summary>
    /// Makes a context with the message topics.
    /// </summary>
    /// <returns>The context.</returns>
    private static UiContext Context()
    {
        var ui = new UiContext();
        MessageTopics.Register(ui.Context);
        return ui;
    }

    /// <summary>
    /// Logs a story line with a face.
    /// </summary>
    /// <param name="ui">The context.</param>
    /// <param name="name">The speaker.</param>
    /// <param name="text">The text with the game's codes.</param>
    /// <returns>The plain text logged, empty for none.</returns>
    private static RubyValue Line(UiContext ui, string name, string text) =>
        ui.Value(MessageTopics.LineTopic, new RubyHash { { "name", name }, { "picture", "face" }, { "file", "x_fc1" }, { "index", 0 }, { "text", text } });

    /// <summary>
    /// Tells a row as "place Name" or "Name: text".
    /// </summary>
    /// <param name="row">The row.</param>
    /// <returns>The text.</returns>
    private static string Show(RubyValue row)
    {
        RubyArray parts = row.AsArray();
        return parts[0].AsText() == "place" ? $"place {parts[1].AsText()}" : $"{parts[1].AsText()}: {parts[5].AsText()}";
    }

    /// <summary>
    /// Makes a sprite's box.
    /// </summary>
    /// <param name="x">Its left.</param>
    /// <param name="y">Its top.</param>
    /// <returns>The box.</returns>
    private static RubyArray Box(int x, int y) => new() { x, y, 32, 48 };
}
