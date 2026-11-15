#----------------------------------------------------------------
#  game_hotkeys_test.rb
#
#  Changelog:
#      Paulinchen  2026-11-14: Created
#
#----------------------------------------------------------------

# Covers game_hotkeys.rbx in a booted game against FakeTree, as a player moves the game's own uses:
# each use follows its button and shows its keys by the layout; World Map bound to 7 opens the map
# from 7 and a pad's L but not from Q, while Q still pages a list; Hide Skill Type bound to 8 answers
# 8 in the skills screen and the game's help names 8, a use of another menu screen shares 8 and one
# of the map may not; Fullscreen moved to F7 answers over a framework window and F5 does nothing;
# Q on World Map's row puts it back; in WASD Skip Messages bound to Z skips from Z, held? follows it,
# a story tip names the WASD key, and Reset Hotkeys forgets the WASD keys alone; a use whose place
# the game lacks keeps its button, logged, and its row only buzzes.

require_relative "game_lists_support"

# Windows' codes of the keys the test presses.
KEY_Q = 0x51
KEY_Z = 0x5A
KEY_SEVEN = 0x37
KEY_EIGHT = 0x38
KEY_SHIFT = 0x10
KEY_F5 = 0x74
KEY_F7 = 0x76

# The guard's tip on map 5 as the game writes it.
GUARD_TIP = "\\n<Guard>Try pressing Q or W when you're outside. It should display the world map and your current location."

