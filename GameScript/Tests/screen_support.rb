#----------------------------------------------------------------
#  screen_support.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Stood in for the game's script list, which no window here comes from
#                            - Stood in for the engine's clearing of a picture and its freeing of a plane, which the framework now wraps
#                            - Stood in for the engine's showing and hiding of a plane, which the framework now wraps
#      Paulinchen  2026-12-22: Stood in for the engine's sprite freeing and updating, which the framework now wraps
#      Paulinchen  2026-12-21: Answered the topic that keeps the window's place through the engine's resize
#                            - Created
#
#----------------------------------------------------------------

# What the tests of the screen's sizes share: the engine's drawing classes, Graphics with the
# game's Fullscreen++ v2.2 and the engine's freeze, transition and frame, the Options rows, and the
# framework's screen scripts loaded against FakeBridge, whose DLL notes in $window what it does to
# the game's window.

require_relative "bridge_support"
require_relative "game_support"

# The fullscreen canvas the DLL finds on the game's 2560x1440 monitor, past Resolution's 1280x960.
FULL_CANVAS = [1920, 1440]

# Fullscreen++'s window ratio, which Game.ini keeps.
WINDOW_RATIO = 2

# The engine's drawing classes as far as the screen's classes change them, each doing nothing.
{
  Bitmap => %w[rect clear blt stretch_blt fill_rect gradient_fill_rect clear_rect get_pixel set_pixel radial_blur draw_text font font=],
  Sprite => %w[src_rect src_rect= bitmap bitmap= dispose update width height x x= y y= bush_depth bush_depth= wave_amp wave_amp= wave_length
               wave_length= ox ox= oy oy= zoom_x zoom_x= zoom_y zoom_y=],
  Viewport => %w[rect rect= ox ox= oy oy=],
}.each { |klass, names| names.each { |name| klass.send(:define_method, name) { |*_args| nil } unless klass.method_defined?(name) } }

# Stands in for the engine's plane, of which none is made.
class Plane
  %w[initialize bitmap bitmap= dispose disposed? visible visible= ox ox= oy oy= zoom_x zoom_x= zoom_y zoom_y=].each { |name| define_method(name) { |*_args| nil } }
end

# Stands in for the engine's window, of which none is made.
class Window
  %w[initialize update move open? close?].each { |name| define_method(name) { |*_args| nil } }

  # Frees the window.
  def dispose
    @disposed = true
  end

  # @return [Boolean] Whether it was freed.
  def disposed?
    @disposed ? true : false
  end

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

    # The engine's brightness, fades and frame timing, each doing nothing.
    %w[brightness= fadeout fadein frame_reset].each { |name| define_method(name) { |*_args| nil } }

    # Draws a frame, running $frame_watch after it.
    def update
      $frame_watch.call if $frame_watch
    end

    # Takes a picture of the screen at its size, noting in $snapped how many of the framework's
    # sprites over the whole canvas showed in it.
    #
    # @return [Bitmap] The picture.
    def snap_to_bitmap
      canvas = defined?(Mod_Framework::Screen::CanvasSprite) ? Mod_Framework::Screen::CanvasSprite : nil
      $snapped = canvas ? ObjectSpace.each_object(canvas).count { |sprite| !sprite.disposed? && sprite.visible } : 0
      picture = Bitmap.allocate
      picture.send(:support_initialize, @screen[0], @screen[1])
      picture
    end

    # Freezes the screen, noted in $engine.
    def freeze
      $engine << [:freeze]
    end

    # Runs a transition, noted in $engine with its arguments.
    #
    # @param args [Array] The frames, the picture and its softness.
    def transition(*args)
      $engine << [:transition] + args
    end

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

# A picture file, such as a transition's, loads at 640x480.
class Bitmap
  alias_method :support_initialize, :initialize

  # Makes a picture by size, or of a file at 640x480.
  #
  # @param args [Array] A path, or a width and a height.
  def initialize(*args)
    args.size == 1 ? support_initialize(640, 480) : support_initialize(*args)
  end
end

# What the engine did, each as [what, its arguments].
$engine = []

# Reads Game.ini's Fullscreen++ section as the game starts, and loads the framework's screen scripts
# against FakeBridge.
#
# @param game_ini [Hash{String => String}] Fullscreen, FullscreenRatio and WindowedRatio.
# @yieldparam dll [FakeBridge] The DLL's stand-in, to answer more topics before the bridge opens.
# @return [Array] The Screen module, the DLL's stand-in and the bridge.
def boot_screen(game_ini)
  $rows = {}
  $game_ini = game_ini
  Graphics.load_fullscreen_settings
  define_game_windows
  Window_Base.send(:define_method, :create_contents) { nil }
  load_scripts "logging", "hooks", "frame_times", "run", "bridge", "settings", "screen", "screen_layer", "screen_window", "screen_tilemap", "screen_layouts"
  # The windows here stand in no script of the game.
  Mod_Framework.const_set(:CrashGuard, Module.new).define_singleton_method(:game_script) { |_frame| nil }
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
  dll.answer("screen.show") { |(width, height, full, back, *inside)| $window << [:show, width, height, full, back] + inside; true }
  dll.answer("screen.release") { |_request| $window << [:release]; nil }
  dll.answer("screen.hold") { |_before| nil }
  dll.answer("screen.plus_place") { |(width, height, _borders)| $window << [:plus_place, width, height]; true }
  dll.answer("screen.plus_measure") { |_request| nil }
  dll.answer("screen.full_remembered") { |_request| $game_ini["Fullscreen"] == "1" }
  dll.answer("screen.engine_full") { |_request| false }
  dll.answer("screen.take_fullscreen") { |_request| $window << [:take]; true }
  dll.answer("screen.tick") { |_request| $borders }
  yield dll if block_given?
  bridge = Mod_Framework::Bridge.new
  bridge.open(dll)
  Mod_Framework.instance_variable_set(:@bridge, bridge)
  [screen, dll, bridge]
end
