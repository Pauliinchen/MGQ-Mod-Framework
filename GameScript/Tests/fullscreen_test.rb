#----------------------------------------------------------------
#  fullscreen_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-21: Took the stand-ins of the screen's tests from screen_support.rb
#      Paulinchen  2026-12-09: Loaded the frame times, which the hooks call
#      Paulinchen  2026-12-03: Checked that Borderless takes the monitor's largest 4:3 canvas past Resolution's and Display Mode lists its values
#      Paulinchen  2026-12-02: Checked that the Display Mode row switches between the window and the framework's fullscreen
#                            - Checked that the Resolution row lists its sizes on the title screen
#                            - Checked that Fullscreen++ takes the window's borders the DLL reports
#                            - Checked that the engine's drawing areas follow the screen shown, also after a failed change
#                            - Created
#
#----------------------------------------------------------------

# Covers the framework's fullscreen at 640x480 against the game's Fullscreen++ and FakeBridge: a
# start that Game.ini keeps in fullscreen shows the framework's fullscreen at the monitor's largest
# 4:3 canvas, past the largest Resolution, drawn sharp at its factor, not Fullscreen++'s stretched
# picture; the fullscreen key leaves it for the 640x480 window as Fullscreen++ sizes it, its ratio
# and Game.ini values kept, and goes back in; the engine's fullscreen keybind switches the same fullscreen; a monitor without a
# fullscreen above 640x480 refuses it with one log line; the engine's drawing areas follow the
# screen shown, also after a change that failed; and Fullscreen++ takes the window's borders the DLL
# reports.

require_relative "screen_support"

screen, dll, bridge = boot_screen("Fullscreen" => "1", "FullscreenRatio" => "0", "WindowedRatio" => WINDOW_RATIO.to_s)
back = Graphics.singleton_class::BackHWND
window = [640 * WINDOW_RATIO, 480 * WINDOW_RATIO]

screen.install_classes
screen.start
check("a start Game.ini keeps in fullscreen shows the framework's fullscreen at the monitor's largest 4:3 canvas, uncapped, sharp at its factor",
      [$window, screen.size, screen.full?, screen.factor, Graphics.fullscreen?],
      [[[:take], [:canvas, FULL_CANVAS], [:show, 1920, 1440, true, back]], "640x480", true, 3, true])

$window = []
Graphics.toggle_fullscreen
check("the fullscreen key leaves it for the 640x480 window as Fullscreen++ sizes it, the engine's drawing areas back at 640x480, " \
      "its ratio and Game.ini kept",
      [$window, screen.factor, Graphics.fullscreen?, $game_ini],
      [[[:release], [:canvas, [640, 480]], [:plus_place] + window], 1, false, { "Fullscreen" => "0", "FullscreenRatio" => "0", "WindowedRatio" => WINDOW_RATIO.to_s }])

$window = []
Graphics.toggle_fullscreen
dll.post("screen.engine_switch", nil)
bridge.frame
check("the fullscreen key goes back in, and the engine's fullscreen keybind leaves the same fullscreen",
      [$window, screen.full?, screen.factor],
      [[[:canvas, FULL_CANVAS], [:show, 1920, 1440, true, back], [:release], [:canvas, [640, 480]], [:plus_place] + window], false, 1])
check("each switch is logged by its key", $logged.grep(/turned fullscreen/).map { |line| line[/screen: (.*)/, 1] },
      ["the fullscreen key turned fullscreen off", "the fullscreen key turned fullscreen on", "the engine's fullscreen keybind turned fullscreen off"])

$small = true
$window = []
$logged = []
Graphics.toggle_fullscreen
check("a monitor without a fullscreen above 640x480 refuses it with one log line, the window kept",
      [$window, screen.full?, $logged.grep(/refused fullscreen/).size], [[], false, 1])

$small = false
$window = []
$resize_fails = true
Graphics.toggle_fullscreen
check("a fullscreen that fails after the engine took its canvas puts the engine's drawing areas back at the 640x480 still shown",
      [$window, screen.full?, screen.factor], [[[:canvas, FULL_CANVAS], [:canvas, [640, 480]]], false, 1])

$borders = [20, 45]
Mod_Framework::Screen::CHECK_FRAMES.times { screen.frame }
check("Fullscreen++ takes the window's borders the DLL reports at its look at the window",
      Graphics.instance_variable_get(:@borders_size), Rect.new(0, 0, 20, 45))

$resize_fails = false
_name, _help, values, read, write, options = $rows[:mf_display_mode]
before = read.call
write.call("Borderless")
borderless = [read.call, screen.full?]
write.call("Window")
check("the Display Mode row on the Display tab, before Resolution and UI Size, offers Window and Borderless from a list only and switches between " \
      "the window and the framework's fullscreen [values, list only, before, after Borderless, after Window, the tabs of the three rows]",
      [values.call, options[:list], before, borderless, [read.call, screen.full?], $rows.keys.first,
       [:mf_display_mode, :mf_screen_size, :mf_ui_size].map { |key| $rows[key].last[:tab] }],
      [["Window", "Borderless"], true, "Window", ["Borderless", true], ["Window", false], :mf_display_mode, [:display, :display, :display]])

load_scripts "input"
dll.answer("screen.fitting") { |sizes| sizes }
Graphics.define_singleton_method(:frame_count) { 0 + nil }
check("the Resolution row lists the sizes that fit on the title screen, where the game's Graphics.frame_count raises",
      screen.offered_now, ["640x480", "800x600", "960x720", "1024x768", "1280x960"])
