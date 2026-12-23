#----------------------------------------------------------------
#  markers.rbx
#
#  Changelog:
#      Paulinchen  2026-12-23: Drew a bubble that stands where it is placed at its own side, though it followed a character before
#                            - Hung a bubble from its pin by a corner of its body cut round the head, beside its character or at the corner places above and below, its label at the far end
#                            - Left the room above a bubble's name chip out of the place it tests against the HUDs and the screen's edges
#                            - Let a bubble stand at a place with :point => false, without its tail and with its pin's head alone
#                            - Kept a bubble with :stay where it was while its character's figure does not show, its pointer without its point
#                            - Pointed a bubble with :pin at its character by a map pin holding its picture in place of its tail, its head across the edge
#                            - Kept a bubble's tail beside a name chip on its top edge, its point reaching the character below it
#      Paulinchen  2026-12-22: Drew a bubble at the left or right of its character, its tail on the side it took, also where :flip turned it
#                            - Rounded a themed bubble's corners in as many pieces as keep them round at the real pixels
#                            - Laid a themed bubble's sides on whole real pixels, so its frame lines stay one pixel thick
#                            - Gave a bubble with :sides its tail's room on each of them
#                            - Told the tail's room a bubble keeps empty on a side, which its place there leaves out
#                            - Pointed a bubble's tail at its character where the bubble moved along its side
#                            - Told the room a bubble covers nothing in, above its body beside its name chip
#                            - Drew a bubble of :color => :theme as the theme's box with rounded corners, its tail of a piece with it, longer and wider
#                            - Let a theme's bubble start its frame at the middle of its first part with :straddle
#      Paulinchen  2026-12-02: Read the side of a map tile from the framework's tilemap
#                            - Asked C# for a marker's place only once what it places by changed
#      Paulinchen  2026-11-18: Placed markers in the pixels of the code that asks and at the map's zoom
#      Paulinchen  2026-11-16: Kept a marker clear of the parts docked along every edge, in the room the docks leave free
#      Paulinchen  2026-11-11: Drew a marker's triangle from the arrow of its angle, so its place carries no rows
#                            - Removed an arrow's :triangle, which no caller set, so C# alone keeps its size
#      Paulinchen  2026-11-07: Wrote the plain text of a bubble by contrast with its fill only under contrast
#                            - Removed add_arrow of the old API
#      Paulinchen  2026-11-06: Drew a bubble's body a little see-through and what it holds whole
#                            - Called the engine's classes by their names under UI::Engine
#                            - Removed the text and the frames a bubble took, which only MGQ Online's chat gave it
#      Paulinchen  2026-11-05: Made the speech bubble a root that holds any parts, its plain text on its fill
#                            - Measured texts from the widths of their characters where texts are built from them (UI.text_width)
#                            - Closed a bubble after its seconds of real time while the game is in front
#                            - Wrote a bubble's text in text_dark or text_light, whichever reads better on its fill
#      Paulinchen  2026-11-04: Moved the engine's classes and modules under UI::Engine
#      Paulinchen  2026-11-01: Hid a bubble while it has no character to follow
#      Paulinchen  2026-10-31: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # The geometry of the markers and the arrows, kept in C# (MarkerModel): where a marker sits at
      # the screen's edge, which way it points, its picture, and an arrow's rows.
      module Markers
        # Places a marker, MarkerModel.PlaceTopic.
        PLACE = "ui.marker.place"

        # Lays out an arrow, MarkerModel.ArrowTopic.
        ARROW = "ui.marker.arrow"

        # The color of an arrow's outline: the solid outline of the texts.
        OUTLINE = Style::OUTLINE

        # The arrows laid out, by angle.
        @arrows = {}

        # Lays out an arrow: a marker's triangle pointing along an angle with its outline, its size
        # kept in C#.
        #
        # @param angle [Integer] Degrees, 0 to the right and 90 down.
        # @return [Array, nil] The picture's left and top from the triangle's center, its width and
        #   height, and its rows ([x, y, width, fill]); nil without the DLL or when the call failed.
        def self.arrow(angle)
          @arrows[angle.to_i] ||= Mod_Framework.available? ? Mod_Framework.bridge.call(ARROW, [angle.to_i]) : nil
        end

        # Tells what a marker's place is worked out from, as place asks C# for it.
        #
        # @param from [Array<Integer>] Where the line starts on the screen.
        # @param to [Array<Integer>] Where it points.
        # @param margin [Array<Integer>] Pixels the marker keeps from each edge of the room the docks
        #   leave free (the screen while none shows): top,
        #   right, bottom and left.
        # @param plate_width [Integer] Its plate's width.
        # @return [Array<Integer>] The request, see MarkerModel.PlaceTopic.
        def self.asked(from, to, margin, plate_width)
          [from[0], from[1], to[0], to[1]] + Layout.free_rect + margin + [plate_width]
        end

        # Places a marker, see MarkerModel.PlaceTopic.
        #
        # @param asked [Array<Integer>] What its place is worked out from, see asked.
        # @return [Array, nil] x, y, the angle stepped, the picture's left, top, width and height, the
        #   plate's x and y and the slide's x and y; nil for two equal spots or without the DLL.
        def self.place(asked)
          return nil unless Mod_Framework.available?

          Mod_Framework.bridge.call(PLACE, asked)
        end

        # Fills the rows of a triangle: the outline's in OUTLINE, the fill's in a color.
        #
        # @param canvas [Canvas] Where it draws.
        # @param rows [Array<Array<Integer>>] The rows, [x, y, width, fill].
        # @param color [Symbol, Integer, Color] The fill's color.
        # @param x [Integer] Where the rows' 0 lies, x.
        # @param y [Integer] Where the rows' 0 lies, y.
        def self.fill(canvas, rows, color, x = 0, y = 0)
          Array(rows).each { |left, top, width, filled| canvas.fill(x + left, y + top, width, 1, filled == 1 ? color : OUTLINE) }
        end
      end

      # A filled triangle pointing along an angle in degrees (0 right, 90 down), with the solid
      # outline, as large as a marker's.
      class Arrow < Component
        include StateBlind

        # Tells the defaults of the options: pointing right in the text color.
        #
        # @return [Hash] The defaults.
        def self.defaults
          super.merge(:angle => 0, :color => :text)
        end

        # Tells which properties of C#'s tree each option sets: another angle measures anew.
        #
        # @return [Hash{Symbol => Array<String>}] The properties by option.
        def self.node_keys
          super.merge(:angle => ["measured"])
        end

        options :angle, :color

        # Tells its size: its picture's, the outline included.
        #
        # @return [Array<Integer>] Its width and height.
        def measure
          picture = laid_out
          picture ? [picture[2], picture[3]] : [0, 0]
        end

        # Draws the triangle in the middle of its place.
        #
        # @param canvas [Canvas] Where it draws.
        def draw(canvas)
          picture = laid_out
          return unless picture

          Markers.fill(canvas, picture[4], @options[:color], (canvas.width - picture[2]) / 2, (canvas.height - picture[3]) / 2)
        end

        private

        # Lays the arrow out in C#.
        #
        # @return [Array, nil] See Markers.arrow.
        def laid_out
          Markers.arrow(@options[:angle].to_i)
        end
      end

      # The colors of the parts a filled part with contrast holds: those of another palette, but the
      # plain text in text_dark or text_light, whichever contrasts more with the fill.
      class FilledPalette < Palette
        # Makes the colors of a fill.
        #
        # @param source [Palette] The colors around the filled part.
        # @param fill [Symbol, Color] The fill.
        def initialize(source, fill)
          @source = source
          text = source.text_on(fill)
          @text = text.is_a?(Color) ? text : source.named(text) || Style::TEXT
          super(Hash[ROLES.map { |role| [role, source[role]] }], source.preset, nil)
        end

        # @return [Palette] The colors around the filled part.
        attr_reader :source

        # Finds a color name's color: the plain text color the one on the fill, any other the
        # source's.
        #
        # @param name [Symbol] The name.
        # @return [Color, nil] The color, nil for a name the source does not hold.
        def named(name)
          name == :text ? @text : @source.named(name)
        end
      end

      # A speech bubble that follows a character and holds any parts, as the layer's bubble makes
      # it: its fill in :color, the plain text of what it holds in the plain text color, under
      # :contrast in text_dark or text_light, whichever contrasts more with the fill (FilledPalette),
      # a dark edge and a tail toward the character, its body a little see-through and what it holds whole. :width (240) is the widest it gets. :seconds closes it after that many
      # seconds of real time while the game is in front (Clock), never without. It hides while
      # :follow is nil. With :pin, an avatar as Builtins.cell_avatar tells it, it hangs from a map pin
      # holding that picture in place of the tail (Avatar.paint_pin): the pin's head lies at the
      # character, its middle on a corner of the body, which is cut round it, and its point aims at
      # the character's figure; the place of the bubble follows from the pin's (pin_frame), at its
      # sides of :sides or at the corner places above and below (Root::CORNER_PLACES). With :point =>
      # false it follows no character but stands where it is placed, without a tail, a pin's head
      # alone on the top corner its :side names; with :stay it stays where it was while its
      # character's figure does not show, its pointer without its point.
      class Bubble < Box
        # The opacity of the bubble's body, 85 % of whole.
        OPACITY = 217

        # Its edge's color.
        DARK = Color.new(24, 24, 24)

        # Pixels its tail reaches toward the character.
        TAIL = 6

        # Room between its edge and what it holds.
        INSET = 6

        # Its widest unless told.
        WIDTH = 240

        # Tells the defaults of the options: white, until closed.
        #
        # @return [Hash] The defaults.
        def self.defaults
          super.merge(:color => Color.new(255, 255, 255), :seconds => nil, :frame => false, :mouse => false,
                      :z => Z[:bubbles])
        end

        options :color, :seconds

        # Makes the bubble, with room for its tail on the side toward the character, on both sides
        # of that axis where :flip may turn it.
        #
        # @param options [Hash] :follow, :side (:above, :below, :middle, :left or :right), :color
        #   (:theme for the theme's box), :pin (an avatar in place of its tail, see
        #   Builtins.cell_avatar), :point (false to stand without pointing), :stay, :width (the
        #   widest), :seconds and the options of a root.
        def initialize(options = {})
          widest = options[:width] || WIDTH
          super({ :min_size => [2 * Bubble.pointer(options).inject(:+), 0] }.merge(options.reject { |key, _value| key == :width }).merge(:max_size => [widest, nil], :padding => Bubble.padding(options)))
        end

        # Tells the room around what a bubble holds: INSET, and its pointer's room on the side toward
        # its character (pointer), on both sides of that axis where :flip may turn it, or on each of
        # :sides; with :pin the room its pin takes at its places (pin_padding).
        #
        # @param options [Hash] Its :side, :flip, :sides, :color, :pin, :point and :straddle.
        # @return [Array<Integer>] Top, right, bottom and left.
        def self.padding(options)
          return pin_padding(options) if options[:pin]

          side = options[:side] || :above
          sides = options[:sides] || (options[:flip] ? [side, Root::FLIPPED[side]] : [side])
          sides = sides.select { |each| TAIL_SIDES.key?(each) }
          return [INSET] * 4 if sides.empty?

          room = TAIL_SIDES.values_at(*sides).inject { |sum, each| sum.zip(each).map { |one, other| [one, other].max } }
          pointer = Bubble.pointer(options).inject(:+)
          room.map { |each| each > 0 ? pointer : INSET }
        end

        # Tells the room its tail takes on the edge toward its character, inside its body and past
        # it: INSET inside, and past it its length, further for the theme's box; none without :point.
        #
        # @param options [Hash] Its :color and :point.
        # @return [Array<Integer>] The pixels inside its body and past it.
        def self.pointer(options)
          [INSET, options[:point] == false ? 0 : (options[:color] == :theme ? THEME_TAIL : TAIL)]
        end

        # Tells the side of a pin's head: its avatar's square.
        #
        # @remarks Asked every frame while it follows a character, so it makes no objects.
        #
        # @param pin [Hash] The avatar, see Builtins.cell_avatar.
        # @return [Integer] The pixels.
        def self.pin_side(pin)
          width = pin[:width].to_i
          height = pin[:height].to_i
          width < height ? width : height
        end

        # The room between a pin's head and the cut its bubble's body makes round it, where the map
        # shows, four pixels of the screen at 1280x960.
        PIN_GAP = 2.2

        # The pixels a pin's point stops short of its character's figure.
        PIN_SHORT = 5

        # The room between the edges of a bubble with a pin and its text, at both sides alike, and
        # between the end of its top edge away from the pin and its name label.
        PIN_MARGIN = 7

        # The least room the text and the name label keep from the cut round a pin's head.
        PIN_CLEAR = 1.7

        # The rows the first and last line of what a bubble holds leave above and below their
        # letters where it is not told (:line_room).
        NO_LINE_ROOM = [0, 0].freeze

        # The corner of its body a bubble with a pin hangs from at each of its places; standing in a
        # half of the screen (:left or :right) the top corner toward the screen's middle.
        PIN_CORNERS = { :left => :top_right, :right => :top_left, :above => :bottom_left, :above_right => :bottom_left, :above_left => :bottom_right,
                        :below => :top_left, :below_right => :top_left, :below_left => :top_right }.freeze

        # The way its pin's point points at each place, before it aims at the character's figure.
        PIN_WAYS = { :left => [1, 0], :right => [-1, 0], :above => [0, 1], :above_right => [0, 1], :above_left => [0, 1],
                     :below => [0, -1], :below_right => [0, -1], :below_left => [0, -1] }.freeze

        # The pixels across and down from its pin's head to the figure it aims at are kept in one
        # number, each this much off zero.
        AIM_SPAN = 4096

        # Tells the places a bubble with a pin may take: :sides, else its :side and with :flip the
        # side across from it.
        #
        # @param options [Hash] Its :sides, :side and :flip.
        # @return [Array<Symbol>] The places of PIN_CORNERS among them.
        def self.pin_places(options)
          side = options[:side] || :above
          places = options[:sides] || (options[:flip] && Root::FLIPPED[side] ? [side, Root::FLIPPED[side]] : [side])
          places.select { |place| PIN_CORNERS.key?(place) }
        end

        # Tells the room around what a bubble with a pin holds: PIN_MARGIN at its sides, the room the
        # text keeps from a corner the pin hangs from (pin_drop), and past its body the pin's head
        # and its point at each of its places, the point's reach at both edges of its corner, since it
        # aims at the figure; above, a name label that straddles the top edge takes the room itself.
        #
        # @param options [Hash] Its :pin, :sides, :side, :point, :straddle and :line_room.
        # @return [Array<Integer>] Top, right, bottom and left.
        def self.pin_padding(options)
          pin = options[:pin]
          radius = pin_side(pin) / 2.0
          past = options[:point] == false ? radius : pin_reach(pin)
          room = [0, 0, 0, 0]
          inside = [PIN_MARGIN, PIN_MARGIN, PIN_MARGIN, PIN_MARGIN]
          pin_places(options).each do |place|
            corner = PIN_CORNERS[place]
            upper = corner == :top_left || corner == :top_right
            left = corner == :top_left || corner == :bottom_left
            edges = [upper ? 0 : 2, left ? 3 : 1]
            edges.each { |edge| room[edge] = past if past > room[edge] }
            inside[upper ? 0 : 2] = pin_drop(options, upper)
          end
          inside[0] = 0 if options[:straddle]
          [0, 1, 2, 3].map { |edge| (room[edge] + inside[edge]).ceil }
        end

        # Tells the radius of the cut a bubble's body makes round its pin's head.
        #
        # @param pin [Hash] The avatar, see Builtins.cell_avatar.
        # @return [Float] The pixels.
        def self.cut_radius(pin)
          pin_side(pin) / 2.0 + PIN_GAP
        end

        # Tells how far a pin's point reaches from its head's middle.
        #
        # @param pin [Hash] The avatar, see Builtins.cell_avatar.
        # @return [Float] The pixels.
        def self.pin_reach(pin)
          pin_side(pin) / 2.0 + Avatar::PIN_TIP
        end

        # Tells how far from the edge at a corner the pin hangs from the letters of the text start or
        # end, so its line there keeps PIN_CLEAR from the cut round the head, PIN_MARGIN in from the
        # side.
        #
        # @param pin [Hash] The avatar, see Builtins.cell_avatar.
        # @return [Float] The pixels.
        def self.corner_drop(pin)
          clear = cut_radius(pin) + PIN_CLEAR
          Math.sqrt([clear * clear - PIN_MARGIN * PIN_MARGIN, 0].max)
        end

        # Tells the room between what a bubble with a pin holds and its edge at the top or the bottom
        # corner its pin hangs from: its letters corner_drop from the edge, less the rows its line
        # leaves above or below them (:line_room), PIN_MARGIN at the least.
        #
        # @param options [Hash] Its :pin and :line_room.
        # @param upper [Boolean] Whether the corner is at the top.
        # @return [Float] The pixels.
        def self.pin_drop(options, upper)
          room = (options[:line_room] || NO_LINE_ROOM)[upper ? 0 : 1]
          [corner_drop(options[:pin]) - room, PIN_MARGIN].max
        end

        # Tells the least width the text of a bubble with a pin keeps beside a name label at the end
        # of the top edge away from the pin, so the label stays PIN_CLEAR clear of the cut.
        #
        # @param pin [Hash] The avatar, see Builtins.cell_avatar.
        # @param label [Numeric] The label's width.
        # @return [Integer] The pixels.
        def self.label_room(pin, label)
          (label + cut_radius(pin) + PIN_CLEAR - PIN_MARGIN).ceil
        end

        # The sides of its body its tail takes room at, by the side of the character the bubble lies
        # on: top, right, bottom and left.
        TAIL_SIDES = { :above => [0, 0, 1, 0], :below => [1, 0, 0, 0], :left => [0, 1, 0, 0], :right => [0, 0, 0, 1] }

        # Pixels the tail of a theme's bubble reaches toward the character.
        THEME_TAIL = 14

        # The pixels a theme's bubble rounds its corners by.
        CORNER = 6

        # Half the width of the tail of a theme's bubble where it leaves the body.
        TAIL_BASE = 10

        # Tells its fill's color.
        #
        # @return [Symbol, Color] The color.
        def fill
          @options[:color]
        end

        # Hands out the colors of what it holds: its theme's, under contrast with the plain text on
        # its fill.
        #
        # @return [Palette] The palette.
        def palette
          own = @options[:theme]
          source = Theme.palette(own.nil? ? (@parent ? @parent.theme_value : true) : own)
          return source unless contrast? && @options[:color] != :theme

          @filled = nil unless @filled && @filled.source.equal?(source) && @filled_for == [fill, Theme.serial]
          @filled_for = [fill, Theme.serial]
          @filled ||= FilledPalette.new(source, fill)
        end

        # Tells the theme what it holds draws in: its own colors, see palette.
        #
        # @return [Palette] The palette.
        def theme_value
          palette
        end

        # Opens it, counting its seconds from now when it has :seconds.
        #
        # @return [Bubble] Itself.
        def open
          @ends = @options[:seconds] && Clock.seconds + @options[:seconds].to_f
          super
          Tree.ticking(self, true) if open? && @ends
          self
        end

        # Counts a frame, closing it once its seconds ran out.
        #
        # @return [Boolean] Whether it still counts.
        def frame_tick
          return false unless open? && @ends
          return true if Clock.seconds < @ends

          close(:script)
          false
        end

        # Draws its body in its color with a dark edge and its pointer toward the character
        # (pointer_look), a little see-through, and what it holds whole; with :color => :theme the
        # theme's box with rounded corners, its tail of a piece with it.
        #
        # @param canvas [Canvas] Where it draws.
        def draw(canvas)
          side = drawn_place
          look = pointer_look(side)
          return draw_pinned(canvas, side, look) if pinned?(side)
          return draw_themed(canvas, side, look) if @options[:color] == :theme

          room = tail_room(side)
          body = [room[3], room[0], canvas.width - room[1] - room[3], canvas.height - room[0] - room[2]]
          fill = body_color(canvas)
          canvas.fill(body[0], body[1], body[2], body[3], fill)
          canvas.outline(body[0], body[1], body[2], body[3], Style.see_through(DARK, OPACITY))
          draw_tail(canvas, side, body, fill) if look == :tail
          draw_container(canvas)
        end

        # Tells what it draws toward its character on a side, the one choice every look of it draws
        # by: its tail (:tail), or with :pin its pin (:pin), while it points at its character; the
        # pin's head alone (:head) or nothing without :point or once it stayed (:stay); nothing on
        # its character (:middle).
        #
        # @param side [Symbol] One of Root::SIDES.
        # @return [Symbol, nil] :tail, :pin, :head or nil.
        def pointer_look(side)
          return nil if side == :middle

          pointing = @options[:point] != false && !@stayed
          if @options[:pin]
            pointing ? :pin : :head
          else
            pointing ? :tail : nil
          end
        end

        # Draws its tail toward the character in its fill, narrowing by a pixel each row.
        #
        # @param canvas [Canvas] Where it draws.
        # @param side [Symbol] The side of its character it lies on, one of Root::SIDES but :middle.
        # @param body [Array<Integer>] Its body's left, top, width and height.
        # @param fill [Symbol, Color] Its fill, see body_color.
        def draw_tail(canvas, side, body, fill)
          along = tail_spot(side, canvas.width, canvas.height, followed_aim)
          TAIL.times do |step|
            width = 2 * (TAIL - step) - 1
            case side
            when :above then canvas.fill(along - width / 2, body[1] + body[3] + step, width, 1, fill)
            when :below then canvas.fill(along - width / 2, body[1] - 1 - step, width, 1, fill)
            when :left then canvas.fill(body[0] + body[2] + step, along - width / 2, 1, width, fill)
            else canvas.fill(body[0] - 1 - step, along - width / 2, 1, width, fill)
            end
          end
        end

        # Draws its body as the theme's box with rounded corners and its tail of a piece with it, in
        # the frame every part has.
        #
        # @param canvas [Canvas] Where it draws.
        # @param side [Symbol] The side of its character it lies on.
        # @param look [Symbol, nil] What it draws toward its character, see pointer_look.
        def draw_themed(canvas, side, look)
          room = tail_room(side)
          body = canvas.real_edges([room[3], [room[0], straddled].max, canvas.width - room[1], canvas.height - room[2]])
          tail = look == :tail ? [TAIL_EDGES[side], THEME_TAIL, TAIL_BASE, tail_spot(side, canvas.width, canvas.height, followed_aim)] : nil
          steps = canvas.quarter_steps(CORNER)
          canvas.framed_polygon(:back) { |inset| Canvas.rounded_box(body, CORNER, tail, inset, steps) }
          draw_container(canvas)
        end

        # Draws its body hanging from its pin at a place (pin_frame): the theme's box with rounded
        # corners, or a box in its color, in the frame every part has, the pin's corner cut round the
        # head PIN_GAP off it, and the pin, its point aimed at the character's figure (aimed_way),
        # or its head alone.
        #
        # @param canvas [Canvas] Where it draws.
        # @param side [Symbol] Its place, one of PIN_CORNERS.
        # @param look [Symbol, nil] :pin, :head or nil, see pointer_look.
        def draw_pinned(canvas, side, look)
          frame = pin_frame(side)
          body = canvas.real_edges([frame[0], frame[1], frame[2], frame[3]])
          pin = @options[:pin]
          head = Bubble.pin_side(pin)
          square = [(frame[4] - head / 2.0).round, (frame[5] - head / 2.0).round, head]
          cut = Bubble.cut_radius(pin)
          bite = [PIN_CORNERS[side], cut, square[0] + head / 2.0, square[1] + head / 2.0]
          steps = canvas.quarter_steps(cut)
          fill = @options[:color] == :theme ? :back : body_color(canvas)
          canvas.framed_polygon(fill) { |inset| Canvas.rounded_box(body, CORNER, nil, inset, steps, bite) }
          @copies ||= Scaled::Copies.new(true)
          Avatar.paint_pin(canvas, square, look == :pin ? aimed_way(side) : :none, pin[:actor], pin[:image], pin[:hue].to_i, pin[:sampling], @copies)
          draw_container(canvas)
        end

        # Tells the way its pin's point points: at the middle of its character's figure, as it took
        # it (kept_aim), else as its place points it (PIN_WAYS).
        #
        # @param side [Symbol] Its place.
        # @return [Array<Integer>] The pixels across and down.
        def aimed_way(side)
          aim = followed_aim
          return PIN_WAYS[side] unless aim

          [aim / (2 * AIM_SPAN) - AIM_SPAN, aim % (2 * AIM_SPAN) - AIM_SPAN]
        end

        # Frees its pictures and its pin's picture scaled.
        def release_surfaces
          super
          @copies.dispose if @copies
          @copies = nil
        end

        # Tells where along the edge of its body its tail leaves from on a side of its character: at
        # a spot it aims at, kept a margin inside the edge's straight part, else at its middle; past
        # a first part that straddles that edge, such as a name chip, while the edge has room.
        #
        # @param side [Symbol] One of Root::SIDES but :middle.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param aim [Integer, nil] The spot, from its left above or below its character, from its
        #   top beside it; nil for the middle.
        # @return [Integer] Where along the edge.
        def tail_spot(side, width, height, aim)
          room = tail_room(side)
          themed = @options[:color] == :theme
          half = themed ? TAIL_BASE : TAIL
          margin = (themed ? CORNER : 0) + half
          if side == :left || side == :right
            low = themed && straddled > room[0] ? straddled : room[0]
            high = height - room[2]
          else
            low = room[3]
            high = width - room[1]
            chip = TAIL_EDGES[side] == :top ? straddling_rect : nil
            low = [[chip.x + chip.width - @rect.x, high - 2 * margin].min, low].max if chip
          end
          return (low + high) / 2 if aim.nil?

          high - margin < low + margin ? low + margin : UI.within(aim, low + margin, high - margin)
        end

        # Tells where its tail leaves its body toward its character's spot (tail_spot), or with a pin
        # the pixels across and down from the head to the middle of the character's figure, in one
        # number (AIM_SPAN), which it draws anew only once that changed.
        #
        # @param aim [Integer] The character's spot along the side, see Root#taken.
        # @param side [Symbol] One of Root::SIDES, or a place of PIN_CORNERS.
        # @return [Integer, nil] The spot, nil without a tail or before it was laid out.
        def kept_aim(aim, side)
          return nil if side == :middle || @rect.nil?
          return tail_spot(side, @rect.width, @rect.height, aim) unless pinned?(side)
          return nil unless @aim_anchor && figure_box(@aim_anchor)

          frame = pin_frame(side)
          across = UI.within((@figure_left + @figure_right) / 2 - @spot_x - frame[4], 1 - AIM_SPAN, AIM_SPAN - 1)
          down = UI.within((@figure_top + @figure_bottom) / 2 - @spot_y - frame[5], 1 - AIM_SPAN, AIM_SPAN - 1)
          (across + AIM_SPAN) * 2 * AIM_SPAN + down + AIM_SPAN
        end

        # Tells where its body's top lies with :straddle: at the middle of its first part, such as a
        # name chip, which so straddles the top edge; at its own top without.
        #
        # @return [Integer] The pixels below its own top.
        def straddled
          rect = straddling_rect
          rect ? rect.y + rect.height / 2 - @rect.y : 0
        end

        # Tells where the top of its first part with :straddle lies, which straddles its top edge.
        #
        # @return [Integer] The pixels below its own top, 0 without :straddle, a part or a layout yet.
        def straddling_top
          rect = straddling_rect
          rect ? rect.y - @rect.y : 0
        end

        # Tells the box of its first part with :straddle, which straddles its top edge.
        #
        # @return [Rect, nil] The box on the screen, nil without :straddle, a part or a layout yet.
        def straddling_rect
          return nil unless @options[:straddle] && @rect

          first = self
          first = first.children.first while first.respond_to?(:children) && !first.children.empty?
          first.equal?(self) ? nil : first.rect
        end

        # Tells the room past its body at each side, by the side of its character it lies on: what
        # its pointer reaches past the edge toward its character, the pointer's whole room past
        # INSET at the others (padding); none on its character.
        #
        # @param side [Symbol] The side.
        # @return [Array<Integer>] Top, right, bottom and left.
        def tail_room(side)
          return NO_TAIL_ROOM if side == :middle

          @tail_rooms = {} unless @tail_room_for.equal?(@options)
          @tail_room_for = @options
          @tail_rooms[side] ||= begin
            inside = Bubble.pointer(@options)[0]
            Bubble.padding(@options).each_with_index.map { |room, edge| [room - (EDGE_ORDER[edge] == TAIL_EDGES[side] ? inside : INSET), 0].max }.freeze
          end
        end

        # Tells the room its tail keeps at the edges it does not leave from on a side of its
        # character, which stays empty: the room :flip or :sides keep for the other sides, and with
        # :straddle at its top the room above its first part, which then draws highest, or past the
        # tip of a tail it leaves its top from, where its body starts lower, at the middle of that part.
        #
        # @param side [Symbol] One of Root::SIDES.
        # @return [Array<Integer>] Top, right, bottom and left.
        def empty_room(side)
          return pin_room(side, false) if pinned?(side)

          @empty_rooms = {} unless @empty_for.equal?(@options)
          @empty_for = @options
          room = @empty_rooms[side] ||= tail_room(side).each_with_index.map { |each, edge| EDGE_ORDER[edge] == TAIL_EDGES[side] ? 0 : each }.freeze
          past = TAIL_EDGES[side] == :top ? straddled - tail_room(side)[0] : straddling_top
          return room unless past > room[0]

          kept = (@past_rooms ||= {})[side]
          return kept[2] if kept && kept[0] == past && kept[1].equal?(room)

          (@past_rooms[side] = [past, room, [past, room[1], room[2], room[3]].freeze])[2]
        end

        # Tells the room it covers nothing in on a side of its character: its empty room, and with
        # :straddle what lies above its body and its tail but its first part, such as a name chip,
        # which so counts by its lower half alone.
        #
        # @param side [Symbol] One of Root::SIDES.
        # @return [Array<Integer>] Top, right, bottom and left.
        def cover_room(side)
          return pin_room(side, true) if pinned?(side)

          room = empty_room(side)
          return room unless @options[:straddle]

          body = straddled - (TAIL_EDGES[side] == :top ? tail_room(side)[0] : 0)
          body > room[0] ? [body, room[1], room[2], room[3]] : room
        end

        # Tells where its body lies and its pin's head's middle at a place, in its own whole pixels,
        # the head on the corner the place hangs it from (PIN_CORNERS): the body's sides PIN_MARGIN
        # out from what it holds, its top at the middle of a name label that straddles it, and
        # pin_drop out from what it holds at the edge of the pin's corner; kept while its size and
        # its label's place stay the same, with its padding and how far its pin's head lies off the
        # figure (pin_spot), so a frame that changes nothing works nothing out.
        #
        # @param place [Symbol] One of PIN_CORNERS.
        # @return [Array<Integer>] The body's left, top, right and bottom, and the head's x and y.
        def pin_frame(place)
          pin_kept[3][place] ||= begin
            width = @rect.width
            height = @rect.height
            pad = pin_kept[4]
            corner = PIN_CORNERS[place]
            upper = corner == :top_left || corner == :top_right
            top = pin_kept[2] || pad[0] - (upper ? Bubble.pin_drop(@options, true) : PIN_MARGIN).round
            bottom = height - pad[2] + (upper ? PIN_MARGIN : Bubble.pin_drop(@options, false)).round
            left = pad[3] - PIN_MARGIN
            right = width - pad[1] + PIN_MARGIN
            [left, top, right, bottom, corner == :top_left || corner == :bottom_left ? left : right, upper ? top : bottom].freeze
          end
        end

        # Hands out what its pin's places are worked out from, made anew once its size, its name
        # label's place or its options changed: [width, height, the label's middle, the frames by
        # place (pin_frame), its padding, the pixels its pin's head lies off the figure].
        #
        # @return [Array] What it keeps.
        def pin_kept
          width = @rect.width
          height = @rect.height
          label = @options[:straddle] && straddling_rect ? straddled : nil
          kept = @pin_kept
          return kept if kept && kept[0] == width && kept[1] == height && kept[2] == label && kept[6].equal?(@options)

          @pin_kept = [width, height, label, {}, Bubble.padding(@options), (Bubble.pin_reach(@options[:pin]) + PIN_SHORT).round, @options]
        end

        # Tells the room at each side of it a place leaves empty: outside its body, its name label,
        # its pin's head and its point as the place points it (PIN_WAYS); or, to count the figures it
        # covers, outside its body alone.
        #
        # @param place [Symbol] One of PIN_CORNERS.
        # @param covering [Boolean] Whether it tells the room outside its body alone.
        # @return [Array<Integer>] Top, right, bottom and left.
        def pin_room(place, covering)
          frame = pin_frame(place)
          rooms = (@pin_rooms ||= {})
          key = covering ? -place.object_id : place.object_id
          kept = rooms[key]
          return kept[1] if kept && kept[0].equal?(frame)

          left, top, right, bottom = frame
          unless covering
            radius = Bubble.pin_side(@options[:pin]) / 2.0
            reach = follows? ? Bubble.pin_reach(@options[:pin]) : radius
            way = PIN_WAYS[place]
            left = [left, frame[4] - radius, frame[4] + way[0] * reach].min
            right = [right, frame[4] + radius, frame[4] + way[0] * reach].max
            top = [top, frame[5] - radius, frame[5] + way[1] * reach].min
            bottom = [bottom, frame[5] + radius, frame[5] + way[1] * reach].max
            chip = straddling_rect
            top = [top, chip.y - @rect.y].min if chip
          end
          room = [[top.floor, 0].max, [(@rect.width - right).floor, 0].max, [(@rect.height - bottom).floor, 0].max, [left.floor, 0].max].freeze
          rooms[key] = [frame, room]
          room
        end

        # Tells the boxes it draws in at a place, see Root#place_boxes; hanging from its pin two: its
        # body, with its name label where it keeps clear of the HUDs, and its pin, the head and the
        # point as the place points it, so the room between them counts for neither.
        #
        # @param side [Symbol] The side or the place.
        # @param covering [Boolean] Whether they count the characters it covers.
        # @return [Array<Array<Integer>>] The boxes, each [x, y, width, height] from its corner.
        def place_boxes(side, covering)
          return super unless pinned?(side)

          frame = pin_frame(side)
          boxes = (@pin_boxes ||= {})
          key = covering ? -side.object_id : side.object_id
          kept = boxes[key]
          return kept[1] if kept && kept[0].equal?(frame)

          left, top, right, bottom, x, y = frame
          chip = straddling_rect
          top = [top, chip.y - @rect.y].min if chip && !covering
          radius = Bubble.pin_side(@options[:pin]) / 2.0
          reach = follows? ? Bubble.pin_reach(@options[:pin]) : radius
          way = PIN_WAYS[side]
          head = [[x - radius, x + way[0] * reach].min.floor, [y - radius, y + way[1] * reach].min.floor]
          head << [x + radius, x + way[0] * reach].max.ceil - head[0] << [y + radius, y + way[1] * reach].max.ceil - head[1]
          placed = [[left, top, right - left, bottom - top].freeze, head.freeze].freeze
          boxes[key] = [frame, placed]
          placed
        end

        # The edge of a bubble its tail leaves from, by the side of its character it lies on.
        TAIL_EDGES = { :above => :bottom, :below => :top, :left => :right, :right => :left }

        # The edges of a bubble in the order of its room: top, right, bottom and left.
        EDGE_ORDER = [:top, :right, :bottom, :left].freeze

        # The room of a bubble without a tail.
        NO_TAIL_ROOM = [0, 0, 0, 0].freeze

        private

        # Tells the place it draws at: the one it took of its character while it follows one, else
        # its :side, also where it followed a character before standing where it is placed.
        #
        # @return [Symbol] The place.
        def drawn_place
          (follows? && followed_side) || @options[:side] || :above
        end

        # Tells whether it hangs from its pin at a place: with :pin, once laid out, at one of
        # PIN_CORNERS.
        #
        # @param place [Symbol, nil] The place.
        # @return [Boolean] Whether it does.
        def pinned?(place)
          @options[:pin] && @rect && PIN_CORNERS.key?(place) ? true : false
        end

        # Finds its place beside its character, noting the anchor its pin aims from (kept_aim).
        #
        # @param anchor [Hash] Where the character shows, see Game.anchor_of.
        def follow_spot(anchor)
          @aim_anchor = anchor
          super
        end

        # Notes the place it took and draws it anew as Root#taken does, and lays its name label at
        # the end of the top edge away from its pin (place_label), which moves it only once that
        # changed.
        #
        # @param side [Symbol] The place.
        # @param aim [Integer] The character's spot along the side, see Root#taken.
        def taken(side, aim)
          super
          place_label(side)
        end

        # Takes the place C# gave it, and lays its name label as its place asks (place_label).
        #
        # @param rect [Array<Integer>] Its left, top, width and height on the screen.
        def placed(rect)
          super
          place_label(drawn_place)
        end
        public :placed

        # Lays a name label that straddles its top edge at the end away from its pin's corner,
        # PIN_MARGIN in from the body's end: drawn that far from where the layout lays it, at the
        # start of the top edge.
        #
        # @param place [Symbol, nil] Its place.
        def place_label(place)
          return unless pinned?(place) && @options[:straddle]

          label = self
          label = label.children.first while label.respond_to?(:children) && !label.children.empty?
          return if label.equal?(self) || label.rect.nil?

          corner = PIN_CORNERS[place]
          shift = corner == :top_left || corner == :bottom_left ? pin_frame(place)[2] - PIN_MARGIN - (label.rect.x - @rect.x + label.rect.width) : 0
          shift = 0 if shift < 0
          label.offset = [shift, 0] unless label.offset[0] == shift
        end

        # Tells its left on a side of a character, see Root#side_left; at a pin's place where its pin's
        # head lies there (pin_spot).
        #
        # @param side [Symbol] The side or the place.
        # @param anchor [Hash] Where the character shows.
        # @param width [Integer] Its width less its empty room there.
        # @param gap [Integer] The pixels between it and the character.
        # @return [Integer] The left.
        def side_left(side, anchor, width, gap)
          return super unless pinned?(side) && follows? && pin_spot(side, anchor)

          @pin_x - pin_frame(side)[4] + empty_room(side)[3]
        end

        # Tells its top on a side of a character, see Root#side_top; at a pin's place where its pin's
        # head lies there (pin_spot), moved by the roots following the same tile before it.
        #
        # @param side [Symbol] The side or the place.
        # @param anchor [Hash] Where the character shows.
        # @param height [Integer] Its height less its empty room there.
        # @param gap [Integer] The pixels between it and the character.
        # @param stacked [Integer] The room the roots following the same tile before it took.
        # @return [Integer] The top.
        def side_top(side, anchor, height, gap, stacked)
          return super unless pinned?(side) && follows? && pin_spot(side, anchor)

          top = @pin_y - pin_frame(side)[5] + empty_room(side)[0]
          Root.side_of(side) == :below ? top + stacked : top - stacked
        end

        # Finds where its pin's head lies at a place of its character, into @pin_x and @pin_y: its
        # point's reach and PIN_SHORT off the character's figure (figure_box), over its middle above
        # and below it, and beside it a quarter of the figure down from its top, about its head.
        #
        # @param place [Symbol] One of PIN_CORNERS.
        # @param anchor [Hash] Where the character shows.
        # @return [Boolean] Whether the figure was found.
        def pin_spot(place, anchor)
          return false unless figure_box(anchor)

          off = pin_kept[5]
          case Root.side_of(place)
          when :above, :below
            @pin_x = (@figure_left + @figure_right) / 2
            @pin_y = Root.side_of(place) == :above ? @figure_top - off : @figure_bottom + off
          else
            @pin_x = place == :left ? @figure_left - off : @figure_right + off
            @pin_y = @figure_top + (@figure_bottom - @figure_top) / 4
          end
          true
        end

        # Finds the box its character's figure draws in over all its walk frames and directions
        # (Game.figure_bounds), into @figure_left, @figure_top, @figure_right and @figure_bottom, so
        # its pin stays put as the character steps or turns; kept from the anchor's corner, so
        # walking makes no objects.
        #
        # @param anchor [Hash] Where the character shows.
        # @return [Boolean] Whether it found a character.
        def figure_box(anchor)
          character = Game.character_of(@options[:follow])
          return false unless character

          name = character.respond_to?(:character_name) ? character.character_name : nil
          index = character.respond_to?(:character_index) ? character.character_index : 0
          size = anchor[:width] * AIM_SPAN + anchor[:height]
          @figure_insets = nil unless @figure_of.equal?(character) && @figure_name.equal?(name) && @figure_index == index && @figure_size == size
          @figure_of = character
          @figure_name = name
          @figure_index = index
          @figure_size = size
          left = anchor[:x] - anchor[:width] / 2
          top = anchor[:y] - anchor[:height]
          insets = (@figure_insets ||= begin
            box = Game.figure_bounds(character, anchor)
            [box[0] - left, box[1] - top, box[2], box[3]].freeze
          end)
          @figure_left = left + insets[0]
          @figure_top = top + insets[1]
          @figure_right = @figure_left + insets[2]
          @figure_bottom = @figure_top + insets[3]
          true
        end

        # Tells that it follows a character, with or without one yet, unless it stands where it is
        # placed (:point => false).
        #
        # @return [Boolean] Whether it does.
        def follows?
          @options[:point] != false
        end

        # Tells whether it stays where it is this frame instead of following its character: with
        # :stay, once placed, while the character's figure does not show (Game.figure_shows?); it
        # draws its pointer anew as that turns, without its point while it stays.
        #
        # @param target [Object] Its :follow.
        # @param anchor [Hash, nil] Where the character shows, see Game.anchor_of.
        # @return [Boolean] Whether it stays.
        def stays?(target, anchor)
          return false unless @options[:stay] && @follow_shift

          stays = !Game.figure_shows?(target, anchor)
          return stays if stays == (@stayed ? true : false)

          @stayed = stays
          redraw
          stays
        end

        # Follows a changed option: a new fill draws what it holds anew, whose text color follows it.
        #
        # @param name [Symbol] The option.
        def changed(name)
          super
          @children.each { |child| child.redraw } if name == :color
        end

        # Tells the color its body draws in: its :color at OPACITY, an animated color whole as it
        # moves.
        #
        # @param canvas [Canvas] Where it draws.
        # @return [Symbol, Color] The color.
        def body_color(canvas)
          color = @options[:color]
          return color if color.is_a?(Symbol) && canvas.palette.animated(color)

          Style.see_through(canvas.color(color), OPACITY)
        end
      end

      # An arrow at the screen's edge toward a character, or a tile ([x, y]), while it is off the
      # screen, with :text on a plate inside the screen; on the screen it fades out. The line starts
      # at :from (the player unless told), keeps :margin (14 pixels, or [top, right, bottom, left])
      # from the edges of the room the parts docked along the screen's edges leave free; C#'s tree
      # takes no margin of it, as it places itself by :at. Its angle steps by 10 degrees, and it
      # slides in as it fades in.
      class Marker < Box
        # Tells the defaults of the options: toward nothing, from the player, under the windows.
        #
        # @return [Hash] The defaults.
        def self.defaults
          super.merge(:target => nil, :text => "", :color => :text, :from => :player, :margin => 14, :frame => false, :mouse => false, :z => Z[:arrows],
                      :fade => true)
        end

        options :target, :text, :color, :from, :margin

        # Points it for the frame: where its target lies off the screen it shows at the edge, else it
        # hides. Called before every frame's layout.
        def follow_place
          to = spot_of(@options[:target])
          from = spot_of(@options[:from])
          on = to && from && !on_screen?(to) ? place_toward(from, to) : nil
          @away = on.nil?
          return unless on

          @placed = on
          at = [on[0] + on[3], on[1] + on[4]]
          self.at = at unless at == @options[:at]
          size = [on[5], on[6]]
          self.size = size unless size == @options[:size]
          slide
          redraw unless on[2] == @angle
          @angle = on[2]
        end

        # Tells the properties C#'s tree lays it out by, without a margin, which it keeps from the
        # screen's edges itself.
        #
        # @return [Hash{String => Object}] The properties.
        def node_props
          props = super
          props["margin"] = NO_ROOM
          props
        end

        # Draws its triangle, the arrow of its angle placed in its picture, and its plate with its text.
        #
        # @param canvas [Canvas] Where it draws.
        def draw(canvas)
          return unless @placed

          arrow = Markers.arrow(@placed[2])
          Markers.fill(canvas, arrow[4], @options[:color], arrow[0] - @placed[3], arrow[1] - @placed[4]) if arrow
          text = @options[:text].to_s
          return if text.empty?

          canvas.fill(@placed[7], @placed[8], plate_width, Markers::PLATE_HEIGHT, :plate)
          canvas.text(@placed[7], @placed[8], plate_width, Markers::PLATE_HEIGHT, text, :size => :small, :align => :center)
        end

        private

        # Tells where it shows toward a spot, asking C# only once what that is worked out from
        # changed, since it follows the spot every frame.
        #
        # @param from [Array<Integer>] Where its line starts on the screen.
        # @param to [Array<Integer>] Where it points.
        # @return [Array, nil] Its place, see Markers.place.
        def place_toward(from, to)
          asked = Markers.asked(from, to, sides_of(@options[:margin]), plate_width)
          @answer = Markers.place(asked) unless asked == @asked
          @asked = asked
          @answer
        end

        # Tells whether it hides now: while its target is on the screen or gone, besides the hiding
        # of every root.
        #
        # @return [Boolean] Whether it does.
        def hidden_now?
          @away || super
        end

        # Shifts it toward the edge while it fades in, the slide's share as much as the fade has left.
        def slide
          share = 1.0 - (@fade || Component::OPAQUE).to_f / Component::OPAQUE
          @options[:offset] = [(@placed[9] * share).round, (@placed[10] * share).round]
        end

        # Tells the plate's width around its text.
        #
        # @return [Integer] The pixels.
        def plate_width
          text = @options[:text].to_s
          text.empty? ? 0 : UI.text_width(UI.font_bitmap(Style::SMALL_SIZE), text) + 2 * Style::PAD
        end

        # Tells where a character, :player or a tile lies on the screen: the middle of its tile.
        #
        # @param target [Symbol, Game_Character, Array<Integer>, nil] What.
        # @return [Array<Integer>, nil] The x and y, nil for nothing that shows.
        def spot_of(target)
          Screen::Layer.placed(target) { MapZoom.spot_on_screen(target) { world_spot(target) } }
        end

        # Tells where a character, :player or a tile lies on the map's world, see spot_of.
        #
        # @param target [Symbol, Game_Character, Array<Integer>, nil] What.
        # @return [Array<Integer>, nil] The x and y, nil for nothing that shows.
        def world_spot(target)
          if target.is_a?(Array)
            return nil unless $game_map

            tile = Screen::Tilemap::TILE
            return [($game_map.adjust_x(target[0]) * tile + tile / 2).round, ($game_map.adjust_y(target[1]) * tile + tile / 2).round]
          end
          anchor = Game.anchor_of(target)
          anchor && [anchor[:x], anchor[:y] - Screen::Tilemap::TILE / 2]
        end

        # Tells whether a spot lies on the screen.
        #
        # @param spot [Array<Integer>] The spot.
        # @return [Boolean] Whether it does.
        def on_screen?(spot)
          spot[0] >= 0 && spot[1] >= 0 && spot[0] < Graphics.width && spot[1] < Graphics.height
        end
      end

      module Markers
        # The height of a marker's plate, MarkerModel.PlateHeight.
        PLATE_HEIGHT = 20
      end
    end
  end
end
