#----------------------------------------------------------------
#  controls_test.rb
#
#  Changelog:
#      Paulinchen  2026-11-15: Checked that a key help names the page pair Q/W in Classic and Q/R in WASD
#                            - Checked that on JoiPlay the game hotkeys keep their buttons and show no rows
#      Paulinchen  2026-11-14: Created
#
#----------------------------------------------------------------

# Covers controls.rbx in a booted game against FakeTree, as a player uses it: the row Controls under
# Mouse on Game Windows, Classic as the game's own input, the switch to WASD through the row with a
# held button that waits until it is let go, W A S D walking without A pressing the game's X, the
# number row's 1 as X, the names of the keys in WASD and the switch back; then a bad stored value,
# a game without the DLL, where no row shows and the layout stays Classic, and JoiPlay, where the
# game's own key uses keep their buttons and show no rows.

require_relative "game_lists_support"

# Windows' codes of the keys the player holds.
KEY_A = 0x41
KEY_ONE = 0x31

# The game's windows, and its options with Options > Mods holding no rows.
CONTROLS_GAME = lambda do
  define_game_lists
  Object.send(:remove_const, :NWConst) if Object.const_defined?(:NWConst)
  Object.class_eval("module NWConst; module Config; CONTENTS = [{ :key => :return }]; DATA = {}; DATA_TEXT = {}; DEFAULT = {}; MOD_CONTENTS = [{ :key => :return }]; end; end")
end

# Runs a frame with keys held and the game's buttons the engine reports for them.
#
# @param keys [Array<Integer>] Windows' codes of the keys held.
# @param pressed [Array<Symbol>] The game's buttons the engine reports, as F1 binds the keys.
def keys_frame(keys, pressed = [])
  $held_keys = keys
  frame(pressed)
end

in_game_folder do
  tree = FakeTree.new
  dll = tree_dll(tree)
  told = []
  dll.answer("input.controls") { |layout| told << layout; nil }
  boot_tree(dll, :game => CONTROLS_GAME) do
    ui = Mod_Framework::UI
    controls = ui::Engine::Controls
    frame

    names = Mod_Framework::Options.rows.map { |row| row[:name] }
    row = Mod_Framework::Options.rows.find { |each| each[:key] == :mf_ui_controls }
    check("Controls stands right under Mouse on Game Windows, on Classic, and C# is told so",
          [names.index("[Mod Framework] Controls") - names.index("[Mod Framework] Mouse on Game Windows"), row[:value].call, told],
          [1, "Classic", ["classic"]])

    # Classic is the game's own input: the engine's X for A is the game's X, and Z and X name confirm
    # and cancel.
    pair = ui::Engine::KeyHelp.new(:entries => [{ :button => [:L, :R], :text => "Character" }])
    keys_frame([KEY_A], [:X])
    check("in Classic the game reads its buttons as the engine reports them, named by F1's keys, the page pair with a slash",
          [Input.press?(:X), ui::Game.key_name(:C), ui.cancel_keys, pair.line], [true, "Z", "X or Numpad 0", "Q/W: Character"])

    # The player holds confirm on a gamepad while picking WASD: the press waits until it is let go.
    keys_frame([], [:C])
    row[:on_change].call("WASD")
    keys_frame([], [:C])
    held_through = [Input.trigger?(:C), Input.press?(:C)]
    keys_frame([])
    keys_frame([], [:C])
    check("a confirm held through the switch counts only once let go and pressed again", [held_through, Input.trigger?(:C)], [[false, false], true])
    check("the switch is kept, told to C# and logged with where it was made",
          [$files.values.map { |values| values["ui_controls"] }.compact, told.last, $logged.grep(/controls: Classic -> WASD \(Options > Mods\), saved to Mod_Framework.ini/).size],
          [["wasd"], "wasd", 1])

    # In WASD the player walks left with A, which F1 binds to X: the hero walks and nothing presses X;
    # the number row's 1 is X.
    keys_frame([KEY_A], [:X])
    walked = [Input.press?(:LEFT), Input.dir4, Input.press?(:X)]
    keys_frame([], [])
    keys_frame([KEY_ONE], [])
    check("A walks left without pressing X, and 1 presses X", [walked, Input.trigger?(:X)], [[true, 4, false], true])
    check("the keys are named by the WASD layout", [ui::Game.key_name(:C), ui::Game.key_name(:Y), ui.cancel_keys, pair.line], ["E", "2", "Esc or Numpad 0", "Q/R: Character"])

    keys_frame([])
    row[:on_change].call("Classic")
    keys_frame([KEY_A], [:X])
    check("back in Classic the engine's X counts again and Classic is kept", [Input.press?(:X), controls.layout, told.last], [true, "classic", "classic"])
  end
end

# A stored value that names no layout is Classic, logged.
in_game_folder do
  tree = FakeTree.new
  dll = tree_dll(tree)
  dll.answer("ini.read") { |(path)| path.to_s.include?("Mod_Framework") ? { "ui_controls" => "arrows" } : {} }
  dll.answer("input.controls") { |_layout| nil }
  boot_tree(dll, :game => CONTROLS_GAME) do
    frame
    check("a stored value that names no layout is Classic, logged",
          [Mod_Framework::UI::Engine::Controls.layout, $logged.grep(/controls: "arrows" in Mod_Framework.ini is no layout; Classic is used/).size], ["classic", 1])
  end
end

# Without the DLL there is no row and the layout is Classic, logged once.
in_game_folder do
  boot_tree(FakeBridge.new, :dll => false, :game => CONTROLS_GAME) do
    frame
    check("without the DLL no Controls row shows, the layout is Classic and the log says why",
          [Mod_Framework::Options.rows.any? { |row| row[:key] == :mf_ui_controls }, Mod_Framework::UI::Engine::Controls.layout,
           own_log.grep(/controls: WASD needs the framework's DLL; Classic is used/).size],
          [false, "classic", 1])
  end
end

# The engine's Input on JoiPlay, which the framework reads the devices from there.
JOIPLAY_GAME = lambda do
  CONTROLS_GAME.call
  Object.class_eval <<-RUBY
    module Input
      MOUSELEFT = :MOUSELEFT
      MOUSERIGHT = :MOUSERIGHT
      def self.pressex?(_code); false; end
      def self.mouse_x; 0; end
      def self.mouse_y; 0; end
      def self.scroll_v; 0; end
    end
  RUBY
end

# On JoiPlay the framework's library runs, but the game's own key uses keep their buttons: no Game
# Hotkeys group and no game hotkey row, nothing wrapped, logged; the framework's own hotkeys keep
# their rows.
in_game_folder do
  tree = FakeTree.new
  dll = tree_dll(tree)
  dll.answer("input.controls") { |_layout| nil }
  boot_tree(dll, :game => JOIPLAY_GAME, :platform => "joiplay") do
    frame
    options = Mod_Framework::Options
    check("on JoiPlay no Game Hotkeys group or row shows and nothing is wrapped, logged, while the framework's own hotkeys keep their rows",
          [options.mods.include?("Game Hotkeys"), options.rows.any? { |row| row[:action].to_s.start_with?("game_") },
           $logged.grep(/the game's own key uses keep their buttons on JoiPlay/).size,
           options.rows.any? { |row| row[:name].to_s.start_with?("[Mod Framework Hotkeys]") }],
          [false, false, 1, true])
  end
end
