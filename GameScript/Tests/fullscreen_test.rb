#----------------------------------------------------------------
#  fullscreen_test.rb
#
#  Changelog:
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

require_relative "bridge_support"
require_relative "game_support"

# The fullscreen canvas the DLL finds on the game's 2560x1440 monitor, past Resolution's 1280x960.
FULL_CANVAS = [1920, 1440]

# Fullscreen++'s window ratio, which Game.ini keeps.
WINDOW_RATIO = 2

# The engine's drawing classes as far as the screen's classes change them, each doing nothing.
{
  Bitmap => %w[rect blt stretch_blt fill_rect gradient_fill_rect clear_rect get_pixel set_pixel draw_text],
  Sprite => %w[src_rect src_rect= bitmap= width height x x= y y= bush_depth bush_depth= wave_amp wave_amp= wave_length
               wave_length= ox ox= oy oy= zoom_x zoom_x= zoom_y zoom_y=],
  Viewport => %w[rect rect= ox ox= oy oy=],
}.each { |klass, names| names.each { |name| klass.send(:define_method, name) { |*_args| nil } unless klass.method_defined?(name) } }

# Stands in for the engine's plane, of which none is made.
class Plane
  %w[initialize bitmap= ox ox= oy oy= zoom_x zoom_x= zoom_y zoom_y=].each { |name| define_method(name) { |*_args| nil } }
end

# Stands in for the engine's window, of which none is made.
class Window
  %w[initialize dispose update move open? close?].each { |name| define_method(name) { |*_args| nil } }
  %w[x y width height z ox oy padding padding_bottom opacity back_opacity contents_opacity openness visible active pause tone
     windowskin contents cursor_rect viewport arrows_visible].each do |name|
    define_method(name) { nil }
    define_method("#{name}=") { |_value| nil }
  end
end

# Stands in for the engine's table, of which none is made.
class Table
  # Sets a value.
  #
  # @param args [Array] The place and the value.
  def []=(*args); end
end

# Stands in for the engine's tilemap, of which none is made.
class Tilemap
end

# The engine's Graphics with the game's Fullscreen++ v2.2 as far as the framework uses it: its own
# fullscreen stretches the 640x480 screen over the monitor, its window takes the screen times its
# window ratio, and every sizing keeps the ratios and the fullscreen flag in Game.ini, here $game_ini.
module Graphics
  class << self
    # Fullscreen++'s black window behind its fullscreen.
    BackHWND = 77

    # The engine's frame, the screen's size and picture and its brightness, each doing nothing.
    %w[update snap_to_bitmap brightness= fadeout fadein transition].each { |name| define_method(name) { |*_args| nil } }

    # @return [Integer] The brightness.
    def brightness; 255; end

    # @return [Integer] The screen's width.
    def width; @screen[0]; end

    # @return [Integer] The screen's height.
    def height; @screen[1]; end

    # Resizes the screen, the window with it; fails once while $resize_fails is set.
    #
    # @param width [Integer] The width.
    # @param height [Integer] The height.
    def resize_screen(width, height)
      if $resize_fails
        $resize_fails = false
        raise "the engine could not resize the screen"
      end
      @screen = [width, height]
      self.ratio += 0
    end

    # Reads Game.ini and shows fullscreen or the window, as the game does as its scripts load.
    def load_fullscreen_settings
      @screen = [640, 480]
      @fullscreen = $game_ini["Fullscreen"] == "1"
      @fullscreen_ratio = $game_ini["FullscreenRatio"].to_i
      @windowed_ratio = $game_ini["WindowedRatio"].to_i
      @borders_size = Rect.new(0, 0, 16, 39)
      fullscreen? ? fullscreen_mode : windowed_mode
    end

    # @return [Boolean] Whether its own fullscreen or the engine's shows.
    def fullscreen?; @fullscreen || vx_fullscreen?; end

    # @return [Boolean] Whether the engine's own fullscreen shows: never here.
    def vx_fullscreen?; false; end

    # Switches between its fullscreen and its window, its F5.
    def toggle_fullscreen; fullscreen? ? windowed_mode : fullscreen_mode; end

    # Shows its own fullscreen.
    def fullscreen_mode
      @fullscreen = true
      self.ratio += 0
    end

    # Shows its window.
    def windowed_mode
      @fullscreen = false
      self.ratio += 0
    end

    # Steps the ratio, its F6.
    def toggle_ratio; self.ratio += 1; end

    # @return [Integer] The ratio of the fullscreen or of the window.
    def ratio; @fullscreen ? @fullscreen_ratio : @windowed_ratio; end

    # Sizes the window by a ratio, 0 for the whole monitor, and keeps its settings in Game.ini.
    #
    # @param value [Integer] The ratio.
    def ratio=(value)
      @fullscreen ? @fullscreen_ratio = value : @windowed_ratio = value
      @fullscreen && value == 0 ? resize_window(2560, 1440) : resize_window(width * value, height * value)
      $game_ini.update("Fullscreen" => @fullscreen ? "1" : "0", "FullscreenRatio" => @fullscreen_ratio.to_s, "WindowedRatio" => @windowed_ratio.to_s)
    end

    private

    # Sizes the window, which the DLL does here.
    #
    # @param _width [Integer] Its inside's width.
    # @param _height [Integer] Its height.
    def resize_window(_width, _height); end
  end
