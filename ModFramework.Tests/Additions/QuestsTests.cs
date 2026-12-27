//----------------------------------------------------------------
//  QuestsTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Created
//
//----------------------------------------------------------------

using System.Collections.Generic;
using System.Linq;
using MGQParadox.ModFramework.Additions;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Topics;

namespace MGQParadox.ModFramework.Tests.Additions;

/// <summary>
/// Covers the quests as additions_quests.rbx asks them, over a tiny game with Amira's objective, her
/// two lists of side quests and the Pocket Castle's board.
/// </summary>
/// <remarks>Each common event starts with the mark the game puts first in its list.</remarks>
public sealed class QuestsTests
{
    /// <summary>
    /// The message that shows nothing: a Show Text without rows.
    /// </summary>
    private static readonly RubyArray[] Silent = [At(101, 1, "", 0, 0, 2)];

    /// <summary>
    /// Amira's objective: her opening and her network's hint stay out, the branch of the story's
    /// step counts with the event it calls and past the label it jumps to, and her lists of side
    /// quests are left to the side quests.
    /// </summary>
    private static readonly RubyArray[] Objective =
    [
        At(999, 0, QuestWalk.ObjectiveEvent),
        .. Say(0, "Amira", "Let's see, your current primary objective is..."),
        At(111, 0, 1, QuestWalk.NetworkVariable, 0, 1, 2), .. Say(1, "Amira", "Give me some time."), At(115, 1), At(412, 0),
        At(111, 0, 1, 1001, 0, 10, 0), .. Say(1, "Amira", "Cross Mt. Saint Amos. Then rest."), At(117, 1, 120), At(119, 1, "tip"), .. Say(1, "Amira", "Never told."),
        At(118, 1, "tip"), .. Say(1, "Luka", "I will buy \\C[6]golden\\C[0] equipment."), At(412, 0),
        At(111, 0, 1, QuestWalk.ChaosVariable, 0, 20, 2), At(117, 1, 131), At(115, 1), At(412, 0),
        At(111, 0, 1, QuestWalk.ChaosVariable, 0, 21, 1), At(117, 1, 135), At(412, 0),
    ];

    /// <summary>
    /// The event Amira's objective calls.
    /// </summary>
    private static readonly RubyArray[] Called = [At(999, 0, 120), .. Say(0, "Amira", "Then take the eastern pass.")];

    /// <summary>
    /// Amira's first list: an entry with a remark between, an entry behind an item not held and
    /// one behind her network.
    /// </summary>
    private static readonly RubyArray[] FirstList =
    [
        At(999, 0, 131),
        .. Say(0, "Amira", "I have some other information."),
        At(111, 0, 0, 2018, 1), Mark(1), .. Say(1, "Amira", "Strange crying near Iliasville."), At(111, 1, 0, 6, 0), .. Say(2, "Amira", "She sounds scary."),
        At(411, 1), .. Say(2, "Amira", "Never told."), At(412, 1), At(412, 0),
        At(111, 0, 8, 151), At(411, 0), Mark(1), .. Say(1, "Amira", "Iron ore in the Pornof mines."), At(412, 0),
        At(111, 0, 1, QuestWalk.NetworkVariable, 0, 3, 1), Mark(1), .. Say(1, "Amira", "The engineer wants makina."), At(412, 0),
    ];

    /// <summary>
    /// Amira's second list, from the Chaos route's step 21.
    /// </summary>
    private static readonly RubyArray[] SecondList = [At(999, 0, 135), Mark(0), .. Say(0, "Amira", "Chaos errands.")];

    /// <summary>
    /// The board's page of requests: one behind a script's check, one behind a companion in the party
    /// whose first Show Text is there twice, the first without rows, and one after them.
    /// </summary>
    private static readonly RubyArray[] Board =
    [
        At(111, 0, 12, "actor_class_level_over?(1, 151, 10)"), Mark(1), .. Say(1, "Alice", "Homework."), At(412, 0),
        At(111, 0, 4, 56, 0), Mark(1), .. Silent, .. Say(1, "Pina", "Take me to Harpy Village."), .. Say(1, "Luka", "I will."), At(412, 0),
        At(111, 0, 0, 6, 0), Mark(1), .. Say(1, "Hild", "「来て」と言った。\u3000次。"), At(412, 0),
    ];

    /// <summary>
    /// The context the topics answer on.
    /// </summary>
    private readonly UiContext _topics = new();

    /// <summary>
    /// Registers the topics and hands the lists over as they are asked for.
    /// </summary>
    public QuestsTests()
    {
        QuestTopics.Register(_topics.Context);
        var commons = new Dictionary<int, RubyArray[]> { [QuestWalk.ObjectiveEvent] = Objective, [120] = Called, [131] = FirstList, [135] = SecondList };
        RubyHash asked = Lists(new RubyHash { { "anew", true } });
        while (asked["commons"].AsArray().Count > 0)
        {
            var handed = new RubyHash();
            foreach (RubyValue id in asked["commons"].AsArray())
            {
                handed[id] = new RubyArray(commons.GetValueOrDefault(id.AsInt(), []));
            }

            asked = Lists(new RubyHash { { "commons", handed }, { "board", new RubyArray([new RubyArray(), new RubyArray(Board)]) } });
        }

        Assert.Equal(new RubyArray([6, 2018]), asked["switches"]);
        Assert.True(asked["board"].IsNil);
    }

