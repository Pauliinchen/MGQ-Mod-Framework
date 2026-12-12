#----------------------------------------------------------------
#  screen_classes_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-12: Created
#
#----------------------------------------------------------------

# Covers a window skin painted in a look at UI Size Medium, 1.5: each part it keeps from the game's
# skin, such as a frame of the pause sign, holds its own pixels and none beside it in the game's
# skin, and the copies made to draw them are freed.

require_relative "support"

# The game's rectangle.
Rect = Struct.new(:x, :y, :width, :height)

# The game's color.
Color = Struct.new(:red, :green, :blue, :alpha)

# Stands in for the engine's bitmap: pixels of any value, copied as the engine copies them.
class Bitmap
  # The bitmaps made, freed ones too.
  MADE = []

  attr_reader :width, :height

  # Makes a bitmap, empty by size; by a path, a windowskin of 128x128.
  #
  # @param args [Array] A path, or a width and a height.
  def initialize(*args)
    @width, @height = args.size == 2 ? args : [128, 128]
    @pixels = Array.new(@width * @height, :clear)
    MADE << self
  end

  # @return [Rect] The whole bitmap.
  def rect
    Rect.new(0, 0, @width, @height)
  end

  # Copies a part of another bitmap, as large as it is.
  #
  # @param x [Integer] Where it goes.
  # @param y [Integer] Where it goes.
  # @param source [Bitmap] The bitmap copied from.
  # @param part [Rect] The part copied.
  def blt(x, y, source, part, _opacity = 255)
    part.height.times do |row|
      part.width.times { |column| put(x + column, y + row, source.read(part.x + column, part.y + row)) }
    end
  end

  # Copies a part of another bitmap into a box, each pixel the nearest the engine samples, which
  # does not keep to the part (fitted from the game's pictures).
  #
  # @param box [Rect] The box it goes into.
  # @param source [Bitmap] The bitmap copied from.
  # @param part [Rect] The part copied.
  def stretch_blt(box, source, part, _opacity = 255)
    box.height.times do |row|
      from_y = part.y + ((row + 0.5) * part.height / box.height - 0.5).floor
      box.width.times do |column|
        from_x = part.x + ((column + 0.5) * part.width / box.width - 0.5).floor
        put(box.x + column, box.y + row, source.read(from_x, from_y))
      end
    end
  end

  # Fills a box with a value.
  #
  # @param x [Integer] The box's left.
  # @param y [Integer] Its top.
  # @param width [Integer] Its width.
  # @param height [Integer] Its height.
  # @param value [Object] The pixels' value.
  def fill_rect(x, y, width, height, value)
    height.times { |row| width.times { |column| put(x + column, y + row, value) } }
  end

  # Reads a pixel in the engine's pixels, the nearest inside the bitmap.
  #
  # @param x [Integer] Its x.
  # @param y [Integer] Its y.
  # @return [Object] The pixel.
  def read(x, y)
    @pixels[[[y, 0].max, @height - 1].min * @width + [[x, 0].max, @width - 1].min]
  end

  # Frees the bitmap.
  def dispose
    @disposed = true
  end

  # @return [Boolean] Whether it was freed.
  def disposed?
    @disposed == true
  end

  %w[gradient_fill_rect clear_rect draw_text get_pixel set_pixel].each { |name| define_method(name) { |*_args| nil } }

  private

  # Sets a pixel in the engine's pixels when it lies inside the bitmap.
  #
  # @param x [Integer] Its x.
  # @param y [Integer] Its y.
  # @param value [Object] The pixel.
  def put(x, y, value)
    @pixels[y * @width + x] = value if x >= 0 && y >= 0 && x < @width && y < @height
  end
end

# The engine's classes the screen's classes change, which this test draws none of.
%w[Sprite Viewport Plane Window Table Tilemap].each { |name| Object.const_set(name, Class.new) }
Graphics = Module.new
{
  Sprite => %w[initialize src_rect src_rect= bitmap bitmap= width height x x= y y= bush_depth bush_depth= wave_amp wave_amp=
               wave_length wave_length= ox ox= oy oy= zoom_x zoom_x= zoom_y zoom_y=],
  Viewport => %w[initialize rect rect= ox ox= oy oy=],
  Plane => %w[initialize bitmap= ox ox= oy oy= zoom_x zoom_x= zoom_y zoom_y=],
  Window => %w[initialize dispose update move open? close?] +
            %w[x y width height z ox oy padding padding_bottom opacity back_opacity contents_opacity openness active visible
               arrows_visible pause windowskin contents viewport cursor_rect tone].flat_map { |name| [name, "#{name}="] },
  Table => %w[[]=],
  Tilemap => [],
}.each { |klass, names| names.each { |name| klass.send(:define_method, name) { |*_args| nil } } }
%w[width height resize_screen snap_to_bitmap brightness brightness= fadeout fadein transition].each do |name|
  Graphics.singleton_class.send(:define_method, name) { |*_args| nil }
end

# The game's skin, its parts the painted skin keeps marked when the test has the theme.
GAME_SKIN = Bitmap.new("Graphics/System/Window")
GAME_SKIN.fill_rect(0, 0, 128, 128, :skin)

# The game's cache of system pictures, which holds the game's skin.
module Cache
  # @return [Bitmap] The game's skin.
  def self.system(_name)
    GAME_SKIN
  end
end

load_scripts "logging", "hooks", "frame_times", "run", "settings", "screen", "screen_layer", "screen_window", "screen_classes", "theme"
Mod_Framework::Log.define_singleton_method(:write) { |_line| nil }
Mod_Framework::UI::Engine.const_set(:Style, Module.new).define_singleton_method(:draw_frame) { |*_args| nil }

theme = Mod_Framework::UI::Engine::Theme
layer = Mod_Framework::Screen::Layer
kept = theme.kept_parts
kept.each_with_index { |part, index| GAME_SKIN.fill_rect(*(part + [[:kept, index]])) }

# UI Size Medium at 1280x960.
medium = 1.5
layer.instance_variable_set(:@factor, medium)
layer.instance_variable_set(:@on, true)
made_before = Bitmap::MADE.size
painted = theme.send(:paint_skin, Struct.new(:back, :picked).new(Color.new(0, 0, 0, 255), :picked))
foreign = kept.each_index.reject do |index|
  left, top, width, height = layer.box(*(kept[index] + [medium]))
  (top...(top + height)).all? { |y| (left...(left + width)).all? { |x| painted.read(x, y) == [:kept, index] } }
end
check("each part a skin painted at Medium keeps from the game's skin, the pause sign's frames first, holds its own pixels alone",
      foreign.map { |index| kept[index] }, [])
check("painting the skin frees every bitmap it made to copy the parts", Bitmap::MADE[made_before..-1].reject { |each| each.equal?(painted) || each.disposed? }, [])
