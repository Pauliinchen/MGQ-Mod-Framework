//----------------------------------------------------------------
//  QuickslotTopics.cs
//
//  Changelog:
//      Paulinchen  2026-12-21: Moved into the Mod Framework's UI Additions
//                            - Told why the Bar holds back its slots and buttons, so its buttons dim for the same reasons
//      Paulinchen  2026-11-15: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Linq;
using MGQParadox.ModFramework.Additions;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;

namespace MGQParadox.ModFramework.Topics;

/// <summary>
/// The bridge topics of the Bar's quickslots, see <see cref="Quickslots"/>, which additions_quickslots.rbx
/// asks. Every topic that changes the slots answers them as the save keeps them: ten values, each
/// nil or [kind, id, caster].
/// </summary>
internal static class QuickslotTopics
{
    /// <summary>
    /// Takes the slots of a save: <c>field</c> (the save's value, nil without one) and <c>known</c>
    /// (whether the game's data holds each entry's item or skill) in; the slots out.
    /// </summary>
    public const string Read = "quickslots.read";

    /// <summary>
    /// Places an item or a skill: <c>slot</c>, <c>entry</c> ([kind, id, caster]), <c>name</c> and
    /// <c>caster</c> (the caster's name) in; the slots out.
    /// </summary>
    public const string Place = "quickslots.place";

    /// <summary>
    /// Empties a slot: its number in; the slots out.
    /// </summary>
    public const string Clear = "quickslots.clear";

    /// <summary>
    /// Works out a press: <c>slot</c>, <c>key</c> (whether its keybind pressed it), <c>gates</c>,
    /// <c>facts</c> (nil for an empty slot) and <c>target</c> ([actor id, name, works] once one is
    /// picked) in; <c>act</c>, <c>reason</c> and <c>toast</c> out.
    /// </summary>
    public const string Plan = "quickslots.plan";

    /// <summary>
    /// Tells how every slot looks: <c>gates</c>, <c>facts</c> and <c>keys</c> (the key of each
    /// slot's keybind) in; [dim reason, count, [[line, dim], ...]] per slot out.
    /// </summary>
    public const string Look = "quickslots.look";

    /// <summary>
    /// Tells why the Bar holds back its slots and buttons now: <c>gates</c> in; the reason or nil
    /// out, see <see cref="Quickslots.GateReason"/>.
    /// </summary>
    public const string Gate = "quickslots.gate";

    /// <summary>
    /// Tells why each item or skill the slot list offers is greyed: [[kind, facts], ...] in; the
    /// reason or nil for each out.
    /// </summary>
    public const string Greyed = "quickslots.greyed";

    /// <summary>
    /// What starts the slots' lines in the log.
    /// </summary>
    private const string LogTag = "quickslots: ";

    /// <summary>
    /// The scripts' names of what a press does.
    /// </summary>
    private static readonly Dictionary<QuickslotAct, string> Acts = new()
    {
        [QuickslotAct.Refuse] = "refuse",
        [QuickslotAct.SlotList] = "slot_list",
        [QuickslotAct.TargetList] = "target_list",
        [QuickslotAct.OnTarget] = "target",
        [QuickslotAct.OnAll] = "all",
        [QuickslotAct.OnUser] = "user",
        [QuickslotAct.NoTarget] = "none",
        [QuickslotAct.Warp] = "warp",
    };

