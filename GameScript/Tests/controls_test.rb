#----------------------------------------------------------------
#  controls_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Expected the rows Mouse and Click walk under Layout
#      Paulinchen  2026-12-24: Checked that a kept WASD is still WASD after the start
#      Paulinchen  2026-12-21: Expected UI Additions' quickslots on the Keybinds page on JoiPlay
#      Paulinchen  2026-11-15: Walked up with I once the WASD row Up holds it, W walking no more
#                            - Picked the layout in the row Layout of the Keybinds page, which Options > Mods no longer holds
#                            - Read the page as the Keybinds page
#                            - Checked that on JoiPlay the Hotkeys page shows the framework's hotkeys alone
#                            - Checked that a key help names the page pair Q/W in Classic and Q/R in WASD
#                            - Checked that on JoiPlay the game hotkeys keep their buttons and show no rows
#      Paulinchen  2026-11-14: Created
#
#----------------------------------------------------------------

# Covers controls.rbx in a booted game against FakeTree, as a player uses it: the row Layout first on
# the Keybinds page and no Controls row in Options > Mods, Classic as the game's own input, the
# switch to WASD through the row with a held button that waits until it is let go, W A S D walking
# without A pressing the game's X, the number row's 1 as X, the names of the keys in WASD, Up moved
# to I walking up where W no longer does, and the switch back; then a kept WASD at the next start, a
# bad stored value, a game without the DLL, where no Layout row shows and the layout stays Classic,
# and JoiPlay, where the game's own key uses keep their buttons and show no rows.

require_relative "game_lists_support"

# Windows' codes of the keys the player holds.
KEY_A = 0x41
KEY_W = 0x57
KEY_I = 0x49
KEY_ONE = 0x31

# The keys of WASD's rows on their defaults: W, S, A, D, E and Esc.
WASD_ROWS = [0x57, 0x53, 0x41, 0x44, 0x45, 0x1B]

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
  dll.answer("keys.names") { |codes| codes.map { |code| { 0x1B => "Esc" }[code] || code.chr } }
  boot_tree(dll, :game => CONTROLS_GAME) do
    ui = Mod_Framework::UI
    controls = ui::Engine::Controls
    frame

    page = Mod_Framework::HotkeysPage.rows(false)
    row = page.first
    check("Layout is the Keybinds page's first row, on Classic, Options > Mods holds no Controls row, and C# is told so",
          [page.first(4).map { |each| each[:name] }, Mod_Framework::Options.value_text(row), Mod_Framework::Options.rows.map { |each| each[:name] }.include?("[Mod Framework] Controls"), told],
          [["Layout", "Mouse", "Click walk", "Reset Keybinds"], "Classic", false, [["classic", WASD_ROWS]]])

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
          [$files.values.map { |values| values["ui_controls"] }.compact, told.last, $logged.grep(/controls: Classic -> WASD \(Options > Keybinds\), saved to Mod_Framework.ini/).size],
          [["wasd"], ["wasd", WASD_ROWS], 1])

    # In WASD the player walks left with A, which F1 binds to X: the hero walks and nothing presses X;
    # the number row's 1 is X.
    keys_frame([KEY_A], [:X])
    walked = [Input.press?(:LEFT), Input.dir4, Input.press?(:X)]
    keys_frame([], [])
    keys_frame([KEY_ONE], [])
    check("A walks left without pressing X, and 1 presses X", [walked, Input.trigger?(:X)], [[true, 4, false], true])
    check("the keys are named by the WASD layout", [ui::Game.key_name(:C), ui::Game.key_name(:Y), ui.cancel_keys, pair.line], ["E", "2", "Esc or Numpad 0", "Q/R: Character"])

    # Up moved to I, as Save binds it: I walks up, W no longer does, and C# is told the new keys.
    Mod_Framework::Hotkeys.bind(:game_up, KEY_I)
    keys_frame([KEY_I])
    by_i = [Input.press?(:UP), Input.dir4]
    keys_frame([KEY_W])
    by_w = Input.press?(:UP)
    check("Up moved to I walks up by I, W walks no more, and C# is told the WASD keys, logged",
          [by_i, by_w, told.last, $logged.grep(/controls: the WASD keys: UP I, DOWN S/).size], [[true, 8], false, ["wasd", [KEY_I] + WASD_ROWS.drop(1)], 1])

    keys_frame([])
    row[:on_change].call("Classic")
    keys_frame([KEY_A], [:X])
    check("back in Classic the engine's X counts again and Classic is kept", [Input.press?(:X), controls.layout, told.last.first], [true, "classic", "classic"])
  end
end

# A kept WASD is the layout after the next start: no script reads it before the DLL runs.
in_game_folder do
  tree = FakeTree.new
  dll = tree_dll(tree)
  told = []
  dll.answer("ini.read") { |(path)| path.to_s.include?("Mod_Framework") ? { "ui_controls" => "wasd" } : {} }
  dll.answer("input.controls") { |layout| told << layout.first; nil }
  boot_tree(dll, :game => CONTROLS_GAME) do
    frame
    check("a kept WASD is still WASD after the start, and C# is told so", [Mod_Framework::UI::Engine::Controls.layout, told.last], %w[wasd wasd])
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
    check("without the DLL no Layout row shows, the layout is Classic and the log says why",
          [Mod_Framework::HotkeysPage.rows(false).any? { |row| row[:name] == "Layout" }, Mod_Framework::UI::Engine::Controls.layout,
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

# On JoiPlay the framework's library runs, but the game's own key uses keep their buttons: the
# Keybinds page shows the framework's own hotkeys and UI Additions' quickslots, without Layout, Reset
# Keybinds or a game hotkey row, and nothing is wrapped, logged.
in_game_folder do
  tree = FakeTree.new
  dll = tree_dll(tree)
  dll.answer("input.controls") { |_layout| nil }
  boot_tree(dll, :game => JOIPLAY_GAME, :platform => "joiplay") do
    frame
    page = Mod_Framework::HotkeysPage.rows(false)
    check("on JoiPlay the Keybinds page shows the framework's keybinds under its title and UI Additions' under theirs, no Layout or Reset Keybinds row, " \
          "and nothing is wrapped, logged",
          [page.first[:heading], page.drop(1).map { |row| row[:name].to_s[/\A\[[^\]]+\]/] }.uniq, page.any? { |row| row[:key] == :mf_reset_hotkeys },
           page.any? { |row| row[:name] == "Layout" }, $logged.grep(/the game's own key uses keep their buttons on JoiPlay/).size],
          ["Mod Framework", ["[Mod Framework Hotkeys]", nil, "[UI Additions]"], false, false, 1])
  end
end
