#----------------------------------------------------------------
#  screen_window.rbx
#
#  Changelog:
#      Paulinchen  2026-12-26: Made a window's sprites only before the first frame that shows it
#                            - Took a window drawn with sprites off the viewport of the engine
#      Paulinchen  2026-12-25: Placed a window's sprites once before a frame shows, and only where they lie elsewhere than before
#      Paulinchen  2026-12-24: Drew the frame, the back's pattern and the cursor in pieces that meet with no gap and no overlap at every scale, also while the window moves
#                            - Kept a window whose skin cannot be painted on its own sprites without that skin, in place of handing it to the engine
#                            - Let the collector take a window the game dropped while its skin waited to be painted
#      Paulinchen  2026-12-23: Drew the back over the window's box inside its outer lines, a real pixel each
#                            - Rounded the back and the frame where the window stands once it held still, painted anew once there, its frame's sprites kept at its top
#      Paulinchen  2026-12-14: Made and showed the back and the frame of a window by the edges of its box on the canvas
#      Paulinchen  2026-12-10: Painted a window's skin only before a frame that shows it
#      Paulinchen  2026-12-03: Left places out of the back where a part draws a back of its own
#      Paulinchen  2026-11-18: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module Screen
    # A Window drawn with sprites, since the engine's own reads its windowskin at fixed 32-pixel
    # places, draws its frame at the canvas' pixels and leaves no place out of its back: the back,
    # the frame, the cursor, the contents, the arrows and the pause sign, each a sprite at the
    # window's z in that order, as the engine stacks them.
    #
    # A new skin or size paints the skin's pictures before the next frame that shows the window, so a
    # hidden window paints none until it shows, and a list of many windows, such as the save list's
    # 99 saves, paints only those in its viewport's view; until then its skin's sprites hide. Its
    # sprites are placed then too, however often the game sets its values until then, and made only
    # before the first frame that shows the window, so one a component draws in its place has none.
    class DrawnWindow
      # Where the back's square lies in the windowskin, stretched over the window, and its pattern,
      # tiled over it.
      BACK, PATTERN = [0, 0, 64, 64], [0, 64, 64, 64]

      # The lines the back keeps from the window's edge, each a real pixel above scale 1.
      BACK_INSET = 2

      # Where the frame lies in the windowskin, its corner, and the middle of a side between the
      # corners that repeats.
      FRAME, FRAME_CORNER, FRAME_TILE = [64, 0, 64, 64], 16, 32

      # The frame's pictures: the top and the bottom with their corners, the left and the right side,
      # so the frame holds no pixels for the window's inside.
      FRAME_PIECES = 4

      # Where the cursor lies in the windowskin, its border kept and its middle stretched, the
      # border, and its opacity while its window is inactive.
      CURSOR, CURSOR_BORDER, CURSOR_INACTIVE = [64, 64, 32, 32], 4, 128

      # The cursor's blink: its frames, half of them, the opacity it takes per frame, and where it
      # starts within its frames.
      CURSOR_PERIOD, CURSOR_DEPTH, CURSOR_STEP, CURSOR_PHASE = 40, 20, 8, 16

      # The pause sign's frames in the windowskin, its side, the frames each shows, and the opacity it
      # gains per frame as it shows.
      PAUSE, PAUSE_SIZE, PAUSE_FRAMES, PAUSE_FADE = [[96, 64], [112, 64], [96, 80], [112, 80]], 16, 16, 32

      # The scroll arrows in the windowskin, each [x, y, width, height], by direction.
      ARROWS = { :up => [88, 16, 16, 8], :down => [88, 40, 16, 8], :left => [80, 24, 8, 16], :right => [104, 24, 8, 16] }

      # How far an arrow keeps from its edge of the window.
      ARROW_MARGIN = 4

      # The methods of Graphics that put the screen on show, before which every drawing that shows
      # paints the skin it waits for.
      SHOWING = [:update, :transition, :fadein, :fadeout, :freeze, :snap_to_bitmap, :wait]

      # Who the hooks are registered by.
      TAG = "Mod Framework drawn windows"

      # The object ids of the open and visible drawings whose skin waits to be painted, oldest first; a
      # hidden one joins once it shows again. Ids, so the list keeps no window alive that the game let
      # go of without disposing it.
      @waiting = []

      # Places every drawing that changed and paints the skin of every one that waits and shows, before
      # each method of SHOWING, as the framework loads, so the hook runs after the mods' hooks, closest to
      # the engine's drawing.
      def self.install
        return unless defined?(::Graphics)

        SHOWING.each do |name|
          next unless ::Graphics.respond_to?(name)

          Hooks.before(::Graphics.singleton_class, name, TAG) { Mod_Framework::Screen::DrawnWindow.paint_waiting }
        end
      end

      # The object ids of the drawings that have their sprites.
      @made = {}

      # How many drawings were made, by which each counts as older or younger.
      @count = 0

      # Counts a drawing as made.
      #
      # @return [Integer] How many were made with it.
      def self.count
        @count += 1
      end

      # Notes a drawing that got its sprites and has the younger ones that stand at its height at its z
      # make theirs again as they next show.
      #
      # @remarks The engine stacks sprites of one z and one y by their age, so a window that showed later
      #   than one made after it would else come to lie over it.
      # @param drawing [DrawnWindow] The drawing.
      def self.made(drawing)
        @made.keys.each do |id|
          other = UI.living(id, self)
          next @made.delete(id) if other.nil? || other.disposed?
          next unless other.over?(drawing)

          @made.delete(id)
          other.renew
        end
        @made[drawing.object_id] = true
      end

      # Adds a drawing to those that wait to be placed or painted, once.
      #
      # @param drawing [DrawnWindow] The drawing.
      def self.wait(drawing)
        @waiting << drawing.object_id unless @waiting.include?(drawing.object_id)
      end

      # Places each waiting drawing and paints its skin where it shows; one that hid or that the
      # collector took leaves the list unpainted. Those that let go of their sprites meanwhile, see
      # made, follow at once, also when they were placed before.
      def self.paint_waiting
        waiting = []
        until @waiting.empty?
          now, @waiting = @waiting, []
          waiting -= now
          waiting.concat(now.delete_if { |id| (drawing = UI.living(id, self)).nil? || drawing.settle })
        end
        @waiting = waiting unless waiting.empty?
      end

      # The window's values, as Window's accessors read and set them.
      attr_reader :x, :y, :width, :height, :z, :ox, :oy, :padding, :padding_bottom, :opacity, :back_opacity,
                  :contents_opacity, :openness, :active, :visible, :arrows_visible, :pause, :windowskin, :contents,
                  :viewport, :cursor_rect

      # @return [Integer] How many drawings were made with it, more the younger it is.
      attr_reader :age

      # The places its back leaves out, each [x, y, width, height] in the window's pixels.
      attr_reader :holes

      # Takes over a window the engine made, which hides from then on: the values it holds become
      # this drawing's.
      #
      # @param window [Window] The window.
      def initialize(window)
        @window = window
        @ui = window.mf_ui?
        @share = window.mf_share
        (::Window::MF_VALUES - [:cursor_rect, :tone]).each { |name| instance_variable_set("@#{name}", window.send("mf_native_#{name}")) }
        cursor = window.mf_native_cursor_rect
        tone = window.mf_native_tone
        @cursor_rect = LinkedRect.new(cursor.x, cursor.y, cursor.width, cursor.height)
        @cursor_rect.owner = self
        @tone = Tone.new(tone.red, tone.green, tone.blue, tone.gray)
        @age = DrawnWindow.count
        @holes = []
        @blink = 0
        @pause_count = 0
        @disposed = false
        @frames = []
        @frame_boxes = []
        @arrows = {}
        @standing = Layer::Standing.new
        repaint
        unplace
        window.mf_native_visible = false
        # Only the sprites follow later changes of the viewport, and RGSS closes the game with a window
        # whose viewport was freed or collected.
        window.mf_native_viewport = nil
      rescue StandardError
        dispose
        raise
      end

      # Lists the sprites, back to front.
      #
      # @return [Array<Sprite>] The sprites, empty until the window first shows.
      def sprites
        ([@back] + @frames + [@cursor, @shown] + @arrows.values + [@sign]).compact
      end

      # Frees the sprites and the pictures this drawing made.
      def dispose
        return if @disposed

        @disposed = true
        free_sprites
      end

      # Tells whether another drawing's sprites lie under this one's only by their age.
      #
      # @param other [DrawnWindow] The other drawing.
      # @return [Boolean] Whether they do.
      def over?(other)
        @age > other.age && @z == other.z && @y == other.y && @viewport.equal?(other.viewport)
      end

      # Lets go of the sprites; the drawing makes them anew before the next frame that shows it, the
      # youngest from then on.
      def renew
        shown = tone
        @tone = Tone.new(shown.red, shown.green, shown.blue, shown.gray)
        free_sprites
        @listed = false
        repaint
        unplace
      end

      # Tells whether the drawing was freed.
      #
      # @return [Boolean] Whether it was.
      def disposed?
        @disposed
      end

      # Moves the cursor's blink and the pause sign on by a frame, as Window#update does.
      def update
        @blink += 1
        @pause_count += 1 if @pause
        shade_cursor if @active
        show_sign if @pause
      end

      # Moves and sizes the window at once.
      #
      # @param x [Integer] Its left.
      # @param y [Integer] Its top.
      # @param width [Integer] Its width.
      # @param height [Integer] Its height.
      def move(x, y, width, height)
        sized = width.to_i != @width || height.to_i != @height
        @x = x.to_i
        @y = y.to_i
        @width = width.to_i
        @height = height.to_i
        repaint if sized
        unplace
      end

      # The writers of the place, the offsets and the bottom's padding, kept as whole numbers.
      %w[x y ox oy padding_bottom].each { |name| class_eval("def #{name}=(value); @#{name} = value.to_i; unplace; end") }

      # The writers of the width and the height, which draw the skin anew when they change.
      %w[width height].each do |name|
        class_eval("def #{name}=(value); value = value.to_i; return if value == @#{name}; @#{name} = value; repaint; unplace; end")
      end

      # The writers of the opacities, 0 to 255.
      %w[opacity back_opacity contents_opacity].each do |name|
        class_eval("def #{name}=(value); @#{name} = [[value.to_i, 0].max, 255].min; shade; end")
      end

      # The writers of whether the window and its scroll arrows show.
      %w[visible arrows_visible].each { |name| class_eval("def #{name}=(value); @#{name} = value; unplace; end") }

      # Sets the z of every sprite.
      #
      # @param value [Integer] The z.
      def z=(value)
        @z = value.to_i
        sprites.each { |sprite| sprite.z = value }
      end

      # Sets the padding on every side, the bottom's too, as Window#padding= does.
      #
      # @param value [Integer] The padding.
      def padding=(value)
        @padding = value.to_i
        @padding_bottom = @padding
        unplace
      end

      # Sets how far the window is open; the contents show only while it is open whole.
      #
      # @param value [Integer] 0 to 255.
      def openness=(value)
        @openness = [[value.to_i, 0].max, 255].min
        unplace
      end

      # Sets whether the cursor blinks.
      #
      # @param value [Boolean] Whether it does.
      def active=(value)
        @active = value
        shade_cursor
      end

      # Shows or hides the pause sign, which fades in from its first frame.
      #
      # @param value [Boolean] Whether it shows.
      def pause=(value)
        @pause_count = 0 if value && !@pause
        @pause = value
        show_sign
      end

      # Sets the windowskin, whose parts paint before the window shows.
      #
      # @param value [Bitmap, nil] The windowskin.
      def windowskin=(value)
        @windowskin = value
        repaint
        unplace
      end

      # Sets the contents.
      #
      # @param value [Bitmap, nil] The contents.
      def contents=(value)
        @contents = value
        @shown.bitmap = value if @shown
        # The sprite shows a picture just set whole, also the one it had before.
        @places = nil
        unplace
      end

      # Puts every sprite into a viewport.
      #
      # @param value [Viewport, nil] The viewport.
      def viewport=(value)
        @viewport = value
        sprites.each { |sprite| sprite.viewport = value }
        list
      end

      # Sets the cursor's box, in the contents' pixels.
      #
      # @param rect [Rect] The box.
      def cursor_rect=(rect)
        @cursor_rect.set(rect.x, rect.y, rect.width, rect.height)
      end

      # Tells the tone of the back, which callers change in place.
      #
      # @return [Tone] The tone.
      def tone
        @back ? @back.tone : @tone
      end

      # Sets the tone of the back.
      #
      # @param value [Tone] The tone.
      def tone=(value)
        tone.set(value.red, value.green, value.blue, value.gray)
      end

      # Leaves places out of the back, where a part of the contents draws a back of its own, and
      # paints the back anew when they changed.
      #
      # @param places [Array<Array<Integer>>] Each [x, y, width, height] in the window's pixels.
      def holes=(places)
        return if places == @holes

        @holes = places
        repaint(:back)
      end

      # Draws the cursor anew once its box changed, unless the whole skin waits to be painted.
      #
      # @param _rect [LinkedRect] The cursor's box.
      def mf_rect_changed(_rect)
        begin
          draw_cursor unless @unpainted
        rescue StandardError => error
          go_without([@cursor], error)
        end
        unplace
      end

      # Draws every part anew at the factor now, the skin before the window shows.
      def redraw
        repaint
        unplace
      end

      # Tells whether the window shows: visible, open at least a little, and in its viewport's view.
      #
      # @return [Boolean] Whether it does.
      def shown?
        return false unless @visible && @openness > 0

        @viewport.nil? || @viewport.mf_shows?(@ui, @share, @x, @y, @width, @height)
      end

      # Makes the sprites of a window that first shows, places them where the window changed and paints
      # the skin when it shows, also once a window that moved held still (round_when_still), and tells
      # whether the drawing leaves the waiting list: painted and not waiting to hold still, disposed,
      # hidden until it shows again, on a viewport the game freed, or no longer listed, as a drawing
      # made at the address of a collected one that waited.
      #
      # @return [Boolean] Whether it leaves the list.
      def settle
        return true if @disposed || !@listed

        unless @viewport && Layer.freed?(@viewport)
          if @back.nil? && shown?
            make_sprites
            DrawnWindow.made(self)
          end
          if @back
            place if @unplaced && !(hidden? && @away) && places != @places
            @unplaced = false
            round_when_still
            return paint if @unpainted && shown?
          else
            @away = hidden?
          end
          return false if (@unpainted || @round_waiting) && !hidden?
        end

        @listed = false
        true
      end

      # Paints the skin's parts, the back alone when only its holes changed, and places them: rounded
      # where the window stands once it held still there, else by the window's own top left (see
      # round_to_place); a failure leaves the window without its skin (go_without).
      #
      # @return [Boolean] Whether the drawing waits no more, not even to hold still.
      def paint
        part = @unpainted
        placed = rounds? ? @standing.place : nil
        part = :skin unless placed == @placed_at
        @placed_at = placed
        @unpainted = nil
        @listed = @round_waiting
        part == :back ? draw_back : draw_skin
        draw_cursor
        place
        !@listed
      rescue StandardError => error
        go_without([@back, @cursor] + @frames, error)
        place
        !@listed
      end

      private

      # Leaves the window without parts of its skin that could not be painted: its contents, arrows
      # and pause sign show on, and its next new skin or size paints them again.
      #
      # @remarks Never the engine's window in their place: once Windows refuses the game more pictures
      #   its cursor holds none, and its ox=, oy= and padding= then close the game in RGSS301.dll.
      # @param parts [Array<Sprite>] The parts' sprites.
      # @param error [StandardError] What went wrong.
      def go_without(parts, error)
        Screen.log_once([:unpainted_skin, @window.class.name],
                        "could not paint the skin of a #{@window.class.name}, which shows without it: #{Screen.failure(error)}")
        parts.each { |sprite| drop_picture(sprite) }
      end

      # Frees the picture of one of the skin's sprites, which then shows none.
      #
      # @param sprite [Sprite] The sprite.
      def drop_picture(sprite)
        bitmap = sprite.bitmap
        sprite.bitmap = nil
        bitmap.dispose if bitmap && !bitmap.disposed?
      end

      # Has the sprites placed before the window next shows, see DrawnWindow.paint_waiting.
      def unplace
        @unplaced = true
        list
      end

      # Tells what the places of the sprites follow from, beside the skin's pictures.
      #
      # @return [Array] The window's values.
      def places
        contents = @contents && !@contents.disposed? ? @contents : nil
        [@x, @y, @width, @height, @ox, @oy, @padding, @padding_bottom, @openness, @visible, @arrows_visible, contents,
         @cursor_rect.x, @cursor_rect.y, @cursor_rect.width, @cursor_rect.height]
      end

      # Tells whether the window hides by itself, so nothing of it shows in any viewport.
      #
      # @return [Boolean] Whether it does.
      def hidden?
        !@visible || @openness <= 0
      end

      # Has the skin's parts painted before the window next shows, see DrawnWindow.paint_waiting.
      #
      # @param part [Symbol] :skin for every part, :back for the back alone.
      def repaint(part = :skin)
        @unpainted = part unless @unpainted == :skin
        @places = nil
        list
      end

      # Notes where the window stands (Layer::Standing): a shown window that leaves the place its
      # skin was rounded at paints it anew by its own top left and waits to hold still;
      # a window rounded elsewhere than it stands paints anew there.
      def round_to_place
        return unless rounds?

        placed = @standing.at(@x, @y, !@unpainted && shown?)
        return if placed == @placed_at

        @round_waiting = placed.nil?
        repaint
      end

      # Paints the skin anew where the window stands once a window that moved held still there.
      def round_when_still
        return unless @round_waiting && @standing.place

        @round_waiting = false
        repaint
      end

      # Tells whether the skin's pictures are rounded where the window stands, which only a scale
      # above or below 1 needs.
      #
      # @return [Boolean] Whether they are.
      def rounds?
        Layer.factor_of(@ui, false, @share) != 1
      end

      # Tells where a picture of the skin is rounded: where the window stands, or by the window's own
      # top left while it moves, so the skin's pictures meet either way.
      #
      # @param x [Integer] The picture's left in the window.
      # @param y [Integer] Its top.
      # @return [Array<Integer>] Its place.
      def rounded_at(x, y)
        left, top = @placed_at || [0, 0]
        [left + x, top + y]
      end

      # Puts the drawing on the waiting list while it waits to be placed, its skin waits, or it waits to
      # hold still, and it is open and visible or was as it was placed last.
      def list
        return if @listed || !(@unplaced || @unpainted || @round_waiting) || (hidden? && @away)

        @listed = true
        DrawnWindow.wait(self)
      end

      # Frees the sprites and the pictures made for them.
      def free_sprites
        ([@back, @cursor] + @frames).compact.each { |sprite| drop_picture(sprite) }
        sprites.each { |sprite| sprite.dispose }
        @back = @cursor = @shown = @sign = nil
        @frames = []
        @arrows = {}
      end

      # Makes the sprites in the order the engine stacks the window's parts, in the window's space,
      # with the values the window has by now, then puts them into its viewport, whose space they do
      # not take.
      def make_sprites
        Layer.in_space_of(@window) do
          @back = Sprite.new
          FRAME_PIECES.times { @frames << Sprite.new }
          @cursor = Sprite.new
          @shown = Sprite.new
          ARROWS.each_key { |direction| @arrows[direction] = Sprite.new }
          @sign = Sprite.new
        end
        self.tone = @tone
        @shown.bitmap = @contents
        sprites.each do |sprite|
          sprite.z = @z
          sprite.viewport = @viewport if @viewport
        end
      end

      # Tells whether the windowskin can be drawn from.
      #
      # @return [Boolean] Whether it can.
      def skin?
        @windowskin && !@windowskin.disposed?
      end

      # Gives a sprite a picture of the window's size, cleared: made anew when it grows, and one made
      # by edges (Bitmap.mf_by_edges) whenever its size changes, since its far sides must stay its box's.
      #
      # @param sprite [Sprite] The sprite.
      # @param width [Integer] The width needed.
      # @param height [Integer] The height needed.
      # @param by_edges [Boolean] Whether the picture is made by edges, for a sprite that fits its edges.
      # @return [Bitmap, nil] The picture, nil for a size without pixels, which leaves the sprite none.
      def canvas_of(sprite, width, height, by_edges)
        bitmap = sprite.bitmap
        if width <= 0 || height <= 0
          drop_picture(sprite)
          return nil
        end

        if bitmap.nil? || bitmap.width < width || bitmap.height < height || bitmap.mf_scale_value != Layer.factor_of(@ui, false, @share) ||
           (by_edges && (bitmap.width != width || bitmap.height != height))
          drop_picture(sprite)
          bitmap = Layer.in_space_of(@window) { by_edges ? Bitmap.mf_by_edges(width, height) : Bitmap.new(width, height) }
          sprite.bitmap = bitmap
        else
          bitmap.clear
        end
        sprite.src_rect.set(0, 0, width, height)
        bitmap
      end

      # Gives the arrows and the pause sign the skin itself, then draws the back and the frame for the
      # window's size, whose new pictures may be refused.
      def draw_skin
        (@arrows.values + [@sign]).each { |sprite| sprite.bitmap = skin? ? @windowskin : nil }
        draw_back
        draw_frame
      end

      # Draws the back over the window's box, BACK_INSET lines inside its edge (Style.inner_box): the
      # skin's square stretched, the pattern tiled from its corner, the holes left out.
      def draw_back
        bitmap = canvas_of(@back, @width, @height, true)
        return unless bitmap && skin?

        bitmap.mf_away = rounded_at(0, 0)
        inner = UI::Engine::Style.inner_box(bitmap, 0, 0, @width, @height, BACK_INSET)
        return unless inner

        bitmap.mf_enlarged_blt(inner, @windowskin, Layer.rect(Rect.new(*BACK), @windowskin.mf_scale_value), 255)
        tile_back(bitmap, inner)
        clear_around(bitmap, inner)
        @holes.each { |left, top, hole_width, hole_height| bitmap.clear_rect(left, top, hole_width, hole_height) }
      end

      # Clears a picture around a box, up to its edges.
      #
      # @param bitmap [Bitmap] The picture.
      # @param inner [Array<Integer>] The box at the picture's own pixels.
      def clear_around(bitmap, inner)
        left, top, width, height = inner
        across = bitmap.mf_native_width
        [[0, 0, across, top], [0, top + height, across, bitmap.mf_native_height - top - height],
         [0, top, left, height], [left + width, top, across - left - width, height]].each { |box| bitmap.mf_native_clear_rect(*box) }
      end

      # Tiles the skin's pattern over the back from its box's corner, each tile whole; the rest of the
      # picture around the box is cleared after.
      #
      # @param bitmap [Bitmap] The back's picture.
      # @param inner [Array<Integer>] The back's box at the picture's own pixels.
      def tile_back(bitmap, inner)
        x0, y0, side = PATTERN[0], PATTERN[1], PATTERN[2]
        left, top = bitmap.mf_game_spot(inner[0], inner[1])
        right, bottom = bitmap.mf_game_spot(inner[0] + inner[2], inner[1] + inner[3])
        part = Rect.new(x0, y0, side, side)
        x = left
        while x < right
          y = top
          while y < bottom
            bitmap.mf_piece_blt(x, y, @windowskin, part)
            y += side
          end
          x += side
        end
      end

      # Draws the frame into its pictures, each piece of the skin into the pictures it lies in.
      def draw_frame
        @frame_boxes = frame_boxes
        pieces = skin? ? frame_pieces : []
        @frames.each_with_index do |sprite, index|
          box = @frame_boxes[index]
          bitmap = box ? canvas_of(sprite, box[2], box[3], true) : canvas_of(sprite, 0, 0, true)
          next unless bitmap

          bitmap.mf_away = rounded_at(box[0], box[1])
          pieces.each do |x, y, source|
            next if x >= box[0] + box[2] || y >= box[1] + box[3] || x + source.width <= box[0] || y + source.height <= box[1]

            bitmap.mf_piece_blt(x - box[0], y - box[1], @windowskin, source)
          end
        end
      end

      # Tells the boxes of the frame's pictures in the window, each [x, y, width, height]: the top and
      # the bottom, then the sides between them; one box for a window too small for the corners.
      #
      # @remarks The bottom and the right box lie at the window's size less a corner, whose pixels the
      #   sprites' origin puts in place, so they land on the pixels the whole frame put them on.
      # @return [Array<Array<Integer>>] The boxes.
      def frame_boxes
        corner = FRAME_CORNER
        return [[0, 0, @width, @height]] if @width < 2 * corner || @height < 2 * corner

        side = @height - 2 * corner
        [[0, 0, @width, corner], [0, @height - corner, @width, corner],
         [0, corner, corner, side], [@width - corner, corner, corner, side]]
      end

      # Lists the frame's pieces: the sides between the corners in repeated pieces, then the corners.
      #
      # @return [Array<Array>] Each piece's [x, y, Rect in the windowskin].
      def frame_pieces
        left, top = FRAME[0], FRAME[1]
        corner = FRAME_CORNER
        far_x = left + FRAME[2] - corner
        far_y = top + FRAME[3] - corner
        right = @width - corner
        bottom = @height - corner
        pieces = []
        corner.step(right - 1, FRAME_TILE) do |x|
          length = [FRAME_TILE, right - x].min
          pieces << [x, 0, Rect.new(left + corner, top, length, corner)]
          pieces << [x, bottom, Rect.new(left + corner, far_y, length, corner)]
        end
        corner.step(bottom - 1, FRAME_TILE) do |y|
          length = [FRAME_TILE, bottom - y].min
          pieces << [0, y, Rect.new(left, top + corner, corner, length)]
          pieces << [right, y, Rect.new(far_x, top + corner, corner, length)]
        end
        pieces << [0, 0, Rect.new(left, top, corner, corner)] << [right, 0, Rect.new(far_x, top, corner, corner)]
        pieces << [0, bottom, Rect.new(left, far_y, corner, corner)] << [right, bottom, Rect.new(far_x, far_y, corner, corner)]
      end

      # Draws the cursor for its box: the skin's cursor with its border kept and the rest stretched, in
      # one piece from a skin at the picture's own scale (Bitmap#mf_piece_blt).
      #
      # @remarks A border of 4 pixels rounds to more real pixels at one edge than at another, so
      #   copied apart from the rest it drew its line twice.
      def draw_cursor
        width = @cursor_rect.width
        height = @cursor_rect.height
        return if width == @cursor_size_width && height == @cursor_size_height && @cursor_skin.equal?(@windowskin) &&
                  @cursor.bitmap && @cursor.bitmap.mf_scale_value == Layer.factor_of(@ui, false, @share)

        @cursor_size_width = width
        @cursor_size_height = height
        @cursor_skin = @windowskin
        bitmap = canvas_of(@cursor, width, height, false)
        return unless bitmap && skin?
        if bitmap.mf_scale_value != 1 && bitmap.mf_scale_value == @windowskin.mf_scale_value
          return bitmap.mf_piece_blt(0, 0, @windowskin, Rect.new(*CURSOR), width, height)
        end

        left, top, side = CURSOR[0], CURSOR[1], CURSOR[2]
        border = CURSOR_BORDER
        middle = side - 2 * border
        columns = [[0, border, 0, border], [border, middle, border, width - 2 * border], [side - border, border, width - border, border]]
        rows = [[0, border, 0, border], [border, middle, border, height - 2 * border], [side - border, border, height - border, border]]
        columns.each do |source_x, source_width, x, piece_width|
          rows.each do |source_y, source_height, y, piece_height|
            next if piece_width <= 0 || piece_height <= 0

            bitmap.stretch_blt(Rect.new(x, y, piece_width, piece_height), @windowskin,
                               Rect.new(left + source_x, top + source_y, source_width, source_height))
          end
        end
      end

      # Puts a sprite's picture at a place while the sprite stays at the window's top, since the engine
      # stacks sprites of one z by their y and only then by their age, as it stacks the window.
      #
      # @param sprite [Sprite] The sprite.
      # @param x [Integer] Where the picture's left goes.
      # @param top [Numeric] Where the picture's top goes.
      # @param zoom [Float] The sprite's vertical zoom.
      def put(sprite, x, top, zoom = 1)
        sprite.x = x
        sprite.y = @y
        sprite.mf_exact_oy = (@y - top) / zoom
      end

      # Places every sprite for the window's values and shows those that show.
      def place
        return if @disposed

        round_to_place
        @places = places
        @unplaced = false
        @away = hidden?
        open = @openness == 255
        zoom = @openness / 255.0
        squeeze = (@height - @height * zoom) / 2
        @back.visible = @visible && @openness > 0 && !@unpainted
        if @back.visible
          @back.zoom_y = zoom
          put(@back, @x, @y + squeeze, zoom)
        end
        place_frame(zoom, squeeze)
        ([@back] + @frames).each { |sprite| sprite.mf_fit_rounded if sprite.visible }
        place_contents(open)
        place_cursor(open)
        place_arrows(open)
        show_sign
        shade
      end

      # Places the frame's pictures at their boxes, each sprite at the window's top with its origin
      # moved to the real rows its picture was rounded at: while the window is rounded where it stands
      # at its box's left, else at the window's left with its origin moved to its box.
      #
      # @param zoom [Float] The vertical zoom while the window opens.
      # @param squeeze [Float] How far the opening window's top lies below its own.
      def place_frame(zoom, squeeze)
        @frames.each_with_index do |sprite, index|
          box = @frame_boxes[index]
          sprite.visible = @back.visible && box && sprite.bitmap ? true : false
          next unless sprite.visible

          sprite.zoom_y = zoom
          sprite.ox = @placed_at ? 0 : -box[0]
          sprite.x = @placed_at ? @x + box[0] : @x
          sprite.y = @y
          sprite.mf_hang(rounded_at(0, 0)[1], box[1], squeeze / zoom)
        end
      end

      # Places the contents within the padding, offset by ox and oy.
      #
      # @param open [Boolean] Whether the window is open whole.
      def place_contents(open)
        inner_width = @width - 2 * @padding
        inner_height = @height - @padding - @padding_bottom
        contents = @contents && !@contents.disposed? ? @contents : nil
        left = [@ox, 0].max
        top = [@oy, 0].max
        right = contents ? [@ox + inner_width, contents.width].min : 0
        bottom = contents ? [@oy + inner_height, contents.height].min : 0
        @shown.visible = @visible && open && contents && right > left && bottom > top ? true : false
        return unless @shown.visible

        @shown.src_rect.set(left, top, right - left, bottom - top)
        put(@shown, @x + @padding + left - @ox, @y + @padding + top - @oy)
      end

      # Places the cursor, in the contents' pixels offset by ox and oy, cut to the padding.
      #
      # @param open [Boolean] Whether the window is open whole.
      def place_cursor(open)
        rect = @cursor_rect
        inner_left = @x + @padding
        inner_top = @y + @padding
        inner_right = @x + @width - @padding
        inner_bottom = @y + @height - @padding_bottom
        x = inner_left + rect.x - @ox
        y = inner_top + rect.y - @oy
        left = [x, inner_left].max
        top = [y, inner_top].max
        right = [x + rect.width, inner_right].min
        bottom = [y + rect.height, inner_bottom].min
        @cursor.visible = @visible && open && skin? && !@unpainted && right > left && bottom > top
        return unless @cursor.visible

        @cursor.src_rect.set(left - x, top - y, right - left, bottom - top)
        put(@cursor, left, top)
        shade_cursor
      end

      # Shows the scroll arrows toward the contents beyond the padding.
      #
      # @param open [Boolean] Whether the window is open whole.
      def place_arrows(open)
        contents = @contents && !@contents.disposed? ? @contents : nil
        shown = @visible && open && @arrows_visible && contents && skin?
        inner_width = @width - 2 * @padding
        inner_height = @height - @padding - @padding_bottom
        beyond = {
          :up => shown && @oy > 0, :down => shown && contents.height - @oy > inner_height,
          :left => shown && @ox > 0, :right => shown && contents.width - @ox > inner_width
        }
        middle_x = @width / 2 - ARROWS[:up][2] / 2
        middle_y = @height / 2 - ARROWS[:left][3] / 2
        spots = {
          :up => [middle_x, ARROW_MARGIN], :down => [middle_x, @height - ARROW_MARGIN - ARROWS[:down][3]],
          :left => [ARROW_MARGIN, middle_y], :right => [@width - ARROW_MARGIN - ARROWS[:right][2], middle_y]
        }
        @arrows.each do |direction, sprite|
          sprite.visible = beyond[direction] ? true : false
          next unless sprite.visible

          sprite.src_rect.set(*ARROWS[direction])
          put(sprite, @x + spots[direction][0], @y + spots[direction][1])
        end
      end

      # Shows the pause sign's frame of now at the bottom's middle, once the window has its sprites.
      def show_sign
        return unless @sign

        @sign.visible = @pause && @visible && @openness == 255 && skin? ? true : false
        return unless @sign.visible

        left, top = PAUSE[(@pause_count / PAUSE_FRAMES) % PAUSE.size]
        @sign.src_rect.set(left, top, PAUSE_SIZE, PAUSE_SIZE)
        put(@sign, @x + @width / 2 - PAUSE_SIZE / 2, @y + @height - PAUSE_SIZE)
        @sign.opacity = [@pause_count * PAUSE_FADE, 255].min * @opacity / 255
      end

      # Gives the cursor its opacity: blinking while the window is active, dimmed while not.
      def shade_cursor
        return unless @cursor

        if @active
          step = CURSOR_DEPTH - (((@blink + CURSOR_PHASE) % CURSOR_PERIOD) - CURSOR_DEPTH).abs
          alpha = 255 - CURSOR_STEP * step
        else
          alpha = CURSOR_INACTIVE
        end
        @cursor.opacity = alpha * @contents_opacity / 255
      end

      # Gives the frame, the back, the contents and the arrows their opacity, once the window has them.
      def shade
        return unless @back

        @frames.each { |sprite| sprite.opacity = @opacity }
        @back.opacity = @opacity * @back_opacity / 255
        @shown.opacity = @contents_opacity
        @arrows.each_value { |sprite| sprite.opacity = @opacity }
        shade_cursor
      end
    end
  end
end

Mod_Framework::Screen::DrawnWindow.install
