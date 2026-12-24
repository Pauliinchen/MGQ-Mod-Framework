//----------------------------------------------------------------
//  TreeKeysTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-24: Checked that the key that wakes a resting field types once whenever its character comes
//                            - Checked that a key pressed as the game's window comes to the front loses no letter typed after it
//                            - Told a window of the UI layer that it holds the buttons where a test builds one that takes the focus
//      Paulinchen  2026-11-17: Checked that a text field reached by Tab, an arrow or the d-pad waits for typing and waits again once Enter ended it
//      Paulinchen  2026-11-15: Named the Game Hotkeys by their fixed actions
//                            - Checked that a typing text field takes confirm as the gamepad's only while the plugged pad holds it
//                            - Checked that a tap whose key message comes a frame late types
//                            - Checked that in WASD the letters W, A, S and D type into a text field without moving the caret or the focus
//                            - Checked that a Game Hotkey's key presses a part's extra button and steps its page
//                            - Checked that a bound Game Hotkey leaves the button's keyboard key quiet and a gamepad's press counting
//      Paulinchen  2026-11-14: Checked that in WASD a text field reached by S waits for typing and that 1 stays with a part that reads digits
//      Paulinchen  2026-11-11: Checked that the numpad's digits type into a text field without moving the caret, a number or the focus
//                            - Checked that a typing text field takes a key tap the poll missed as the keyboard's
//      Paulinchen  2026-11-09: Checked that a gamepad's shoulder passes tabs that show a single tab on to the window's page
//      Paulinchen  2026-11-07: Used the bridge and the runtime under the framework's namespace
//      Paulinchen  2026-11-06: Checked that the tabs the arrows step pass over a reading pane only the jump key reaches
//                            - Checked that Page Down on a list scrolls the reading pane beside it, which takes the focus itself
//                            - Kept of the tabs that were one key stop only that Tab and R step tabs while nothing above holds the keys
//      Paulinchen  2026-11-05: Checked that Page Down tells a list that shows a page of its rows at a time to turn it
//      Paulinchen  2026-11-04: Created
//
//----------------------------------------------------------------

using System.Collections.Generic;
using System.Linq;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Input;
using MGQParadox.ModFramework.Ui;
using MGQParadox.ModFramework.Ui.Text;
using MGQParadox.ModFramework.Ui.Tree;
using static MGQParadox.ModFramework.Tests.TreeHarness;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers the keys of the component tree beyond the arrows: tabs stepped by Tab, the shoulders and
/// the arrows, the shoulders and page keys reaching the root's page, tabs that are one key stop, the
/// keys a text field claims and those the tree takes from the hotkeys, a key tap a typing field
/// tells from a gamepad, the numpad's digits a field types, the hotkeys parts declare, and the game's extra buttons.
/// </summary>
public sealed class TreeKeysTests
{
    /// <summary>Windows' code of the keyboard's C, the tests' hotkey.</summary>
    private const int CKey = 0x43;

    /// <summary>Windows' code of the keyboard's S, the game's Y button.</summary>
    private const int SKey = 0x53;

    /// <summary>Windows' code of the keyboard's D, the game's Z button.</summary>
    private const int DKey = 0x44;

    /// <summary>Windows' code of Shift, the game's A button.</summary>
    private const int ShiftKey = 0x10;

    /// <summary>Windows' code of the left Alt.</summary>
    private const int LeftAlt = 0xA4;

    /// <summary>Windows' code of the numpad's 4, the game's LEFT.</summary>
    private const int NumpadFour = 0x64;

    /// <summary>Windows' code of the numpad's 5, no direction.</summary>
    private const int NumpadFive = 0x65;

    /// <summary>Windows' code of the numpad's 6, the game's RIGHT.</summary>
    private const int NumpadSix = 0x66;

    /// <summary>Windows' code of the numpad's 8, the game's UP.</summary>
    private const int NumpadEight = 0x68;

    /// <summary>
    /// The tree run tick by tick.
    /// </summary>
    private readonly TreeHarness _tree = new();

