#----------------------------------------------------------------
#  hotkeys_page_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Expected the Quests window's keybind after the Message log's
#                            - Turned the mouse off and on by the keys on the row Mouse, and Click walk off
#      Paulinchen  2026-12-24: Expected the Message log's keybind before the quickslots'
#                            - Covered how often the Keybinds tab checks the mods' files as it opens
#      Paulinchen  2026-12-21: Pressed H and G, as UI Additions' quickslots hold the digits, and expected its keybinds after the mods'
#      Paulinchen  2026-12-11: Bound Level Cap's Open under its heading, as the game's Menu has an Open row too
#      Paulinchen  2026-12-03: Entered the page from its lit tab, read its help in the game's help window and gave the tabs the keys back by cancel
#      Paulinchen  2026-12-02: Expected the remembered keybind of a mod the website does not know under the group of its rows
#                            - Expected the keybind F5 named Display Mode
#                            - Walked the page on the Keybinds tab of Settings at the title, the Mods box holding Browser and Mods alone
#      Paulinchen  2026-11-15: Read the WASD rows in WASD alone, a key Up holds unsaved refused on Down and Cancel kept by Numpad 0
#                            - Read the game's jobs under the sections and the screens' own headings, Shortcut taking World Map's
#                              key, and a key that follows its buttons drawn dim
#                            - Switched the layout on the row Layout, the save question first while a key is held
#                            - Walked the page from Keybinds in the Mods box, its note last, and closed the window by cancel
#                            - Read the entry, Reset Keybinds and the log with keybinds
#                            - Read the game's uses under a heading per screen, each row by its use
#                            - Answered the warning with Cancel and Confirm, which takes the key from the older hotkey at once
#                            - Came back to the row the player left on the page after another entry showed
#                            - Warned of a hotkey put back on its default whose key a bound hotkey has, and saved it so
#                            - Created
#
#----------------------------------------------------------------

# Covers hotkeys_page.rbx in a booted game against FakeTree, as the player rebinds at the title:
# the Mods box holds Browser and Mods alone, and the Keybinds tab of Settings opens the page on
# Layout, Mouse, Click walk and Reset Keybinds, then the game's jobs under Game Window,
# Movement and Menu, the
# framework's hotkeys under its title and the mods' under their titles from the website, a remembered one of
# a Regular mod that is on and that the website does not know among them under the group of its rows, not
# its file, and the note last; a key is held yellow; a key another hotkey
# has opens a warning naming its place, the row red while it asks: Cancel leaves the row as it was,
# Confirm holds the key and the other hotkey's loss of it, both yellow; a framework key is still
# refused, and cancel asks the save question: Cancel drops the keys, Save writes them and binds a
# remembered hotkey for later, and either closes the window; a hotkey put back on its default whose
# key a bound hotkey has gets the warning too, and once confirmed Save takes it; Layout switches
# after the save question while a key is held and at once without, WASD adding its rows Up, Down,
# Left, Right, Confirm and Cancel, whose key held unsaved another WASD row refuses, a key that
# follows its buttons drawn dim and a bound one not; the row Mouse turned off tells the DLL at once, is kept and is turned back on by the
# keys, the row Click walk is kept beside it; without held keys cancel closes the window at once.

require_relative "mods_support"
require_relative "layer_support"

$sounds = []

# Windows' codes of the keys the test presses.
KEY_H = 0x48
KEY_G = 0x47
KEY_B = 0x42
KEY_J = 0x4A
KEY_P = 0x50
KEY_TAB = 0x09
KEY_U = 0x55
KEY_W = 0x57
KEY_ESC = 0x1B

# A Title mod with an option and a hotkey of a group its Mod List title does not name, and a Title
# mod with only a hotkey.
TITLE_MODS = <<-RUBY
  Mod_Framework::Options.keep(:arena_rounds, "[Online Arena] Rounds", "How many rounds a fight takes.", lambda { [3, 5] },
                              lambda { 3 }, lambda { |_value| })
  Mod_Framework::Hotkeys.define(:arena_open, :key => "J", :name => "[Arena Hotkeys] Open Arena", :help => "Opens the arena.")
