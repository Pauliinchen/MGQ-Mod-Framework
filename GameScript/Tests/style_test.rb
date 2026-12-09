#----------------------------------------------------------------
#  style_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-09: Loaded the frame times, which the hooks call
#      Paulinchen  2026-11-18: Expected the close hints with a capital
#      Paulinchen  2026-11-15: Loaded the built-in looks before the theme
#                            - Drew a box in Monarch without the DLL and a frame in Legacy's palette
#                            - Dropped the checks of the motion of a sprite, which went
#      Paulinchen  2026-11-14: Loaded the layout of the keyboard, which the input reads through
#      Paulinchen  2026-11-07: Typed through the framework's text box in place of a flag of another mod
#      Paulinchen  2026-11-06: Called the engine's classes by their names under UI::Engine
#      Paulinchen  2026-11-05: Loaded the text script the plate measures with
#      Paulinchen  2026-11-04: Kept a few flows of drawing a box, the hints and a motion and checked each outcome on its own
#                            - Took the sprite from the game's stand-ins
#                            - Rewrote the checks as flow tests of drawing a box, the hints and a motion
#                            - Checked the motion of a sprite in two checks
#                            - Loaded the engine script before the input script
#      Paulinchen  2026-11-01: Checked the keys that leave a text field named before it types
#                            - Checked the hint of a part that goes back on cancel
#      Paulinchen  2026-10-31: Checked the cancel keys and the close hint as F1 binds the game's cancel
#      Paulinchen  2026-10-28: Created
#
#----------------------------------------------------------------

# Covers style.rbx: a box drawn in the player's preset and in another one, the plate and the
# scrollbar; and the cancel keys and the close hint of input.rbx that every hint names.

require_relative "bridge_support"
require_relative "game_support"

load_scripts "logging", "hooks", "frame_times", "run", "bridge", "settings", "engine", "input", "controls", "text", "style", "theme_presets", "theme"
ui = Mod_Framework::UI
style = ui::Engine::Style
theme = ui::Engine::Theme
Mod_Framework::Log.define_singleton_method(:write) { |_line| nil }

# A box drawn in the player's preset, which stays Monarch without the DLL whatever is picked, and in
# another one.
theme.apply("Legacy", "a test")
bitmap = Bitmap.new(100, 50)
style.draw_box(bitmap, 0, 0, 100, 50)
check("a box draws in Monarch without the DLL though Legacy is picked", [bitmap.fills.first[4], style.frame_width], [[36, 10, 14, 235], 2])
legacy = theme.palette(theme.preset_from(theme::BUILT_INS[1]))
bitmap.clear
style.draw_frame(bitmap, 0, 0, 100, 50, nil, legacy)
check("a frame given Legacy's palette is its grey edge alone, one pixel wide", [bitmap.fills.map { |fill| fill[4] }.uniq, style.frame_width(legacy)], [[[140, 140, 140, 220]], 1])

# The plate and the scrollbar.
bitmap.clear
check("a plate fills the text's width with the padding on either side, centered", style.draw_plate(bitmap, 10, 5, 200, 20, "abcd").to_a, [80, 5, 60, 20])
bitmap.clear
style.draw_scrollbar(bitmap, 10, 20, 100, 0, 10, 10)
style.draw_scrollbar(bitmap, 10, 20, 100, 30, 10, 40)
check("a scrollbar draws its track and its thumb at the end", bitmap.fills.map { |fill| fill[0, 4] }, [[10, 20, 4, 100], [10, 95, 4, 25]])

# The hints name the game's own cancel keys, the keys F1 binds and Esc while a text field types.
check("the hints name the game's X and Numpad 0", ui.close_hint("a click outside"), "X, Numpad 0 or a click outside: Close")
ui::Engine::Pad.assign("B" => [0x1B, 0x60, 0x2D, 0x41], "C" => [0x20, 0x0D, 0x5A, 0x58])
check("after F1 binds A to cancel the hints name A", ui.close_hint("F11"), "A, Numpad 0 or F11: Close")
ui::Engine::TextEdit.open = :field
check("while a text field types the hint names Esc", ui.close_hint, "Esc or Numpad 0: Close")
ui::Engine::TextEdit.release(:field)
ui::Engine::Pad.assign("B" => [0x1B, 0x60, 0x2D, 0x58])
