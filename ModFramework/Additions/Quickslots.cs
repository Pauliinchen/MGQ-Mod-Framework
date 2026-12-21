//----------------------------------------------------------------
//  Quickslots.cs
//
//  Changelog:
//      Paulinchen  2026-12-21: Moved into the Mod Framework's UI Additions
//      Paulinchen  2026-11-15: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;

namespace MGQParadox.ModFramework.Additions;

/// <summary>
/// What a quickslot holds: an item, or a skill with its caster.
/// </summary>
/// <param name="Kind"><see cref="Quickslots.ItemKind"/> or <see cref="Quickslots.SkillKind"/>.</param>
/// <param name="Id">The item's or the skill's id in the game's data.</param>
/// <param name="Caster">The actor id of the skill's caster, 0 for an item.</param>
internal sealed record QuickslotEntry(string Kind, int Id, int Caster)
{
    /// <summary>
    /// Gets a value indicating whether the entry is a skill.
    /// </summary>
    public bool IsSkill => Kind == Quickslots.SkillKind;
}

/// <summary>
/// What holds every slot back now, as the scripts read it from the game.
/// </summary>
/// <param name="MapFree">Whether no event or message runs.</param>
/// <param name="Typing">Whether anything types, the chat box too.</param>
/// <param name="Busy">Whether a wheel or a dialog holds the game's buttons, other than a Bar window or the slots' own lists.</param>
/// <param name="MenuLocked">Whether the game locked its menu.</param>
internal sealed record QuickslotGates(bool MapFree, bool Typing, bool Busy, bool MenuLocked);

/// <summary>
/// What the game says of a filled slot's item or skill now.
/// </summary>
/// <param name="Name">Its name.</param>
/// <param name="Count">How many the party holds, for an item.</param>
/// <param name="Caster">The caster's name, for a skill.</param>
/// <param name="CasterInParty">Whether the caster is in the party, for a skill.</param>
/// <param name="Usable">Whether the game's menu shows it usable now, not greyed.</param>
/// <param name="CostShort">Whether the caster cannot pay the skill's cost.</param>
/// <param name="MpCost">The skill's MP cost, 0 for an item.</param>
/// <param name="Scope">The game's scope of the item or skill.</param>
/// <param name="Warp">Whether it opens the game's warp screen.</param>
/// <param name="Effective">How many party characters it would act on, by the game's own test.</param>
/// <param name="Grow">The stat it grows, such as "ATK", <see langword="null"/> for none.</param>
/// <param name="User">The name of who would use it: the caster, or for an item the character the menu picks.</param>
internal sealed record QuickslotFacts(string Name, int Count, string Caster, bool CasterInParty, bool Usable, bool CostShort, int MpCost, int Scope, bool Warp,
    int Effective, string? Grow, string User);

/// <summary>
/// A party character picked in the target list.
/// </summary>
/// <param name="Actor">Their actor id.</param>
/// <param name="Name">Their name.</param>
/// <param name="Works">Whether the item or skill would act on them, by the game's own test.</param>
internal sealed record QuickslotTarget(int Actor, string Name, bool Works);

/// <summary>
/// What a press of a slot does.
/// </summary>
internal enum QuickslotAct
{
    /// <summary>
    /// Nothing: it buzzes, and the reason may show as a toast.
    /// </summary>
    Refuse,

    /// <summary>
    /// The slot list opens, to fill the slot.
    /// </summary>
    SlotList,

    /// <summary>
    /// The target list opens, to pick the party character it acts on.
    /// </summary>
    TargetList,

    /// <summary>
    /// It acts on the party character picked.
    /// </summary>
    OnTarget,

    /// <summary>
    /// It acts on every party character.
    /// </summary>
    OnAll,

    /// <summary>
    /// It acts on its user: the caster, or for an item the character the menu picks.
    /// </summary>
    OnUser,

    /// <summary>
    /// It acts without a target, such as an item that calls an event.
    /// </summary>
    NoTarget,

    /// <summary>
    /// The game's warp screen opens.
    /// </summary>
    Warp,
}

/// <summary>
/// The answer to a press of a slot.
/// </summary>
/// <param name="Act">What it does.</param>
/// <param name="Reason">Why it is refused, <see langword="null"/> otherwise.</param>
/// <param name="Toast">Whether the reason shows as a toast besides the buzz.</param>
internal sealed record QuickslotPlan(QuickslotAct Act, string? Reason, bool Toast);

