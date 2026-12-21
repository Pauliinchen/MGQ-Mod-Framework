#----------------------------------------------------------------
#  screen_classes_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-21: Checked that a box drawn anew on a spare picture lands on the canvas columns it takes drawn whole
#                            - Stood in for the engine's freeze, which the framework now wraps
#      Paulinchen  2026-12-14: Checked that a Bar slot's key at the share of 640x480 starts where it starts at scale 1
#                            - Checked the font sizes of a small and a normal text at the share of 640x480
#                            - Checked a box in the screen's corner at the UI's share reaching the canvas' edges
#      Paulinchen  2026-12-12: Created
#
#----------------------------------------------------------------

# Covers a window skin painted in a look at UI Size Medium, 1.5: each part it keeps from the game's
# skin, such as a frame of the pause sign, holds its own pixels and none beside it in the game's
# skin, and the copies made to draw them are freed. And a box's picture at the UI's share of 640x480
# in the screen's bottom right corner, drawn whole, reaches the canvas' right edge; at that share a
# text smaller than the framework's normal text draws at the nearest font size, and its line starts
# where it starts at scale 1, not a pixel above it on the edge over its box. A box drawn anew on the
# spare picture of a part of its picture lands on the canvas columns it takes drawn whole.

require_relative "support"

# The game's rectangle.
Rect = Struct.new(:x, :y, :width, :height) do
  # Sets its values.
  #
  # @param x [Integer] Its left.
  # @param y [Integer] Its top.
  # @param width [Integer] Its width.
  # @param height [Integer] Its height.
  def set(x, y, width, height)
    self.x = x
    self.y = y
    self.width = width
    self.height = height
  end
end

# The game's color.
Color = Struct.new(:red, :green, :blue, :alpha)

# The game's font, its normal size the engine's own.
Font = Struct.new(:name, :size, :bold, :italic) do
  # Tells the size texts take unless one is set, the game's normal font size.
  #
  # @return [Integer] The size.
  def self.default_size
    24
  end
end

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

  # @return [Font] The font its texts draw in.
  def font
    @font ||= Font.new("VL Gothic", Font.default_size, false, false)
  end

  # Measures a text, each letter 0.6 of the font size wide in whole pixels, so letters widen in steps
  # and not in proportion to the size, as a real font's do.
  #
  # @param text [String] The text.
  # @return [Rect] Its size.
  def text_size(text)
    Rect.new(0, 0, text.size * (font.size * 0.6).round, font.size)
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

# The engine's sprite: its values in the engine's pixels, kept as set.
class Sprite
  attr_accessor :bitmap, :x, :y, :z, :ox, :oy, :zoom_x, :zoom_y, :bush_depth, :wave_amp, :wave_length, :opacity, :visible, :src_rect
  attr_reader :viewport

  # Makes a sprite at the top left, showing nothing.
  #
  # @param viewport [Viewport, nil] Its viewport, nil for the screen.
  def initialize(viewport = nil)
    @viewport = viewport
    @x = @y = @z = @ox = @oy = @bush_depth = @wave_amp = @wave_length = 0
    @zoom_x = @zoom_y = 1.0
    @src_rect = Rect.new(0, 0, 0, 0)
  end

  # Tells the width it shows, its source box's.
  #
  # @return [Integer] The width.
  def width
    @src_rect.width
  end

  # Tells the height it shows.
  #
  # @return [Integer] The height.
  def height
    @src_rect.height
  end
end

# The engine's classes the screen's classes change, which this test draws none of.
%w[Viewport Plane Window Table Tilemap].each { |name| Object.const_set(name, Class.new) }
Graphics = Module.new
{
  Viewport => %w[initialize rect rect= ox ox= oy oy=],
  Plane => %w[initialize bitmap= ox ox= oy oy= zoom_x zoom_x= zoom_y zoom_y=],
  Window => %w[initialize dispose update move open? close?] +
            %w[x y width height z ox oy padding padding_bottom opacity back_opacity contents_opacity openness active visible
               arrows_visible pause windowskin contents viewport cursor_rect tone].flat_map { |name| [name, "#{name}="] },
  Table => %w[[]=],
  Tilemap => [],
}.each { |klass, names| names.each { |name| klass.send(:define_method, name) { |*_args| nil } } }
%w[width height resize_screen snap_to_bitmap brightness brightness= fadeout fadein freeze transition].each do |name|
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
Mod_Framework::UI::Engine.const_set(:Component, Module.new).const_set(:OPAQUE, 255)
Mod_Framework::UI.define_singleton_method(:freed?) { |_object| false }
load_scripts "roots_surfaces", "style"
Mod_Framework::Log.define_singleton_method(:write) { |_line| nil }
Mod_Framework::UI::Engine::Style.define_singleton_method(:draw_frame) { |*_args| nil }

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

