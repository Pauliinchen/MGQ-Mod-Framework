#----------------------------------------------------------------
#  game_hotkeys_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Gave the windows the game's active, which a place's wrap asks
#      Paulinchen  2026-12-11: Counted the page's rows with the joined jobs last under Menu, Previous bound to 6 in Job Change and
#                              the Library, Open on S and bound to 5 in Abilities and Poker with its key help, and Remove
#                              hiding a skill type
#      Paulinchen  2026-11-16: Expected 2 and 3 left to mods' keybinds on a free map in WASD
#                            - Expected the number keys of WASD's extra buttons watched before one is held
#      Paulinchen  2026-11-15: Moved the game's jobs by their one row each: Remove in two of its places, two screens' rows sharing
#                              a key a section's row may not, and Skip and Shortcut on their own WASD keys Ctrl and F
#                            - Picked WASD in the row Layout of the Keybinds page
#                            - Read Reset Keybinds and the help of a use that cannot move with keybinds
#                            - Took Reset Hotkeys from the Hotkeys page, and expected the plain help of a use that cannot move
#      Paulinchen  2026-11-14: Created
#
#----------------------------------------------------------------

# Covers game_hotkeys.rbx in a booted game against FakeTree, as a player moves the game's own jobs:
# each row follows its buttons and shows its keys by the layout, and the page shows 34 rows in
# Classic, the joined jobs last under Menu; Open answers S, not the game's D and Shift, in Abilities
# and Poker, whose key help names S, and bound to 5 they answer 5 and name it; World Map bound to 7
# opens the map from 7 and a pad's L but not from Q, while Q still pages a list; Remove bound to 8
# hides a skill type and takes off equipment and gems with 8, not Shift, and the skills help names
# 8; a row of another screen shares 9 with Sort Skill Types and a row of Menu may not; Previous
# bound to 6 sorts in Job Change and scrolls in the Library; Fullscreen moved to F7 answers over a
# framework window and F5 does nothing; Q on World Map's row puts it
# back; 1, 2 and 3 are watched before one is held; in WASD Skip holds Ctrl, which skips messages
# while 1 does not, Shortcut answers F while 2 does nothing and leaves 2 and 3 to mods' keybinds, a
# story tip names the WASD key, and Reset Keybinds puts both back on Ctrl and F and keeps the
# Classic keys; a row whose places the game lacks keeps its button, logged, and its row only buzzes.

require_relative "game_lists_support"

# Windows' codes of the keys the test presses.
KEY_Q = 0x51
KEY_Z = 0x5A
KEY_F = 0x46
KEY_D = 0x44
KEY_S = 0x53
KEY_FIVE = 0x35
KEY_SIX = 0x36
KEY_ONE = 0x31
KEY_TWO = 0x32
KEY_THREE = 0x33
KEY_SEVEN = 0x37
KEY_EIGHT = 0x38
KEY_NINE = 0x39
KEY_SHIFT = 0x10
KEY_CTRL = 0x11
KEY_F5 = 0x74
KEY_F7 = 0x76

# The guard's tip on map 5 as the game writes it.
GUARD_TIP = "\\n<Guard>Try pressing Q or W when you're outside. It should display the world map and your current location."