    /// <summary>
    /// Asserts that the page tells what the game would show now: the objective by its first
    /// sentence, the side quests numbered, and every request by the companion who asks, also behind
    /// a Show Text that is there twice, which made the look-up by place lose the requests after it.
    /// </summary>
    [Fact]
    public void Page_TellsTheQuestsAsTheGameRunsThem_WithEveryRequestAfterADoubledShowText()
    {
        RubyHash page = Read(new Dictionary<int, RubyValue> { [1001] = 10, [QuestWalk.NetworkVariable] = 3, [QuestWalk.ChaosVariable] = RubyNil.Value }, true, true);

        RubyHash main = page["main"].AsHash();
        Assert.Equal(("Main quest · Amira", "Main quest", "Cross Mt. Saint Amos."), (main["title"].AsText(), page["title"].AsText(), page["text"].AsText()));
        Assert.Equal(["Cross Mt. Saint Amos. Then rest.", "Then take the eastern pass.", "I will buy golden equipment."], Texts(main));
        Assert.Equal(["1. Strange crying near Iliasville. She sounds scary.", "2. Iron ore in the Pornof mines.", "3. The engineer wants makina."], Told(page, 0));
        Assert.Equal(["Pina Take me to Harpy Village.", "Hild 「来て」と言った。\u3000次。"], Told(page, 1));
        Assert.Equal(["Take me to Harpy Village.", "「来て」と言った。"], Quests(page, 1).Select(quest => quest["first"].AsText()));
        Assert.Equal(("Side quest 2 · Amira", "Request · Pina"), (Quests(page, 0)[1]["title"].AsText(), Quests(page, 1)[0]["title"].AsText()));
    }

    /// <summary>
    /// Asserts that from the Chaos route's step 21 the side quests come from Amira's second list, and
    /// that the page says so where the game tells no quest.
    /// </summary>
    [Fact]
    public void Page_TakesTheSecondListFromTheChaosRoutesStep_AndSaysWhereThereIsNone()
    {
        RubyHash page = Read(new Dictionary<int, RubyValue> { [QuestWalk.ChaosVariable] = QuestWalk.ChaosSideStep }, false, false);

        Assert.Equal(["1. Chaos errands."], Told(page, 0));
        Assert.True(page["main"].IsNil);
        Assert.Equal("None right now.", page["text"].AsText());
        Assert.Empty(Quests(page, 1));
        Assert.Equal("None right now.", page["groups"].AsArray()[1].AsHash()["none"].AsText());
    }

    /// <summary>
    /// Hands lists over.
    /// </summary>
    /// <param name="handed">The lists.</param>
    /// <returns>What is asked for.</returns>
    private RubyHash Lists(RubyHash handed) => _topics.Value(QuestTopics.Lists, handed).AsHash();

    /// <summary>
    /// Reads the page with a game's live values; the party holds no item.
    /// </summary>
    /// <param name="variables">The variables set, the others 0.</param>
    /// <param name="scary">Whether switch 6 is on; switch 2018 is off.</param>
    /// <param name="party">Whether character 56 is in the party.</param>
    /// <returns>The page.</returns>
    private RubyHash Read(Dictionary<int, RubyValue> variables, bool scary, bool party)
    {
        RubyHash asked = Lists([]);
        return _topics.Value(QuestTopics.Read, new RubyHash
        {
            { "switches", new RubyArray([scary, false]) },
            { "variables", new RubyArray(asked["variables"].AsArray().Select(id => variables.GetValueOrDefault(id.AsInt(), 0))) },
            { "party", new RubyArray([party]) }, { "items", new RubyArray([false]) },
        }).AsHash();
    }

    /// <summary>
    /// Finds the quests of a group.
    /// </summary>
    /// <param name="page">The page.</param>
    /// <param name="group">The group's place.</param>
    /// <returns>The quests.</returns>
    private static List<RubyHash> Quests(RubyHash page, int group) => [.. page["groups"].AsArray()[group].AsHash()["quests"].AsArray().Select(quest => quest.AsHash())];

    /// <summary>
    /// Writes the quests of a group as a line each: the label, then the texts.
    /// </summary>
    /// <param name="page">The page.</param>
    /// <param name="group">The group's place.</param>
    /// <returns>The lines.</returns>
    private static List<string> Told(RubyHash page, int group) => [.. Quests(page, group).Select(quest => quest["label"].AsText() + " " + string.Join(' ', Texts(quest)))];

    /// <summary>
    /// Reads a quest's texts.
    /// </summary>
    /// <param name="quest">The quest.</param>
    /// <returns>The texts.</returns>
    private static List<string> Texts(RubyHash quest) => [.. quest["texts"].AsArray().Select(text => text.AsText())];

    /// <summary>
    /// Writes a command as the scripts hand it over.
    /// </summary>
    /// <param name="code">Its code.</param>
    /// <param name="indent">Its indent.</param>
    /// <param name="parameters">Its parameters.</param>
    /// <returns>The command.</returns>
    private static RubyArray At(int code, int indent, params RubyValue[] parameters) => new([code, new RubyArray(parameters), indent]);

    /// <summary>
    /// Writes a message: the command that shows a face, then its line, the speaker in the name box code.
    /// </summary>
    /// <param name="indent">Its indent.</param>
    /// <param name="speaker">Who says it.</param>
    /// <param name="text">Its line.</param>
    /// <returns>The two commands.</returns>
    private static RubyArray[] Say(int indent, string speaker, string text) => [At(101, indent, "amira_fc1", 0, 0, 2), At(401, indent, $"\\n<{speaker}>{text}")];

    /// <summary>
    /// Writes the mark at the start of a quest.
    /// </summary>
    /// <param name="indent">Its indent.</param>
    /// <returns>The command.</returns>
    private static RubyArray Mark(int indent) => At(122, indent, QuestWalk.QuestCount, QuestWalk.QuestCount, 0, 0, 1);
}
