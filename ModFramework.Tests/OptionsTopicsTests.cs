//----------------------------------------------------------------
//  OptionsTopicsTests.cs
//
//  Changelog:
//      Paulinchen  2026-11-15: Judged R as the framework's and 1 as the game's in WASD, the WASD keys being those of its rows
//                            - Took a key from every row that holds it only as the warning is confirmed
//                            - Judged a key put back on its default against a bound key, and a later key against it
//                            - Held the keys of the Hotkeys page in the order given, each with the row that holds its key
//      Paulinchen  2026-11-14: Judged the keys of a key row by the WASD layout and by Classic
//                            - Judged a key by the layout a hotkey names
//                            - Judged the keys WASD gives a game button that Classic does not as the WASD keys
//      Paulinchen  2026-11-07: Used the bridge and the runtime under the framework's namespace
//                            - Judged confirm's Enter as one of the framework's own keys
//                            - Covered the cancel keys that leave a field of digits and one of letters
//                            - Judged V as the framework's once F1 binds it to cancel
//      Paulinchen  2026-11-05: Checked that Insert keeps the old key and Tab is refused as the framework's
//      Paulinchen  2026-11-04: Called the topics through the bridge in one flow of the Mod Config rows
//      Paulinchen  2026-10-30: Created
//
//----------------------------------------------------------------

using System.Linq;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Input;
using MGQParadox.ModFramework.Options;
using MGQParadox.ModFramework.Topics;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers the topics of the rows of Options > Mods as the scripts call them: their groups by mod,
/// the keys a key row takes and their names, and what a key pressed for a key row does.
/// </summary>
public sealed class OptionsTopicsTests
{
    /// <summary>
    /// Windows' code of V, which F1 binds to no button until the player does.
    /// </summary>
    private const int KeyV = 0x56;

    /// <summary>
    /// Asserts that rows group by the mod their names start with, an indented row joining the group
    /// above it, a row of no mod going to Global first and a group named again adding to its rows;
    /// that a key row takes the free keys and the game's, read by their names with no key as None;
    /// and that Escape and the numpad's 0 in either Num Lock state keep the old key, the game's keys
    /// and the framework's, confirm's Enter among them, are refused, a free key binds and a mouse
    /// button is no key; that V binds until F1 binds it to cancel, from then on it keeps the old key;
    /// and that X bound to cancel leaves a field of digits but types in a field of letters, where the
    /// numpad's 0 leaves.
    /// </summary>
    [Fact]
    public void KeyRows_GroupByModAndJudgeTheKeysPressed()
    {
        var ui = new UiContext();
        ButtonAssignment assignment = ButtonAssignment.Default;
        OptionsTopics.Register(ui.Context, () => assignment, () => assignment, () => ButtonAssignment.Wasd);
        var names = new RubyArray { "[EXP Overlord] Settings", "     -> Base EXP", "Battle Speed", "[Level Cap] Level Cap", "[EXP Overlord] Gold" };

        Assert.Equal(
            new RubyArray
            {
                new RubyArray { "Global", new RubyArray { new RubyArray { 2, "Battle Speed" } } },
                new RubyArray { "EXP Overlord", new RubyArray { new RubyArray { 0, "Settings" }, new RubyArray { 1, "     -> Base EXP" }, new RubyArray { 4, "Gold" } } },
                new RubyArray { "Level Cap", new RubyArray { new RubyArray { 3, "Level Cap" } } },
            },
            ui.Value(OptionsTopics.GroupsTopic, names));

        var bindable = ui.Value(OptionsTopics.BindableTopic).AsArray();

        Assert.Contains((RubyValue)0x54, bindable);
        Assert.DoesNotContain((RubyValue)0x01, bindable);
        Assert.Equal(new RubyArray { "F5", "Num 0", "Left Shift", "T", "None" }, ui.Value(OptionsTopics.NamesTopic, new RubyArray { 0x74, 0x60, 0xA0, 0x54, 0 }));

        Assert.Equal(
            new RubyArray { "keep", "keep", "keep", "game", "framework", "framework", "bind", "ignored" },
            new RubyArray(new[] { KeyNames.Escape, KeyNames.NumpadZero, KeyNames.Insert, 0x74, 0x0D, 0x09, 0x54, 0x01 }.Select(code => ui.Value(OptionsTopics.JudgeTopic, code))));

        RubyValue before = ui.Value(OptionsTopics.JudgeTopic, KeyV);
        assignment = ButtonAssignment.Read(FakeInput.Bound(ButtonAssignment.PadButtons + 8, 12), out _);
        Assert.Equal(((RubyValue)"bind", (RubyValue)"keep"), (before, ui.Value(OptionsTopics.JudgeTopic, KeyV)));

        var cancels = new RubyArray { KeyNames.Escape, KeyNames.NumpadZero, 0x58 };
        Assert.Equal(
            (new RubyArray { KeyNames.Escape, 0x58 }, new RubyArray { KeyNames.Escape, KeyNames.NumpadZero }),
            (ui.Value(OptionsTopics.LeaveFieldTopic, new RubyArray { "0", cancels }), ui.Value(OptionsTopics.LeaveFieldTopic, new RubyArray { RubyNil.Value, cancels })));
    }