    /// <summary>
    /// Registers the topics on a context, over slots of the context's own.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    public static void Register(BridgeContext context)
    {
        ArgumentNullException.ThrowIfNull(context);
        var slots = new Quickslots(line => context.Log.Write(LogTag + line));
        context.Register(Read, (_, request) =>
        {
            RubyHash fields = request.AsHash();
            slots.Read(FieldOf(fields["field"]), fields["known"] is RubyArray known ? [.. known.Select(each => each is RubyBool { Flag: true })] : []);
            return SlotsOf(slots);
        });
        context.Register(Place, (_, request) =>
        {
            RubyHash fields = request.AsHash();
            QuickslotEntry entry = EntryOf(fields["entry"]) ?? throw new BridgeRequestException("The entry does not read.");
            slots.Place(SlotOf(fields["slot"]), entry, fields["name"].AsText(), fields["caster"].IsNil ? string.Empty : fields["caster"].AsText());
            return SlotsOf(slots);
        });
        context.Register(Clear, (_, request) =>
        {
            slots.Clear(SlotOf(request));
            return SlotsOf(slots);
        });
        context.Register(Plan, (_, request) =>
        {
            RubyHash fields = request.AsHash();
            QuickslotPlan plan = slots.Plan(SlotOf(fields["slot"]), fields["key"] is RubyBool { Flag: true }, GatesOf(fields["gates"]), FactsOf(fields["facts"]), TargetOf(fields["target"]));
            return new RubyHash { { "act", Acts[plan.Act] }, { "reason", plan.Reason }, { "toast", plan.Toast } };
        });
        context.Register(Gate, (_, request) => Quickslots.GateReason(GatesOf(request)));
        context.Register(Greyed, (_, request) => GreyedOf(request.AsArray()));
        context.Register(Look, (_, request) =>
        {
            RubyHash fields = request.AsHash();
            QuickslotGates gates = GatesOf(fields["gates"]);
            RubyArray facts = fields["facts"].AsArray();
            RubyArray keys = fields["keys"].AsArray();
            return new RubyArray(Enumerable.Range(1, Quickslots.Count).Select(slot =>
            {
                QuickslotLook look = slots.Look(slot, slot <= keys.Count ? keys[slot - 1].AsText() : string.Empty, gates, slot <= facts.Count ? FactsOf(facts[slot - 1]) : null);
                return (RubyValue)new RubyArray(
                [
                    look.Dim,
                    look.Count,
                    new RubyArray(look.Tooltip.Select(line => (RubyValue)new RubyArray([line.Text, line.Dim]))),
                ]);
            }));
        });
    }

    /// <summary>
    /// Answers <see cref="Greyed"/>.
    /// </summary>
    /// <param name="rows">[[kind, facts], ...].</param>
    /// <returns>The reason or nil for each.</returns>
    private static RubyArray GreyedOf(RubyArray rows) =>
        new(rows.Select(row => (RubyValue)Quickslots.Greyed(row.AsArray()[0].AsText() == Quickslots.SkillKind,
            FactsOf(row.AsArray()[1]) ?? throw new BridgeRequestException("A row has no facts."))));

    /// <summary>
    /// Writes the slots as the save keeps them.
    /// </summary>
    /// <param name="slots">The slots.</param>
    /// <returns>Ten values, each nil or [kind, id, caster].</returns>
    private static RubyArray SlotsOf(Quickslots slots) =>
        new(slots.Slots.Select(entry => entry is null ? RubyNil.Value : (RubyValue)new RubyArray([entry.Kind, entry.Id, entry.Caster])));

    /// <summary>
    /// Reads the save's value: each entry that does not read stays in its place as <see langword="null"/>.
    /// </summary>
    /// <param name="value">The value, nil for a save without it.</param>
    /// <returns>The entries, <see langword="null"/> for a save without them; none for a value that is no list.</returns>
    private static List<QuickslotEntry?>? FieldOf(RubyValue value) => value switch
    {
        RubyNil => null,
        RubyArray entries => [.. entries.Take(Quickslots.Count).Select(EntryOf)],
        _ => [],
    };