/// <summary>
/// How a slot looks now.
/// </summary>
/// <param name="Dim">Why it is dimmed, <see langword="null"/> while it is not.</param>
/// <param name="Count">The count it shows at its bottom right, <see langword="null"/> for none.</param>
/// <param name="Tooltip">Its tooltip's lines, each with whether it is drawn dim.</param>
internal sealed record QuickslotLook(string? Dim, string? Count, IReadOnlyList<(string Text, bool Dim)> Tooltip);

/// <summary>
/// The ten quickslots of the Bar: their entries as the save keeps them, placing and clearing, what
/// a press does from the facts the scripts read from the game, why a slot is dimmed, its tooltip,
/// and the log of all of it.
/// </summary>
internal sealed class Quickslots
{
    /// <summary>
    /// How many slots the Bar holds.
    /// </summary>
    public const int Count = 10;

    /// <summary>
    /// The kind of an item entry.
    /// </summary>
    public const string ItemKind = "item";

    /// <summary>
    /// The kind of a skill entry.
    /// </summary>
    public const string SkillKind = "skill";

    /// <summary>
    /// Why every slot is dimmed while an event or a message runs.
    /// </summary>
    public const string NotFree = "Not during an event or message.";

    /// <summary>
    /// Why every slot is dimmed while anything types.
    /// </summary>
    public const string Typing = "Not while you type.";

    /// <summary>
    /// Why every slot is dimmed while a wheel or a dialog holds the game's buttons.
    /// </summary>
    public const string Busy = "Not while a wheel or dialog is open.";

    /// <summary>
    /// Why every slot is dimmed while the game locked its menu.
    /// </summary>
    public const string MenuLocked = "The game's menu is locked here.";

    /// <summary>
    /// Why a press of an item or skill that would act on nobody is refused.
    /// </summary>
    public const string NoEffect = "It would have no effect.";

    /// <summary>
    /// Why an item the game's menu greys is refused.
    /// </summary>
    public const string ItemNotNow = "It cannot be used now.";

    /// <summary>
    /// The last line of a filled slot's tooltip.
    /// </summary>
    public const string ChangeHint = "Right click to change.";

    /// <summary>
    /// The second line of an empty slot's tooltip.
    /// </summary>
    public const string FillHint = "Empty: click to fill it.";

    /// <summary>
    /// The highest count a slot shows as it is; above it shows <see cref="ManyText"/>.
    /// </summary>
    public const int MostShown = 999;

    /// <summary>
    /// The count a slot shows above <see cref="MostShown"/>.
    /// </summary>
    public const string ManyText = "999+";

    /// <summary>
    /// The game's scopes of an item or skill for one ally, alive or fallen, which open the target list.
    /// </summary>
    private static readonly int[] OneAlly = [7, 9];

    /// <summary>
    /// The game's scopes for every ally, alive or fallen.
    /// </summary>
    private static readonly int[] AllAllies = [8, 10];

    /// <summary>
    /// The game's scope for the user alone.
    /// </summary>
    private const int UserScope = 11;

    /// <summary>
    /// The game's scope of an item or skill without a target.
    /// </summary>
    private const int NoScope = 0;

    /// <summary>
    /// Writes a line into the log.
    /// </summary>
    private readonly Action<string> log;

    /// <summary>
    /// The entries the log named once as missing from the game's data.
    /// </summary>
    private readonly HashSet<QuickslotEntry> missingLogged = [];

    /// <summary>
    /// The slots' entries, <see langword="null"/> for an empty slot.
    /// </summary>
    private readonly QuickslotEntry?[] slots = new QuickslotEntry?[Count];

    /// <summary>
    /// Initializes ten empty slots.
    /// </summary>
    /// <param name="log">Writes a line into the log.</param>
    public Quickslots(Action<string> log) => this.log = log ?? throw new ArgumentNullException(nameof(log));

    /// <summary>
    /// Gets the slots' entries, slot 1 first, <see langword="null"/> for an empty slot.
    /// </summary>
    public IReadOnlyList<QuickslotEntry?> Slots => slots;

