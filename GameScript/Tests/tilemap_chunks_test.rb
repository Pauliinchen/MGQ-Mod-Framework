#----------------------------------------------------------------
#  tilemap_chunks_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-25: Covered the chunks drawn whole by the DLL ahead of the view
#      Paulinchen  2026-12-24: Covered the chunks drawn in pieces ahead of the view and the views of the chunks freed
#      Paulinchen  2026-12-09: Loaded the frame times, which the hooks call
#      Paulinchen  2026-12-02: Created
#
#----------------------------------------------------------------

# Covers the framework's tilemap as the wheel zooms a map of 60x60 tiles at 1280x960: it draws the
# chunks the view needs at once, each planned by one call of C# and drawn by one more;
# a step out shows the chunks of 100% stretched until those of 50% cover the view; stepping back
# and out again draws no chunk anew; and a new tilemap of the same map, as after a menu, shows the
# chunks kept at once. Then it covers a walk on a PC that draws one chunk a frame: one the view needs
# early, a tile written after it was drawn and the chunks freed;
# and a run at the highest Dash Speed at 2880x2160, where the most chunks a frame come and go.

require_relative "bridge_support"
require_relative "game_support"

# Stands in for the engine's bitmap as far as the tilemap draws on it.
class Bitmap
  # @return [Array<Array<Integer>>] What was copied onto it and not cleared since: the left and the
  #   top of each copy and the left of its source.
  def copies
    @copies ||= []
  end

  # Fills a box.
  def mf_native_fill_rect(*_args)
  end

  # Clears a box, with the copies that start in it.
  def mf_native_clear_rect(x, y, width, height)
    copies.reject! { |left, top, _source| left.between?(x, x + width - 1) && top.between?(y, y + height - 1) }
  end

  # Tells the bitmap's sides.
  alias mf_native_width width
  alias mf_native_height height

  # Tells the bitmap's scale.
  #
  # @return [Integer] Always 1, as a tileset's sheet.
  def mf_scale_value
    1
  end

  # Clears the bitmap, which is known to be clear until its address is asked for.
  def clear
    @clear = true
  end

  # Tells whether the bitmap is known to be clear.
  #
  # @return [Boolean] Whether it is.
  def mf_clear?
    @clear ? true : false
  end

  # Notes that something draws on the bitmap.
  def mf_drawn
    @clear = false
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

load_scripts "logging", "hooks", "frame_times", "run", "bridge", "settings", "pictures", "screen", "screen_layer", "screen_tilemap", "map_zoom"
Mod_Framework::Log.define_singleton_method(:write) { |_line| nil }
screen = Mod_Framework::Screen
layer = screen::Layer
zoom = Mod_Framework::MapZoom

# The framework's own sprites in the canvas' pixels, as screen_classes.rbx makes them.
screen.const_set(:CanvasSprite, Class.new(Sprite) { attr_accessor :blend_type, :zoom_x, :zoom_y })

# C# plans each square as one tile of the B sheet, by the edges it is given, from the place on the
# sheet its first layer's tile id tells.
plans = []
fake = FakeBridge.new
fake.answer(screen::Tilemap::TOPIC) do |request|
  edges, side, squares = request[1], request[5], request[9]
  plans << request
  tiles = request[4].unpack("s*")
  copies = (squares || (0...side * side).to_a).flat_map { |square| [3, 5, tiles[(square + side) * 5], 0, 32, 32, square % side * edges[32], square / side * edges[32], edges[32], edges[32]] }
  [copies.pack("s*"), "".b, [], [], [0] * 9, [screen::Tilemap::GROUND]]
end

# C# carries a plan's copies out on the pictures whose addresses it is given.
fake.answer(screen::Tilemap::DRAW_TOPIC) do |request|
  request[0].unpack("s*").each_slice(10) do |copy|
    picture = ObjectSpace.each_object(Bitmap).find { |bitmap| bitmap.object_id * 2 == request[1][copy[0]] }
    picture.copies << [copy[6], copy[7], copy[2]]
  end
  true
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
sheets[8].clear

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
check("the empty picture of a sheet the tileset does not name stays known to be clear", sheets[8].mf_clear?, true)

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

# A walk on another map at 100%, where every look at the clock finds the frame's budget spent, so each
# frame draws one chunk.
seconds = 0.0
Time.define_singleton_method(:now) { at(seconds += 1) }
show.call(1, 1, 1)
map = Table.new(200, 60, 4)
200.times { |x| 60.times { |y| map[x, y, 0] = 1536 + (x * 7 + y) % 250 } }
walk = make_tilemap.call
walk.update
chunks = screen::Tilemap.chunks_for(walk)
kept = chunks.drawn(1).chunks

# Tells whether a chunk holds each of its squares' tiles once, as the map has them now.
right = lambda do |chunk|
  squares = (0...64).map { |square| [square % 8 * 64, square / 8 * 64, map[(chunk.column * 8 + square % 8) % 200, (chunk.row * 8 + square / 8) % 60, 0]] }
  chunk.pictures[screen::Tilemap::GROUND].copies.sort == squares.sort
end

before = plans.size
walk.update
check("a frame out of time draws one chunk ahead, whole, in one plan", [plans.size - before, kept.values.all? { |chunk| right.call(chunk) }], [1, true])

# A tile of a chunk ahead is written, then the view reaches it and one never drawn.
ahead = (kept.values - walk.instance_variable_get(:@shown_views).map(&:chunk)).first
place = [ahead.column * 8 % 200, ahead.row * 8 % 60, 0]
map[*place] = 1999
chunks.mf_table_written(map, place + [1999])
walk.ox = ahead.column * 256
walk.oy = ahead.row * 256
walk.update
views = walk.instance_variable_get(:@shown_views).map(&:chunk)
check("the view that reaches them shows a chunk with the tile written meanwhile and draws the missing ones at once",
      [views.include?(ahead), views.all? { |chunk| chunk.drawn && right.call(chunk) }], [true, true])

# The walk goes on across the map, further than the cache keeps chunks.
150.times { walk.ox += 32; walk.update }
views = walk.instance_variable_get(:@views).keys
check("the chunks over the cache's size are freed on the way, with the sprites that showed them",
      [chunks.instance_variable_get(:@dropped) > 0, (views - kept.values).size], [true, 0])

# A run down at the highest Dash Speed at 2880x2160, by a clock that stands still, so each frame draws
# every chunk missing ahead.
walk.dispose
chunks.dispose
Time.define_singleton_method(:now) { at(0) }
layer.instance_variable_set(:@factor, 4.5)
layer.instance_variable_set(:@canvas, [2880, 2160])
run = make_tilemap.call
limit = screen::Tilemap::CACHE_SCREENS * 2880 * 2160
over = (1..400).map do
  run.oy += 16
  run.update
  screen::Tilemap.chunks_for(run).drawn(1).chunks.values.map(&:pixels).inject(:+) - limit
end
20.times { run.update }
check("a run at the highest Dash Speed frees chunks as fast as it draws them, and the drawing ahead ends after it",
      [over.max.between?(0, limit / 20), run.instance_variable_get(:@settled)], [true, true])
