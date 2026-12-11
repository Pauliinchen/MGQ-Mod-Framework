#----------------------------------------------------------------
#  color_hive.rbx
#
#  Changelog:
#      Paulinchen  2026-12-11: Framed the lit hexagon in the frame every part has
#                            - Drew the lit hexagon's frame through the canvas' framed hexagon
#      Paulinchen  2026-12-02: Told the size of a hive without a hive made, which the Theme window sizes its column by
#                            - Took a hexagon's corners from the canvas' shapes of equal sides
#                            - Drew the hive as a plane, which the color field and the brightness bar are too
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # A spot of a shape the player picks, such as a hexagon of a hive or a cell of a color field:
      # C#'s tree moves the spot by the arrows, which stop at the shape's edge, picks the spot under
      # a press and a drag, and tells the spot under the resting pointer. Its :shape is
      # ["hive", rings] or ["grid", columns, rows, key step], see PlaneShape in C#; its :spot the
      # spot the keys stand on, -1 for none.
      #
      # Events: spot (the spot the arrows moved to), pick (the spot a press or a drag picked), done
      # (the spot, once a press or a drag ended), confirm (on confirm).
      class Plane < Component
        # The component's kind in C#'s tree.
        KIND = "plane"

        # Tells the defaults of the options: no shape, no spot.
        #
        # @return [Hash] The defaults.
        def self.defaults
          super.merge(:shape => nil, :spot => -1)
        end

        # Tells which properties of C#'s tree each option sets.
        #
        # @return [Hash{Symbol => Array<String>}] The properties by option.
        def self.node_keys
          super.merge(:shape => ["plane"], :spot => ["number"])
        end

        options :shape, :spot

        # @return [Integer, nil] The spot under the resting pointer, nil for none.
        attr_reader :hover

        # Tells the properties C#'s tree walks it by: its shape and its spot.
        #
        # @return [Hash{String => Object}] The properties.
        def node_props
          super.update("plane" => shape, "number" => spot.to_i)
        end

        # Takes an event of C#'s tree: the spot the arrows moved to or the pointer picked, the end of
        # a press or a drag, confirm, and the spot under the resting pointer, which it draws lit.
        #
        # @param name [String] The event.
        # @param values [Array] Its value, if it has one.
        def receive(name, *values)
          case name
          when "spot", "pick"
            @options[:spot] = values[0]
            redraw
            emit(name.to_sym, values[0])
          when "done" then emit(:done, values[0])
          when "click" then emit(:confirm)
          when "preview"
            @hover = values[0]
            redraw
          else super
          end
        end
      end

      # The hive of a color picker, after the Office Colors dialog: hexagons in one big hexagon,
      # white in the middle and darker ring by ring, the hue the direction from the middle, and a
      # band of greys under it. C#'s HiveModel owns the hexagons, their places, the hexagon an arrow
      # moves to and the one under the pointer; this part draws them, sharp at the screen's real
      # pixels, and tells its picker the color picked.
      #
      # The picked hexagon wears a white frame inside a black line, the hexagon of the keys' cursor
      # and the one under the pointer a frame in the look's Highlight.
      #
      # Events: pick (the color as "#RRGGBB", at once on each change: a press, every hexagon a drag
      # passes, confirm), done (the color, once a press or a drag ended or confirm picked).
      class Hive < Plane
        # The topic of PickerTopics in C# that lays the hive out.
        TOPIC = "ui.picker.hive"

        # The rings around the middle hexagon: 331 hexagons and 21 greys.
        RINGS = 10

        # The height of a hexagon, flat side to flat side.
        CELL = 12

        # Thousandths in a pixel, which C# tells the hive's places in.
        MILLI = 1000.0

        # The hives C# laid out, by their rings and room in real pixels.
        @laid = {}

        # The hexagons' colors as "#RRGGBB", by the hive's rings.
        @colors = {}

        # Hands out a hive laid out in a room, asked of C# once per rings and room.
        #
        # @param rings [Integer] The rings.
        # @param width [Integer] The room's width in real pixels.
        # @param height [Integer] The room's height in real pixels.
        # @return [Hash, nil] {"size", "side", "cells"}, see PickerTopics.HiveTopic; nil without the DLL.
        def self.laid(rings, width, height)
          key = [rings, width, height]
          return @laid[key] if @laid.key?(key)
          return nil unless Mod_Framework.available? && Mod_Framework.bridge.has?(TOPIC)

          @laid[key] = Mod_Framework.bridge.call(TOPIC, key)
        end

        # Hands out the hexagons' colors, worked out once per rings: a hexagon's hue at its
        # lightness, a grey as its grey.
        #
        # @param rings [Integer] The rings.
        # @return [Array<String>] Each "#RRGGBB" in the order of C#'s cells, empty without the DLL.
        def self.colors(rings)
          @colors[rings] ||= begin
            hive = laid(rings, 1, 1)
            (hive ? hive["cells"] : []).map do |_x, _y, hue, light, grey|
              ColorPicker.hex(grey >= 0 ? Color.new(grey, grey, grey) : Colors.lit(hue, light))
            end
          end
        end

        # Tells the size of a hive with its greys at hexagons of CELL pixels.
        #
        # @param rings [Integer] The rings.
        # @return [Array<Integer>] Its width and height; a hexagon's square without the DLL.
        def self.size(rings = RINGS)
          hive = laid(rings, 1, 1)
          hive ? hive["size"].map { |side| (side * CELL / MILLI).ceil } : [CELL, CELL]
        end

        # Tells the defaults of the options: a hive of RINGS rings, no color picked.
        #
        # @return [Hash] The defaults.
        def self.defaults
          super.merge(:value => nil, :rings => RINGS)
        end

        # Tells which properties of C#'s tree each option sets: the picked color its spot, the
        # rings its shape and size.
        #
        # @return [Hash{Symbol => Array<String>}] The properties by option.
        def self.node_keys
          super.merge(:value => ["number"], :rings => ["plane", "measured"])
        end

        options :rings

        # Tells the color picked.
        #
        # @return [String, nil] The color as "#RRGGBB", nil for none.
        def value
          @options[:value]
        end

        # Picks a color without telling it; the keys' cursor goes onto its hexagon, if one holds it.
        #
        # @param color [String, nil] The color as "#RRGGBB".
        def value=(color)
          @options[:spot] = -1
          set_option(:value, color)
        end

        # Tells the properties C#'s tree walks the hive by: its shape, and the hexagon the keys stand
        # on, else the one picked, else -1, from which an arrow starts in the middle.
        #
        # @return [Hash{String => Object}] The properties.
        def node_props
          super.update("plane" => ["hive", rings], "number" => cursor || spot_of(value) || -1)
        end

        # Takes an event of C#'s tree: a hexagon picked by the pointer picks its color, the end of a
        # press or a drag tells done, and confirm picks the hexagon of the keys' cursor; the rest as
        # a plane takes them.
        #
        # @param name [String] The event.
        # @param values [Array] Its value, if it has one.
        def receive(name, *values)
          case name
          when "pick" then pick_spot(values[0])
          when "done" then emit(:done, value)
          when "click" then pick_cursor
          else super
          end
        end

        # Tells its size: the hive with its greys at hexagons of CELL pixels.
        #
        # @return [Array<Integer>] Its width and height.
        def measure
          Hive.size(rings)
        end

        # Draws the hive from the picture of its hexagons, then the frames of the hexagon under the
        # pointer, the keys' cursor and the picked hexagon.
        #
        # @param canvas [Canvas] Where it draws.
        def draw(canvas)
          hive = laid_for(canvas)
          return unless hive

          canvas.blt(0, 0, sheet(canvas, hive))
          scale = canvas.real_scale.to_f
          side = hive["side"] / MILLI / scale
          picked = spot_of(value)
          [hover, (focused? ? cursor || picked : nil)].compact.uniq.each { |lit| frame(canvas, hive, lit, side, scale, true) }
          frame(canvas, hive, picked, side, scale, false) if picked
        end

        # Frees the picture of its hexagons with it.
        def dispose
          @sheet.dispose if @sheet && !@sheet.disposed?
          @sheet = nil
          super
        end

        private

        # Tells the hive laid out in the canvas' room at its real pixels.
        #
        # @param canvas [Canvas] Where it draws.
        # @return [Hash, nil] The hive, nil without the DLL.
        def laid_for(canvas)
          scale = canvas.real_scale
          Hive.laid(rings, (canvas.width * scale).round, (canvas.height * scale).round)
        end

        # Hands out the picture of its hexagons, painted anew once its room, scale or field color
        # changed: each hexagon on the look's field color, which parts them by a real pixel.
        #
        # @param canvas [Canvas] Where it draws.
        # @param hive [Hash] The hive laid out.
        # @return [Bitmap] The picture.
        def sheet(canvas, hive)
          field = canvas.color(:field)
          key = [canvas.width, canvas.height, canvas.real_scale, field.red, field.green, field.blue]
          return @sheet if @sheet && !@sheet.disposed? && key == @sheet_key

          @sheet.dispose if @sheet && !@sheet.disposed?
          @sheet = Bitmap.new(canvas.width, canvas.height)
          @sheet_key = key
          paint = Canvas.new(self, SkinSurface.new(@sheet, rect.x, rect.y))
          scale = canvas.real_scale.to_f
          side = hive["side"] / MILLI / scale
          colors = Hive.colors(rings)
          hive["cells"].each_with_index do |(x, y), index|
            middle = [x / MILLI / scale, y / MILLI / scale]
            paint.polygon(corners(middle, side), field)
            paint.polygon(corners(middle, side - inset(1, scale)), Colors.given(colors[index]))
          end
          @sheet
        end

        # Draws a frame round a hexagon: a lit one in the frame every part has, the picked one white
        # inside a black line.
        #
        # @param canvas [Canvas] Where it draws.
        # @param hive [Hash] The hive laid out.
        # @param spot [Integer, nil] The hexagon.
        # @param side [Float] A hexagon's middle to a corner.
        # @param scale [Float] The real pixels in a pixel.
        # @param lit [Boolean] Whether it is lit, else picked.
        def frame(canvas, hive, spot, side, scale, lit)
          cell = spot && spot >= 0 && hive["cells"][spot]
          return unless cell

          middle = [cell[0] / MILLI / scale, cell[1] / MILLI / scale]
          color = Colors.given(Hive.colors(rings)[spot])
          return canvas.framed_hexagon(middle[0], middle[1], side, color) if lit

          canvas.polygon(corners(middle, side), Color.new(0, 0, 0))
          canvas.polygon(corners(middle, side - inset(1, scale)), Color.new(255, 255, 255))
          canvas.polygon(corners(middle, side - inset(1, scale) - inset(scale, scale)), color)
        end

        # Tells the corners of a hexagon with flat sides at its top and bottom.
        #
        # @param middle [Array<Float>] Its middle's left and top.
        # @param side [Float] Its middle to a corner.
        # @return [Array<Array<Float>>] Its six corners.
        def corners(middle, side)
          Canvas.round_corners(middle[0], middle[1], side, 6)
        end

        # Tells how much a hexagon's middle to a corner shrinks for its sides to move in by some real
        # pixels.
        #
        # @param pixels [Numeric] The real pixels.
        # @param scale [Float] The real pixels in a pixel.
        # @return [Float] The pixels.
        def inset(pixels, scale)
          Canvas.hexagon_inset(pixels / scale)
        end

        # Finds the hexagon that holds a color.
        #
        # @param color [String, nil] The color as "#RRGGBB".
        # @return [Integer, nil] The hexagon, nil for none.
        def spot_of(color)
          color && Hive.colors(rings).index(color)
        end

        # Tells the hexagon the keys' cursor stands on.
        #
        # @return [Integer, nil] The hexagon, nil for none.
        def cursor
          spot >= 0 ? spot : nil
        end

        # Picks the hexagon the pointer pressed or dragged onto and tells it.
        #
        # @param picked [Integer] The hexagon.
        def pick_spot(picked)
          @options[:spot] = picked
          color = Hive.colors(rings)[picked]
          return unless color

          @options[:value] = color
          redraw
          emit(:pick, color)
        end

        # Picks the hexagon of the keys' cursor as confirm did, and tells it done.
        def pick_cursor
          picked = cursor || spot_of(value)
          return unless picked

          pick_spot(picked)
          emit(:done, value)
        end
      end
    end
  end
end