    /// <summary>
    /// Asserts that tabs set to step by Tab step by Tab and Shift+Tab in place of moving the focus,
    /// also while a text field types, and the focus moves again once they hide; that tabs set to step
    /// by a gamepad's shoulders step by its L and R, also while a field types, but not by the
    /// keyboard's Q; that tabs taking the shoulders step by L and R while a list has the focus, which
    /// Page Down still pages; that tabs the arrows step take LEFT and RIGHT where the focus has no use
    /// for them, past a reading pane beside the list that only the jump key reaches; and that in the new UI layer Tab steps the tabs nearest the focus without the scripts
    /// asking, and in a window without tabs goes into the first text field and back.
    /// </summary>
    [Fact]
    public void Tabs_StepByTabTheShouldersOrTheArrows()
    {
        _tree.Frame(Adds(
            Node(1, null, "window"),
            Node(2, 1, "list", ("rows", 20), ("index", 0), Measured(100, 72)),
            Node(3, 1, "tabs", ("tab_key", true), ("shoulder", true)),
            Node(4, 1, "button", Measured(40, 20)),
            Node(5, 1, "text_field", Measured(100, 24))));
        _tree.Frame(new RubyHash { { "focus", 2 } });
        Assert.Equal(["3 step 1"], Events(_tree.Key(ComponentTree.TabKey)));
        _tree.Input.Down.Add(ComponentTree.ShiftKey);
        _tree.Frame();
        Assert.Equal(["3 step -1"], Events(_tree.Key(ComponentTree.TabKey)));
        _tree.Input.Down.Clear();
        List<string> stepped = Events(_tree.Repeat(UiButton.R));
        Assert.Contains("3 step 1", stepped);
        Assert.DoesNotContain(stepped, text => text.StartsWith("2 change", System.StringComparison.Ordinal));
        _tree.Input.Down.Add(ComponentTree.PageDownKey);
        List<string> paged = Events(_tree.Repeat(UiButton.R));
        _tree.Input.Down.Clear();
        Assert.Contains("2 change 3", paged);
        Assert.DoesNotContain("3 step 1", paged);
        _tree.Frame(new RubyHash { { "focus", 5 } });
        Assert.Equal(["3 step 1"], Events(_tree.Key(ComponentTree.TabKey)));
        _tree.Frame(Set(3, "visible", false));
        _tree.Frame(new RubyHash { { "focus", 2 } });
        Assert.Equal(4, Focus(_tree.Key(ComponentTree.TabKey)));

        var pad = new TreeHarness();
        pad.Frame(Adds(
            Node(1, null, "box"),
            Node(2, 1, "tabs", ("pad_shoulders", true)),
            Node(3, 1, "text_field", Measured(100, 24)),
            Node(4, 1, "list", ("rows", 20), ("index", 0), ("shoulder_pages", false), Measured(100, 72))));
        pad.Frame(new RubyHash { { "focus", 3 } });
        Assert.Equal(["2 step 1"], Events(pad.PadPress(UiButton.R)));
        pad.Frame(new RubyHash { { "focus", 4 } });
        Assert.Equal(["2 step -1"], Events(pad.PadPress(UiButton.L)));
        Assert.DoesNotContain("2 step -1", Events(pad.Key(ComponentTree.QKey, Triggered(UiButton.L) | Repeated(UiButton.L))));

        var arrows = new TreeHarness();
        arrows.Frame(Adds(
            Node(1, null, "window"),
            Node(2, 1, "tabs", ("arrows", true)),
            Node(3, 1, "box", ("layout", "row")),
            Node(4, 3, "list", ("rows", 3), ("index", 0)),
            Node(5, 3, "box", ("scroll", true), ("focusable", true), ("jump_only", true))));
        arrows.Frame(new RubyHash { { "focus", 4 } });
        Assert.Contains("2 step 1", Events(arrows.Repeat(UiButton.Right)));
        Assert.Contains("2 step -1", Events(arrows.Repeat(UiButton.Left)));

        var layer = new TreeHarness();
        layer.Frame(Adds(Node(1, null, "window", ("layer", true)), Node(2, 1, "tabs"), Node(3, 1, "button", Measured(40, 20))));
        Assert.Equal(["2 step 1"], Events(layer.Press(key: ComponentTree.TabKey)));
        var field = new TreeHarness();
        field.Frame(Adds(
            Node(1, null, "window", ("layer", true)),
            Node(2, 1, "button", Measured(40, 20)),
            Node(3, 1, "button", Measured(40, 20)),
            Node(4, 1, "text_field", Measured(100, 24))));
        field.Frame(new RubyHash { { "focus", 3 } });
        Assert.Contains("4 focus rest", Events(field.Press(key: ComponentTree.TabKey)));
        Assert.Contains("3 focus", Events(field.Press(key: ComponentTree.TabKey)));
    }

    /// <summary>
    /// Asserts that a text field the focus reaches by an arrow or a gamepad's d-pad waits for typing,
    /// the arrows walking on past it; that confirm starts its typing; that once Enter ended the
    /// typing it waits again, so the arrows walk on; and that a field the scripts move the focus
    /// to, as a window opening ready to type does, types at once.
    /// </summary>
    [Fact]
    public void TextField_ReachedByAnArrowWaitsForConfirm()
    {
        int down = Triggered(UiButton.Down) | Repeated(UiButton.Down);
        _tree.Frame(Adds(
            Node(1, null, "window", ("layer", true)),
            Node(2, 1, "button", Measured(40, 20)),
            Node(3, 1, "text_field", Measured(100, 24)),
            Node(4, 1, "button", Measured(40, 20))));
        _tree.Frame(new RubyHash { { "focus", 2 } });

        Assert.Contains("3 focus rest", Events(_tree.Key(ComponentTree.DownKey, down)));
        Assert.Contains("4 focus", Events(_tree.Key(ComponentTree.DownKey, down)));
        Assert.Contains("3 focus rest", Events(_tree.PadPress(UiButton.Up)));
        Assert.Equal(["3 click"], Events(_tree.Press(UiButton.Confirm)));
        _tree.Frame(Set(3, "typing", true));
        _tree.Frame(Set(3, "typing", false));
        Assert.Contains("4 focus", Events(_tree.Key(ComponentTree.DownKey, down)));

        _tree.Frame(new RubyHash { { "focus", 2 } });
        Assert.Contains("3 focus", Events(_tree.Frame(new RubyHash { { "focus", 3 } })));
    }