RUBY
DISCORD_MOD = <<-RUBY
  Mod_Framework::Hotkeys.define(:discord_post, :key => "B", :name => "[Discord] Post", :help => "Posts the party.")
RUBY

# Answers the held keys of the Hotkeys page as C#'s HeldHotkeys does: the holders of a key are the
# rows that show it, held or saved, unless one of the two holds no key or both only their default,
# and game hotkeys of two menu screens hold no key against each other; taking a key holds each
# holder's loss before the taker's key, a holder with no key saved just dropping its change.
#
# @param fake [FakeBridge] The DLL's side.
# @return [FakeBridge] It.
def with_held_topics(fake)
  held = []
  apart = lambda { |one, other| one && other && one != other }
  takes = lambda { |taker, holder| taker != "none" && holder != "none" && (taker == "bound" || holder == "bound") }
  holders = lambda do |id, code, claim, rows|
    screen = (rows.find { |row| row[0] == id } || [])[2]
    rows.select do |other, saved, other_screen, bound|
      change = held.find { |each| each[0] == other }
      key, claimed = change ? change[1, 2] : [saved, bound ? "bound" : "default"]
      other != id && code > 0 && key == code && takes.call(claim, claimed) && !apart.call(screen, other_screen)
    end.map { |row| row[0] }
  end
  fake.answer("hotkeys.hold") do |(id, code, claim)|
    held.reject! { |change| change[0] == id }
    held << [id, code, claim, nil] if code > 0
    nil
  end
  fake.answer("hotkeys.holders") { |(id, code, claim, rows)| holders.call(id, code, claim, rows) }
  fake.answer("hotkeys.take") do |(id, code, claim, back, rows)|
    found = holders.call(id, code, claim, rows)
    found.each do |holder|
      held.reject! { |change| change[0] == holder }
      held << [holder, 0, "none", id] if rows.find { |row| row[0] == holder }[1] > 0
    end
    held.reject! { |change| change[0] == id }
    held << [id, code, claim, nil] unless back
    found
  end
  fake.answer("hotkeys.drop") do |_request|
    count = held.size
    held.clear
    count
  end
  fake.answer("hotkeys.held") { |_request| held.map { |change| change.dup } }
  fake
end

# Binds a key on a row of the page as the player does: confirm, then the key let go.
#
# @param tree [FakeTree] The tree.
# @param list [Mod_Framework::UI::Engine::List] The page's list.
# @param text [String] The row's name.
# @param code [Integer] Windows' code of the key.
# @param heading [String, nil] The heading the row is under, nil for the first row of that name.
# @return [Integer] The row's place.
def press_on(tree, list, text, code, heading = nil)
  start = heading ? list.rows.index { |row| row[:heading] == heading } : 0
  place = start + list.rows.drop(start).index { |row| row[:text] == text }
  list.index = place
  tell(tree, [[list.node, "submit", place]])
  tell(tree, [[list.node, "captured", code], [list.node, "released"]])
  2.times { tell(tree, []) }
  place
end

# The game's help window of the options screen, which shows the help of the page with the keys.
class HelpStandIn
  # @return [String, nil] The help it shows.
  attr_reader :text

  # @return [Integer] Its height, room for four lines.
  def height; 120; end

  # @return [Integer] The room around its text.
  def standard_padding; 12; end

  # @return [Integer] The height of a line.
  def line_height; 24; end

  # Shows a help.
  #
  # @param text [String] The help.
  def set_text(text); @text = text; end
end

# Reads the question the question box asks.
#
# @return [String, nil] The question, nil while no box shows.
def question_text
  question = Mod_Framework::UI::Engine::Placement.find("#confirm_box_question")
  question && question.text
