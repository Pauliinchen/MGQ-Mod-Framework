//----------------------------------------------------------------
//  QuestTopics.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Linq;
using MGQParadox.ModFramework.Additions;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Ui.Messages;

namespace MGQParadox.ModFramework.Topics;

/// <summary>
/// The topics of the Quests window, see <see cref="QuestWalk"/> and <see cref="Quests"/>, which
/// additions_quests.rbx asks: the lists of the player's own game that tell the quests go over once,
/// their live values with each reading.
/// </summary>
internal static class QuestTopics
{
    /// <summary>
    /// The topic that takes the event lists: <c>anew</c> (whether the lists taken before are
    /// forgotten), <c>commons</c> (by a common event's id, its commands) and <c>board</c> (the
    /// commands of each of the board's pages) in, each command [code, parameters, indent] and all of
    /// them left out at first; <c>codes</c> (the event commands a list has to hold), <c>commons</c>
    /// (the ids of those still missing), <c>board</c> ([map, event], nil once it is there),
    /// <c>requests</c> (whether the board holds any) and, by each kind of value, the ids
    /// <see cref="Read"/> takes the values of out. The scripts ask until nothing is missing, as a
    /// list may call common events.
    /// </summary>
    public const string Lists = "quests.lists";

    /// <summary>
    /// The topic that reads the quests: the values of the ids <see cref="Lists"/> named, in their
    /// order, <c>switches</c> (true or false), <c>variables</c> (a number, nil for anything else),
    /// <c>party</c> and <c>items</c> (whether the party has each) in; <c>main</c> (the main quest or
    /// nil), <c>title</c> and <c>text</c> (what the head says) and <c>groups</c> (each with its
    /// <c>key</c>, <c>title</c>, <c>quests</c> and <c>none</c>, what it says without any) out, each
    /// quest its <c>title</c>, <c>label</c>, <c>first</c> (its first sentence), <c>speaker</c>,
    /// <c>texts</c> and <c>portrait</c> (whether the speaker's picture stands beside its title).
    /// </summary>
    public const string Read = "quests.read";

    /// <summary>
    /// Registers the topics on a context, over a walk of the context's own.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    public static void Register(BridgeContext context)
    {
        ArgumentNullException.ThrowIfNull(context);
        var walk = new QuestWalk();
        QuestAsks asks = walk.Asks();
        context.Register(Lists, (_, request) =>
        {
            RubyHash handed = request.AsHash();
            walk = handed["anew"] is RubyBool { Flag: true } ? new QuestWalk() : walk;
            Take(walk, handed);
            asks = walk.Asks();
            return new RubyHash
            {
                { "codes", Numbers(QuestWalk.Codes) }, { "commons", Numbers(walk.Missing()) },
                { "board", walk.HasBoard ? RubyNil.Value : new RubyArray { QuestWalk.BoardMap, QuestWalk.BoardEvent } },
                { "requests", walk.HasRequests }, { "switches", Numbers(asks.Switches) }, { "variables", Numbers(asks.Variables) },
                { "party", Numbers(asks.Party) }, { "items", Numbers(asks.Items) },
            };
        });
        context.Register(Read, (_, request) => PageOf(Quests.Page(walk.Walk(ValuesOf(asks, request.AsHash())))));
    }

    /// <summary>
    /// Hands the lists of a request to the walk.
    /// </summary>
    /// <param name="walk">The walk.</param>
    /// <param name="handed">The request.</param>
    private static void Take(QuestWalk walk, RubyHash handed)
    {
        if (handed["commons"] is RubyHash commons)
        {
            foreach ((RubyValue id, RubyValue list) in commons)
            {
                walk.Take(id.AsInt(), CommandsOf(list));
            }
        }

        if (handed["board"] is RubyArray pages)
        {
            walk.TakeBoard(pages.Select(CommandsOf));
        }
    }

    /// <summary>
    /// Reads a list of commands.
    /// </summary>
    /// <param name="list">Each [code, parameters, indent].</param>
    /// <returns>The commands.</returns>
    private static IReadOnlyList<PageCommand> CommandsOf(RubyValue list) => [.. list.AsArray().Select(command => PageCommand.Of(command.AsArray()))];

    /// <summary>
    /// Reads the live values.
    /// </summary>
    /// <param name="asks">The ids asked for.</param>
    /// <param name="request">The values in the order of the ids.</param>
    /// <returns>The values.</returns>
    private static QuestValues ValuesOf(QuestAsks asks, RubyHash request) =>
        new(On(asks.Switches, request["switches"]),
            asks.Variables.Zip(request["variables"].AsArray()).Where(pair => pair.Second is RubyInteger).ToDictionary(pair => pair.First, pair => pair.Second.AsLong()),
            On(asks.Party, request["party"]), On(asks.Items, request["items"]));

    /// <summary>
    /// Lists the ids whose value is true.
    /// </summary>
    /// <param name="ids">The ids.</param>
    /// <param name="values">Their values, in their order.</param>
    /// <returns>Those that are on.</returns>
    private static HashSet<int> On(IEnumerable<int> ids, RubyValue values) => [.. ids.Zip(values.AsArray()).Where(pair => pair.Second is RubyBool { Flag: true }).Select(pair => pair.First)];

    /// <summary>
    /// Writes the page as <see cref="Read"/> answers it.
    /// </summary>
    /// <param name="page">The page.</param>
    /// <returns>The answer.</returns>
    private static RubyHash PageOf(QuestPage page) => new()
    {
        { "main", page.Main is { } main ? QuestOf(main) : RubyNil.Value }, { "title", Quests.MainName }, { "text", page.Main?.First ?? Quests.None },
        {
            "groups", new RubyArray(page.Groups.Select(group => (RubyValue)new RubyHash
            {
                { "key", group.Key }, { "title", group.Title }, { "none", Quests.None }, { "quests", new RubyArray(group.Entries.Select(quest => (RubyValue)QuestOf(quest))) },
            }))
        },
    };

    /// <summary>
    /// Writes a quest as <see cref="Read"/> answers it.
    /// </summary>
    /// <param name="quest">The quest.</param>
    /// <returns>The answer.</returns>
    private static RubyHash QuestOf(Quest quest) => new()
    {
        { "title", quest.Title }, { "label", quest.Label }, { "first", quest.First }, { "speaker", quest.Speaker },
        { "texts", new RubyArray(quest.Texts.Select(text => (RubyValue)text)) }, { "portrait", quest.Portrait },
    };

    /// <summary>
    /// Writes numbers as the scripts read them.
    /// </summary>
    /// <param name="numbers">The numbers.</param>
    /// <returns>The numbers.</returns>
    private static RubyArray Numbers(IEnumerable<int> numbers) => new(numbers.Select(number => (RubyValue)number));
}