    /// <summary>
    /// Asserts that the game's L and R a focused list does not page reach its root as page once per
    /// press, telling the gamepad from the keyboard's Q, while tabs a gamepad steps keep the pad's;
    /// and that in the new UI layer the keyboard's Q reaches the nearest part with a page from the
    /// focus upward without stepping the tabs or paging the list, Page Down pages the list or tells a
    /// list that shows a page of its rows at a time page_step, and a gamepad's shoulder steps the tabs
    /// in view, else the window's page, also past tabs that show a single tab, unless the window keeps
    /// the shoulders for its tabs.
    /// </summary>
    [Fact]
    public void Shoulders_PageTheRootWhereNoTabsTakeThem()
    {
        _tree.Frame(Adds(Node(1, null, "window"), Node(2, 1, "list", ("rows", 20), ("index", 0), ("shoulder_pages", false), Measured(100, 72))));
        _tree.Frame(new RubyHash { { "focus", 2 } });
        Assert.Equal(["1 page 1 true"], Events(_tree.PadPress(UiButton.R)));
        Assert.Empty(Events(_tree.Repeat(UiButton.R)));
        Assert.Equal(["1 page -1 false"], Events(_tree.Key(ComponentTree.QKey, Triggered(UiButton.L) | Repeated(UiButton.L))));
        _tree.Frame(Adds(Node(3, 1, "tabs", ("pad_shoulders", true))));
        Assert.Equal(["3 step 1"], Events(_tree.PadPress(UiButton.R)));

        var page = new TreeHarness();
        page.Frame(Adds(
            Node(1, null, "window", ("layer", true), ("captures", true), ("pages", true)),
            Node(2, 1, "tabs"),
            Node(3, 1, "stack", ("pages", true)),
            Node(4, 3, "list", ("rows", 20), ("index", 0), Measured(100, 72))));
        Assert.Equal(["3 page -1 false"], Events(page.Press(UiButton.L, ComponentTree.QKey)));
        Assert.Equal(["4 change 3"], Events(page.Press(UiButton.R, ComponentTree.PageDownKey)));
        page.Frame(Set(4, "own_pages", true));
        Assert.Equal(["4 page_step 1"], Events(page.Press(UiButton.R, ComponentTree.PageDownKey)));

        var pad = new TreeHarness();
        pad.Frame(Adds(
            Node(1, null, "window", ("layer", true), ("pages", true)),
            Node(2, 1, "tabs"),
            Node(3, 1, "button", Measured(40, 20))));
        Assert.Equal(["2 step 1"], Events(pad.PadPress(UiButton.R)));
        pad.Frame(Set(2, "tabs_shown", 1));
        Assert.Equal(["1 page 1 true"], Events(pad.PadPress(UiButton.R)));
        pad.Frame(Set(2, "tabs_shown", 2));
        Assert.Equal(["2 step 1"], Events(pad.PadPress(UiButton.R)));
        pad.Frame(Set(2, "visible", false));
        Assert.Equal(["1 page 1 true"], Events(pad.PadPress(UiButton.R)));
        pad.Frame(Set(1, "shoulders", "tabs"));
        Assert.Empty(Events(pad.PadPress(UiButton.R)));
    }

    /// <summary>
    /// Asserts that Tab and a gamepad's R step the tabs nearest the focus in their page, and that
    /// neither steps them while a modal cover above their window holds the keys, as a hotkey row
    /// waiting for its key does.
    /// </summary>
    [Fact]
    public void Tabs_StepOnlyWhileNothingHoldsTheKeysAboveThem()
    {
        _tree.Frame(Adds(
            Node(1, null, "window"),
            Node(2, 1, "tabs", ("tab_key", true), ("pad_shoulders", true)),
            Node(3, 2, "stack", ("layout", "row")),
            Node(4, 3, "button", Measured(40, 20), ("focusable", false)),
            Node(5, 3, "button", Measured(40, 20), ("focusable", false)),
            Node(6, 2, "stack", ("tab_page", true)),
            Node(7, 6, "list", ("rows", 3), ("index", 0), Measured(100, 72))));
        _tree.Frame(new RubyHash { { "focus", 7 } });
        Assert.Contains("2 step 1", Events(_tree.Key(ComponentTree.TabKey)));
        Assert.Contains("2 step 1", Events(_tree.PadPress(UiButton.R)));

        _tree.Frame(Adds(Node(20, null, "box", ("modal", true), ("z", 500), ("size", Pair(1, 1)))));
        Assert.DoesNotContain(Events(_tree.Key(ComponentTree.TabKey)), text => text.StartsWith("2 step", System.StringComparison.Ordinal));
        Assert.DoesNotContain(Events(_tree.PadPress(UiButton.R)), text => text.StartsWith("2 step", System.StringComparison.Ordinal));
    }

    /// <summary>
    /// Asserts the keys the tree takes from the hotkeys and those it leaves to a focused text field:
    /// Tab moves the focus in a window and counts as taken, but leaves a floating box alone; a field
    /// that claims Tab is told of it, the key still taken; Enter, which the game reads as confirm,
    /// clicks the focused button once with the confirm sound unless the button is quiet; a gamepad's
    /// DOWN reaches a field that claims the arrow keys as DOWN and leaves one that does not; and a key
    /// a field claims with Alt is told only while the left Alt is held.
    /// </summary>
    [Fact]
    public void Keys_GoToTheFocusedFieldOrMoveTheFocus()
    {
        _tree.Frame(Adds(Node(1, null, "box"), Node(2, 1, "button", Measured(40, 20)), Node(3, 1, "button", Measured(40, 20))));
        _tree.Frame(new RubyHash { { "focus", 2 } });
        RubyHash floating = _tree.Key(ComponentTree.TabKey);
        Assert.Empty(Events(floating));
        Assert.True(floating["taken"].IsNil);
        _tree.Frame(Adds(Node(4, null, "window"), Node(5, 4, "button", Measured(40, 20)), Node(6, 4, "button", Measured(40, 20), ("quiet", true))));
        RubyHash moved = _tree.Key(ComponentTree.TabKey);
        Assert.Equal(["5 blur", "6 focus"], Events(moved));
        Assert.Equal(new RubyArray { ComponentTree.TabKey }, moved["taken"]);
        RubyHash quiet = _tree.Key(ComponentTree.EnterKey, Triggered(UiButton.Confirm));
        Assert.Equal(["6 click"], Events(quiet));
        Assert.True(quiet["cues"].IsNil);
        _tree.Frame(new RubyHash { { "focus", 5 } });
        RubyHash entered = _tree.Key(ComponentTree.EnterKey, Triggered(UiButton.Confirm));
        Assert.Equal(["5 click"], Events(entered));
        Assert.Equal(["ok"], Cues(entered));

        var fields = new TreeHarness();
        fields.Frame(Adds(
            Node(1, null, "window"),
            Node(2, 1, "text_field", Measured(100, 24), ("keys", new RubyArray { ComponentTree.TabKey, ComponentTree.UpKey, ComponentTree.DownKey })),
            Node(3, 1, "text_field", Measured(100, 24), ("keys", new RubyArray { ComponentTree.UpKey | Ui.Tree.Node.AltFlag })),
            Node(4, 1, "button", Measured(40, 20))));
        fields.Frame(new RubyHash { { "focus", 2 } });
        RubyHash claimed = fields.Key(ComponentTree.TabKey);
        Assert.Equal(["2 key 9"], Events(claimed));
        Assert.Equal(new RubyArray { ComponentTree.TabKey }, claimed["taken"]);
        Assert.Equal(["2 key 40"], Events(fields.PadRepeat(UiButton.Down)));
        fields.Frame(new RubyHash { { "focus", 3 } });
        Assert.DoesNotContain("3 key 294", Events(fields.Key(ComponentTree.UpKey)));
        fields.Frame(new RubyHash { { "focus", 3 } });
        fields.Input.Down.Add(LeftAlt);
        fields.Frame();
        Assert.Contains("3 key 294", Events(fields.Key(ComponentTree.UpKey)));
        fields.Input.Down.Clear();
        fields.Frame();
        Assert.Equal(4, Focus(fields.PadRepeat(UiButton.Down)));
    }

