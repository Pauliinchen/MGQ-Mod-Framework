#----------------------------------------------------------------
#  tilemap_chunks_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-09: Loaded the frame times, which the hooks call
#      Paulinchen  2026-12-02: Created
#
#----------------------------------------------------------------

# Covers the framework's tilemap as the wheel zooms a map of 60x60 tiles at 1280x960: it draws the
# chunks the view needs at once, each planned by one call of C#;
# a step out shows the chunks of 100% stretched until those of 50% cover the view; stepping back
# and out again draws no chunk anew; and a new tilemap of the same map, as after a menu, shows the
# chunks kept at once.

require_relative "bridge_support"
require_relative "game_support"

# Stands in for the engine's bitmap as far as the tilemap draws on it.
class Bitmap
  # @return [Integer] How many pieces were copied onto it.
  attr_reader :pieces

  %w[mf_native_clear_rect mf_native_fill_rect].each { |name| define_method(name) { |*_args| nil } }

  # Copies a piece.
  def mf_native_blt(*_args)
    @pieces = (@pieces || 0) + 1
  end

  # Copies a piece stretched.
  def mf_native_stretch_blt(*_args)
    @pieces = (@pieces || 0) + 1
  end

  # Tells the bitmap's scale.
  #
  # @return [Integer] Always 1, as a tileset's sheet.
  def mf_scale_value
    1
  end

  # Frees the bitmap.
  def dispose
    @disposed = true
  end

  # Tells whether the bitmap was freed.
  #
  # @return [Boolean] Whether it was.
  def disposed?
    @disposed ? true : false
  end
end

# Stands in for the game's table of three dimensions.
class Table
  attr_reader :xsize, :ysize, :zsize

  # Makes a table of zeros.
  #
  # @param xsize [Integer] Its width.
  # @param ysize [Integer] Its height.
  # @param zsize [Integer] Its layers.
  def initialize(xsize, ysize = 1, zsize = 1)
    @xsize, @ysize, @zsize = xsize, ysize, zsize
    @data = Array.new(xsize * ysize * zsize, 0)
  end

  # Reads a value.
  #
  # @param x [Integer] Its column.
  # @param y [Integer] Its row.
  # @param z [Integer] Its layer.
  # @return [Integer] The value.
  def [](x, y = 0, z = 0)
    @data[x + y * @xsize + z * @xsize * @ysize]
  end

  # Writes a value.
  #
  # @param args [Array] The place and the value.
  def []=(*args)
    value = args.pop
    x, y, z = args
    @data[x + (y || 0) * @xsize + (z || 0) * @xsize * @ysize] = value
  end
end

load_scripts "logging", "hooks", "frame_times", "run", "bridge", "settings", "screen", "screen_layer", "screen_tilemap", "map_zoom"
Mod_Framework::Log.define_singleton_method(:write) { |_line| nil }
screen = Mod_Framework::Screen
layer = screen::Layer
zoom = Mod_Framework::MapZoom

# The framework's own sprites in the canvas' pixels, as screen_classes.rbx makes them.
screen.const_set(:CanvasSprite, Class.new(Sprite) { attr_accessor :blend_type, :zoom_x, :zoom_y })

# C# plans each square as one tile of the B sheet, by the edges it is given.
plans = []
fake = FakeBridge.new
fake.answer(screen::Tilemap::TOPIC) do |request|
  edges, side, squares = request[1], request[5], request[9]
  plans << request
  copies = (squares || (0...side * side).to_a).flat_map { |square| [3, 5, 0, 0, 32, 32, square % side * edges[32], square / side * edges[32], edges[32], edges[32]] }
  [copies.pack("s*"), "".b, [], [], [0] * 9]
end
Mod_Framework.available = true
Mod_Framework.bridge.open(fake)

# The canvas is 1280x960; the map's world viewport covers the world's whole screen.
layer.instance_variable_set(:@factor, 2)
layer.instance_variable_set(:@on, true)
layer.instance_variable_set(:@canvas, [1280, 960])
world = Viewport.new
world.define_singleton_method(:mf_world?) { true }
world.define_singleton_method(:mf_world_full?) { true }
map = Table.new(60, 60, 4)
60.times { |x| 60.times { |y| map[x, y, 0] = 1536 + (x + y) % 8 } }
flags = Table.new(8192)
sheets = Array.new(9) { Bitmap.new(512, 512) }

# Makes the map's tilemap, as its spriteset does, with the view at the map's top left.
make_tilemap = lambda do
  tilemap = screen::Tilemap.new(world)
  tilemap.map_data = map
  tilemap.flags = flags
  9.times { |index| tilemap.bitmaps[index] = sheets[index] }
  tilemap
end

# Shows a zoom: the world's zoom now, the zoom drawn at and the one a step goes to.
show = lambda do |now, drawn, to|
  layer.instance_variable_set(:@zoom, now)
  zoom.instance_variable_set(:@drawn, drawn)
  zoom.instance_variable_set(:@to, to)
end

# Tells the chunks a tilemap shows: their sprites' zoom and the zoom they were drawn at.
shown = lambda do |tilemap|
  views = tilemap.instance_variable_get(:@shown_views)
  [views.map { |view| view.instance_variable_get(:@stretch) }.uniq, tilemap.instance_variable_get(:@shown).zoom]
end

show.call(1, 1, 1)
tilemap = make_tilemap.call
tilemap.update
first = shown.call(tilemap)
30.times { tilemap.update }
check("the first frame shows the chunks the view needs, each of 8x8 tiles of 64 pixels planned in one call",
      [first, tilemap.instance_variable_get(:@shown_views).size, plans.map { |plan| [plan[5], plan[1][32]] }.uniq], [[[1], 1], 12, [[8, 64]]])

# A step out to 50%: the chunks of 100% show stretched while those of 50% are drawn.
before = plans.size
show.call(0.9, 0.5, 0.5)
tilemap.update
stretched = shown.call(tilemap)
show.call(0.5, 0.5, 0.5)
30.times { tilemap.update }
check("a step out shows the chunks of 100% stretched, then those of 50%, drawn a few a frame",
      [stretched, shown.call(tilemap), plans.size > before], [[[0.9], 1], [[1], 0.5], true])

# Back to 100% and out again: every chunk is kept.
before = plans.size
show.call(0.5, 0.5, 1)
5.times { tilemap.update }
show.call(1, 1, 1)
tilemap.update
back = shown.call(tilemap)
show.call(0.5, 0.5, 0.5)
tilemap.update
check("stepping back to 100% and out again shows the kept chunks at once and draws none anew",
      [back, shown.call(tilemap), plans.size - before], [[[1], 1], [[1], 0.5], 0])

# The menu frees the map's spriteset; the next one's tilemap shows the kept chunks.
tilemap.dispose
before = plans.size
again = make_tilemap.call
again.update
check("a new tilemap of the same map, as after a menu, shows the kept chunks at once",
      [shown.call(again), plans.size - before], [[[1], 0.5], 0])
