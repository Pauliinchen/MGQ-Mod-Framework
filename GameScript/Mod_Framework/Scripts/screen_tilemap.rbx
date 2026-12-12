#----------------------------------------------------------------
#  screen_tilemap.rbx
#
#  Changelog:
#      Paulinchen  2026-11-18: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module Screen
    # The shapes of the tiles a tileset draws from: where each piece of a tile lies on its sheet and
    # where it goes in the tile, as the engine's Tilemap of RGSS3 lays them out.
    module TileShapes
      # The pixels of a tile's side and of a quarter's; autotiles are drawn by quarters.
      TILE, HALF = 32, 16

      # How far the front of a counter reaches into the tile below.
      COUNTER_DROP = 8

      # The sides an autotile is open on, as bits.
      LEFT, TOP, RIGHT, BOTTOM = 1, 2, 4, 8

      # The quarters of a tile, as bits.
      TOP_LEFT, TOP_RIGHT, BOTTOM_LEFT, BOTTOM_RIGHT = 1, 2, 4, 8

      # Each quarter's column and row in a tile, top left, top right, bottom left, bottom right.
      QUARTERS = [[0, 0], [1, 0], [0, 1], [1, 1]]

      # The tileset flags of a tile drawn above the characters and of an A2 tile drawn as a counter.
      STAR, COUNTER = 0x10, 0x80

      # The tile ids where A5, A1, A2, A3 and A4 start, and those after A5's and A4's last; B to E
      # come before A5.
      A5_FIRST, A5_END, A1_FIRST, A2_FIRST, A3_FIRST, A4_FIRST, A4_END = 1536, 1664, 2048, 2816, 4352, 5888, 8192

      # The tiles of one of B to E.
      SHEET_TILES = 256

      # The shapes of one autotile, and the shape drawn as its sheet's first tile.
      SHAPES, ICON_SHAPE = 48, 47

      # The places of A1 to A5 and of B in Tilemap#bitmaps, C to E following B.
      A1, A2, A3, A4, A5, B = 0, 1, 2, 3, 4, 5

      # Each A1 kind's corner on its sheet, in tiles.
      A1_ORIGINS = [[0, 0], [0, 3], [6, 0], [6, 3], [8, 0], [14, 0], [8, 3], [14, 3],
                    [0, 6], [6, 6], [0, 9], [6, 9], [8, 6], [14, 6], [8, 9], [14, 9]]

      # The A1 kinds that do not move.
      A1_STILL = [2, 3]

      # The rows of the A4 kinds' corners on their sheet, in tiles, by row of kinds: wall tops drawn
      # as floors, then wall sides, in turn.
      A4_ROWS = [0, 3, 5, 8, 10, 13]

      # The autotile kinds a sheet's row holds.
      KINDS_PER_ROW = 8

      # How a tile draws: its sheet, its pieces (each [sheet x, sheet y, width, height, x in the tile,
      # y in the tile]), its animation (:water, :fall or nil) and whether it lies above the characters.
      Tile = Struct.new(:sheet, :pieces, :animation, :star)

      # Tells the corners whose bits are set, in the order of the bits.
      #
      # @param bits [Integer] The bits.
      # @param corners [Array<Integer>] A quarter's bit for each bit.
      # @return [Integer] The quarters, as bits.
      def self.corners(bits, corners)
        picked = 0
        corners.each_with_index { |corner, index| picked |= corner if bits[index] == 1 }
        picked
      end

      # The floor shapes, each [open sides, inner corners], by shape: closed on every side with
      # inner corners, open on one side, two, three or all four.
      FLOOR = begin
        shapes = (0...16).map { |bits| [0, corners(bits, [TOP_LEFT, TOP_RIGHT, BOTTOM_RIGHT, BOTTOM_LEFT])] }
        [[LEFT, [TOP_RIGHT, BOTTOM_RIGHT]], [TOP, [BOTTOM_RIGHT, BOTTOM_LEFT]], [RIGHT, [BOTTOM_LEFT, TOP_LEFT]],
         [BOTTOM, [TOP_LEFT, TOP_RIGHT]]].each do |side, inner|
          4.times { |bits| shapes << [side, corners(bits, inner)] }
        end
        shapes << [LEFT | RIGHT, 0] << [TOP | BOTTOM, 0]
        [[TOP | LEFT, BOTTOM_RIGHT], [TOP | RIGHT, BOTTOM_LEFT], [BOTTOM | RIGHT, TOP_LEFT], [BOTTOM | LEFT, TOP_RIGHT]].each do |sides, inner|
          shapes << [sides, 0] << [sides, inner]
        end
        shapes << [TOP | LEFT | RIGHT, 0] << [TOP | LEFT | BOTTOM, 0] << [LEFT | BOTTOM | RIGHT, 0] << [TOP | RIGHT | BOTTOM, 0]
        shapes << [LEFT | TOP | RIGHT | BOTTOM, 0]
      end

      # Tells how a tile draws.
      #
      # @param id [Integer] The tile id.
      # @param flags [Integer] Its tileset flags.
      # @return [Tile, nil] How it draws, nil for an id that draws nothing.
      def self.tile(id, flags)
        if id <= 0 || id >= A4_END || (id >= SHEET_TILES * 4 && id < A5_FIRST) || (id >= A5_END && id < A1_FIRST)
          nil
        elsif id < A5_END
          whole(id, flags & STAR != 0)
        else
          autotile(id, flags & COUNTER != 0)
        end
      end

      # Tells how a whole tile of A5 or B to E draws.
      #
      # @param id [Integer] The tile id.
      # @param star [Boolean] Whether it lies above the characters.
      # @return [Tile] How it draws.
      def self.whole(id, star)
        if id >= A5_FIRST
          place = id - A5_FIRST
          sheet, column, row = A5, place % KINDS_PER_ROW, place / KINDS_PER_ROW
        else
          sheet = B + id / SHEET_TILES
          place = id % SHEET_TILES
          column = place % KINDS_PER_ROW + (place / (SHEET_TILES / 2)) * KINDS_PER_ROW
          row = (place / KINDS_PER_ROW) % (SHEET_TILES / 2 / KINDS_PER_ROW)
        end
        Tile.new(sheet, [[column * TILE, row * TILE, TILE, TILE, 0, 0]], nil, star)
      end

      # Tells how an autotile of A1 to A4 draws.
      #
      # @param id [Integer] The tile id.
      # @param counter [Boolean] Whether an A2 tile is drawn as a counter.
      # @return [Tile, nil] How it draws, nil for a shape its kind lacks.
      def self.autotile(id, counter)
        shape = (id - A1_FIRST) % SHAPES
        if id < A2_FIRST
          kind = (id - A1_FIRST) / SHAPES
          x, y = A1_ORIGINS[kind].map { |tiles| tiles * TILE }
          return fall(x, y, shape) if kind >= 5 && kind.odd?

          Tile.new(A1, floor(x, y, shape, false), A1_STILL.include?(kind) ? nil : :water, false)
        elsif id < A3_FIRST
          kind = (id - A2_FIRST) / SHAPES
          Tile.new(A2, floor((kind % KINDS_PER_ROW) * 2 * TILE, (kind / KINDS_PER_ROW) * 3 * TILE, shape, counter), nil, false)
        elsif id < A4_FIRST
          kind = (id - A3_FIRST) / SHAPES
          pieces = wall((kind % KINDS_PER_ROW) * 2 * TILE, (kind / KINDS_PER_ROW) * 2 * TILE, shape)
          pieces && Tile.new(A3, pieces, nil, false)
        else
          kind = (id - A4_FIRST) / SHAPES
          row = kind / KINDS_PER_ROW
          x = (kind % KINDS_PER_ROW) * 2 * TILE
          y = A4_ROWS[row] * TILE
          pieces = row.even? ? floor(x, y, shape, false) : wall(x, y, shape)
          pieces && Tile.new(A4, pieces, nil, false)
        end
      end

      # Tells the pieces of a floor autotile; a counter draws its lower quarters closed and its front
      # COUNTER_DROP lower, over the tile below.
      #
      # @param x [Integer] The block's left on the sheet.
      # @param y [Integer] Its top.
      # @param shape [Integer] The shape.
      # @param counter [Boolean] Whether it draws as a counter.
      # @return [Array<Array>] The pieces.
      def self.floor(x, y, shape, counter)
        if shape == ICON_SHAPE
          return QUARTERS.map { |column, row| [x + column * HALF, y + row * HALF, HALF, HALF, column * HALF, row * HALF] }
        end

        sides, inner = FLOOR[shape]
        pieces = QUARTERS.each_with_index.map do |(column, row), quarter|
          place = floor_quarter(sides, inner, column, row)
          place = [sides & (column == 0 ? LEFT : RIGHT) != 0 ? 3 * column : 2 - column, 3] if counter && row == 1
          [x + place[0] * HALF, y + place[1] * HALF, HALF, HALF, column * HALF, row * HALF]
        end
        return pieces unless counter

        [0, 1].each do |column|
          next unless sides & BOTTOM != 0 || inner & (BOTTOM_LEFT << column) != 0

          place = floor_quarter(sides, inner, column, 1)
          pieces << [x + place[0] * HALF, y + place[1] * HALF, HALF, HALF, column * HALF, HALF + COUNTER_DROP]
        end
        pieces
      end

      # Tells where a floor quarter lies in its block, in quarters: an inner corner, else the side,
      # corner or middle its open sides pick, from the side of the block across from it.
      #
      # @param sides [Integer] The open sides.
      # @param inner [Integer] The inner corners.
      # @param column [Integer] The quarter's column, 0 or 1.
      # @param row [Integer] Its row, 0 or 1.
      # @return [Array<Integer>] Its column and row in the block.
      def self.floor_quarter(sides, inner, column, row)
        return [2 + column, row] if inner & (1 << (row * 2 + column)) != 0

        across = sides & (column == 0 ? LEFT : RIGHT) != 0
        down = sides & (row == 0 ? TOP : BOTTOM) != 0
        [across ? 3 * column : 2 - column, down ? 2 + 3 * row : 4 - row]
      end

      # Tells the pieces of a wall autotile, whose 2x2 tile block holds its sides, corners and middle.
      #
      # @param x [Integer] The block's left on the sheet.
      # @param y [Integer] Its top.
      # @param shape [Integer] The shape, its open sides as bits.
      # @return [Array<Array>, nil] The pieces, nil for a shape walls lack.
      def self.wall(x, y, shape)
        return nil if shape > (LEFT | TOP | RIGHT | BOTTOM)

        QUARTERS.map do |column, row|
          across = shape & (column == 0 ? LEFT : RIGHT) != 0
          down = shape & (row == 0 ? TOP : BOTTOM) != 0
          [x + (across ? 3 * column : 2 - column) * HALF, y + (down ? 3 * row : 2 - row) * HALF, HALF, HALF, column * HALF, row * HALF]
        end
      end

      # Tells how a waterfall draws: its left and right halves, each a column of the frame.
      #
      # @param x [Integer] The block's left on the sheet.
      # @param y [Integer] Its top.
      # @param shape [Integer] The shape: bit 1 open on the left, bit 2 on the right.
      # @return [Tile, nil] How it draws, nil for a shape waterfalls lack.
      def self.fall(x, y, shape)
        return nil if shape > 3

        left = shape & 1 != 0 ? 0 : 2 * HALF
        right = shape & 2 != 0 ? 3 * HALF : HALF
        Tile.new(A1, [[x + left, y, HALF, TILE, 0, 0], [x + right, y, HALF, TILE, HALF, 0]], :fall, false)
      end
    end

    # The map's tiles drawn at the factor, in place of the engine's Tilemap, which takes 32-pixel tiles
    # and covers 640x480 alone: the same methods, tiles, shapes, animation and depths.
    #
    # The tiles in view, and a margin, are drawn into rings: pictures at the canvas' pixels where tile
    # column i lies at column i mod their columns, so a scroll draws only the tiles that come into view.
    # Water drawn first in a tile has a ring for each of its frames, which take turns showing.
    #
    # A tilemap of the world's space draws at the factor times the zoom it is drawn at, see
    # MapZoom.drawn, and shows its rings stretched to the zoom now while a zoom changes. Zoomed, a map
    # that does not loop shows nothing beyond its edges.
    class Tilemap
      # The pixels of a tile's side and of a quarter's.
      TILE, HALF = TileShapes::TILE, TileShapes::HALF

      # The tiles drawn beyond each edge of the view, for the screen's shake.
      MARGIN = 1

      # The layers of map_data that hold tiles; a fourth holds the shadows and the regions.
      TILE_LAYERS = 3

      # The layer that holds the shadows in its low bits, the layer they are drawn after, and those
      # bits.
      SHADOW_LAYER, SHADOW_AFTER, SHADOW_BITS = 3, 1, 0x0F

      # A shadow's color: black at half opacity, red, green, blue and alpha.
      SHADOW_COLOR = [0, 0, 0, 128]

      # The depths of the ground, below the characters, and of the tiles above them.
      GROUND_Z, ABOVE_Z = 0, 200

      # The updates each animation frame lasts.
      ANIMATION_UPDATES = 30

      # The frames of the water and of the waterfalls in their order.
      WATER_FRAMES, FALL_FRAMES = [0, 1, 2, 1], [0, 1, 2]

      # The pixels between two frames of water on the sheet, sideways, and of a waterfall, downward.
      WATER_SHIFT, FALL_SHIFT = 2 * TILE, TILE

      # The different water frames, each with a ring of its own.
      WATER_RINGS = 3

      # The flash's brightness in its order, drawn added at half, and the updates each step lasts.
      FLASH_STEPS, FLASH_UPDATES = [120, 150, 180, 210, 240, 210, 180, 150], 4

      # The bits of a flash value per color and a flash color's largest value.
      FLASH_BITS, FLASH_MAX = 4, 15

      # The tile ids the cache of shapes holds.
      TILE_IDS = TileShapes::A4_END

      # The engine's Tilemap#bitmaps: the tileset sheets by place, each change drawing everything anew.
      class Sheets
        # Takes the tilemap the sheets belong to.
        #
        # @param owner [Tilemap] The tilemap.
        def initialize(owner)
          @owner = owner
          @sheets = Array.new(9)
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

      # A picture on a torus, at the canvas' pixels, shown by four sprites per depth: tile column i of
      # the view lies at column i mod its columns, row j at row j mod its rows.
      class Ring
        # @return [Bitmap, nil] The picture, nil until something is drawn on it.
        attr_reader :bitmap

        # Makes the sprites, which show nothing yet.
        #
        # @param viewport [Viewport, nil] The viewport.
        # @param depths [Array<Integer>] The z of each set of sprites.
        def initialize(viewport, depths)
          @sprites = depths.map do |z|
            Array.new(4) do
              sprite = CanvasSprite.new(viewport)
              sprite.z = z
              sprite.visible = false
              sprite
            end
          end.flatten
          @shown = true
        end

        # Sets the size, freeing the picture.
        #
        # @param width [Integer] The width, in the canvas' pixels.
        # @param height [Integer] The height.
        def resize(width, height)
          free
          @width = width
          @height = height
        end

        # Tells the picture, made at first need.
        #
        # @return [Bitmap] The picture.
        def bitmap!
          unless @bitmap
            @bitmap = Layer.plain { Bitmap.new(@width, @height) }
            @sprites.each { |sprite| sprite.bitmap = @bitmap }
            @placed = nil
          end
          @bitmap
        end

        # Clears the picture.
        def clear
          @bitmap.clear if @bitmap
        end

        # Clears a square of the picture.
        #
        # @param x [Integer] Its left.
        # @param y [Integer] Its top.
        # @param side [Integer] Its side.
        def clear_square(x, y, side)
          @bitmap.mf_native_clear_rect(x, y, side, side) if @bitmap
        end

        # Shows the torus' parts in their places: each axis' first part from where the view's first
        # column lies on the torus to its end, the second from the torus' start.
        #
        # @param columns [Array<Array>] Each part's [left on the torus, width, left on the canvas].
        # @param rows [Array<Array>] Each part's [top on the torus, height, top on the canvas].
        # @param zoom [Numeric] How much bigger the parts show than drawn, above 1 while a zoom changes.
        def place(columns, rows, zoom = 1)
          shown = @shown && @bitmap
          placed = [columns, rows, shown, zoom]
          return if placed == @placed

          @placed = placed
          @sprites.each_slice(4) do |set|
            set.each_with_index do |sprite, index|
              left, width, x = columns[index % 2]
              top, height, y = rows[index / 2]
              sprite.visible = shown && width > 0 && height > 0 ? true : false
              next unless sprite.visible

              sprite.src_rect.set(left, top, width, height)
              sprite.zoom_x = zoom
              sprite.zoom_y = zoom
              sprite.x = x
              # The sprites stay at y 0, as the engine's tilemap does, since the engine stacks sprites
              # of one depth by their y; oy puts the picture in its place.
              sprite.y = 0
              sprite.oy = zoom == 1 ? -y : -(y / zoom).round
            end
          end
        end

        # Shows or hides the sprites.
        #
        # @param value [Boolean] Whether they show.
        def shown=(value)
          return if value == @shown

          @shown = value
          @placed = nil
        end

        # Sets the sprites' opacity and blending.
        #
        # @param opacity [Integer] The opacity, 0 to 255.
        # @param blend [Integer] The blend type.
        def blend(opacity, blend)
          @sprites.each do |sprite|
            sprite.opacity = opacity
            sprite.blend_type = blend
          end
        end

        # Frees the picture.
        def free
          @sprites.each { |sprite| sprite.bitmap = nil unless sprite.disposed? }
          @bitmap.dispose if @bitmap && !@bitmap.disposed?
          @bitmap = nil
          @placed = nil
        end

        # Frees the picture and the sprites.
        def dispose
          free
          @sprites.each { |sprite| sprite.dispose unless sprite.disposed? }
        end

        # Tells whether a sprite was freed without the ring, as the engine frees every sprite at F12.
        #
        # @return [Boolean] Whether one was.
        def freed?
          @sprites.any?(&:disposed?)
        end
      end

      # The tilemap that draws from each table, by the table, kept apart from the tables, which the
      # game saves.
      @watchers ||= {}.compare_by_identity

      class << self
        # @return [Hash{Table => Tilemap}] The tilemap that draws from each table.
        attr_reader :watchers
      end

      # Gives the scenes' spritesets the tilemap the factor and the zoom need, see
      # Layer.own_tilemap?; one the engine freed, as at F12, is logged and skipped.
      #
      # @return [Integer] How many were switched.
      def self.switch_all
        return 0 unless defined?(::Spriteset_Map)

        count = 0
        ObjectSpace.each_object(::Spriteset_Map) do |spriteset|
          old = spriteset.instance_variable_get(:@tilemap)
          next if old.nil? || old.disposed? || Layer.own_tilemap? == old.is_a?(self)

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
        9.times { |index| fresh.bitmaps[index] = old.bitmaps[index] if old.bitmaps[index] }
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
        @tiles = Array.new(TILE_IDS)
        @slow = {}
        @written = []
        @last_origin = [nil, nil]
        @origin_shift = [0, 0]
        forget_counts
        @source = Rect.new(0, 0, 0, 0)
        @target = Rect.new(0, 0, 0, 0)
        # Made in the order the engine stacks them in, since sprites of one depth and one y stack by
        # their age: the water's frames, the ground, the tiles above, the flash over each.
        @water = Array.new(WATER_RINGS) { Ring.new(viewport, [GROUND_Z]) }
        @ground = Ring.new(viewport, [GROUND_Z])
        @above = Ring.new(viewport, [ABOVE_Z])
        @flash = Ring.new(viewport, [GROUND_Z, ABOVE_Z])
        @flash.blend(0, 1)
        @rings = @water + [@ground, @above, @flash]
        redraw
      end

      # Sets the map's tiles; a change in place draws the tiles changed.
      #
      # @param table [Table, nil] The tiles.
      def map_data=(table)
        return if table.equal?(@map_data)

        report_map
        watch(@map_data, table)
        @map_data = table
        @map_id = defined?($game_map) && $game_map ? $game_map.map_id : nil
        @loops = @map_id && table.equal?($game_map.data) ? [$game_map.loop_horizontal?, $game_map.loop_vertical?] : [true, true]
        @last_origin = [nil, nil]
        @origin_shift = [0, 0]
        redraw
      end

      # Sets the tileset's flags, which every tile is shaped by anew; a change in place does so too.
      #
      # @param table [Table, nil] The flags.
      def flags=(table)
        return if table.equal?(@flags)

        watch(@flags, table)
        @flags = table
        @tiles = Array.new(TILE_IDS)
        redraw
      end

      # Sets the color each tile flashes in, 4 bits each of red, green and blue, 0 for none.
      #
      # @param table [Table, nil] The colors.
      def flash_data=(table)
        return if table.equal?(@flash_data)

        watch(@flash_data, table)
        @flash_data = table
        redraw
      end

      # Shows or hides the tiles.
      #
      # @param value [Boolean] Whether they show.
      def visible=(value)
        @visible = value ? true : false
        @rings.each { |ring| ring.shown = @visible } unless @disposed
        show_water_frame if @visible && !@disposed
      end

      # Draws the tiles that came into view, moves the animation and the flash on by a frame and shows
      # the view, as Tilemap#update does once a frame.
      def update
        return if disposed?

        @updates += 1
        step = @updates / ANIMATION_UPDATES
        moved = step != @step
        if moved
          @step = step
          @water_frame = WATER_FRAMES[step % WATER_FRAMES.size]
          @fall_frame = FALL_FRAMES[step % FALL_FRAMES.size]
          show_water_frame
        end
        drawn_all = sync
        @slow.values.each { |column, row| draw_tile_square(column, row) } if moved && !drawn_all
        flash = FLASH_STEPS[(@updates / FLASH_UPDATES) % FLASH_STEPS.size] / 2
        @flash.blend(flash, 1) if @flash.bitmap
      end

      # Frees the pictures and the sprites.
      def dispose
        return if @disposed

        @disposed = true
        report_map
        watch(@map_data, nil)
        watch(@flags, nil)
        watch(@flash_data, nil)
        @rings.each(&:dispose)
        @shadow.dispose if @shadow && !@shadow.disposed?
      end

      # Tells whether the tilemap was freed; one whose sprites the engine freed, as at F12, is freed
      # whole from then on.
      #
      # @return [Boolean] Whether it was.
      def disposed?
        return true if @disposed
        return false unless @rings.any?(&:freed?)

        Screen.log("freed a tilemap of map #{@map_id.inspect} whose sprites the engine freed")
        dispose
        true
      end

      # Has everything drawn anew at the next update.
      def redraw
        @full = true
      end

      # Notes a value written into a table this tilemap draws from.
      #
      # @param table [Table] The table.
      # @param args [Array] The place and the value, as Table#[]= took them.
      def mf_table_written(table, args)
        return if disposed?

        if table.equal?(@map_data) || table.equal?(@flash_data)
          @written << [args[0], args.size > 2 ? args[1] : 0]
        elsif table.equal?(@flags)
          @tiles = Array.new(TILE_IDS)
          redraw
        end
      end

      private

      # Moves the watch over writes in place from one table to another.
      #
      # @param old [Table, nil] The table watched so far.
      # @param table [Table, nil] The table to watch.
      def watch(old, table)
        watchers = Tilemap.watchers
        watchers.delete(old) if old && watchers[old].equal?(self)
        watchers[table] = self if table
      end

      # Shows the ring of the water's frame now.
      def show_water_frame
        @water.each_with_index { |ring, frame| ring.shown = @visible && frame == @water_frame }
      end

      # Draws what the rings lack, everything at a new factor or view size, and shows them stretched
      # by the zoom now over the zoom they are drawn at.
      #
      # @return [Boolean] Whether every tile was drawn anew.
      def sync
        unless @map_data && @map_data.xsize > 0 && @map_data.ysize > 0
          hide
          return false
        end

        drawn = @world ? MapZoom.drawn : 1
        factor = Layer.factor * drawn
        view = view_size(drawn)
        resize(factor, view, drawn) unless @factor == factor && @view == view
        first_column, left = axis(unwrapped(0, @ox, @map_data.xsize))
        first_row, top = axis(unwrapped(1, @oy, @map_data.ysize))
        window = [first_column, first_row]
        drawn_all = @full || @window.nil? || (window[0] - @window[0]).abs >= @columns || (window[1] - @window[1]).abs >= @rows
        if drawn_all
          @window = window
          draw_all
        elsif window != @window
          old = @window
          @window = window
          draw_strips(old)
        end
        draw_written
        stretch = @world && Layer.zoom != drawn ? Layer.factor * Layer.zoom / @factor : 1
        columns = parts(first_column, @columns, left, stretch)
        rows = parts(first_row, @rows, top, stretch)
        @rings.each { |ring| ring.place(columns, rows, stretch) }
        drawn_all
      end

      # Hides the rings while there are no tiles to draw.
      def hide
        @rings.each { |ring| ring.place([[0, 0, 0], [0, 0, 0]], [[0, 0, 0], [0, 0, 0]]) }
      end

      # Tells the view the rings cover in the map's pixels: the viewport's or the screen's, over the
      # world's whole screen the game's over the zoom drawn at, which a zoom step leaves alone.
      #
      # @param drawn [Numeric] The zoom the tiles are drawn at.
      # @return [Array<Integer>] The width and the height.
      def view_size(drawn)
        return [Graphics.width, Graphics.height] unless @viewport
        return [@viewport.rect.width, @viewport.rect.height] unless @world && @viewport.mf_world_full?

        screen = Layer.logical
        drawn == 1 ? screen.dup : [(screen[0] / drawn).ceil, (screen[1] / drawn).ceil]
      end

      # Sizes the rings for a factor and a view, with the tile and the shadow at the factor.
      #
      # @param factor [Numeric] The factor the tiles are drawn at.
      # @param view [Array<Integer>] The view, see view_size.
      # @param drawn [Numeric] The zoom drawn at, which leaves the world beyond a map that does not
      #   loop empty unless it is 1, as the engine's tilemap repeats the map there.
      def resize(factor, view, drawn)
        @factor = factor
        @view = view
        @blank_outside = drawn != 1
        @tile = Layer.real(TILE, @factor)
        @columns = (@view[0] + TILE - 1) / TILE + 1 + 2 * MARGIN
        @rows = (@view[1] + TILE - 1) / TILE + 1 + 2 * MARGIN
        @rings.each { |ring| ring.resize(@columns * @tile, @rows * @tile) }
        @shadow.dispose if @shadow && !@shadow.disposed?
        side = Layer.real(HALF, @factor)
        @shadow = Layer.plain { Bitmap.new(side, side) }
        @shadow.fill_rect(0, 0, side, side, Color.new(*SHADOW_COLOR))
        Screen.log("sized a tilemap for map #{@map_id.inspect} of #{@map_data.xsize}x#{@map_data.ysize} tiles: " \
                       "view #{@view.join('x')}, factor #{@factor}, rings of #{@columns}x#{@rows} tiles " \
                       "(#{@columns * @tile}x#{@rows * @tile} pixels)")
        redraw
      end

      # Tells the view's origin along an axis run on across a looping map's seam, where the game's
      # jumps back by the map's size, so crossing it draws only the tiles that come into view.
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

      # Clears the counts of what the tilemap drew on its map.
      def forget_counts
        @full_draws = 0
        @missing_sheets = Hash.new(0)
        @blank_ids = {}
      end

      # Logs what the tilemap drew on its map, summed: every tile drawn anew, tiles skipped for a
      # missing or freed sheet, and tile ids drawn as nothing; then clears the counts.
      def report_map
        return forget_counts unless @map_data && (@full_draws > 0 || !@missing_sheets.empty? || !@blank_ids.empty?)

        parts = ["drew every tile in view #{@full_draws} times"]
        unless @missing_sheets.empty?
          parts << "skipped tiles of missing or freed sheets, by sheet: #{@missing_sheets.inspect}"
        end
        unless @blank_ids.empty?
          parts << "drew #{@blank_ids.size} tile ids as nothing: #{@blank_ids.keys.sort.first(10).join(', ')}"
        end
        Screen.log("map #{@map_id.inspect}: #{parts.join('; ')}")
        forget_counts
      end

      # Tells where an axis of the view starts: the first tile the rings hold and its place on the
      # canvas, so a tile lies where the factor puts its pixel of the game, as it puts the characters'.
      #
      # @param origin [Numeric] The view's left or top on the map, in the game's pixels.
      # @return [Array<Integer>] The first tile and its left or top on the canvas.
      def axis(origin)
        origin = origin.to_i
        shift = (-origin) % TILE
        first = (origin + shift) / TILE - 1 - MARGIN
        [first, (shift * @factor).round - (1 + MARGIN) * @tile]
      end

      # Tells the torus' two parts along an axis.
      #
      # @param first [Integer] The first tile the rings hold.
      # @param count [Integer] The rings' tiles along the axis.
      # @param start [Integer] Where the first tile lies on the canvas.
      # @param stretch [Numeric] How much bigger the rings show than drawn.
      # @return [Array<Array>] Each part's [start on the torus, length, start on the canvas].
      def parts(first, count, start, stretch = 1)
        at = first % count
        length = (count - at) * @tile
        return [[at * @tile, length, start], [0, at * @tile, start + length]] if stretch == 1

        [[at * @tile, length, (start * stretch).round], [0, at * @tile, ((start + length) * stretch).round]]
      end

      # Draws every tile the rings hold.
      def draw_all
        @full = false
        @full_draws += 1
        @written.clear
        @slow.clear
        @rings.each(&:clear)
        @window[0].upto(@window[0] + @columns - 1) do |column|
          @window[1].upto(@window[1] + @rows - 1) { |row| draw_tile_square(column, row) }
        end
      end

      # Draws the tiles that came into view since the view held another window.
      #
      # @param old [Array<Integer>] The first column and row it held.
      def draw_strips(old)
        columns = (@window[0]...(@window[0] + @columns)).to_a - (old[0]...(old[0] + @columns)).to_a
        rows = (@window[1]...(@window[1] + @rows)).to_a - (old[1]...(old[1] + @rows)).to_a
        columns.each do |column|
          @window[1].upto(@window[1] + @rows - 1) { |row| draw_tile_square(column, row) }
        end
        kept = (@window[0]...(@window[0] + @columns)).to_a - columns
        rows.each { |row| kept.each { |column| draw_tile_square(column, row) } }
      end

      # Draws the tiles written in place in the map's tiles or flashes, and the tile under each, which
      # a counter reaches into.
      def draw_written
        return if @written.empty?

        width = @map_data.xsize
        height = @map_data.ysize
        written = @written.uniq
        @written.clear
        @window[0].upto(@window[0] + @columns - 1) do |column|
          @window[1].upto(@window[1] + @rows - 1) do |row|
            x = column % width
            y = row % height
            above = (row - 1) % height
            draw_tile_square(column, row) if written.any? { |each_x, each_y| each_x == x && (each_y == y || each_y == above) }
          end
        end
      end

      # Draws a square of the view as the engine stacks it: two layers, the shadow, the counter fronts
      # reaching in, the third layer and the flash; water drawn first goes on the water's rings.
      #
      # @param column [Integer] The view's tile column, which the map loops.
      # @param row [Integer] Its row.
      def draw_tile_square(column, row)
        data = @map_data
        width = data.xsize
        height = data.ysize
        x = column % width
        y = row % height
        above = (row - 1) % height
        left = (column % @columns) * @tile
        top = (row % @rows) * @tile
        @rings.each { |ring| ring.clear_square(left, top, @tile) }
        key = (row % @rows) * @columns + column % @columns
        if @blank_outside && beyond?(column, row, width, height)
          @slow.delete(key)
          return
        end

        layers = [data.zsize, TILE_LAYERS].min
        tiles = Array.new(TILE_LAYERS) { |z| z < layers ? tile(data[x, y, z]) : nil }
        water = water_layers(tiles)
        moving = false
        TILE_LAYERS.times do |z|
          if z == SHADOW_AFTER + 1
            draw_shadow(data[x, y, SHADOW_LAYER] & SHADOW_BITS, left, top) if data.zsize > SHADOW_LAYER
            [z, layers].min.times do |under|
              break if @blank_outside && beyond?(column, row - 1, width, height)

              reaching = front(tile(data[x, above, under]))
              draw_front(@ground.bitmap!, reaching, left, top) if reaching
            end
          end
          info = tiles[z]
          if info && z < water
            WATER_RINGS.times { |frame| draw_tile(@water[frame].bitmap!, info, left, top, frame, 0) }
          elsif info
            draw_tile((info.star ? @above : @ground).bitmap!, info, left, top, @water_frame, @fall_frame)
            moving ||= !info.animation.nil?
          end
        end
        draw_flash(x, y, left, top) if @flash_data
        if moving
          @slow[key] = [column, row]
        else
          @slow.delete(key)
        end
      end

      # Tells whether a square of the view lies beyond the edge of a map that does not loop that way.
      #
      # @param column [Integer] The view's tile column.
      # @param row [Integer] Its row.
      # @param width [Integer] The map's width in tiles.
      # @param height [Integer] Its height.
      # @return [Boolean] Whether it does.
      def beyond?(column, row, width, height)
        (!@loops[0] && (column < 0 || column >= width)) || (!@loops[1] && (row < 0 || row >= height))
      end

      # Tells how many layers from the bottom go on the water's rings: those under the shadow that hold
      # water or nothing.
      #
      # @param tiles [Array<TileShapes::Tile, nil>] The square's tiles by layer.
      # @return [Integer] The layers.
      def water_layers(tiles)
        count = 0
        (SHADOW_AFTER + 1).times do |z|
          info = tiles[z]
          break if info && info.animation != :water

          count = z + 1 if info
        end
        count
      end

      # Tells how a tile draws, from the cache.
      #
      # @param id [Integer, nil] The tile id.
      # @return [TileShapes::Tile, nil] How it draws, nil for nothing.
      def tile(id)
        return nil if id.nil? || id <= 0 || id >= TILE_IDS

        found = @tiles[id]
        found = @tiles[id] = TileShapes.tile(id, @flags ? @flags[id].to_i : 0) || false if found.nil?
        @blank_ids[id] = true unless found
        found || nil
      end

      # Tells whether a tile reaches into the tile below, as a counter's front does.
      #
      # @param info [TileShapes::Tile, nil] The tile.
      # @return [TileShapes::Tile, nil] The tile if it does.
      def front(info)
        info && info.pieces.any? { |piece| piece[5] + piece[3] > TILE } ? info : nil
      end

      # Draws a tile into a square of a ring, cut to the square.
      #
      # @param bitmap [Bitmap] The ring's picture.
      # @param info [TileShapes::Tile] The tile.
      # @param left [Integer] The square's left on the ring.
      # @param top [Integer] Its top.
      # @param water_frame [Integer] The water's frame.
      # @param fall_frame [Integer] The waterfalls' frame.
      def draw_tile(bitmap, info, left, top, water_frame, fall_frame)
        sheet = @bitmaps[info.sheet]
        return @missing_sheets[info.sheet] += 1 unless sheet && !sheet.disposed?

        shift_x = info.animation == :water ? water_frame * WATER_SHIFT : 0
        shift_y = info.animation == :fall ? fall_frame * FALL_SHIFT : 0
        info.pieces.each do |source_x, source_y, width, height, x, y|
          height = TILE - y if y + height > TILE
          blit(bitmap, sheet, source_x + shift_x, source_y + shift_y, width, height, left, top, x, y)
        end
      end

      # Draws the part of a counter's front that reaches into the square below it.
      #
      # @param bitmap [Bitmap] The ring's picture.
      # @param info [TileShapes::Tile] The counter above.
      # @param left [Integer] The square's left on the ring.
      # @param top [Integer] Its top.
      def draw_front(bitmap, info, left, top)
        sheet = @bitmaps[info.sheet]
        return @missing_sheets[info.sheet] += 1 unless sheet && !sheet.disposed?

        info.pieces.each do |source_x, source_y, width, height, x, y|
          next unless y + height > TILE

          inside = TILE - y
          blit(bitmap, sheet, source_x, source_y + inside, width, height - inside, left, top, x, 0)
        end
      end

      # Draws the shadowed quarters of a square.
      #
      # @param bits [Integer] The quarters, bit 1 top left, 2 top right, 4 bottom left, 8 bottom right.
      # @param left [Integer] The square's left on the ring.
      # @param top [Integer] Its top.
      def draw_shadow(bits, left, top)
        return if bits == 0

        bitmap = @ground.bitmap!
        TileShapes::QUARTERS.each_with_index do |(column, row), quarter|
          next if bits[quarter] == 0

          bitmap.mf_native_blt(left + Layer.real(column * HALF, @factor), top + Layer.real(row * HALF, @factor),
                                       @shadow, @shadow.rect)
        end
      end

      # Draws a square's flash color, 4 bits each of red, green and blue.
      #
      # @param x [Integer] The map's column.
      # @param y [Integer] Its row.
      # @param left [Integer] The square's left on the ring.
      # @param top [Integer] Its top.
      def draw_flash(x, y, left, top)
        value = @flash_data[x % @flash_data.xsize, y % [@flash_data.ysize, 1].max].to_i
        return if value == 0

        parts = [2, 1, 0].map { |shift| ((value >> (shift * FLASH_BITS)) & FLASH_MAX) * 255 / FLASH_MAX }
        @flash.bitmap!.mf_native_fill_rect(left, top, @tile, @tile, Color.new(*parts))
      end

      # Copies a piece of a sheet into a square of a ring at the factor, by the piece's edges, so the
      # pieces of a tile meet without gaps.
      #
      # @param bitmap [Bitmap] The ring's picture.
      # @param sheet [Bitmap] The sheet.
      # @param source_x [Integer] The piece's left on the sheet.
      # @param source_y [Integer] Its top.
      # @param width [Integer] Its width.
      # @param height [Integer] Its height.
      # @param left [Integer] The square's left on the ring.
      # @param top [Integer] Its top.
      # @param x [Integer] Where the piece goes in the tile, in the game's pixels.
      # @param y [Integer] Its top in the tile.
      def blit(bitmap, sheet, source_x, source_y, width, height, left, top, x, y)
        scale = sheet.mf_scale_value
        if scale == 1
          @source.set(source_x, source_y, width, height)
        else
          @source.set(*Layer.box(source_x, source_y, width, height, scale))
        end
        if @factor == 1 && scale == 1
          bitmap.mf_native_blt(left + x, top + y, sheet, @source)
        else
          x0, y0, real_width, real_height = Layer.box(x, y, width, height, @factor)
          @target.set(left + x0, top + y0, real_width, real_height)
          bitmap.mf_native_stretch_blt(@target, sheet, @source)
        end
      end
    end
  end
end
