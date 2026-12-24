#----------------------------------------------------------------
#  screen_tilemap.rbx
#
#  Changelog:
#      Paulinchen  2026-12-24: Drew the chunks ahead of the view in small pieces over several frames
#                            - Spent as much of a frame on the chunks ahead as has them whole when the view needs them
#                            - Freed the chunks over the cache's size a few a frame, and the sprites that showed them
#      Paulinchen  2026-12-02: Drew the map's tiles in chunks kept by zoom, planned in C#, the missing ones a few a frame
#                            - Kept the map spritesets as they make their tilemap instead of walking the heap
#      Paulinchen  2026-11-18: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module Screen
    # The map's tiles drawn at the factor, in place of the engine's Tilemap, which takes 32-pixel tiles
    # and covers 640x480 alone: the same methods, tiles, shapes, animation and depths.
    #
    # The tiles are drawn in chunks, squares of tiles each with pictures of its own: the water's three
    # frames, which take turns showing, the ground, the tiles above the characters and the flash. C#
    # plans each chunk's copies (TileChunks), one call a chunk, and the chunk carries them out with the
    # engine's blt, a piece of them at a time ahead of the view. The chunks of a map stay kept by the
    # zoom they are drawn at, across the tilemaps of its spritesets, up to CACHE_SCREENS canvases of
    # pixels, so stepping back to a zoom or coming back from a menu shows them at once.
    #
    # A tilemap of the world's space draws at the factor times the zoom it is drawn at, see
    # MapZoom.drawn. While chunks the view needs are missing it shows the chunks of the zoom it showed
    # before, stretched to the zoom now, as long as they cover the view, and draws the missing ones in
    # pieces, a few a frame; ahead of the view, and of the view of the next step out, it draws them the
    # same way. A chunk partly drawn shows nowhere; the view completes at once the ones it needs.
    # Zoomed, a map that does not loop shows nothing beyond its edges.
    class Tilemap
      # The pixels of a tile's side in the game's: the map's grid, which C# lays the tile shapes out
      # for.
      TILE = 32

      # The tiles drawn beyond each edge of the view, for the screen's shake.
      MARGIN = 1

      # The least tiles kept drawn beyond the view each way, so a scroll finds them drawn where the view
      # of the next step out reaches no further.
      AHEAD = 3

      # The layers of map_data sent to C#: three of tiles and the one of the shadows and the regions.
      MAP_LAYERS = 4

      # The depths of the ground, below the characters, and of the tiles above them.
      GROUND_Z, ABOVE_Z = 0, 200

      # The updates each animation frame lasts.
      ANIMATION_UPDATES = 30

      # The frames of the water and of the waterfalls in their order.
      WATER_FRAMES, FALL_FRAMES = [0, 1, 2, 1], [0, 1, 2]

      # The flash's brightness in its order, drawn added at half, and the updates each step lasts.
      FLASH_STEPS, FLASH_UPDATES = [120, 150, 180, 210, 240, 210, 180, 150], 4

      # The topic that plans a chunk, TileChunks.Topic in C#.
      TOPIC = "screen.tile_chunk"

      # A chunk's pictures as TileChunks numbers them: the water's three frames, the ground and the
      # tiles above; the flash's after them.
      WATER, GROUND, ABOVE, FLASH = [0, 1, 2], 3, 4, 5

      # The pictures of a chunk.
      PICTURES = 6

      # The engine's tileset sheets; the shadow is the source after them, as TileChunks numbers it.
      SHEETS = 9

      # A shadow's color: black at half opacity, red, green, blue and alpha.
      SHADOW_COLOR = [0, 0, 0, 128]

      # The most pixels a chunk's side takes, and the least and the most tiles it holds.
      CHUNK_PIXELS, LEAST_CHUNK_TILES, MOST_CHUNK_TILES = 512, 4, 8

      # What a chunk's row is multiplied by in its key, more than any chunk column.
      KEY_SPAN = 65536

      # The least and the most seconds a frame spends drawing chunks ahead of the view, looked at after
      # each piece, see Tilemap#budget.
      BUDGET, MOST_BUDGET = 0.005, 0.020

      # More frames than any, until a view reaches what it does not move to.
      NEVER = 1 << 29

      # The work of a piece of a chunk drawn ahead, counted in copies, and what planning a chunk and
      # making a picture count for.
      #
      # @remarks On the world map at 1280x960 a copy takes about 13 microseconds at full speed and a
      #   picture a quarter of a millisecond, so a piece takes about 1.2 milliseconds.
      PIECE_WORK, PLAN_WORK, PICTURE_WORK = 90, 40, 20

      # More work than any chunk takes, which draws it whole.
      WHOLE = 1 << 29

      # The whole numbers of a copy, TileChunks.CopySize in C#.
      COPY_SIZE = 10

      # The pixels the kept chunks may hold, in canvases.
      CACHE_SCREENS = 12

      # The most chunks a frame frees, as many as it draws at the fastest pace.
      FREED = 4

      # Who registers the hook that keeps the map's spritesets with Hooks.
      TAG = "Mod Framework tilemap"

      # The engine's Tilemap#bitmaps: the tileset sheets by place.
      class Sheets
        # Takes the tilemap the sheets belong to.
        #
        # @param owner [Tilemap] The tilemap.
        def initialize(owner)
          @owner = owner
          @sheets = Array.new(SHEETS)
        end

        # Tells a sheet.
        #
        # @param index [Integer] Its place, 0 to 8.
        # @return [Bitmap, nil] The sheet.
        def [](index)
          @sheets[index]
        end

        # Sets a sheet.
        #
        # @param index [Integer] Its place, 0 to 8.
        # @param bitmap [Bitmap, nil] The sheet.
        def []=(index, bitmap)
          return if @sheets[index].equal?(bitmap)

          @sheets[index] = bitmap
          @owner.redraw
        end
      end

      # A chunk of the map's tiles drawn at a zoom: its pictures, made at first need, the squares that
      # draw anew at each frame of the animation, those written since it was planned and, while it is
      # partly drawn, the rest of its plan.
      class Chunk
        # @return [Integer] Its column and row among the chunks, which the view's columns run on across a
        #   looping map's seam.
        attr_reader :column, :row

        # @return [Array<Bitmap, nil>] The pictures by number, see PICTURES.
        attr_reader :pictures

        # @return [Integer] How often a picture was made, so a view of the chunk knows to show it.
        attr_reader :version

        # @return [Array<Integer>] The squares that move, row by row in the chunk.
        attr_accessor :moving

        # @return [Array<Integer>, nil] The squares written since they were planned.
        attr_accessor :dirty

        # @return [Boolean] Whether it was drawn whole.
        attr_accessor :drawn

        # @return [Array<Integer>, nil] The copies planned, COPY_SIZE whole numbers each, until all are
        #   carried out, see Chunks#copy.
        attr_accessor :copies

        # @return [Integer] Where in the copies the next one to carry out starts.
        attr_accessor :next_copy

        # @return [Array<Integer>] The flashes planned with the copies, see Chunks#flash.
        attr_accessor :flashes

        # @return [Integer] The animation frames its moving squares are planned at, see
        #   Tilemap.frames_key.
        attr_accessor :frames

        # @return [Integer] The cache's count when the chunk was last needed.
        attr_accessor :used

        # @return [Float] The seconds its drawing took so far.
        attr_accessor :seconds

        # Makes an empty chunk.
        #
        # @param column [Integer] Its column among the chunks.
        # @param row [Integer] Its row.
        # @param side [Integer] Its side in the canvas' pixels.
        def initialize(column, row, side)
          @column = column
          @row = row
          @side = side
          @pictures = Array.new(PICTURES)
          @version = 0
          @moving = []
          @drawn = false
          @frames = 0
          @used = 0
          @seconds = 0.0
        end

        # Tells a picture, made at first need.
        #
        # @param index [Integer] Its number.
        # @return [Bitmap] The picture.
        def picture!(index)
          found = @pictures[index]
          return found if found

          @version += 1
          @pictures[index] = Layer.plain { ::Bitmap.new(@side, @side) }
        end

        # Tells the pixels its pictures hold.
        #
        # @return [Integer] The pixels.
        def pixels
          @pictures.count { |picture| picture } * @side * @side
        end

        # Tells whether a picture was freed without the chunk, as the engine frees them at F12.
        #
        # @return [Boolean] Whether one was.
        def freed?
          @pictures.any? { |picture| picture && picture.disposed? }
        end

        # Frees the pictures.
        def dispose
          @pictures.each { |picture| picture.dispose if picture && !picture.disposed? }
          @pictures.fill(nil)
          @copies = nil
          @seconds = 0.0
          @drawn = false
          @version += 1
        end

        # Tells how much of the chunk is left to draw.
        #
        # @return [Float] The share, 1 before its plan.
        def left
          @copies && !@copies.empty? ? 1 - @next_copy / @copies.size.to_f : 1.0
        end

        # Tells whether it was freed.
        #
        # @return [Boolean] Whether it was.
        def disposed?
          @drawn == false && @pictures.none?
        end
      end

      # The chunks of one zoom: its factor, the tile's side and each of a tile's pixels on the canvas,
      # the chunk's side in tiles and the chunks by key.
      class Drawn
        # @return [Numeric] The zoom.
        attr_reader :zoom

        # @return [Numeric] The factor the chunks are drawn at.
        attr_reader :factor

        # @return [Integer] A tile's side on the canvas.
        attr_reader :tile

        # @return [Array<Integer>] The canvas' pixel of each of a tile's pixels, 0 to TILE.
        attr_reader :edges

        # @return [Integer] A chunk's side in tiles.
        attr_reader :side

        # @return [Hash{Integer => Chunk}] The chunks by key, see Tilemap.key.
        attr_reader :chunks

        # @return [Float] The seconds a chunk takes to draw, see took.
        attr_reader :seconds

        # @return [Boolean] Whether the world beyond a map that does not loop stays empty, as it does
        #   zoomed, since the engine's tilemap repeats the map there.
        attr_reader :blank_outside

        # Lays a zoom's chunks out.
        #
        # @param zoom [Numeric] The zoom.
        # @param base [Numeric] The layer's factor.
        def initialize(zoom, base)
          @zoom = zoom
          @factor = zoom == 1 ? base : base * zoom
          @tile = Layer.real(TILE, @factor)
          @edges = (0..TILE).map { |pixel| Layer.real(pixel, @factor) }
          @side = [[CHUNK_PIXELS / @tile, MOST_CHUNK_TILES].min, LEAST_CHUNK_TILES].max
          @chunks = {}
          @seconds = BUDGET
          @blank_outside = zoom != 1
        end

        # Notes the seconds a chunk took to draw: a slower one counts at once, a faster one by a quarter.
        #
        # @remarks The chunks slow to draw, as those of a coast, lie together, so the next ones are slow too.
        # @param seconds [Float] The seconds.
        def took(seconds)
          @seconds = [seconds, @seconds + (seconds - @seconds) / 4].max
        end

        # Tells the seconds the rest of a chunk takes to draw, by what the last ones took.
        #
        # @param key [Integer] The chunk's key.
        # @return [Float] The seconds.
        def seconds_left(key)
          chunk = @chunks[key]
          chunk ? @seconds * chunk.left : @seconds
        end

        # Tells the shadow, a tile black at half opacity, made at first need; C# copies a quarter of it.
        #
        # @return [Bitmap] The shadow.
        def shadow
          return @shadow if @shadow && !@shadow.disposed?

          @shadow = Layer.plain { ::Bitmap.new(@tile, @tile) }
          @shadow.mf_native_fill_rect(0, 0, @tile, @tile, ::Color.new(*SHADOW_COLOR))
          @shadow
        end

        # Frees the chunks and the shadow.
        def dispose
          @chunks.each_value(&:dispose)
          @chunks.clear
          @shadow.dispose if @shadow && !@shadow.disposed?
        end
      end

      # The chunks of one map's tiles at every zoom drawn, for its map data, flags, flashes, sheets and
      # factor, kept across the tilemaps of its spritesets; it watches the tables, so a write in place
      # draws the squares written anew wherever they show.
      class Chunks
        # @return [Table] The map's tiles.
        attr_reader :map_data

        # @return [Integer] Grows whenever chunks were written, dropped or freed, so the tilemaps
        #   showing them look again.
        attr_reader :version

        # @return [Integer] Grows with every frame that needed chunks, see Chunk#used.
        attr_reader :count

        # Takes what the chunks draw from and watches its tables.
        #
        # @param tilemap [Tilemap] The tilemap that asks first.
        def initialize(tilemap)
          @map_data = tilemap.map_data
          @flags = tilemap.flags
          @flash_data = tilemap.flash_data
          @sheets = (0...SHEETS).map { |index| tilemap.bitmaps[index] }
          @factor = Layer.factor
          @loops = tilemap.loops
          @map_id = tilemap.map_id
          @zooms = {}
          @version = 0
          @count = 0
          @values = []
          @present = Array.new(SHEETS)
          @sources = Array.new(SHEETS + 1)
          @source = ::Rect.new(0, 0, 0, 0)
          @target = ::Rect.new(0, 0, 0, 0)
          @drawn_chunks = @drawn_squares = @parts = @dropped = 0
          @missing = Hash.new(0)
          @blank = {}
          [@map_data, @flags, @flash_data].each { |table| Tilemap.watchers[table] = self if table }
        end

        # Tells whether the chunks draw what a tilemap draws.
        #
        # @param tilemap [Tilemap] The tilemap.
        # @return [Boolean] Whether they do.
        def matches?(tilemap)
          return false unless tilemap.map_data.equal?(@map_data) && tilemap.flags.equal?(@flags) &&
                              tilemap.flash_data.equal?(@flash_data) && Layer.factor == @factor && tilemap.loops == @loops

          index = 0
          while index < SHEETS
            return false unless tilemap.bitmaps[index].equal?(@sheets[index])

            index += 1
          end
          true
        end

        # Tells the chunks of a zoom.
        #
        # @param zoom [Numeric] The zoom.
        # @return [Drawn] Its chunks.
        def drawn(zoom)
          found = @zooms[zoom]
          return found if found

          made = @zooms[zoom] = Drawn.new(zoom, @factor)
          Screen.log("drew the tiles of map #{@map_id.inspect} at zoom #{zoom}: factor #{made.factor.round(4)}, " \
                     "chunks of #{made.side}x#{made.side} tiles of #{made.tile} pixels")
          made
        end

        # Tells a chunk that was drawn whole and still holds its pictures.
        #
        # @param drawn [Drawn] The zoom's chunks.
        # @param key [Integer] The chunk's key.
        # @return [Chunk, nil] The chunk.
        def ready(drawn, key)
          chunk = drawn.chunks[key]
          return nil unless chunk && chunk.drawn
          return chunk unless chunk.freed?

          drawn.chunks.delete(key)
          chunk.dispose
          @version += 1
          nil
        end

        # Counts a frame that needs chunks, see Chunk#used.
        def tick
          @count += 1
        end

        # Draws a chunk, or goes on with one partly drawn, by a piece of work or to its end.
        #
        # @remarks A chunk is planned once, as its first piece starts; what is written and the frames that
        #   move on until it is whole are drawn as the view shows it, see refresh.
        # @param drawn [Drawn] The zoom's chunks.
        # @param column [Integer] The chunk's column.
        # @param row [Integer] Its row.
        # @param frames [Array<Integer>] The water's frame and the waterfalls'.
        # @param work [Integer] The work to do at the most, see PIECE_WORK.
        # @return [Boolean] Whether the chunk is whole.
        def draw(drawn, column, row, frames, work = WHOLE)
          started = Time.now
          key = Tilemap.key(column, row)
          chunk = drawn.chunks[key] ||= Chunk.new(column, row, drawn.side * drawn.tile)
          chunk.dispose if chunk.freed?
          chunk.used = @count
          unless chunk.copies
            plan(drawn, chunk, frames, nil)
            chunk.dirty = nil
            chunk.frames = Tilemap.frames_key(frames)
            work -= PLAN_WORK
          end
          whole = copy(drawn, chunk, work)
          chunk.seconds += Time.now - started
          return false unless whole

          chunk.drawn = true
          drawn.took(chunk.seconds)
          @drawn_chunks += 1
          @version += 1
          true
        end

        # Draws a chunk's squares written since, and its moving ones at the frames now where they
        # show others.
        #
        # @param drawn [Drawn] The zoom's chunks.
        # @param chunk [Chunk] The chunk.
        # @param frames [Array<Integer>] The water's frame and the waterfalls'.
        # @return [Boolean] Whether it drew.
        def refresh(drawn, chunk, frames)
          key = Tilemap.frames_key(frames)
          stale = !chunk.moving.empty? && chunk.frames != key
          return false unless chunk.dirty || stale

          squares = chunk.dirty || []
          squares |= chunk.moving if stale
          chunk.dirty = nil
          chunk.frames = key if stale
          unless squares.empty?
            plan(drawn, chunk, frames, squares)
            copy(drawn, chunk)
          end
          @parts += 1
          @version += 1
          true
        end

        # Notes a value written into a table the chunks draw from: the squares written, and the ones
        # below them, which a counter reaches into, are drawn anew where they show; new flags draw
        # every chunk anew.
        #
        # @param table [Table] The table.
        # @param args [Array] The place and the value, as Table#[]= took them.
        def mf_table_written(table, args)
          @version += 1
          if table.equal?(@flags)
            @flag_bytes = nil
            @zooms.each_value(&:dispose)
            return
          end

          x = args[0]
          y = args.size > 2 ? args[1] : 0
          below = table.equal?(@map_data)
          @zooms.each_value { |drawn| drawn.chunks.each_value { |chunk| mark(drawn, chunk, x, y, below) } }
        end

        # Frees the chunks no tilemap needs now while they hold more than the cache's pixels, those needed
        # longest ago first, FREED a call at the most, since freeing their pictures takes time too.
        #
        # @return [Boolean] Whether it freed one, so more may be left to free.
        def trim
          pixels = 0
          spare = []
          @zooms.each_value do |drawn|
            drawn.chunks.each_value do |chunk|
              pixels += chunk.pixels
              spare << [chunk.used, drawn, chunk] if chunk.used < @count
            end
          end
          most = CACHE_SCREENS * Layer.canvas[0] * Layer.canvas[1]
          return false if pixels <= most || spare.empty?

          spare.sort_by { |entry| entry[0] }.first(FREED).each do |_used, drawn, chunk|
            break if pixels <= most

            pixels -= chunk.pixels
            drawn.chunks.delete(Tilemap.key(chunk.column, chunk.row))
            chunk.dispose
            @dropped += 1
          end
          @version += 1
          true
        end

        # Frees every chunk, stops watching the tables and logs what was drawn, summed.
        def dispose
          report
          @zooms.each_value(&:dispose)
          @zooms.clear
          watchers = Tilemap.watchers
          [@map_data, @flags, @flash_data].each { |table| watchers.delete(table) if table && watchers[table].equal?(self) }
        end

        private

        # Marks the squares of a chunk a write in place reaches.
        #
        # @param drawn [Drawn] The zoom's chunks.
        # @param chunk [Chunk] The chunk.
        # @param x [Integer] The map's column written.
        # @param y [Integer] Its row.
        # @param below [Boolean] Whether the square below is drawn anew too.
        def mark(drawn, chunk, x, y, below)
          width = @map_data.xsize
          height = @map_data.ysize
          side = drawn.side
          side.times do |row|
            map_row = (chunk.row * side + row) % height
            next unless map_row == y || (below && (map_row - 1) % height == y)

            side.times do |column|
              next unless (chunk.column * side + column) % width == x

              square = row * side + column
              (chunk.dirty ||= []) << square unless chunk.dirty && chunk.dirty.include?(square)
            end
          end
        end

        # Tells whether a chunk lies wholly beyond the edge of a map that does not loop, where it stays
        # empty.
        #
        # @param drawn [Drawn] The zoom's chunks.
        # @param chunk [Chunk] The chunk.
        # @return [Boolean] Whether it does.
        def outside?(drawn, chunk)
          return false unless drawn.blank_outside

          side = drawn.side
          (!@loops[0] && (chunk.column * side + side <= 0 || chunk.column * side >= @map_data.xsize)) ||
            (!@loops[1] && (chunk.row * side + side <= 0 || chunk.row * side >= @map_data.ysize))
        end

        # Has C# plan a chunk's squares, for copy to carry out, and clears the ones drawn anew.
        #
        # @param drawn [Drawn] The zoom's chunks.
        # @param chunk [Chunk] The chunk.
        # @param frames [Array<Integer>] The water's frame and the waterfalls'.
        # @param squares [Array<Integer>, nil] The squares to draw, nil for all.
        def plan(drawn, chunk, frames, squares)
          chunk.copies = []
          chunk.next_copy = 0
          chunk.flashes = []
          return if outside?(drawn, chunk)

          SHEETS.times do |index|
            sheet = @sheets[index]
            @present[index] = sheet && !sheet.disposed? ? true : false
          end
          request = [TILE, drawn.edges, flag_bytes, @present, tiles_of(drawn, chunk), drawn.side, drawn.side, frames[0], frames[1], squares]
          reply = Mod_Framework.available? ? Mod_Framework.bridge.call(TOPIC, request) : nil
          unless reply
            Screen.log("could not draw the tiles of map #{@map_id.inspect}: #{TOPIC} did not answer") unless @failed
            @failed = true
            return
          end

          clear(drawn, chunk, squares) if squares
          chunk.copies = reply[0].unpack("s*")
          chunk.flashes = reply[1].unpack("s*")
          chunk.moving = squares ? (chunk.moving - squares) | reply[2] : reply[2]
          reply[3].each { |id| @blank[id] = true }
          reply[4].each_with_index { |tiles, sheet| @missing[sheet] += tiles if tiles > 0 }
          @drawn_squares += squares ? squares.size : drawn.side * drawn.side
        end

        # Clears squares on every picture of a chunk.
        #
        # @param drawn [Drawn] The zoom's chunks.
        # @param chunk [Chunk] The chunk.
        # @param squares [Array<Integer>] The squares.
        def clear(drawn, chunk, squares)
          tile = drawn.tile
          chunk.pictures.each do |picture|
            next unless picture

            squares.each { |square| picture.mf_native_clear_rect(square % drawn.side * tile, square / drawn.side * tile, tile, tile) }
          end
        end

        # Carries out the copies a chunk's plan has left, up to a piece of work, and fills its flashes
        # after the last: each copy is the picture, the source, the source's box and the chunk's box. A
        # sheet freed since the plan leaves its tiles out.
        #
        # @param drawn [Drawn] The zoom's chunks.
        # @param chunk [Chunk] The chunk.
        # @param work [Integer] The work to do at the most, see PIECE_WORK.
        # @return [Boolean] Whether none are left.
        def copy(drawn, chunk, work = WHOLE)
          sources = @sources
          @sheets.each_with_index { |sheet, index| sources[index] = sheet && !sheet.disposed? ? sheet : nil }
          sources[SHEETS] = drawn.shadow
          source = @source
          target = @target
          copies = chunk.copies
          index = chunk.next_copy
          size = copies.size
          while index < size && work > 0
            sheet = sources[copies[index + 1]]
            unless sheet
              index += COPY_SIZE
              next
            end

            work -= PICTURE_WORK unless chunk.pictures[copies[index]]
            picture = chunk.picture!(copies[index])
            scale = sheet.mf_scale_value
            width = copies[index + 4]
            height = copies[index + 5]
            if scale == 1
              source.set(copies[index + 2], copies[index + 3], width, height)
            else
              source.set(*Layer.box(copies[index + 2], copies[index + 3], width, height, scale))
            end
            if scale == 1 && width == copies[index + 8] && height == copies[index + 9]
              picture.mf_native_blt(copies[index + 6], copies[index + 7], sheet, source)
            else
              target.set(copies[index + 6], copies[index + 7], copies[index + 8], copies[index + 9])
              picture.mf_native_stretch_blt(target, sheet, source)
            end
            index += COPY_SIZE
            work -= 1
          end
          chunk.next_copy = index
          return false if index < size

          flash(drawn, chunk, chunk.flashes)
          chunk.copies = nil
          true
        end

        # Fills the flashing squares of a chunk, four whole numbers each: the square and its red,
        # green and blue.
        #
        # @param drawn [Drawn] The zoom's chunks.
        # @param chunk [Chunk] The chunk.
        # @param flashes [Array<Integer>] The flashes.
        def flash(drawn, chunk, flashes)
          tile = drawn.tile
          index = 0
          while index < flashes.size
            square = flashes[index]
            chunk.picture!(FLASH).mf_native_fill_rect(square % drawn.side * tile, square / drawn.side * tile, tile, tile,
                                                      ::Color.new(flashes[index + 1], flashes[index + 2], flashes[index + 3]))
            index += 4
          end
        end

        # Tells the tileset's flags as C# reads them, 2 bytes an id, made once per flags.
        #
        # @return [String] The flags.
        def flag_bytes
          return @flag_bytes if @flag_bytes

          flags = @flags
          @flag_bytes = flags ? (0...flags.xsize).map { |id| flags[id].to_i }.pack("s*") : ""
        end

        # Tells a chunk's squares as C# reads them: the row above the chunk, then its rows, each square
        # its three tile layers, its shadows and regions and its flash color; a square beyond the edge
        # of a map that does not loop holds nothing while the world beyond stays empty.
        #
        # @param drawn [Drawn] The zoom's chunks.
        # @param chunk [Chunk] The chunk.
        # @return [String] The squares, 2 bytes a value.
        def tiles_of(drawn, chunk)
          data = @map_data
          width = data.xsize
          height = data.ysize
          layers = [data.zsize, MAP_LAYERS].min
          flashes = @flash_data
          flash_width = flashes ? flashes.xsize : 1
          flash_height = flashes ? [flashes.ysize, 1].max : 1
          side = drawn.side
          values = @values.clear
          row = chunk.row * side - 1
          last_row = chunk.row * side + side
          while row < last_row
            column = chunk.column * side
            last_column = column + side
            while column < last_column
              if drawn.blank_outside && beyond?(column, row, width, height)
                values.push(0, 0, 0, 0, 0)
              else
                x = column % width
                y = row % height
                z = 0
                while z < MAP_LAYERS
                  values << (z < layers ? data[x, y, z].to_i : 0)
                  z += 1
                end
                values << (flashes ? flashes[x % flash_width, y % flash_height].to_i : 0)
              end
              column += 1
            end
            row += 1
          end
          values.pack("s*")
        end

        # Tells whether a square lies beyond the edge of a map that does not loop that way.
        #
        # @param column [Integer] The view's tile column.
        # @param row [Integer] Its row.
        # @param width [Integer] The map's width in tiles.
        # @param height [Integer] Its height.
        # @return [Boolean] Whether it does.
        def beyond?(column, row, width, height)
          (!@loops[0] && (column < 0 || column >= width)) || (!@loops[1] && (row < 0 || row >= height))
        end

        # Logs what was drawn on the map, summed.
        def report
          return if @drawn_chunks == 0 && @parts == 0

          parts = ["drew #{@drawn_chunks} chunks of tiles (#{@drawn_squares} squares in all) at zooms #{@zooms.keys.join(', ')}",
                   "drew squares written or moving anew #{@parts} times", "dropped #{@dropped} chunks over the cache's size"]
          parts << "skipped tiles of missing or freed sheets, by sheet: #{@missing.inspect}" unless @missing.empty?
          parts << "drew #{@blank.size} tile ids as nothing: #{@blank.keys.sort.first(10).join(', ')}" unless @blank.empty?
          Screen.log("map #{@map_id.inspect}: #{parts.join('; ')}")
        end
      end

      # The sprites that show one chunk in a tilemap's viewport, one per picture and depth, made in
      # the order the engine stacks them in, since sprites of one depth and one y stack by their age:
      # the water's frames, the ground, the tiles above, the flash over each.
      class View
        # @return [Chunk] The chunk.
        attr_reader :chunk

        # @return [Integer] The chunk's version the sprites show.
        attr_reader :version

        # @return [Integer] The tilemap's count when the view was last placed.
        attr_accessor :stamp

        # Makes the sprites of the pictures the chunk holds.
        #
        # @param viewport [Viewport, nil] The viewport.
        # @param chunk [Chunk] The chunk.
        def initialize(viewport, chunk)
          @chunk = chunk
          @version = chunk.version
          @sprites = []
          @kinds = []
          chunk.pictures.each_with_index do |picture, index|
            next unless picture

            depths = index == FLASH ? [GROUND_Z, ABOVE_Z] : [index == ABOVE ? ABOVE_Z : GROUND_Z]
            depths.each do |z|
              sprite = CanvasSprite.new(viewport)
              sprite.bitmap = picture
              sprite.z = z
              sprite.visible = false
              if index == FLASH
                sprite.blend_type = 1
                sprite.opacity = 0
              end
              @sprites << sprite
              @kinds << index
            end
          end
          @stamp = 0
        end

        # Shows the chunk at a place, stretched by a zoom, with the water's frame now.
        #
        # The sprites stay at y 0, as the engine's tilemap does, since the engine stacks sprites of one
        # depth by their y; oy puts the picture in its place.
        #
        # @param x [Integer] The chunk's left on the canvas.
        # @param y [Integer] Its top.
        # @param stretch [Numeric] How much bigger it shows than drawn.
        # @param water [Integer] The water's frame.
        def place(x, y, stretch, water)
          return if @shown && @x == x && @y == y && @stretch == stretch && @water == water

          @shown = true
          @x = x
          @y = y
          @stretch = stretch
          @water = water
          oy = stretch == 1 ? -y : -(y / stretch).round
          @sprites.each_with_index do |sprite, index|
            kind = @kinds[index]
            sprite.x = x
            sprite.y = 0
            sprite.oy = oy
            sprite.zoom_x = stretch
            sprite.zoom_y = stretch
            sprite.visible = kind > WATER.last || kind == water
          end
        end

        # Hides the chunk.
        def hide
          return unless @shown

          @shown = false
          @sprites.each { |sprite| sprite.visible = false }
        end

        # Sets the flash's opacity.
        #
        # @param opacity [Integer] The opacity, 0 to 255.
        def flash(opacity)
          @sprites.each_with_index { |sprite, index| sprite.opacity = opacity if @kinds[index] == FLASH }
        end

        # Tells whether a sprite was freed without the view, as the engine frees every sprite at F12.
        #
        # @return [Boolean] Whether one was.
        def freed?
          @sprites.any?(&:disposed?)
        end

        # Frees the sprites.
        def dispose
          @sprites.each { |sprite| sprite.dispose unless sprite.disposed? }
        end
      end

      # The tilemap that draws from each table, by the table, kept apart from the tables, which the
      # game saves; its chunks, see Chunks.
      @watchers ||= {}.compare_by_identity

      # The map spritesets made since, see follow_spritesets.
      @spritesets ||= []

      # The chunks of the map drawn last, nil for none.
      @chunks = nil

      class << self
        # @return [Hash{Table => Chunks}] The chunks that draw from each table.
        attr_reader :watchers
      end

      # Tells a chunk's key among the chunks of a zoom.
      #
      # @param column [Integer] The chunk's column.
      # @param row [Integer] Its row.
      # @return [Integer] The key.
      def self.key(column, row)
        row * KEY_SPAN + column
      end

      # Tells the animation frames as one whole number.
      #
      # @param frames [Array<Integer>] The water's frame and the waterfalls'.
      # @return [Integer] The number.
      def self.frames_key(frames)
        frames[0] * FALL_FRAMES.size + frames[1]
      end

      # Tells the chunks of a tilemap's map, the ones kept where they draw what it draws, else new
      # ones in their place.
      #
      # @param tilemap [Tilemap] The tilemap.
      # @return [Chunks] The chunks.
      def self.chunks_for(tilemap)
        return @chunks if @chunks && @chunks.matches?(tilemap)

        @chunks.dispose if @chunks
        @chunks = Chunks.new(tilemap)
      end

      # Keeps every map spriteset as it makes its tilemap, which switch_all swaps.
      def self.follow_spritesets
        return unless defined?(::Spriteset_Map)

        Hooks.after(::Spriteset_Map, :create_tilemap, TAG) { Mod_Framework::Screen::Tilemap.note_spriteset(self) }
      end

      # The game's plugins load after the mods and may define the map spriteset's methods again, so
      # the hook goes in as the game starts running.
      Run.on_start("tilemap", :dll => true) { Mod_Framework::Screen::Tilemap.follow_spritesets if Mod_Framework::Screen.usable? }

      # Keeps a map spriteset, dropping those whose tilemap was freed.
      #
      # @param spriteset [Spriteset_Map] The spriteset.
      def self.note_spriteset(spriteset)
        @spritesets.reject! { |each| gone?(each) }
        @spritesets << spriteset
      end

      # Tells whether a spriteset's tilemap is gone.
      #
      # @param spriteset [Spriteset_Map] The spriteset.
      # @return [Boolean] Whether it is.
      def self.gone?(spriteset)
        tilemap = spriteset.instance_variable_get(:@tilemap)
        tilemap.nil? || tilemap.disposed?
      end

      # Gives the map spritesets the tilemap the factor and the zoom need, see Layer.own_tilemap?; one
      # the engine freed, as at F12, is skipped, one that fails is logged and left.
      #
      # @return [Integer] How many were switched.
      def self.switch_all
        count = 0
        @spritesets.reject! { |each| gone?(each) }
        @spritesets.each do |spriteset|
          old = spriteset.instance_variable_get(:@tilemap)
          next if Layer.own_tilemap? == old.is_a?(self)

          begin
            spriteset.instance_variable_set(:@tilemap, switched(old))
            count += 1
          rescue RGSSError => error
            Screen.log("left a tilemap of #{old.class.name} as it was: #{error.message} at #{Array(error.backtrace).first}")
          end
        end
        count
      end

      # Makes the tilemap the factor needs in place of one, with its values, and frees the old one.
      #
      # @param old [Tilemap, ::Tilemap] The old tilemap.
      # @return [Tilemap, ::Tilemap] The new one.
      def self.switched(old)
        fresh = ::Tilemap.new(old.viewport)
        fresh.map_data = old.map_data if old.map_data
        fresh.flags = old.flags if old.flags
        fresh.flash_data = old.flash_data if old.flash_data
        SHEETS.times { |index| fresh.bitmaps[index] = old.bitmaps[index] if old.bitmaps[index] }
        fresh.ox = old.ox
        fresh.oy = old.oy
        fresh.visible = old.visible
        old.dispose
        fresh.update if fresh.is_a?(self)
        fresh
      rescue RGSSError
        fresh.dispose if fresh && !fresh.disposed?
        raise
      end

      # The values the engine's Tilemap tells: the viewport, the tileset sheets, the map's tiles,
      # the tileset's flags, the flash colors, the view's left and top, and whether the tiles show.
      attr_reader :viewport, :bitmaps, :map_data, :flags, :flash_data, :ox, :oy, :visible

      # @return [Array<Boolean>] Whether the map loops across and down.
      attr_reader :loops

      # @return [Integer, nil] The map's id, for the log.
      attr_reader :map_id

      # The view's left and top on the map, as the engine's Tilemap takes them.
      attr_writer :ox, :oy

      # Makes an empty tilemap.
      #
      # @param viewport [Viewport, nil] The viewport.
      def initialize(viewport = nil)
        @viewport = viewport
        @world = Layer.world_member?(self, viewport)
        @loops = [true, true]
        @bitmaps = Sheets.new(self)
        @ox = 0
        @oy = 0
        @visible = true
        @disposed = false
        @updates = 0
        @step = 0
        @frames = [0, 0]
        @last_origin = [nil, nil]
        @origin_shift = [0, 0]
        @views = {}.compare_by_identity
        @shown_views = []
        @placed = []
        @view_tiles = {}
        @missing = []
        @trimming = false
        @last_view = nil
        @pace = [0, 0]
        @stamp = 0
        @flash_value = nil
        redraw
      end

      # Sets the map's tiles.
      #
      # @param table [Table, nil] The tiles.
      def map_data=(table)
        return if table.equal?(@map_data)

        @map_data = table
        @map_id = defined?($game_map) && $game_map ? $game_map.map_id : nil
        @loops = @map_id && table.equal?($game_map.data) ? [$game_map.loop_horizontal?, $game_map.loop_vertical?] : [true, true]
        @last_origin = [nil, nil]
        @origin_shift = [0, 0]
        redraw
      end

      # Sets the tileset's flags, which every tile is shaped by anew.
      #
      # @param table [Table, nil] The flags.
      def flags=(table)
        return if table.equal?(@flags)

        @flags = table
        redraw
      end

      # Sets the color each tile flashes in, 4 bits each of red, green and blue, 0 for none.
      #
      # @param table [Table, nil] The colors.
      def flash_data=(table)
        return if table.equal?(@flash_data)

        @flash_data = table
        redraw
      end

      # Shows or hides the tiles.
      #
      # @param value [Boolean] Whether they show.
      def visible=(value)
        @visible = value ? true : false
        redraw
      end

      # Draws and shows what the view needs, moves the animation and the flash on by a frame, as
      # Tilemap#update does once a frame.
      def update
        return if disposed?

        @updates += 1
        step = @updates / ANIMATION_UPDATES
        moved = step != @step
        if moved
          @step = step
          @frames[0] = WATER_FRAMES[step % WATER_FRAMES.size]
          @frames[1] = FALL_FRAMES[step % FALL_FRAMES.size]
        end
        sync(moved)
        flash = FLASH_STEPS[(@updates / FLASH_UPDATES) % FLASH_STEPS.size] / 2
        return if flash == @flash_value

        @flash_value = flash
        @shown_views.each { |view| view.flash(flash) }
      end

      # Frees the sprites; the chunks stay kept for the map's next tilemap.
      def dispose
        return if @disposed

        @disposed = true
        forget_views
      end

      # Tells whether the tilemap was freed; one whose sprites the engine freed, as at F12, is freed
      # whole from then on.
      #
      # @return [Boolean] Whether it was.
      def disposed?
        return true if @disposed
        return false unless @shown_views.any?(&:freed?)

        Screen.log("freed a tilemap of map #{@map_id.inspect} whose sprites the engine freed")
        dispose
        true
      end

      # Has the tilemap look at what it shows anew at the next update.
      def redraw
        @changed = true
      end

      private

      # Shows the chunks the view needs: those of the zoom drawn at where they cover the view, else
      # the ones shown so far while they still do, drawing the missing ones in pieces, else those of the
      # zoom drawn at, drawn now; then draws chunks ahead within the frame's budget.
      #
      # @param moved [Boolean] Whether the animation moved on a frame.
      def sync(moved)
        data = @map_data
        unless @visible && data && data.xsize > 0 && data.ysize > 0
          hide_views
          return
        end

        chunks = Tilemap.chunks_for(self)
        unless chunks.equal?(@chunks)
          forget_views
          @chunks = chunks
          @shown = nil
          @view_tiles.clear
          @changed = true
        end
        want = chunks.drawn(@world ? MapZoom.drawn : 1)
        now = @world ? Layer.zoom : 1
        first_column = first_tile(unwrapped(0, @ox, data.xsize))
        first_row = first_tile(unwrapped(1, @oy, data.ysize))
        return if !moved && !@changed && @settled && chunks.version == @version && want.equal?(@shown) && now == @now &&
                  first_column == @first_column && first_row == @first_row && @ox.to_i == @placed_ox && @oy.to_i == @placed_oy

        prune_views if chunks.version != @version
        @changed = false
        note_pace(now)
        @now = now
        @first_column = first_column
        @first_row = first_row
        @placed_ox = @ox.to_i
        @placed_oy = @oy.to_i
        view = view_tiles(now)
        chunks.tick
        shown = covers?(want, first_column, first_row, view) ? want : nil
        shown ||= @shown if @shown && covers?(@shown, first_column, first_row, view)
        unless shown
          draw_missing(want, first_column, first_row, view)
          shown = want
        end
        @shown = shown
        refresh(shown, first_column, first_row, view)
        place(shown, first_column, first_row, view, now)
        draw_ahead(want, first_column, first_row, view)
        @version = chunks.version
      end

      # Notes the pace of the view since the last frame, none where the zoom changed, which moves the
      # view's left and top without a walk.
      #
      # @param now [Numeric] The zoom now.
      def note_pace(now)
        x = unwrapped_origin(0)
        y = unwrapped_origin(1)
        @pace = @last_view && now == @now ? [x - @last_view[0], y - @last_view[1]] : [0, 0]
        @last_view = [x, y]
      end

      # Tells the first tile column or row the view holds, with the margin, for an origin.
      #
      # @param origin [Integer] The view's left or top on the map, in the game's pixels.
      # @return [Integer] The column or row.
      def first_tile(origin)
        (origin + (-origin) % TILE) / TILE - 1 - MARGIN
      end

      # Tells the view's origin along an axis run on across a looping map's seam, where the game's
      # jumps back by the map's size, so crossing it keeps the chunks drawn.
      #
      # @param axis [Integer] 0 for across, 1 for down.
      # @param origin [Numeric] The game's origin, in the game's pixels.
      # @param tiles [Integer] The map's tiles along the axis.
      # @return [Integer] The origin run on.
      def unwrapped(axis, origin, tiles)
        origin = origin.to_i
        size = tiles * TILE
        last = @last_origin[axis]
        @origin_shift[axis] += origin < last ? size : -size if last && (origin - last).abs > size / 2
        @last_origin[axis] = origin
        origin + @origin_shift[axis]
      end

      # Tells the tiles the view holds at a zoom, with the margin and a tile cut at each side, worked
      # out once per zoom.
      #
      # @param zoom [Numeric] The zoom.
      # @return [Array<Integer>] The columns and the rows.
      def view_tiles(zoom)
        found = @view_tiles[zoom]
        return found if found

        @view_tiles.clear if @view_tiles.size > 16
        size = view_size(zoom)
        @view_tiles[zoom] = size.map { |pixels| (pixels + TILE - 1) / TILE + 1 + 2 * MARGIN }
      end

      # Tells the view in the map's pixels at a zoom: the viewport's or the screen's, over the world's
      # whole screen the game's over the zoom.
      #
      # @param zoom [Numeric] The zoom.
      # @return [Array<Integer>] The width and the height.
      def view_size(zoom)
        return [Graphics.width, Graphics.height] unless @viewport
        return [@viewport.rect.width, @viewport.rect.height] unless @world && @viewport.mf_world_full?

        screen = Layer.logical
        zoom == 1 ? screen.dup : [(screen[0] / zoom).ceil, (screen[1] / zoom).ceil]
      end

      # Tells whether a zoom's drawn chunks cover a view.
      #
      # @param drawn [Drawn] The zoom's chunks.
      # @param first_column [Integer] The view's first column.
      # @param first_row [Integer] Its first row.
      # @param view [Array<Integer>] Its columns and rows.
      # @return [Boolean] Whether they do.
      def covers?(drawn, first_column, first_row, view)
        side = drawn.side
        chunks = @chunks
        row = first_row / side
        while row <= (first_row + view[1] - 1) / side
          column = first_column / side
          while column <= (first_column + view[0] - 1) / side
            chunk = chunks.ready(drawn, Tilemap.key(column, row))
            return false unless chunk

            chunk.used = chunks.count
            column += 1
          end
          row += 1
        end
        true
      end

      # Draws now the chunks a view lacks, those partly drawn to their end.
      #
      # @param drawn [Drawn] The zoom's chunks.
      # @param first_column [Integer] The view's first column.
      # @param first_row [Integer] Its first row.
      # @param view [Array<Integer>] Its columns and rows.
      def draw_missing(drawn, first_column, first_row, view)
        side = drawn.side
        ((first_row / side)..((first_row + view[1] - 1) / side)).each do |row|
          ((first_column / side)..((first_column + view[0] - 1) / side)).each do |column|
            @chunks.draw(drawn, column, row, @frames) unless @chunks.ready(drawn, Tilemap.key(column, row))
          end
        end
      end

      # Draws the squares written since, and the moving ones at the frames now, of the chunks a view
      # shows.
      #
      # @param drawn [Drawn] The zoom's chunks shown.
      # @param first_column [Integer] The view's first column.
      # @param first_row [Integer] Its first row.
      # @param view [Array<Integer>] Its columns and rows.
      def refresh(drawn, first_column, first_row, view)
        side = drawn.side
        row = first_row / side
        while row <= (first_row + view[1] - 1) / side
          column = first_column / side
          while column <= (first_column + view[0] - 1) / side
            chunk = drawn.chunks[Tilemap.key(column, row)]
            @chunks.refresh(drawn, chunk, @frames) if chunk && chunk.drawn
            column += 1
          end
          row += 1
        end
      end

      # Shows the chunks of a zoom a view holds, stretched to the zoom now, and hides the others.
      #
      # @param drawn [Drawn] The zoom's chunks.
      # @param first_column [Integer] The view's first column.
      # @param first_row [Integer] Its first row.
      # @param view [Array<Integer>] Its columns and rows.
      # @param now [Numeric] The zoom now.
      def place(drawn, first_column, first_row, view, now)
        @stamp += 1
        tile = drawn.tile
        side = drawn.side
        left = drawn.edges[(-unwrapped_origin(0)) % TILE] - (1 + MARGIN) * tile
        top = drawn.edges[(-unwrapped_origin(1)) % TILE] - (1 + MARGIN) * tile
        stretch = @world && now != drawn.zoom ? now.to_f / drawn.zoom : 1
        placed = @placed.clear
        row = first_row / side
        while row <= (first_row + view[1] - 1) / side
          column = first_column / side
          while column <= (first_column + view[0] - 1) / side
            chunk = drawn.chunks[Tilemap.key(column, row)]
            view_of(chunk).place(at(left + (column * side - first_column) * tile, stretch), at(top + (row * side - first_row) * tile, stretch),
                                 stretch, @frames[0]) if chunk && chunk.drawn && chunk.pictures.any?
            column += 1
          end
          row += 1
        end
        @views.each_value do |view_shown|
          if view_shown.stamp == @stamp
            placed << view_shown
          else
            view_shown.hide
          end
        end
        @placed = @shown_views
        @shown_views = placed
        @flash_value = nil
      end

      # Tells a place on the canvas stretched by a zoom.
      #
      # @param place [Integer] The place as drawn.
      # @param stretch [Numeric] The stretch.
      # @return [Integer] The place.
      def at(place, stretch)
        stretch == 1 ? place : (place * stretch).round
      end

      # Tells the view's origin along an axis, run on across a looping map's seam.
      #
      # @param axis [Integer] 0 for across, 1 for down.
      # @return [Integer] The origin.
      def unwrapped_origin(axis)
        @last_origin[axis] + @origin_shift[axis]
      end

      # Tells the view that shows a chunk, made anew whenever the chunk made a picture.
      #
      # @param chunk [Chunk] The chunk.
      # @return [View] The view, placed now.
      def view_of(chunk)
        view = @views[chunk]
        if view.nil? || view.version != chunk.version
          view.dispose if view
          view = @views[chunk] = View.new(@viewport, chunk)
        end
        view.stamp = @stamp
        view
      end

      # Draws, a piece at a time within the frame's budget, the chunks missing of the zoom drawn at
      # around the view, as far as the view of the next step out and AHEAD tiles at the least, then of the
      # zoom a step goes to where this tilemap draws it, those the view reaches first before the others
      # and the nearest first; then frees chunks over the cache's size.
      #
      # @param want [Drawn] The zoom drawn at's chunks.
      # @param first_column [Integer] The view's first column.
      # @param first_row [Integer] Its first row.
      # @param view [Array<Integer>] Its columns and rows.
      def draw_ahead(want, first_column, first_row, view)
        middle_column = first_column + view[0] / 2
        middle_row = first_row + view[1] / 2
        missing = @missing.clear
        target = @world && Layer.own_tilemap_at?(MapZoom.target) ? @chunks.drawn(MapZoom.target) : want
        [want, target].uniq.each do |drawn|
          inner = view_tiles(@world ? drawn.zoom : 1)
          outer = view_tiles(@world ? MapZoom.outward(drawn.zoom) : 1)
          across = [inner[0] / 2 + AHEAD, outer[0] / 2].max
          down = [inner[1] / 2 + AHEAD, outer[1] / 2].max
          side = drawn.side
          (((middle_row - down) / side)..((middle_row + down) / side)).each do |row|
            (((middle_column - across) / side)..((middle_column + across) / side)).each do |column|
              key = Tilemap.key(column, row)
              whole = @chunks.ready(drawn, key)
              chunk = drawn.chunks[key]
              chunk.used = @chunks.count if chunk
              next if whole

              due = [reached(0, column * side, side, middle_column - inner[0] / 2, inner[0]), reached(1, row * side, side, middle_row - inner[1] / 2, inner[1])].max
              distance = (column * side + side / 2 - middle_column).abs + (row * side + side / 2 - middle_row).abs
              missing << [drawn.equal?(want) ? 0 : 1, due, distance, drawn, column, row]
            end
          end
        end
        @settled = missing.empty? && !@trimming
        return if @settled

        missing.sort_by! { |entry| [entry[0], entry[1], entry[2]] }
        draw_pieces(missing, Time.now + budget(missing))
        @trimming = @chunks.trim
        prune_views if @trimming
        @settled = missing.empty? && !@trimming
      end

      # Tells the whole frames left before the one in which the view reaches a chunk along an axis, at the
      # pace it moves.
      #
      # @param axis [Integer] 0 for across, 1 for down.
      # @param start [Integer] The chunk's first column or row of tiles.
      # @param side [Integer] Its side in tiles.
      # @param first [Integer] The view's first column or row.
      # @param tiles [Integer] The view's columns or rows.
      # @return [Integer] The frames after this one, 0 where the view holds the chunk already, NEVER where
      #   it does not move there.
      def reached(axis, start, side, first, tiles)
        after = start - (first + tiles - 1)
        before = first - (start + side - 1)
        return 0 if after <= 0 && before <= 0

        pace = @pace[axis]
        part = (-unwrapped_origin(axis)) % TILE
        return pace > 0 ? ((after - 1) * TILE + part) / pace : NEVER if after > 0

        pace < 0 ? (before * TILE - part - 1) / -pace : NEVER
      end

      # Tells the seconds this frame draws ahead: as many as have every chunk whole a frame before the
      # view reaches it, by the seconds the last chunks took, within BUDGET and MOST_BUDGET. The view
      # holds chunks missing while it shows another zoom's, so those are due now.
      #
      # @param missing [Array<Array>] The chunks in their order, as draw_ahead lists them.
      # @return [Float] The seconds.
      def budget(missing)
        needed = 0
        seconds = BUDGET
        missing.each do |_order, due, _distance, drawn, column, row|
          next if due == NEVER

          needed += drawn.seconds_left(Tilemap.key(column, row))
          seconds = [seconds, needed / [due, 1].max].max
        end
        [seconds, MOST_BUDGET].min
      end

      # Draws chunks a piece at a time until a time, one piece at the least, and takes the whole ones off
      # the list.
      #
      # @param missing [Array<Array>] The chunks in their order, as draw_ahead lists them.
      # @param ends [Time] The time.
      def draw_pieces(missing, ends)
        until missing.empty?
          _order, _due, _distance, drawn, column, row = missing.first
          missing.shift if @chunks.draw(drawn, column, row, @frames, PIECE_WORK)
          break if Time.now >= ends
        end
      end

      # Frees the views of the chunks freed since.
      def prune_views
        @views.delete_if do |chunk, view|
          next false unless chunk.disposed?

          view.dispose
          true
        end
      end

      # Hides every chunk shown.
      def hide_views
        @shown_views.each(&:hide)
        @shown_views.clear
        @settled = false
      end

      # Frees the views of every chunk.
      def forget_views
        @views.each_value(&:dispose)
        @views.clear
        @shown_views.clear
        @settled = false
      end
    end
  end
end