end

# Tells the color of each row of a list that draws in one, its headings left out.
#
# @param list [Mod_Framework::UI::Engine::List] The list.
# @return [Hash{String => Symbol}] Each colored row's name with its color.
def colored(list)
  Hash[list.rows.select { |row| row[:text] && row[:color] }.map { |row| [row[:text], row[:color]] }]
end

in_game_folder do
  tree = FakeTree.new
  $mods = [mod_state("Online_Arena", "Title", "title" => "Online Arena"), mod_state("Discord", "Title"),
           mod_state("Level_Cap", "Regular", "title" => "Level_Cap", "source" => nil, "id" => nil), mod_state("Map_Display", "Regular", "on" => false)]
  fake = with_held_topics(with_mods_topics(tree_dll(tree)))
  fake.answer("keys.names") { |codes| codes.map { |code| { KEY_TAB => "Tab", KEY_ESC => "Esc" }[code] || code.chr } }
  fake.answer("options.groups") do |names|
    names.each_with_index.map { |name, place| [name[/\A\[([^\]]+)\]/, 1] || "Global", [[place, name.sub(/\A\[[^\]]+\]\s*/, "")]]] }
         .group_by { |group, _rows| group }.map { |group, entries| [group, entries.map { |_group, rows| rows }.flatten(1)] }
  end
  game = lambda do
    define_mods_game
    Object.send(:remove_const, :NWConst) if Object.const_defined?(:NWConst)
    Object.class_eval("module NWConst; module Config; CONTENTS = [{ :key => :return }]; DATA = {}; DATA_TEXT = {}; DEFAULT = {}; MOD_CONTENTS = [{ :key => :return }]; end; end")
    Object.send(:remove_const, :Scene_Map) if Object.const_defined?(:Scene_Map)
    Object.class_eval("class Scene_Map; def update_draw_map; end; def update_call_castle; end; def update_change_party; end; end")
  end
  mouse_told = []
  fake.answer("input.mouse") { |on| mouse_told << on; nil }
  boot_tree(fake, :game => game) do
    hotkeys = Mod_Framework::Hotkeys
    title = Mod_Framework::Mods::Title
    $game_system = Struct.new(:conf, :window_tone).new({}, Tone.new)
    Mod_Framework::Settings.store("hotkey.level_cap_open", "Level_Cap\t75\t75\t[Level Cap] Open\tOpens the cap.")
    Mod_Framework::Settings.store("hotkey.map_display_open", "Map_Display\t78\t78\t[Map Display] Open\tShows the map.")
    load_mod("Patch/Online_Arena.rb", TITLE_MODS)
    load_mod("Patch/Discord.rb", DISCORD_MOD)
    hotkeys.bind(:game_world_map, KEY_H)
    frame

    check("the Mods box holds Browser and Mods alone, the keybinds being a tab of Settings", title.commands.map { |command| command[:text] }, ["Browser", "Mods"])

    # The Keybinds tab of Settings at the title shows the page, confirm gives it the keys on Layout.
    scene = Object.new
    help = HelpStandIn.new
    scene.instance_variable_set(:@help_window, help)
    def scene.end_settings_page; end
    def scene.settings_back
      @backs = (@backs || 0) + 1
      Mod_Framework::SettingsScreen.enter(false)
    end
    def scene.backs
      @backs || 0
    end
    page = nil
    open = lambda do
      page.close if page && page.open?
      page = Mod_Framework::SettingsScreen.open_page(Mod_Framework::SettingsScreen::KEYBINDS_KEY, scene, Window_Base.new(0, 120, 640, 360), "tab")
      frame
      Mod_Framework::SettingsScreen.enter_page(page)
      frame
      Graphics.update
      window = Mod_Framework::UI::Engine::Layer.tops.last.root.engine
      list = window.find(:mf_hotkeys_rows).list
      tell(tree, [[list.node, "focus"]])
      [window, list]
    end
    window = list = nil
    check("the Keybinds tab checks the mods' files once as it opens", checks_in { window, list = open.call }, ["mods.state"])
    shown = list.rows.map { |row| row[:heading] ? [:heading, row[:heading]] : row[:text] }
    framework = shown.index([:heading, "Mod Framework"])
    check("the Keybinds tab opens the page on Layout, Mouse, Click walk and Reset Keybinds next, the game's jobs under Game Window, Movement and Menu by their names alone, Dialogue last, then the framework's hotkeys under its title",
          [window.id, list.index, shown.first(7), shown[1...framework].grep(Array).values_at(0, 1, 2, -1), shown.include?("Movement: World Map"), shown[framework + 1]],
          [:mf_hotkeys, 0, ["Layout", "Mouse", "Click walk", "Reset Keybinds", [:heading, "Game Window"], "Display Mode", "Window Size"],
           [[:heading, "Game Window"], [:heading, "Movement"], [:heading, "Menu"], [:heading, "Dialogue"]], false, "Accept Notification"])
    check("then the mods' hotkeys under their titles from the website in load order, the remembered one of the Regular mod that is on next, " \
          "under the group of its rows since the website does not know it, none of the mod that is off, UI Additions' own, and the note dim at the end",
          [shown[shown.index([:heading, "Online Arena"])..-1], list.rows.last[:color]],
          [[[:heading, "Online Arena"], "Open Arena", [:heading, "Discord"], "Post", [:heading, "Level Cap"], "Open",
            [:heading, "UI Additions"], "Message log", "Quests"] + (1..10).map { |slot| "Quickslot #{slot}" } + [[:heading, "A mod's keybinds show here once it has run once."]], :dim])

    # A free key is held yellow, nothing saved; a key World Map has asks in the warning first.
    party = press_on(tree, list, "Shortcut", KEY_G)
    check("a free key is held: the row shows it in the warning color and nothing is saved, its help says so",
          [list.rows[party][:value], list.rows[party][:color], hotkeys.code(:game_shortcut), help.text.lines.last],
          ["G", :warning, 0, "Not saved yet (was S or D). Default: S or D."])
    press_on(tree, list, "Shortcut", KEY_H)
    check("a key World Map has opens the warning naming it in Base Game, the row red while it asks",
          [question_text, list.rows[party][:value], list.rows[party][:color]],
          ["H is already the key of Movement: World Map in Base Game.\r\nConfirm takes it from Movement: World Map.", "H", :error])
    answer(false)
    check("Cancel leaves Shortcut on its unsaved G, no row red", [list.rows[party][:value], colored(list)], ["G", { "Shortcut" => :warning }])
    press_on(tree, list, "Shortcut", KEY_H)
    answer(true)
    check("Confirm holds H on Shortcut and World Map back on its buttons, both yellow, nothing saved",
          [list.rows[party][:value], list.rows[list.rows.index { |row| row[:text] == "World Map" }][:value], colored(list),
           hotkeys.code(:game_shortcut), hotkeys.code(:game_world_map)],
          ["H", "Q", { "World Map" => :warning, "Shortcut" => :warning }, 0, KEY_H])
    tell(tree, [[list.node, "submit", party], [list.node, "refused", KEY_TAB, "framework", nil]])
    check("a framework key is still refused", help.text.lines.first.strip, "Tab is one of the framework's own keys.")
    tell(tree, [[list.node, "kept", nil, "pad"], [list.node, "released"]])

    # Cancel asks first; Cancel drops every held key, World Map's loss too, and gives the tabs the
    # keys back, the page staying under its tab.
    tell(tree, [[window.node, "cancel"]])
    asked = Mod_Framework::UI::Engine::Confirm.open?
    answer(false)
    frame
    check("cancel on the page asks the save question, Cancel keeps every saved key and gives the tabs the keys, the page still shown",
          [asked, hotkeys.code(:game_shortcut), hotkeys.code(:game_world_map),
           $logged.grep(/keybinds page: asked to save 2 changes in Classic, answered Cancel/).size, $logged.grep(/dropped 2 unsaved changes in Classic \(Cancel\)/).size,
           scene.backs, Mod_Framework::SettingsScreen.entered?, page.open?],
          [true, 0, KEY_H, 1, 1, 1, false, true])

    # Again with Save: Shortcut takes H from World Map, Open Arena takes B from Discord's Post, and
    # Level Cap's remembered Open gets P for later.
    window, list = open.call
    press_on(tree, list, "Shortcut", KEY_H)
    answer(true)
    press_on(tree, list, "Open Arena", KEY_B)
    answer(true)
    press_on(tree, list, "Open", KEY_P, "Level Cap")
    tell(tree, [[window.node, "cancel"]])
    answer(true)
    check("Save binds the held keys, World Map follows its buttons again, the older mod hotkey has none, the remembered one is bound for later",
          [hotkeys.code(:game_shortcut), hotkeys.label(:game_world_map), hotkeys.code(:arena_open), hotkeys.label(:discord_post),
           hotkeys.remembered_entry(:level_cap_open)[:code], $logged.grep(/\[Game Hotkeys\] Movement: World Map lost H to \[Game Hotkeys\] Movement: Shortcut in Classic and follows its buttons again/).size],
          [KEY_H, "Q", KEY_B, "None", KEY_P, 1])

    # Open Arena back on its default J, which Post now has bound: the warning, and once confirmed
    # Save takes J from Post, so Open Arena has its J again.
    hotkeys.bind(:discord_post, KEY_J)
    window, list = open.call
    arena = press_on(tree, list, "Open Arena", KEY_J)
    check("a hotkey put back on its default whose key a bound hotkey has shows its default in the error color with the warning",
          [list.rows[arena][:value], list.rows[arena][:color], question_text], ["J", :error, "J is already the key of Post in Discord.\r\nConfirm takes it from Post."])
    answer(true)
    check("after Confirm: Open Arena on J and Post on None, both yellow",
          [list.rows[arena][:value], list.rows[list.rows.index { |row| row[:text] == "Post" }][:value], colored(list)], ["J", "None", { "Open Arena" => :warning, "Post" => :warning }])
    tell(tree, [[window.node, "cancel"]])
    answer(true)
    check("Save takes J from Post and puts Open Arena back on its default J",
          [hotkeys.code(:arena_open), hotkeys.label(:discord_post)], [KEY_J, "None"])

    # Layout with a held key: the save question first, Save writes the key and the layout switches,
    # the cursor still on Layout; back to Classic with nothing held switches at once. A key that
    # follows its buttons draws dim, a bound one and Shortcut on its own WASD key do not.
    window, list = open.call
    press_on(tree, list, "World Map", KEY_G)
    list.index = 0
    tell(tree, [[list.node, "side", 0, 1]])
    asked = question_text
    answer(true)
    frame
    dims = ["World Map", "Dash", "Shortcut"].map { |name| list.rows.find { |row| row[:text] == name }[:right_color] }
    check("Right on Layout with a held key asks the save question first; Save binds the key, then WASD is in use, the cursor on Layout, logged",
          [asked, Mod_Framework::UI::Engine::Controls.name, hotkeys.code(:game_world_map, :classic), list.index, list.rows[0][:value],
           $logged.grep(/keybinds page: asked to save 1 change in Classic, answered Save, then switched to WASD/).size,
           $logged.grep(/controls: Classic -> WASD \(title Keybinds\)/).size],
          [Mod_Framework::HotkeysPage::TEXTS[:question], "WASD", KEY_G, 0, "WASD", 1, 1])

    # In WASD Up, Down, Left and Right lead Movement and Confirm and Cancel lead Menu; Up held on U
    # keeps U from Down as a WASD key, and Cancel's wait keeps its key on Numpad 0.
    shown = list.rows.map { |row| row[:heading] ? [:heading, row[:heading]] : row[:text] }
    led = [shown[shown.index([:heading, "Movement"]) + 1, 5], shown[shown.index([:heading, "Menu"]) + 1, 3]]
    press_on(tree, list, "Up", KEY_U)
    down = list.rows.index { |row| row[:text] == "Down" }
    list.index = down
    tell(tree, [[list.node, "submit", down]])
    capture = tree.nodes[list.node][:props]["capture"] || {}
    tell(tree, [[list.node, "refused", KEY_U, "hotkey", "[Game Hotkeys] Movement: Up"]])
    refused = help.text.lines.first.strip
    tell(tree, [[list.node, "kept", nil, "pad"], [list.node, "released"]])
    cancel = list.rows.index { |row| row[:text] == "Cancel" }
    list.index = cancel
    tell(tree, [[list.node, "submit", cancel]])
    waiting = help.text
    tell(tree, [[list.node, "kept", nil, "pad"], [list.node, "released"]])
    press_on(tree, list, "Up", KEY_W)
    check("WASD adds Up, Down, Left and Right to Movement and Confirm and Cancel to Menu; U held on Up is refused on Down, and Cancel waits with Numpad 0 keeping Esc",
          [led, capture.keys.map { |code| code.to_i }.include?(KEY_U), refused, waiting, Mod_Framework::UI::Engine::HeldKeys.held?],
          [[["Up", "Down", "Left", "Right", "Dash"], ["Confirm", "Cancel", "Previous Page"]], true, "U is one of the WASD keys.",
           "Press the new key for Cancel in WASD.\nNumpad 0 keeps Esc.", false])
    tell(tree, [[list.node, "side", 0, -1]])
    frame
    check("Left on Layout with nothing held switches back to Classic at once, without the WASD rows, where the bound World Map draws plain and Dash, following its button, dim",
          [question_text, Mod_Framework::UI::Engine::Controls.name, dims,
           ["World Map", "Dash"].map { |name| list.rows.find { |row| row[:text] == name }[:right_color] }, (list.rows.map { |row| row[:text] } & ["Up", "Cancel"])],
          [nil, "Classic", [:dim, :dim, nil], [nil, :dim], []])

    # Mouse off and on again by Left and Right on its row, then Click walk off: each acts at once and
    # is kept in the settings, the DLL told of the mouse.
    mouse = Mod_Framework::UI::Engine::Mouse
    switched = [[1, 1], [1, -1], [2, 1]].map do |place, step|
      list.index = place
      tell(tree, [[list.node, "side", place, step]])
      frame
      [mouse.on?(:mouse), mouse.on?(:click_walk), list.rows[place][:value]]
    end
    check("Mouse turns off and back on by the keys on its row, Click walk off on its own, each kept, the DLL told of the mouse at the start and each time " \
          "[[mouse, click walk, the row's value] a step, told, kept]",
          [switched, mouse_told, ["ui_mouse", "ui_click_walk"].map { |key| Mod_Framework::Settings.setting(key) }],
          [[[false, true, "Off"], [true, true, "On"], [true, false, "Off"]], [true, false, true], ["1", "0"]])
    tell(tree, [[window.node, "cancel"]])

    window, list = open.call
    backs = scene.backs
    tell(tree, [[window.node, "cancel"]])
    check("without held keys cancel gives the tabs the keys at once, logged as the Keybinds tab of Settings",
          [Mod_Framework::UI::Engine::Confirm.open?, scene.backs - backs, Mod_Framework::SettingsScreen.entered?,
           $logged.grep(/keybinds page: opened in Settings \(tab\) \(Classic\)/).size > 0],
          [false, 1, false, true])
  end
end