# The game's places the test runs: the map's world map and party switch, a list's paging, the skills
# screen's commands and their help, the equip slots and the gems taking off, Job Change's sorting,
# the Library's scrolling, the ability sets and the poker rules with their help, a message window's
# wait, its key names and its messages.
HOTKEY_GAME = lambda do
  define_game_lists
  [:NWConst, :Scene_Map, :Scene_Skill, :Window_SkillCommand, :Window_EquipSlot, :Window_EquipStone, :ShowKey_Help, :Vocab, :Game_Message].each do |name|
    Object.send(:remove_const, name) if Object.const_defined?(name)
  end
  Object.class_eval <<-RUBY
    module NWConst; module Config; CONTENTS = [{ :key => :return }]; DATA = {}; DATA_TEXT = {}; DEFAULT = {}; MOD_CONTENTS = [{ :key => :return }]; end; end
    class Scene_Map
      def update_draw_map; $done << :world_map if Input.trigger?(:L); end
      def update_change_party; $done << :next_party if Input.trigger?(:Y) || Input.trigger?(:Z); end
    end
    class Scene_Skill; end
    class Window_Selectable
      def active; true; end
      def process_cursor_move; $done << :paged if Input.trigger?(:L); end
    end
    class Window_SkillCommand < Window_Selectable
      def process_handling; $done << :hidden if Input.trigger?(:A); end
    end
    class Window_EquipSlot < Window_Selectable
      def process_handling; $done << :unequipped if Input.trigger?(:A); end
    end
    class Window_EquipStone < Window_Selectable
      def process_handling; $done << :gem_out if Input.trigger?(:A); end
    end
    class Window_Message
      def wait(duration); $done << :skipped if Input.press?(:X); end
    end
    module Foo
      module JobChange
        class Window_SortEval
          def process_eval; $done << :sorted_before if Input.trigger?(:Y); end
        end
      end
      module Ability
        class Window_AbilityType
          def process_handling; $done << :ability_sets if Input.trigger?(:Z); end
        end
      end
    end
    class Window_Library_MainCommand < Window_Selectable
      def process_handling; $done << :scrolled_up if Input.press?(:Y); end
    end
    class Window_PokerManual
      def update; $done << :poker_rules if Input.trigger?(:A); end
    end
    class Window_PokerHelp
      def refresh; "\#{Vocab.key_a} : Game description"; end
    end
    module ShowKey_Help
      class << self
        def stype_disable; "\#{Vocab.key_a}:Hide in Battle + Disable in Auto Mode"; end
        def ability_form_call; "\#{Vocab.key_z}:Ability Set Function"; end
      end
    end
    module Vocab
      def self.key_a; "Shift"; end
      def self.key_x; "A"; end
      def self.key_y; "S"; end
      def self.key_z; "D"; end
    end
    class Game_Message
      attr_reader :texts
      def initialize; @texts = []; end
      def add(text); @texts << text; end
    end
  RUBY
end

# Runs a frame with keys held and the game's buttons the engine reports for them.
#
# @param keys [Array<Integer>] Windows' codes of the keys that went down.
# @param pressed [Array<Symbol>] The game's buttons the engine reports.
def keys_frame(keys, pressed = [])
  $keys = Hash[keys.map { |code| [code, 3] }]
  $held_keys = keys
  frame(pressed)
end

# Runs a block in a frame with keys held, and lets them go after.
#
# @param keys [Array<Integer>] Windows' codes of the keys.
# @param pressed [Array<Symbol>] The game's buttons the engine reports.
# @yield Runs as the game's scene in that frame.
# @return [Array<Symbol>] What the game did.
def with_keys(keys, pressed = [])
  $done = []
  keys_frame(keys, pressed)
  yield
  keys_frame([])
  $done
end

