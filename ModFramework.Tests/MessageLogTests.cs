//----------------------------------------------------------------
//  MessageLogTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Created
//
//----------------------------------------------------------------

using System;
using System.IO;
using System.Linq;
using System.Text;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Tests.Mods;
using MGQParadox.ModFramework.Topics;
using MGQParadox.ModFramework.Ui.Messages;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers the Message log as the scripts reach it: the rows the story's lines and places make, the
/// history that keeps all of them on the disk, and what each save finds again of it.
/// </summary>
public sealed class MessageLogTests : IDisposable
{
    /// <summary>
    /// The game's folder.
    /// </summary>
    private readonly TempFolder _game = new();

    /// <summary>
    /// The game that runs, as each test starts it.
    /// </summary>
    private UiContext _ui;

    /// <summary>
    /// Starts a game.
    /// </summary>
    public MessageLogTests()
    {
        _ui = Start();
    }

    /// <inheritdoc />
    public void Dispose()
    {
        _ui.Context.Close();
        _game.Dispose();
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
        Place("Iliasville Mountains");
        Line("Slime Girl A", "Yay, more food\u266a");
        Line("Luka", "Crap, guess I have to fight them!");
        Place("Iliasville Mountains");
        Place("Iliasville Mountains");
        Line("Bunny Slime", "\u001bC[2]Waaah...\u001bC[0]");
        Place("Iliasville");
        Assert.Equal("", Line("Hans", "\u001b|"));
        Line("Hans", "Hey Luka, I can't thank you enough for saving me.");

        Assert.Equal(["place Iliasville Mountains", "Slime Girl A: Yay, more food\u266a", "Luka: Crap, guess I have to fight them!", "Bunny Slime: Waaah...", "place Iliasville", "Hans: Hey Luka, I can't thank you enough for saving me."], Log());
        Assert.Equal(["Luka: Crap, guess I have to fight them!", "Bunny Slime: Waaah..."], Shown(_ui.Value(MessageTopics.LastTopic, new RubyArray { 2, 1 })));
    }

    /// <summary>
    /// Asserts that the log has every line though a save keeps the newest alone, with the marker of
    /// the place its oldest line was said at, a regression of the marker going with the oldest line,
    /// and that the places around a row are found.
    /// </summary>
    [Fact]
    public void Log_HasNoLimitWhileASaveKeepsTheNewestLines()
    {
        Place("Iliasville");
        Line("Hans", "Line 0");
        Place("Inn");
        for (int line = 1; line <= MessageLog.MostLines + 2; line++)
        {
            Line("Hans", $"Line {line}");
        }

        Place("Iliasville");
        Line("Hans", "Bye");
        string[] saved = Shown(Save()[0]);

        Assert.Equal([MessageLog.MostLines + 7, MessageLog.MostLines + 4], _ui.Value(MessageTopics.SizeTopic).AsArray().Select(number => number.AsInt()));
        Assert.Equal(["place Iliasville", "Hans: Line 0", "place Inn", "Hans: Line 1"], Log()[..4]);
        Assert.Equal((MessageLog.MostLines + 2, "place Inn", "Hans: Line 4"), (saved.Length, saved[0], saved[1]));
        Assert.Equal(new RubyArray { 2, 0, MessageLog.MostLines + 5 }, _ui.Value(MessageTopics.PlacesTopic, 50));
        Assert.Equal(new RubyArray { 0, RubyNil.Value, 2 }, _ui.Value(MessageTopics.PlacesTopic, 1));
    }

    /// <summary>
    /// Walks a playthrough through its saves: a new game makes no file before its first line, a load
    /// after a restart shows the log up to the save and none of the lines said after it, playing on
    /// from an older save and from the newer one keeps the two ways apart in the one file, and the
    /// snapshots of a battle's retry and a duel move back and forth in it.
    /// </summary>
    [Fact]
    public void Saves_EachShowTheirOwnWayThroughTheOneHistory()
    {
        RubyArray start = Save();
        Load(start);
        Assert.Empty(Files());

        Place("Iliasville");
        Line("Hans", "One");
        RubyArray older = Save();
        Line("Hans", "Three");
        RubyArray newer = Save();
        Line("Hans", "Never saved");

        Restart();
        Load(older);
        Assert.Equal(["place Iliasville", "Hans: One"], Log());
        Place("Iliasville");
        Line("Luka", "Another way");
        Place("Inn");
        Line("Luka", "Good night");
        RubyArray other = Save();

        Restart();
        Load(newer);
        Line("Hans", "Four");
        RubyArray retry = Save();
        Line("Hans", "Said in the lost battle");
        RubyArray current = Save();
        Load(retry);
        Load(current);
        Load(retry);
        Line("Hans", "Said in the retry");
        Assert.Equal(["place Iliasville", "Hans: One", "Hans: Three", "Hans: Four", "Hans: Said in the retry"], Log());

        Load(other);
        Assert.Equal(["place Iliasville", "Hans: One", "Luka: Another way", "place Inn", "Luka: Good night"], Log());
        Load(start);
        Line("Luka", "From the start");
        Assert.Equal(["Luka: From the start"], Log());
        Assert.Single(Files());
        Assert.DoesNotContain(_ui.Log.Lines, line => line.Contains("Luka"));
    }