    /// <summary>
    /// Asserts that a typing text field of the new UI layer takes a key tap the key poll missed as
    /// the keyboard's, as in a chat line sent at its first space: a tapped Space with the game's
    /// confirm, a tapped X with its cancel and a tapped Q with its L only type, also when the key
    /// message comes a frame after the game read the key (a chat line once went at its second space
    /// that way), while a tapped Escape still stops the typing; a gamepad's confirm submits, its L
    /// steps the tabs and its cancel stops the typing, each in the frame it goes down.
    /// </summary>
    [Fact]
    public void TypingField_TakesAKeyTapThePollMissedAsTheKeyboards()
    {
        var chat = new TreeHarness(new FakeTyping());
        chat.Frame(Adds(
            Node(1, null, "window", ("layer", true)),
            Node(2, 1, "tabs"),
            Node(3, 1, "text_field", Measured(100, 24))));
        chat.Frame(new RubyHash { { "focus", 3 } });

        Assert.Empty(Events(chat.Tap(ComponentTree.SpaceKey, Triggered(UiButton.Confirm))));
        Assert.Empty(Events(chat.Tap(ComponentTree.XKey, Triggered(UiButton.Cancel))));
        Assert.Empty(Events(chat.Tap(ComponentTree.QKey, Triggered(UiButton.L))));
        Assert.Empty(Events(chat.TapMessagedLate(ComponentTree.SpaceKey, Triggered(UiButton.Confirm))));
        Assert.Empty(Events(chat.TapMessagedLate(ComponentTree.XKey, Triggered(UiButton.Cancel))));
        Assert.Equal(["3 submit"], Events(chat.PadPress(UiButton.Confirm)));
        Assert.Equal(["2 step -1"], Events(chat.PadPress(UiButton.L)));
        Assert.Equal(["3 rest"], Events(chat.Tap(ComponentTree.EscapeKey, Triggered(UiButton.Cancel))));
        chat.Frame(Set(3, "typing", true));
        Assert.Equal(["3 rest"], Events(chat.PadPress(UiButton.Cancel)));
    }

    /// <summary>
    /// Asserts that a typing text field takes the game's confirm as the keyboard's unless the plugged
    /// gamepad holds the button bound to it, whatever came of the key messages: with no pad plugged
    /// in, and with a pad plugged in and idle, a confirm no key held or messaged only types (a chat
    /// line once went at a space whose message came later than any reach of them), and a real pad
    /// confirm submits in the frame it goes down.
    /// </summary>
    [Fact]
    public void TypingField_TakesConfirmAsTheGamepadsOnlyWhileThePadHoldsIt()
    {
        var chat = new TreeHarness(new FakeTyping());
        chat.Frame(Adds(
            Node(1, null, "window", ("layer", true)),
            Node(2, 1, "text_field", Measured(100, 24))));
        chat.Frame(new RubyHash { { "focus", 2 } });

        chat.Input.Pad = PadState.None;
        Assert.Empty(Events(chat.Frame(buttons: Triggered(UiButton.Confirm))));
        chat.Input.Pad = PadState.Idle;
        Assert.Empty(Events(chat.Frame(buttons: Triggered(UiButton.Confirm))));
        Assert.Equal(["2 submit"], Events(chat.PadPress(UiButton.Confirm)));
    }

