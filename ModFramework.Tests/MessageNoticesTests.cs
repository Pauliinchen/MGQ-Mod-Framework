//----------------------------------------------------------------
//  MessageNoticesTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-23: Created
//
//----------------------------------------------------------------

using System;
using System.Linq;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Topics;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers which messages of the game's events show as a toast, on pages as the game writes them, and
/// what the toast shows.
/// </summary>
public sealed class MessageNoticesTests
{
    /// <summary>
    /// Asserts that a chest tells its item and its lock in toasts: the item the game tells itself, and
    /// the lock's line, after which the event ends though the commands that open the chest follow it.
    /// </summary>
    [Fact]
    public void Chest_TellsItsItemAndItsLockInToasts()
    {
        RubyValue[] chest =
        [
            Command(111, 0, 12, "unlock_level < 1"), .. Say(1, "", "The chest is locked..."), Command(115, 1), Command(0, 1), Command(412, 0),
            Sound("Chest"), Command(205, 0, 0, RubyNil.Value), Command(123, 0, "A", 0), Sound("Item1"), Command(126, 0, 5, 0, 0, 1), Command(0, 0),
        ];

        Assert.Equal((true, "a locked chest"), Ask((chest, 1)));
        Assert.Equal((true, "the game tells an item it gives"), Ask((chest, 10)));
    }

    /// <summary>
    /// Asserts that a full heal shows as a toast where the event ends with it, and keeps its box where
    /// more talk follows; and that gold and a heal told in a common event wait for what called it.
    /// </summary>
    [Fact]
    public void HealAndGold_AreToastsOnlyWhereNothingWaitsForThem()
    {
        RubyValue[] heal = [Command(314, 0, 0, 0), Command(224, 0), Sound("Heal7"), .. Say(0, "", "The party's HP and MP have been fully restored!")];
        RubyValue[] gold = [Sound("Chest"), Command(125, 0, 0, 0, 500), .. Say(0, "", "500\\G obtained!"), Command(121, 0, 9, 9, 0)];
        RubyValue[] talk = Say(0, "", @"\n<Hans>Sleep well!");

        Assert.Equal((true, "a full heal"), Ask(([.. heal, Command(230, 0, 20), Command(0, 0)], 3)));
        Assert.Equal((false, "a full heal, but command 101 follows it"), Ask(([.. heal, Command(230, 0, 20), .. talk], 3)));
        Assert.Equal((true, "a gain"), Ask(([.. gold, Command(0, 0)], 2)));
        Assert.Equal((false, "a gain, but command 101 follows it"), Ask(([.. gold, .. talk], 2)));

        RubyValue[] call = [Command(117, 0, 24)];
        Assert.Equal((true, "a full heal"), Ask((heal, 3), ([.. call, Command(0, 0)], 0)));
        Assert.Equal((false, "a full heal, but command 101 follows it"), Ask((heal, 3), ([.. call, .. talk], 0)));
    }

    /// <summary>
    /// Asserts that what the player should stop for keeps its box: a mimic before its battle, a line
    /// after an item the game told itself, a figure that left, a line in the way of a branch that gives
    /// nothing, and a line someone speaks after a gain.
    /// </summary>
    [Fact]
    public void OtherMessages_KeepTheirBox()
    {
        RubyValue[] item = [Sound("Item1"), Command(126, 0, 5, 0, 0, 1)];

        Assert.Equal((false, "it tells no gain, heal or locked chest"), Ask(([Sound("Chest"), .. Say(0, "", "The chest was a mimic!"), Command(301, 0, 0, 7)], 1)));
        Assert.Equal((false, "it tells no gain, heal or locked chest"), Ask(([.. item, .. Say(0, "", "It might be useful somewhere."), Command(0, 0)], 2)));
        Assert.Equal((false, "it tells no gain, heal or locked chest"), Ask(([.. item, Sound("mon_dassyutu"), .. Say(0, "", "The fairy got away safely!"), Command(0, 0)], 3)));
        RubyValue[] ways = [Command(111, 0, 0, 5, 0), Command(125, 1, 0, 0, 500), Command(0, 1), Command(411, 0), .. Say(1, "", "Nothing here."), Command(0, 1), Command(412, 0)];
        Assert.Equal((false, "it tells no gain, heal or locked chest"), Ask((ways, 4)));
        Assert.Equal((false, null), Ask(([Sound("Item1"), .. Say(0, "", @"\n<Hans>Take this!"), Command(0, 0)], 1)));
        Assert.Equal((false, null), Ask(([Sound("Item1"), .. Say(0, "hans_fc1", "Take this!"), Command(0, 0)], 1)));
    }

