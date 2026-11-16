//----------------------------------------------------------------
//  AppliedEffectsTopics.cs
//
//  Changelog:
//      Paulinchen  2026-11-16: Took features whose data id is no Integer
//                            - Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;

namespace MGQParadox.ModFramework.Topics;

/// <summary>
/// The topics that add up what a character's job, race, gear, gems, abilities and states give, the
/// way the game's Game_BattlerBase combines each kind in battle, and sort the effects the scripts
/// named with the game's own words.
/// </summary>
/// <remarks>
/// Floats and symbols cannot cross the bridge, so the scripts pack a feature's data id and value: a
/// Float as ["f", text], a Symbol as ["y", name], a String as ["t", text], an Array as ["a", items],
/// a Hash as ["h", [[key, value], ...]] and any other object as ["o", place].
/// </remarks>
internal static class AppliedEffectsTopics
{
    /// <summary>
    /// The topic that combines a character's features: { "constants" => { name => value },
    /// "namers" => [[code, naming method], ...], "features" => [[code, packed data id, packed value], ...],
    /// "skill_types" => [name, ...], "costs" => [[category, every skill's rate, [[skill type, rate],
    /// ...], [[skill, [[skill type, rate], ...], own rate], ...]], ...] } answers { "effects" =>
    /// [[category, feature, combined, value, formula], ...], "boosts" => the same, "lines" =>
    /// [[category, text, formula, times], ...] }: each entry names the feature at that place of the
    /// request, with the combined value in place of its own when combined is true.
    /// </summary>
    public const string CombineTopic = "game.effects.combine";

    /// <summary>
    /// The topic that sorts the named effects and boosts: { "effects" => [[category, text, formula,
    /// times], ...], "boosts" => [[category, text, formula], ...] } answers both in the order of
    /// their categories, then by the amount in their texts, the largest first; effects of one text
    /// and category that apply one by one become one with their count.
    /// </summary>
    public const string OrderTopic = "game.effects.order";

    /// <summary>
    /// The category of the skill chains among the effects.
    /// </summary>
    internal const string Chains = "Chains";

    /// <summary>
    /// The category of the damage and cost of chained skills among the effects.
    /// </summary>
    internal const string ChainEffects = "Chain Effects";

    /// <summary>
    /// The category an effect or boost without one of its own goes to.
    /// </summary>
    internal const string Other = "Other";

    /// <summary>
    /// The naming method of the boosters, whose features are the boosts.
    /// </summary>
    private const string BoosterNamer = "multi_booster_name";

    /// <summary>
    /// The lowest rate the game lets a skill cost.
    /// </summary>
    private const double LeastCost = 0.01;

    /// <summary>
    /// How a kind of feature combines: added up, multiplied, the highest or lowest counting, chances
    /// combined as 1 - (1 - a)(1 - b), a flag that applies once, lists of states joined, extra
    /// strikes added up, skill cost rates multiplied but never below <see cref="LeastCost"/>, max SP
    /// added up with its sign, or the best experience bonus less the worst cut.
    /// </summary>
    private enum Rule
    {
        Sum,
        Product,
        Max,
        Min,
        Chance,
        Once,
        Union,
        Repeat,
        Cost,
        Tp,
        Exp,
    }