    /// <summary>
    /// Asserts that the numpad's digits type into a text field while the game reads 2, 4, 6 and 8 as
    /// its directions too: 4, 5 and 6 type "456" with the caret at the end and the focus kept, the
    /// numpad's 8 steps no number field and reaches no field that claims the arrow keys, while the Up
    /// arrow still steps the number, a gamepad's UP still reaches that field and a gamepad's LEFT
    /// still moves the caret.
    /// </summary>
    [Fact]
    public void TypingField_TypesNumpadDigitsWithoutMovingByThem()
    {
        var keyboard = new FakeTyping();
        var line = new TreeHarness(keyboard);
        line.Frame(Adds(
            Node(1, null, "window", ("size", Pair(400, 100))),
            Node(2, 1, "stack", ("layout", "row")),
            Node(3, 2, "button", Measured(60, 24)),
            Node(4, 2, "text_field", Measured(100, 24), ("leave_sides", true), ("caret_ends", new RubyArray { true, true })),
            Node(5, 2, "button", Measured(60, 24))));
        line.Frame(new RubyHash { { "focus", 4 } });
        int box = line.Ui.Value(EditModel.OpenTopic, new RubyHash { { "text", "" } }).AsInt();
        RubyHash edited = [];
        RubyHash Typed(int key, string digit, UiButton? direction)
        {
            keyboard.Typed.Enqueue((digit, 1));
            line.Input.Down.Add(key);
            int bits = direction is UiButton moved ? Triggered(moved) | Repeated(moved) : 0;
            int caretKeys = direction is UiButton.Left ? (int)EditKeys.Left : direction is UiButton.Right ? (int)EditKeys.Right : 0;
            RubyHash report = line.Frame(buttons: bits, edit: [box, caretKeys, 1, 0, 0]);
            line.Input.Down.Remove(key);
            edited = line.Edited!;
            int cursor = edited["cursor"].AsInt();
            line.Frame(Set(4, "caret_ends", new RubyArray { cursor == 0, cursor == edited["text"].AsText().Length }));
            return report;
        }

        Assert.Null(Focus(Typed(NumpadFour, "4", UiButton.Left)));
        Assert.Null(Focus(Typed(NumpadFive, "5", null)));
        Assert.Null(Focus(Typed(NumpadSix, "6", UiButton.Right)));
        Assert.Equal("456", edited["text"].AsText());
        Assert.Equal(3, edited["cursor"].AsInt());
        line.Frame(buttons: Triggered(UiButton.Left) | Repeated(UiButton.Left), edit: [box, (int)EditKeys.Left, 0, 0, 0]);
        Assert.Equal(2, line.Edited!["cursor"].AsInt());

        var fields = new TreeHarness(new FakeTyping());
        fields.Frame(Adds(
            Node(1, null, "window", ("layer", true), ("at", Pair(0, 0)), ("size", Pair(200, 100))),
            Node(2, 1, "numeric_field", ("number", 4), ("number_min", 2), ("number_max", 40), ("confirm_to_type", true), ("typing", true),
                 ("takes", "0"), ("rows", 1), ("at", Pair(0, 0)), ("size", Pair(100, 24))),
            Node(3, 1, "text_field", ("keys", new RubyArray { ComponentTree.UpKey, ComponentTree.DownKey }), ("at", Pair(0, 40)), ("size", Pair(100, 24)))));
        fields.Frame(new RubyHash { { "focus", 2 } });
        fields.Ui.Value(EditModel.OpenTopic, new RubyHash { { "text", "4" }, { "number", new RubyArray { 2, 40 } } });
        RubyHash numpadUp = fields.Key(NumpadEight, Repeated(UiButton.Up));
        Assert.Empty(Events(numpadUp));
        Assert.True(numpadUp["cues"].IsNil);
        Assert.Equal([UiCue.Cursor], Cues(fields.Key(ComponentTree.UpKey, Repeated(UiButton.Up))));
        fields.Frame(new RubyHash { { "focus", 3 } });
        Assert.Empty(Events(fields.Key(NumpadEight, Repeated(UiButton.Up))));
        Assert.Equal(["3 key 38"], Events(fields.PadRepeat(UiButton.Up)));
    }

    /// <summary>
    /// Asserts that in WASD the letters W, A, S and D type into a text field while the game reads
    /// them as its directions too: "wasd" types in order with the caret at the end and the focus kept,
    /// while the Left arrow still moves the caret.
    /// </summary>
    [Fact]
    public void Wasd_LettersTypeIntoAFieldWithoutMovingByThem()
    {
        const int WKey = 0x57, AKey = 0x41;
        var keyboard = new FakeTyping();
        var line = new TreeHarness(keyboard);
        line.Ui.Value(InputModel.ControlsTopic, "wasd");
        line.Frame(Adds(
            Node(1, null, "window", ("size", Pair(400, 100))),
            Node(2, 1, "stack", ("layout", "row")),
            Node(3, 2, "button", Measured(60, 24)),
            Node(4, 2, "text_field", Measured(100, 24), ("leave_sides", true), ("caret_ends", new RubyArray { true, true })),
            Node(5, 2, "button", Measured(60, 24))));
        line.Frame(new RubyHash { { "focus", 4 } });
        int box = line.Ui.Value(EditModel.OpenTopic, new RubyHash { { "text", "" } }).AsInt();
        RubyHash edited = [];
        RubyHash Typed(int key, string letter, UiButton direction)
        {
            keyboard.Typed.Enqueue((letter, 1));
            line.Input.Down.Add(key);
            int caretKeys = direction is UiButton.Left ? (int)EditKeys.Left : direction is UiButton.Right ? (int)EditKeys.Right : 0;
            RubyHash report = line.Frame(buttons: Triggered(direction) | Repeated(direction), edit: [box, caretKeys, 1, 0, 0]);
            line.Input.Down.Remove(key);
            edited = line.Edited!;
            int cursor = edited["cursor"].AsInt();
            line.Frame(Set(4, "caret_ends", new RubyArray { cursor == 0, cursor == edited["text"].AsText().Length }));
            return report;
        }

        Assert.Null(Focus(Typed(WKey, "w", UiButton.Up)));
        Assert.Null(Focus(Typed(AKey, "a", UiButton.Left)));
        Assert.Null(Focus(Typed(SKey, "s", UiButton.Down)));
        Assert.Null(Focus(Typed(DKey, "d", UiButton.Right)));
        Assert.Equal(("wasd", 4), (edited["text"].AsText(), edited["cursor"].AsInt()));
        line.Frame(buttons: Triggered(UiButton.Left) | Repeated(UiButton.Left), edit: [box, (int)EditKeys.Left, 0, 0, 0]);
        Assert.Equal(3, line.Edited!["cursor"].AsInt());
    }

    /// <summary>
    /// Asserts that a hotkey stays quiet while its part hides, while a text field types and while a
    /// dialog above holds the game's buttons, and that one on a key of the framework's own, such as
    /// confirm's Z, never acts, each reason told.
    /// </summary>
    [Fact]
    public void Hotkeys_StayQuietWhereTheyMustNotAct()
    {
        _tree.Frame(Hotkeys(("compare", CKey), ("confirm", ComponentTree.ZKey)));
        _tree.Frame(Adds(
            Node(1, null, "window", ("layer", true)),
            Node(2, 1, "button", Measured(40, 20), ("hotkey", "compare")),
            Node(3, 1, "button", Measured(40, 20), ("hotkey", "confirm")),
            Node(4, 1, "text_field", Measured(100, 24))));

        _tree.Frame(Set(2, "visible", false));
        RubyHash hidden = _tree.Press(key: CKey);
        Assert.Empty(Events(hidden));
        Assert.Equal(new RubyArray { new RubyArray { "compare", "its part is hidden", false } }, hidden["quiet"]);
        _tree.Frame(Set(2, "visible", true));
        RubyHash confirm = _tree.Press(key: ComponentTree.ZKey);
        Assert.DoesNotContain("3 click", Events(confirm));
        Assert.Equal(new RubyArray { new RubyArray { "confirm", "its key is one of the framework's own keys", false } }, confirm["quiet"]);
        _tree.Frame(new RubyHash { { "focus", 4 } });
        RubyHash typing = _tree.Press(key: CKey);
        Assert.Empty(Events(typing));
        Assert.True(typing["quiet"].IsNil);
        _tree.Frame(Adds(Node(9, null, "dialog", ("layer", true)), Node(10, 9, "button", Measured(40, 20))));
        _tree.Frame(Set(1, "held_under", true));
        Assert.Equal(new RubyArray { new RubyArray { "compare", "a window above holds the game's buttons", false } }, _tree.Press(key: CKey)["quiet"]);
    }