# At 640x480 the UI draws at a share of 0.9023 in a screen of 709x532 UI pixels. A box 150 wide in
# the bottom right corner, at x 559, ends on the canvas at round(709 x 0.9023) = 640; its left and
# its width rounded apart ended it at 504 + 135 = 639.
layer.instance_variable_set(:@factor, 1)
layer.instance_variable_set(:@share, 0.9022556390977443)
surface = layer.in_space(true) { Mod_Framework::UI::Engine::SpriteSurface.new }
layer.in_space(true) { surface.place(559, 400, 150, 132, 0, nil) }
picture = surface.bitmap
drawn = layer.in_space(true) { Bitmap.new(150, 132) }
drawn.fill_rect(0, 0, 150, 132, :box)
picture.blt(0, 0, drawn, drawn.rect)
sprite = surface.instance_variable_get(:@sprite)
shown = sprite.mf_native_src_rect
right = sprite.mf_native_x + shown.width
bottom = sprite.mf_native_y + shown.height
check("a box in the bottom right corner at the UI's share reaches the canvas' right and bottom edge, its picture drawn there " \
      "[right, bottom, its last shown pixel]", [right, bottom, picture.read(shown.width - 1, shown.height - 1)], [640, 480, :box])

# At that share a 12 px text, smaller than the framework's normal 18, draws at the nearest size, 11,
# not at 10, the size whose letters keep to the game's widths. The normal size keeps stepping below
# the nearest while its letters run wider than the game's.
sizes = layer.in_space(true) { Bitmap.new(1, 1) }
font = sizes.font
check("the font sizes at the share of 640x480 [12 px, the normal 18 px]",
      [12, 18].map { |size| sizes.send(:mf_fitting_size, font, size) }, [11, 15])

# A Bar slot's key: 12 px in a box 12 tall, 4 px down the slot's picture, right under its 1 px
# border at y 3. Its 11 px line, a pixel taller than the box's 10 canvas pixels, starts at the
# canvas row of y 4, as at scale 1, and not at row 3 on the border; a normal row's text, which the
# engine centres a row below where it starts at scale 1, stays there.
lines = []
Bitmap.send(:define_method, :mf_native_draw_text) { |_x, y, _width, height, text, _align = 0| lines << y + (height - text_size(text).height) / 2 }
slot = layer.in_space(true) { Bitmap.new(26, 26) }
slot.font.size = 12
slot.draw_text(5, 4, 22, 12, "1", 2)
row = layer.in_space(true) { Bitmap.new(100, 60) }
row.font.size = 18
row.draw_text(0, 3, 100, 24, "Herbs")
check("the canvas rows the lines start at at the share of 640x480 [the slot's key, a normal row's text]", lines, [4, 6])

# A Bar button's box, 20 wide at x 331 of the Bar's picture, at the UI factor of an 800x600 canvas.
# Drawn anew on the spare picture of a part that starts left of it, then copied in, it rounded its
# edges from the spare's top left and took 22 canvas columns where drawn whole it takes 23.
layer.instance_variable_set(:@share, 1.1278195488721803)
box_columns = lambda do |picture|
  row = (10 * 1.1278195488721803).round
  (0...picture.mf_native_width).select { |x| picture.read(x, row) == :box }
end
whole = layer.in_space(true) { Bitmap.new(400, 30) }
whole.fill_rect(331, 3, 20, 20, :box)
anew = (322..330).map do |spot|
  spare = layer.in_space(true) { Bitmap.new(40, 30) }
  spare.mf_away = [spot, 0]
  spare.fill_rect(331 - spot, 3, 20, 20, :box)
  picture = layer.in_space(true) { Bitmap.new(400, 30) }
  picture.mf_cover(spot, 0, 40, 30, spare)
  box_columns.call(picture)
end
check("a box drawn anew on the spare picture of a part from nine places lands on the canvas columns it takes drawn whole",
      anew.uniq, [box_columns.call(whole)])