    /// <summary>
    /// Asserts that a key row judges a key by the layout in use: in WASD W, A and E are the WASD
    /// keys, R the framework's, 1 and Shift the game's, Z and X bind and Esc keeps the old key; in Classic W is
    /// the framework's, A the game's, X keeps the old key and E, R and 1 bind; F7 and F9 bind in both
    /// while F5 stays the game's. A hotkey that asks for one layout by name gets that layout's
    /// verdict whichever is in use: E binds in Classic while WASD is in use.
    /// </summary>
    [Fact]
    public void KeyRows_JudgeTheKeysOfTheLayoutInUse()
    {
        var ui = new UiContext();
        ButtonAssignment layout = ButtonAssignment.Wasd;
        OptionsTopics.Register(ui.Context, () => layout, () => ButtonAssignment.Default, () => ButtonAssignment.Wasd);
        int[] codes = [0x57, 0x41, 0x45, 0x52, 0x31, 0xA0, 0x5A, 0x58, KeyNames.Escape, 0x76, 0x78, 0x74];
        RubyArray Judged() => new(codes.Select(code => ui.Value(OptionsTopics.JudgeTopic, code)));

        Assert.Equal(new RubyArray { "wasd", "wasd", "wasd", "framework", "game", "game", "bind", "bind", "keep", "bind", "bind", "game" }, Judged());
        Assert.Equal(((RubyValue)"bind", (RubyValue)"wasd"),
            (ui.Value(OptionsTopics.JudgeTopic, new RubyArray { 0x45, OptionsTopics.ClassicName }), ui.Value(OptionsTopics.JudgeTopic, new RubyArray { 0x45, InputModel.WasdName })));
        layout = ButtonAssignment.Default;
        Assert.Equal(new RubyArray { "framework", "game", "bind", "bind", "bind", "game", "framework", "keep", "keep", "bind", "bind", "game" }, Judged());
    }