# The game's places the test runs: the map's world map and next party, a list's paging, the skills
# screen's commands and their help, a message window's wait, its key names and its messages.
HOTKEY_GAME = lambda do
  define_game_lists
  [:NWConst, :Scene_Map, :Scene_Skill, :Window_SkillCommand, :ShowKey_Help, :Vocab, :Game_Message].each do |name|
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
      def process_cursor_move; $done << :paged if Input.trigger?(:L); end
    end
    class Window_SkillCommand < Window_Selectable
      def process_handling; $done << :hidden if Input.trigger?(:A); end
    end
    class Window_Message
      def wait(duration); $done << :skipped if Input.press?(:X); end
    end
    module ShowKey_Help
      class << self
        def stype_disable; "\#{Vocab.key_a}:Hide in Battle + Disable in Auto Mode"; end
      end
    end
    module Vocab
      def self.key_a; "Shift"; end
      def self.key_x; "A"; end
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
  dll.answer("keys.names") { |codes| codes.map { |code| { KEY_SHIFT => "Shift", KEY_F5 => "F5", KEY_F7 => "F7" }[code] || code.chr } }
  boot_tree(dll, :game => HOTKEY_GAME) do
    hotkeys = Mod_Framework::Hotkeys
    game = Mod_Framework::GameHotkeys
    map = Scene_Map.new
    $scene_now = map
    frame

    check("each use follows its button and shows its keys",
          [hotkeys.label(:game_map_world_map), hotkeys.label(:game_map_next_party), hotkeys.label(:game_equip_stat_rates), hotkeys.label(:game_game_window_fullscreen),
           hotkeys.label(:game_map_next_party, :wasd)], ["Q", "S or D", "Ctrl", "F5", "2 or 3"])

    # World Map bound to 7: Q opens no map, 7 does and so does a pad's L, and Q still pages a list.
    hotkeys.bind(:game_map_world_map, KEY_SEVEN)
    list = Window_Selectable.new(0, 0, 100, 100)
    by_q = with_keys([KEY_Q], [:L]) { map.update_draw_map; list.process_cursor_move }
    by_seven = with_keys([KEY_SEVEN]) { map.update_draw_map }
    by_pad = with_keys([], [:L]) { map.update_draw_map }
    check("World Map moved to 7 opens from 7 and a pad's L, while Q pages a list but opens no map, logged",
          [by_q, by_seven, by_pad, $logged.grep(/hotkey 7 pressed: \[Game Hotkeys\] Map: World Map/).size], [[:paged], [:world_map], [:world_map], 1])

    # Hide Skill Type bound to 8: 8 hides in the skills screen, Shift does not, and the game's help
    # there names 8.
    $scene_now = Scene_Skill.new
    hotkeys.bind(:game_skills_hide_skill_type, KEY_EIGHT)
    command = Window_SkillCommand.new(0, 0, 100, 100)
    by_shift = with_keys([KEY_SHIFT], [:A]) { command.process_handling }
    by_eight = with_keys([KEY_EIGHT]) { command.process_handling }
    check("Hide Skill Type moved to 8 hides from 8, not Shift, and the game's help names 8",
          [by_shift, by_eight, ShowKey_Help.stype_disable], [[], [:hidden], "8:Hide in Battle + Disable in Auto Mode"])
    check("8 is free for a use of another menu screen and taken for one of the map",
          [hotkeys.taken_keys(:game_equip_remove_equipment).key?(KEY_EIGHT), hotkeys.taken_keys(:game_map_next_party)[KEY_EIGHT]],
          [false, "[Game Hotkeys] Skills: Hide Skill Type"])

    # Fullscreen moved to F7 answers also while a framework window holds the game's buttons.
    $scene_now = map
    hotkeys.bind(:game_game_window_fullscreen, KEY_F7)
    Mod_Framework::UI::Engine::Capture.start(:test_window)
    $done = []
    keys_frame([KEY_F7])
    by_f7 = Input.trigger?(:F5)
    keys_frame([KEY_F5], [:F5])
    by_f5 = Input.trigger?(:F5)
    Mod_Framework::UI::Engine::Capture.stop(:test_window)
    check("Fullscreen moved to F7 answers from F7 over a framework window, and F5 does nothing", [by_f7, by_f5], [true, false])

    # Q on World Map's row puts it back on its button.
    row = Mod_Framework::Options.rows.find { |each| each[:action] == :game_map_world_map }
    own = row[:own_keys].call
    row[:on_change].call(KEY_Q)
    frame
    check("Q on World Map's row puts it back on its button, logged",
          [own.include?(KEY_Q), hotkeys.label(:game_map_world_map), $logged.grep(/put \[Game Hotkeys\] Map: World Map back on its default \(Q\) in Classic/).size],
          [true, "Q", 1])

    # In WASD Skip Messages bound to Z skips from Z and held? follows it; the guard's tip names Q.
    Mod_Framework::Options.rows.find { |each| each[:key] == :mf_ui_controls }[:on_change].call("WASD")
    frame
    hotkeys.bind(:game_skip_messages, KEY_Z)
    message = Window_Message.new
    $done = []
    keys_frame([KEY_Z])
    held = hotkeys.held?(:game_skip_messages)
    message.wait(1)
    keys_frame([])
    tips = Game_Message.new
    tips.add(GUARD_TIP)
    check("in WASD Skip Messages moved to Z skips from Z, held? follows it, and the guard's tip names Q",
          [$done, held, tips.texts], [[:skipped], true, ["\\n<Guard>Try pressing Q when you're outside. It should display the world map and your current location."]])

    # Reset Hotkeys in WASD forgets the WASD keys alone.
    reset_row = Mod_Framework::Options.rows.find { |each| each[:key] == :mf_reset_hotkeys }
    hotkeys.reset(:wasd, "Options > Mods")
    frame
    check("Reset Hotkeys forgets the keys bound in WASD and keeps Classic's, logged, its help by the layout",
          [hotkeys.label(:game_skip_messages), hotkeys.label(:game_skills_hide_skill_type, :classic), $logged.grep(/hotkeys: reset 1 hotkeys in WASD \(Options > Mods\): \[Game Hotkeys\] Messages: Skip Messages Z -> 1/).size,
           Mod_Framework::Options.help_text(reset_row)],
          ["1", "8", 1, "Forgets the keys you bound in WASD; each hotkey takes its WASD key again. Your Classic keys stay."])

    # Skill Details' place is the translation's, which this game lacks.
    details = Mod_Framework::Options.rows.find { |each| each[:action] == :game_skills_skill_details }
    check("a use whose places the game lacks keeps its button, logged, and its row tells why it cannot move",
          [$logged.grep(/hotkeys: this game has no Window_SkillList#process_handling; Skills: Skill Details follows its button only/).size,
           details[:fixed].call, Mod_Framework::Options.help_text(details).lines.first.strip],
          [1, "[Game Hotkeys] Skills: Skill Details cannot move in this game", "This game has no Skill Details to move."])
    check("a screen's page lists its uses by name and its row tells how many are moved",
          [game.page_rows("Map").map { |each| each[:name] }, game.moved_text("Skills"), game.screen_help("Map")],
          [["Dash", "World Map", "Pocket Castle", "Next Party"], "", "Dash, World Map, Pocket Castle, Next Party."])
  end
end
