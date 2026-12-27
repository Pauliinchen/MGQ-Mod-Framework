//----------------------------------------------------------------
//  MessageNotices.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Named the event commands the quests read too by their shared codes
//      Paulinchen  2026-12-23: Read a name in a message's first row in every game
//                            - Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Linq;
using System.Text.RegularExpressions;
using MGQParadox.ModFramework.Bridge.Ruby;

namespace MGQParadox.ModFramework.Ui.Messages;

/// <summary>
/// The commands an interpreter runs and where it stands in them.
/// </summary>
/// <param name="Commands">The commands.</param>
/// <param name="At">The place of the command that runs.</param>
internal readonly record struct RunningCommands(IReadOnlyList<PageCommand> Commands, int At);

/// <summary>
/// Whether a message shows as a toast, and why.
/// </summary>
/// <param name="Toast">Whether it does; else it keeps its box.</param>
/// <param name="Why">The reason, for the log; null for a line someone speaks, which the speech logs.</param>
internal readonly record struct NoticeAnswer(bool Toast, string? Why);

/// <summary>
/// Tells which messages of an event are small notices rather than something to stop for, by the
/// event's commands alone, so it holds in every language and for every mod's events: a message
/// nobody speaks that tells a gain, a full heal or a locked chest, and that nothing after it waits
/// for.
/// </summary>
internal static partial class MessageNotices
{
    /// <summary>
    /// The first parameter of a Conditional Branch that tests a script.
    /// </summary>
    private const int ScriptTest = 12;

    /// <summary>
    /// What the script of a Conditional Branch reads that tests whether the party can open a chest.
    /// </summary>
    private const string LockTest = "unlock_level";

    /// <summary>
    /// The event command that ends the event, or the common event it stands in.
    /// </summary>
    private const int ExitEvent = 115;

    /// <summary>
    /// The event command that adds or takes gold.
    /// </summary>
    private const int ChangeGold = 125;

    /// <summary>
    /// The event command that heals the party's HP and MP.
    /// </summary>
    private const int RecoverAll = 314;

    /// <summary>
    /// The event command that has an actor learn or forget a skill.
    /// </summary>
    private const int ChangeSkills = 318;

    /// <summary>
    /// The event command that plays a sound.
    /// </summary>
    private const int PlaySound = 250;

    /// <summary>
    /// The event command that runs a script.
    /// </summary>
    private const int Script = 355;

    /// <summary>
    /// The parameter of a gain command that says it adds.
    /// </summary>
    private const int Adds = 0;

    /// <summary>
    /// The event commands that change items, weapons and armors, whose gain the game tells itself
    /// without a Show Text, running on at once.
    /// </summary>
    private static readonly HashSet<int> ItemGains = [126, 127, 128];

    /// <summary>
    /// The rows of the command before them, and the ends of branches, which are no step of their own.
    /// </summary>
    private static readonly HashSet<int> Rows = [0, 408, SpeakerSheets.ShowTextRow, 404, 412, 505, 604, 605, 655];

    /// <summary>
    /// The event commands that start another way through a branch or a choice, which does not run
    /// once one ran.
    /// </summary>
    private static readonly HashSet<int> OtherWays = [EventCodes.ChoiceBranch, EventCodes.CancelBranch, EventCodes.Else, 601, 602, 603];

    /// <summary>
    /// The event commands that show the player nothing to follow, such as switches, variables, gains,
    /// sounds, waits and fades. Only these stand between a message and what it tells, and only these
    /// may follow a toast. Fadeout and Fadein (221, 222) wait while a box shows, so after a toast they
    /// start at once, under it.
    /// </summary>
    private static readonly HashSet<int> Quiet =
    [
        .. ItemGains, ChangeGold, ChangeSkills, RecoverAll, PlaySound, EventCodes.Branch,
        108, EventCodes.Label, 121, EventCodes.ControlVariables, 123, 132, 212, 213, 221, 222, 223, 224, 225, 230, 241, 242, 245, 246, 249, 999,
    ];

