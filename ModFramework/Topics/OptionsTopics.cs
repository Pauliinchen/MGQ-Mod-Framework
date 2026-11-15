//----------------------------------------------------------------
//  OptionsTopics.cs
//
//  Changelog:
//      Paulinchen  2026-11-15: Judged a key by WASD with the keys the player bound to its directions, confirm and cancel
//                            - Named the rows that hold a key a row wants, and took it from them as the warning is confirmed
//                            - Told the held keys whether each holds a bound key, its default or none, and each row whether its key is bound
//                            - Held the keys the player gave rows of the Hotkeys page until they are saved, each judged against the rows
//      Paulinchen  2026-11-14: Judged a key by the layout a request names, Classic or WASD, else by the layout in use
//      Paulinchen  2026-11-07: Used the bridge and the runtime under the framework's namespace
//                            - Told the scripts which cancel keys leave a text field
//                            - Judged a key by the keys F1 binds now, as the press of a hotkey does
//      Paulinchen  2026-11-05: Judged a key by the keys F1 binds until the player changes them, the framework's keys refused
//      Paulinchen  2026-10-30: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Linq;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Input;
using MGQParadox.ModFramework.Options;

namespace MGQParadox.ModFramework.Topics;

/// <summary>
/// The topics of the rows of Options > Mods: their groups, the keys their key rows take, and the
/// keys the Hotkeys page holds until they are saved.
/// </summary>
internal static class OptionsTopics
{
    /// <summary>
    /// The topic that sorts rows by mod: [names] answers [[group, [[place, name], ...]], ...], see
    /// <see cref="OptionGroups.Group"/>.
    /// </summary>
    public const string GroupsTopic = "options.groups";

    /// <summary>
    /// The topic that names keys: [codes] answers [names], see <see cref="KeyNames.Name"/>.
    /// </summary>
    public const string NamesTopic = "keys.names";

    /// <summary>
    /// The topic that answers the codes of the keys a key row takes, see <see cref="KeyNames.Bindable"/>.
    /// </summary>
    public const string BindableTopic = "keys.bindable";

    /// <summary>
    /// The topic that judges a key pressed for a waiting key row or kept for a hotkey: code, judged
    /// by the layout in use, or [code, layout], judged by the layout named <see cref="ClassicName"/>
    /// or <see cref="InputModel.WasdName"/>, answers "ignored", "keep", "game", "framework" or
    /// "bind", see <see cref="KeyNames.Judge"/>.
    /// </summary>
    public const string JudgeTopic = "keys.judge";

    /// <summary>
    /// The topic that tells which cancel keys leave a text field that types: [takes, [codes]], takes
    /// the characters it types as a text field's "takes" names them or nil for every character,
    /// answers the codes that leave it, see <see cref="KeyNames.LeavesField"/>.
    /// </summary>
    public const string LeaveFieldTopic = "keys.leave_field";

    /// <summary>
    /// The topic that holds a key for a row of the Hotkeys page: [row key, code, claim] answers nil,
    /// the claim "bound", "default" or "none"; code 0 drops the row's change, see
    /// <see cref="HeldHotkeys.Hold"/>.
    /// </summary>
    public const string HoldTopic = "hotkeys.hold";

    /// <summary>
    /// The topic that lists the held keys: answers [[row key, code, claim, taker's row key or nil],
    /// ...] in the order held, code 0 with a taker for a row that lost its key to it, see
    /// <see cref="HeldHotkeys.Changes"/>.
    /// </summary>
    public const string HeldTopic = "hotkeys.held";

    /// <summary>
    /// The topic that names the rows holding a key a row wants: [row key, code, claim, rows], the rows
    /// the page's key rows as [[row key, saved code, menu screen or nil, whether the player bound it],
    /// ...], answers [holder's row key, ...], see <see cref="HeldHotkeys.Holders"/>.
    /// </summary>
    public const string HoldersTopic = "hotkeys.holders";

