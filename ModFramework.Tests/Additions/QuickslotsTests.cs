//----------------------------------------------------------------
//  QuickslotsTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-21: Moved into the Mod Framework's UI Additions
//      Paulinchen  2026-11-15: Created
//
//----------------------------------------------------------------

using System.Linq;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Topics;

namespace MGQParadox.ModFramework.Tests.Additions;

/// <summary>
/// Covers the Bar's quickslots as additions_quickslots.rbx asks them: a save's slots, placing and
/// clearing, what a press does, the order of the refusals and how a slot looks.
/// </summary>
public sealed class QuickslotsTests
{
    /// <summary>
    /// The context the topics answer on.
    /// </summary>
    private readonly UiContext _topics = new();

    /// <summary>
    /// Registers the topics.
    /// </summary>
    public QuickslotsTests()
    {
        QuickslotTopics.Register(_topics.Context);
    }

    /// <summary>
    /// Asserts a player's way through the slots: an old save gives ten empty slots, a potion and a
    /// heal are placed and a third entry cleared, each scope plans its own way, the refusals come
    /// in their order with their texts, and a caster who left the party dims the heal.
    /// </summary>
    [Fact]
    public void Slots_FollowAPlayerFromAnOldSaveToEveryKindOfPress()
    {
        RubyArray empty = _topics.Value(QuickslotTopics.Read, new RubyHash { { "field", RubyNil.Value }, { "known", new RubyArray() } }).AsArray();
        _topics.Value(QuickslotTopics.Place, Placing(2, "item", 5, 0, "Miracle Drug", null));
        _topics.Value(QuickslotTopics.Place, Placing(5, "skill", 1460, 6, "Heal", "Alice"));
        _topics.Value(QuickslotTopics.Place, Placing(4, "item", 9, 0, "Elixir", null));
        RubyArray slots = _topics.Value(QuickslotTopics.Clear, 4).AsArray();

        Assert.Equal(10, empty.Count);
        Assert.True(empty.All(slot => slot.IsNil));
        Assert.Equal(new RubyArray(["item", 5, 0]), slots[1]);
        Assert.Equal(new RubyArray(["skill", 1460, 6]), slots[4]);
        Assert.True(slots[3].IsNil);

        Assert.Equal("target_list", Act(Plan(2, true, Free, Item("Miracle Drug", 7))));
        Assert.Equal("target", Act(Plan(2, true, Free, Item("Miracle Drug", 7), new RubyArray([16, "Granberia", true]))));
        Assert.Equal("No effect on Alice.", Reason(Plan(2, false, Free, Item("Miracle Drug", 7), new RubyArray([6, "Alice", false]))));
        Assert.Equal("all", Act(Plan(2, true, Free, Item("Last Elixir", 8))));
        Assert.Equal("user", Act(Plan(2, true, Free, Item("Buy HP", 11))));
        Assert.Equal("none", Act(Plan(2, true, Free, Item("Harpy Feather", 0))));
        Assert.Equal("warp", Act(Plan(2, false, Free, Item("Warp", 0, warp: true))));
        Assert.Equal("It would have no effect.", Reason(Plan(2, true, Free, Item("Miracle Drug", 7, effective: 0))));

        RubyHash gone = Item("Elixir", 7, count: 0);
        Assert.Equal("Not during an event or message.", Reason(Plan(2, true, Gates(mapFree: false, menuLocked: true), gone)));
        Assert.Equal("The game's menu is locked here.", Reason(Plan(4, true, Gates(menuLocked: true), null)));
        Assert.Equal("Quickslot 4 is empty.", Reason(Plan(4, true, Free, null)));
        Assert.Equal("slot_list", Act(Plan(4, false, Free, null)));
        RubyHash refused = Plan(2, false, Free, gone);
        Assert.Equal("No Elixir left.", Reason(refused));
        Assert.True(refused["toast"].AsBool());

        RubyHash left = Skill("Heal", "Alice", inParty: false);
        Assert.Equal("Alice is not in the party.", Reason(Plan(5, true, Free, left)));
        Assert.Equal("Alice lacks the MP.", Reason(Plan(5, true, Free, Skill("Heal", "Alice", usable: false, costShort: true))));
        RubyArray looks = _topics.Value(QuickslotTopics.Look, new RubyHash
        {
            { "gates", Free }, { "keys", new RubyArray(["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]) },
            { "facts", new RubyArray([RubyNil.Value, Item("Miracle Drug", 7, count: 1200), RubyNil.Value, RubyNil.Value, left]) },
        }).AsArray();
        Assert.Equal(["Quickslot 1 (1)", "Empty: click to fill it."], Lines(looks[0]));
        Assert.Equal(["Miracle Drug (2)", "1200 in the bag", "Right click to change."], Lines(looks[1]));
        Assert.Equal("999+", looks[1].AsArray()[1].AsText());
        Assert.Equal(["Heal (5)", "Alice, 2 MP", "Alice is not in the party.", "Right click to change."], Lines(looks[4]));
        Assert.Equal("Alice is not in the party.", looks[4].AsArray()[0].AsText());

        Assert.Contains("quickslots: no quickslots in the save, ten empty", _topics.Log.Lines);
        Assert.Contains("quickslots: quickslot 5: placed Heal (skill 1460) of Alice (actor 6)", _topics.Log.Lines);
        Assert.Contains("quickslots: quickslot 4: cleared", _topics.Log.Lines);
        Assert.Contains("quickslots: quickslot 2: used Miracle Drug (item 5) on Granberia (actor 16) by key", _topics.Log.Lines);
        Assert.Contains("quickslots: quickslot 2 refused by click: No Elixir left.", _topics.Log.Lines);
    }

    /// <summary>
    /// Asserts that a save's entry whose item the game's data lacks, or that does not read, comes
    /// back as an empty slot, and the missing one is logged once.
    /// </summary>
    [Fact]
    public void Read_EmptiesEntriesTheDataLacks()
    {
        RubyHash save = new()
        {
            { "field", new RubyArray([new RubyArray(["item", 5, 0]), new RubyArray(["item", 777, 0]), new RubyArray(["spell", 1, 1])]) },
            { "known", new RubyArray([true, false, true]) },
        };

        RubyArray slots = _topics.Value(QuickslotTopics.Read, save).AsArray();
        _topics.Value(QuickslotTopics.Read, save);

        Assert.Equal(new RubyArray(["item", 5, 0]), slots[0]);
        Assert.True(slots.Skip(1).All(slot => slot.IsNil));
        Assert.Single(_topics.Log.Lines, line => line == "quickslots: quickslot 2: item 777 is not in this game's data, read as empty");
        Assert.Contains("quickslots: quickslots read from the save: 1 of 10 hold something", _topics.Log.Lines);
    }

    /// <summary>
    /// The gates of a free map.
    /// </summary>
    private static RubyHash Free => Gates();

    /// <summary>
    /// Writes the gates.
    /// </summary>
    /// <param name="mapFree">Whether no event or message runs.</param>
    /// <param name="menuLocked">Whether the game locked its menu.</param>
    /// <returns>The gates.</returns>
    private static RubyHash Gates(bool mapFree = true, bool menuLocked = false) =>
        new() { { "map_free", mapFree }, { "typing", false }, { "busy", false }, { "menu_locked", menuLocked } };

    /// <summary>
    /// Writes the facts of an item the party holds and may use.
    /// </summary>
    /// <param name="name">Its name.</param>
    /// <param name="scope">Its scope.</param>
    /// <param name="count">How many the party holds.</param>
    /// <param name="effective">How many party characters it acts on.</param>
    /// <param name="warp">Whether it opens the warp screen.</param>
    /// <returns>The facts.</returns>
    private static RubyHash Item(string name, long scope, long count = 5, long effective = 3, bool warp = false) => new()
    {
        { "name", name }, { "count", count }, { "usable", count > 0 }, { "scope", scope }, { "warp", warp }, { "effective", effective }, { "user", "Granberia" },
    };

    /// <summary>
    /// Writes the facts of a heal of a caster.
    /// </summary>
    /// <param name="name">Its name.</param>
    /// <param name="caster">Its caster's name.</param>
    /// <param name="inParty">Whether the caster is in the party.</param>
    /// <param name="usable">Whether the game's menu shows it usable.</param>
    /// <param name="costShort">Whether the caster lacks its cost.</param>
    /// <returns>The facts.</returns>
    private static RubyHash Skill(string name, string caster, bool inParty = true, bool usable = true, bool costShort = false) => new()
    {
        { "name", name }, { "caster", caster }, { "in_party", inParty }, { "usable", usable }, { "cost_short", costShort }, { "mp_cost", 2 }, { "scope", 7 },
        { "effective", 3 }, { "user", caster },
    };

    /// <summary>
    /// Writes a placement.
    /// </summary>
    /// <param name="slot">The slot.</param>
    /// <param name="kind">"item" or "skill".</param>
    /// <param name="id">The item's or skill's id.</param>
    /// <param name="caster">The caster's actor id.</param>
    /// <param name="name">Its name.</param>
    /// <param name="casterName">The caster's name.</param>
    /// <returns>The request.</returns>
    private static RubyHash Placing(long slot, string kind, long id, long caster, string name, string? casterName) => new()
    {
        { "slot", slot }, { "entry", new RubyArray([kind, id, caster]) }, { "name", name }, { "caster", casterName },
    };

    /// <summary>
    /// Asks what a press does.
    /// </summary>
    /// <param name="slot">The slot.</param>
    /// <param name="byKey">Whether its keybind pressed it.</param>
    /// <param name="gates">The gates.</param>
    /// <param name="facts">The facts, null for an empty slot.</param>
    /// <param name="target">The character picked, null for none.</param>
    /// <returns>The answer.</returns>
    private RubyHash Plan(long slot, bool byKey, RubyHash gates, RubyHash? facts, RubyArray? target = null) =>
        _topics.Value(QuickslotTopics.Plan, new RubyHash
        {
            { "slot", slot }, { "key", byKey }, { "gates", gates }, { "facts", facts ?? (RubyValue)RubyNil.Value }, { "target", target ?? (RubyValue)RubyNil.Value },
        }).AsHash();

    /// <summary>
    /// Reads what an answer does.
    /// </summary>
    /// <param name="plan">The answer.</param>
    /// <returns>Its act.</returns>
    private static string Act(RubyHash plan) => plan["act"].AsText();

    /// <summary>
    /// Reads why an answer refuses.
    /// </summary>
    /// <param name="plan">The answer.</param>
    /// <returns>The reason.</returns>
    private static string Reason(RubyHash plan)
    {
        Assert.Equal("refuse", Act(plan));
        return plan["reason"].AsText();
    }

    /// <summary>
    /// Reads a look's tooltip lines.
    /// </summary>
    /// <param name="look">The look.</param>
    /// <returns>The lines' texts.</returns>
    private static string[] Lines(RubyValue look) => [.. look.AsArray()[2].AsArray().Select(line => line.AsArray()[0].AsText())];
}