    /// <summary>
    /// Tells whether the message of the command that runs shows as a toast: the game's own message of
    /// an item it gives always does, a Show Text by the signs before it and by what follows.
    /// </summary>
    /// <param name="running">The interpreter that runs, then the one that called its common event,
    /// and so on outward.</param>
    /// <returns>The answer.</returns>
    public static NoticeAnswer Of(IReadOnlyList<RunningCommands> running)
    {
        (IReadOnlyList<PageCommand> commands, int at) = running[0];
        PageCommand message = commands[at];
        if (ItemGains.Contains(message.Code))
        {
            return new NoticeAnswer(true, "the game tells an item it gives");
        }

        if (message.Code != SpeakerSheets.ShowText)
        {
            return new NoticeAnswer(false, $"command {message.Code} is no message");
        }

        PageMessage spoken = SpeakerSheets.Messages(commands.Skip(at)).First();
        if (spoken.Face.File.Length > 0 || Speakers.NamedIn(spoken.Text).Length > 0)
        {
            return new NoticeAnswer(false, null);
        }

        if (Sign(commands, at) is not string sign)
        {
            return new NoticeAnswer(false, "it tells no gain, heal or locked chest");
        }

        return Blocker(running) is int code
            ? new NoticeAnswer(false, $"{sign}, but command {code} follows it")
            : new NoticeAnswer(true, sign);
    }

    /// <summary>
    /// Tells what a message is about: the test of the chest's lock it stands under, else the nearest
    /// gain or sound before it, a heal by its command and its sound. After another sound, or after an
    /// item, which the game tells itself, the message is about something else.
    /// </summary>
    /// <param name="commands">The commands.</param>
    /// <param name="at">The message's place.</param>
    /// <returns>The sign, null for none.</returns>
    private static string? Sign(IReadOnlyList<PageCommand> commands, int at)
    {
        if (Holder(commands, at) is { Code: EventCodes.Branch } branch && branch.Number(0) == ScriptTest && branch.Text(1).Contains(LockTest, StringComparison.Ordinal))
        {
            return "a locked chest";
        }

        bool heals = false;
        bool healSounds = false;
        foreach (PageCommand command in Before(commands, at))
        {
            string sound = command.Code == PlaySound ? SoundOf(command) : "";
            if (ItemGains.Contains(command.Code))
            {
                return null;
            }

            if (Gains(command) || ItemSound().IsMatch(sound))
            {
                return "a gain";
            }

            heals |= command.Code == RecoverAll;
            healSounds |= HealSound().IsMatch(sound);
            if (heals && healSounds)
            {
                return "a full heal";
            }

            if (sound.Length > 0 && !healSounds)
            {
                return null;
            }
        }

        return null;
    }

    /// <summary>
    /// Finds the command that holds the branch a command stands in.
    /// </summary>
    /// <param name="commands">The commands.</param>
    /// <param name="at">The command's place.</param>
    /// <returns>The nearest command before it that lies in fewer branches, null for one in none.</returns>
    private static PageCommand? Holder(IReadOnlyList<PageCommand> commands, int at)
    {
        for (int place = at - 1; place >= 0; place--)
        {
            if (commands[place].Indent < commands[at].Indent)
            {
                return commands[place];
            }
        }

        return null;
    }

