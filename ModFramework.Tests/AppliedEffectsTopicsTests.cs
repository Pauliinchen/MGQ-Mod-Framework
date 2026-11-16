//----------------------------------------------------------------
//  AppliedEffectsTopicsTests.cs
//
//  Changelog:
//      Paulinchen  2026-11-16: Covered features whose data id is no Integer
//                            - Created
//
//----------------------------------------------------------------

using System.Linq;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Topics;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers what a character's features add up to, as the scripts ask for it with the game's own
/// constants and then hand the named effects back to be sorted.
/// </summary>
public sealed class AppliedEffectsTopicsTests
{
    /// <summary>
    /// Asserts that a character's features combine as the game combines them in battle: extra
    /// strikes added up, the highest battle start SP, a skill that starts every turn from two sources
    /// applying twice, a skill cost of three rates, a skill chain with the lowest cost of its chained
    /// skills, and an element's boosters added up; and that the named effects come back with HP, MP
    /// and SP first, each category by its largest amount.
    /// </summary>
    [Fact]
    public void Combine_AddsUpAsTheGameDoesInBattle()
    {
        var ui = new UiContext();
        AppliedEffectsTopics.Register(ui.Context);
        RubyArray Rate(string text) => new() { "f", text };
        RubyArray Key(string name) => new() { "y", name };
        RubyArray Table(params RubyArray[] pairs) => new() { "h", new RubyArray(pairs) };
        RubyArray Feature(long code, long id, RubyValue value) => new() { code, id, value };
        RubyArray turnSkill = Table(new RubyArray { Key("id"), 10 }, new RubyArray { Key("per"), Rate("1.0") });

        var request = new RubyHash
        {
            ["constants"] = new RubyHash
            {
                ["FEATURE_ATK_TIMES"] = 34, ["FEATURE_BATTLER_ABILITY"] = 68, ["FEATURE_MULTI_BOOSTER"] = 69,
                ["FEATURE_SKILL_CHAIN"] = 127, ["FEATURE_SKILL_CHAIN_COST_RATE"] = 129,
                ["Battler.START_TP_RATE"] = 23, ["Battler.TURN_START_SKILL"] = 14, ["Booster.ELEMENT"] = 0,
            },
            ["namers"] = new RubyArray
            {
                new RubyArray { 34, "atk_times_name" }, new RubyArray { 68, "battler_ability_name" }, new RubyArray { 69, "multi_booster_name" },
            },
            ["features"] = new RubyArray
            {
                Feature(34, 0, 1), Feature(34, 0, 1),
                Feature(68, 23, Rate("0.5")), Feature(68, 23, Rate("0.3")),
                Feature(129, 0, Rate("0.5")), Feature(129, 0, Rate("0.7")),
                Feature(68, 14, turnSkill), Feature(68, 14, turnSkill),
                Feature(127, 1, new RubyArray { "a", new RubyArray { 2, 3 } }),
                Feature(69, 0, Table(new RubyArray { 2, Rate("0.3") })),
                Feature(69, 0, Table(new RubyArray { 2, Rate("0.2") }, new RubyArray { 3, Rate("0.5") })),
            },
            ["skill_types"] = new RubyArray { RubyNil.Value, "Dagger", "Throwing", "Ninjutsu" },
            ["costs"] = new RubyArray
            {
                new RubyArray
                {
                    "SP", Rate("0.9"), new RubyArray { new RubyArray { "Dagger", Rate("5.72") } },
                    new RubyArray { new RubyArray { "Assassinate", new RubyArray { new RubyArray { "Dagger", Rate("5.72") } }, Rate("0.5") } },
                },
            },
        };

        RubyHash combined = ui.Value(AppliedEffectsTopics.CombineTopic, request).AsHash();

        Assert.Equal(
            new RubyArray
            {
                new RubyArray { "Strikes", 0, true, 2, "From 2 sources, added up:\n1 + 1 = 2" },
                new RubyArray { "Battle Start", 2, true, Rate("0.5"), "From 2 sources, the highest counts:\nhighest of 50%, 30% = 50%" },
                new RubyArray { "Turn", 6, false, RubyNil.Value, RubyNil.Value },
                new RubyArray { "Turn", 7, false, RubyNil.Value, RubyNil.Value },
            },
            combined["effects"]);
        Assert.Equal(
            new RubyArray
            {
                new RubyArray { "Element", 9, true, Table(new RubyArray { 2, Rate("0.5") }), "From 2 sources, added up:\n30% + 20% = 50%" },
                new RubyArray { "Element", 9, true, Table(new RubyArray { 3, Rate("0.5") }), RubyNil.Value },
            },
            combined["boosts"]);
        Assert.Equal(
            new RubyArray
            {
                new RubyArray { "SP", "Other Skills SP Cost 90%", RubyNil.Value, 1 },
                new RubyArray { "SP", "Dagger SP Cost 514.8%", "Every skill 90% × Dagger 572% = 514.8%", 1 },
                new RubyArray { "SP", "Assassinate SP Cost 257.4%", "Every skill 90% × Dagger 572% × Assassinate 50% = 257.4%", 1 },
                new RubyArray { "Chains", "Dagger → Throwing → Ninjutsu", RubyNil.Value, 1 },
                new RubyArray { "Chain Effects", "Chained Skills Cost 50%", "From 2 sources, the lowest counts:\nlowest of 50%, 70% = 50%", 1 },
            },
            combined["lines"]);

        RubyArray named = new()
        {
            new RubyArray { "Strikes", "ATK Times +2", RubyNil.Value, 1 },
            new RubyArray { "Turn", "Turn Start :Auto Heal", RubyNil.Value, 1 },
            new RubyArray { "Turn", "Turn Start :Auto Heal", RubyNil.Value, 1 },
        };
        foreach (RubyValue line in combined["lines"].AsArray())
        {
            named.Add(line);
        }

        RubyHash ordered = ui.Value(AppliedEffectsTopics.OrderTopic, new RubyHash { ["effects"] = named, ["boosts"] = new RubyArray() }).AsHash();

        Assert.Equal(
            ["Dagger SP Cost 514.8% (1)", "Assassinate SP Cost 257.4% (1)", "Other Skills SP Cost 90% (1)", "Turn Start :Auto Heal (2)", "ATK Times +2 (1)",
             "Dagger → Throwing → Ninjutsu (1)", "Chained Skills Cost 50% (1)"],
            ordered["effects"].AsArray().Select(each => $"{each.AsArray()[1].AsText()} ({each.AsArray()[3].AsLong()})"));
    }