    /// <summary>
    /// Asserts that a hotkey on S, the game's Y button, presses its part while no screen uses Y, and
    /// that the button wins, told as a clash, while the window takes Y or the game's own screen asked
    /// about Y in the frame before; and that a hotkey on Shift, the game's A button, presses its part
    /// in a window of the new UI layer, whose jump keys take A only from a gamepad, and in an old one.
    /// </summary>
    [Fact]
    public void Hotkeys_OnTheGamesButtonKeys_ActWhereNoScreenUsesTheButton()
    {
        _tree.Frame(Hotkeys(("compare", SKey), ("jump", ShiftKey)));
        _tree.Frame(Adds(
            Node(1, null, "window", ("layer", true), ("captures", true)),
            Node(2, 1, "button", Measured(40, 20), ("hotkey", "compare")),
            Node(3, 1, "button", Measured(40, 20), ("hotkey", "jump"))));

        Assert.Contains("2 click", Events(_tree.Press(key: SKey)));
        Assert.Contains("3 click", Events(_tree.Press(key: ShiftKey)));
        _tree.Frame(Set(1, "extra_buttons", new RubyArray { "Y" }));
        RubyHash taken = _tree.Press(key: SKey);
        Assert.DoesNotContain("2 click", Events(taken));
        Assert.Equal(new RubyArray { new RubyArray { "compare", "the window in front takes the game's Y button", true } }, taken["quiet"]);
        _tree.Frame(Set(1, "extra_buttons", new RubyArray()));
        _tree.Input.Down.Add(SKey);
        RubyHash asked = _tree.Frame(extra: 1 << ((3 * UiExtraButtons.Count) + (int)UiExtraButton.Y));
        _tree.Input.Down.Clear();
        _tree.Frame();
        Assert.Equal("the game's screen uses the game's Y button", asked["clashes"].AsHash()["compare"].AsText());

        var old = new TreeHarness();
        old.Frame(Hotkeys(("jump", ShiftKey)));
        old.Frame(Adds(Node(1, null, "window"), Node(2, 1, "button", Measured(40, 20), ("hotkey", "jump"))));
        old.Frame(new RubyHash { { "focus", 2 } });
        Assert.Contains("2 click", Events(old.Press(key: ShiftKey)));
    }

    /// <summary>
    /// Asserts that a game's extra button in the new UI layer goes to the nearest part from the focus
    /// upward that takes it, that one no part takes does nothing, and that today's windows take none.
    /// </summary>
    [Fact]
    public void ExtraButtons_GoToTheNearestPartThatTakesThem()
    {
        _tree.Frame(Adds(
            Node(1, null, "window", ("layer", true), ("captures", true), ("extra_buttons", new RubyArray { "Y" })),
            Node(2, 1, "list", ("rows", 3), ("index", 0), Measured(100, 72), ("extra_buttons", new RubyArray { "Z", "Y" }))));

        Assert.Equal(["2 button Z"], Events(Extra(_tree, UiExtraButton.Z)));
        Assert.Equal(["2 button Y"], Events(Extra(_tree, UiExtraButton.Y)));
        Assert.Empty(Events(Extra(_tree, UiExtraButton.X)));
        _tree.Frame(Set(2, "extra_buttons", new RubyArray()));
        Assert.Equal(["1 button Y"], Events(Extra(_tree, UiExtraButton.Y)));

        var today = new TreeHarness();
        today.Frame(Adds(Node(1, null, "window", ("extra_buttons", new RubyArray { "X" })), Node(2, 1, "button", Measured(40, 20))));
        Assert.Empty(Events(Extra(today, UiExtraButton.X)));
    }

    /// <summary>
    /// Asserts that a part that names a Game Hotkey for its extra button is pressed by the hotkey's
    /// bound key, as a framework screen that mirrors a moved game use, and by a gamepad's press of
    /// the button, but no longer by the button's keyboard key; while the hotkey follows its button
    /// (off its scenes), its key does nothing.
    /// </summary>
    [Fact]
    public void ButtonHotkey_PressesTheButtonByTheHotkeysKey()
    {
        const int FavoriteKey = 0x38;
        _tree.Frame(Hotkeys(("game_show_only_favorites", FavoriteKey)));
        _tree.Frame(Adds(
            Node(1, null, "window", ("layer", true), ("captures", true)),
            Node(2, 1, "list", ("rows", 3), ("index", 0), Measured(100, 72), ("extra_buttons", new RubyArray { "Z" }),
                 ("button_hotkeys", new RubyHash { { "Z", "game_show_only_favorites" } }))));
        _tree.Frame();

        Assert.Equal(["2 button Z"], Events(_tree.Key(FavoriteKey)));
        _tree.Input.Pad = FakeInput.Holding("Z");
        Assert.Equal(["2 button Z"], Events(Extra(_tree, UiExtraButton.Z)));
        _tree.Input.Pad = PadState.Idle;
        _tree.Input.Down.Add(DKey);
        Assert.Empty(Events(Extra(_tree, UiExtraButton.Z)));
        _tree.Input.Down.Clear();

        var following = new TreeHarness();
        var map = new RubyHash { { "game_show_only_favorites", new RubyArray { FavoriteKey, "it works only on Scene_Equip" } } };
        following.Frame(new RubyHash { { "hotkeys", map } });
        following.Frame(Adds(
            Node(1, null, "window", ("layer", true)),
            Node(2, 1, "list", ("rows", 3), ("index", 0), Measured(100, 72), ("extra_buttons", new RubyArray { "Z" }),
                 ("button_hotkeys", new RubyHash { { "Z", "game_show_only_favorites" } }))));
        following.Frame();
        Assert.Empty(Events(following.Key(FavoriteKey)));
    }

