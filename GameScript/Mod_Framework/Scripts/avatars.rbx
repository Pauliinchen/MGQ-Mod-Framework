#----------------------------------------------------------------
#  avatars.rbx
#
#  Changelog:
#      Paulinchen  2026-12-26: Drew a face in a square as one average of its pixels at its real pixels, whichever part draws it first
#      Paulinchen  2026-12-23: Drew a pin's point long and narrow, pointing any way, such as toward a character
#                            - Drew a picture at whole real pixels per pixel with :sampling => :pixel, its visible part whole in its shape
#                            - Drew a map pin's round head alone with :point => :none
#                            - Drew an avatar as a map pin with :shape => :pin, its picture in the round head and its point toward :point
#                            - Cut a round picture by the canvas' circle rows, which its plate takes too
#                            - Drew a round plate through the shared disc at every scale
#      Paulinchen  2026-12-22: Filled a round plate above scale 1 at the real pixels with soft edges
#      Paulinchen  2026-11-09: Kept the picture scaled at any factor with the part that draws it, by the picture's name
#                            - Scaled the picture to its square at any factor with :auto_scale, its pixels sharp or smooth, the square following the width it gets
#                            - Showed a face from a face file in a hue, and shrank a face in a square in one smooth stretch
#                            - Drew an avatar's plate in its background, none for false
#      Paulinchen  2026-11-08: Showed the plate alone for a picture file the game does not have
#                            - Drew an avatar into any box of a canvas, so a list cell draws one too
#                            - Showed the map sprite of a character known by its sprite alone
#      Paulinchen  2026-11-07: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # A character's picture in a square of :side pixels, as MudBlazor's avatar: the face (:image
      # => :face) or the map sprite standing and facing down (:sprite), on a plate in the theme's
      # well color, cut to a circle (:shape => :circle) or a square (:box). A face fills the square, in
      # its :hue; a sprite scales by whole steps so its pixels stay sharp and stands on the plate's
      # middle. :shape => :pin draws it as a map pin: a round head in the frame every part has, holding
      # the picture, with a point toward :point (:top, :right, :bottom or :left), its head alone with
      # :none. With :auto_scale its square follows the width it gets in C#'s tree and the picture
      # fills it at any factor, its pixels as :sampling tells (Scaled); :sampling => :pixel instead
      # draws it at the most whole real pixels per pixel at which its visible part fits the shape. A
      # character without the picture
      # asked for, such as one known by the sprite alone asked for its face or one whose picture file
      # the game does not have, shows the plate alone.
      class Avatar < Component
        include StateBlind

        # The component's kind in C#'s tree.
        KIND = "picture"

        # The pictures it shows of a character.
        IMAGES = [:face, :sprite]

        # The shapes it is cut to.
        SHAPES = [:circle, :box, :pin]

        # The ways a pin's point points, by the side it points to; any other point, such as :none,
        # draws the head alone.
        POINTS = { :top => [0, -1], :right => [1, 0], :bottom => [0, 1], :left => [-1, 0] }

        # The way of a pin without a point.
        NO_WAY = [0, 0].freeze

        # Pixels a pin's point reaches past its head.
        PIN_TIP = 13

        # The radians to either side of a pin's point where its sides leave the head's edge, so they
        # leave the picture's edge about 24 degrees to either side.
        PIN_SPREAD = 20 * Math::PI / 180

        # Pixels a pin's picture keeps inside its head's outer edge, so its rows cut to whole pixels
        # never reach past the frame.
        PIN_INSET = 1

        # The scaling that draws a picture at the most whole real pixels per pixel at which its visible
        # part fits its shape, shrunk area-averaged where it does not fit even at one.
        PIXEL = :pixel

        # A character known only by their map sprite, such as another player's leader.
        SpriteOnly = Struct.new(:character_name, :character_index)

        # A character known only by a face in a face file, such as a speaker of a battle line.
        FaceOnly = Struct.new(:face_name, :face_index)

        # Tells the defaults of the options: no character, a face in its own colors in a circle of 48
        # pixels.
        #
        # @return [Hash] The defaults.
        def self.defaults
          super.merge(:actor => nil, :image => :face, :shape => :circle, :side => 48, :hue => 0, :auto_scale => false, :sampling => nil, :point => :bottom)
        end

        # Tells which properties of C#'s tree each option sets: its side measures anew, and
        # :auto_scale keeps it square.
        #
        # @return [Hash{Symbol => Array<String>}] The properties by option.
        def self.node_keys
          super.merge(:side => ["measured"], :auto_scale => ["aspect"])
        end

        options :actor, :image, :shape, :side, :hue, :auto_scale, :sampling, :point

        # Tells how the pixels of a picture scaled to its square at any factor scale: as given, else
        # sharp for a sprite and smooth for a face.
        #
        # @param image [Symbol] :face or :sprite.
        # @param given [Symbol, nil] The sampling asked for, nil for the default.
        # @return [Symbol] :sharp or :smooth.
        def self.sampling_for(image, given)
          return UI.choice(given, Scaled::SAMPLINGS, :smooth, "sampling").to_sym unless given.nil?

          image.to_s == "sprite" ? :sharp : :smooth
        end

        # Tells the spans of each row of a shape in a square: the whole row for a box, the part
        # inside the circle for a circle.
        #
        # @param shape [Symbol] :circle or :box.
        # @param side [Integer] The square's side.
        # @return [Array<Array<Integer>>] Each row's left and width.
        def self.rows(shape, side)
          shape == :circle ? Canvas.circle_rows(side) : Array.new(side) { [0, side] }
        end

        # Draws a character's avatar in the middle of a box: its plate in its shape, a square of the
        # box's shorter side, and over it the character's picture cut to that shape. With a sampling the
        # picture fills the square at any factor, as a face in a square always does. A pin's head lies
        # at the box's end away from its point (pin_square).
        #
        # @param canvas [Canvas] Where it draws.
        # @param box [Array<Integer>] The box's left, top, width and height.
        # @param actor [Object, nil] The character: anything with a map sprite or a face, or both.
        # @param image [Symbol] :face or :sprite.
        # @param shape [Symbol] :circle, :box, or :pin for a map pin (paint_pin).
        # @param plate [Object] The plate's color, see Canvas#color; nil or false for none; a pin's is
        #   the theme's back.
        # @param hue [Integer] The hue a face draws in, 0 for its own colors.
        # @param sampling [Symbol, nil] :sharp or :smooth to scale the picture at any factor, PIXEL
        #   for whole real pixels per pixel (paint_pixels), nil to scale a sprite by whole steps.
        # @param copies [Scaled::Copies, nil] Where the part that draws it keeps the picture scaled;
        #   needed with a sampling and for a face in a square.
        # @param point [Symbol] The side a pin's point points to, one of POINTS, :none for none.
        def self.paint(canvas, box, actor, image, shape, plate = :well, hue = 0, sampling = nil, copies = nil, point = :bottom)
          x, y, width, height = box
          shape = UI.choice(shape, SHAPES, :circle, "shape").to_sym
          if shape == :pin
            square = pin_square(box, point)
            return square[2] > 0 ? paint_pin(canvas, square, point, actor, image, hue, sampling, copies) : nil
          end

          side = [width, height].min
          return if side <= 0

          left = x + (width - side) / 2
          top = y + (height - side) / 2
          rows = Avatar.rows(shape, side)
          if plate && shape == :circle
            canvas.disc(left + side / 2.0, top + side / 2.0, side / 2.0, plate)
          elsif plate
            canvas.spans(left, top, rows.map { |span| [span] }, plate)
          end
          sprite = UI.choice(image, IMAGES, :face, "image").to_sym == :sprite
          found = picture(actor, sprite, hue)
          return unless found

          name = Scaled.name_of(UI.actor(actor), sprite ? :figure : :face, hue)
          return if sampling == PIXEL && paint_pixels(canvas, found, shape, [left, top, side], copies, name)

          sampling = nil if sampling == PIXEL
          if shape == :box
            sampling ||= :smooth unless sprite
            return if sampling && copies && paint_square(canvas, found, [left, top, side], copies, name, sampling)
          else
            scaled = sampling && copies && copies.picture(name, found, [side, side], :contain, sampling)
            return paint_scaled(canvas, scaled, rows, [left, top, side]) if scaled
          end

          draw_rows(canvas, found[0], found[1], spot(found, side), rows, left, top)
        end

        # Draws the picture's visible part at the most whole real pixels per pixel at which it fits the
        # shape (pixel_factor), on the square's middle, the plate around it; one too big even at one
        # real pixel per pixel shrinks to fit, area-averaged.
        #
        # @param canvas [Canvas] Where it draws.
        # @param found [Array] The sheet and the visible part of it.
        # @param shape [Symbol] :circle or :box.
        # @param square [Array<Integer>] The square's left, top and side on the canvas.
        # @param copies [Scaled::Copies, nil] Where the picture scaled is kept.
        # @param name [Array] What names the picture, see Scaled.name_of.
        # @return [Boolean] Whether it drew; false where it needs a scaled copy the DLL does not plan.
        def self.paint_pixels(canvas, found, shape, square, copies, name)
          left, top, side = square
          sheet, part = found
          factor = pixel_factor(part.width, part.height, side * canvas.real_scale, shape)
          x = left + side / 2.0
          y = top + side / 2.0
          if factor == 1
            canvas.real_picture(sheet, x, y, part)
            return true
          end

          size = [[(part.width * factor).round, 1].max, [(part.height * factor).round, 1].max]
          copy = copies && Screen::Layer.plain { copies.picture(name, found, size, :fill, factor > 1 ? :sharp : :smooth) }
          return false unless copy

          canvas.real_picture(copy, x, y)
          true
        end

        # Tells the real pixels each pixel of a picture takes so that it fits a shape: the most whole
        # number at which it does, else the fraction at which it just does; in a circle its corners
        # stay inside.
        #
        # @param width [Integer] The picture's width.
        # @param height [Integer] Its height.
        # @param room [Numeric] The shape's side in real pixels.
        # @param shape [Symbol] :circle or :box.
        # @return [Numeric] The real pixels per pixel.
        def self.pixel_factor(width, height, room, shape)
          reach = shape == :box ? [width, height].max : Math.sqrt(width * width + height * height)
          fitting = room / reach.to_f
          fitting >= 1 ? fitting.floor : fitting
        end

        # Draws the picture whole in a square, scaled once to the square's real pixels and copied pixel
        # by pixel.
        #
        # @param canvas [Canvas] Where it draws.
        # @param found [Array] The sheet and the part of it.
        # @param square [Array<Integer>] The square's left, top and side on the canvas.
        # @param copies [Scaled::Copies] Where the picture scaled is kept.
        # @param name [Array] What names the picture, see Scaled.name_of.
        # @param sampling [Symbol] :sharp or :smooth.
        # @return [Boolean] Whether it drew; false where the DLL plans no scaling.
        def self.paint_square(canvas, found, square, copies, name, sampling)
          left, top, side = square
          room = canvas.real_room(left, top, side, side)
          copy = Screen::Layer.plain { copies.picture(name, found, room, :contain, sampling) }
          return false unless copy

          canvas.boxed_picture(copy, left, top, side, side)
          true
        end

        # Draws the picture scaled to fill the circle's square at any factor, standing on its middle,
        # row by row.
        #
        # @param canvas [Canvas] Where it draws.
        # @param scaled [Bitmap] The picture scaled.
        # @param rows [Array<Array<Integer>>] The shape's span of each row.
        # @param square [Array<Integer>] The square's left, top and side on the canvas.
        def self.paint_scaled(canvas, scaled, rows, square)
          left, top, side = square
          drawn = [(side - scaled.width) / 2, (side - scaled.height) / 2, scaled.width, scaled.height]
          draw_rows(canvas, scaled, scaled.rect, drawn, rows, left, top)
        end

        # Finds a character's picture: the face sheet and the face, or the sprite sheet and the
        # standing figure.
        #
        # A sprite another player's game names may be a mod's that this game does not have.
        #
        # @param actor [Object, Integer, nil] The character, or an actor's id.
        # @param sprite [Boolean] Whether the map sprite shows, else the face.
        # @param hue [Integer] The hue a face draws in.
        # @return [Array, nil] The sheet and the part of it; nil without a character or a picture,
        #   and for a picture file the game does not have, which is logged once per file.
        def self.picture(actor, sprite, hue)
          actor = UI.actor(actor)
          return nil unless actor

          begin
            return Figure.of(actor) if sprite

            actor.respond_to?(:face_name) ? Picture.face(actor, hue) : nil
          rescue Errno::ENOENT
            file = sprite ? "Graphics/Characters/#{actor.character_name}" : "Graphics/Faces/#{actor.face_name}"
            Tree.log_once([:avatar_file, file], "the avatar picture #{file} is not in the game; the avatar shows its plate alone")
            nil
          end
        end

        # Tells where the picture draws in the square: a face over all of it, a sprite scaled by
        # whole steps, standing on the middle.
        #
        # @param found [Array] The sheet and the part of it.
        # @param side [Integer] The square's side.
        # @return [Array<Integer>] Its left, top, width and height in the square.
        def self.spot(found, side)
          part = found[1]
          return [0, 0, side, side] if part.width == part.height

          factor = [side / part.width.to_f, side / part.height.to_f].min
          factor = factor.floor if factor >= 1
          width = (part.width * factor).round
          height = (part.height * factor).round
          [(side - width) / 2, (side - height) / 2, width, height]
        end

        # Draws the picture row by row, each row cut to the shape's span there.
        #
        # @param canvas [Canvas] Where it draws.
        # @param sheet [Bitmap] The picture's sheet.
        # @param part [Rect] The part of the sheet.
        # @param drawn [Array<Integer>] Where the picture draws in the square, as spot tells it.
        # @param rows [Array<Array<Integer>>] The shape's span of each row.
        # @param left [Integer] The square's left on the canvas.
        # @param top [Integer] Its top.
        def self.draw_rows(canvas, sheet, part, drawn, rows, left, top)
          x, y, width, height = drawn
          across = part.width / width.to_f
          down = part.height / height.to_f
          (y...(y + height)).each do |row|
            span_left, span_width = rows[row]
            from = [span_left, x].max
            to = [span_left + span_width, x + width].min
            next if to <= from

            cut = Rect.new(part.x + ((from - x) * across).floor, part.y + ((row - y) * down).floor, [((to - from) * across).round, 1].max, [down.round, 1].max)
            canvas.picture(sheet, left + from, top + row, to - from, 1, cut)
          end
        end

        # Tells the square of a pin's head in a box: as wide as the box leaves beside its point, in the
        # middle across the point's way and at the end away from it; in the middle without a point.
        #
        # @param box [Array<Integer>] The box's left, top, width and height.
        # @param point [Symbol] The side its point points to, one of POINTS, :none for none.
        # @return [Array<Integer>] The head's left, top and side.
        def self.pin_square(box, point)
          x, y, width, height = box
          way = Avatar.way_of(point)
          side = [width - way[0].abs * PIN_TIP, height - way[1].abs * PIN_TIP].min
          [x + head_start(way[0], width - side), y + head_start(way[1], height - side), side]
        end

        # Tells the way a pin's point points, across and down: NO_WAY without a point.
        #
        # @param point [Symbol] The side it points to, one of POINTS, :none for none.
        # @return [Array<Integer>] -1, 0 or 1 across and down.
        def self.way_of(point)
          POINTS[point] || NO_WAY
        end

        # Tells where a pin's head starts along one axis of its box: at the far end from a point that
        # way, in the middle across it.
        #
        # @param way [Integer] The point's way on the axis: -1, 0 or 1.
        # @param spare [Integer] The pixels the box has beside the head on the axis.
        # @return [Integer] The pixels from the box's start.
        def self.head_start(way, spare)
          way < 0 ? spare : (way > 0 ? 0 : spare / 2)
        end

        # Draws a character's avatar as a map pin whose round head fills a square: the picture on its
        # plate in the theme's back, cut to a circle PIN_INSET inside the head's edge, then the head
        # and its point of a piece in the frame every part has (Canvas.teardrop), or the head alone
        # without a point, filled in the theme's back but for a round hole inside the picture's edge,
        # so the frame is drawn once and the picture meets it and the point's fill with a soft edge.
        #
        # @remarks The hole keeps half a pixel inside the picture, which its whole-pixel rows reach
        #   to at least.
        #
        # @param canvas [Canvas] Where it draws.
        # @param square [Array<Integer>] The head's square: its left, top and side.
        # @param point [Symbol, Array<Numeric>] The side its point points to, one of POINTS, or the way
        #   it points across and down, such as toward a character; :none for none.
        # @param actor [Object, nil] The character, see paint.
        # @param image [Symbol] :face or :sprite.
        # @param hue [Integer] The hue a face draws in, 0 for its own colors.
        # @param sampling [Symbol, nil] :sharp or :smooth, see paint.
        # @param copies [Scaled::Copies, nil] Where the picture scaled at any factor is kept, see paint.
        def self.paint_pin(canvas, square, point, actor, image, hue = 0, sampling = nil, copies = nil)
          left, top, side = square
          radius = side / 2.0
          x = left + radius
          y = top + radius
          way = point.is_a?(Array) ? point : POINTS[point]
          way = nil if way && way[0] == 0 && way[1] == 0
          steps = canvas.quarter_steps(radius)
          deep = Style.frame_width(canvas.palette) * canvas.line_px
          inner = side - 2 * PIN_INSET
          paint(canvas, [left + PIN_INSET, top + PIN_INSET, inner, inner], actor, image, :circle, :back, hue, sampling, copies)
          hole = Canvas.round_corners(x, y, [radius - deep, inner / 2.0 - 0.5].min, 4 * steps)
          canvas.framed_polygon(:back, hole) { |inset| way ? Canvas.teardrop(x, y, radius, way, radius + PIN_TIP, PIN_SPREAD, inset, steps) : Canvas.round_corners(x, y, radius - inset, 4 * steps) }
        end

        private_class_method :paint_pixels, :pixel_factor, :paint_square, :paint_scaled, :picture, :spot, :draw_rows, :head_start

        # Tells its size: a square of its side, a pin's point past it toward :point.
        #
        # @return [Array<Integer>] Its width and height.
        def measure
          side = UI.whole(@options[:side])
          return [side, side] unless pin?

          way = Avatar.way_of(@options[:point])
          [side + way[0].abs * PIN_TIP, side + way[1].abs * PIN_TIP]
        end

        # Draws its plate in its shape, in its background, the theme's well by default, and over it the
        # character's picture cut to that shape, with :auto_scale filling it at any factor; a pin's head
        # at the end away from its point.
        #
        # @param canvas [Canvas] Where it draws.
        def draw(canvas)
          sampling = @options[:auto_scale] ? Avatar.sampling_for(@options[:image], @options[:sampling]) : (@options[:sampling] == PIXEL ? PIXEL : nil)
          @copies ||= Scaled::Copies.new(true)
          Avatar.paint(canvas, [0, 0, canvas.width, canvas.height], @options[:actor], @options[:image], @options[:shape], plate_color, @options[:hue].to_i, sampling, @copies,
                       @options[:point])
        end

        # Frees its pictures and its scaled copy.
        def release_surfaces
          super
          @copies.dispose if @copies
        end

        # Tells the properties of C#'s tree: with :auto_scale it keeps square.
        #
        # @return [Hash{String => Object}] The properties.
        def node_props
          props = super
          props["aspect"] = @options[:auto_scale] ? true : false
          props
        end

        private

        # Tells whether it draws as a map pin.
        #
        # @return [Boolean] Whether it does.
        def pin?
          @options[:shape].to_s == "pin"
        end

        # Tells its plate's color: its background's, the theme's back for :theme, the theme's well
        # without a background; false for none.
        #
        # @return [Object] The color.
        def plate_color
          plate = @options[:background]
          plate = plate[:color] if plate.is_a?(Hash)
          return :well if plate.nil?

          plate == :theme ? :back : plate
        end

        # Tells that it draws its background itself, as its plate in its shape.
        #
        # @return [Boolean] Always true.
        def own_back?
          true
        end
      end
    end
  end
end
