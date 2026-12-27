//----------------------------------------------------------------
//  QuestWalk.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Created
//
//----------------------------------------------------------------

using System.Collections.Generic;
using System.Linq;
using MGQParadox.ModFramework.Ui.Messages;

namespace MGQParadox.ModFramework.Additions;

/// <summary>
/// The live values a quest walk reads.
/// </summary>
/// <param name="Switches">The switches that are on.</param>
/// <param name="Variables">The variables that hold a whole number; the others compare with nothing.</param>
/// <param name="Party">The characters in the party.</param>
/// <param name="Items">The items the party holds.</param>
internal sealed record QuestValues(IReadOnlySet<int> Switches, IReadOnlyDictionary<int, long> Variables, IReadOnlySet<int> Party, IReadOnlySet<int> Items);

/// <summary>
/// The values the branches of the quests' event lists compare, by their ids.
/// </summary>
/// <param name="Switches">The switches.</param>
/// <param name="Variables">The variables.</param>
/// <param name="Party">The characters asked for in the party.</param>
/// <param name="Items">The items.</param>
internal sealed record QuestAsks(IReadOnlySet<int> Switches, IReadOnlySet<int> Variables, IReadOnlySet<int> Party, IReadOnlySet<int> Items);

/// <summary>
/// The quests the game tells now, each as the messages it shows.
/// </summary>
/// <param name="Main">The messages of Amira's objective.</param>
/// <param name="Sides">Amira's side quests, each from its mark on.</param>
/// <param name="Companions">The companions' requests on the Pocket Castle's board, each from its mark on.</param>
internal sealed record QuestMessages(IReadOnlyList<PageMessage> Main, IReadOnlyList<IReadOnlyList<PageMessage>> Sides, IReadOnlyList<IReadOnlyList<PageMessage>> Companions);

/// <summary>
/// Runs through the events that tell the quests as the game would run them now, without running any:
/// Amira's objective, her lists of side quests and the Pocket Castle's board. The lists are the
/// player's own game's, so the quests read in its language.
/// </summary>
internal sealed class QuestWalk
{
    /// <summary>
    /// The common event of Amira the Informant, whose words on the information asked for name the
    /// story's current objective.
    /// </summary>
    public const int ObjectiveEvent = 108;

    /// <summary>
    /// The variable of Amira's information network, whose branch at the top of her event keeps every
    /// hint back until the rabbit side quest moved on.
    /// </summary>
    /// <remarks>The objective passes it, since the window shows the story's objective, not whether Amira would tell it.</remarks>
    public const int NetworkVariable = 1009;

    /// <summary>
    /// Common events deep the walk follows calls.
    /// </summary>
    public const int MostDepth = 3;

    /// <summary>
    /// Jumps to a label one list follows at most, so labels that jump in a circle end.
    /// </summary>
    public const int MostJumps = 50;

    /// <summary>
    /// The variable of the Chaos route's step.
    /// </summary>
    public const int ChaosVariable = 1143;

    /// <summary>
    /// The Chaos route's step from which Amira tells the second list of <see cref="SideEvents"/>.
    /// </summary>
    public const int ChaosSideStep = 21;

    /// <summary>
    /// The map of the Pocket Castle's bulletin board, where companions leave their requests.
    /// </summary>
    public const int BoardMap = 228;

    /// <summary>
    /// The event of the Pocket Castle's bulletin board.
    /// </summary>
    public const int BoardEvent = 37;

    /// <summary>
    /// The variable Amira's lists and the board set to 1 before each entry they tell, which marks
    /// where an entry starts.
    /// </summary>
    public const int QuestCount = 11;

    /// <summary>
    /// The first parameter of a Conditional Branch on a switch.
    /// </summary>
    private const int SwitchBranch = 0;

    /// <summary>
    /// The first parameter of a Conditional Branch on a variable.
    /// </summary>
    private const int VariableBranch = 1;

    /// <summary>
    /// The first parameter of a Conditional Branch on a character.
    /// </summary>
    private const int ActorBranch = 4;

    /// <summary>
    /// The first parameter of a Conditional Branch on an item.
    /// </summary>
    private const int ItemBranch = 8;