    /// <summary>
    /// Asserts that a record that broke off, as at a power cut, costs none of the lines around it.
    /// </summary>
    [Fact]
    public void History_PassesOverARecordThatBrokeOff()
    {
        Line("Hans", "One");
        RubyArray saved = Save();
        Restart();
        File.AppendAllText(Files()[0], "line\tHans\tface\tx_fc1\t0\tHal");

        Load(saved);
        Line("Hans", "Two");
        RubyArray after = Save();
        Restart();
        Load(after);

        Assert.Equal(["Hans: One", "Hans: Two"], Log());
    }

    /// <summary>
    /// Asserts that a save whose history is missing, damaged or not its own, or whose id or position
    /// another program wrote, starts a new history from its own lines, touches no other file and
    /// shows nothing of one.
    /// </summary>
    [Fact]
    public void Save_WithoutItsHistory_StartsANewOneFromItsLines()
    {
        Line("Hans", "Secret");
        RubyArray secret = Save();
        Restart();
        Line("Luka", "One");
        RubyArray saved = Save();
        Restart();
        _game.Put("Patch/Mod_Framework/target.txt", File.ReadAllBytes(PathOf(saved)));
        string id = saved[1].AsText().Split(':')[0];
        string position = saved[1].AsText().Split(':')[1];
        string[] before = Files().Select(File.ReadAllText).ToArray();

        foreach (string kept in new[]
        {
            secret[1].AsText(), $"{id}:{int.Parse(position) - 1}", $"{id}:{position}0", $"{id}:-{position}", $"{id}:99999999999999999999", $"../target:{position}",
            $"{id.ToUpperInvariant()}:{position}", $"{id}:{position}\n", new string('0', 32) + $":{position}", "",
        })
        {
            Load([saved[0], kept]);
            Assert.Equal(["Luka: One"], Log());
        }

        Load(new RubyArray { saved[0], new RubyArray { 5 } });
        Line("Luka", "Two");
        Assert.Equal(["Luka: One", "Luka: Two"], Log());
        Restart();
        Assert.Equal(3, Files().Length);
        Assert.Subset(Files().Select(File.ReadAllText).ToHashSet(), before.ToHashSet());

        File.WriteAllBytes(PathOf(saved), new byte[File.ReadAllBytes(PathOf(saved)).Length]);
        Load(saved);
        Assert.Equal(["Luka: One"], Log());
        File.Delete(PathOf(saved));
        Load(saved);
        Line("Luka", "Three");
        Assert.Equal(["Luka: One", "Luka: Three"], Log());
        Assert.NotEqual(id, Save()[1].AsText().Split(':')[0]);
    }

    /// <summary>
    /// Asserts that a save of a version without histories brings its lines back as the start of one,
    /// that of rows another program changed only those of the right shape come back, the newest where
    /// they are too many, and that a new game starts empty.
    /// </summary>
    [Fact]
    public void Save_WithoutAHistory_BringsItsRowsBack()
    {
        var rows = new RubyArray { "line", new RubyArray { "line", "Hans", 5 }, new RubyArray(), new RubyArray { "place", RubyNil.Value } };
        for (int line = 0; line < MessageLog.MostLines + 5; line++)
        {
            rows.Add(new RubyArray { "line", "Ha\tn\\s\n", "face", "x_fc1", 0, $"Line {line}" });
        }

        Assert.Equal(MessageLog.MostLines, Load(new RubyArray { rows }));
        Line("Hans", "Line on");
        RubyArray saved = Save();
        Restart();
        Load(saved);

        Assert.Equal((MessageLog.MostLines + 1, "Ha\tn\\s\n: Line 5", "Hans: Line on"), (Log().Length, Log()[0], Log()[^1]));
        Assert.Equal(0, Load(new RubyArray { "nothing" }));
        Assert.Equal(0, _ui.Value(MessageTopics.RestoreTopic).AsInt());
        Assert.Empty(Log());
    }

