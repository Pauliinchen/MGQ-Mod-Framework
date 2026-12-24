//----------------------------------------------------------------
//  MessageTopicsTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-24: Covered the message log a save brings back, in place of the topic that emptied it
//      Paulinchen  2026-12-23: Checked a name in a message's first row in a translated game, and an actor's Japanese name there
//                            - Covered a party member who is a pair, and the event that runs a line as a figure of the speaker list
//                            - Covered the speaker list the framework ships
//                            - Covered neighbors who share a page, one of them drawn as the speaker who opens it
//                            - Covered speakers on real pages that open with another's line, look-alikes nobody can tell apart, lines after a map change, and names in a first row
//                            - Covered the pick of a screen half for a speaker's bubble under its new name
//      Paulinchen  2026-12-22: Covered the speaker list, an event's own name past the party's lines, and the sheets read from the game's map files
//                            - Created
//
//----------------------------------------------------------------

using System;
using System.IO;
using System.Linq;
using System.Text.Json;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Mods;
using MGQParadox.ModFramework.Tests.Mods;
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
    /// The database's actors of a game that has the hero alone.
    /// </summary>
    private static readonly ActorSheet[] Luka = [new("Luka", "ruka_fc1", 0, "Main01_cip", 0)];

    /// <summary>
    /// A map file as the game writes it, made with Ruby's Marshal: event 1 shows People7 6 and its
    /// page holds Luka's and Hans's lines; event 2 is a flame Hans speaks from; event 3 shows
    /// People1 2 and holds Hans's and an old man's lines; with a Table, move routes and symbols.
    /// </summary>
    private const string HansMap =
        "BAhvOg1SUEc6Ok1hcA06EkBkaXNwbGF5X25hbWVJIgAGOgZFVDoQQHRpbGVzZXRfaWRpBjoLQHdpZHRoaQc6DEBoZWlnaHRpBzoRQHNjcm9sbF" +
        "90eXBlaQA6CkBkYXRhdToKVGFibGUhAQAAAAIAAAACAAAAAQAAAAQAAAAAAAAAAAAAADoMQGV2ZW50c3sIaQZvOg9SUEc6OkV2ZW50CjoIQGlk" +
        "aQY6CkBuYW1lSSIKRVYwMDEGOwdUOgdAeGkGOgdAeWkGOgtAcGFnZXNbBm86FVJQRzo6RXZlbnQ6OlBhZ2UKOg1AZ3JhcGhpY286HlJQRzo6RX" +
        "ZlbnQ6OlBhZ2U6OkdyYXBoaWMKOg1AdGlsZV9pZGkAOhRAY2hhcmFjdGVyX25hbWVJIgxQZW9wbGU3BjsHVDoVQGNoYXJhY3Rlcl9pbmRleGkL" +
        "Og9AZGlyZWN0aW9uaQc6DUBwYXR0ZXJuaQA6DUB0cmlnZ2VyaQA6DUB0aHJvdWdoRjoQQG1vdmVfcm91dGVvOhNSUEc6Ok1vdmVSb3V0ZQk6DE" +
        "ByZXBlYXRUOg9Ac2tpcHBhYmxlRjoKQHdhaXRGOgpAbGlzdFsGbzoVUlBHOjpNb3ZlQ29tbWFuZAc6CkBjb2RlaQA6EEBwYXJhbWV0ZXJzWwA7" +
        "JFsLbzoWUlBHOjpFdmVudENvbW1hbmQIOyZpajoMQGluZGVudGkAOydbCUkiAAY7B1RpAGkAaQdvOygIOyZpApEBOylpADsnWwZJIh9cbjxMdW" +
        "thPkFyZSB5b3UgYWxsIHJpZ2h0PwY7B1RvOygIOyZpajspaQA7J1sJSSIABjsHVGkAaQBpB287KAg7JmkCkQE7KWkAOydbBkkiTVxuPEhhbnM+" +
        "VGhhbmtzLCBMdWthISBJIG5ldmVyIHRob3VnaHQgeW91J2QgYmUgdGhlIG9uZSB0byBzYXZlIG15IGJhY29uIQY7B1RvOygIOyZpAc07KWkAOy" +
        "dbB2kAbzsgCTshVDsiRjsjRjskWwZvOyUHOyZpADsnWwBvOygIOyZpADspaQA7J1sAaQdvOw8KOxBpBzsRSSIKRVYwMDIGOwdUOxJpBzsTaQY7" +
        "FFsGbzsVCjsWbzsXCjsYaQA7GUkiCyFGbGFtZQY7B1Q7GmkAOxtpBzscaQA7HWkAOx5GOx9vOyAJOyFUOyJGOyNGOyRbBm87JQc7JmkAOydbAD" +
        "skWwlvOygIOyZpajspaQA7J1sJSSIABjsHVGkAaQBpB287KAg7JmkCkQE7KWkAOydbBkkiFVxuPEhhbnM+U28gd2FybS4GOwdUbzsoCDsmaQHN" +
        "OylpADsnWwdpAG87IAk7IVQ7IkY7I0Y7JFsGbzslBzsmaQA7J1sAbzsoCDsmaQA7KWkAOydbAGkIbzsPCjsQaQg7EUkiCkVWMDAzBjsHVDsSaQ" +
        "g7E2kGOxRbBm87FQo7Fm87Fwo7GGkAOxlJIgxQZW9wbGUxBjsHVDsaaQc7G2kHOxxpADsdaQA7HkY7H287IAk7IVQ7IkY7I0Y7JFsGbzslBzsm" +
        "aQA7J1sAOyRbC287KAg7JmlqOylpADsnWwlJIgAGOwdUaQBpAGkHbzsoCDsmaQKRATspaQA7J1sGSSIRXG48SGFucz5IZXkuBjsHVG87KAg7Jm" +
        "lqOylpADsnWwlJIgAGOwdUaQBpAGkHbzsoCDsmaQKRATspaQA7J1sGSSIcXG48T2xkIE1hbj5IZWxsbyB0aGVyZS4GOwdUbzsoCDsmaQHNOylp" +
        "ADsnWwdpAG87IAk7IVQ7IkY7I0Y7JFsGbzslBzsmaQA7J1sAbzsoCDsmaQA7KWkAOydbADoKQG5vdGVJIgAGOwdU";

    /// <summary>
    /// Asserts that a name box with the game's codes and an affection remark reads as the plain
    /// name for the chip, and finds the party member of that name in any case.
    /// </summary>
    [Fact]
    public void Speaker_ReadsTheNameBehindTheCodesAndTheRemark()
    {
        var ui = Context();
        var members = new RubyArray { new RubyArray { "Luka", true }, new RubyArray { "Alice", false } };

        RubyHash alice = ui.Value(MessageTopics.SpeakerTopic, new RubyHash { { "name", "\u001bC[2]alice\u001bC[0] (Affection: 12)" }, { "members", members }, { "source", Nowhere }, { "player", Tile(0, 0) } }).AsHash();

        Assert.Equal("alice", alice["name"].AsText());
        Assert.Equal(1, alice["member"].AsInt());
    }

    /// <summary>
    /// Asserts the speakers of the bunny scene's map in the decided order: the running event that
    /// shows its figure; the figure drawn with the actor sheet of the line's face, also for a line
    /// of "？？？", and past a flame that names itself; the nearest figure that names itself; a party
    /// member the map shows, and one it does not show for a bubble in a screen half; a villager who
    /// never names a figure; the running event whose page starts with Luka's line, by its own name;
    /// and a villager whose face is a character sheet, by that sheet.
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
            Figure(37, "Monster01_cip", 2, "Bunny Slime"),
            Figure(31, "", 0, "Ilias"),
            Figure(30, "Main02_cip", 5),
            Figure(12, "!Flame", 0, "Rami"),
            Figure(13, "Evil01_cip", 5),
            Figure(38, "Slime01_cip", 0, "Luka", "Slime Girl A"),
            Figure(40, "People7", 0),
        };
        (int, int) Who(string name, string face, int running)
        {
            RubyHash found = ui.Value(MessageTopics.SpeakerTopic, new RubyHash
            {
                { "name", name }, { "face", face }, { "face_index", 0 }, { "map", 12 }, { "members", members }, { "party", new RubyArray { "Luka", "Alice" } },
                { "running", running }, { "events", events }, { "source", Nowhere }, { "player", Tile(0, 0) },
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
        Assert.Equal((-1, 5), Who("Slime Girl A", "", 5));
        Assert.Equal((-1, 6), Who("Villager", "People7", 0));
    }

    /// <summary>
    /// Walks the scene where Alice joins: once she is in the party, Ilias's line on the page of
    /// Alice's figure still goes to Ilias's own figure, as that event is drawn as Alice and keeps her
    /// name; Alice's line goes to her figure.
    /// </summary>
    [Fact]
    public void Speaker_KeepsTheNameOfAFigureDrawnAsAMember()
    {
        var ui = Context();
        ui.Value(MessageTopics.ActorsTopic, new RubyArray
        {
            new RubyArray { "Alice", "alice_fc5", 0, "Main02_cip", 4 },
            new RubyArray { "Ilias", "iriasu_fc4", 0, "Main02_cip", 5 },
        });
        var events = new RubyArray { Figure(30, "Main02_cip", 4, "Alice", "Ilias"), Figure(31, "Main02_cip", 5) };
        (int, int) Who(string name, string face)
        {
            RubyHash found = ui.Value(MessageTopics.SpeakerTopic, new RubyHash
            {
                { "name", name }, { "face", face }, { "map", 6 }, { "members", new RubyArray { new RubyArray { "Luka", true }, new RubyArray { "Alice", false } } },
                { "party", new RubyArray { "Luka", "Alice" } }, { "running", 0 }, { "events", events }, { "source", Nowhere }, { "player", Tile(0, 0) },
            }).AsHash();
            return (found["member"].AsInt(), found["event"].AsInt());
        }

        Assert.Equal((-1, 1), Who("Ilias", ""));
        Assert.Equal((-1, 0), Who("Alice", "alice_fc5"));
    }

    /// <summary>
    /// Asserts that a line the speaker list binds goes to its figure, the player, or the box, ahead
    /// of every guess, whatever its speaker is called: by its own Show Text before its page's entry,
    /// by its page's entry for the page's other named lines but not for Luka's, a nameless one or a
    /// script's message, and only on its own map, event and page; an event's id on the
    /// map its entry names alone, that of the lines or another the page moved the party to; a common event's line by its entry
    /// for that map before its entry for any map, or on every map to the event that runs it; and that
    /// a broken entry is refused with its reason.
    /// </summary>
    [Fact]
    public void Speaker_TakesTheSpeakerListFirst()
    {
        var ui = Context();
        var members = new RubyArray { new RubyArray { "Luka", true } };
        var events = new RubyArray { Figure(37, "Monster01_cip", 2, "Bunny Slime"), Figure(40, "People7", 6) };
        (int, int) Who(string name, int map, int page, int text, int common = 0, int startedOn = 0)
        {
            RubyHash found = ui.Value(MessageTopics.SpeakerTopic, new RubyHash
            {
                { "name", name }, { "map", map }, { "members", members }, { "party", new RubyArray { "Luka" } }, { "running", 0 },
                { "source", common > 0 ? new RubyArray { map, 0, 0, common } : new RubyArray { startedOn > 0 ? startedOn : map, 37, page, 0 } }, { "text", text },
                { "player", Tile(0, 0) }, { "events", events },
            }).AsHash();
            return (found["member"].AsInt(), found["event"].AsInt());
        }

        RubyValue Bind(int map, int eventId, int page, int common, RubyValue texts, RubyValue figure, int figureMap = 0) => ui.Value(MessageTopics.BindTopic, new RubyHash
        {
            { "map", map }, { "event", eventId }, { "page", page }, { "common", common }, { "texts", texts }, { "figure", figure }, { "figure_map", figureMap },
        });

        Assert.True(Bind(12, 37, 1, 0, new RubyArray { 3 }, "player").AsBool());
        Assert.True(Bind(12, 37, 1, 0, RubyNil.Value, 40).AsBool());
        Assert.True(Bind(12, 37, 2, 0, new RubyArray { 1 }, "box").AsBool());
        Assert.True(Bind(0, 0, 0, 360, new RubyArray { 1 }, "player").AsBool());
        Assert.True(Bind(12, 0, 0, 360, new RubyArray { 1 }, "box").AsBool());
        Assert.True(Bind(12, 0, 0, 360, RubyNil.Value, 40).AsBool());
        Assert.True(Bind(12, 37, 1, 0, new RubyArray { 7 }, 40, 6).AsBool());
        Assert.True(Bind(0, 0, 0, 602, RubyNil.Value, "this_event").AsBool());
        Assert.Contains("figure", Bind(12, 37, 1, 0, new RubyArray { 4 }, "over there").AsText());
        Assert.Contains("Show Texts", Bind(12, 37, 1, 0, new RubyArray { 0 }, 40).AsText());
        Assert.Contains("a map", Bind(0, 0, 0, 360, RubyNil.Value, 40).AsText());

        Assert.Equal((0, -1), Who("Ханс", 12, 1, 3));
        Assert.Equal((-1, 1), Who("Bunny Slime", 12, 1, 1));
        Assert.Equal((0, -1), Who("Luka", 12, 1, 5));
        Assert.Equal((-1, -1), Who("", 12, 1, 6));
        Assert.Equal((-1, 0), Who("Bunny Slime", 12, 1, 0));
        Assert.Equal((-1, -1), Who("Bunny Slime", 12, 2, 1));
        Assert.Equal((-1, 0), Who("Bunny Slime", 12, 2, 2));
        Assert.Equal((-1, 0), Who("Bunny Slime", 7, 1, 1));
        Assert.Equal((-1, -1), Who("Bunny Slime", 7, 1, 1, startedOn: 12));
        Assert.Equal((-1, 1), Who("Bunny Slime", 6, 1, 7, startedOn: 12));
        Assert.Equal((-1, -1), Who("Bunny Slime", 12, 1, 7));
        Assert.Equal((-1, -1), Who("King of Grangold", 12, 0, 1, 360));
        Assert.Equal((0, -1), Who("King of Grangold", 7, 0, 1, 360));
        Assert.Equal((-1, 1), Who("Bunny Slime", 12, 0, 2, 360));
        Assert.Equal((-1, 0), Who("Bunny Slime", 7, 0, 2, 360));
        Assert.Equal((-1, 0), Who("King of Grangold", 7, 0, 4, 602));
    }

    /// <summary>
    /// Asserts that each half of a pair in the party speaks from the pair's figure, in the Russian
    /// translation too, and that an event whose page opens with a half's line is not named after her.
    /// Lilith, whom the game has beside "Lilith &amp; Lilim" with a face of her own, speaks from her own
    /// event or as the member she is, and only the line with the pair's face is the pair's.
    /// </summary>
    [Fact]
    public void Speaker_KnowsAPairByEachHalf()
    {
        var ui = Context();
        ui.Value(MessageTopics.ActorsTopic, new RubyArray
        {
            new RubyArray { "Lilith", "lilith2_fc1", 0, "Sucbuss03_cip", 1 },
            new RubyArray { "Lilith & Lilim", "lilith_fc1", 0, "$Lilith&Lilim01_cip", 0 },
        });
        (int, int) Speaker(string name, string face, params string[] party)
        {
            RubyHash found = ui.Value(MessageTopics.SpeakerTopic, new RubyHash
            {
                { "name", name }, { "face", face }, { "map", 29 }, { "members", new RubyArray(party.Select(member => (RubyValue)new RubyArray { member, true })) },
                { "party", new RubyArray(party.Select(member => (RubyValue)member)) }, { "running", 0 }, { "source", Nowhere }, { "player", Tile(0, 0) },
                { "events", new RubyArray { Figure(34, "Bird01_cip", 0, "Pina", "Harpy"), Event(35, "Sucbuss03_cip", 1, 1, 0, Said("Lilith", "lilith2_fc1")) } },
            }).AsHash();
            return (found["member"].AsInt(), found["event"].AsInt());
        }

        (int, int) Who(string name, params string[] party) => Speaker(name, "", party);

        Assert.Equal((1, -1), Who("Pii", "Luka", "Pina & Pii"));
        Assert.Equal((1, -1), Who("Пии", "Luka", "Пина и Пии"));
        Assert.Equal((1, -1), Speaker("Lilith", "lilith_fc2", "Luka", "Lilith & Lilim"));
        Assert.Equal((-1, 1), Speaker("Lilith", "lilith2_fc1", "Luka", "Lilith & Lilim"));
        Assert.Equal((2, -1), Speaker("Lilith", "lilith2_fc1", "Luka", "Lilith & Lilim", "Lilith"));
        Assert.Equal((1, -1), Speaker("Lilim", "lilith_fc3", "Luka", "Lilith & Lilim"));
        Assert.Equal((-1, 0), Who("Harpy", "Luka", "Pina & Pii"));
    }

    /// <summary>
    /// Walks the speaker list the framework ships: each of its entries loads, none twice; the guard
    /// in the temple who asks the warrior beside him, on a page the warrior runs, speaks from his own
    /// figure, under his translated name too; and once an update gave the page another line, or the
    /// line a face, the entry is skipped and the steps after the list decide, which know no better
    /// here than the event that runs the line.
    /// </summary>
    [Fact]
    public void Speaker_SkipsAShippedEntryWhosePageChanged()
    {
        using Stream shipped = typeof(SpeakerList).Assembly.GetManifestResourceStream("speakers.json")!;
        using JsonDocument entries = JsonDocument.Parse(shipped);
        Assert.Equal(entries.RootElement.EnumerateArray().Sum(entry => entry.TryGetProperty("texts", out JsonElement texts) ? texts.GetArrayLength() : 1), SpeakerList.Shipped().Count);

        var ui = Context();
        var events = new RubyArray
        {
            Event(41, "People4", 7, 1, 17, Said("Guard", "")),
            Event(42, "People4", 6, 3, 17, Said("Guard", ""), Said("Warrior", "")),
            Event(43, "People4", 7, 3, 15, Said("Guard", "")),
        };
        (int, string) Who(string name, string face, int texts)
        {
            RubyHash found = ui.Value(MessageTopics.SpeakerTopic, new RubyHash
            {
                { "name", name }, { "face", face }, { "face_index", 0 }, { "map", 5 }, { "members", new RubyArray { new RubyArray { "Luka", true } } },
                { "party", new RubyArray { "Luka" } }, { "running", 1 }, { "source", new RubyArray { 5, 42, 1, 0 } }, { "text", 1 }, { "texts", texts },
                { "player", Tile(3, 18) }, { "events", events },
            }).AsHash();
            int place = found["event"].AsInt();
            return (place < 0 ? 0 : events[place].AsArray()[0].AsInt(), found["by"].AsText());
        }

        Assert.Equal((41, "the speaker list"), Who("Guard", "", 8));
        Assert.Equal((41, "the speaker list"), Who("Стражник", "", 8));
        Assert.Equal(42, Who("Guard", "", 9).Item1);
        Assert.Equal(42, Who("Guard", "guard_fc1", 8).Item1);
    }

    /// <summary>
    /// Walks a speaker found by the game's maps: the map file's bytes give Hans the sheet of the one
    /// figure whose page names only him besides the hero, a flame and a page of two speakers giving
    /// none; a second read, the map file spoiled at the same size and time, comes from the cache; with
    /// the map whole again and a damaged cache, a third reads the map anew;
    /// then Hans, who never names a figure on the bunny scene's map, speaks from the event drawn
    /// with that sheet.
    /// </summary>
    [Fact]
    public void Speaker_FindsTheSheetTheGameMapsGiveAName()
    {
        using var game = new TempFolder();
        game.Put("Data/Map007.rvdata2", Convert.FromBase64String(HansMap));
        string[] files = ["Data/Map007.rvdata2", "Data/Map/Data/Map001.rvdata2"];

        SpeakerSheets read = SpeakerSheets.Read(game.Path, files, Luka);
        string map = System.IO.Path.Combine(game.Path, files[0]);
        DateTime written = System.IO.File.GetLastWriteTimeUtc(map);
        System.IO.File.WriteAllBytes(map, new byte[new System.IO.FileInfo(map).Length]);
        System.IO.File.SetLastWriteTimeUtc(map, written);
        SpeakerSheets cached = SpeakerSheets.Read(game.Path, files, Luka);
        string cache = System.IO.Path.Combine(game.Path, ModCache.Folder, "speaker_sheets.json");
        System.IO.File.WriteAllText(cache, System.IO.File.ReadAllText(cache).Replace("6]", "6.5]"));
        System.IO.File.WriteAllBytes(map, Convert.FromBase64String(HansMap));
        System.IO.File.SetLastWriteTimeUtc(map, written);
        SpeakerSheets anew = SpeakerSheets.Read(game.Path, files, Luka);

        Assert.Equal([new CharacterSheet("people7", 6)], read.OfName("hans"));
        Assert.Empty(read.OfName("Old Man"));
        Assert.Equal(read.OfName("Hans"), cached.OfName("Hans"));
        Assert.Equal(read.OfName("Hans"), anew.OfName("Hans"));

        var sources = new SpeakerSources { Sheets = read };
        var request = new RubyHash
        {
            { "name", "Hans" }, { "map", 12 }, { "members", new RubyArray { new RubyArray { "Luka", true } } }, { "party", new RubyArray { "Luka" } }, { "running", 0 },
            { "source", Nowhere }, { "player", Tile(0, 0) },
            { "events", new RubyArray { Figure(37, "Monster01_cip", 2, "Bunny Slime", "Hans"), Figure(39, "Slime01_cip", 1), Figure(40, "People7", 6) } },
        };
        RubyHash hans = MessageTopics.Speaker(request, sources);

        Assert.Equal(2, hans["event"].AsInt());
        Assert.Equal("the name's sheet", hans["by"].AsText());
    }

    /// <summary>
    /// Walks the next part of the bunny scene, whose event 62 is drawn as Alice but opens with the
    /// bunny slime's line, and a companion's page of the Dark Goddess' temple, which opens with the
    /// White Rabbit's: each line goes to the figure that shows its speaker's sheet, and the rabbit,
    /// who is not there, to nobody.
    /// </summary>
    [Fact]
    public void Speaker_NamesAFigureByItsSheetNotByThePagesFirstLine()
    {
        var ui = Context();
        ui.Value(MessageTopics.ActorsTopic, new RubyArray
        {
            new RubyArray { "Alice", "alice_fc5", 0, "Main02_cip", 4 },
            new RubyArray { "Bunny Slime", "bunnyslime_fc1", 0, "Slime02_cip", 0 },
            new RubyArray { "White Rabbit", "sirousagi_fc1", 0, "Beast03_cip", 5 },
            new RubyArray { "Yao", "hatibi_fc1", 0, "Beast02_cip", 0 },
        });
        var bunny = new RubyArray
        {
            Event(62, "Main02_cip", 4, 40, 8, Said("Bunny Slime", "bunnyslime_fc1", 3), Said("Small Monster", "alice_fc6", 1), Said("Small Monster", "alice_fc5")),
            Event(61, "Slime02_cip", 0, 41, 8, Said("Bunny Slime", "bunnyslime_fc1", 3)),
        };
        var temple = new RubyArray { Event(203, "Beast02_cip", 0, 27, 17, Said("White Rabbit", "sirousagi_fc1"), Said("Yao", "hatibi_fc1")) };

        Assert.Equal(61, Who(ui, 12, "Bunny Slime", "bunnyslime_fc1", 62, bunny).Event);
        Assert.Equal(62, Who(ui, 12, "Small Monster", "alice_fc5", 62, bunny).Event);
        Assert.Equal(0, Who(ui, 576, "White Rabbit", "sirousagi_fc1", 203, temple).Event);
        Assert.Equal(203, Who(ui, 576, "Yao", "hatibi_fc1", 203, temple).Event);
    }

    /// <summary>
    /// Walks neighbors who share a page that Hans opens: the swordsman beside Hans, whose sheet no map
    /// tells, leaves Hans's line to him and speaks his own; two fighters beside a soldier, either of
    /// whom could be the one the page names, speak for nobody. A sheet as the face stands in for the
    /// one the game's maps give Hans and the soldier.
    /// </summary>
    [Fact]
    public void Speaker_LeavesALineToTheNeighborDrawnAsItsSpeaker()
    {
        var ui = Context();
        ui.Value(MessageTopics.ActorsTopic, new RubyArray { new RubyArray { "Sonya", "sonia_fc4", 0, "Angel03_cip", 1 } });
        RubyArray[] tale = [Said("Hans", "People7", 6), Said("Traveling Swordsman", ""), Said("Hans", "People7", 6), Said("Sonya", "sonia_fc4")];
        RubyArray[] gate = [Said("Soldier", "People4", 7), Said("Colosseum Fighter", "")];
        var inn = new RubyArray { Event(6, "Actor2", 4, 40, 38, tale), Event(54, "People7", 6, 40, 37, tale) };
        var colosseum = new RubyArray { Event(32, "People4", 7, 9, 26, gate), Event(161, "silk21", 2, 9, 27, gate), Event(82, "Beast01_cip", 4, 8, 28, gate) };

        Assert.Equal(54, Who(ui, 1707, "Hans", "", 6, inn).Event);
        Assert.Equal(6, Who(ui, 1707, "Traveling Swordsman", "", 6, inn).Event);
        Assert.Equal(6, Who(ui, 1707, "Traveling Swordsman", "", 54, inn).Event);
        Assert.Equal(0, Who(ui, 742, "Colosseum Fighter", "", 161, colosseum).Event);
    }

    /// <summary>
    /// Walks a street of soldiers: the one who runs the line speaks it, before a twin; from a
    /// neighbor's page the only one beside it speaks, else the only one who calls himself so; two
    /// beside it, or several far off, can not be told apart, so nobody does, with the reason; and
    /// "Soldier B" is no soldier a page calls "Soldier". A figure of someone else's name that shows the
    /// same sheet leaves the line to the one who bears it.
    /// </summary>
    [Fact]
    public void Speaker_IsNobodyWhereSeveralFiguresFit()
    {
        var ui = Context();
        var elf = Event(45, "DemiHuman01_cip", 3, 37, 39, Said("Elf", "elf_fc1"), Said("Soldier", ""));
        var street = new RubyArray { Event(88, "People4", 7, 37, 38, Said("Soldier", "")), elf, Event(90, "People4", 7, 60, 60, Said("Soldier", "")) };
        var crowd = new RubyArray { Event(88, "People4", 7, 37, 38, Said("Soldier", "")), elf, Event(89, "People4", 7, 38, 38, Said("Soldier", "")) };

        ui.Value(MessageTopics.ActorsTopic, new RubyArray { new RubyArray { "Maid", "People3", 5, "People3", 5 } });
        var house = new RubyArray { Event(117, "People3", 5, 90, 90), Event(67, "People3", 5, 82, 95, Said("Maid", "")), Event(5, "People3", 5, 10, 10, Said("Steward", "")) };

        Assert.Equal(67, Who(ui, 24, "Maid", "", 0, house).Event);
        Assert.Equal(67, Who(ui, 24, "Maid", "", 5, house).Event);
        Assert.Equal(90, Who(ui, 742, "Soldier", "", 90, street).Event);
        Assert.Equal(88, Who(ui, 742, "Soldier", "", 45, street).Event);
        Assert.Equal(0, Who(ui, 742, "Soldier", "", 0, street).Event);
        Assert.Equal((0, "nobody: an event's own name fits the events 88, 89"), Who(ui, 742, "Soldier", "", 45, crowd));
        Assert.Equal((0, "nobody found: no figure on the map fits"), Who(ui, 742, "Soldier B", "", 45, street));
    }

    /// <summary>
    /// Asserts that a name in a message's first row parts from its message as the plain name, with or
    /// without the affection after it, in the untranslated game's brackets or a translation's, and
    /// that brackets inside a text, a row alone and a line of the narrator stay the text; and that a
    /// page names its figure by such a row beside messages whose name box code names the others.
    /// </summary>
    [Fact]
    public void Speaker_ReadsANameInAMessagesFirstRow()
    {
        var ui = Context();
        RubyArray hans = ui.Value(MessageTopics.NameRowTopic, "【ハンス】\nルカ、\u001bC[2]助かったよ！\u001bC[0]").AsArray();
        RubyArray alice = ui.Value(MessageTopics.NameRowTopic, "【アリス】（好感度：35）\nふむ……").AsArray();
        RubyArray mami = ui.Value(MessageTopics.NameRowTopic, "【マミ】(Affection:20)\nこれ、仲間の証だから……").AsArray();
        RubyArray talk = [.. Commands("", 0, "\\n<Luka>Hello, Hans."), .. Commands("", 0, "【ハンス】", "やあ、ルカ。")];
        RubyArray events = new() { new RubyArray { 7, talk, "People7", 6, 0, false, 3, 3 } };

        Assert.Equal(["ハンス", "ルカ、\u001bC[2]助かったよ！\u001bC[0]"], hans.Select(part => part.AsText()));
        Assert.Equal(["アリス", "ふむ……"], alice.Select(part => part.AsText()));
        Assert.Equal(["マミ", "これ、仲間の証だから……"], mami.Select(part => part.AsText()));
        Assert.True(ui.Value(MessageTopics.NameRowTopic, "【エデン】").IsNil);
        Assert.True(ui.Value(MessageTopics.NameRowTopic, "ここが【聖なる泉】だ。\n静かだな。").IsNil);
        Assert.Equal((7, "an event's own name"), Who(ui, 7, "ハンス", "", 0, events));
    }

    /// <summary>
    /// Walks a talk of the Pocket Castle a translation stops in the middle of: the maps tell that ルカ
    /// is Luka, by his face, and ミンク is Mink, by her affection, so a page of both languages gives
    /// her sheet, his line in Japanese goes to the party's Luka under the name it has, and hers on
    /// another map to the figure of that sheet; a stranger's Japanese name stays as it is.
    /// </summary>
    [Fact]
    public void Speaker_KnowsAnActorByTheJapaneseNameToo()
    {
        RubyArray talk =
        [
            .. Commands("s_mermaid_fc1", 0, "\\n<Mink (Affection:\\V[3002])>I'm glad Vanilla's Shop is doin' fine."),
            .. Commands("s_mermaid_fc1", 0, "【ミンク】（好感度：\\V[3002]）", "もうかりまっか？"),
            .. Commands("ruka_fc1", 0, "【ルカ】", "ぼちぼちかな。"),
            .. Commands("ruka_fc1", 0, "\\n<Luka>So-so."),
        ];
        var sources = new SpeakerSources();
        sources.SetActors([.. Luka, new ActorSheet("Mink", "s_mermaid_fc1", 0, "", 0)]);
        sources.Sheets = SpeakerSheets.FromMaps([Map("Mermaid01_cip", 3, talk)], sources.Actors);
        var events = new RubyArray { Figure(9, "Mermaid01_cip", 3), Figure(10, "People7", 6, "Hans") };
        RubyHash Ask(string name) => MessageTopics.Speaker(new RubyHash
        {
            { "name", name }, { "map", 12 }, { "members", new RubyArray { new RubyArray { "Luka", true } } }, { "party", new RubyArray { "Luka" } }, { "running", 1 },
            { "source", Nowhere }, { "player", Tile(0, 0) }, { "events", events },
        }, sources);

        Assert.Equal([new CharacterSheet("mermaid01_cip", 3)], sources.Sheets.OfName("Mink"));
        Assert.Equal((0, "ルカ"), (Ask("ルカ")["member"].AsInt(), Ask("ルカ")["name"].AsText()));
        Assert.Equal((0, "the name's sheet"), (Ask("ミンク")["event"].AsInt(), Ask("ミンク")["by"].AsText()));
        Assert.Equal(-1, Ask("ハンス")["event"].AsInt());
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
    /// Walks the log through a save: a new game starts it empty, the save brings the same rows back
    /// and the log goes on from them, and of a save another program changed only the rows of the
    /// right shape come back, the newest where they are more than the log keeps.
    /// </summary>
    [Fact]
    public void Log_ComesBackFromASave()
    {
        var ui = Context();
        ui.Value(MessageTopics.PlaceTopic, "Iliasville");
        Line(ui, "Hans", "Thanks, Luka!");
        ui.Value(MessageTopics.PlaceTopic, "Iliasville Mountains");
        Line(ui, "Luka", "Crap, guess I have to fight them!");
        RubyArray saved = ui.Value(MessageTopics.RowsTopic).AsArray();

        Assert.Equal(0, ui.Value(MessageTopics.RestoreTopic, new RubyArray()).AsInt());
        Assert.Empty(ui.Value(MessageTopics.RowsTopic).AsArray());

        Assert.Equal(2, ui.Value(MessageTopics.RestoreTopic, saved).AsInt());
        Assert.Equal(saved, ui.Value(MessageTopics.RowsTopic).AsArray());
        ui.Value(MessageTopics.PlaceTopic, "Iliasville Mountains");
        Line(ui, "Luka", "They got away.");
        Assert.Equal(saved.Count + 1, ui.Value(MessageTopics.RowsTopic).AsArray().Count);

        var changed = new RubyArray { "line", new RubyArray { "line", "Hans", 5 }, new RubyArray(), new RubyArray { "place", RubyNil.Value } };
        for (int line = 0; line < MessageLog.MostLines + 5; line++)
        {
            changed.Add(new RubyArray { "line", "Hans", "face", "x_fc1", 0, $"Line {line}" });
        }

        Assert.Equal(MessageLog.MostLines, ui.Value(MessageTopics.RestoreTopic, changed).AsInt());
        Assert.Equal("Hans: Line 5", Show(ui.Value(MessageTopics.RowsTopic).AsArray()[0]));
        Assert.Equal(0, ui.Value(MessageTopics.RestoreTopic, "nothing").AsInt());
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
    /// Where a line no Show Text shows is written.
    /// </summary>
    private static RubyArray Nowhere => new() { 0, 0, 0, 0 };

    /// <summary>
    /// Asks who speaks a line on a map while Luka walks alone at its top left corner.
    /// </summary>
    /// <param name="ui">The context.</param>
    /// <param name="map">The map's id.</param>
    /// <param name="name">The speaker.</param>
    /// <param name="face">The line's face file.</param>
    /// <param name="running">The id of the event that runs the line, 0 for none on this map.</param>
    /// <param name="events">The map's events.</param>
    /// <returns>The id of the event that speaks, 0 for none, and what found it.</returns>
    private static (int Event, string By) Who(UiContext ui, int map, string name, string face, int running, RubyArray events)
    {
        int[] ids = events.Select(each => each.AsArray()[0].AsInt()).ToArray();
        RubyHash found = ui.Value(MessageTopics.SpeakerTopic, new RubyHash
        {
            { "name", name }, { "face", face }, { "face_index", 0 }, { "map", map }, { "members", new RubyArray { new RubyArray { "Luka", true } } },
            { "party", new RubyArray { "Luka" } }, { "running", Array.IndexOf(ids, running) }, { "source", Nowhere }, { "player", Tile(0, 0) }, { "events", events },
        }).AsHash();
        int place = found["event"].AsInt();
        return (place < 0 ? 0 : ids[place], found["by"].AsText());
    }

    /// <summary>
    /// Makes the commands of a Show Text as the scripts send them.
    /// </summary>
    /// <param name="face">The face file, "" for none.</param>
    /// <param name="index">The face's place.</param>
    /// <param name="rows">The rows.</param>
    /// <returns>The commands, each [code, parameters].</returns>
    private static RubyArray Commands(string face, int index, params string[] rows)
    {
        var commands = new RubyArray { new RubyArray { 101, new RubyArray { face, index, 0, 2 } } };
        foreach (string row in rows)
        {
            commands.Add(new RubyArray { 401, new RubyArray { row } });
        }

        return commands;
    }

    /// <summary>
    /// Makes a map as its file holds it, of one event with one page.
    /// </summary>
    /// <param name="sheet">The character sheet the page shows.</param>
    /// <param name="index">The character's place on it.</param>
    /// <param name="commands">The page's commands, each [code, parameters].</param>
    /// <returns>The map.</returns>
    private static RubyHash Map(string sheet, int index, RubyArray commands)
    {
        var list = new RubyArray();
        foreach (RubyArray command in commands.Select(each => each.AsArray()))
        {
            list.Add(new RubyHash { { "@code", command[0] }, { "@indent", 0 }, { "@parameters", command[1] } });
        }

        var page = new RubyHash { { "@graphic", new RubyHash { { "@character_name", sheet }, { "@character_index", index }, { "@tile_id", 0 } } }, { "@list", list } };
        return new RubyHash { { "@events", new RubyHash { { 1, new RubyHash { { "@pages", new RubyArray { page } } } } } } };
    }

    /// <summary>
    /// Makes a Show Text of a page that names its speaker.
    /// </summary>
    /// <param name="name">The speaker.</param>
    /// <param name="face">Its face file.</param>
    /// <param name="index">The face's place.</param>
    /// <returns>Its commands.</returns>
    private static RubyArray Said(string name, string face, int index = 0) => Commands(face, index, $"\\n<{name}>...");

    /// <summary>
    /// Makes a tile of the map.
    /// </summary>
    /// <param name="x">Its column.</param>
    /// <param name="y">Its row.</param>
    /// <returns>The tile.</returns>
    private static RubyArray Tile(int x, int y) => new() { x, y };

    /// <summary>
    /// Makes a map event as the scripts send it, whose graphic shows a character unless the sheet is
    /// empty or an object sheet.
    /// </summary>
    /// <param name="id">The event's id.</param>
    /// <param name="sheet">The character sheet.</param>
    /// <param name="index">The character's place on it.</param>
    /// <param name="x">Its column.</param>
    /// <param name="y">Its row.</param>
    /// <param name="page">Its page's Show Texts, see <see cref="Said"/>.</param>
    /// <returns>The event.</returns>
    private static RubyArray Event(int id, string sheet, int index, int x, int y, params RubyArray[] page) =>
        new() { id, new RubyArray(page.SelectMany(said => said)), sheet, index, 0, false, x, y };

    /// <summary>
    /// Makes a map event at the map's top left corner whose page's Show Texts each name a speaker.
    /// </summary>
    /// <param name="id">The event's id.</param>
    /// <param name="sheet">The character sheet.</param>
    /// <param name="index">The character's place on it.</param>
    /// <param name="speakers">The speakers of its page's lines, in order.</param>
    /// <returns>The event.</returns>
    private static RubyArray Figure(int id, string sheet, int index, params string[] speakers) =>
        Event(id, sheet, index, 0, 0, speakers.Select(speaker => Said(speaker, "")).ToArray());

    /// <summary>
    /// Makes a sprite's box.
    /// </summary>
    /// <param name="x">Its left.</param>
    /// <param name="y">Its top.</param>
    /// <returns>The box.</returns>
    private static RubyArray Box(int x, int y) => new() { x, y, 32, 48 };
}
