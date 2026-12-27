#----------------------------------------------------------------
#  goal_mark.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # The mark on the goal of a click walk: four corner brackets round the tile clicked, or round the
      # tile of the character clicked, which they follow. The corners slide in from outside the tile,
      # then breathe, and fade out once the walk ends; with the player's Animations off they stand
      # still. MapWalk shows it as a click walk starts and lets it go as that walk ends.
      #
      # Its sprite lies in the world's space, so it takes the map's scroll, shake, tone and zoom.
      class GoalMark
        # The side of a map tile.
        TILE = Screen::Tilemap::TILE

        # The length and the thickness of a bracket's arms.
        ARM, LINE = 7, 2

        # The pixels outside the tile's edge the corners slide in from.
        SLIDE = 4

        # The frames of a breath, the corners a pixel out for its second half.
        BREATH = 48

        # The room a picture of the mark keeps round the tile.
        MARGIN = SLIDE + Style::OUTLINE_REACH

        # The side of a picture of the mark.
        SIDE = TILE + 2 * MARGIN

        # How far below the tile's top its sprite stands.
        #
        # @remarks The engine stacks sprites of one depth by their y: this lies below the ground's 0 and
        #   above the feet of an event on the floor of the tile, at the smallest map zoom too.
        FOOT = TILE - 8

        # Makes a mark that does not show yet.
        #
        # @param target [Array<Integer>, Game_Character] The tile [x, y], or the character it follows.
        def initialize(target)
          @target = target
          @map = $game_map.map_id
          @age = 0
          @still = !Animations.on?
          @slide = @still ? [] : slide_steps(Theme.frames(:slide))
        end

        # Shows it on the map; without the map's viewport it shows nowhere.
        def show
          return Screen::Layer.in_space(false) { show } if Screen::Layer.ui?

          @viewport = Game.map_viewport
          return unless @viewport

          @sprite = Sprite.new(@viewport)
          ViewportSprites.add(@viewport, self)
          @sprite.z = Screen::Tilemap::GROUND_Z
          draw
          @sprite.ox = MARGIN
          @sprite.oy = MARGIN + FOOT
          show_corners(corners_out)
          place
        end

        # Moves it on by a frame. Called before every frame is drawn.
        #
        # @return [Boolean] Whether it still shows.
        def frame
          return Screen::Layer.in_space(false) { frame } if Screen::Layer.ui?
          return free if @sprite.nil? || @sprite.disposed? || $game_map.map_id != @map
          return free if @fading && !fade

          draw if outdated?
          show_corners(corners_out)
          place
          @age += 1
          true
        end

        # Has it fade out, or go at once with the player's Animations off.
        def leave
          return if @fading
          return free if @still

          @fade = @fading = Theme.frames(:fade)
        end

        # Frees its sprite and picture.
        #
        # @return [Boolean] Always false: it no longer shows.
        def free
          ViewportSprites.remove(@viewport, self)
          @sprite.dispose if @sprite && !@sprite.disposed?
          @picture.dispose if @picture && !@picture.disposed?
          @viewport = @sprite = @picture = nil
          false
        end

        # Frees it while the viewport it lies on is about to be freed.
        def leave_viewport
          free
        end

        private

        # Works out how far outside the tile's edge the corners stand in each frame of the slide.
        #
        # @param frames [Integer] The slide's frames.
        # @return [Array<Integer>] The pixels, by the frame.
        def slide_steps(frames)
          (0...frames).map { |frame| (SLIDE * (1 - Tween.ease(:ease_out, frame.to_f / frames))).round }
        end

        # Tells how far outside the tile's edge the corners stand now.
        #
        # @return [Integer] The pixels.
        def corners_out
          return 0 if @still
          return @slide[@age] if @age < @slide.size

          (@age - @slide.size) % BREATH < BREATH / 2 ? 0 : 1
        end

        # Fades it on by a frame.
        #
        # @return [Boolean] Whether it still shows.
        def fade
          @fading -= 1
          @sprite.opacity = Component::OPAQUE * @fading / @fade
          @fading > 0
        end

        # Tells whether its picture was drawn for another zoom or canvas than the map settled at.
        #
        # @return [Boolean] Whether it was.
        def outdated?
          zoom = Screen::Layer.zoom
          (zoom != @zoom || Screen::Layer.factor != @factor) && zoom == MapZoom.target
        end

        # Draws its picture at the pixels it shows at: the corners at each step of the slide, side by
        # side.
        def draw
          old = @picture
          @zoom = Screen::Layer.zoom
          @factor = Screen::Layer.factor
          @picture = Screen::Layer.in_world_pixels { Bitmap.new(SIDE * (SLIDE + 1), SIDE) }
          color = Theme.palette(nil).named(:primary)
          (0..SLIDE).each { |out| draw_corners(SIDE * out + MARGIN - out, MARGIN - out, TILE + 2 * out, color) }
          @sprite.bitmap = @picture
          @out = nil
          old.dispose if old
        end

        # Draws the four corners of a square, in the outline of the framework's texts.
        #
        # @param left [Integer] The square's left.
        # @param top [Integer] Its top.
        # @param side [Integer] Its side.
        # @param color [Color] The color.
        def draw_corners(left, top, side, color)
          arms = [left, left + side - ARM].product([top, top + side - LINE]).map { |x, y| [x, y, ARM, LINE] }
          arms += [left, left + side - LINE].product([top, top + side - ARM]).map { |x, y| [x, y, LINE, ARM] }
          reach = Style::OUTLINE_REACH
          arms.each { |x, y, width, height| @picture.fill_rect(x - reach, y - reach, width + 2 * reach, height + 2 * reach, Style::OUTLINE) }
          arms.each { |x, y, width, height| @picture.fill_rect(x, y, width, height, color) }
        end

        # Shows the corners at a distance from the tile's edge.
        #
        # @param out [Integer] The pixels outside it.
        def show_corners(out)
          return if out == @out

          @out = out
          @sprite.src_rect.set(SIDE * out, 0, SIDE, SIDE)
        end

        # Puts it on its tile, once the map scrolled or its character moved.
        def place
          map = $game_map
          tile = @target.is_a?(Array)
          x = tile ? @target[0] : @target.real_x
          y = tile ? @target[1] : @target.real_y
          return if x == @x && y == @y && map.display_x == @display_x && map.display_y == @display_y

          @x = x
          @y = y
          @display_x = map.display_x
          @display_y = map.display_y
          @sprite.x = pixels(map.adjust_x(x), @display_x)
          @sprite.y = pixels(map.adjust_y(y), @display_y) + FOOT
        end

        # Turns a place in the view into pixels, in step with the map's tiles, whose scroll is cut to
        # whole pixels.
        #
        # @param place [Numeric] The place in tiles from the view's left or top.
        # @param display [Numeric] The view's left or top on the map, in tiles.
        # @return [Integer] The pixels.
        def pixels(place, display)
          ((place + display) * TILE).round - (display * TILE).to_i
        end
      end
    end
  end
end
