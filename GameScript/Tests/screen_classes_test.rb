#----------------------------------------------------------------
#  screen_classes_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-26: Checked that a gradient across keeps its direction at a scale
#                            - Checked that a window makes no contents until something asks for them, and none as it is freed
#                            - Checked that a drawn window makes its sprites as it first shows, stacked as if they were made with it, and shows none while it hides
#                            - Checked that the engine's own window leaves its viewport as sprites draw it
#      Paulinchen  2026-12-25: Checked that a plane a script hid stays hidden once its clear picture is drawn on
#                            - Checked that a drawn window places its sprites once before a frame shows and only where they changed
#      Paulinchen  2026-12-24: Checked that a sprite is not painted while its picture is clear, through drawing, clearing, hiding and freeing
#                            - Checked that a window still being made makes only the contents something asks for
#                            - Told of the windows hidden here that they are out of sight
#                            - Checked that a hidden list that clears each row before it draws it goes on waiting
#                            - Checked that a sprite is painted once the framework draws a letter on its clear picture
#                            - Checked that what a hidden window draws waits, and is painted as drawn at once for whoever reads it
#                            - Checked that a line in two colors stands at 1280x960 and at 640x480 as in one color
#                            - Checked that a picture at a scale blurs at the game's size
#                            - Checked a title box's frame, back and cursor whole at the UI factor of a 1920x1440 fullscreen and at factor 1, standing and half open, in place of one piece of a frame
#                            - Checked that a plane with the game's empty picture is not painted until it gets another one or its picture is drawn on
#                            - Checked the letters of a text and of a typed one at the UI factor of 1280x960, a typed one's at 640x480 too
#                            - Checked that texts at the right of a box end at one column
#                            - Checked that a text that starts on half a pixel stands on the same pixels both ways
#                            - Checked that a text, its highlight and one in an animated color start on one pixel
#                            - Checked that a text drawn at a scale is fitted by the kept widths of its letters
#                            - Checked that a window whose skin Windows refuses works on without it, and that the collector takes a dropped one that waited
#      Paulinchen  2026-12-23: Checked that split bars filling a frame meet its lines on all four sides, the last bar taking the odd pixel
#                            - Checked that split bars reach the party frame's top and right lines, and a part inside padding stays off them
#                            - Checked that a box's picture shows one-pixel lines where it stands, drawing anew only when it starts and stops moving
#                            - Checked that a game window paints once where a scene first puts it, and once as it starts and stops moving
#                            - Checked that a frame's piece a pixel short of its box keeps its outer line one pixel
#                            - Checked that a clipped part with a text flush with a root's side lands where it is drawn whole
#                            - Drew the box in the screen's corner on the root's picture itself, as a root draws it
#      Paulinchen  2026-12-22: Checked that sprites share one smooth copy of a CG, and that a CG changing every frame makes none
#                            - Checked that a CG zoomed every frame shows whole pixels until its zoom stays, then a copy at its zoom
#                            - Checked that a party frame's face and bars meet its border line at 1280x960
#                            - Checked that an icon flush with a reached side keeps its whole-pixel size
#                            - Checked that the party frame drawn anew on a spare picture lands on the pixels it takes drawn whole
#                            - Checked the signs of a skin painted above scale 1, and the frame of the game's own look painted there,
#                              a real pixel per line
#                            - Stood in for the engine's sprite freeing and updating, which the framework now wraps
#      Paulinchen  2026-12-21: Checked that a box drawn anew on a spare picture lands on the canvas columns it takes drawn whole
#                            - Stood in for the engine's freeze, which the framework now wraps
#      Paulinchen  2026-12-14: Checked that a Bar slot's key at the share of 640x480 starts where it starts at scale 1
#                            - Checked the font sizes of a small and a normal text at the share of 640x480
#                            - Checked a box in the screen's corner at the UI's share reaching the canvas' edges
#      Paulinchen  2026-12-12: Created
#
#----------------------------------------------------------------

# Covers window skins painted at UI Size Medium, 1.5: a look's keeps each text color of the game's
# skin on its own pixels, draws a sign that is a triangle as that triangle and any other as its own
# picture; the game's own look draws its frame's lit and shaded halves meeting with no see-through
# pixel; and the copies made to draw them are freed. And a box's picture at the UI's share of 640x480
# in the screen's bottom right corner, drawn whole, reaches the canvas' right edge; at that share a
# text smaller than the framework's normal text draws at the nearest font size, and its line starts
# where it starts at scale 1, not a pixel above it on the edge over its box. A box drawn anew on the
# spare picture of a part of its picture lands on the canvas columns it takes drawn whole. A party
# frame's face and bars meet its border line at a fractional factor, an icon there keeps its size;
# its two bars reach its top and right lines, and a part inside padding stays off them.
# Sprites share one smooth copy of a CG, and a CG that changes or zooms every frame is shown as it
# is. A box's picture rounds where it stands once it held still, and draws anew whole only then
# and when it starts to move; a game window does the same, painted once where a scene first puts
# it, and a title box in fullscreen at 1920x1440 shows its frame, its back and its cursor whole,
# their lines a real pixel each. A clipped part drawn anew lands where it is drawn whole. A game
# window whose skin is refused its pictures works on without its skin, and one the game dropped
# while its skin waited goes with the collector. A plane with the picture the game makes for an empty
# name is not painted while scripts read it as they set it, and is painted again once it shows
# another picture or something draws on its own; a sprite does the same with any clear picture. A
# text of the interface at 1280x960 has its letters where the font drawn there puts them, built from
# copies or whole, and keeps them as it is typed; a line a game window writes in two colors has them
# where it has them in one. What a game window draws while the framework hides it reaches its
# contents once something reads them, with the pixels and the font it has drawn at once.

require_relative "support"

# The game's rectangle, whose values are whole numbers.
Rect = Struct.new(:x, :y, :width, :height) do
  # Makes a rectangle, each value cut to a whole number as the engine's.
  #
  # @param values [Array<Numeric>] Its left, top, width and height.
  def initialize(*values)
    super(*values.map(&:to_i))
  end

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
Font = Struct.new(:name, :size, :bold, :italic, :outline, :shadow) do
  # Tells the size texts take unless one is set, the game's normal font size.
  #
  # @return [Integer] The size.
  def self.default_size
    24
  end

  attr_writer :color, :out_color

  # Tells the color texts take.
  #
  # @return [Color] The color.
  def color
    @color ||= Color.new(255, 255, 255, 255)
  end

  # Tells the color of the outline.
  #
  # @return [Color] The color.
  def out_color
    @out_color ||= Color.new(0, 0, 0, 128)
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

  # Blurs the picture around its middle, noted by the pixels it takes.
  #
  # @param _angle [Integer] How far it spins.
  # @param _division [Integer] How many copies it blends.
  def radial_blur(_angle, _division)
    (@@blurred ||= []) << [@width, @height]
  end

  # Tells the pixels each blur took since the last look.
  #
  # @return [Array<Array<Integer>>] The widths and heights.
  def self.blurred
    (@@blurred ||= []).slice!(0..-1)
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

  # Clears the bitmap.
  def clear
    @pixels.map! { :clear }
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