    /// <summary>
    /// Asserts that a part's page steps by the key of a Game Hotkey it names for its page step, as
    /// a framework screen that mirrors the game's L and R; the page before and the next each by
    /// their hotkey's bound key and a gamepad's shoulder, no longer by the keyboard's Q.
    /// </summary>
    [Fact]
    public void PageHotkeys_StepThePageByTheHotkeysKeys()
    {
        const int PrevKey = 0x37, NextKey = 0x38;
        _tree.Frame(Hotkeys(("game_previous_page", PrevKey), ("game_next_page", NextKey)));
        _tree.Frame(Adds(
            Node(1, null, "window", ("layer", true)),
            Node(2, 1, "box", ("pages", true), Measured(100, 72),
                 ("page_hotkeys", new RubyArray { "game_previous_page", "game_next_page" })),
            Node(3, 2, "button", Measured(40, 20))));
        _tree.Frame(new RubyHash { { "focus", 3 } });
        _tree.Frame();

        Assert.Equal(["2 page 1 false"], Events(_tree.Key(NextKey)));
        Assert.Equal(["2 page -1 false"], Events(_tree.Key(PrevKey)));
        Assert.Empty(Events(_tree.Key(ComponentTree.QKey, Triggered(UiButton.L) | Repeated(UiButton.L))));
        Assert.Equal(["2 page -1 true"], Events(_tree.PadPress(UiButton.L)));
    }

    /// <summary>
    /// Asserts that in WASD a text field the focus reaches by S waits for typing, S moving on past
    /// it; that H wakes a waiting field with its key and Shift's state; and that 1, the game's X,
    /// presses no X inside a part that reads the number row's digits but does on a button outside it.
    /// </summary>
    [Fact]
    public void Wasd_AFieldReachedByALetterWaitsAndDigitsStayWithTheirPart()
    {
        const int WKey = 0x57, HKey = 0x48, OneKey = 0x31;
        int down = Triggered(UiButton.Down) | Repeated(UiButton.Down), up = Triggered(UiButton.Up) | Repeated(UiButton.Up);
        _tree.Ui.Value(InputModel.ControlsTopic, "wasd");
        _tree.Frame(Adds(
            Node(1, null, "window", ("layer", true), ("extra_buttons", new RubyArray { "X" })),
            Node(2, 1, "button", Measured(40, 20)),
            Node(3, 1, "text_field", Measured(100, 24)),
            Node(4, 1, "box", ("digits", true)),
            Node(5, 4, "button", Measured(40, 20))));
        _tree.Frame(new RubyHash { { "focus", 2 } });

        Assert.Contains("3 focus rest", Events(_tree.Key(SKey, down)));
        Assert.Contains("5 focus", Events(_tree.Key(SKey, down)));
        Assert.Contains("3 focus rest", Events(_tree.Key(WKey, up)));
        Assert.Contains(Events(_tree.Key(HKey)), text => text.StartsWith("3 wake", System.StringComparison.Ordinal));

        int x = (1 << (int)UiExtraButton.X) | (1 << ((2 * UiExtraButtons.Count) + (int)UiExtraButton.X));
        _tree.Frame(new RubyHash { { "focus", 5 } });
        _tree.Input.Down.Add(OneKey);
        List<string> inside = Events(_tree.Frame(extra: x));
        _tree.Input.Down.Clear();
        _tree.Frame(new RubyHash { { "focus", 2 } });
        _tree.Input.Down.Add(OneKey);
        List<string> outside = Events(_tree.Frame(extra: x));
        _tree.Input.Down.Clear();
        Assert.Equal((false, true), (inside.Contains("1 button X"), outside.Contains("1 button X")));
    }

    /// <summary>
    /// Presses one of the game's extra buttons in a frame and lets it go in the next.
    /// </summary>
    /// <param name="tree">The tree.</param>
    /// <param name="button">The button.</param>
    /// <returns>The report of the frame it went down in.</returns>
    private static RubyHash Extra(TreeHarness tree, UiExtraButton button)
    {
        RubyHash report = tree.Frame(extra: (1 << (int)button) | (1 << ((2 * UiExtraButtons.Count) + (int)button)));
        tree.Frame();
        return report;
    }

    /// <summary>
    /// Asserts that in a root of the new UI layer Page Down on a list whose paging scrolls the box
    /// beside it scrolls that box, a reading pane of text, and that the focus asked into that box,
    /// which holds no key stop, goes onto the box itself, where Down scrolls it a line.
    /// </summary>
    [Fact]
    public void PageDown_OnAListThatPagesTheBoxBeside_ScrollsTheBox()
    {
        RubyHash first = _tree.Frame(Adds(
            Node(1, null, "window", ("layer", true), ("at", Pair(0, 0)), ("size", Pair(300, 100)), ("layout", "row")),
            Node(2, 1, "list", ("rows", 20), ("index", 0), ("pages_beside", true), Measured(100, 72)),
            Node(3, 1, "box", ("scroll", true), ("grow", 1), ("focusable", true), ("jump_only", true), ("keep_ends", true)),
            Node(4, 3, "custom", Measured(180, 400))));
        Assert.Equal(0, first["scroll"].AsHash()[3].AsArray()[0].AsInt());
        _tree.Frame(new RubyHash { { "focus", 2 } });
        _tree.Input.Down.Add(ComponentTree.PageDownKey);
        RubyHash paged = _tree.Repeat(UiButton.R);
        _tree.Input.Down.Clear();
        Assert.DoesNotContain("2 change 3", Events(paged));
        Assert.True(paged["scroll"].AsHash()[3].AsArray()[0].AsInt() > 0);
        Assert.Equal(3, Focus(_tree.Frame(new RubyHash { { "focus_in", 3 } })));
    }

