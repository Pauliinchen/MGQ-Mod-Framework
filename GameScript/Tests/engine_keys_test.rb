#----------------------------------------------------------------
#  engine_keys_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-02: Named the engine row Engine Display Mode
#      Paulinchen  2026-11-15: Moved Engine Fullscreen by its fixed action
#                            - Read the rows of Game Window from the rows of Options > Mods, as the screen pages went
#      Paulinchen  2026-11-14: Created
#
#----------------------------------------------------------------

# Covers engine_keys.rbx in a booted game against FakeTree, as a player moves the engine's own keys:
# untouched, the DLL hears nothing and the rows show F1, F2, F12 and Alt+Enter; Back to Title moved
# to F7 tells the DLL, logged, and while F7 is held the game's buttons stay idle and the press is
# logged; Engine Display Mode moved to F9 goes back on its row by the chord Alt+Enter.

require_relative "game_lists_support"

# The game's options menu, which Options > Mods lists its rows in.
ENGINE_GAME = lambda do
  define_game_lists
  Object.send(:remove_const, :NWConst) if Object.const_defined?(:NWConst)
  Object.class_eval <<-RUBY
    module NWConst; module Config; CONTENTS = [{ :key => :return }]; DATA = {}; DATA_TEXT = {}; DEFAULT = {}; MOD_CONTENTS = [{ :key => :return }]; end; end
  RUBY
end

# Windows' codes of the keys the test presses, and the chord Alt+Enter as a key row takes it.
KEY_F7 = 0x76
KEY_F9 = 0x78
ALT_ENTER = 0x10D

in_game_folder do
  tree = FakeTree.new
  dll = tree_dll(tree)
  told = []
  dll.answer("window.engine_keys") { |moves| told << moves; true }
  dll.answer("input.controls") { |_layout| nil }
  dll.answer("keys.names") { |codes| codes.map { |code| { KEY_F7 => "F7", KEY_F9 => "F9", ALT_ENTER => "Alt+Enter" }[code] || code.to_s } }
  boot_tree(dll, :game => ENGINE_GAME) do
    hotkeys = Mod_Framework::Hotkeys
    frame
    rows = Mod_Framework::Options.rows.select { |row| row[:name].to_s.start_with?("[Game Hotkeys] Game Window: ") }
    check("untouched, the DLL hears nothing, and the engine's rows show their own keys",
          [told, $logged.grep(/engine keys: none moved/).size, rows.map { |row| row[:name].sub("[Game Hotkeys] Game Window: ", "") }[2..-1], rows.map { |row| row[:label].call }[2..-1]],
          [[], 1, ["Key Settings", "Frame Rate", "Back to Title", "Engine Display Mode"], ["F1", "F2", "F12", "Alt+Enter"]])

    # Back to Title moved to F7: the DLL is told, and F7 held keeps the game's buttons idle.
    rows[4][:on_change].call(KEY_F7)
    frame
    $keys = { KEY_F7 => 3 }
    frame([:C])
    confirmed = Input.trigger?(:C)
    $keys = {}
    frame([:C])
    check("Back to Title moved to F7 tells the DLL, F7 held keeps the game's buttons idle, both logged",
          [told.last, confirmed, Input.trigger?(:C), $logged.grep(/engine keys: F12 moved to F7/).size,
           $logged.grep(/engine keys: engine key F7 pressed: \[Game Hotkeys\] Game Window: Back to Title \(F12\)/).size],
          [[0, 0, KEY_F7, 0, false], false, true, 1, 1])

    # Engine Display Mode moved to F9 goes back by Alt+Enter on its row.
    hotkeys.bind(:game_engine_fullscreen, KEY_F9)
    frame
    moved = told.last
    own = rows[5][:own_keys].call
    rows[5][:on_change].call(ALT_ENTER)
    frame
    frame
    check("Engine Display Mode moved to F9 goes back on its row by Alt+Enter, logged",
          [moved, own, rows[5][:label].call, told.last, $logged.grep(/put \[Game Hotkeys\] Game Window: Engine Display Mode back on its default \(Alt\+Enter\) in Classic/).size,
           $logged.grep(/engine keys: Alt\+Enter back on Alt\+Enter/).size],
          [[0, 0, KEY_F7, KEY_F9, false], [ALT_ENTER], "Alt+Enter", [0, 0, KEY_F7, 0, false], 1, 1])
  end
end