# The engine's sprite: its values in the engine's pixels, kept as set, its place and its origin cut
# to whole numbers.
class Sprite
  %w[x y ox oy].each { |name| class_eval("attr_reader :#{name}; def #{name}=(value); @#{name} = value.to_i; end") }
  attr_accessor :bitmap, :z, :zoom_x, :zoom_y, :bush_depth, :wave_amp, :wave_length, :opacity, :visible, :src_rect
  attr_reader :viewport

  # Makes a sprite at the top left, showing nothing.
  #
  # @param viewport [Viewport, nil] Its viewport, nil for the screen.
  def initialize(viewport = nil)
    @viewport = viewport
    @x = @y = @z = @ox = @oy = @bush_depth = @wave_amp = @wave_length = 0
    @zoom_x = @zoom_y = 1.0
    @visible = true
    @src_rect = Rect.new(0, 0, 0, 0)
  end

  # Frees the sprite.
  def dispose
    @disposed = true
  end

  # @return [Boolean] Whether it was freed.
  def disposed?
    @disposed == true
  end

  # Updates the sprite.
  def update; end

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
Plane.send(:attr_accessor, :bitmap)
Plane.send(:attr_writer, :visible)
# The engine answers true for a hidden plane too.
Plane.send(:define_method, :visible) { true }
Graphics = Module.new
{
  Viewport => %w[initialize rect rect= ox ox= oy oy=],
  Plane => %w[initialize dispose disposed? ox ox= oy oy= zoom_x zoom_x= zoom_y zoom_y=],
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

  # @return [Bitmap] The picture the game makes for an empty name.
  def self.empty_bitmap
    Bitmap.new(32, 32)
  end
end

load_scripts "logging", "hooks", "frame_times", "run", "settings", "screen", "screen_layer", "screen_window", "screen_classes", "theme"
Mod_Framework::UI::Engine.const_set(:Component, Module.new).const_set(:OPAQUE, 255)
RGSSError = Class.new(StandardError) unless defined?(RGSSError)
Mod_Framework::UI.define_singleton_method(:freed?) { |_object| false }
Mod_Framework::UI.define_singleton_method(:living) do |id, kind = nil|
  begin
    object = ObjectSpace._id2ref(id)
    object.is_a?(kind || Object) ? object : nil
  rescue RangeError
    nil
  end
end
load_scripts "pictures", "roots_surfaces", "style", "glyph_cache", "colors", "tree_canvas", "theme_skin_shapes"
Mod_Framework::Log.define_singleton_method(:write) { |_line| nil }
Mod_Framework::UI::Engine::Style.define_singleton_method(:draw_frame) { |*_args| nil }

theme = Mod_Framework::UI::Engine::Theme
layer = Mod_Framework::Screen::Layer
# The game's skin as the test paints it: each text color's square in a color of its own; the frame
# a band six lines deep, its top and left lit, its bottom and right shaded; the cursor see-through;
# the pause sign's first frame a triangle and the up arrow a square, which is no triangle.
clear, lit, shaded, sign, block = [0, 0, 0, 0], [255, 255, 255, 255], [80, 80, 80, 255], [200, 200, 200, 255], [9, 9, 9, 255]
clear, lit, shaded, sign, block = [clear, lit, shaded, sign, block].map { |values| Color.new(*values) }
GAME_SKIN.fill_rect(0, 0, 128, 128, clear)
GAME_SKIN.define_singleton_method(:get_pixel) { |x, y| read(x, y) }
colors = theme.color_parts
colors.each_with_index { |part, index| GAME_SKIN.fill_rect(*(part + [Color.new(index, 1, 2, 255)])) }
64.times { |y| 64.times { |x| GAME_SKIN.fill_rect(64 + x, y, 1, 1, x + y < 64 ? lit : shaded) if [x, y, 63 - x, 63 - y].min < 6 } }
GAME_SKIN.fill_rect(64, 64, 32, 32, Color.new(255, 255, 255, 32))
(6..12).each { |row| GAME_SKIN.fill_rect(96 + row - 5, 64 + row, 13 - 2 * (row - 6), 1, sign) }
GAME_SKIN.fill_rect(91, 17, 10, 6, block)
Mod_Framework::UI::Engine.const_set(:Scaled, Module.new).define_singleton_method(:plan) { |*_args| nil }
Mod_Framework.define_singleton_method(:available?) { false } unless Mod_Framework.respond_to?(:available?)

# UI Size Medium at 1280x960.
medium = 1.5
layer.instance_variable_set(:@factor, medium)
layer.instance_variable_set(:@on, true)
real = lambda { |picture, x, y| picture.read(*layer.box(x, y, 1, 1, medium).first(2)) }
made_before = Bitmap::MADE.size
preset = Struct.new(:game, :colors)
palette = Struct.new(:back, :picked, :preset)
painted = theme.send(:paint_skin, palette.new(Color.new(0, 0, 0, 255), Color.new(0, 0, 0, 255), preset.new(false, {})))
foreign = colors.each_index.reject do |index|
  left, top, width, height = layer.box(*(colors[index] + [medium]))
  (top...(top + height)).all? { |y| (left...(left + width)).all? { |x| painted.read(x, y) == Color.new(index, 1, 2, 255) } }
end
check("a skin painted at Medium keeps each text color of the game's skin on its own pixels, draws the pause sign, a triangle, as " \
      "that triangle, and the arrow, a square, as its own picture [colors not kept alone, the sign's middle, a spot of its box " \
      "outside the triangle, the square's corner]",
      [foreign.map { |index| colors[index] }, real.call(painted, 103, 72), real.call(painted, 97, 76), real.call(painted, 91, 22)],
      [[], sign, :clear, block])
game = theme.send(:paint_skin, palette.new(nil, nil, preset.new(true, {})))
band = (0...96).to_a.product((0...96).to_a).select { |x, y| [x, y, 95 - x, 95 - y].min < 6 }
check("the game's own look painted at Medium draws its frame from the game's skin, a real pixel for each of its 6 lines, the lit " \
      "and the shaded half meeting with no see-through pixel [pixels of the band neither lit nor shaded, the top's middle, the right " \
      "side's middle, the first pixel inside it]",
      [band.count { |x, y| ![lit, shaded].include?(game.read(96 + x, y)) }, game.read(144, 2), game.read(189, 48), game.read(144, 6)],
      [0, lit, shaded, :clear])
check("painting the skins frees every bitmap it made to copy the parts", Bitmap::MADE[made_before..-1].reject { |each| each.equal?(painted) || each.equal?(game) || each.disposed? }, [])

# At 640x480 the UI draws at a share of 0.9023 in a screen of 709x532 UI pixels. A box 150 wide in
# the bottom right corner, at x 559, ends on the canvas at round(709 x 0.9023) = 640; its left and
# its width rounded apart ended it at 504 + 135 = 639.
layer.instance_variable_set(:@factor, 1)
layer.instance_variable_set(:@share, 0.9022556390977443)
surface = layer.in_space(true) { Mod_Framework::UI::Engine::SpriteSurface.new }
layer.in_space(true) { surface.place(559, 400, 150, 132, 0, nil) }
picture = surface.bitmap
picture.fill_rect(0, 0, 150, 132, :box)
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
Bitmap.send(:define_method, :mf_engine_draw_text) { |_x, y, _width, height, text, _align = 0| lines << y + (height - text_size(text).height) / 2 }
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

# A party frame at the UI factor of 1280x960: a frame with a border of one line around a face at
# its left and the bars at its right. The border keeps a game pixel of room, 1.8 real pixels; its
# line is one real pixel, and the face and the bars reach it with no strip of the room between.
layer.instance_variable_set(:@share, 1.8045112781954886)
framed = layer.in_space(true) { Bitmap.new(80, 50) }
at = Struct.new(:bitmap, :x, :y).new(framed, 0, 0)
part = Struct.new(:rect, :parent, :surface, :inside_room, :content_rect, :real_reach_kept) do
  def draws_enabled?
    true
  end

  def palette
    nil
  end

  def game_look?
    false
  end
end
frame_part = part.new(Rect.new(10, 10, 60, 30), nil, at, [[1, 1, 1, 1], [1, 1, 1, 1]], Rect.new(11, 11, 58, 28))
face_part = part.new(Rect.new(11, 11, 28, 28), frame_part, at, [[0, 0, 0, 0], [0, 0, 0, 0]])
bars_part = part.new(Rect.new(39, 11, 30, 28), frame_part, at, [[0, 0, 0, 0], [0, 0, 0, 0]])
canvas_class = Mod_Framework::UI::Engine::Canvas
[[frame_part, lambda { Mod_Framework::UI::Engine::Style.draw_line_box(framed, 10, 10, 60, 30, :line) }],
 [face_part, lambda { framed.fill_rect(11, 11, 28, 28, :face) }],
 [bars_part, lambda { framed.fill_rect(39, 11, 30, 28, :bars) }]].each do |drawn, paint|
  canvas_class.new(drawn, at).reaching { paint.call }
end
middle = (25 * 1.8045112781954886).round
across = (0...framed.mf_native_width).map { |x| framed.read(x, middle) }
inside = across[across.index(:line)..across.rindex(:line)]
down = (0...framed.mf_native_height).map { |y| framed.read(30, y) }
check("a party frame's face and bars meet its border line at the UI factor of 1280x960 [line pixels at the left, at the right, " \
      "pixels between the lines neither face nor bars, the column through the face from its line down]",
      [inside.take_while { |each| each == :line }.size, inside.reverse.take_while { |each| each == :line }.size,
       inside.count { |each| ![:line, :face, :bars].include?(each) }, down.drop_while { |each| each != :line }.chunk { |each| each }.map(&:first)],
      [1, 1, 0, [:line, :face, :line, :clear]])

# The same frame drawn anew on the spare picture of a part of it from x 20, as a repaint draws a
# spot, lands on the pixels it takes drawn whole, with the reach each part kept from then.
kept = [frame_part, face_part, bars_part].map(&:real_reach_kept)
spare = layer.in_space(true) { Bitmap.new(40, 50) }
spare.mf_away = [20, 0]
spare_at = Struct.new(:bitmap, :x, :y).new(spare, 20, 0)
[[frame_part, lambda { Mod_Framework::UI::Engine::Style.draw_line_box(spare, -10, 10, 60, 30, :line) }],
 [face_part, lambda { spare.fill_rect(-9, 11, 28, 28, :face) }],
 [bars_part, lambda { spare.fill_rect(19, 11, 30, 28, :bars) }]].each do |drawn, paint|
  canvas_class.new(drawn, spare_at).reaching { paint.call }
end
from = layer.real(20, framed.mf_scale_value)
check("the party frame drawn anew on a spare picture from x 20 lands on the pixels it takes drawn whole [differing pixels, " \
      "reaches kept]",
      [(0...spare.mf_native_height).to_a.product((0...spare.mf_native_width).to_a).count { |y, x| spare.read(x, y) != framed.read(from + x, y) },
       [frame_part, face_part, bars_part].map(&:real_reach_kept).zip(kept).all? { |now, before| now.equal?(before) }],
      [0, true])

# An icon flush with the same frame's inner sides: the box it is drawn in reaches the line as a
# fill would, but the icon is pixel art and keeps its whole-pixel size, as drawn outside the frame.
# The kept parts of an enlarged picture: none kept here, so each part is stretched by the engine.
Mod_Framework::UI::Engine::Scaled.const_set(:Copies, Class.new do
  def initialize(*_args); end

  def picture(*_args)
    nil
  end
end)
icon = Bitmap.new(24, 24)
icon.fill_rect(0, 0, 24, 24, :icon)
icon.mf_sharp!
icon_columns = lambda do |bitmap|
  row = (0...bitmap.mf_native_width).map { |x| bitmap.read(x, (20 * 1.8045112781954886).round) }
  [row.index(:icon), row.count(:icon)]
end
reached = layer.in_space(true) { Bitmap.new(80, 50) }
reached_at = Struct.new(:bitmap, :x, :y).new(reached, 0, 0)
reached_frame = part.new(Rect.new(10, 10, 60, 30), nil, reached_at, [[1, 1, 1, 1], [1, 1, 1, 1]], Rect.new(11, 11, 58, 28))
icon_part = part.new(Rect.new(11, 11, 24, 24), reached_frame, reached_at, [[0, 0, 0, 0], [0, 0, 0, 0]])
canvas_class.new(icon_part, reached_at).reaching do
  reached.fill_rect(11, 11, 24, 24, :face)
  reached.stretch_blt(Rect.new(11, 11, 24, 24), icon, icon.rect)
end
alone = layer.in_space(true) { Bitmap.new(80, 50) }
alone.stretch_blt(Rect.new(11, 11, 24, 24), icon, icon.rect)
check("an icon flush with a reached side keeps its whole-pixel size [the fill's first column moved to the line, the icon's place " \
      "and columns as drawn alone]",
      [reached.mf_real_box(10, 10, 1, 1)[0] + 1, icon_columns.call(reached)],
      [(0...reached.mf_native_width).find { |x| reached.read(x, 30) == :face }, icon_columns.call(alone)])

# Two bars filling the same frame's inside, a box split in two as the party frame lays them, meet
# its lines on all four sides with no strip between, the last bar taking the pixel an even split
# leaves over; a part inside a frame that keeps padding past its border stays where its own box
# rounds, off the line.
barred = layer.in_space(true) { Bitmap.new(80, 50) }
barred_at = Struct.new(:bitmap, :x, :y).new(barred, 0, 0)
barred_frame = part.new(Rect.new(10, 10, 60, 30), nil, barred_at, [[1, 1, 1, 1], [1, 1, 1, 1]], Rect.new(11, 11, 58, 28))
split_part = part.new(Rect.new(11, 11, 58, 28), barred_frame, barred_at, [[0, 0, 0, 0], [0, 0, 0, 0]])
canvas_class.new(barred_frame, barred_at).reaching { Mod_Framework::UI::Engine::Style.draw_line_box(barred, 10, 10, 60, 30, :line) }
bar_canvas = canvas_class.new(split_part, barred_at)
bar_canvas.reaching do
  [:hp, :mp].each_with_index do |color, place|
    box = bar_canvas.send(:bar_box, 0, 0, 58, 28, 0, [place, 2])
    barred.fill_rect(11 + box[0], 11 + box[1], box[2], box[3], color)
  end
end
bar_column = (0...barred.mf_native_height).map { |y| barred.read((50 * 1.8045112781954886).round, y) }
bar_runs = bar_column.drop_while { |each| each != :line }.chunk { |each| each }.map { |color, run| [color, run.size] }.take(4)
across = lambda { |y| (0...barred.mf_native_width).map { |x| barred.read(x, (y * 1.8045112781954886).round) }.chunk { |each| each }.map(&:first) }
padded = layer.in_space(true) { Bitmap.new(80, 50) }
padded_at = Struct.new(:bitmap, :x, :y).new(padded, 0, 0)
padded_frame = part.new(Rect.new(10, 10, 60, 30), nil, padded_at, [[1, 1, 1, 1], [3, 3, 3, 3]], Rect.new(13, 13, 54, 24))
padded_part = part.new(Rect.new(13, 13, 54, 24), padded_frame, padded_at, [[0, 0, 0, 0], [0, 0, 0, 0]])
canvas_class.new(padded_part, padded_at).reaching { padded.fill_rect(13, 13, 54, 24, :face) }
hp_high, mp_high = bar_runs[1][1], bar_runs[2][1]
check("split bars filling a frame meet its lines on all four sides, a part inside padding stays off the line [the column " \
      "through the bars from the top line down, the rows through each bar, the last bar the thicker by the odd pixel or as " \
      "thick, the padded part's first column]",
      [bar_runs.map(&:first), across.call(15), across.call(35), [0, 1].include?(mp_high - hp_high),
       (0...padded.mf_native_width).find { |x| padded.read(x, 40) == :face }],
      [[:line, :hp, :mp, :line], [:clear, :line, :hp, :line, :clear], [:clear, :line, :mp, :line, :clear], true,
       padded.mf_real_box(13, 13, 1, 1)[0]])

# Two sprites showing one CG at 1280x960 with HD Text on show one smooth copy at twice its size,
# made once and freed with the last sprite that shows it. A sprite whose CG changes every frame, as
# in an animation, shows the CGs themselves until one stays a third of a second, then its copy.
made = []
scaled = Mod_Framework::UI::Engine::Scaled
scaled.define_singleton_method(:plan) { |_width, _height, room, _fit, _sampling| room }
scaled.define_singleton_method(:picture) { |_sheet, _part, room, _sampling| made << Bitmap.new(*room) and made.last }
frame = 0
Mod_Framework::UI::Engine.const_set(:Key, Module.new).define_singleton_method(:frame) { frame }
layer.instance_variable_set(:@share, nil)
layer.instance_variable_set(:@factor, 2)
layer.hd = true
cg = Bitmap.new("Graphics/Pictures/cg")
first, second = Array.new(2) { Sprite.new }
[first, second].each { |each| each.bitmap = cg }
copies = [first, second].map { |each| each.mf_native_bitmap }
first.dispose
kept = !copies[0].disposed?
second.dispose
check("two sprites showing one CG at twice its size [copies made, one shared, its width, kept while one shows it, freed after]",
      [made.size, copies[0].equal?(copies[1]), copies[0].mf_native_width, kept, copies[0].disposed?], [1, true, 256, true, true])
made.clear
cgs = [Bitmap.new("Graphics/Pictures/a"), Bitmap.new("Graphics/Pictures/b")]
flipping = Sprite.new
30.times do |count|
  frame += 1
  flipping.bitmap = cgs[count % 2]
  flipping.update
end
flipped = [made.size, flipping.mf_native_bitmap.equal?(cgs[1])]
20.times do
  frame += 1
  flipping.update
end
shown = flipping.mf_native_src_rect
check("a sprite whose CG changes every frame [copies made over 30 frames, shows the CG itself, copies once it stayed, shows the " \
      "copy, its whole source box, at the zoom that keeps its size]",
      flipped + [made.size, flipping.mf_native_bitmap.equal?(made.last), [shown.width, shown.height], flipping.mf_native_zoom_x],
      [1, true, 2, true, [256, 256], 1.0])

# A CG zoomed from whole size to three quarters over half a second, as a Move Picture does, shows
# whole pixels while its zoom changes, making and keeping no copy, and once its zoom stayed a third
# of a second shows a copy at the scale it shows at.
made.clear
zoomed = Sprite.new
zoomed.bitmap = cg = Bitmap.new("Graphics/Pictures/cg")
25.times { frame += 1; zoomed.update }
most_kept = 0
30.times do |count|
  frame += 1
  zoomed.zoom_x = zoomed.zoom_y = 1 - 0.25 * (count + 1) / 30
  zoomed.update
  most_kept = [most_kept, cg.instance_variable_get(:@mf_copies).size].max
end
moving = [made.size, zoomed.mf_native_bitmap.equal?(cg), most_kept]
20.times { frame += 1; zoomed.update }
check("a CG zoomed every frame [copies made by the end of the zoom, the first before it, shows the CG itself, most copies kept, copies once " \
      "its zoom stayed, the copy's width, the zoom that keeps its size]",
      moving + [made.size, zoomed.mf_native_bitmap.mf_native_width, zoomed.mf_native_zoom_x], [1, true, 0, 2, 192, 1.0])

# A box's picture at the UI factor of 1280x960 standing at each of nine places shows its right
# line one real pixel thick; it rounded by its own top left and showed a spare pixel past it. A
# root moving every other frame, as a slide moves it, draws anew whole once when it starts and once
# when it held still at its new place, never while it moves.
layer.instance_variable_set(:@factor, 1)
layer.instance_variable_set(:@share, 1.8045112781954886)
standing = layer.in_space(true) { Mod_Framework::UI::Engine::SpriteSurface.new }
standing.show(true)
redraws = 0
draw_standing = lambda do |x|
  layer.in_space(true) { standing.place(x, 0, 40, 20, 0, nil) }
  next unless standing.dirty

  redraws += 1
  picture = standing.bitmap
  picture.mf_native_clear_rect(0, 0, picture.mf_native_width, picture.mf_native_height)
  picture.fill_rect(0, 0, 40, 20, :box)
  Mod_Framework::UI::Engine::Style.draw_line_box(picture, 0, 0, 40, 20, :line)
  standing.dirty = false
end
right_lines = lambda do
  sprite = standing.instance_variable_get(:@sprite)
  shown = sprite.mf_native_src_rect
  (shown.x...shown.x + shown.width).map { |x| standing.bitmap.read(x, 10) }.reverse.take_while { |each| each == :line }.size
end
lines_standing = (100..108).map do |x|
  draw_standing.call(x)
  Mod_Framework::Screen::Layer::STEADY_FRAMES.times { frame += 1; draw_standing.call(x) }
  right_lines.call
end
redraws = 0
40.times { |count| frame += 1; draw_standing.call(120 + count / 2) }
moved = [redraws, standing.bitmap.mf_away]
Mod_Framework::Screen::Layer::STEADY_FRAMES.times { frame += 1; draw_standing.call(139) }
check("a box's picture at 1280x960 standing at nine places, and moving every other frame [right line pixels at each place, " \
      "whole redraws while it moves, rounds by its own top left then, whole redraws once it stood, rounds where it stands then]",
      [lines_standing.uniq, moved, redraws, standing.bitmap.mf_away], [[1], [1, nil], 2, [139, 0]])

# A game window at the same factor, moved right after it was made as a scene places its windows,
# paints its skin once, where it stands. Moved a pixel every other frame it paints anew whole once
# as it starts, keeps its back and frame shown, and paints once more where it stands once it stood
# still; its frame's sprites stay at its top, which the engine stacks it by.
Tone = Struct.new(:red, :green, :blue, :gray) do
  def set(*values)
    values.each_with_index { |value, index| self[index] = value }
  end
end
Sprite.send(:define_method, :tone) { @tone ||= Tone.new(0, 0, 0, 0) }
Mod_Framework::UI.const_set(:Game, Module.new).define_singleton_method(:current_scene) { :map }
skin = Bitmap.new(128, 128)
skin.fill_rect(0, 0, 128, 128, :skin)
engine_window = Object.new
{ :x => 100, :y => 50, :width => 200, :height => 120, :z => 100, :ox => 0, :oy => 0, :padding => 12, :padding_bottom => 12,
  :opacity => 255, :back_opacity => 192, :contents_opacity => 255, :openness => 255, :active => true, :visible => true,
  :arrows_visible => true, :pause => false, :windowskin => skin, :contents => nil, :viewport => nil, :cursor_rect => Rect.new(0, 0, 0, 0),
  :tone => Tone.new(0, 0, 0, 0) }.each { |name, value| engine_window.define_singleton_method("mf_native_#{name}") { value } }
engine_window.define_singleton_method(:mf_native_visible=) { |_value| }
engine_viewport = :kept
engine_window.define_singleton_method(:mf_native_viewport=) { |value| engine_viewport = value }
engine_window.define_singleton_method(:mf_ui?) { true }
engine_window.define_singleton_method(:mf_share) { nil }
drawn = Mod_Framework::Screen::DrawnWindow
skins_painted = 0
drawn.send(:alias_method, :test_draw_skin, :draw_skin)
drawn.send(:define_method, :draw_skin) { skins_painted += 1; test_draw_skin }
game_window = drawn.new(engine_window)
check("the engine's own window leaves its viewport as sprites draw it", engine_viewport, nil)
game_window.y = 60
frame += 1
drawn.paint_waiting
placed_first = [skins_painted, game_window.instance_variable_get(:@placed_at)]
back_hidden = 0
40.times do |count|
  frame += 1
  game_window.x = 100 + count / 2
  drawn.paint_waiting
  back_hidden += 1 unless game_window.instance_variable_get(:@back).visible
end
moving_window = [skins_painted, game_window.instance_variable_get(:@placed_at)]
Mod_Framework::Screen::Layer::STEADY_FRAMES.times do
  frame += 1
  drawn.paint_waiting
  back_hidden += 1 unless game_window.instance_variable_get(:@back).visible
end
frame_pieces = game_window.instance_variable_get(:@frames).select(&:visible)
check("a game window at 1280x960 moved after it was made, then every other frame [skins painted and where it rounds at first, " \
      "skins painted and where it rounds while it moves, skins painted once it stood, where it rounds then, frames its back hid, " \
      "its frame sprites' tops]",
      placed_first + moving_window + [skins_painted, game_window.instance_variable_get(:@placed_at), back_hidden, frame_pieces.map(&:y).uniq],
      [1, [100, 60], 2, nil, 3, [119, 60], 0, [60]])

# A game window made while Windows refuses the game more pictures: it shows its contents without its
# skin, still moves, scrolls, takes a cursor, hides and closes, never touching the engine's window,
# whose ox= closes the game then; it paints its skin at its next size once pictures are made again.
refused = false
Bitmap.send(:alias_method, :test_engine_initialize, :mf_native_initialize)
Bitmap.send(:define_method, :mf_native_initialize) do |*args|
  raise RGSSError, "failed to create bitmap" if refused

  test_engine_initialize(*args)
end
bare = drawn.new(engine_window)
bare.contents = layer.in_space(true) { Bitmap.new(176, 200) }
looks = lambda do
  [:@back, :@cursor, :@shown].map { |name| sprite = bare.instance_variable_get(name); sprite.visible && sprite.bitmap ? true : false } +
    [bare.instance_variable_get(:@frames).count { |sprite| sprite.visible && sprite.bitmap },
     bare.instance_variable_get(:@arrows)[:down].then { |sprite| sprite.visible && sprite.bitmap.equal?(skin) }]
end
refused = true
drawn.paint_waiting
unpainted_looks = looks.call
bare.move(40, 30, 200, 120)
bare.cursor_rect = Rect.new(0, 24, 80, 24)
bare.oy = 24
bare.visible = false
bare.openness = 128
drawn.paint_waiting
bare.openness = 255
bare.visible = true
drawn.paint_waiting
used = [bare.instance_variable_get(:@shown).then { |sprite| [sprite.x, sprite.y, sprite.src_rect.y] }, looks.call]
refused = false
bare.width = 180
drawn.paint_waiting
painted_again = looks.call
bare.dispose
check("a game window whose skin's pictures are refused [back, cursor, contents, frame pieces and the arrow down shown, its contents' left, its top, which stays the window's, and first " \
      "row once it moved, scrolled, hid and showed again, what shows then, what shows at its next size, whether it was freed]",
      [unpainted_looks, used, painted_again, bare.disposed?],
      [[false, false, true, 0, true], [[52, 30, 24], [false, false, true, 0, true]], [true, true, true, 4, true], true])

# Windows a scene drops without freeing them on a viewport that hides them, their skins never
# painted, go with the collector; one the scene keeps paints once the viewport shows.
hiding = Struct.new(:shows, :freed) { def mf_shows?(*_args) shows end; def disposed?; freed end }.new(false, false)
Sprite.send(:attr_writer, :viewport)
drop_windows = lambda { |count| count.times { drawn.new(engine_window).viewport = hiding } }
kept_window = drawn.new(engine_window)
kept_window.viewport = hiding
drop_windows.call(50)
GC.start
drawn.paint_waiting
left_waiting = drawn.instance_variable_get(:@waiting).size
hiding.shows = true
drawn.paint_waiting
check("50 windows dropped and one kept on a hiding viewport [no more than a few wait after a collection, the kept one's back shows " \
      "once the viewport does, windows waiting then]",
      [left_waiting < 10, kept_window.instance_variable_get(:@back).visible, drawn.instance_variable_get(:@waiting).size], [true, true, 0])

# The game sets a window's values several times a step, such as the bar over an enemy, which it moves
# to three places and shows again each time.
places = 0
drawn.send(:alias_method, :test_place, :place)
drawn.send(:define_method, :place) { places += 1; test_place }
tops = lambda { kept_window.instance_variable_get(:@frames).map(&:y).uniq + [kept_window.instance_variable_get(:@back).visible] }
steps = [[[:y=, 20], [:y=, 90]], [[:y=, 20], [:y=, 90], [:visible=, true]], [[:visible=, false]], [[:y=, 30], [:visible=, true], [:visible=, false]], [[:visible=, true]]].map do |values|
  places = 0
  values.each { |name, value| kept_window.send(name, value) }
  drawn.paint_waiting
  [places, tops.call]
end
kept_window.y = 40
hiding.freed = true
drawn.paint_waiting
check("a window set twice, set to the same place again, hidden, moved while it hides and shown again [times its sprites were placed, once more where its skin was painted, their tops, " \
      "whether its back shows], then set on a viewport the game freed [windows waiting]",
      [steps, drawn.instance_variable_get(:@waiting).size], [[[2, [90, true]], [0, [90, true]], [1, [90, false]], [0, [90, false]], [1, [30, true]]], 0])
drawn.send(:alias_method, :place, :test_place)

# Two windows at one place, the older of them made hidden: the framework draws many so in their place.
kept_window.visible = false
born = []
Sprite.define_singleton_method(:new) { |*args| super(*args).tap { |sprite| born << sprite } }
older, younger = [false, true].map { |shows| drawn.new(engine_window).tap { |window| window.visible = shows } }
drawn.paint_waiting
hidden_sprites = older.sprites.size
younger.tone = Tone.new(10, 20, 30)
older.visible = true
drawn.paint_waiting
ages = [older, younger].map { |window| window.sprites.map { |sprite| born.index(sprite) }.minmax }
Sprite.singleton_class.send(:remove_method, :new)
check("a window made hidden and shown after one made later at its place [its sprites while it hides, once it shows, whether each is older than those of the later window, the later window's tone]",
      [hidden_sprites, older.sprites.size, ages[0][1] < ages[1][0], younger.tone.to_a.first(3).map(&:to_i)], [0, 12, true, [10, 20, 30]])
[older, younger].each(&:dispose)

# The shop hides its list of goods and shows the number to buy, made before the list, for the first time;
# a window that moves lies above another one that shows for the first time.
number, moving_under, goods, moving = Array.new(4) { drawn.new(engine_window) }
[number, moving_under].each { |window| window.visible = false }
[moving_under, moving].each { |window| window.y = 90 }
drawn.paint_waiting
goods.visible = false
drawn.paint_waiting
number.visible = true
moving.x = 300
drawn.paint_waiting
frame += 1
moving.x = 310
moving_under.visible = true
drawn.paint_waiting
contents_places = [goods, moving].map { |window| window.sprites.select(&:visible).map { |sprite| [sprite.x, sprite.y] }.include?([0, 0]) }
goods.visible = true
drawn.paint_waiting
check("a window hidden and one moving as a window made before each shows for the first time at its place [whether a sprite of each stands at the screen's corner, " \
      "sprites of the hidden one as it shows again, drawings that wait twice]",
      [contents_places, goods.sprites.size, drawn.instance_variable_get(:@waiting).then { |ids| ids.size - ids.uniq.size }], [[false, false], 12, 0])
[number, moving_under, goods, moving].each(&:dispose)
kept_window.visible = true

# The translated game measures a text by giving its window other contents and the old ones back.
hiding.freed = false
kept_window.contents = list = Bitmap.new(176, 400)
kept_window.oy = 48
drawn.paint_waiting
cut = lambda { kept_window.instance_variable_get(:@shown).src_rect.then { |box| [box.y, box.height] } }
scrolled = cut.call
kept_window.contents = Bitmap.new(8, 8)
kept_window.contents = list
drawn.paint_waiting
check("a scrolled window given other contents and its own back in one step [the part it shows, by the window's height, is the one before]",
      [scrolled[0], scrolled[1] < 400, cut.call], [48, true, scrolled])

# A game window 180 pixels wide and 120 high, as the title's boxes, at the UI factor of a 1920x1440
# fullscreen, where the pieces of its frame round to one pixel more or less by where they lie, and at
# factor 1, standing at nine places. Its two lines run round it whole, each one real pixel thick on
# all four sides, its back's pattern fills the inside with no strip left out, its cursor, also one
# smaller than the skin's, has a line of one real pixel, and half open its frame's pictures still
# meet and end with its back.
Bitmap.send(:define_method, :mf_native_clear_rect) do |*args|
  x, y, width, height = args[0].is_a?(Rect) ? [args[0].x, args[0].y, args[0].width, args[0].height] : args
  mf_engine_fill_rect(x, y, width, height, :clear)
end
# Lays a sprite's shown pixels over those of a picture of the canvas around a window, the see-through ones left out.
lay = lambda do |shown, sprite, left, top|
  from = sprite.mf_native_src_rect
  from.height.times do |row|
    from.width.times do |column|
      pixel = sprite.bitmap.read(from.x + column, from.y + row)
      shown[[sprite.mf_native_x - sprite.mf_native_ox + column - left, sprite.mf_native_y - sprite.mf_native_oy + row - top]] = pixel unless pixel == :clear
    end
  end
end
title_boxes = lambda do |factor|
  layer.instance_variable_set(:@share, factor)
  lined_skin = layer.in_space(true) { Bitmap.new(128, 128) }
  [[[0, 0, 64, 64], [], :back], [[0, 64, 64, 64], [], :pattern], [[64, 0, 64, 64], [:rim, :edge], :clear], [[64, 64, 32, 32], [:cursor_line], :cursor]].each do |part, lines, inside|
    left, top, width, height = layer.box(*(part + [factor]))
    (lines + [inside]).each_with_index { |look, line| lined_skin.mf_native_fill_rect(left + line, top + line, width - 2 * line, height - 2 * line, look) }
  end
  (0...9).map do |step|
    { :x => 265 + step, :y => 340 + step, :width => 180, :height => 120, :windowskin => lined_skin, :cursor_rect => Rect.new(0, 24, 156, 24) }.each do |name, value|
      engine_window.define_singleton_method("mf_native_#{name}") { value }
    end
    box = drawn.new(engine_window)
    drawn.paint_waiting
    back, frames, cursor = [:@back, :@frames, :@cursor].map { |name| box.instance_variable_get(name) }
    left, top, width, height = layer.box(265 + step, 340 + step, 180, 120, factor)
    shown = {}
    ([back] + frames).each { |sprite| lay.call(shown, sprite, left, top) }
    wrong = (0...height).to_a.product((0...width).to_a).count do |row, column|
      shown[[column, row]] != [:rim, :edge].fetch([column, row, width - 1 - column, height - 1 - row].min, :pattern)
    end
    past = shown.keys.count { |x, y| x < 0 || y < 0 || x >= width || y >= height }
    cursors = [[156, 24], [16, 12]].map do |size|
      box.cursor_rect = Rect.new(0, 24, *size)
      picture = cursor.bitmap
      across, down = cursor.mf_native_src_rect.width, cursor.mf_native_src_rect.height
      (0...down).to_a.product((0...across).to_a).count do |row, column|
        (picture.read(column, row) == :cursor_line) != ([column, row, across - 1 - column, down - 1 - row].min == 0)
      end
    end
    box.openness = 128
    drawn.paint_waiting
    rows = ([back] + frames).map { |sprite| [-sprite.mf_native_oy, sprite.mf_native_src_rect.height - sprite.mf_native_oy] }
    apart = [rows[1][0] - rows[0][0], rows[3][0] - rows[1][1], rows[4][0] - rows[1][1], rows[2][0] - rows[3][1], rows[2][0] - rows[4][1], rows[0][1] - rows[2][1]]
    [wrong, past, cursors, apart.uniq]
  end.uniq
end
check("a title box at the UI factor of a 1920x1440 fullscreen and at factor 1, at nine places [pixels of its frame and back that are " \
      "not its lines, one real pixel each, and its pattern; pixels past its box; pixels of a wide and of a small cursor that are not " \
      "its line and its inside; the rows its frame's pictures and its back lie apart half open]",
      [2.7067669172932334, 1].map(&title_boxes), [[[0, 0, [0, 0], [0]]]] * 2)
layer.instance_variable_set(:@share, 1.8045112781954886)

# A part with a text, flush with the right side of a root at the UI factor of 1280x960 that keeps
# no padding past its border and cut at its left by a clip, drawn anew where the root's picture
# stands: copied from its spare picture, it lands on the pixels it takes drawn on the picture
# itself, no column of its text doubled or lost, at each of nine places.
load_scripts "roots"
# Stands in for the UI's overlap of two rectangles, which this test does not load.
Mod_Framework::UI.define_singleton_method(:overlap) do |one, other|
  left = [one.x, other.x].max
  top = [one.y, other.y].max
  Rect.new(left, top, [one.x + one.width, other.x + other.width].min - left, [one.y + one.height, other.y + other.height].min - top)
end
Bitmap.send(:define_method, :mf_engine_draw_text) do |x, y, width, height, _text, _align = 0|
  (0...width).each { |column| (0...height).each { |row| put(x + column, y + row, [:glyph, column]) } }
end
text_part = Struct.new(:rect, :parent, :surface, :inside_room, :content_rect, :real_reach_kept) do
  def draws_enabled?
    true
  end

  def palette
    nil
  end

  def game_look?
    false
  end

  def draw_whole(canvas)
    picture = canvas.instance_variable_get(:@bitmap)
    left = canvas.instance_variable_get(:@left)
    top = canvas.instance_variable_get(:@top)
    picture.fill_rect(left, top, rect.width, rect.height, :field)
    picture.draw_text(left + 2, top + 2, rect.width - 4, 14, "Herbs")
  end
end
clipped_rows = (100..108).map do |spot|
  roots = Object.new.extend(Mod_Framework::UI::Engine::Root)
  roots.instance_variable_set(:@rect, Rect.new(spot, 40, 120, 40))
  roots.define_singleton_method(:inside_room) { [[1, 1, 1, 1], [1, 1, 1, 1]] }
  root_picture = layer.in_space(true) { Bitmap.mf_by_edges(120, 40) }
  root_picture.mf_away = [spot, 40]
  root_at = Struct.new(:bitmap, :x, :y).new(root_picture, spot, 40)
  whole_picture = layer.in_space(true) { Bitmap.mf_by_edges(120, 40) }
  whole_picture.mf_away = [spot, 40]
  whole_at = Struct.new(:bitmap, :x, :y).new(whole_picture, spot, 40)
  holder = text_part.new(Rect.new(spot, 40, 120, 40), nil, root_at, [[1, 1, 1, 1], [1, 1, 1, 1]], Rect.new(spot + 1, 41, 118, 38))
  shown_part = text_part.new(Rect.new(spot + 41, 41, 78, 20), holder, root_at, [[0, 0, 0, 0], [0, 0, 0, 0]])
  layer.in_space(true) { roots.send(:draw_clipped, shown_part, root_at, Rect.new(spot + 51, 41, 68, 38)) }
  canvas_class.new(shown_part, whole_at).reaching { shown_part.draw_whole(canvas_class.new(shown_part, whole_at)) }
  from = root_picture.mf_real_box(51, 0, 1, 1)[0]
  (0...root_picture.mf_native_height).to_a.product((from...root_picture.mf_native_width).to_a).count { |y, x| root_picture.read(x, y) != whole_picture.read(x, y) }
end
check("a clipped part with a text flush with a root's right side, drawn anew at nine places [pixels that differ from it drawn whole]",
      clipped_rows.uniq, [0])

# The background of a battle at 1280x960, a picture the engine would blur in four times the pixels;
# the DLL finds no pixels here, so the engine blurs it.
Mod_Framework::UI::Pictures.define_singleton_method(:radial_blur) { |_bitmap, _angle, _division| false }
background = layer.in_space(true) { Bitmap.new(64, 48) }
background.fill_rect(0, 0, 64, 48, :map)
before = Bitmap::MADE.size
background.radial_blur(120, 16)
scale = background.mf_scale_value
check("a picture at a scale blurs in the game's pixels and fills its own again [the scale above 1, the pixels blurred, its corners, the bitmaps left]",
      [scale > 1, Bitmap.blurred, [[0, 0], [background.mf_native_width - 1, background.mf_native_height - 1]].map { |x, y| background.read(x, y) },
       Bitmap::MADE.drop(before).reject { |each| each.disposed? }.size],
      [true, [[64, 48]], [:map, :map], 0])

# A map's background plane through a map without a background, a hidden one with a background and
# back, then a script that draws on the empty picture, hides the plane, clears the picture and draws on it.
plane = Plane.new
plane.visible = true
told_and_painted = lambda { [plane.visible, plane.instance_variable_get(:@visible)] }
plane.bitmap = Cache.empty_bitmap
states = [told_and_painted.call]
plane.visible = false
plane.bitmap = Bitmap.new(32, 32)
states << told_and_painted.call
plane.visible = true
plane.bitmap = Cache.empty_bitmap
states << told_and_painted.call
plane.bitmap.fill_rect(0, 0, 1, 1, :fog)
states << told_and_painted.call
plane.visible = false
plane.bitmap.clear
plane.bitmap.fill_rect(0, 0, 1, 1, :fog)
states << told_and_painted.call
check("a plane with the game's empty picture, hidden and given another, given an empty one again, that one drawn on, then hidden, cleared and drawn on [visible to scripts, painted]",
      states, [[true, false], [false, false], [true, false], [true, true], [false, false]])

# A sprite with a picture made by a size, as Sprite_ShowKey's: drawn on, cleared, drawn on while a script
# hides it, cleared again, its address asked as a script's own library does, cleared once more, given
# a file's picture cleared before; and one freed, whose picture lives on.
sprite = Sprite.new
seen = lambda { [sprite.visible, sprite.mf_native_visible] }
key = Bitmap.new(40, 40)
steps = {
  "fresh" => lambda { sprite.bitmap = key },
  "drawn on" => lambda { key.fill_rect(0, 0, 4, 4, :key) },
  "cleared" => lambda { key.clear },
  "hidden" => lambda { sprite.visible = false },
  "drawn on while hidden" => lambda { key.blt(0, 0, GAME_SKIN, Rect.new(0, 0, 4, 4)) },
  "shown" => lambda { sprite.visible = true },
  "cleared again" => lambda { key.clear },
  "address asked" => lambda { key.object_id },
  "cleared after that" => lambda { key.clear },
  "a file's picture" => lambda { sprite.bitmap = Bitmap.new("Graphics/System/Window").tap(&:clear) },
}
followed = steps.map do |name, step|
  step.call
  [name, seen.call]
end
key = Bitmap.new(40, 40)
sprite.bitmap = key
listed = [key.instance_variable_get(:@mf_shown_by).count]
sprite.dispose
listed << key.instance_variable_get(:@mf_shown_by).count
key.fill_rect(0, 0, 4, 4, :key)
check("a sprite whose picture is made by a size, drawn on, cleared, hidden, its address asked [visible to scripts, painted], and the sprites its picture " \
      "follows before and after one is freed",
      [followed, listed],
      [[["fresh", [true, false]], ["drawn on", [true, true]], ["cleared", [true, false]], ["hidden", [false, false]], ["drawn on while hidden", [false, false]],
        ["shown", [true, true]], ["cleared again", [true, false]], ["address asked", [true, true]], ["cleared after that", [true, true]],
        ["a file's picture", [true, true]]], [1, 0]])

# A sprite dropped without being freed, whose id the game gives to a new window before its picture is drawn on.
key = Bitmap.new(40, 40)
(sprite = Sprite.new).bitmap = key
window = Window.allocate
window.define_singleton_method(:disposed?) { false }
key.instance_variable_get(:@mf_shown_by).add(window)
key.fill_rect(0, 0, 4, 4, :key)
check("a picture drawn on although a window has the id of a sprite that showed it, and the sprite that still shows it is painted",
      sprite.mf_native_visible, true)

# The engine's texts at the UI factor of 1280x960: a letter is as wide as its kind in whole pixels, so
# it does not grow with the font's size, a text starting with a W measures what that reaches left of
# its start as well, a line is as high as its font whatever it says, and a letter's ink starts a pixel
# right of the letter, each pixel told by its letter, column and row.
LETTER_SHARES = { " " => 0.5, "i" => 0.3, "l" => 0.3, "t" => 0.4, "W" => 0.9 }
measured = []
written = []
lines = []
copied = []
Bitmap.class_eval do
  define_method(:letter_width) { |letter| ((LETTER_SHARES[letter] || (letter.ord > 0x3000 ? 1.0 : 0.55)) * self.font.size).round }

  define_method(:text_size) do |text|
    measured << text
    Rect.new(0, 0, text.each_char.inject(text.start_with?("W") ? 2 : 0) { |sum, letter| sum + letter_width(letter) }, self.font.size)
  end

  define_method(:mf_engine_draw_text) do |x, y, _width, height, text, _align = 0|
    written << text
    lines << y + (height - self.font.size) / 2
    text.each_char do |letter|
      wide = letter_width(letter)
      (1..wide - 2).each { |column| self.font.size.times { |row| put(x + column, lines.last + row, [letter, column, row]) } } unless letter == " "
      x += wide
    end
  end

  define_method(:mf_engine_blt) do |x, y, source, part, _opacity = 255|
    copied << [self, x, part]
    part.height.times do |row|
      part.width.times do |column|
        ink = source.read(part.x + column, part.y + row)
        put(x + column, y + row, ink) unless ink == :clear
      end
    end
  end

  define_method(:mf_native_get_pixel) { |x, y| Color.new(255, 255, 255, read(x, y) == :clear ? 0 : 255) }
end
engine = Mod_Framework::UI::Engine
engine.const_set(:List, Module.new).const_set(:BAR_ROOM, 10)
# The drawing of recorded texts, GameDrawing, taken alone from its script.
drawing = File.read(File.join(SCRIPTS_DIR, "game_drawing.rbx"))[/^      module GameDrawing\r?\n.*?^      end\r?\n/m]
eval("module Mod_Framework; module UI; module Engine; #{drawing}; end; end; end")
Mod_Framework::UI.define_singleton_method(:font_bitmap) { |size| Bitmap.new(1, 1).tap { |picture| engine::Style.use_font(picture, size, engine::Style::TEXT) } }
text_palette = Object.new
[:drawn_text, :drawn].each { |name| text_palette.define_singleton_method(name) { |color| color } }
text_palette.define_singleton_method(:animated) { |*_look| nil }
text_palette.define_singleton_method(:named) { |_name| Color.new(255, 255, 255, 255) }
labelled = Struct.new(:rect, :palette) do
  def draws_enabled?
    true
  end

  def game_look?
    false
  end
end
canvas_of = lambda do
  picture = layer.in_space(true) { Bitmap.new(200, 40) }
  picture.font.color = picture.font.out_color = Color.new(0, 0, 0, 255)
  canvas_class.new(labelled.new(Rect.new(0, 0, 200, 40), text_palette), Struct.new(:bitmap, :x, :y).new(picture, 0, 0))
end
# The column each letter starts at on a picture and the row its line starts at.
starts = lambda do |picture|
  spots = (0...picture.mf_native_height).to_a.product((0...picture.mf_native_width).to_a).select { |y, x| picture.read(x, y).is_a?(Array) && picture.read(x, y)[1, 2] == [1, 0] }
  spots.map { |y, x| [picture.read(x, y)[0], x - 1, y] }
end
line = "Will it Wait"
look = { :color => Color.new(255, 255, 255, 255), :size => 18, :align => 0 }

# A label of the interface: its letters stand where the font at the canvas' size puts them from the
# text's start, built from copies as drawn whole.
built = canvas_of.call
label = Sprite.new
label.bitmap = built.bitmap
label_painted = [label.mf_native_visible]
written.clear
built.text(11, 5, 180, 24, line, look)
label_painted << label.mf_native_visible
whole_draws = written.grep(/#{line}/).size
engine::LabelCache.clear
engine::GlyphCache.on = false
whole = canvas_of.call
whole.text(11, 5, 180, 24, line, look)
engine::GlyphCache.on = true
whole.bitmap.font.size = 18
at = layer.real(11, whole.bitmap.mf_scale_value)
widths = whole.bitmap.mf_on_line(0, 0, 180, 24) { line.each_char.map { |letter| whole.bitmap.letter_width(letter) } }
places = line.each_char.each_with_index.map { |letter, index| [letter, at + widths.first(index).inject(0, :+)] }.reject { |letter, _x| letter == " " }
check("a text at the UI factor of 1280x960 built from copies of its letters [each letter and its column, as the font at the canvas' " \
      "size runs from the text's start; times it was drawn whole; the text drawn whole lands on the same pixels]",
      [starts.call(built.bitmap).map { |letter, x, _y| [letter, x] }, whole_draws, starts.call(whole.bitmap) == starts.call(built.bitmap)], [places, 0, true])

check("a sprite with a clear picture on which the framework draws a text by copies of its letters [painted before, after]", label_painted, [false, true])

# A text four pixels from the left at 800x600 with UI Size Small, where its start falls on half a pixel.
layer.instance_variable_set(:@share, 0.625)
at_half = [:draw, :draw_whole].map do |way|
  picture = canvas_of.call.bitmap
  picture.font.size = 18
  frame += 1
  engine::GlyphCache.send(way, picture, 4, 5, 180, 24, line)
  starts.call(picture)
end
layer.instance_variable_set(:@share, 1.8045112781954886)
check("a text that starts on half a pixel of the canvas [the first letter's column built from copies, the text drawn whole on the same pixels]",
      [at_half[0].map { |_letter, x, _y| x }.min, at_half[1] == at_half[0]], [3, true])

# Texts at the right of one box end at one column, whatever their widths round to.
ends = ["HP 31", "Will it", "Wait", "3", "tilt"].map do |value|
  aligned = canvas_of.call
  aligned.text(11, 5, 180, 24, value, look.merge(:align => :right))
  aligned.bitmap.font.size = 18
  starts.call(aligned.bitmap).map { |_letter, x, _y| x }.max + aligned.bitmap.mf_on_line(0, 0, 180, 24) { aligned.bitmap.letter_width(value[-1]) }
end
check("texts at the right of a box at the UI factor of 1280x960 [the column each ends at]", ends.uniq, [layer.real(191, 1.8045112781954886)])

# One text plain, with a part highlighted and in an animated color, in the middle and at the right of
# a box at two places, at the second of which the box's left and the text's start in it round up both
# while their sum rounds down, on pictures that know where they stand.
engine.const_set(:TextMatch, Module.new).define_singleton_method(:places) { |text, part| [[text.index(part), part.size]] }
moving = Object.new
moving.define_singleton_method(:colors) { |count| [Color.new(255, 0, 0, 255)] * count }
value = "Wait it"
beside = [:center, :right].product([11, 20]).map do |side, x|
  aligned = look.merge(:align => side)
  plain, marked, animated = 3.times.map { canvas_of.call }
  marked.define_singleton_method(:contrast?) { false }
  [plain, marked, animated].each { |canvas| canvas.bitmap.mf_away = [3, 7] }
  plain.text(x, 5, 160, 24, value, aligned)
  marked.text(x, 5, 160, 24, value, aligned.merge(:highlight => "it"))
  animated.send(:moving_text, x, 5, 160, 24, value, aligned, moving)
  letters = starts.call(plain.bitmap)
  plate = (0...marked.bitmap.mf_native_width).select { |column| (0...marked.bitmap.mf_native_height).any? { |row| marked.bitmap.read(column, row).is_a?(Color) } }.min
  [side, x, plate - letters[2][1], starts.call(marked.bitmap) == letters, starts.call(animated.bitmap) == letters]
end
check("a text in the middle and at the right of a box at two places [its place, how far its highlight starts beside the letter, whether the " \
      "highlighted and the animated text's letters stand where the plain one's do]",
      beside, [:center, :right].product([11, 20]).map { |side, x| [side, x, 0, true, true] })

# A text typed letter by letter, its last letters fading in, other texts drawn between; at 640x480 in
# a small font, whose thin letters run wider than they measure.
typed = lambda do |line, look|
  whole = canvas_of.call
  whole.text(11, 5, 180, 24, line, look)
  letters = starts.call(whole.bitmap)
  whole.bitmap.font.size = look[:size]
  widths = whole.bitmap.mf_on_line(0, 0, 180, 24) { line.each_char.map { |letter| whole.bitmap.letter_width(letter) } }
  at = layer.real(11, whole.bitmap.mf_scale_value)
  bounds = (1...line.size).map { |count| at + widths.first(count).inject(0, :+) + 1 }
  spots = []
  seen = (1..line.size).map do |count|
    frame += 1
    canvas = canvas_of.call
    canvas.text(11, 5, 180, 24, "HP #{count}", look)
    canvas = canvas_of.call
    copied.clear
    op = [:text, 0, 0, 180, 24, line[0, count], 0, nil, look[:size], 0, 0, Array.new(count, frame)]
    engine::GameDrawing.send(:fading_cut, canvas, op, 11, 5, 180, look.dup, [count - 4, 0].max)
    parts = copied.select { |onto, _x, _part| onto.equal?(canvas.bitmap) }
    spots << [parts.last[2].x, parts.last[2].y]
    [starts.call(canvas.bitmap) - letters, parts.each_cons(2).all? { |(_onto, x, part), (_next, after, _part)| x + part.width == after },
     parts.drop(1).map { |_onto, x, _part| x } - bounds]
  end
  [seen.map(&:first).flatten, seen.all? { |found| found[1] }, seen.map(&:last).flatten, spots.uniq.size > 1]
end
at_double = typed.call(line, look)
layer.instance_variable_set(:@share, 640 / 709.0)
at_least = typed.call("Will it ill till lilli still ill", look.merge(:size => 14))
layer.instance_variable_set(:@share, 1)
at_one = typed.call(line, look)
layer.instance_variable_set(:@share, 1.8045112781954886)
check("a text typed letter by letter keeps every letter where the whole text has it, at 1280x960, at 640x480 and at scale 1 [letters off their place " \
      "after any letter; its parts side by side; the parts that start anywhere but where a letter does; whether it changed its place on " \
      "the sheets]",
      [at_double, at_least, at_one], [[[], true, [], true]] * 3)

# A line a game window writes letter by letter with a colored word in it, its last word fading in,
# and a number the game puts at a place of its own behind it, at the UI factors of 1280x960 and 640x480.
two_colors = [1.8045112781954886, 640 / 709.0].map do |share|
  layer.instance_variable_set(:@share, share)
  frame += 1
  sheet = Bitmap.new(200, 40)
  sheet.instance_variable_set(:@mf_ops, [])
  sheet.font.size = 18
  x = 0
  [["Wait till ", 255], ["it will", 0], [" ill", 255]].each do |words, green|
    sheet.font.color = Color.new(255, green, 255, 255)
    words.each_char do |letter|
      wide = sheet.text_size(letter).width
      engine::GameDrawing.text(sheet, [x, 5, wide * 2, 24, letter])
      x += wide
    end
  end
  engine::GameDrawing.ops(Struct.new(:contents).new(sheet)).last[11] = [nil, nil, frame, frame]
  engine::GameDrawing.text(sheet, [x + 7, 5, 40, 24, "9"])
  window = Struct.new(:contents).new(sheet)
  colored = canvas_of.call
  engine::GameDrawing.draw(colored, window, 11, 0)
  sheet.instance_variable_get(:@mf_ops).pop
  sign = engine::GameDrawing.written_end(colored, window, 11)[0]
  plain = canvas_of.call
  plain.text(11, 5, 180, 24, "Wait till it will ill", look)
  letters = starts.call(plain.bitmap)
  shown = starts.call(colored.bitmap)
  number = shown.assoc("9")
  ends = plain.text_span(11, 180, "Wait till it will ill", look).inject(:+)
  [shown - [number], letters, number[1] - layer.real(11 + x + 7, plain.bitmap.mf_scale_value), sign - ends.ceil]
end
layer.instance_variable_set(:@share, 1.8045112781954886)
check("a line with a colored word in it at 1280x960 and at 640x480 has its letters where the line in one color has them, a number the game " \
      "puts behind it stays where it is, and the pause sign stands right behind the last letter [the letters, how far the number moved, the sign]",
      two_colors.map { |shown, letters, number, sign| [shown, number, sign] }, two_colors.map { |_shown, letters, _number, _sign| [letters, 0, 0] })

# The texts of a game window at a scale: each letter is measured the first time alone, never a text of
# letters known, and the lines of texts in Latin, in Japanese and in both start at one row.
contents = layer.in_space(true) { Bitmap.new(200, 40) }
contents.font.size = 18
["Herb", "Potion", "ポーション"].each { |text| contents.draw_text(0, 3, 180, 24, text) }
lines.clear
counts = ["Potion", "ポーション", "Potion ポーション"].map do |text|
  measured.clear
  2.times { contents.draw_text(0, 3, 180, 24, text) }
  measured.dup
end
check("a text drawn at a scale is fitted by the kept widths of its letters, a new one measured once, its line where every other line is [the texts measured, the rows]",
      [counts, lines.uniq.size], [[[], [], ["H "]], 1])

# What a game window's contents hold while the framework hides the window, against contents drawn on
# at once, at scale 1, at the UI factors of 1280x960 and 640x480 and at twice the game's size. The
# engine's pictures here note a text's font in its ink, mix no colors, and count what is drawn.
module HeldEngine
  # The drawing calls that reached the engine, by the picture.
  CALLS = Hash.new(0)

  # Draws a text as the engine does, its ink told by its font too.
  def mf_engine_draw_text(*args)
    CALLS[mf_native_object_id] += 1
    x, y, width, height, text, align = in_values(args)
    shown = font
    ink = [shown.name, shown.size, shown.bold, shown.italic, shown.shadow, shown.outline, shown.color.to_a, shown.out_color.to_a]
    left = align == 2 ? x + width - text_size(text).width : x
    text.each_char do |letter|
      wide = letter_width(letter)
      wide.times { |column| shown.size.times { |row| put(left + column, y + row, [letter, column, row, ink]) if left + column < x + width && row < height } }
      left += wide
    end
  end

  # Copies a part of a picture, its see-through pixels left out.
  def mf_engine_blt(x, y, source, part, opacity = 255)
    CALLS[mf_native_object_id] += 1
    part.height.times { |row| part.width.times { |column| ink(x + column, y + row, source.read(part.x + column, part.y + row), opacity) } }
  end

  # Copies a part of a picture into a box.
  def mf_engine_stretch_blt(box, source, part, opacity = 255)
    CALLS[mf_native_object_id] += 1
    box.height.times do |row|
      box.width.times { |column| ink(box.x + column, box.y + row, source.read(part.x + column * part.width / box.width, part.y + row * part.height / box.height), opacity) }
    end
  end

  # Fills a box.
  def mf_engine_fill_rect(*args)
    CALLS[mf_native_object_id] += 1
    x, y, width, height, value = in_values(args)
    height.times { |row| width.times { |column| put(x + column, y + row, value.to_a) } }
  end

  # Fills a box with a gradient; with the box as four numbers any direction given runs down, false too.
  def mf_engine_gradient_fill_rect(*args)
    CALLS[mf_native_object_id] += 1
    x, y, width, height, first, second, down = in_values(args)
    down = args.size > 6 unless args[0].is_a?(Rect)
    height.times { |row| width.times { |column| put(x + column, y + row, [first.to_a, second.to_a, down ? row : column]) } }
  end

  # Clears a box.
  def mf_native_clear_rect(*args)
    x, y, width, height = in_values(args)
    height.times { |row| width.times { |column| put(x + column, y + row, :clear) } }
  end

  # Makes a copy with pixels and a font of its own.
  def initialize_copy(source)
    super
    @pixels = @pixels.dup
    @font = font.dup
  end

  private

  # Tells the arguments of a call with its box as four values.
  def in_values(args)
    args[0].is_a?(Rect) ? args[0].to_a + args[1..-1] : args
  end

  # Sets a pixel a copied picture draws on.
  def ink(x, y, value, opacity)
    put(x, y, opacity == 255 ? value : [value, opacity]) unless value == :clear
  end
end
HeldEngine.instance_methods(false).concat(HeldEngine.private_instance_methods(false)).each { |name| Bitmap.send(:define_method, name, HeldEngine.instance_method(name)) }
hidden_windows = {}
engine.const_set(:Frame, Class.new) unless engine.const_defined?(:Frame)
hidden = engine.const_set(:GameWindows, Module.new).const_set(:Hidden, Module.new)
[:hidden?, :out_of_sight?].each { |name| hidden.define_singleton_method(name) { |window| hidden_windows.key?(window) } }
drawing = engine::GameDrawing
drawing::Recorder.guard_pixels
# A game window: its contents, how far it is open and whether it was freed.
held_class = Class.new do
  attr_accessor :contents, :openness

  def initialize
    @openness = 255
  end

  def disposed?
    false
  end
end
held_window = lambda do |width = 120, height = 60|
  window = held_class.new
  window.contents = layer.in_space(true) { Bitmap.new(width, height) }
  window.contents.font.color = Color.new(255, 255, 255, 255)
  window.contents.font.out_color = Color.new(0, 0, 0, 128)
  window
end
hidden_window = lambda do |*size|
  window = held_window.call(*size)
  hidden_windows[window] = true
  drawing.watch(window)
  drawing.follow_sight(window)
  window
end
# What a window of the game draws: texts in several fonts, a color and a box changed in place, a
# picture it frees right after, one copied scaled, bars, a part cleared through the letters of a text, as the Level
# Cap mod clears it, a part cleared whole, and more drawn over it.
draws = lambda do |contents|
  font = contents.font
  font.size = 18
  contents.draw_text(2, 1, 100, 24, "Will it")
  font.color.green = 0
  font.bold = true
  row = Rect.new(40, 1, 60, 24)
  contents.draw_text(row, "Level", 2)
  row.x = 0
  face = layer.in_space(true) { Bitmap.new(20, 20) }
  20.times { |row| face.fill_rect(0, row, 20, 1, Color.new(row, 0, 0, 255)) }
  contents.blt(70, 20, face, Rect.new(5, 5, 10, 10))
  contents.stretch_blt(Rect.new(84, 20, 30, 15), face, Rect.new(0, 0, 20, 20), 128)
  face.fill_rect(0, 0, 20, 20, Color.new(9, 9, 9, 255))
  face.dispose
  contents.gradient_fill_rect(0, 40, 50, 6, Color.new(1, 0, 0, 255), Color.new(2, 0, 0, 255))
  contents.fill_rect(Rect.new(0, 48, 50, 6), Color.new(3, 0, 0, 255))
  contents.clear_rect(3, 5, 12, 10)
  font.size = 12
  font.bold = false
  font.color = Color.new(0, 0, 255, 255)
  contents.draw_text(4, 6, 30, 14, "99")
  contents.clear_rect(0, 38, 60, 20)
  contents.draw_text(0, 40, 60, 14, "till")
  font.size = 20
end
pixels = lambda { |picture| (0...picture.mf_native_height).to_a.product((0...picture.mf_native_width).to_a).map { |y, x| picture.read(x, y) } }
fonts = lambda { |picture| drawing.send(:font_state, picture) }
across = layer.in_space(true) { Bitmap.new(8, 8) }
across.gradient_fill_rect(Rect.new(0, 0, 8, 8), Color.new(1, 0, 0, 255), Color.new(2, 0, 0, 255), false)
check("a gradient across a script fills a Rect with runs across at a scale [the scale above 1, how far along it is at the top right and the bottom left]",
      [across.mf_scale_value > 1, across.read(across.mf_native_width - 1, 0).last > 0, across.read(0, across.mf_native_height - 1).last], [true, true, 0])
shares = [1, 1.8045112781954886, 640 / 709.0, 2]
at_scales = shares.map do |share|
  layer.instance_variable_set(:@share, share)
  direct = held_window.call.contents
  draws.call(direct)
  window = hidden_window.call
  draws.call(window.contents)
  hidden_windows.delete(window)
  drawing.follow_sight(window)
  [pixels.call(window.contents) == pixels.call(direct), fonts.call(window.contents) == fonts.call(direct)]
end
check("a hidden window's contents drawn on in several fonts, with pictures, cleared in part and drawn on again, once the window shows again at " \
      "scale 1, at 1280x960, at 640x480 and at twice the size [the pixels as drawn at once, the font too]", at_scales, [[true, true]] * 4)

# At twice the size every drawing waits, so nothing reaches the picture until something reads it.
layer.instance_variable_set(:@share, 2)
plain_draws = lambda do |contents|
  contents.font.size = 18
  contents.draw_text(2, 1, 100, 24, "Will it")
  contents.fill_rect(0, 40, 50, 6, Color.new(1, 0, 0, 255))
end
direct = held_window.call.contents
plain_draws.call(direct)
expected = pixels.call(direct)
copy_of = lambda { |&copy| lambda { |window| held_window.call.contents.tap { |to| copy.call(to, window.contents) } } }
readers = {
  "shown again" => lambda { |window| hidden_windows.delete(window); drawing.follow_sight(window); window.contents },
  "copied from" => copy_of.call { |to, from| to.blt(0, 0, from, from.rect) },
  "copied scaled" => copy_of.call { |to, from| to.stretch_blt(to.rect, from, from.rect) },
  "cloned" => lambda { |window| window.contents.clone },
  "a pixel read" => lambda { |window| window.contents.get_pixel(0, 0); window.contents },
}
read = readers.map do |name, reader|
  window = hidden_window.call
  plain_draws.call(window.contents)
  waited = HeldEngine::CALLS[window.contents.mf_native_object_id]
  [name, waited, pixels.call(reader.call(window)) == expected]
end
check("a hidden window's contents draw nothing until they are read, and whoever reads them gets the drawing [the reader, the calls that " \
      "reached the engine before, whether it got the drawing]", read, readers.keys.map { |name| [name, 0, true] })

# A list hidden in a battle, such as its log, that clears each row and draws it letter by letter, a
# pixel into the texts of the row above, and then one row again; a letter whose box lies left of the
# contents reaches into them.
layer.instance_variable_set(:@share, 1.8045112781954886)
rows = lambda do |contents|
  contents.font.size = 18
  row = lambda do |at, text|
    contents.clear_rect(0, at * 20, 120, 20)
    text.each_char.each_with_index { |letter, place| contents.draw_text(4 + place * 10, at * 20, 20, 20, letter) }
  end
  row.call(0, "Luka")
  contents.draw_text(-3, 0, 3, 20, "W")
  ["hits", "Slime"].each_with_index { |text, at| row.call(at + 1, text) }
  row.call(1, "misses")
end
direct = held_window.call.contents
rows.call(direct)
window = hidden_window.call
rows.call(window.contents)
waited = HeldEngine::CALLS[window.contents.mf_native_object_id]
hidden_windows.delete(window)
drawing.follow_sight(window)
check("a hidden list that clears each row before it draws it draws nothing until it shows, then as drawn at once [the calls that reached the engine, whether it is the same]",
      [waited, pixels.call(window.contents) == pixels.call(direct)], [0, true])
layer.instance_variable_set(:@share, 2)

# The copies a hidden window's drawing keeps of the pictures it copies, whole and scaled, once it is cleared.
window = hidden_window.call
face = layer.in_space(true) { Bitmap.new(20, 20) }
window.contents.blt(0, 0, face, face.rect)
window.contents.stretch_blt(Rect.new(30, 0, 40, 40), face, face.rect)
copies = drawing.ops(window).map { |op| op.find { |value| value.is_a?(Bitmap) } }
window.contents.clear
check("a hidden window's drawing frees the copies it kept of a picture copied whole and one copied scaled once it is cleared [the copy is its own, freed; the picture's own freed]",
      [copies.map { |copy| [!copy.equal?(face), copy.disposed?] }, face.disposed?], [[[true, true]] * 2, false])

# A window redrawn five times while hidden, and one that draws without end.
window = hidden_window.call
5.times { window.contents.clear; plain_draws.call(window.contents) }
unread = [HeldEngine::CALLS[window.contents.mf_native_object_id], drawing.ops(window).size, window.contents.mf_clear?]
drawing.paint(window.contents)
painted = [HeldEngine::CALLS[window.contents.mf_native_object_id], pixels.call(window.contents) == expected, window.contents.mf_clear?]
endless = hidden_window.call
most = 0
(drawing::MOST_WAITING * 2 + 5).times do |turn|
  endless.contents.fill_rect(turn % 100, 0, 1, 1, Color.new(turn % 7, 0, 0, 255))
  most = [most, (endless.contents.instance_variable_get(:@mf_waiting) || [[]])[0].size].max
end
check("a window redrawn five times while hidden paints its last drawing alone, and one that draws without end keeps no more calls waiting than the most " \
      "[calls that reached the engine, drawings recorded and whether it is known clear while hidden, calls that painted it, its pixels and whether it is, the most that waited]",
      [unread, painted, most], [[0, 2, true], [2, true, false], drawing::MOST_WAITING])

# Two windows of a class that show without anyone having told: what waits is painted right before
# the picture shows, and the log names their class once, apart from one whose scene is still being
# made. A closed one of that scene and a hidden one go on waiting, and the id of a picture the game
# dropped, which another one has now, stops none of it.
told = []
Mod_Framework::Log.define_singleton_method(:write) { |*lines| told.concat(lines) }
shown = 2.times.map { hidden_window.call }
kept = hidden_window.call
early, closed = 2.times.map { held_window.call.tap { |each| drawing.watch(each); drawing.unmade(each) } }
closed.openness = 0
other = Bitmap.new(1, 1)
waiting = drawing.instance_variable_get(:@waiting)
rest = waiting.dup
waiting.replace(other.mf_native_object_id => true).merge!(rest)
(shown + [kept, early, closed]).each { |each| plain_draws.call(each.contents) }
shown.each { |each| hidden_windows.delete(each) }
drawing.paint_shown
check("windows that show with a drawing still waiting are painted right before the picture shows, named in the log once by their class, one whose scene is " \
      "still being made apart, while a hidden and a closed one go on waiting [the pixels as drawn at once, the calls that reached the hidden and the closed one, the lines in the log]",
      [(shown + [early]).map { |each| pixels.call(each.contents) == expected }, [kept, closed].map { |each| HeldEngine::CALLS[each.contents.mf_native_object_id] },
       [/only as it came on the screen/, /before its scene was made/].map { |line| told.grep(line).size }],
      [[true] * 3, [0, 0], [1, 1]])
Mod_Framework::Log.define_singleton_method(:write) { |*_lines| nil }

# Windows of the game that make their contents while they are made: a battle's log list, large as its
# base class makes it and made again for its few rows as it first draws; a bar whose class widens it
# before it draws on the contents of its base class; the skill screen's status window, which cannot tell
# the height of its contents once it is made; and a box that draws nothing.
Mod_Framework::Screen.const_set(:Layouts, Module.new) unless Mod_Framework::Screen.const_defined?(:Layouts)
%w[install made].each { |name| Mod_Framework::Screen::Layouts.define_singleton_method(name) { |*_args| nil } }
# The game's window, whose contents fill its inside, in the game's script of its name.
GAME_WINDOW = <<-RUBY
class Window_Base < Window
  attr_accessor :width, :height, :mf_native_contents

  def initialize(width, height)
    self.mf_native_contents = Bitmap.new(1, 1)
    super()
    @width = width
    @height = height
    create_contents
  end

  def mf_factor
    1
  end

  def disposed?
    false
  end

  def contents_width
    width - 24
  end

  def contents_height
    height - 24
  end

  def create_contents
    contents.dispose
    self.contents = Bitmap.new(contents_width, contents_height)
  end

  def dispose
    contents.dispose
  end
end
module ErrorLogWriter
  ERROR_SECTION_NUM = /^(?:Section)?{?(\\d+)}?:/
end
RUBY
$RGSS_SCRIPTS = [nil, [1, "Window_Base", "", GAME_WINDOW]]
eval(GAME_WINDOW, TOPLEVEL_BINDING, "{0001}", 1)
load_scripts "crash_guard"
Mod_Framework::Screen.instance_variable_set(:@ui_installed, false)
Mod_Framework::Screen.install_ui
log_list = Class.new(Window_Base) do
  def initialize
    super(640, 360)
    @rows = 2
    create_contents
    contents.fill_rect(0, 0, 9, 9, Color.new(1, 0, 0, 255))
  end

  def contents_height
    (@rows || 999) * 24
  end
end
bar = Class.new(Window_Base) do
  def initialize
    super(200, 48)
    self.width = 400
    contents.fill_rect(0, 0, 9, 9, Color.new(1, 0, 0, 255))
  end
end
status = Class.new(Window_Base) do
  def initialize
    super(300, 96)
    @hero = 0
  end

  def contents_height
    @hero ? @hero.states.size * 24 : 24
  end
end
made = [[log_list], [bar], [status], [Window_Base, 100, 72]].map do |klass, *size|
  Bitmap::MADE.clear
  window = klass.new(*size)
  before = Bitmap::MADE.map { |each| [each.width, each.height, each.disposed?] }
  [before, [window.contents.width, window.contents.height, window.contents.equal?(Bitmap::MADE.last)]]
end
Bitmap::MADE.clear
Window_Base.new(100, 72).dispose
freed = Bitmap::MADE.map { |each| [each.width, each.height, each.disposed?] }
box = Window_Base.new(100, 72)
box.width = 124
box.create_contents
check("a window makes only the contents something asks for, as large as they were asked for, one that draws nothing none, also as it is freed, and a window made makes new ones at " \
      "once [the pictures made with the log list, the bar, the status window and the box, whether freed, and their contents once asked for, which are the last picture made; those " \
      "of a box made and freed; the box's once it is wider]",
      [made, freed, box.contents.width],
      [[[616, 48], [176, 24]].map { |size| [[[1, 1, true], size + [false]], size + [true]] } + [[276, 24], [76, 48]].map { |size| [[[1, 1, false]], size + [true]] }, [[1, 1, true]], 100])

# The same log list in a battle, whose windows the framework follows as they are made.
Mod_Framework::Hooks.around(Window_Base, :contents=, "Test follow") { |window, _args, original| window.is_a?(log_list) ? drawing.replaced(window, original) : original.call }
Mod_Framework::Hooks.after(Window_Base, :initialize, "Test follow") { |*_args| drawing.followed(self) if is_a?(log_list) }
Bitmap::MADE.clear
followed = log_list.new
check("a window the framework follows from its making on makes no contents nobody draws on either, and those it draws on are recorded [the pictures made, the drawings recorded]",
      [Bitmap::MADE.map { |each| [each.width, each.height] }, drawing.ops(followed).map { |op| op[0] }], [[[1, 1], [616, 48]], [:fill]])

# A mod that sets the font of every window's contents as they are made, and one that also has a padding
# of its own, whose file so holds the code of the contents' size too.
font_mod = <<-MOD
  alias a_mod_create_contents create_contents
  def create_contents
    a_mod_create_contents
    contents.font.size = 11
  end
MOD
padding_mod = <<-MOD
  def contents_width
    width - 16
  end

  def contents_height
    height - 16
  end

  def create_contents
    contents.dispose
    self.contents = Bitmap.new(contents_width, contents_height)
    contents.font.size = 12
  end
MOD
sizes = [font_mod, padding_mod].map do |mod|
  Window_Base.class_eval(mod, "Patch/A_Mod.rb", 1)
  Mod_Framework::Hooks.instance_variable_get(:@bodies).delete([Window_Base, :create_contents, Mod_Framework::Screen::TAG])
  Mod_Framework::Screen.instance_variable_set(:@ui_installed, false)
  Mod_Framework::Screen.install_ui
  Window_Base.new(100, 72).contents.font.size
end
check("a mod's own way to make a window's contents runs for a window still being made too [their font size with a mod's code around the game's, and with a mod's contents and padding]", sizes, [11, 12])