    /// <summary>
    /// Reads an entry: [kind, id, caster], the caster above 0 for a skill alone.
    /// </summary>
    /// <param name="value">The value.</param>
    /// <returns>The entry, <see langword="null"/> for one that does not read.</returns>
    private static QuickslotEntry? EntryOf(RubyValue value)
    {
        if (value is not RubyArray { Count: 3 } parts || parts[0] is not RubyString || parts[1] is not RubyInteger || parts[2] is not RubyInteger)
        {
            return null;
        }

        string kind = parts[0].AsText();
        int id = parts[1].AsInt();
        int caster = parts[2].AsInt();
        bool reads = id > 0 && (kind == Quickslots.ItemKind ? caster == 0 : kind == Quickslots.SkillKind && caster > 0);
        return reads ? new QuickslotEntry(kind, id, caster) : null;
    }

    /// <summary>
    /// Reads a slot's number.
    /// </summary>
    /// <param name="value">The number.</param>
    /// <returns>The slot, from 1.</returns>
    /// <exception cref="BridgeRequestException">It is no slot.</exception>
    private static int SlotOf(RubyValue value) =>
        value is RubyInteger && value.AsLong() is >= 1 and <= Quickslots.Count ? value.AsInt() : throw new BridgeRequestException($"A quickslot is 1 to {Quickslots.Count}.");

    /// <summary>
    /// Reads what holds every slot back: <c>map_free</c>, <c>typing</c>, <c>busy</c> and <c>menu_locked</c>.
    /// </summary>
    /// <param name="value">The fields.</param>
    /// <returns>The gates.</returns>
    private static QuickslotGates GatesOf(RubyValue value)
    {
        RubyHash gates = value.AsHash();
        return new QuickslotGates(Flag(gates["map_free"]), Flag(gates["typing"]), Flag(gates["busy"]), Flag(gates["menu_locked"]));
    }

    /// <summary>
    /// Reads what the game says of a slot's item or skill: <c>name</c>, <c>count</c>, <c>caster</c>,
    /// <c>in_party</c>, <c>usable</c>, <c>cost_short</c>, <c>mp_cost</c>, <c>scope</c>, <c>warp</c>,
    /// <c>effective</c>, <c>grow</c> and <c>user</c>.
    /// </summary>
    /// <param name="value">The fields, nil for an empty slot.</param>
    /// <returns>The facts, <see langword="null"/> for an empty slot.</returns>
    private static QuickslotFacts? FactsOf(RubyValue value)
    {
        if (value is not RubyHash facts)
        {
            return null;
        }

        return new QuickslotFacts(facts["name"].AsText(), Number(facts["count"]), Text(facts["caster"]), Flag(facts["in_party"]), Flag(facts["usable"]),
            Flag(facts["cost_short"]), Number(facts["mp_cost"]), Number(facts["scope"]), Flag(facts["warp"]), Number(facts["effective"]),
            facts["grow"].IsNil ? null : facts["grow"].AsText(), Text(facts["user"]));
    }

    /// <summary>
    /// Reads the party character picked: [actor id, name, works].
    /// </summary>
    /// <param name="value">The value, nil before one is picked.</param>
    /// <returns>The character, <see langword="null"/> for none.</returns>
    private static QuickslotTarget? TargetOf(RubyValue value) =>
        value is RubyArray { Count: 3 } target ? new QuickslotTarget(target[0].AsInt(), target[1].AsText(), Flag(target[2])) : null;

    /// <summary>
    /// Reads a flag, false for nil.
    /// </summary>
    /// <param name="value">The value.</param>
    /// <returns>Whether it is true.</returns>
    private static bool Flag(RubyValue value) => value is RubyBool { Flag: true };

    /// <summary>
    /// Reads a whole number, 0 for nil.
    /// </summary>
    /// <param name="value">The value.</param>
    /// <returns>The number.</returns>
    private static int Number(RubyValue value) => value.IsNil ? 0 : value.AsInt();

    /// <summary>
    /// Reads a text, empty for nil.
    /// </summary>
    /// <param name="value">The value.</param>
    /// <returns>The text.</returns>
    private static string Text(RubyValue value) => value.IsNil ? string.Empty : value.AsText();
}