    /// <summary>
    /// Asserts that features whose data id is no Integer, as the game gives gear with a dummy
    /// enchantment (nil), a terrain boost (a Symbol) or a boost at full HP (a Float), combine per
    /// data id like the rest instead of failing the whole character.
    /// </summary>
    [Fact]
    public void Combine_TakesDataIdsThatAreNoInteger()
    {
        var ui = new UiContext();
        AppliedEffectsTopics.Register(ui.Context);
        RubyArray Rate(string text) => new() { "f", text };
        RubyArray Terrain(string name) => new() { "y", name };

        var request = new RubyHash
        {
            ["constants"] = new RubyHash { ["FEATURE_DUMMY_ENCHANT"] = 70, ["FEATURE_TERRAIN_BOOSTER"] = 71, ["FEATURE_FULL_HP_BOOST"] = 123 },
            ["namers"] = new RubyArray { new RubyArray { 70, "dummy_enchant_name" }, new RubyArray { 71, "terrain_booster_name" } },
            ["features"] = new RubyArray
            {
                new RubyArray { 70, RubyNil.Value, new RubyArray { "t", "Holy Aura" } },
                new RubyArray { 71, Terrain("forest"), Rate("0.2") },
                new RubyArray { 71, Terrain("forest"), Rate("0.4") },
                new RubyArray { 71, Terrain("cave"), Rate("0.2") },
                new RubyArray { 123, Rate("0.5"), Rate("0.3") },
            },
            ["skill_types"] = new RubyArray(),
            ["costs"] = new RubyArray(),
        };

        RubyHash combined = ui.Value(AppliedEffectsTopics.CombineTopic, request).AsHash();

        Assert.Equal(
            new RubyArray
            {
                new RubyArray { "Other", 1, true, Rate("0.4"), "From 2 sources, the highest counts:\nhighest of 20%, 40% = 40%" },
                new RubyArray { "Other", 3, true, Rate("0.2"), RubyNil.Value },
            },
            combined["effects"]);
    }
}