    /// <summary>
    /// How the game combines each kind of effect, read from its Game_BattlerBase: the feature code,
    /// the data id (null for every data id of the code), the rule and whether its values are counts
    /// rather than rates. Kinds left out apply one by one.
    /// </summary>
    private static readonly (string Code, string? Id, Rule Rule, bool Count)[] Rules =
    [
        ("FEATURE_DEBUFF_RATE", null, Rule.Product, false),
        ("FEATURE_ATK_STATE", null, Rule.Sum, false),
        ("FEATURE_ATK_TIMES", null, Rule.Sum, true),
        ("FEATURE_ATK_SPEED", null, Rule.Once, false),
        ("FEATURE_ATK_ELEMENT", null, Rule.Once, false),
        ("FEATURE_SLOT_TYPE", null, Rule.Once, false),
        ("FEATURE_SPECIAL_FLAG", null, Rule.Once, false),
        ("FEATURE_PARTY_ABILITY", null, Rule.Once, false),
        ("FEATURE_BLOCK_RATE", null, Rule.Chance, false),
        ("FEATURE_TERRAIN_BOOSTER", null, Rule.Max, false),
        ("FEATURE_PARTY_EX_ABILITY", "PartyEx.GET_GOLD_RATE", Rule.Max, false),
        ("FEATURE_PARTY_EX_ABILITY", "PartyEx.GET_ITEM_RATE", Rule.Max, false),
        ("FEATURE_PARTY_EX_ABILITY", "PartyEx.COLLECT_RATE", Rule.Max, false),
        ("FEATURE_PARTY_EX_ABILITY", "PartyEx.ENCOUNTER_RATE", Rule.Product, false),
        ("FEATURE_PARTY_EX_ABILITY", "PartyEx.SLOT_CHANCE", Rule.Once, false),
        ("FEATURE_PARTY_EX_ABILITY", "PartyEx.UNLOCK_LEVEL", Rule.Max, true),
        ("FEATURE_BATTLER_ABILITY", "Battler.STEAL_SUCCESS", Rule.Max, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.AUTO_STAND", Rule.Once, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.HEEL_REVERSE", Rule.Once, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.AUTO_STATE", Rule.Union, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.METAL_BODY", Rule.Once, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.DEFENSE_WALL", Rule.Once, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.DAMAGE_MP_CONVERT", Rule.Once, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.DAMAGE_GOLD_CONVERT", Rule.Once, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.DAMAGE_MP_DRAIN", Rule.Once, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.DAMAGE_GOLD_DRAIN", Rule.Once, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.STYPE_COST_RATE", Rule.Cost, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.SKILL_COST_RATE", Rule.Cost, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.TP_COST_RATE", Rule.Product, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.HP_COST_RATE", Rule.Product, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.GOLD_COST_RATE", Rule.Product, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.INCREASE_TP", Rule.Tp, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.START_TP_RATE", Rule.Max, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.BATTLE_END_HEEL_HP", Rule.Max, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.BATTLE_END_HEEL_MP", Rule.Max, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.CERTAIN_COUNTER", Rule.Once, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.MAGICAL_COUNTER", Rule.Chance, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.PHYSICAL_REFLECTION", Rule.Chance, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.CONSIDERATE", Rule.Once, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.GET_EXP_RATE", Rule.Exp, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.GET_CLASSEXP_RATE", Rule.Exp, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.INVOKE_REPEATS_TYPE", Rule.Repeat, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.INVOKE_REPEATS_SKILL", Rule.Repeat, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.OWN_CRUSH_RESIST", Rule.Once, false),
        ("FEATURE_BATTLER_ABILITY", "Battler.IGNORE_OVER_DRIVE", Rule.Once, false),
    ];

    /// <summary>
    /// The category of each kind of effect: the feature code and the data id, null for every data id
    /// of the code. Kinds left out go to <see cref="Other"/>; skill costs go by what they cost.
    /// </summary>
    private static readonly (string Category, string Code, string? Id)[] Categories =
    [
        ("Strikes", "FEATURE_ATK_ELEMENT", null),
        ("Strikes", "FEATURE_ATK_STATE", null),
        ("Strikes", "FEATURE_ATK_TIMES", null),
        ("Strikes", "FEATURE_ATK_SPEED", null),
        ("Strikes", "FEATURE_BATTLER_ABILITY", "Battler.NORMAL_ATTACK"),
        ("Strikes", "FEATURE_BATTLER_ABILITY", "Battler.INVOKE_REPEATS_TYPE"),
        ("Strikes", "FEATURE_BATTLER_ABILITY", "Battler.INVOKE_REPEATS_SKILL"),
        ("Wielding", "FEATURE_SLOT_TYPE", null),
        ("SP", "FEATURE_BATTLER_ABILITY", "Battler.TP_COST_RATE"),
        ("SP", "FEATURE_BATTLER_ABILITY", "Battler.INCREASE_TP"),
        ("SP", "FEATURE_SPECIAL_FLAG", "Flag.PRESERVE_TP"),
        ("Battle Start", "FEATURE_BATTLER_ABILITY", "Battler.START_TP_RATE"),
        ("MP", "FEATURE_BATTLER_ABILITY", "Battler.DAMAGE_MP_CONVERT"),
        ("MP", "FEATURE_BATTLER_ABILITY", "Battler.DAMAGE_MP_DRAIN"),
        ("HP", "FEATURE_BATTLER_ABILITY", "Battler.HP_COST_RATE"),
        ("HP", "FEATURE_BATTLER_ABILITY", "Battler.HEEL_REVERSE"),
        ("HP", "FEATURE_BATTLER_ABILITY", "Battler.TRIGGER_STATE"),
        ("Gold", "FEATURE_BATTLER_ABILITY", "Battler.GOLD_COST_RATE"),
        ("Gold", "FEATURE_BATTLER_ABILITY", "Battler.DAMAGE_GOLD_CONVERT"),
        ("Gold", "FEATURE_BATTLER_ABILITY", "Battler.DAMAGE_GOLD_DRAIN"),
        ("Defense", "FEATURE_BLOCK_RATE", null),
        ("Defense", "FEATURE_DEBUFF_RATE", null),
        ("Defense", "FEATURE_BATTLER_ABILITY", "Battler.PHYSICAL_REFLECTION"),
        ("Defense", "FEATURE_BATTLER_ABILITY", "Battler.AUTO_STAND"),
        ("Defense", "FEATURE_BATTLER_ABILITY", "Battler.METAL_BODY"),
        ("Defense", "FEATURE_BATTLER_ABILITY", "Battler.DEFENSE_WALL"),
        ("Defense", "FEATURE_BATTLER_ABILITY", "Battler.INVALIDATE_WALL"),
        ("Defense", "FEATURE_BATTLER_ABILITY", "Battler.OWN_CRUSH_RESIST"),
        ("Defense", "FEATURE_BATTLER_ABILITY", "Battler.IGNORE_OVER_DRIVE"),
        ("Defense", "FEATURE_SPECIAL_FLAG", "Flag.GUARD"),
        ("Defense", "FEATURE_SPECIAL_FLAG", "Flag.SUBSTITUTE"),
        ("Counters", "FEATURE_BATTLER_ABILITY", "Battler.CERTAIN_COUNTER"),
        ("Counters", "FEATURE_BATTLER_ABILITY", "Battler.MAGICAL_COUNTER"),
        ("Counters", "FEATURE_BATTLER_ABILITY", "Battler.CONSIDERATE"),
        ("Battle Start", "FEATURE_BATTLER_ABILITY", "Battler.AUTO_STATE"),
        ("Battle Start", "FEATURE_BATTLER_ABILITY", "Battler.BATTLE_START_SKILL"),
        ("Turn", "FEATURE_BATTLER_ABILITY", "Battler.TURN_START_SKILL"),
        ("Turn", "FEATURE_BATTLER_ABILITY", "Battler.TURN_END_SKILL"),
        ("Turn", "FEATURE_ACTION_PLUS", null),
        ("Defeat", "FEATURE_BATTLER_ABILITY", "Battler.DEAD_SKILL"),
        ("Defeat", "FEATURE_BATTLER_ABILITY", "Battler.FINAL_INVOKE"),
        ("After Battle", "FEATURE_BATTLER_ABILITY", "Battler.BATTLE_END_HEEL_HP"),
        ("After Battle", "FEATURE_BATTLER_ABILITY", "Battler.BATTLE_END_HEEL_MP"),
        ("After Battle", "FEATURE_BATTLER_ABILITY", "Battler.GET_EXP_RATE"),
        ("After Battle", "FEATURE_BATTLER_ABILITY", "Battler.GET_CLASSEXP_RATE"),
        ("After Battle", "FEATURE_BATTLER_ABILITY", "Battler.STEAL_SUCCESS"),
        ("Party", "FEATURE_PARTY_ABILITY", null),
        ("Party", "FEATURE_PARTY_EX_ABILITY", null),
    ];

    /// <summary>
    /// The order of the effects' categories: what a character's HP, MP and SP do first.
    /// </summary>
    private static readonly string[] EffectOrder =
    [
        "HP", "MP", "SP", "Battle Start", "Turn", "Strikes", Chains, ChainEffects, "Wielding", "Gold", "Defense", "Counters",
        "Defeat", "After Battle", "Party", Other,
    ];

    /// <summary>
    /// The category of a skill cost, by what it costs as the game names it.
    /// </summary>
    private static readonly Dictionary<string, string> CostCategories = new(StringComparer.Ordinal)
    {
        ["TP"] = "SP", ["MP"] = "MP", ["HP"] = "HP", ["GOLD"] = "Gold",
    };

    /// <summary>
    /// How the game combines each kind of booster, by its data id's name; kinds left out apply one
    /// by one.
    /// </summary>
    private static readonly Dictionary<string, Rule> Boosters = new(StringComparer.Ordinal)
    {
        ["ELEMENT"] = Rule.Sum, ["WEAPON_PHYSICAL"] = Rule.Sum, ["WEAPON_MAGICAL"] = Rule.Sum, ["WEAPON_CERTAIN"] = Rule.Sum,
        ["STATE_RATIO_TYPE"] = Rule.Sum, ["STATE_FIX_TYPE"] = Rule.Sum, ["SKILL_TYPE"] = Rule.Sum, ["STATE_RATIO_SKILL"] = Rule.Sum,
        ["SKILL"] = Rule.Sum, ["WTYPE_SKILL"] = Rule.Sum, ["CRITICAL"] = Rule.Sum, ["COUNTER"] = Rule.Max,
        ["OVER_SOUL"] = Rule.Max, ["FALL_HP"] = Rule.Once,
    };

    /// <summary>
    /// The boosters whose value holds a rate per element, skill type, weapon type or skill, each of
    /// which adds up on its own.
    /// </summary>
    private static readonly HashSet<string> KeyedBoosters = new(StringComparer.Ordinal)
    {
        "ELEMENT", "WEAPON_PHYSICAL", "WEAPON_MAGICAL", "WEAPON_CERTAIN", "STATE_RATIO_TYPE", "STATE_FIX_TYPE", "SKILL_TYPE",
        "STATE_RATIO_SKILL", "SKILL", "WTYPE_SKILL",
    };

    /// <summary>
    /// The category of each kind of booster, by its data id's name; kinds left out go to
    /// <see cref="Other"/>.
    /// </summary>
    private static readonly Dictionary<string, string> BoostCategories = new(StringComparer.Ordinal)
    {
        ["ELEMENT"] = "Element",
        ["SKILL_TYPE"] = "Skill Type", ["STATE_RATIO_TYPE"] = "Skill Type", ["STATE_FIX_TYPE"] = "Skill Type",
        ["WEAPON_PHYSICAL"] = "Weapon", ["WEAPON_MAGICAL"] = "Weapon", ["WEAPON_CERTAIN"] = "Weapon", ["WTYPE_SKILL"] = "Weapon",
        ["SKILL"] = "Skill", ["STATE_RATIO_SKILL"] = "Skill",
        ["CRITICAL"] = "Critical & Counter", ["COUNTER"] = "Critical & Counter", ["OVER_SOUL"] = "Critical & Counter",
    };

    /// <summary>
    /// The order of the boosts' categories.
    /// </summary>
    private static readonly string[] BoostOrder = ["Element", "Skill Type", "Weapon", "Skill", "Critical & Counter", Other];

    /// <summary>
    /// The naming methods whose features are no effects: they show as resists, stats, skill types or
    /// boosts, or only mean something on the item that has them.
    /// </summary>
    private static readonly HashSet<string> NotEffects = new(StringComparer.Ordinal)
    {
        "element_rate_name", "state_rate_name", "state_resist_name", "element_drain_name", "param_name", "xparam_name",
        "xparam_ex_name", "sparam_name", "stype_add_name", "stype_seal_name", BoosterNamer, "equip_wtype_name",
        "equip_atype_name", "equip_fix_name", "equip_seal_name", "equip_mastery_name", "collaplse_type_name", "dummy_enchant_name",
    };

    /// <summary>
    /// The rates of skill costs among the effects, which the cost lines show as what they add up to.
    /// </summary>
    private static readonly string[] CostFeatures =
        ["Battler.STYPE_COST_RATE", "Battler.SKILL_COST_RATE", "Battler.TP_COST_RATE", "Battler.HP_COST_RATE"];

    /// <summary>
    /// How each rule reads in a formula's first line.
    /// </summary>
    private static readonly Dictionary<Rule, string> Words = new()
    {
        [Rule.Sum] = "added up", [Rule.Product] = "multiplied", [Rule.Max] = "the highest counts", [Rule.Min] = "the lowest counts",
        [Rule.Chance] = "chances combined", [Rule.Cost] = "multiplied, never below 1%", [Rule.Tp] = "added up",
        [Rule.Exp] = "the best bonus less the worst cut",
    };

    /// <summary>
    /// The amount in an effect's text, such as 150 in "Dagger Booster 150%".
    /// </summary>
    private static readonly Regex Amount = new(@"\d+(?:\.\d+)?", RegexOptions.CultureInvariant);

    /// <summary>
    /// A thousands separator between two digits, which the amount is read without.
    /// </summary>
    private static readonly Regex Thousands = new(@"(\d),(\d)", RegexOptions.CultureInvariant);

    /// <summary>
    /// Registers the topics on a context.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    public static void Register(BridgeContext context)
    {
        context.Register(CombineTopic, (_, request) => Combine(request.AsHash()));
        context.Register(OrderTopic, (_, request) => Order(request.AsHash()));
    }

    /// <summary>
    /// Combines a character's features, see <see cref="CombineTopic"/>.
    /// </summary>
    /// <param name="request">The game's constants and naming methods and the character's features,
    /// skill types and skill costs.</param>
    /// <returns>The effects, the boosts and the lines written here.</returns>
    internal static RubyValue Combine(RubyHash request)
    {
        var game = new GameNames(request["constants"].AsHash());
        RubyArray namers = request["namers"].AsArray();
        var features = request["features"].AsArray().Select((each, place) => Feature.Of(place, each.AsArray())).ToList();
        var effectCodes = namers.Select(each => each.AsArray())
            .Where(each => !NotEffects.Contains(each[1].AsText()))
            .Select(each => each[0].AsInt())
            .Distinct()
            .ToList();
        int? boosterCode = namers.Select(each => each.AsArray()).Where(each => each[1].AsText() == BoosterNamer).Select(each => (int?)each[0].AsInt()).FirstOrDefault();
        RubyArray skillTypes = request["skill_types"].AsArray();

        var lines = new RubyArray();
        foreach (RubyArray line in Costs(request["costs"].AsArray()).Concat(SkillChains(game, features, skillTypes)))
        {
            lines.Add(line);
        }

        return new RubyHash
        {
            ["effects"] = new RubyArray(Effects(game, features, effectCodes)),
            ["boosts"] = new RubyArray(boosterCode is int code ? Boosts(game, features.Where(each => each.Code == code)) : []),
            ["lines"] = lines,
        };
    }

    /// <summary>
    /// Sorts the named effects and boosts, see <see cref="OrderTopic"/>.
    /// </summary>
    /// <param name="request">The effects and the boosts.</param>
    /// <returns>Both sorted.</returns>
    internal static RubyValue Order(RubyHash request)
    {
        var effects = new List<(string Category, string Text, RubyValue Formula, long Times)>();
        foreach (RubyValue each in request["effects"].AsArray())
        {
            RubyArray entry = each.AsArray();
            (string category, string text, RubyValue formula, long times) = (entry[0].AsText(), entry[1].AsText(), entry[2], entry[3].AsLong());
            int same = formula.IsNil ? effects.FindIndex(other => other.Formula.IsNil && other.Category == category && other.Text == text) : -1;
            if (same >= 0)
            {
                effects[same] = effects[same] with { Times = effects[same].Times + times };
            }
            else
            {
                effects.Add((category, text, formula, times));
            }
        }

        var boosts = request["boosts"].AsArray().Select(each => each.AsArray()).Select(entry => (Category: entry[0].AsText(), Text: entry[1].AsText(), Formula: entry[2]));
        return new RubyHash
        {
            ["effects"] = new RubyArray(Sorted(effects, EffectOrder, each => each.Category, each => each.Text)
                .Select(each => (RubyValue)new RubyArray { each.Category, each.Text, each.Formula, each.Times })),
            ["boosts"] = new RubyArray(Sorted(boosts, BoostOrder, each => each.Category, each => each.Text)
                .Select(each => (RubyValue)new RubyArray { each.Category, each.Text, each.Formula })),
        };
    }

    /// <summary>
    /// Sorts entries by their categories' order, then by the amount in their texts, the largest
    /// first, then by text; those without an amount follow those with one, and categories the order
    /// lacks follow every other.
    /// </summary>
    /// <typeparam name="T">The entry.</typeparam>
    /// <param name="entries">The entries.</param>
    /// <param name="order">The categories in order.</param>
    /// <param name="category">Reads an entry's category.</param>
    /// <param name="text">Reads an entry's text.</param>
    /// <returns>The entries sorted.</returns>
    private static IEnumerable<T> Sorted<T>(IEnumerable<T> entries, string[] order, Func<T, string> category, Func<T, string> text)
    {
        int Place(T entry)
        {
            int place = Array.IndexOf(order, category(entry));
            return place < 0 ? order.Length : place;
        }

        double? AmountOf(T entry)
        {
            Match found = Amount.Match(Thousands.Replace(text(entry), "$1$2"));
            return found.Success ? double.Parse(found.Value, CultureInfo.InvariantCulture) : null;
        }

        return entries
            .OrderBy(Place)
            .ThenBy(entry => AmountOf(entry) is null ? 1 : 0)
            .ThenByDescending(entry => AmountOf(entry) ?? 0)
            .ThenBy(entry => text(entry).ToLowerInvariant(), StringComparer.Ordinal);
    }

    /// <summary>
    /// Combines the features of the effects' codes, kind by kind in the order of the codes, without
    /// the rates of skill costs, which <see cref="Costs"/> shows as what they add up to.
    /// </summary>
    /// <param name="game">The game's constants.</param>
    /// <param name="features">The character's features.</param>
    /// <param name="codes">The effects' codes.</param>
    /// <returns>The entries, see <see cref="CombineTopic"/>.</returns>
    private static IEnumerable<RubyValue> Effects(GameNames game, List<Feature> features, List<int> codes)
    {
        int? ability = game.Code("FEATURE_BATTLER_ABILITY");
        var costIds = CostFeatures.Select(game.Id).OfType<int>().ToHashSet();
        foreach (int code in codes)
        {
            var kept = features.Where(each => each.Code == code && !(each.Code == ability && each.DataId is int id && costIds.Contains(id)));
            foreach (var group in kept.GroupBy(each => GroupKey(game, each)))
            {
                (Rule Rule, bool Count)? rule = game.RuleOf(group.First());
                string category = CategoryOf(game, group.First(), rule?.Rule);
                foreach (RubyValue entry in Combined(group.ToList(), rule, category))
                {
                    yield return entry;
                }
            }
        }
    }

    /// <summary>
    /// Tells which features of one code combine with a feature: those of its data id, skill cost
    /// rates also only of one kind of cost and skill type or skill, and max SP of one kind of change.
    /// </summary>
    /// <param name="game">The game's constants.</param>
    /// <param name="feature">The feature.</param>
    /// <returns>The key its group shares.</returns>
    private static string GroupKey(GameNames game, Feature feature)
    {
        string extra = game.RuleOf(feature)?.Rule switch
        {
            Rule.Cost => $"{Packed.Get(feature.Value, "type")}|{Packed.Get(feature.Value, "id")}",
            Rule.Tp => $"{Packed.Get(feature.Value, "per")}",
            _ => string.Empty,
        };
        return $"{feature.IdKey}|{extra}";
    }

    /// <summary>
    /// Tells the category of an effect: a skill cost's by what it costs, else by its code and data id.
    /// </summary>
    /// <param name="game">The game's constants.</param>
    /// <param name="feature">The effect's first feature.</param>
    /// <param name="rule">Its rule, null for none.</param>
    /// <returns>The category.</returns>
    private static string CategoryOf(GameNames game, Feature feature, Rule? rule)
    {
        if (rule == Rule.Cost)
        {
            RubyValue type = Packed.Get(feature.Value, "type");
            return Packed.TryText(type, out string? kind) && CostCategories.TryGetValue(kind.ToUpperInvariant(), out string? category) ? category : Other;
        }

        return game.CategoryOf(feature) ?? Other;
    }

    /// <summary>
    /// Combines a group of features of one kind by its rule; a kind without a rule, or one whose
    /// values cannot be combined here, applies one by one.
    /// </summary>
    /// <param name="group">The features.</param>
    /// <param name="rule">The rule and whether its values are counts, null for none.</param>
    /// <param name="category">The category.</param>
    /// <returns>The entries, see <see cref="CombineTopic"/>.</returns>
    private static IEnumerable<RubyValue> Combined(List<Feature> group, (Rule Rule, bool Count)? rule, string category)
    {
        Feature first = group[0];
        RubyValue? value = null;
        RubyValue formula = RubyNil.Value;
        switch (rule?.Rule)
        {
            case null:
                break;
            case Rule.Once:
                return [Entry(category, first, null, RubyNil.Value)];
            case Rule.Union:
                value = Union(group);
                break;
            case Rule.Repeat:
                value = Repeat(group);
                break;
            case Rule.Cost:
                (value, formula) = Cost(group);
                break;
            case Rule.Tp:
                (value, formula) = Tp(group);
                break;
            default:
                (value, formula) = Numbers(group, rule.Value.Rule, rule.Value.Count);
                break;
        }

        return value is null ? group.Select(each => Entry(category, each, null, RubyNil.Value)) : [Entry(category, first, value, formula)];
    }

    /// <summary>
    /// Makes an entry: the category, the feature's place, whether a combined value replaces its own,
    /// the value and the formula.
    /// </summary>
    /// <param name="category">The category.</param>
    /// <param name="feature">The feature named.</param>
    /// <param name="value">The combined value, null to name the feature as it is.</param>
    /// <param name="formula">How its sources combined, nil for one.</param>
    /// <returns>The entry.</returns>
    private static RubyValue Entry(string category, Feature feature, RubyValue? value, RubyValue formula) =>
        new RubyArray { category, feature.Place, value is not null, value ?? RubyNil.Value, formula };

    /// <summary>
    /// Joins lists of states, each state once.
    /// </summary>
    /// <param name="group">The features.</param>
    /// <returns>The joined list, null when a value is no list.</returns>
    private static RubyValue? Union(List<Feature> group)
    {
        var joined = new List<RubyValue>();
        foreach (Feature feature in group)
        {
            if (!Packed.TryList(feature.Value, out RubyArray? items))
            {
                return null;
            }

            joined.AddRange(items.Where(item => !joined.Contains(item)));
        }

        return Packed.List(joined);
    }

    /// <summary>
    /// Adds up extra strikes per skill type or skill: each source's count less the strike every
    /// skill has.
    /// </summary>
    /// <param name="group">The features.</param>
    /// <returns>The strikes per key, null when a value is no table of counts.</returns>
    private static RubyValue? Repeat(List<Feature> group)
    {
        var strikes = new List<(RubyValue Key, long Times)>();
        foreach (Feature feature in group)
        {
            if (!Packed.TryPairs(feature.Value, out var pairs))
            {
                return null;
            }

            foreach ((RubyValue key, RubyValue times) in pairs)
            {
                if (times is not RubyInteger)
                {
                    return null;
                }

                int place = strikes.FindIndex(each => each.Key.Equals(key));
                long before = place < 0 ? 1 : strikes[place].Times;
                (RubyValue, long) after = (key, before + times.AsLong() - 1);
                if (place < 0)
                {
                    strikes.Add(after);
                }
                else
                {
                    strikes[place] = after;
                }
            }
        }

        return Packed.Table(strikes.Select(each => (each.Key, (RubyValue)each.Times)));
    }

    /// <summary>
    /// Multiplies skill cost rates of one kind of cost and skill type or skill, never below
    /// <see cref="LeastCost"/>.
    /// </summary>
    /// <param name="group">The features.</param>
    /// <returns>The first value with the combined rate and the formula; a null value when a rate is
    /// no number.</returns>
    private static (RubyValue? Value, RubyValue Formula) Cost(List<Feature> group)
    {
        var rates = new List<double>();
        foreach (Feature feature in group)
        {
            if (!Packed.TryNumber(Packed.Get(feature.Value, "rate"), out double rate, out _))
            {
                return (null, RubyNil.Value);
            }

            rates.Add(rate);
        }

        RubyValue value = Packed.With(group[0].Value, "rate", Packed.Number(Total(Rule.Cost, rates), false));
        return (value, rates.Count > 1 ? Formula(Rule.Cost, rates, false) : RubyNil.Value);
    }

    /// <summary>
    /// Adds up changes of max SP of one kind, each with its sign.
    /// </summary>
    /// <param name="group">The features.</param>
    /// <returns>The first value with the sum and the formula; a null value when an amount is no
    /// number.</returns>
    private static (RubyValue? Value, RubyValue Formula) Tp(List<Feature> group)
    {
        var amounts = new List<double>();
        bool integral = true;
        foreach (Feature feature in group)
        {
            if (!Packed.TryNumber(Packed.Get(feature.Value, "num"), out double number, out bool whole))
            {
                return (null, RubyNil.Value);
            }

            integral &= whole;
            amounts.Add(Packed.Get(feature.Value, "plus") is RubyBool { Flag: false } ? -number : number);
        }

        double sum = amounts.Sum();
        RubyValue value = Packed.With(Packed.With(group[0].Value, "plus", sum >= 0), "num", Packed.Number(Math.Abs(sum), integral));
        string formula = $"{Sources(amounts.Count, Rule.Tp)}\n{string.Join(" ", amounts.Select(Signed))} = {Signed(sum)}";
        return (value, amounts.Count > 1 ? formula : RubyNil.Value);
    }

    /// <summary>
    /// Combines plain numbers by a rule.
    /// </summary>
    /// <param name="group">The features.</param>
    /// <param name="rule">The rule.</param>
    /// <param name="count">Whether the values are counts rather than rates.</param>
    /// <returns>The combined value and the formula; a null value when a value is no number.</returns>
    private static (RubyValue? Value, RubyValue Formula) Numbers(List<Feature> group, Rule rule, bool count)
    {
        var values = new List<double>();
        bool integral = true;
        foreach (Feature feature in group)
        {
            if (!Packed.TryNumber(feature.Value, out double number, out bool whole))
            {
                return (null, RubyNil.Value);
            }

            integral &= whole;
            values.Add(number);
        }

        double total = Total(rule, values);
        bool keepsWhole = integral && rule is Rule.Sum or Rule.Max or Rule.Min;
        return (Packed.Number(total, keepsWhole), values.Count > 1 ? Formula(rule, values, count) : RubyNil.Value);
    }

    /// <summary>
    /// Combines numbers by a rule, as the game's Game_BattlerBase does.
    /// </summary>
    /// <param name="rule">The rule.</param>
    /// <param name="values">The numbers.</param>
    /// <returns>The combined number.</returns>
    private static double Total(Rule rule, List<double> values) => rule switch
    {
        Rule.Sum or Rule.Tp => values.Sum(),
        Rule.Product => values.Aggregate(1.0, (all, value) => all * value),
        Rule.Cost => Math.Max(values.Aggregate(1.0, (all, value) => all * value), LeastCost),
        Rule.Max => values.Max(),
        Rule.Min => values.Min(),
        Rule.Chance => 1.0 - values.Aggregate(1.0, (all, value) => all * (1.0 - value)),
        Rule.Exp => ExpRate(values),
        _ => values[0],
    };

    /// <summary>
    /// Combines experience rates as the game does: the best bonus less the worst cut, nothing once
    /// a source takes all.
    /// </summary>
    /// <param name="values">The rates.</param>
    /// <returns>The combined rate.</returns>
    private static double ExpRate(List<double> values)
    {
        double lowest = Math.Min(1.0, values.Min());
        return lowest <= 0.0 ? 0.0 : Math.Max(values.Max(), 1.0) - (1.0 - lowest);
    }

    /// <summary>
    /// Writes how several sources combined: how many there were and the rule, then the sum that
    /// shows it.
    /// </summary>
    /// <param name="rule">The rule.</param>
    /// <param name="values">The values.</param>
    /// <param name="count">Whether the values are counts rather than rates.</param>
    /// <returns>Such as "From 2 sources, added up:\n10% + 20% = 30%".</returns>
    private static string Formula(Rule rule, List<double> values, bool count)
    {
        var parts = values.Select(value => AmountText(value, count)).ToList();
        string result = AmountText(Total(rule, values), count);
        string sum = rule switch
        {
            Rule.Sum => $"{string.Join(" + ", parts)} = {result}",
            Rule.Product or Rule.Cost => $"{string.Join(" × ", parts)} = {result}",
            Rule.Max => $"highest of {string.Join(", ", parts)} = {result}",
            Rule.Min => $"lowest of {string.Join(", ", parts)} = {result}",
            Rule.Chance => $"1 − {string.Concat(parts.Select(part => $"(1 − {part})"))} = {result}",
            _ => $"best bonus and worst cut of {string.Join(", ", parts)} = {result}",
        };
        return $"{Sources(values.Count, rule)}\n{sum}";
    }

    /// <summary>
    /// Writes a formula's first line.
    /// </summary>
    /// <param name="count">How many sources there were.</param>
    /// <param name="rule">The rule.</param>
    /// <returns>Such as "From 2 sources, added up:".</returns>
    private static string Sources(int count, Rule rule) => $"From {count} sources, {Words[rule]}:";

    /// <summary>
    /// Writes a value as a formula shows it: a rate in whole percent, a count as it is.
    /// </summary>
    /// <param name="value">The value, 1.0 being 100% for a rate.</param>
    /// <param name="count">Whether it is a count.</param>
    /// <returns>Such as "150%" or "2".</returns>
    private static string AmountText(double value, bool count) =>
        count ? value.ToString("0.##", CultureInfo.InvariantCulture) : $"{Math.Round(value * 100, MidpointRounding.AwayFromZero).ToString(CultureInfo.InvariantCulture)}%";

    /// <summary>
    /// Writes a rate in percent with up to two decimals.
    /// </summary>
    /// <param name="rate">The rate, 1.0 being 100%.</param>
    /// <returns>Such as "514.8%".</returns>
    private static string RateText(double rate) =>
        $"{Math.Round(rate * 100, 2, MidpointRounding.AwayFromZero).ToString("0.##", CultureInfo.InvariantCulture)}%";

    /// <summary>
    /// Writes a change of max SP with its sign.
    /// </summary>
    /// <param name="amount">The change.</param>
    /// <returns>Such as "+10" or "−5".</returns>
    private static string Signed(double amount)
    {
        string number = Math.Abs(amount).ToString("0.##", CultureInfo.InvariantCulture);
        return amount < 0 ? $"−{number}" : $"+{number}";
    }

    /// <summary>
    /// Combines the boosters per element, skill type, weapon type or skill, the way the game adds
    /// them up for damage.
    /// </summary>
    /// <param name="game">The game's constants.</param>
    /// <param name="features">The booster features.</param>
    /// <returns>The entries, see <see cref="CombineTopic"/>.</returns>
    private static IEnumerable<RubyValue> Boosts(GameNames game, IEnumerable<Feature> features)
    {
        foreach (var group in features.GroupBy(each => each.IdKey))
        {
            List<Feature> list = group.ToList();
            string? name = list[0].DataId is int id ? game.BoosterName(id) : null;
            Rule? rule = name is not null && Boosters.TryGetValue(name, out Rule found) ? found : null;
            string category = name is not null && BoostCategories.TryGetValue(name, out string? named) ? named : Other;
            IEnumerable<RubyValue> entries = rule switch
            {
                null => Combined(list, null, category),
                Rule.Once => Combined(list, (Rule.Once, false), category),
                _ when KeyedBoosters.Contains(name!) => Keyed(list, rule.Value, category) ?? Combined(list, null, category),
                _ => Combined(list, (rule.Value, false), category),
            };
            foreach (RubyValue entry in entries)
            {
                yield return entry;
            }
        }
    }

    /// <summary>
    /// Adds up keyed boosters, each element, skill type, weapon type or skill on its own.
    /// </summary>
    /// <param name="group">The features.</param>
    /// <param name="rule">The rule.</param>
    /// <param name="category">The category.</param>
    /// <returns>An entry per key, null when a value is no table of numbers.</returns>
    private static List<RubyValue>? Keyed(List<Feature> group, Rule rule, string category)
    {
        var parts = new List<(RubyValue Key, List<double> Values, bool Whole)>();
        foreach (Feature feature in group)
        {
            if (!Packed.TryPairs(feature.Value, out var pairs))
            {
                return null;
            }

            foreach ((RubyValue key, RubyValue value) in pairs)
            {
                if (!Packed.TryNumber(value, out double number, out bool whole))
                {
                    return null;
                }

                int place = parts.FindIndex(each => each.Key.Equals(key));
                if (place < 0)
                {
                    parts.Add((key, [number], whole));
                }
                else
                {
                    parts[place].Values.Add(number);
                    parts[place] = parts[place] with { Whole = parts[place].Whole && whole };
                }
            }
        }

        return parts.Select(part =>
        {
            RubyValue total = Packed.Number(Total(rule, part.Values), part.Whole && rule is Rule.Sum or Rule.Max or Rule.Min);
            RubyValue formula = part.Values.Count > 1 ? Formula(rule, part.Values, false) : RubyNil.Value;
            return Entry(category, group[0], Packed.Table([(part.Key, total)]), formula);
        }).ToList();
    }

    /// <summary>
    /// Writes what a character's skills cost against their base cost, by the rates the game prices
    /// skills with: every skill's, times each of a skill's types, times the skill's own. Lists each
    /// skill type and skill whose rate differs from every skill's, then every other skill's unless
    /// it is 100%.
    /// </summary>
    /// <param name="costs">Per kind of cost: its category, every skill's rate, each skill type's
    /// name and rate, and each skill with a rate of its own: its name, its types and its rate.</param>
    /// <returns>The lines, each [category, text, formula, 1].</returns>
    private static IEnumerable<RubyArray> Costs(RubyArray costs)
    {
        foreach (RubyValue each in costs)
        {
            RubyArray kind = each.AsArray();
            string category = kind[0].AsText();
            double every = Packed.NumberOf(kind[1]);
            var lines = new List<RubyArray>();
            foreach (RubyValue type in kind[2].AsArray())
            {
                RubyArray pair = type.AsArray();
                double rate = Packed.NumberOf(pair[1]);
                if (rate != 1.0)
                {
                    lines.Add(CostLine(category, pair[0].AsText(), [("Every skill", every), (pair[0].AsText(), rate)]));
                }
            }

            foreach (RubyValue skill in kind[3].AsArray())
            {
                RubyArray own = skill.AsArray();
                double rate = Packed.NumberOf(own[2]);
                if (rate != 1.0)
                {
                    var types = own[1].AsArray().Select(type => type.AsArray()).Select(type => (type[0].AsText(), Packed.NumberOf(type[1])));
                    lines.Add(CostLine(category, own[0].AsText(), [("Every skill", every), .. types, (own[0].AsText(), rate)]));
                }
            }

            if (every != 1.0)
            {
                lines.Insert(0, CostLine(category, lines.Count == 0 ? null : "Other Skills", [("Every skill", every)]));
            }

            foreach (RubyArray line in lines)
            {
                yield return line;
            }
        }
    }

    /// <summary>
    /// Writes a line of a skill cost: what it is for and the rates multiplied, with how they combine
    /// when more than one differs from 100%.
    /// </summary>
    /// <param name="category">The cost's category, HP, MP or SP.</param>
    /// <param name="subject">The skill type or skill, null for every skill.</param>
    /// <param name="factors">The rates the game multiplies, each with what it is for.</param>
    /// <returns>The line, such as ["SP", "Dagger SP Cost 514.8%", "Every skill 90% × Dagger 572% =
    /// 514.8%", 1].</returns>
    private static RubyArray CostLine(string category, string? subject, List<(string Label, double Rate)> factors)
    {
        double total = factors.Aggregate(1.0, (all, factor) => all * factor.Rate);
        var shown = factors.Where(factor => factor.Rate != 1.0).Select(factor => $"{factor.Label} {RateText(factor.Rate)}").ToList();
        RubyValue formula = shown.Count > 1 ? $"{string.Join(" × ", shown)} = {RateText(total)}" : RubyNil.Value;
        return new RubyArray { category, $"{(subject is null ? string.Empty : subject + " ")}{category} Cost {RateText(total)}", formula, 1 };
    }

    /// <summary>
    /// Writes a character's skill chains, which the game has no names for: after a skill of a
    /// chain's first skill type the character acts again with one of the next type, and so on.
    /// Chains of one first type merge as the game merges them, first types with the same chains
    /// share a line, and the damage and cost of chained skills follow.
    /// </summary>
    /// <param name="game">The game's constants.</param>
    /// <param name="features">The character's features.</param>
    /// <param name="skillTypes">The skill types' names by id.</param>
    /// <returns>The lines, each [category, text, formula, 1].</returns>
    private static IEnumerable<RubyArray> SkillChains(GameNames game, List<Feature> features, RubyArray skillTypes)
    {
        string TypeName(long id) => id >= 0 && id < skillTypes.Count && !skillTypes[(int)id].IsNil ? skillTypes[(int)id].AsText() : id.ToString(CultureInfo.InvariantCulture);

        var trees = new List<(long First, ChainNode Tree)>();
        int? chain = game.Code("FEATURE_SKILL_CHAIN");
        foreach (Feature feature in features.Where(each => each.Code == chain && each.DataId is not null))
        {
            long first = feature.DataId!.Value;
            int place = trees.FindIndex(each => each.First == first);
            ChainNode node = place < 0 ? new ChainNode() : trees[place].Tree;
            if (place < 0)
            {
                trees.Add((first, node));
            }

            IEnumerable<RubyValue> steps = Packed.TryList(feature.Value, out RubyArray? items) ? items : [feature.Value];
            foreach (RubyValue step in steps)
            {
                if (Packed.TryNumber(step, out double id, out _))
                {
                    node = node.Next((long)id);
                }
            }
        }

        foreach (var shared in trees.GroupBy(each => each.Tree.Shape()))
        {
            string first = string.Join(", ", shared.Select(each => TypeName(each.First)));
            foreach (List<long> path in shared.First().Tree.Paths())
            {
                yield return new RubyArray { Chains, string.Join(" → ", path.Select(TypeName).Prepend(first)), RubyNil.Value, 1 };
            }
        }

        foreach ((string code, Rule rule, string label) in new[]
                 {
                     ("FEATURE_SKILL_CHAIN_BOOST", Rule.Sum, "Chained Skills Damage +{0}"),
                     ("FEATURE_SKILL_CHAIN_COST_RATE", Rule.Min, "Chained Skills Cost {0}"),
                 })
        {
            int? found = game.Code(code);
            var values = new List<double>();
            foreach (Feature feature in features.Where(each => each.Code == found))
            {
                if (Packed.TryNumber(feature.Value, out double value, out _))
                {
                    values.Add(value);
                }
            }

            if (values.Count > 0)
            {
                RubyValue formula = values.Count > 1 ? Formula(rule, values, false) : RubyNil.Value;
                yield return new RubyArray { ChainEffects, string.Format(CultureInfo.InvariantCulture, label, AmountText(Total(rule, values), false)), formula, 1 };
            }
        }
    }

    /// <summary>
    /// One feature of the request: its place, code, data id and packed value.
    /// </summary>
    /// <remarks>
    /// The game also gives features a data id of nil, a Float, a Symbol or an Array, such as the
    /// HP rate of a boost at full HP or the terrain of a terrain boost.
    /// </remarks>
    /// <param name="Place">Its place in the request.</param>
    /// <param name="Code">Its code.</param>
    /// <param name="DataId">Its data id, null for one that is no Integer.</param>
    /// <param name="IdKey">Its data id as text, which tells features of one data id apart from the
    /// rest whatever it is.</param>
    /// <param name="Value">Its packed value.</param>
    private sealed record Feature(int Place, int Code, int? DataId, string IdKey, RubyValue Value)
    {
        /// <summary>
        /// Reads a feature of the request.
        /// </summary>
        /// <param name="place">Its place.</param>
        /// <param name="entry">[code, packed data id, packed value].</param>
        /// <returns>The feature.</returns>
        public static Feature Of(int place, RubyArray entry) =>
            new(place, entry[0].AsInt(), entry[1] is RubyInteger ? entry[1].AsInt() : null, $"{entry[1]}", entry[2]);
    }

    /// <summary>
    /// A step of skill chains that may follow, in the order the features name them.
    /// </summary>
    private sealed class ChainNode
    {
        /// <summary>
        /// The skill types that may follow, each with its own steps.
        /// </summary>
        private readonly List<(long Id, ChainNode Node)> _next = [];

        /// <summary>
        /// Finds the step of a skill type that may follow, adding it the first time.
        /// </summary>
        /// <param name="id">The skill type.</param>
        /// <returns>Its step.</returns>
        public ChainNode Next(long id)
        {
            int place = _next.FindIndex(each => each.Id == id);
            if (place >= 0)
            {
                return _next[place].Node;
            }

            var node = new ChainNode();
            _next.Add((id, node));
            return node;
        }

        /// <summary>
        /// Lists every way from this step to an end.
        /// </summary>
        /// <returns>The skill types of each way.</returns>
        public IEnumerable<List<long>> Paths()
        {
            foreach ((long id, ChainNode node) in _next)
            {
                if (node._next.Count == 0)
                {
                    yield return [id];
                    continue;
                }

                foreach (List<long> rest in node.Paths())
                {
                    yield return [id, .. rest];
                }
            }
        }

        /// <summary>
        /// Writes the steps without their order, so two first types with the same chains share them.
        /// </summary>
        /// <returns>The shape.</returns>
        public string Shape()
        {
            var text = new StringBuilder("(");
            foreach ((long id, ChainNode node) in _next.OrderBy(each => each.Id))
            {
                text.Append(id.ToString(CultureInfo.InvariantCulture)).Append(node.Shape());
            }

            return text.Append(')').ToString();
        }
    }

    /// <summary>
    /// The game's constants the request names: feature codes such as FEATURE_ATK_TIMES and data ids
    /// such as Battler.TP_COST_RATE, with the rules and categories read through them.
    /// </summary>
    private sealed class GameNames
    {
        /// <summary>
        /// The constants by name.
        /// </summary>
        private readonly Dictionary<string, int> _constants = new(StringComparer.Ordinal);

        /// <summary>
        /// The rules by code and data id, null for every data id of the code.
        /// </summary>
        private readonly Dictionary<(int Code, int? Id), (Rule Rule, bool Count)> _rules = [];

        /// <summary>
        /// The categories by code and data id, null for every data id of the code.
        /// </summary>
        private readonly Dictionary<(int Code, int? Id), string> _categories = [];

        /// <summary>
        /// The boosters' names by data id.
        /// </summary>
        private readonly Dictionary<int, string> _boosters = [];

        /// <summary>
        /// Reads the constants and looks up the rules, categories and boosters; a name the game lacks
        /// leaves its entry out.
        /// </summary>
        /// <param name="constants">The constants by name.</param>
        public GameNames(RubyHash constants)
        {
            foreach (KeyValuePair<RubyValue, RubyValue> pair in constants)
            {
                _constants[pair.Key.AsText()] = pair.Value.AsInt();
            }

            foreach ((string code, string? id, Rule rule, bool count) in Rules)
            {
                if (Key(code, id) is { } key)
                {
                    _rules.TryAdd(key, (rule, count));
                }
            }

            foreach ((string category, string code, string? id) in Categories)
            {
                if (Key(code, id) is { } key)
                {
                    _categories.TryAdd(key, category);
                }
            }

            foreach (string name in Boosters.Keys)
            {
                if (Id("Booster." + name) is int id)
                {
                    _boosters.TryAdd(id, name);
                }
            }
        }

        /// <summary>
        /// Finds a feature code.
        /// </summary>
        /// <param name="name">Its name, such as FEATURE_ATK_TIMES.</param>
        /// <returns>The code, null where the game has none.</returns>
        public int? Code(string name) => _constants.TryGetValue(name, out int value) ? value : null;

        /// <summary>
        /// Finds a data id.
        /// </summary>
        /// <param name="name">Its name with its module, such as Battler.TP_COST_RATE.</param>
        /// <returns>The id, null where the game has none.</returns>
        public int? Id(string name) => _constants.TryGetValue(name, out int value) ? value : null;

        /// <summary>
        /// Tells the rule of a feature: of its code and data id, else of its code.
        /// </summary>
        /// <param name="feature">The feature.</param>
        /// <returns>The rule and whether its values are counts, null where the game applies it one
        /// by one.</returns>
        public (Rule Rule, bool Count)? RuleOf(Feature feature) =>
            _rules.TryGetValue((feature.Code, feature.DataId), out var rule) || _rules.TryGetValue((feature.Code, null), out rule) ? rule : null;

        /// <summary>
        /// Tells the category of a feature: of its code and data id, else of its code.
        /// </summary>
        /// <param name="feature">The feature.</param>
        /// <returns>The category, null for none.</returns>
        public string? CategoryOf(Feature feature) =>
            _categories.TryGetValue((feature.Code, feature.DataId), out string? category) || _categories.TryGetValue((feature.Code, null), out category) ? category : null;

        /// <summary>
        /// Tells a booster's name.
        /// </summary>
        /// <param name="id">Its data id.</param>
        /// <returns>The name, such as ELEMENT; null for one the rules do not name.</returns>
        public string? BoosterName(int id) => _boosters.TryGetValue(id, out string? name) ? name : null;

        /// <summary>
        /// Looks up the key of a rule or category.
        /// </summary>
        /// <param name="code">The code's name.</param>
        /// <param name="id">The data id's name, null for every data id.</param>
        /// <returns>The key, null where the game lacks a name.</returns>
        private (int Code, int? Id)? Key(string code, string? id)
        {
            if (Code(code) is not int found)
            {
                return null;
            }

            if (id is null)
            {
                return (found, null);
            }

            return Id(id) is int data ? (found, data) : null;
        }
    }

    /// <summary>
    /// Reads and makes packed values, see the remarks of <see cref="AppliedEffectsTopics"/>.
    /// </summary>
    private static class Packed
    {
        /// <summary>
        /// Tells the tag and the content of a packed value.
        /// </summary>
        /// <param name="value">The value.</param>
        /// <param name="tag">Its tag, such as "f".</param>
        /// <param name="content">What it packs.</param>
        /// <returns>Whether it is a packed value.</returns>
        public static bool TryTag(RubyValue value, out string tag, out RubyValue content)
        {
            if (value is RubyArray { Count: 2 } pair && pair[0] is RubyString name)
            {
                (tag, content) = (name.Text, pair[1]);
                return true;
            }

            (tag, content) = (string.Empty, RubyNil.Value);
            return false;
        }

        /// <summary>
        /// Reads a number: an Integer, or a packed Float.
        /// </summary>
        /// <param name="value">The value.</param>
        /// <param name="number">The number.</param>
        /// <param name="whole">Whether it is an Integer.</param>
        /// <returns>Whether it is a number.</returns>
        public static bool TryNumber(RubyValue value, out double number, out bool whole)
        {
            whole = value is RubyInteger;
            if (value is RubyInteger integer)
            {
                number = (double)integer.Value;
                return true;
            }

            number = 0;
            return TryTag(value, out string tag, out RubyValue text) && tag == "f"
                && double.TryParse(text.AsText(), NumberStyles.Float, CultureInfo.InvariantCulture, out number);
        }

        /// <summary>
        /// Reads a number, 1.0 for one that is none.
        /// </summary>
        /// <param name="value">The value.</param>
        /// <returns>The number.</returns>
        public static double NumberOf(RubyValue value) => TryNumber(value, out double number, out _) ? number : 1.0;

        /// <summary>
        /// Makes a number: an Integer, or a packed Float.
        /// </summary>
        /// <param name="number">The number.</param>
        /// <param name="whole">Whether to keep it an Integer.</param>
        /// <returns>The value.</returns>
        public static RubyValue Number(double number, bool whole) =>
            whole && number == Math.Floor(number) ? (long)number : new RubyArray { "f", number.ToString("R", CultureInfo.InvariantCulture) };

        /// <summary>
        /// Reads a packed Symbol or String.
        /// </summary>
        /// <param name="value">The value.</param>
        /// <param name="text">Its name or text.</param>
        /// <returns>Whether it is one.</returns>
        public static bool TryText(RubyValue value, [System.Diagnostics.CodeAnalysis.NotNullWhen(true)] out string? text)
        {
            text = TryTag(value, out string tag, out RubyValue content) && tag is "y" or "t" ? content.AsText() : null;
            return text is not null;
        }

        /// <summary>
        /// Reads a packed Array.
        /// </summary>
        /// <param name="value">The value.</param>
        /// <param name="items">Its items, packed.</param>
        /// <returns>Whether it is one.</returns>
        public static bool TryList(RubyValue value, [System.Diagnostics.CodeAnalysis.NotNullWhen(true)] out RubyArray? items)
        {
            items = TryTag(value, out string tag, out RubyValue content) && tag == "a" ? content.AsArray() : null;
            return items is not null;
        }

        /// <summary>
        /// Reads a packed Hash.
        /// </summary>
        /// <param name="value">The value.</param>
        /// <param name="pairs">Its keys and values, packed.</param>
        /// <returns>Whether it is one.</returns>
        public static bool TryPairs(RubyValue value, out List<(RubyValue Key, RubyValue Value)> pairs)
        {
            pairs = [];
            if (!TryTag(value, out string tag, out RubyValue content) || tag != "h")
            {
                return false;
            }

            pairs.AddRange(content.AsArray().Select(each => each.AsArray()).Select(pair => (pair[0], pair[1])));
            return true;
        }

        /// <summary>
        /// Reads the value of a Symbol key of a packed Hash.
        /// </summary>
        /// <param name="value">The Hash.</param>
        /// <param name="key">The Symbol's name.</param>
        /// <returns>The value, nil for none.</returns>
        public static RubyValue Get(RubyValue value, string key) =>
            TryPairs(value, out var pairs) ? pairs.Where(pair => pair.Key.Equals(Symbol(key))).Select(pair => pair.Value).FirstOrDefault() ?? RubyNil.Value : RubyNil.Value;

        /// <summary>
        /// Makes a copy of a packed Hash with a Symbol key set.
        /// </summary>
        /// <param name="value">The Hash.</param>
        /// <param name="key">The Symbol's name.</param>
        /// <param name="set">Its new value.</param>
        /// <returns>The copy.</returns>
        public static RubyValue With(RubyValue value, string key, RubyValue set)
        {
            TryPairs(value, out var pairs);
            RubyValue symbol = Symbol(key);
            int place = pairs.FindIndex(pair => pair.Key.Equals(symbol));
            if (place < 0)
            {
                pairs.Add((symbol, set));
            }
            else
            {
                pairs[place] = (symbol, set);
            }

            return Table(pairs);
        }

        /// <summary>
        /// Makes a packed Symbol.
        /// </summary>
        /// <param name="name">Its name.</param>
        /// <returns>The value.</returns>
        public static RubyValue Symbol(string name) => new RubyArray { "y", name };

        /// <summary>
        /// Makes a packed Array.
        /// </summary>
        /// <param name="items">Its items, packed.</param>
        /// <returns>The value.</returns>
        public static RubyValue List(IEnumerable<RubyValue> items) => new RubyArray { "a", new RubyArray(items) };

        /// <summary>
        /// Makes a packed Hash.
        /// </summary>
        /// <param name="pairs">Its keys and values, packed.</param>
        /// <returns>The value.</returns>
        public static RubyValue Table(IEnumerable<(RubyValue Key, RubyValue Value)> pairs) =>
            new RubyArray { "h", new RubyArray(pairs.Select(pair => (RubyValue)new RubyArray { pair.Key, pair.Value })) };
    }
}
