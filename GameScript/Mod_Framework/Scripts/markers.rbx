#----------------------------------------------------------------
#  markers.rbx
#
#  Changelog:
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
      # :follow is nil.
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
        #   (:theme for the theme's box), :width (the widest), :seconds and the options of a root.
        def initialize(options = {})
          widest = options[:width] || WIDTH
          super({ :min_size => [2 * (INSET + Bubble.tail(options)), 0] }.merge(options.reject { |key, _value| key == :width }).merge(:max_size => [widest, nil], :padding => Bubble.padding(options)))
        end

        # Tells the room around what a bubble holds: INSET, and its tail's room on the side toward
        # its character, on both sides of that axis where :flip may turn it, or on each of :sides.
        #
        # @param options [Hash] Its :side, :flip and :sides.
        # @return [Array<Integer>] Top, right, bottom and left.
        def self.padding(options)
          side = options[:side] || :above
          sides = options[:sides] || (options[:flip] ? [side, Root::FLIPPED[side]] : [side])
          sides = sides.select { |each| TAIL_SIDES.key?(each) }
          return [INSET] * 4 if sides.empty?

          room = TAIL_SIDES.values_at(*sides).inject { |sum, each| sum.zip(each).map { |one, other| [one, other].max } }
          tail = Bubble.tail(options)
          room.map { |each| INSET + each * tail }
        end

        # Tells how far a bubble's tail reaches toward its character: further for the theme's box.
        #
        # @param options [Hash] Its :color.
        # @return [Integer] The pixels.
        def self.tail(options)
          options[:color] == :theme ? THEME_TAIL : TAIL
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

        # Draws its body in its color with a dark edge and its tail toward the character, a little
        # see-through, and what it holds whole; with :color => :theme the theme's box with rounded
        # corners, its tail of a piece with it.
        #
        # @param canvas [Canvas] Where it draws.
        def draw(canvas)
          side = followed_side || @options[:side] || :above
          return draw_themed(canvas, side) if @options[:color] == :theme

          room = tail_room(side)
          body = [room[3], room[0], canvas.width - room[1] - room[3], canvas.height - room[0] - room[2]]
          fill = body_color(canvas)
          canvas.fill(body[0], body[1], body[2], body[3], fill)
          canvas.outline(body[0], body[1], body[2], body[3], Style.see_through(DARK, OPACITY))
          draw_container(canvas)
          return if side == :middle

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
        def draw_themed(canvas, side)
          room = tail_room(side)
          body = canvas.real_edges([room[3], [room[0], straddled].max, canvas.width - room[1], canvas.height - room[2]])
          tail = side == :middle ? nil : [TAIL_EDGES[side], THEME_TAIL, TAIL_BASE, tail_spot(side, canvas.width, canvas.height, followed_aim)]
          steps = canvas.quarter_steps(CORNER)
          canvas.framed_polygon(:back) { |inset| Canvas.rounded_box(body, CORNER, tail, inset, steps) }
          draw_container(canvas)
        end

        # Tells where along the edge of its body its tail leaves from on a side of its character: at
        # a spot it aims at, kept a margin inside the edge's straight part, else at its middle.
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
          if side == :left || side == :right
            low = themed && straddled > room[0] ? straddled : room[0]
            high = height - room[2]
          else
            low = room[3]
            high = width - room[1]
          end
          return (low + high) / 2 if aim.nil?

          margin = themed ? CORNER + TAIL_BASE : TAIL
          high - margin < low + margin ? low + margin : UI.within(aim, low + margin, high - margin)
        end

        # Tells where its tail leaves its body toward its character's spot (tail_spot), which it
        # draws anew only once that changed.
        #
        # @param aim [Integer] The character's spot along the side, see Root#taken.
        # @param side [Symbol] One of Root::SIDES.
        # @return [Integer, nil] The spot, nil without a tail or before it was laid out.
        def kept_aim(aim, side)
          side == :middle || @rect.nil? ? nil : tail_spot(side, @rect.width, @rect.height, aim)
        end

        # Tells where its body's top lies with :straddle: at the middle of its first part, such as a
        # name chip, which so straddles the top edge; at its own top without.
        #
        # @return [Integer] The pixels below its own top.
        def straddled
          return 0 unless @options[:straddle] && @rect

          first = self
          first = first.children.first while first.respond_to?(:children) && !first.children.empty?
          rect = first.equal?(self) ? nil : first.rect
          rect ? rect.y + rect.height / 2 - @rect.y : 0
        end

        # Tells the room its tail takes at each side of its body, by the side of its character it
        # lies on: none on its character.
        #
        # @param side [Symbol] The side.
        # @return [Array<Integer>] Top, right, bottom and left.
        def tail_room(side)
          return NO_TAIL_ROOM if side == :middle

          @tail_room = nil unless @tail_room_for.equal?(@options)
          @tail_room_for = @options
          @tail_room ||= Bubble.padding(@options).map { |each| each - INSET }.freeze
        end

        # Tells the room its tail keeps at the edges it does not leave from on a side of its
        # character, which stays empty: the room :flip or :sides keep for the other sides.
        #
        # @param side [Symbol] One of Root::SIDES.
        # @return [Array<Integer>] Top, right, bottom and left.
        def empty_room(side)
          @empty_rooms = {} unless @empty_for.equal?(@options)
          @empty_for = @options
          @empty_rooms[side] ||= tail_room(side).each_with_index.map { |room, edge| EDGE_ORDER[edge] == TAIL_EDGES[side] ? 0 : room }.freeze
        end

        # Tells the room it covers nothing in on a side of its character: its empty room, and with
        # :straddle what lies above its body and its tail but its first part, such as a name chip,
        # which so counts by its lower half alone.
        #
        # @param side [Symbol] One of Root::SIDES.
        # @return [Array<Integer>] Top, right, bottom and left.
        def cover_room(side)
          room = empty_room(side)
          return room unless @options[:straddle]

          body = straddled - (TAIL_EDGES[side] == :top ? THEME_TAIL : 0)
          body > room[0] ? [body, room[1], room[2], room[3]] : room
        end

        # The edge of a bubble its tail leaves from, by the side of its character it lies on.
        TAIL_EDGES = { :above => :bottom, :below => :top, :left => :right, :right => :left }

        # The edges of a bubble in the order of its room: top, right, bottom and left.
        EDGE_ORDER = [:top, :right, :bottom, :left].freeze

        # The room of a bubble without a tail.
        NO_TAIL_ROOM = [0, 0, 0, 0].freeze

        private

        # Tells that it follows a character, with or without one yet.
        #
        # @return [Boolean] True.
        def follows?
          true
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