    /// <summary>
    /// The event commands the walk reads, all a list handed over has to hold.
    /// </summary>
    public static readonly IReadOnlyList<int> Codes =
    [
        SpeakerSheets.ShowText, SpeakerSheets.ShowTextRow, EventCodes.ShowChoices, EventCodes.ChoiceBranch, EventCodes.CancelBranch, EventCodes.Branch,
        EventCodes.Else, EventCodes.CallCommonEvent, EventCodes.Label, EventCodes.JumpToLabel, EventCodes.ControlVariables,
    ];

    /// <summary>
    /// Amira's lists of side quests, which her event calls after the objective: the first until the
    /// Chaos route's step <see cref="ChaosSideStep"/>, the second from it.
    /// </summary>
    public static readonly IReadOnlyList<int> SideEvents = [131, 135];

    /// <summary>
    /// The common events handed over by their ids, the commands of <see cref="Codes"/> alone.
    /// </summary>
    private readonly Dictionary<int, IReadOnlyList<PageCommand>> _commons = [];

    /// <summary>
    /// The board's page that holds the requests, empty before the board was handed over and for one
    /// without any.
    /// </summary>
    private IReadOnlyList<PageCommand> _board = [];

    /// <summary>
    /// Gets a value indicating whether the board was handed over.
    /// </summary>
    public bool HasBoard { get; private set; }

    /// <summary>
    /// Gets a value indicating whether the board holds requests.
    /// </summary>
    public bool HasRequests => _board.Count > 0;

    /// <summary>
    /// Takes a common event's list.
    /// </summary>
    /// <param name="id">The common event.</param>
    /// <param name="list">Its commands, empty for one the game lacks.</param>
    public void Take(int id, IReadOnlyList<PageCommand> list) => _commons[id] = list;

    /// <summary>
    /// Takes the board's pages and keeps the one that holds the requests: the first with a mark.
    /// </summary>
    /// <param name="pages">Each page's commands.</param>
    public void TakeBoard(IEnumerable<IReadOnlyList<PageCommand>> pages)
    {
        HasBoard = true;
        _board = pages.FirstOrDefault(page => page.Any(IsMark)) ?? [];
    }

    /// <summary>
    /// Lists the common events the walk reads that were not handed over yet: Amira's, and those the
    /// lists at hand call.
    /// </summary>
    /// <returns>Their ids, none once the walk has all it reads.</returns>
    public IReadOnlyList<int> Missing()
    {
        HashSet<int> wanted = [ObjectiveEvent, .. SideEvents];
        List<IReadOnlyList<PageCommand>> level = [.. wanted.Select(ListOf), _board];
        for (int depth = 0; depth < MostDepth; depth++)
        {
            int[] called = [.. level.SelectMany(CallsOf).Distinct()];
            wanted.UnionWith(called);
            level = [.. called.Select(ListOf)];
        }

        return [.. wanted.Where(id => !_commons.ContainsKey(id)).Order()];
    }

    /// <summary>
    /// Lists the values the branches of the lists at hand compare.
    /// </summary>
    /// <returns>Their ids.</returns>
    public QuestAsks Asks()
    {
        var asks = (Switches: new SortedSet<int>(), Variables: new SortedSet<int> { ChaosVariable }, Party: new SortedSet<int>(), Items: new SortedSet<int>());
        foreach (PageCommand branch in _commons.Values.Append(_board).SelectMany(list => list).Where(command => command.Code == EventCodes.Branch))
        {
            SortedSet<int>? asked = branch.Number(0) switch
            {
                SwitchBranch => asks.Switches,
                VariableBranch => asks.Variables,
                ActorBranch => asks.Party,
                ItemBranch => asks.Items,
                _ => null,
            };
            asked?.Add(branch.Number(1));
            if (branch.Number(0) == VariableBranch && ComparesVariables(branch))
            {
                asks.Variables.Add(branch.Number(3));
            }
        }

        return new QuestAsks(asks.Switches, asks.Variables, asks.Party, asks.Items);
    }

