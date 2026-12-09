#----------------------------------------------------------------
#  world_pictures_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-09: Loaded the frame times, which the hooks call
#      Paulinchen  2026-12-02: Created
#
#----------------------------------------------------------------

# Covers the pictures of the world's screen as the map zooms, such as the sight-limited mine's
# darkness: one made at 50% takes the world's factor, so it holds the canvas' pixels and not four
# times as many; and a zoom step shows the old picture stretched over the world's screen, making it
# anew once, at the step's end.

require_relative "support"
require_relative "game_support"

# Stands in for a bitmap made by size: it takes the scale the layer gives it as it is made.
class Bitmap
  attr_reader :mf_scale_value

  alias_method :plain_initialize, :initialize

  # Makes the picture at the scale the layer gives a bitmap made by size now.
  #
  # @param width [Integer] Its width.
  # @param height [Integer] Its height.
  def initialize(width, height)
    plain_initialize(width, height)
    @mf_scale_value = Mod_Framework::Screen::Layer.bitmap_scale(width, height)
  end
end

# A sprite of the world that shows a picture of the world's screen, as the mine's darkness, which
# notes each time the layer stretches it or has it made anew.
class Sprite
  attr_reader :stretched, :remade

  # Takes the factor now.
  def mf_scaled
    @stretched ||= 0
    @remade ||= 0
  end

  # Notes that the picture shows stretched over the world's screen.
  def mf_stretch_screen
    @stretched += 1
  end

  # Makes the picture anew at the world's screen in the world's space.
  #
  # @return [Boolean] Always true.
  def mf_fit_screen
    size = Mod_Framework::Screen::Layer.world_screen
    self.bitmap = Mod_Framework::Screen::Layer.in_world { Bitmap.new(size[0], size[1]) }
    @remade += 1
    true
  end
end

load_scripts "logging", "hooks", "frame_times", "run", "bridge", "settings", "screen", "screen_layer"
Mod_Framework::Log.define_singleton_method(:write) { |_line| nil }
layer = Mod_Framework::Screen::Layer

# The canvas is 1280x960, factor 2; the map zooms out to 50%, where the world's screen is 1280x960
# of the game's pixels shown at factor 1.
layer.instance_variable_set(:@factor, 2)
layer.instance_variable_set(:@on, true)
darkness = Sprite.new
darkness.mf_scaled
layer.adopt(darkness)
zooms = [0.917, 0.75, 0.583, 0.5]
zooms.each_with_index { |zoom, frame| layer.rezoom(zoom, frame == zooms.size - 1) }
check("a zoom step shows the world's picture stretched each frame and makes it anew once, at its end",
      [darkness.stretched, darkness.remade, darkness.bitmap.width], [3, 1, 1280])
check("the picture of the world's screen at 50% takes the world's factor, a picture of another size the factor",
      [darkness.bitmap.mf_scale_value, layer.in_world { Bitmap.new(64, 64) }.mf_scale_value], [1, 2])