    /// <summary>
    /// Asserts that a toast gets the text without the game's codes on one line and its first icon.
    /// </summary>
    [Fact]
    public void Text_LosesItsCodesAndKeepsItsFirstIcon()
    {
        UiContext ui = Context();

        RubyArray skill = ui.Value(MessageTopics.NoticeTextTopic, "Rigeo learned\n\u001bI[99]\u001bC[1]Hell Cry\u001bC[0]!\u001b|").AsArray();
        RubyArray item = ui.Value(MessageTopics.NoticeTextTopic, " 1\u001bC[2]\u001bI[4107]Prism Rapier\u001bCC obtained!").AsArray();
        RubyArray gold = ui.Value(MessageTopics.NoticeTextTopic, "\u001bI[0]500G obtained!").AsArray();

        Assert.Equal(("Rigeo learned Hell Cry!", 99), (skill[0].AsText(), skill[1].AsInt()));
        Assert.Equal(("1 Prism Rapier obtained!", 4107), (item[0].AsText(), item[1].AsInt()));
        Assert.Equal("500G obtained!", gold[0].AsText());
        Assert.True(gold[1].IsNil);
    }

    /// <summary>
    /// Asks whether a message is a toast as the scripts do.
    /// </summary>
    /// <param name="running">The interpreters that run, each its commands and the place of the one that runs.</param>
    /// <returns>The answer: whether it is, and why.</returns>
    private static (bool Toast, string? Why) Ask(params (RubyValue[] Commands, int At)[] running)
    {
        var request = new RubyArray();
        foreach ((RubyValue[] commands, int at) in running)
        {
            var list = new RubyArray();
            foreach (RubyValue command in commands)
            {
                list.Add(command);
            }

            request.Add(new RubyArray { RubyString.Binary(RubyMarshal.Write(list)), at });
        }

        RubyArray answer = Context().Value(MessageTopics.NoticeTopic, request).AsArray();
        return (answer[0].AsBool(), answer[1].IsNil ? null : answer[1].AsText());
    }

    /// <summary>
    /// Makes a context with the messages' topics.
    /// </summary>
    /// <returns>The context.</returns>
    private static UiContext Context()
    {
        var ui = new UiContext();
        MessageTopics.Register(ui.Context, AppContext.BaseDirectory);
        return ui;
    }

    /// <summary>
    /// Makes an event command.
    /// </summary>
    /// <param name="code">Its code.</param>
    /// <param name="indent">How many branches it lies in.</param>
    /// <param name="parameters">Its parameters.</param>
    /// <returns>The command.</returns>
    private static RubyValue Command(int code, int indent, params RubyValue[] parameters)
    {
        var values = new RubyArray();
        foreach (RubyValue parameter in parameters)
        {
            values.Add(parameter);
        }

        return new RubyHash { { "@code", code }, { "@indent", indent }, { "@parameters", values } };
    }

    /// <summary>
    /// Makes a Show Text of one row.
    /// </summary>
    /// <param name="indent">How many branches it lies in.</param>
    /// <param name="face">Its face file, "" for none.</param>
    /// <param name="row">The row.</param>
    /// <returns>Its commands.</returns>
    private static RubyValue[] Say(int indent, string face, string row) => [Command(101, indent, face, 0, 0, 2), Command(401, indent, row)];

    /// <summary>
    /// Makes a command that plays a sound.
    /// </summary>
    /// <param name="file">The sound's file.</param>
    /// <returns>The command.</returns>
    private static RubyValue Sound(string file) => Command(250, 0, new RubyHash { { "@name", file }, { "@volume", 80 }, { "@pitch", 100 } });
}