    /// <summary>
    /// Walks every quest the game tells now.
    /// </summary>
    /// <param name="values">The live values.</param>
    /// <returns>The quests.</returns>
    public QuestMessages Walk(QuestValues values)
    {
        List<PageMessage> main = [.. Steps(values, ListOf(ObjectiveEvent), 0, true).Where(step => !step.Mark && (step.Indent > 0 || step.Depth > 0)).Select(step => step.Message)];
        int sideEvent = SideEvents[values.Variables.GetValueOrDefault(ChaosVariable) >= ChaosSideStep ? 1 : 0];
        return new QuestMessages(main, Entries(Steps(values, ListOf(sideEvent), 0, false)), Entries(Steps(values, _board, 0, false)));
    }

    /// <summary>
    /// Finds a common event's list.
    /// </summary>
    /// <param name="id">The common event.</param>
    /// <returns>Its commands, empty for one that was not handed over.</returns>
    private IReadOnlyList<PageCommand> ListOf(int id) => _commons.GetValueOrDefault(id, []);

    /// <summary>
    /// Lists the common events a list calls.
    /// </summary>
    /// <param name="list">The commands.</param>
    /// <returns>Their ids.</returns>
    private static IEnumerable<int> CallsOf(IReadOnlyList<PageCommand> list) =>
        list.Where(command => command.Code == EventCodes.CallCommonEvent).Select(command => command.Number(0));

    /// <summary>
    /// Splits a walk into the entries its marks start, each up to the end of the mark's block.
    /// </summary>
    /// <param name="steps">The walk.</param>
    /// <returns>Each entry's messages.</returns>
    private static List<IReadOnlyList<PageMessage>> Entries(IEnumerable<Step> steps)
    {
        var entries = new List<IReadOnlyList<PageMessage>>();
        (int Indent, int Depth, List<PageMessage> Messages)? entry = null;
        foreach (Step step in steps)
        {
            if (step.Mark)
            {
                entry = (step.Indent, step.Depth, []);
                entries.Add(entry.Value.Messages);
            }
            else if (entry is { } open)
            {
                if (step.Depth < open.Depth || (step.Depth == open.Depth && step.Indent < open.Indent))
                {
                    entry = null;
                }
                else
                {
                    open.Messages.Add(step.Message);
                }
            }
        }

        return entries;
    }

    /// <summary>
    /// Runs through a list as the game would run it now: the branches that hold, the first answer of
    /// a choice, the common events it calls and the labels it jumps to.
    /// </summary>
    /// <param name="values">The live values.</param>
    /// <param name="list">The list's commands.</param>
    /// <param name="depth">How many calls deep the list is.</param>
    /// <param name="objective">Whether it is walked for the objective, which passes Amira's network and leaves her lists of side quests out.</param>
    /// <returns>The messages and marks met, in order.</returns>
    private IEnumerable<Step> Steps(QuestValues values, IReadOnlyList<PageCommand> list, int depth, bool objective)
    {
        var held = new Dictionary<int, bool>();
        var choosing = new HashSet<int>();
        int? skip = null;
        int jumps = 0;
        for (int index = 0; index < list.Count; index++)
        {
            PageCommand command = list[index];
            if (skip is { } over && command.Indent > over)
            {
                continue;
            }

            skip = null;
            switch (command.Code)
            {
                case EventCodes.Branch:
                    held[command.Indent] = Holds(command, values, objective);
                    skip = held[command.Indent] ? null : command.Indent;
                    break;
                case EventCodes.Else when held.GetValueOrDefault(command.Indent):
                case EventCodes.CancelBranch:
                    skip = command.Indent;
                    break;
                case EventCodes.ShowChoices:
                    choosing.Add(command.Indent);
                    break;
                case EventCodes.ChoiceBranch:
                    skip = choosing.Remove(command.Indent) ? null : command.Indent;
                    break;
                case SpeakerSheets.ShowText:
                    yield return new Step(false, SpeakerSheets.Messages(list.Skip(index)).First(), command.Indent, depth);
                    break;
                case EventCodes.ControlVariables when IsMark(command):
                    yield return new Step(true, default, command.Indent, depth);
                    break;
                case EventCodes.CallCommonEvent when depth < MostDepth && !(objective && SideEvents.Contains(command.Number(0))):
                    foreach (Step step in Steps(values, ListOf(command.Number(0)), depth + 1, objective))
                    {
                        yield return step;
                    }

                    break;
                case EventCodes.JumpToLabel:
                    int label = LabelOf(list, command.Text(0));
                    if (++jumps > MostJumps || label < 0)
                    {
                        yield break;
                    }

                    index = label;
                    break;
            }
        }
    }