    /// <summary>
    /// The topic that takes a key for a row from the rows holding it: [row key, code, claim, whether
    /// the key puts the row back as saved, rows] as <see cref="HoldersTopic"/>, answers the holders'
    /// row keys, see <see cref="HeldHotkeys.Take"/>.
    /// </summary>
    public const string TakeTopic = "hotkeys.take";

    /// <summary>
    /// The topic that drops every held key: answers how many there were.
    /// </summary>
    public const string DropTopic = "hotkeys.drop";

    /// <summary>
    /// What <see cref="JudgeTopic"/> names the Classic layout by.
    /// </summary>
    public const string ClassicName = "classic";

    /// <summary>
    /// Registers the topics on a context.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    /// <param name="assignment">Reads the keys of the game's buttons in the layout in use, the same the tree's key handling reads.</param>
    /// <param name="classic">Reads the keys of the game's buttons in Classic, as F1 binds them.</param>
    /// <param name="wasd">Reads the keys of the game's buttons in WASD, as the player bound its directions, confirm and cancel.</param>
    public static void Register(BridgeContext context, Func<ButtonAssignment> assignment, Func<ButtonAssignment> classic, Func<ButtonAssignment> wasd)
    {
        context.Register(GroupsTopic, (_, request) => Groups(request.AsArray()));
        context.Register(NamesTopic, (_, request) => Names(request.AsArray()));
        context.Register(BindableTopic, (_, _) => Bindable());
        context.Register(JudgeTopic, (_, request) => Judge(request, assignment, classic, wasd));
        context.Register(LeaveFieldTopic, (_, request) => LeavingKeys(request.AsArray()));
        var held = new HeldHotkeys();
        context.Register(HoldTopic, (_, request) => Hold(held, request.AsArray()));
        context.Register(HeldTopic, (_, _) => Held(held));
        context.Register(HoldersTopic, (_, request) => Holders(held, request.AsArray()));
        context.Register(TakeTopic, (_, request) => Take(held, request.AsArray()));
        context.Register(DropTopic, (_, _) => held.Drop());
    }

    /// <summary>
    /// Holds a key for a row of the Hotkeys page.
    /// </summary>
    /// <param name="held">The held keys.</param>
    /// <param name="request">The row's key, the key's code and how it holds the key.</param>
    /// <returns>Nil.</returns>
    internal static RubyValue Hold(HeldHotkeys held, RubyArray request)
    {
        held.Hold(request[0].AsText(), request[1].AsInt(), HeldHotkeys.ClaimOf(request[2].AsText()));
        return RubyNil.Value;
    }

    /// <summary>
    /// Lists the held keys.
    /// </summary>
    /// <param name="held">The held keys.</param>
    /// <returns>Each held key with the row that took it, for a row that lost its key.</returns>
    internal static RubyValue Held(HeldHotkeys held)
    {
        var reply = new RubyArray();
        foreach (HeldHotkeys.Change change in held.Changes)
        {
            reply.Add(new RubyArray { change.Id, change.Code, HeldHotkeys.NameOf(change.Claim), change.Taker });
        }

        return reply;
    }

    /// <summary>
    /// Names the rows that hold a key a row wants.
    /// </summary>
    /// <param name="held">The held keys.</param>
    /// <param name="request">The row's key, the key's code, how it would hold it and the page's key rows.</param>
    /// <returns>The holders' row keys.</returns>
    internal static RubyValue Holders(HeldHotkeys held, RubyArray request) =>
        new RubyArray(held.Holders(request[0].AsText(), request[1].AsInt(), HeldHotkeys.ClaimOf(request[2].AsText()), RowsOf(request[3].AsArray()))
                          .Select(holder => (RubyValue)holder));