    /// <summary>
    /// Asserts that the Hotkeys page takes a key only as the player confirms the warning: 8 on Pocket
    /// Castle is held by a skills hotkey's saved 8, and taking it holds the skills hotkey's loss
    /// before Pocket Castle's 8; an equip hotkey's 8 then meets Pocket Castle's held 8, not the skills
    /// hotkey, as two menu screens never show at once. A free 9 on Next Party is held alone, and World
    /// Map taking it drops Next Party's change, as Next Party has no key saved. A bound key takes a
    /// key two defaults share from both; dropping every change tells how many there were.
    /// </summary>
    [Fact]
    public void HotkeysPage_TakesAKeyFromEveryRowThatHoldsItOnlyAsConfirmed()
    {
        var ui = new UiContext();
        OptionsTopics.Register(ui.Context, () => ButtonAssignment.Default, () => ButtonAssignment.Default, () => ButtonAssignment.Wasd);
        RubyArray rows = Rows(("world_map", 0x37), ("pocket_castle", 0), ("next_party", 0), ("chat", 0x54));
        rows.Add(new RubyArray { "skills", 0x38, "Skills", true });
        rows.Add(new RubyArray { "equip", 0, "Equip", true });
        rows.Add(new RubyArray { "map_open", 0x4C, RubyNil.Value, false });
        rows.Add(new RubyArray { "party_print", 0x4C, RubyNil.Value, false });
        RubyValue Holders(string id, int code) => ui.Value(OptionsTopics.HoldersTopic, new RubyArray { id, code, "bound", rows });
        RubyValue Take(string id, int code) => ui.Value(OptionsTopics.TakeTopic, new RubyArray { id, code, "bound", false, rows });

        Assert.Equal(new RubyArray { "skills" }, Holders("pocket_castle", 0x38));
        Assert.Equal(new RubyArray(), ui.Value(OptionsTopics.HeldTopic));
        Assert.Equal(new RubyArray { "skills" }, Take("pocket_castle", 0x38));
        Assert.Equal(new RubyArray { "pocket_castle" }, Holders("equip", 0x38));

        Assert.Equal(new RubyArray(), Holders("next_party", 0x39));
        ui.Value(OptionsTopics.HoldTopic, new RubyArray { "next_party", 0x39, "bound" });
        Assert.Equal(new RubyArray { "next_party" }, Take("world_map", 0x39));
        Assert.Equal(new RubyArray { "map_open", "party_print" }, Take("chat", 0x4C));

        Assert.Equal(
            new RubyArray
            {
                new RubyArray { "skills", 0, "none", "pocket_castle" },
                new RubyArray { "pocket_castle", 0x38, "bound", RubyNil.Value },
                new RubyArray { "world_map", 0x39, "bound", RubyNil.Value },
                new RubyArray { "map_open", 0, "none", "chat" },
                new RubyArray { "party_print", 0, "none", "chat" },
                new RubyArray { "chat", 0x4C, "bound", RubyNil.Value },
            },
            ui.Value(OptionsTopics.HeldTopic));
        Assert.Equal((RubyValue)6, ui.Value(OptionsTopics.DropTopic));
        Assert.Equal(new RubyArray(), ui.Value(OptionsTopics.HeldTopic));
    }

    /// <summary>
    /// Asserts that a row put back on its default meets a bound key by the holder rule (a
    /// regression): Dash back on its default T is held by Chat's bound T and takes it once confirmed,
    /// while a game hotkey back on its buttons holds no key and two defaults share a key, as World
    /// Map back on its default L beside Map Open's default L. Chat given its saved T again takes it
    /// back from Dash's held default and drops its own change, so Dash keeps the loss.
    /// </summary>
    [Fact]
    public void HotkeysPage_JudgesARowBackOnItsDefaultByTheHolderRule()
    {
        var ui = new UiContext();
        OptionsTopics.Register(ui.Context, () => ButtonAssignment.Default, () => ButtonAssignment.Default, () => ButtonAssignment.Wasd);
        RubyArray rows = Rows(("chat", 0x54), ("dash", 0x51), ("world_map", 0x51));
        rows.Add(new RubyArray { "map_open", 0x4C, RubyNil.Value, false });
        rows.Add(new RubyArray { "equip", 0, "Equip", true });
        RubyValue Holders(string id, int code, string claim) => ui.Value(OptionsTopics.HoldersTopic, new RubyArray { id, code, claim, rows });

        Assert.Equal(
            (new RubyArray { "chat" }, new RubyArray(), new RubyArray()),
            (Holders("dash", 0x54, "default"), Holders("equip", 0x54, "none"), Holders("world_map", 0x4C, "default")));
        ui.Value(OptionsTopics.TakeTopic, new RubyArray { "dash", 0x54, "default", false, rows });
        Assert.Equal(new RubyArray { "dash" }, ui.Value(OptionsTopics.TakeTopic, new RubyArray { "chat", 0x54, "bound", true, rows }));
        Assert.Equal(new RubyArray { new RubyArray { "dash", 0, "none", "chat" } }, ui.Value(OptionsTopics.HeldTopic));
    }

    /// <summary>
    /// Writes key rows of the Hotkeys page that are no game hotkey of a menu screen, each on a key the
    /// player bound.
    /// </summary>
    /// <param name="rows">Each row's key and saved code.</param>
    /// <returns>The rows as the scripts send them.</returns>
    private static RubyArray Rows(params (string Id, int Saved)[] rows) => new(rows.Select(row => (RubyValue)new RubyArray { row.Id, row.Saved, RubyNil.Value, true }));
}