    /// <summary>
    /// Finds a label of a list, as the game looks for it: the first of that name.
    /// </summary>
    /// <param name="list">The commands.</param>
    /// <param name="name">The label's name.</param>
    /// <returns>Its place, -1 for none.</returns>
    private static int LabelOf(IReadOnlyList<PageCommand> list, string name)
    {
        for (int place = 0; place < list.Count; place++)
        {
            if (list[place].Code == EventCodes.Label && list[place].Text(0) == name)
            {
                return place;
            }
        }

        return -1;
    }

    /// <summary>
    /// Tells whether a branch holds now: on a switch, a variable, a party member or an item.
    /// </summary>
    /// <remarks>A script's check never holds, since the walk runs no script, so the board's request behind a class level never shows.</remarks>
    /// <param name="branch">The Conditional Branch.</param>
    /// <param name="values">The live values.</param>
    /// <param name="objective">Whether it is walked for the objective, for which a branch on Amira's network fails.</param>
    /// <returns>Whether it holds.</returns>
    private static bool Holds(PageCommand branch, QuestValues values, bool objective) => branch.Number(0) switch
    {
        SwitchBranch => values.Switches.Contains(branch.Number(1)) == (branch.Number(2) == 0),
        VariableBranch => !(objective && branch.Number(1) == NetworkVariable) && Compares(branch, values),
        ActorBranch => branch.Number(2) == 0 && values.Party.Contains(branch.Number(1)),
        ItemBranch => values.Items.Contains(branch.Number(1)),
        _ => false,
    };

    /// <summary>
    /// Compares a variable as a branch on it does: with a number or another variable, by its operator.
    /// </summary>
    /// <param name="branch">The Conditional Branch.</param>
    /// <param name="values">The live values.</param>
    /// <returns>Whether it holds; <see langword="false"/> for a value that is no number.</returns>
    private static bool Compares(PageCommand branch, QuestValues values)
    {
        long other = branch.Number(3);
        if (!values.Variables.TryGetValue(branch.Number(1), out long value) || (ComparesVariables(branch) && !values.Variables.TryGetValue(branch.Number(3), out other)))
        {
            return false;
        }

        return branch.Number(4) switch
        {
            0 => value == other,
            1 => value >= other,
            2 => value <= other,
            3 => value > other,
            4 => value < other,
            5 => value != other,
            _ => false,
        };
    }

    /// <summary>
    /// Tells whether a branch on a variable compares it with another variable rather than a number.
    /// </summary>
    /// <param name="branch">The Conditional Branch.</param>
    /// <returns>Whether it does.</returns>
    private static bool ComparesVariables(PageCommand branch) => branch.Number(2) != 0;

    /// <summary>
    /// Tells whether a command marks the start of a quest: <see cref="QuestCount"/> set to 1.
    /// </summary>
    /// <param name="command">The command.</param>
    /// <returns>Whether it does.</returns>
    private static bool IsMark(PageCommand command) =>
        command.Code == EventCodes.ControlVariables && command.Number(0) == QuestCount && command.Number(1) == QuestCount
        && command.Number(2) == 0 && command.Number(3) == 0 && command.Number(4) == 1;

    /// <summary>
    /// A message or a mark the walk met.
    /// </summary>
    /// <param name="Mark">Whether it is a mark, else a message.</param>
    /// <param name="Message">The message, <see langword="default"/> for a mark.</param>
    /// <param name="Indent">The command's indent.</param>
    /// <param name="Depth">How many calls deep it is.</param>
    private readonly record struct Step(bool Mark, PageMessage Message, int Indent, int Depth);
}