in_game_folder do
  tree = FakeTree.new
  dll = tree_dll(tree)
  dll.answer("input.controls") { |_layout| nil }
  dll.answer("keys.names") { |codes| codes.map { |code| { KEY_SHIFT => "Shift", KEY_CTRL => "Ctrl", KEY_F5 => "F5", KEY_F7 => "F7" }[code] || code.chr } }
  boot_tree(dll, :game => HOTKEY_GAME) do
    hotkeys = Mod_Framework::Hotkeys
    map = Scene_Map.new
    $scene_now = map
    frame

    check("each row follows its buttons and shows its keys, Shortcut on its own F in WASD",
          [hotkeys.label(:game_world_map), hotkeys.label(:game_shortcut), hotkeys.label(:game_stat_rates), hotkeys.label(:game_fullscreen),
           hotkeys.label(:game_shortcut, :wasd), hotkeys.label(:game_auto_mode, :wasd)], ["Q", "S or D", "Ctrl", "F5", "F", "Q"])

    page = Mod_Framework::HotkeysPage.rows(false)
    menu = page.index { |row| row[:heading] == "Menu" }
    under_menu = page[(menu + 1)..-1].take_while { |row| !row[:heading] }
    check("the page shows 34 game rows in Classic, Previous, Next, Use and Open last under Menu",
          [page.count { |row| row[:list_name] }, under_menu.last(4).map { |row| row[:list_name] }], [34, ["Previous", "Next", "Use", "Open"]])

    # Open follows S with nothing bound, also where the game reads D (Abilities) or Shift (Poker).
    abilities = Foo::Ability::Window_AbilityType.new
    rules = Window_PokerManual.new
    by_s = with_keys([KEY_S], [:Y]) { abilities.process_handling; rules.update }
    by_d_and_shift = with_keys([KEY_D, KEY_SHIFT], [:Z, :A]) { abilities.process_handling; rules.update }
    check("Open answers S in Abilities and Poker, not the game's D and Shift, and their key help names S",
          [by_s, by_d_and_shift, ShowKey_Help.ability_form_call, Window_PokerHelp.new.refresh],
          [[:ability_sets, :poker_rules], [], "S:Ability Set Function", "S : Game description"])

    # Open bound to 5 answers 5 and a pad's Y there, and neither S nor the game's D and Shift.
    hotkeys.bind(:game_open, KEY_FIVE)
    by_five = with_keys([KEY_FIVE]) { abilities.process_handling; rules.update }
    by_s = with_keys([KEY_S], [:Y]) { abilities.process_handling; rules.update }
    by_d_and_shift = with_keys([KEY_D, KEY_SHIFT], [:Z, :A]) { abilities.process_handling; rules.update }
    by_pad = with_keys([], [:Y]) { abilities.process_handling; rules.update }
    check("Open moved to 5 answers 5 and a pad's Y in Abilities and Poker, not S, D or Shift, and their key help names 5",
          [by_five, by_s, by_d_and_shift, by_pad, ShowKey_Help.ability_form_call, Window_PokerHelp.new.refresh],
          [[:ability_sets, :poker_rules], [], [], [:ability_sets, :poker_rules], "5:Ability Set Function", "5 : Game description"])

    # World Map bound to 7: Q opens no map, 7 does and so does a pad's L, and Q still pages a list.
    hotkeys.bind(:game_world_map, KEY_SEVEN)
    list = Window_Selectable.new(0, 0, 100, 100)
    by_q = with_keys([KEY_Q], [:L]) { map.update_draw_map; list.process_cursor_move }
    by_seven = with_keys([KEY_SEVEN]) { map.update_draw_map }
    by_pad = with_keys([], [:L]) { map.update_draw_map }
    check("World Map moved to 7 opens from 7 and a pad's L, while Q pages a list but opens no map, logged",
          [by_q, by_seven, by_pad, $logged.grep(/hotkey 7 pressed: \[Game Hotkeys\] Movement: World Map/).size], [[:paged], [:world_map], [:world_map], 1])

    # Remove bound to 8 hides a skill type in the skills screen and takes off the equipment and the
    # gem with 8, Shift doing none, and the skills help names 8.
    $scene_now = Scene_Skill.new
    hotkeys.bind(:game_remove, KEY_EIGHT)
    command = Window_SkillCommand.new(0, 0, 100, 100)
    slot = Window_EquipSlot.new(0, 0, 100, 100)
    stone = Window_EquipStone.new(0, 0, 100, 100)
    by_shift = with_keys([KEY_SHIFT], [:A]) { command.process_handling; slot.process_handling; stone.process_handling }
    by_eight = with_keys([KEY_EIGHT]) { command.process_handling; slot.process_handling; stone.process_handling }
    check("Remove moved to 8 hides a skill type and takes off the equipment and the gem with 8, not with Shift, and the skills help names 8",
          [by_shift, by_eight, ShowKey_Help.stype_disable], [[], [:hidden, :unequipped, :gem_out], "8:Hide in Battle + Disable in Auto Mode"])

    hotkeys.bind(:game_sort_skill_types, KEY_NINE)
    check("9 of Sort Skill Types is free for a row of another screen and taken for a row of Menu",
          [hotkeys.taken_keys(:game_gems_of_the_item).key?(KEY_NINE), hotkeys.taken_keys(:game_remove)[KEY_NINE]],
          [false, "[Game Hotkeys] Skills: Sort Skill Types"])

    # Previous bound to 6 sorts in Job Change and scrolls in the Library, and S does neither.
    hotkeys.bind(:game_previous, KEY_SIX)
    sorting = Foo::JobChange::Window_SortEval.new
    library = Window_Library_MainCommand.new(0, 0, 100, 100)
    by_s = with_keys([KEY_S], [:Y]) { sorting.process_eval; library.process_handling }
    by_six = with_keys([KEY_SIX]) { sorting.process_eval; library.process_handling }
    check("Previous moved to 6 sorts in Job Change and scrolls in the Library with 6, not with S", [by_s, by_six], [[], [:sorted_before, :scrolled_up]])

    # Fullscreen moved to F7 answers also while a framework window holds the game's buttons.
    $scene_now = map
    hotkeys.bind(:game_fullscreen, KEY_F7)
    Mod_Framework::UI::Engine::Capture.start(:test_window)
    $done = []
    keys_frame([KEY_F7])
    by_f7 = Input.trigger?(:F5)
    keys_frame([KEY_F5], [:F5])
    by_f5 = Input.trigger?(:F5)
    Mod_Framework::UI::Engine::Capture.stop(:test_window)
    check("Fullscreen moved to F7 answers from F7 over a framework window, and F5 does nothing", [by_f7, by_f5], [true, false])

    # Q on World Map's row puts it back on its button.
    row = Mod_Framework::Options.rows.find { |each| each[:action] == :game_world_map }
    own = row[:own_keys].call
    row[:on_change].call(KEY_Q)
    frame
    check("Q on World Map's row puts it back on its button, logged",
          [own.include?(KEY_Q), hotkeys.label(:game_world_map), $logged.grep(/put \[Game Hotkeys\] Movement: World Map back on its default \(Q\) in Classic/).size],
          [true, "Q", 1])

    # In WASD Skip holds Ctrl: Ctrl skips and held? follows it, 1 does neither; Shortcut answers F
    # and 2 does nothing; the guard's tip names Q.
    Mod_Framework::HotkeysPage.rows(false).first[:on_change].call("WASD")
    frame
    watched = $ticks.map { |tick| (tick["input"] || {})["watch"] }.compact.flatten
    check("the number keys of WASD's extra buttons are watched before one is held", [KEY_ONE, KEY_TWO, KEY_THREE] - watched, [])
    message = Window_Message.new
    $done = []
    keys_frame([KEY_CTRL])
    by_ctrl = hotkeys.held?(:game_skip_messages)
    message.wait(1)
    keys_frame([KEY_ONE], [:X])
    by_one = hotkeys.held?(:game_skip_messages)
    message.wait(1)
    keys_frame([])
    skipped = $done
    by_f = with_keys([KEY_F]) { map.update_change_party }
    by_two = with_keys([KEY_TWO], [:Y]) { map.update_change_party }
    buttons = Mod_Framework::UI::Engine::Buttons
    left_to_mods = [buttons.asked?(:Y), buttons.asked?(:Z)]
    tips = Game_Message.new
    tips.add(GUARD_TIP)
    check("in WASD Skip reads Ctrl, which skips while 1 does not, held? follows it, Shortcut answers F and 2 does nothing, leaving 2 and 3 to mods' keybinds, and the guard's tip names Q",
          [hotkeys.label(:game_skip_messages), skipped, by_ctrl, by_one, by_f, by_two, left_to_mods, tips.texts],
          ["Ctrl", [:skipped], true, false, [:next_party], [], [false, false], ["\\n<Guard>Try pressing Q when you're outside. It should display the world map and your current location."]])

    # Reset Keybinds in WASD puts Skip and Shortcut back on Ctrl and F and keeps Classic's keys.
    hotkeys.bind(:game_skip_messages, KEY_Z)
    hotkeys.bind(:game_shortcut, KEY_SEVEN)
    reset_row = hotkeys.reset_row("Options > Keybinds")
    hotkeys.reset(:wasd, "Options > Keybinds")
    frame
    check("Reset Keybinds in WASD puts Skip and Shortcut back on Ctrl and F and keeps the Classic keys, logged, its help by the layout",
          [hotkeys.label(:game_skip_messages), hotkeys.label(:game_shortcut), hotkeys.label(:game_remove, :classic),
           $logged.grep(/hotkeys: reset 2 hotkeys in WASD \(Options > Keybinds\): \[Game Hotkeys\] Movement: Shortcut 7 -> F, \[Game Hotkeys\] Dialogue: Skip Z -> Ctrl/).size,
           Mod_Framework::Options.help_text(reset_row)],
          ["Ctrl", "F", "8", 1, "Forgets the keys you bound in WASD; each keybind takes its WASD key again. Your Classic keys stay."])

    # State Info's places are the translation's, which this game lacks.
    details = Mod_Framework::Options.rows.find { |each| each[:action] == :game_state_info }
    check("a row whose places the game lacks keeps its button, logged, and its row tells why it cannot move",
          [$logged.grep(/hotkeys: this game has no Window_SkillList#process_handling; Menu: State Info follows its button only/).size,
           details[:fixed].call, Mod_Framework::Options.help_text(details).lines.first.strip],
          [1, "[Game Hotkeys] Menu: State Info cannot move in this game", "This keybind cannot move in this game."])
  end
end
