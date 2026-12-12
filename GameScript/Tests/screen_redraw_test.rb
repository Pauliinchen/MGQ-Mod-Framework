#----------------------------------------------------------------
#  screen_redraw_test.rb
#
#  Changelog:
#      Paulinchen  2026-11-18: Created
#
#----------------------------------------------------------------

# Covers how the scale layer draws the game's windows anew at a new size: a window that shows draws
# itself sharp by its refresh, and an idle hidden window, whose refresh needs data it lacks, is not
# refreshed but gets contents at the new scale that its own next drawing fills sharp.

require_relative "support"
require_relative "game_support"

# Stands in for a bitmap the framework made by size: it takes the layer's scale as it is made.
class Bitmap
  attr_reader :mf_scale_value
  attr_writer :font

  alias_method :plain_initialize, :initialize

  # Makes the picture at the scale the layer gives a bitmap made by size now.
  #
  # @param width [Integer] Its width.
  # @param height [Integer] Its height.
  def initialize(width, height)
    plain_initialize(width, height)
    @mf_scale_value = Mod_Framework::Screen::Layer.bitmap_scale(width, height)
  end

  # Tells whether the bitmap was made by size.
  #
  # @return [Boolean] Always true.
  def mf_by_size?
    true
  end
end

# Stands in for the engine's window: shown, open and with drawn contents, in the game's space.
class Window
  attr_accessor :contents, :visible, :openness, :contents_opacity, :active

  # Makes a window with contents of 100x24.
  def initialize
    @visible = true
    @openness = 255
    @contents_opacity = 255
    @contents = Bitmap.new(100, 24)
  end

  # Tells whether it was disposed.
  #
  # @return [Boolean] Never.
  def disposed?
    false
  end

  # Tells whether the window is the UI's.
  #
  # @return [Boolean] Never.
  def mf_ui?
    false
  end

  # Tells the share of a game screen's window.
  #
  # @return [nil] None.
  def mf_share
    nil
  end
end

# Stands in for the game's Window_Base.
class Window_Base < Window
end

# Stands in for the game's Window_Selectable.
class Window_Selectable < Window_Base
end

# A window that draws one line of its text by refresh, as the game's do; without a text, as an idle
# window of the map, its refresh fails as the game's scroll text window's does.
class LineWindow < Window_Base
  attr_accessor :text
  attr_reader :refreshes

  # Makes the window with no text and no refresh yet.
  def initialize
    super
    @refreshes = 0
  end

  # Draws the text onto the contents.
  def refresh
    @refreshes += 1
    contents.clear
    contents.draw_text(0, 0, 100, 24, text.to_str)
  end
end

load_scripts "logging", "hooks", "run", "bridge", "settings", "screen", "screen_layer"
layer = Mod_Framework::Screen::Layer
log = []
Mod_Framework::Log.define_singleton_method(:write) { |line| log << line }

shown = LineWindow.new
shown.text = "Potion x3"
shown.refresh
idle = LineWindow.new
idle.visible = false
faded = LineWindow.new
faded.contents_opacity = 0
old_idle = idle.contents

# The size changes to 1280x960, at which every bitmap made by size takes scale 2.
layer.instance_variable_set(:@factor, 2)
layer.instance_variable_set(:@on, true)
counts = layer.redraw_windows

check("the window that shows draws itself anew at the new scale",
      [shown.refreshes, shown.contents.mf_scale_value, shown.contents.texts.map { |text| text[2] }], [2, 2, ["Potion x3"]])
check("hidden and faded idle windows are not refreshed and nothing fails",
      [idle.refreshes, faded.refreshes, log.grep(/could not draw/)], [0, 0, []])
check("an idle window gets new contents at the new scale",
      [idle.contents.equal?(old_idle), idle.contents.mf_scale_value, faded.contents.mf_scale_value], [false, 2, 2])
idle.text = "Medal"
idle.visible = true
idle.refresh
check("its own next refresh draws onto the sharp contents",
      [idle.contents.mf_scale_value, idle.contents.texts.map { |text| text[2] }], [2, ["Medal"]])
check("the counts tell windows drawn, kept and hidden", counts, [1, 0, 2])