    /// <summary>
    /// Takes the slots a save keeps: ten empty without the field; an entry that does not read, or
    /// whose item or skill the game's data lacks, reads as an empty slot.
    /// </summary>
    /// <param name="field">The save's entries, <see langword="null"/> for a save without them; each an entry, or <see langword="null"/> for one that does not read.</param>
    /// <param name="known">Whether the game's data holds each entry's item or skill, by its place in <paramref name="field"/>.</param>
    public void Read(IReadOnlyList<QuickslotEntry?>? field, IReadOnlyList<bool> known)
    {
        ArgumentNullException.ThrowIfNull(known);
        Array.Clear(slots);
        if (field is null)
        {
            log("no quickslots in the save, ten empty");
            return;
        }

        for (int place = 0; place < Math.Min(Count, field.Count); place++)
        {
            QuickslotEntry? entry = field[place];
            if (entry is not null && place < known.Count && !known[place])
            {
                if (missingLogged.Add(entry))
                {
                    log($"quickslot {place + 1}: {entry.Kind} {entry.Id} is not in this game's data, read as empty");
                }

                continue;
            }

            slots[place] = entry;
        }

        log($"quickslots read from the save: {slots.Count(slot => slot is not null)} of {Count} hold something");
    }

    /// <summary>
    /// Places an item or a skill in a slot.
    /// </summary>
    /// <param name="slot">The slot, from 1.</param>
    /// <param name="entry">The entry.</param>
    /// <param name="name">Its name.</param>
    /// <param name="caster">Its caster's name, for a skill.</param>
    public void Place(int slot, QuickslotEntry entry, string name, string caster)
    {
        ArgumentNullException.ThrowIfNull(entry);
        slots[Index(slot)] = entry;
        log($"quickslot {slot}: placed {Named(entry, name, caster)}");
    }

    /// <summary>
    /// Empties a slot.
    /// </summary>
    /// <param name="slot">The slot, from 1.</param>
    public void Clear(int slot)
    {
        slots[Index(slot)] = null;
        log($"quickslot {slot}: cleared");
    }

    /// <summary>
    /// Works out what a press of a slot does, the first of: a gate that holds every slot back, an
    /// empty slot (a click opens the slot list), a slot dimmed by its own reason, an item or skill
    /// that would act on nobody, the warp screen, a target to pick or the target picked, and the
    /// scope's own way; and logs refusals and uses.
    /// </summary>
    /// <param name="slot">The slot, from 1.</param>
    /// <param name="byKey">Whether its keybind pressed it, else a click.</param>
    /// <param name="gates">What holds every slot back now.</param>
    /// <param name="facts">What the game says of its item or skill, <see langword="null"/> for an empty slot.</param>
    /// <param name="target">The party character picked in the target list, <see langword="null"/> before one is.</param>
    /// <returns>What the press does.</returns>
    public QuickslotPlan Plan(int slot, bool byKey, QuickslotGates gates, QuickslotFacts? facts, QuickslotTarget? target)
    {
        ArgumentNullException.ThrowIfNull(gates);
        QuickslotEntry? entry = slots[Index(slot)];
        string via = byKey ? "key" : "click";
        QuickslotPlan plan = Decide(slot, byKey, gates, entry, facts, target);
        if (plan.Act == QuickslotAct.Refuse)
        {
            string on = target is null ? string.Empty : $" on {target.Name}";
            log($"quickslot {slot} refused{on} by {via}: {plan.Reason}");
        }
        else if (entry is not null && facts is not null && plan.Act != QuickslotAct.TargetList)
        {
            log($"quickslot {slot}: {Used(plan.Act, Named(entry, facts.Name, facts.Caster), target, facts)} by {via}");
        }

        return plan;
    }