    /// <summary>
    /// Asserts that the letter that wakes a resting field stands there once and the letters typed after
    /// it stay, the same one again too: its character came in the tick the field opens in, comes in the
    /// next one, comes with its key message many ticks later, also after the letter of a key pressed
    /// before it, or never comes; and that so does a letter
    /// of another script, one of AltGr, one after a dead key it does not combine with, a paste and the digit of a numeric field on a layout where the key
    /// types a sign.
    /// </summary>
    /// <param name="number">Whether the field is numeric.</param>
    /// <param name="key">Windows' code of the key that wakes it.</param>
    /// <param name="types">What the key types by the keyboard's layout.</param>
    /// <param name="earlier">What a key pressed before it types, which comes in the tick of the waking key's message, a tick ahead of its character.</param>
    /// <param name="late">The ticks after the opening one in which its key message and its character come, -1 for never.</param>
    /// <param name="next">What the player types right after, in the tick after it.</param>
    /// <param name="text">What the field then holds.</param>
    [Theory]
    [InlineData(false, 0x4C, "l", "", 0, "l", "ll")]
    [InlineData(false, 0x4C, "l", "", 1, "l", "ll")]
    [InlineData(false, 0x4C, "l", "", 20, "l", "ll")]
    [InlineData(false, 0x4C, "l", "w", 20, "l", "lwl")]
    [InlineData(false, 0x4C, "\u00B4l", "", 1, "l", "\u00B4ll")]
    [InlineData(false, 0x56, "\u0016", "", 0, "l", "potionl")]
    [InlineData(false, 0x4C, "l", "", -1, "a", "la")]
    [InlineData(false, 0x46, "\u0430", "", 1, "\u0430", "\u0430\u0430")]
    [InlineData(false, 0x45, "\u20AC", "", 1, "e", "\u20ACe")]
    [InlineData(true, 0x31, "&", "", 1, "12", "112")]
    public void RestingField_TypesTheKeyThatWakesItOnce(bool number, int key, string types, string earlier, int late, string next, string text)
    {
        var keyboard = new FakeTyping { Clipboard = "potion" };
        var tree = new TreeHarness(keyboard);
        tree.Input.Types[key] = types;
        tree.Frame(Adds(
            Node(1, null, "window", ("layer", true)),
            Node(2, 1, "button", Measured(40, 20)),
            number ? Node(3, 1, "numeric_field", Measured(100, 24), ("number", 4), ("confirm_to_type", true), ("takes", "0")) : Node(3, 1, "text_field", Measured(100, 24))));
        tree.Frame(new RubyHash { { "focus", 2 } });
        tree.Press(UiButton.Down);

        tree.Input.Down.Add(key);
        if (late == 0)
        {
            tree.Input.Presses.Note(key);
            tree.Input.Presses.NoteCharacter();
        }

        RubyArray wake = tree.Frame()["events"].AsArray().Select(entry => entry.AsArray()).Single(entry => entry[1].AsText() == "wake")[2].AsArray();
        var request = new RubyHash { { "text", "" }, { "echo", new RubyArray { wake[0], 4 } } };
        if (number)
        {
            request.Add("number", new RubyArray { RubyNil.Value, RubyNil.Value });
        }

        int box = tree.Ui.Value(EditModel.OpenTopic, request).AsInt();
        tree.Ui.Value(EditModel.TypeTopic, new RubyHash { { "id", box }, { "text", wake[1] } });
        var take = new RubyArray { box, -1, 1, 0, 0 };
        for (int tick = 1; tick <= late; tick++)
        {
            if (tick == late - 1 && earlier.Length > 0)
            {
                tree.Input.Presses.Note(key);
                keyboard.Typed.Enqueue((earlier, 1));
            }

            if (tick == late)
            {
                tree.Input.Presses.Note(key);
                tree.Input.Presses.NoteCharacter();
                keyboard.Typed.Enqueue((types, 1));
            }

            tree.Frame(edit: take);
        }

        keyboard.Typed.Enqueue((next, 1));
        tree.Frame(edit: take);

        Assert.Equal(text, tree.Edited!["text"].AsText());
    }

    /// <summary>
    /// Asserts that a key pressed just before the game's window comes to the front, whose messages go
    /// to the window that was in front while the game reads it as held, opens a resting field, and that
    /// the line typed then keeps every letter, that key's own among them.
    /// </summary>
    [Fact]
    public void RestingField_KeepsTheLineAfterAKeyWhoseMessagesWentToAnotherWindow()
    {
        const int TKey = 0x54;
        var keyboard = new FakeTyping();
        var tree = new TreeHarness(keyboard);
        tree.Frame(Adds(
            Node(1, null, "window", ("layer", true)),
            Node(2, 1, "button", Measured(40, 20)),
            Node(3, 1, "text_field", Measured(100, 24))));
        tree.Frame(new RubyHash { { "focus", 2 } });
        tree.Press(UiButton.Down);
        tree.Input.Front = false;
        tree.Frame();

        tree.Input.Down.Add(TKey);
        tree.Input.Front = true;
        Assert.Contains("3 wake [84, \"t\"]", Events(tree.Frame()));

        int box = tree.Ui.Value(EditModel.OpenTopic, new RubyHash { { "text", "t" }, { "echo", new RubyArray { TKey, 4 } } }).AsInt();
        var take = new RubyArray { box, -1, 1, 0, 0 };
        tree.Input.Down.Clear();
        tree.Frame(edit: take);
        foreach (char letter in "ell them")
        {
            tree.Input.Presses.Note(char.ToUpperInvariant(letter));
            tree.Input.Presses.NoteCharacter();
            keyboard.Typed.Enqueue((letter.ToString(), 1));
            tree.Frame(edit: take);
        }

        Assert.Equal("tell them", tree.Edited!["text"].AsText());
    }
}