    /// <summary>
    /// Takes a key for a row from the rows that hold it.
    /// </summary>
    /// <param name="held">The held keys.</param>
    /// <param name="request">The row's key, the key's code, how it holds it, whether it puts the row back as saved and the page's key rows.</param>
    /// <returns>The holders' row keys.</returns>
    internal static RubyValue Take(HeldHotkeys held, RubyArray request) =>
        new RubyArray(held.Take(request[0].AsText(), request[1].AsInt(), HeldHotkeys.ClaimOf(request[2].AsText()), request[3].AsBool(), RowsOf(request[4].AsArray()))
                          .Select(holder => (RubyValue)holder));

    /// <summary>
    /// Reads the page's key rows as the scripts send them.
    /// </summary>
    /// <param name="request">Each row as [row key, saved code, menu screen or nil, whether the player bound it].</param>
    /// <returns>The rows.</returns>
    private static List<HeldHotkeys.Row> RowsOf(RubyArray request)
    {
        var rows = new List<HeldHotkeys.Row>();
        foreach (RubyValue row in request)
        {
            RubyArray fields = row.AsArray();
            rows.Add(new HeldHotkeys.Row(fields[0].AsText(), fields[1].AsInt(), fields[2].IsNil ? null : fields[2].AsText(), fields[3].AsBool()));
        }

        return rows;
    }

    /// <summary>
    /// Judges a key by the layout a request names, else by the layout in use.
    /// </summary>
    /// <param name="request">The key's code, or [code, layout].</param>
    /// <param name="assignment">Reads the keys of the layout in use.</param>
    /// <param name="classic">Reads the keys of Classic.</param>
    /// <param name="wasd">Reads the keys of WASD.</param>
    /// <returns>The verdict in lower case.</returns>
    internal static RubyValue Judge(RubyValue request, Func<ButtonAssignment> assignment, Func<ButtonAssignment> classic, Func<ButtonAssignment> wasd)
    {
        if (request is not RubyArray asked)
        {
            return KeyNames.Judge(request.AsInt(), assignment()).ToString().ToLowerInvariant();
        }

        string layout = asked[1].AsText();
        ButtonAssignment keys = layout == InputModel.WasdName ? wasd() : layout == ClassicName ? classic() : assignment();
        return KeyNames.Judge(asked[0].AsInt(), keys).ToString().ToLowerInvariant();
    }

    /// <summary>
    /// Picks the cancel keys that leave a text field that types.
    /// </summary>
    /// <param name="request">The characters it types, nil for every character, and the keys.</param>
    /// <returns>The keys that leave it.</returns>
    internal static RubyValue LeavingKeys(RubyArray request)
    {
        string? takes = request[0].IsNil ? null : request[0].AsText();
        return new RubyArray(request[1].AsArray().Where(code => KeyNames.LeavesField(takes, code.AsInt())));
    }

    /// <summary>
    /// Sorts rows by mod.
    /// </summary>
    /// <param name="request">The rows' names.</param>
    /// <returns>The groups, each with its rows' places and names.</returns>
    internal static RubyValue Groups(RubyArray request)
    {
        var names = new List<string>();
        foreach (RubyValue name in request)
        {
            names.Add(name.AsText());
        }

        var reply = new RubyArray();
        foreach ((string group, List<(int Place, string Name)> rows) in OptionGroups.Group(names))
        {
            var entries = new RubyArray();
            foreach ((int place, string name) in rows)
            {
                entries.Add(new RubyArray { place, name });
            }

            reply.Add(new RubyArray { group, entries });
        }

        return reply;
    }

    /// <summary>
    /// Names keys.
    /// </summary>
    /// <param name="request">Windows' codes of the keys.</param>
    /// <returns>Their names in the same order.</returns>
    internal static RubyValue Names(RubyArray request)
    {
        var reply = new RubyArray();
        foreach (RubyValue code in request)
        {
            reply.Add(KeyNames.Name(code.AsInt()));
        }

        return reply;
    }

    /// <summary>
    /// Lists the keys a key row takes.
    /// </summary>
    /// <returns>Their codes.</returns>
    private static RubyValue Bindable()
    {
        var reply = new RubyArray();
        foreach (int code in KeyNames.Bindable)
        {
            reply.Add(code);
        }

        return reply;
    }
}