    /// <summary>
    /// Tells how a slot looks: why it is dimmed, its count and its tooltip.
    /// </summary>
    /// <param name="slot">The slot, from 1.</param>
    /// <param name="key">The name of the key bound to its keybind, empty for none.</param>
    /// <param name="gates">What holds every slot back now.</param>
    /// <param name="facts">What the game says of its item or skill, <see langword="null"/> for an empty slot.</param>
    /// <returns>The look.</returns>
    public QuickslotLook Look(int slot, string key, QuickslotGates gates, QuickslotFacts? facts)
    {
        ArgumentNullException.ThrowIfNull(gates);
        QuickslotEntry? entry = slots[Index(slot)];
        string? general = GateReason(gates);
        if (entry is null || facts is null)
        {
            List<(string, bool)> empty = [(Titled($"Quickslot {slot}", key), false), (FillHint, true)];
            if (general is not null)
            {
                empty.Add((general, false));
            }

            return new QuickslotLook(general, null, empty);
        }

        string? dim = general ?? Greyed(entry.IsSkill, facts);
        string about = entry.IsSkill ? (facts.MpCost > 0 ? $"{facts.Caster}, {facts.MpCost} MP" : facts.Caster) : $"{facts.Count} in the bag";
        List<(string, bool)> lines = [(Titled(facts.Name, key), false), (about, true)];
        if (dim is not null)
        {
            lines.Add((dim, false));
        }

        lines.Add((ChangeHint, true));
        string? count = entry.IsSkill ? null : facts.Count > MostShown ? ManyText : facts.Count.ToString(CultureInfo.InvariantCulture);
        return new QuickslotLook(dim, count, lines);
    }

    /// <summary>
    /// Tells why every slot is held back now, the first that holds.
    /// </summary>
    /// <param name="gates">What holds them back.</param>
    /// <returns>The reason, <see langword="null"/> while none holds.</returns>
    public static string? GateReason(QuickslotGates gates)
    {
        ArgumentNullException.ThrowIfNull(gates);
        if (!gates.MapFree)
        {
            return NotFree;
        }

        if (gates.Typing)
        {
            return Typing;
        }

        if (gates.Busy)
        {
            return Busy;
        }

        return gates.MenuLocked ? MenuLocked : null;
    }

    /// <summary>
    /// Names an entry for the log, such as "Miracle Drug (item 5)" or "Heal (skill 1460) of Alice (actor 6)".
    /// </summary>
    /// <param name="entry">The entry.</param>
    /// <param name="name">Its name.</param>
    /// <param name="caster">Its caster's name, for a skill.</param>
    /// <returns>The name.</returns>
    public static string Named(QuickslotEntry entry, string name, string caster)
    {
        ArgumentNullException.ThrowIfNull(entry);
        return entry.IsSkill ? $"{name} (skill {entry.Id}) of {caster} (actor {entry.Caster})" : $"{name} (item {entry.Id})";
    }

    /// <summary>
    /// Tells why an item or skill is greyed by itself, the first that holds: none left, the caster
    /// away from the party, or greyed in the game's menu; a slot holding it dims for it, and the
    /// slot list greys it with the reason as its tooltip.
    /// </summary>
    /// <param name="isSkill">Whether it is a skill.</param>
    /// <param name="facts">What the game says of it.</param>
    /// <returns>The reason, <see langword="null"/> while it may be used.</returns>
    public static string? Greyed(bool isSkill, QuickslotFacts facts)
    {
        ArgumentNullException.ThrowIfNull(facts);
        if (!isSkill)
        {
            return facts.Count <= 0 ? $"No {facts.Name} left." : facts.Usable ? null : ItemNotNow;
        }

        if (!facts.CasterInParty)
        {
            return $"{facts.Caster} is not in the party.";
        }

        if (facts.Usable)
        {
            return null;
        }

        return facts.CostShort ? $"{facts.Caster} lacks the MP." : $"{facts.Caster} cannot use it now.";
    }