end

# The Options rows, which the screen adds.
module Mod_Framework
  module Options
    # The group the framework's rows go under.
    GROUP = "[Mod Framework] "

    # The tab: of a row on the Display tab of Settings.
    DISPLAY_TAB = :display

    # Keeps a row by its key in $rows: its name, values, read, write and options.
    #
    # @param key [Symbol] The row's key.
    # @param args [Array] The rest of the row.
    def self.keep(key, *args)
      $rows[key] = args
    end
  end
end

$rows = {}
$game_ini = { "Fullscreen" => "1", "FullscreenRatio" => "0", "WindowedRatio" => WINDOW_RATIO.to_s }
Graphics.load_fullscreen_settings
define_game_windows
Window_Base.send(:define_method, :create_contents) { nil }
load_scripts "logging", "hooks", "frame_times", "run", "bridge", "settings", "screen", "screen_layer", "screen_window", "screen_tilemap", "screen_layouts"
Mod_Framework.available = true
Mod_Framework.define_singleton_method(:load_script) { |name| load File.join(SCRIPTS_DIR, "#{name}.rbx") }
$logged = []
Mod_Framework::Log.define_singleton_method(:write) { |line| $logged << line; nil }
screen = Mod_Framework::Screen
screen.define_singleton_method(:redraw_framework) { nil }
screen.define_singleton_method(:follow_screen) { nil }

# The DLL's side: the engine is one it changes, the monitor holds FULL_CANVAS unless $small, and the
# window it shows, hands back and places for Fullscreen++ is noted in $window.
$window = []
dll = FakeBridge.new
dll.answer("ini.read") { |_path| {} }
dll.answer("ini.write") { |_request| true }
dll.answer("screen.engine") { |_request| true }
dll.answer("screen.canvas") { |canvas| $window << [:canvas, canvas]; true }
dll.answer("screen.full_canvas") { |cap| $small || cap ? nil : FULL_CANVAS }
dll.answer("screen.fitting") { |_sizes| [] }
dll.answer("screen.show") { |(width, height, full, back)| $window << [:show, width, height, full, back]; true }
dll.answer("screen.release") { |_request| $window << [:release]; nil }
dll.answer("screen.plus_place") { |(width, height, _borders)| $window << [:plus_place, width, height]; true }
dll.answer("screen.plus_measure") { |_request| nil }
dll.answer("screen.full_remembered") { |_request| $game_ini["Fullscreen"] == "1" }
dll.answer("screen.engine_full") { |_request| false }
dll.answer("screen.take_fullscreen") { |_request| $window << [:take]; true }
dll.answer("screen.tick") { |_request| $borders }
bridge = Mod_Framework::Bridge.new
bridge.open(dll)
Mod_Framework.instance_variable_set(:@bridge, bridge)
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