    /// <summary>
    /// Lists the commands that ran right before a message, the nearest first, up to the first that
    /// shows the player something else, such as the message before it; those in a branch that ended
    /// before it are left out, as they may not have run, and so are the other ways of its own branch.
    /// </summary>
    /// <param name="commands">The commands.</param>
    /// <param name="at">The message's place.</param>
    /// <returns>The commands.</returns>
    private static IEnumerable<PageCommand> Before(IReadOnlyList<PageCommand> commands, int at)
    {
        int indent = commands[at].Indent;
        bool otherWay = false;
        for (int place = at - 1; place >= 0; place--)
        {
            PageCommand command = commands[place];
            if (OtherWays.Contains(command.Code) && command.Indent < indent)
            {
                indent = command.Indent;
                otherWay = true;
            }

            otherWay &= command.Indent > indent || OtherWays.Contains(command.Code);
            if (otherWay || Rows.Contains(command.Code) || OtherWays.Contains(command.Code))
            {
                continue;
            }

            if (!Quiet.Contains(command.Code) && !Gains(command))
            {
                yield break;
            }

            if (command.Indent <= indent)
            {
                indent = command.Indent;
                yield return command;
            }
        }
    }

    /// <summary>
    /// Finds the first command after a message that would leave a toast behind: it waits for the
    /// message, or shows the player something to follow. Where the common event of the message ends,
    /// what called it runs on.
    /// </summary>
    /// <param name="running">The interpreters that run, see <see cref="Of"/>.</param>
    /// <returns>The command's code, null where the event ends with the message.</returns>
    private static int? Blocker(IReadOnlyList<RunningCommands> running)
    {
        foreach ((IReadOnlyList<PageCommand> commands, int at) in running)
        {
            int indent = commands[at].Indent;
            for (int place = at + 1; place < commands.Count; place++)
            {
                PageCommand command = commands[place];
                if (command.Indent < indent && OtherWays.Contains(command.Code))
                {
                    place = EndOfWays(commands, place);
                }
                else if (command.Code == ExitEvent && command.Indent <= indent)
                {
                    break;
                }
                else if (command.Code != ExitEvent && !Rows.Contains(command.Code) && !OtherWays.Contains(command.Code) && !Quiet.Contains(command.Code))
                {
                    return command.Code;
                }

                indent = Math.Min(indent, command.Indent);
            }
        }

        return null;
    }

    /// <summary>
    /// Finds the end of a branch or a choice whose other ways do not run.
    /// </summary>
    /// <param name="commands">The commands.</param>
    /// <param name="way">The place of the first way that does not run.</param>
    /// <returns>The place of the last command of the ways.</returns>
    private static int EndOfWays(IReadOnlyList<PageCommand> commands, int way)
    {
        int place = way;
        while (place + 1 < commands.Count && (commands[place + 1].Indent > commands[way].Indent || OtherWays.Contains(commands[place + 1].Code)))
        {
            place++;
        }

        return place;
    }

    /// <summary>
    /// Tells whether a command gives the party something the game does not tell itself: gold, a skill,
    /// or what a script adds.
    /// </summary>
    /// <param name="command">The command.</param>
    /// <returns>Whether it does.</returns>
    private static bool Gains(PageCommand command) => command.Code switch
    {
        ChangeGold => command.Number(0) == Adds,
        ChangeSkills => command.Number(2) == Adds,
        Script => GainScript().IsMatch(command.Text(0)),
        _ => false,
    };

    /// <summary>
    /// Tells the file of the sound a command plays.
    /// </summary>
    /// <param name="command">The command.</param>
    /// <returns>The file, "" for none.</returns>
    private static string SoundOf(PageCommand command) =>
        command.Parameters.Count > 0 && command.Parameters[0] is RubyHash sound && sound["@name"] is RubyString name ? name.Text : "";

    /// <summary>
    /// Matches the game's sounds of an item gained.
    /// </summary>
    /// <returns>The expression.</returns>
    [GeneratedRegex(@"^Item\d*$")]
    private static partial Regex ItemSound();

    /// <summary>
    /// Matches the game's sounds of a heal.
    /// </summary>
    /// <returns>The expression.</returns>
    [GeneratedRegex(@"^Heal\d*$")]
    private static partial Regex HealSound();

    /// <summary>
    /// Matches a script that gives the party an item or gold.
    /// </summary>
    /// <returns>The expression.</returns>
    [GeneratedRegex(@"\bgain_(?:item|gold)\b")]
    private static partial Regex GainScript();
}