    /// <summary>
    /// Works out a press, see <see cref="Plan"/>.
    /// </summary>
    /// <param name="slot">The slot, from 1.</param>
    /// <param name="byKey">Whether its keybind pressed it.</param>
    /// <param name="gates">What holds every slot back.</param>
    /// <param name="entry">Its entry.</param>
    /// <param name="facts">What the game says of it.</param>
    /// <param name="target">The party character picked.</param>
    /// <returns>What the press does.</returns>
    private static QuickslotPlan Decide(int slot, bool byKey, QuickslotGates gates, QuickslotEntry? entry, QuickslotFacts? facts, QuickslotTarget? target)
    {
        if (GateReason(gates) is { } general)
        {
            return new QuickslotPlan(QuickslotAct.Refuse, general, false);
        }

        if (entry is null || facts is null)
        {
            return byKey ? new QuickslotPlan(QuickslotAct.Refuse, $"Quickslot {slot} is empty.", true) : new QuickslotPlan(QuickslotAct.SlotList, null, false);
        }

        if (Greyed(entry.IsSkill, facts) is { } own)
        {
            return new QuickslotPlan(QuickslotAct.Refuse, own, true);
        }

        bool targeted = OneAlly.Contains(facts.Scope) || AllAllies.Contains(facts.Scope) || facts.Scope == UserScope;
        if (targeted && facts.Effective <= 0)
        {
            return new QuickslotPlan(QuickslotAct.Refuse, NoGrowth(facts) ?? NoEffect, true);
        }

        if (facts.Warp)
        {
            return new QuickslotPlan(QuickslotAct.Warp, null, false);
        }

        if (OneAlly.Contains(facts.Scope))
        {
            if (target is null)
            {
                return new QuickslotPlan(QuickslotAct.TargetList, null, false);
            }

            return target.Works
                ? new QuickslotPlan(QuickslotAct.OnTarget, null, false)
                : facts.Grow is { } grow
                    ? new QuickslotPlan(QuickslotAct.Refuse, $"{target.Name}'s {grow} cannot grow any further.", true)
                    : new QuickslotPlan(QuickslotAct.Refuse, $"No effect on {target.Name}.", false);
        }

        if (AllAllies.Contains(facts.Scope))
        {
            return new QuickslotPlan(QuickslotAct.OnAll, null, false);
        }

        if (facts.Scope == UserScope)
        {
            return new QuickslotPlan(QuickslotAct.OnUser, null, false);
        }

        return facts.Scope == NoScope ? new QuickslotPlan(QuickslotAct.NoTarget, null, false) : new QuickslotPlan(QuickslotAct.Refuse, ItemNotNow, true);
    }

    /// <summary>
    /// Says that a stat cannot grow, as the game's menu does for a seed: the party's for every ally,
    /// the user's for the user alone.
    /// </summary>
    /// <param name="facts">What the game says of the item or skill.</param>
    /// <returns>The text, <see langword="null"/> for one that grows nothing or picks its target.</returns>
    private static string? NoGrowth(QuickslotFacts facts)
    {
        if (facts.Grow is null || OneAlly.Contains(facts.Scope))
        {
            return null;
        }

        return facts.Scope == UserScope ? $"{facts.User}'s {facts.Grow} cannot grow any further." : $"The party's {facts.Grow} cannot grow any further.";
    }

    /// <summary>
    /// Tells what a use did, for the log.
    /// </summary>
    /// <param name="act">What it did.</param>
    /// <param name="named">The entry's name.</param>
    /// <param name="target">The party character picked.</param>
    /// <param name="facts">What the game says of it.</param>
    /// <returns>Such as "used Herb (item 1) on Alice (actor 6)", or "on all" or on its user by name.</returns>
    private static string Used(QuickslotAct act, string named, QuickslotTarget? target, QuickslotFacts facts) => act switch
    {
        QuickslotAct.Warp => $"{named} opened the warp screen",
        QuickslotAct.OnTarget when target is not null => $"used {named} on {target.Name} (actor {target.Actor})",
        QuickslotAct.OnAll => $"used {named} on all",
        QuickslotAct.OnUser => $"used {named} on {facts.User}",
        _ => $"used {named}",
    };

    /// <summary>
    /// Writes a slot's first tooltip line: its name and its key, as the Bar's buttons name theirs.
    /// </summary>
    /// <param name="name">The name.</param>
    /// <param name="key">The key's name, empty for none.</param>
    /// <returns>Such as "Herb (1)", the name alone without a key.</returns>
    private static string Titled(string name, string key) => key.Length == 0 ? name : $"{name} ({key})";

    /// <summary>
    /// Finds a slot's place.
    /// </summary>
    /// <param name="slot">The slot, from 1.</param>
    /// <returns>Its place, from 0.</returns>
    /// <exception cref="ArgumentOutOfRangeException">No such slot.</exception>
    private static int Index(int slot) => slot is >= 1 and <= Count ? slot - 1 : throw new ArgumentOutOfRangeException(nameof(slot), slot, $"A quickslot is 1 to {Count}.");
}
