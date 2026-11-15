#----------------------------------------------------------------
#  hotkeys_layout_test.rb
#
#  Changelog:
#      Paulinchen  2026-11-15: Kept Second on 1 in WASD, where it fires on a free map and gives way to a screen that reads X
#                            - Picked the layout in the row Layout of the Keybinds page
#      Paulinchen  2026-11-14: Created
#
#----------------------------------------------------------------

# Covers the key per layout of every hotkey in a booted game against FakeTree, as a player and a
# mod meet it: a mod's hotkeys with and without a WASD key fire on their Classic keys, then on their
# WASD keys after the switch, one on 1 keeping it and giving way to a screen that reads X, logged
# once; a key
# bound in one layout never counts in the other, its own default puts it back, and held? follows the
# key of the layout in use; a hotkey remembered by an older framework, with five fields, reads its
# WASD key from its default.

require_relative "tree_support"

# Windows' codes of the keys the test presses.
KEY_R = 0x52
KEY_F = 0x46
KEY_ONE = 0x31
KEY_NINE = 0x39
KEY_EIGHT = 0x38
KEY_C = 0x43
KEY_E = 0x45

# The keys the framework reads itself in each layout, as the DLL judges them.
FRAMEWORK_KEYS = { "classic" => [0x51, 0x57, 0x5A, 0x58, 0x09, 0x0D, 0x20], "wasd" => [0x57, 0x41, 0x53, 0x44, 0x45, 0x52, 0x51, 0x09, 0x0D, 0x20] }

# The keys of the game's buttons in each layout, which no hotkey row binds.
GAME_KEYS = { "classic" => [0x41, 0x53, 0x44, 0x10], "wasd" => [0x31, 0x32, 0x33, 0x10] }

# The test mod: First on R in Classic and F in WASD, Second on 1 without a WASD key, Third on 9.
WASD_TEST_MOD = <<-RUBY
  $fired = []
  Mod_Framework::Hotkeys.define(:wasd_test_first, :key => "R", :wasd_key => "F", :name => "[WASD Test Hotkeys] First") { $fired << :first }
  Mod_Framework::Hotkeys.define(:wasd_test_second, :key => "1", :name => "[WASD Test Hotkeys] Second") { $fired << :second }
  Mod_Framework::Hotkeys.define(:wasd_test_third, :key => "9", :name => "[WASD Test Hotkeys] Third") { $fired << :third }
RUBY

# The game's options with Options > Mods holding no rows, and the test mod in Patch.
LAYOUT_GAME = lambda do
  [:NWConst, :Scene_Map].each { |name| Object.send(:remove_const, name) if Object.const_defined?(name) }
  Object.class_eval("class Scene_Map; end; module NWConst; module Config; CONTENTS = [{ :key => :return }]; DATA = {}; DATA_TEXT = {}; DEFAULT = {}; MOD_CONTENTS = [{ :key => :return }]; end; end")
  put_mod("WASD_Test", WASD_TEST_MOD)
end

# Presses a key for one frame and lets it go in the next.
#
# @param code [Integer] Windows' code of the key.
def press(code)
  $keys = { code => 3 }
  frame
  $keys = nil
  frame
end

# Picks a layout in the row Layout of the Keybinds page, as the player does.
#
# @param name [String] "Classic" or "WASD".
def pick_layout(name)
  Mod_Framework::HotkeysPage.rows(false).first[:on_change].call(name)
  frame
end

in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  fake.answer("input.controls") { |_layout| nil }
  fake.answer("keys.judge") do |request|
    code, layout = request.is_a?(Array) ? request : [request, Mod_Framework::UI::Engine::Controls.layout]
    next "keep" if code == 0x1B
    next "framework" if FRAMEWORK_KEYS[layout].include?(code)

    GAME_KEYS[layout].include?(code) ? "game" : "bind"
  end
  fake.answer("ini.read") do |(path)|
    $files[path] || (path.to_s.include?("Mod_Framework.ini") ? { "hotkey.old_mod_open" => "Old_Mod\t69\t69\t[Old Mod] Open\tOpens it." } : {})
  end
  boot_tree(fake, :game => LAYOUT_GAME) do
    hotkeys = Mod_Framework::Hotkeys
    $scene_now = Scene_Map.new
    frame

    # In Classic R fires First and 1 fires Second.
    press(KEY_R)
    press(KEY_ONE)
    check("in Classic each hotkey fires on its key", $fired, [:first, :second])

    # In WASD R pages and fires nothing, F fires First, and Second keeps 1, which fires it on a free
    # map and gives way to a screen that reads X, the game's button there.
    pick_layout("WASD")
    $fired.clear
    press(KEY_R)
    press(KEY_F)
    press(KEY_ONE)
    2.times do
      Input.trigger?(:X)
      press(KEY_ONE)
    end
    check("in WASD First fires on its WASD key and Second keeps 1, which gives way to a screen that reads X, logged once",
          [$fired, hotkeys.label(:wasd_test_second),
           $logged.grep(/hotkeys: hotkey 1 \(\[WASD Test Hotkeys\] Second\) ignored: the game's screen uses the game's X button/).size],
          [[:first, :second], "1", 1])

    # A key bound in WASD leaves the Classic key alone; First's own WASD default puts it back.
    hotkeys.bind(:wasd_test_first, KEY_EIGHT)
    bound = [hotkeys.code(:wasd_test_first), hotkeys.code(:wasd_test_first, :classic)]
    hotkeys.bind(:wasd_test_first, KEY_F)
    frame
    check("a key bound in WASD keeps the Classic key, and the WASD default puts it back, logged",
          [bound, hotkeys.code(:wasd_test_first), $logged.grep(/put \[WASD Test Hotkeys\] First back on its default \(F\) in WASD/).size],
          [[KEY_EIGHT, KEY_R], KEY_F, 1])

    # held? follows the key of the layout in use.
    $keys = { KEY_F => 1 }
    frame
    held = hotkeys.held?(:wasd_test_first)
    $keys = nil
    frame
    check("held? tells First held by its WASD key", [held, hotkeys.held?(:wasd_test_first)], [true, false])

    # Second bound to C in Classic does not reach WASD, where it keeps 1 (answer A6).
    pick_layout("Classic")
    hotkeys.bind(:wasd_test_second, KEY_C)
    pick_layout("WASD")
    in_wasd = hotkeys.label(:wasd_test_second)
    pick_layout("Classic")
    check("a key bound in Classic counts in Classic only", [in_wasd, hotkeys.label(:wasd_test_second)], ["1", "C"])

    # A hotkey remembered by an older framework, five fields, gets its WASD key from its default:
    # E, which WASD takes for confirm, leaves it none there.
    entry = hotkeys.remembered_entry(:old_mod_open)
    check("a remembered line of five fields keeps its Classic key and has none in WASD", [entry[:classic_code], entry[:wasd_code]], [KEY_E, 0])
    check("the remembered line of a hotkey now holds both layouts' keys",
          $files.values.map { |values| values["hotkey.wasd_test_first"] }.compact.last.split("\t").values_at(1, 2, 5, 6), ["82", "82", "70", "70"])
  end
end