    /// <summary>
    /// Asserts that a folder that takes no file leaves the lines in memory and in the saves, told
    /// once, and that such a save goes on in a history once the folder takes one.
    /// </summary>
    [Fact]
    public void History_ThatCannotBeWritten_LeavesTheLogInMemory()
    {
        _game.Put(MessageHistory.Folder, []);
        Place("Iliasville");
        Line("Hans", "One");
        Line("Hans", "Two");
        RubyArray saved = Save();
        Load(saved);
        Line("Hans", "Three");

        Assert.Equal(["place Iliasville", "Hans: One", "Hans: Two", "Hans: Three"], Log());
        Assert.True(Save()[1].IsNil);
        Assert.Single(_ui.Log.Lines, line => line.Contains("could not be written"));

        File.Delete(Path.Combine(_game.Path, MessageHistory.Folder));
        Load(saved);
        Line("Hans", "Four");
        Assert.Equal(["place Iliasville", "Hans: One", "Hans: Two", "Hans: Four"], Log());
        Assert.Single(Files());
    }

    /// <summary>
    /// Asserts that a second game of the install goes on in a history of its own, and that a game
    /// whose scripts F12 restarted goes on in the one it wrote before.
    /// </summary>
    [Fact]
    public void SecondGame_WritesAHistoryOfItsOwn()
    {
        Line("Hans", "One");
        RubyArray saved = Save();
        UiContext first = _ui;
        _ui = Start();
        Load(saved);
        Line("Hans", "The second game");
        RubyArray second = Save();
        _ui.Context.Close();

        _ui = first;
        Line("Hans", "The first game");
        Assert.Equal(["Hans: One", "Hans: The first game"], Log());
        Restart();
        Load(saved);
        Line("Hans", "After F12");
        Assert.Equal(["Hans: One", "Hans: After F12"], Log());
        Load(second);
        Assert.Equal(["Hans: One", "Hans: The second game"], Log());
        Assert.Equal(2, Files().Length);
    }

    /// <summary>
    /// Starts a game in the folder.
    /// </summary>
    /// <returns>Its context.</returns>
    private UiContext Start()
    {
        var ui = new UiContext();
        MessageTopics.Register(ui.Context, _game.Path);
        return ui;
    }

    /// <summary>
    /// Closes the game and starts it again.
    /// </summary>
    private void Restart()
    {
        _ui.Context.Close();
        _ui = Start();
    }

    /// <summary>
    /// Notes a place.
    /// </summary>
    /// <param name="name">Its name.</param>
    private void Place(string name) => _ui.Value(MessageTopics.PlaceTopic, name);

    /// <summary>
    /// Logs a story line with a face.
    /// </summary>
    /// <param name="name">The speaker.</param>
    /// <param name="text">The text with the game's codes.</param>
    /// <returns>The plain text logged, empty for none.</returns>
    private string Line(string name, string text) =>
        _ui.Value(MessageTopics.LineTopic, new RubyHash { { "name", name }, { "picture", "face" }, { "file", "x_fc1" }, { "index", 0 }, { "text", text } }).AsText();

    /// <summary>
    /// Takes what a save keeps.
    /// </summary>
    /// <returns>The rows, and the history's id and position.</returns>
    private RubyArray Save() => _ui.Value(MessageTopics.SavedTopic).AsArray();

    /// <summary>
    /// Loads a save.
    /// </summary>
    /// <param name="saved">What it keeps.</param>
    /// <returns>How many of its lines came back.</returns>
    private int Load(RubyArray saved) => _ui.Value(MessageTopics.RestoreTopic, saved).AsInt();

    /// <summary>
    /// Reads the whole log.
    /// </summary>
    /// <returns>Its rows, each as <see cref="Shown"/> tells it.</returns>
    private string[] Log() => Shown(_ui.Value(MessageTopics.RowsTopic, new RubyArray { 0, int.MaxValue }));

    /// <summary>
    /// Tells rows as "place Name" or "Name: text".
    /// </summary>
    /// <param name="rows">The rows.</param>
    /// <returns>The texts.</returns>
    private static string[] Shown(RubyValue rows) =>
        rows.AsArray().Select(row => row.AsArray()).Select(row => row[0].AsText() == "place" ? $"place {row[1].AsText()}" : $"{row[1].AsText()}: {row[5].AsText()}").ToArray();

    /// <summary>
    /// Lists the histories.
    /// </summary>
    /// <returns>Their files' paths.</returns>
    private string[] Files() => _game.Has(MessageHistory.Folder) ? Directory.GetFiles(Path.Combine(_game.Path, MessageHistory.Folder)) : [];

    /// <summary>
    /// Finds a save's history.
    /// </summary>
    /// <param name="saved">What the save keeps.</param>
    /// <returns>Its file's path.</returns>
    private string PathOf(RubyArray saved) => Path.Combine(_game.Path, MessageHistory.Folder, saved[1].AsText().Split(':')[0] + MessageHistory.Extension);
}
