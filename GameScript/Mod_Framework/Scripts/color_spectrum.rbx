#----------------------------------------------------------------
#  color_spectrum.rbx
#
#  Changelog:
#      Paulinchen  2026-12-11: Framed the color shown and the brightness bar in the frame every part has
#      Paulinchen  2026-12-10: Made the column of the hex field, the mode select and the number fields an area of its own
#      Paulinchen  2026-12-02: Painted the color field at full value always, the brightness bar alone darkening the color
#                            - Drew the names of the number fields at their own size, the room for them left to the layout
#                            - Took the ring's circle from the canvas' shapes of equal sides
#                            - Showed the mode picked by a call on the mode select too
#                            - Left the arrows off the number fields and named them in the small font, so their names fit beside them
#                            - Narrowed the color field, so the number fields show three digits
#                            - Drew a number field's name smaller until it fits, such as Saturation
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # The color picker of Windows 11 (WinUI's ColorPicker) inside a ColorPicker with :spectrum: a
      # color field with the hues across, fading to white downward; a bar of the color; a
      # brightness bar with the slider's knob; a "#RRGGBB" field; a mode select of RGB and HSV; and
      # three number fields, Red, Green and Blue or Hue, Saturation and Value. Every part shows the
      # same color, and a change of any of them picks it at once. It keeps the hue and the
      # saturation of a grey or of black, which their red, green and blue do not hold, so the field
      # stays where the player left it.
      #
      # Events: pick (the color as "#RRGGBB", at once on each change), done (the color, once a press
      # or a drag ended, a field took Enter or a number changed).
      class Spectrum < Stack
        # The size of the color field.
        FIELD = [84, 118]

        # The width of the bar of the color and of the brightness bar.
        PREVIEW = 12
        BAR = 6

        # The width of a number field.
        NUMBER = 44

        # The field's columns of hue, 0 to 360, and rows of saturation, 100 at the top to 0, and
        # what an arrow steps over both and the brightness bar.
        HUES = 361
        STEPS = 101
        KEY_STEP = 5

        # The modes of the number fields: each field's name and its largest number.
        MODES = { "RGB" => [["Red", 255], ["Green", 255], ["Blue", 255]], "HSV" => [["Hue", 359], ["Saturation", 100], ["Value", 100]] }

        # The characters the "#RRGGBB" field types.
        HEX_CHARACTERS = /[#0-9a-f]/i

        # Tells the defaults of the options: a column of no color in RGB.
        #
        # @return [Hash] The defaults.
        def self.defaults
          super.merge(:layout => :column, :gap => Style::GAP, :value => nil, :mode => "RGB")
        end

        options :mode

        # Makes the field, the bars, the "#RRGGBB" field, the mode select and the number fields.
        #
        # @param options [Hash] :value, :mode and the options of a container.
        def initialize(options = {})
          super
          @hsv = [0, 0, 0]
          top = add(Stack.new(:layout => :row, :gap => Style::GAP))
          @field = top.add(ColorField.new(:size => FIELD, :shape => ["grid", HUES, STEPS, KEY_STEP]))
          @preview = top.add(ColorBar.new(:size => [PREVIEW, FIELD[1]]))
          @bar = top.add(BrightnessBar.new(:size => [BAR + 2 * BrightnessBar::KNOB, FIELD[1]], :shape => ["grid", 1, STEPS, KEY_STEP]))
          # An area of its own, as the field and the bar beside it are, so the jump keybind reaches them from it.
          column = top.add(Stack.new(:layout => :column, :gap => Style::GAP, :grow => 1, :area => true))
          @hex = column.add(TextField.new(:allowed => HEX_CHARACTERS, :max_length => 7, :confirm_to_type => true))
          @mode = column.add(Dropdown.new(:items => MODES.keys.map { |mode| { :text => mode, :value => mode } }, :values => [@options[:mode]],
                                          :multi => false, :count_text => nil, :acts => true))
          @numbers = (0...3).map do
            row = column.add(Stack.new(:layout => :row, :gap => Style::GAP))
            number = row.add(NumericField.new(:min => 0, :max => 255, :width => NUMBER, :arrows => false))
            row.add(Label.new(:color => :system, :grow => 1))
            number
          end
          wire
          self.value = @options[:value]
        end

        # Tells the color shown.
        #
        # @return [String, nil] The color as "#RRGGBB", nil for none.
        def value
          @options[:value]
        end

        # Shows a color without telling it; a grey keeps the hue and a black the saturation shown
        # before.
        #
        # @param color [String, Integer, Symbol, Array, nil] The color, see ColorPicker.hex.
        def value=(color)
          hex = ColorPicker.hex(color, palette)
          @options[:value] = hex
          if hex
            hue, saturation, bright = Colors.hsv_of(Colors.given(hex))
            @hsv = [saturation.zero? || bright.zero? ? @hsv[0] : hue, bright.zero? ? @hsv[1] : saturation, bright]
          end
          show
        end

        # Tells the hue, saturation and value shown.
        #
        # @return [Array<Integer>] The hue 0 to 360, the saturation and the value 0 to 100.
        def hsv
          @hsv.dup
        end

        private

        # Follows its parts: the field sets the hue and the saturation, the bar the value, the
        # "#RRGGBB" field and the number fields the color, the mode select the number fields' mode.
        def wire
          @field.on(:spot) { |spot| from_field(spot) }
          @field.on(:pick) { |spot| from_field(spot) }
          @field.on(:done) { done }
          @bar.on(:spot) { |spot| from_bar(spot) }
          @bar.on(:pick) { |spot| from_bar(spot) }
          @bar.on(:done) { done }
          @bar.on(:wheel) { |notches| from_bar(UI.within(@bar.spot - notches * KEY_STEP, 0, STEPS - 1)) }
          @hex.on(:submit) { |text| from_hex(text) }
          @mode.on(:change) { |values| switch_mode(values.first) }
          @numbers.each { |number| number.on(:change) { from_numbers } }
        end

        # Takes a cell of the field: its hue and saturation at the value shown.
        #
        # @param spot [Integer] The cell.
        def from_field(spot)
          @hsv = [spot % HUES, STEPS - 1 - spot / HUES, @hsv[2]]
          picked(Colors.hsv(*@hsv))
        end

        # Takes a cell of the brightness bar: its value at the hue and saturation shown.
        #
        # @param spot [Integer] The cell.
        def from_bar(spot)
          @hsv = [@hsv[0], @hsv[1], STEPS - 1 - spot]
          picked(Colors.hsv(*@hsv))
        end

        # Takes the "#RRGGBB" field's text after Enter: six digits pick their color, anything else
        # buzzes and puts the color shown back.
        #
        # @param text [String] The text.
        def from_hex(text)
          typed = text.to_s.strip
          typed = "##{typed}" unless typed.start_with?("#")
          color = Colors.given(typed.upcase)
          unless color
            Sound.play_buzzer
            return show
          end

          self.value = ColorPicker.hex(color)
          emit(:pick, value)
          done
        end

        # Takes the number fields: their red, green and blue, or hue, saturation and value.
        def from_numbers
          parts = @numbers.map { |number| number.value.to_i }
          if @options[:mode] == "HSV"
            @hsv = parts
            picked(Colors.hsv(*parts))
          else
            self.value = ColorPicker.hex(Color.new(*parts))
            emit(:pick, value)
          end
          done
        end

        # Shows a color picked by the field or the bar, keeping their hue and saturation, and tells
        # it.
        #
        # @param color [Color] The color.
        def picked(color)
          @options[:value] = ColorPicker.hex(color)
          show
          emit(:pick, value)
        end

        # Tells the color as done, such as for the Recent row.
        def done
          emit(:done, value) if value
        end

        # Switches the number fields to RGB or HSV.
        #
        # @param mode [String] The mode.
        def switch_mode(mode)
          return unless MODES.key?(mode)

          @options[:mode] = mode
          @mode.values = [mode] unless @mode.values == [mode]
          show
        end

        # Shows the color on every part: the field's ring and its value, the bars, the text and the
        # number fields with their names.
        def show
          return unless @numbers

          color = value && Colors.given(value)
          hue, saturation, bright = @hsv
          @field.spot = (STEPS - 1 - saturation) * HUES + hue
          @field.color = color
          @preview.color = color
          @bar.spot = STEPS - 1 - bright
          @bar.top = Colors.hsv(hue, saturation, 100)
          @hex.text = value.to_s
          parts = @options[:mode] == "HSV" ? @hsv : (color ? [color.red, color.green, color.blue].map { |part| part.to_i } : [0, 0, 0])
          MODES[@options[:mode]].each_with_index do |(name, most), index|
            @numbers[index].max = most
            @numbers[index].value = parts[index]
            @numbers[index].parent.children.last.text = name
          end
        end
      end

      # The color field of a Spectrum: the hues from left to right, fading to white downward, always
      # at full value as the Windows 11 picker draws it, the brightness bar alone darkening the color,
      # with a white ring in black lines at the color shown.
      class ColorField < Plane
        # The value the field paints its hues and saturations at.
        VALUE = 100

        # The ring's outer radius and its line.
        RING = 6

        # The corners a ring's circle takes.
        ROUND = 24

        # Tells the defaults of the options: no color shown.
        #
        # @return [Hash] The defaults.
        def self.defaults
          super.merge(:color => nil)
        end

        options :color

        # Draws the field from its picture, then the ring at the spot.
        #
        # @param canvas [Canvas] Where it draws.
        def draw(canvas)
          canvas.blt(0, 0, sheet(canvas))
          return if spot < 0

          x = (spot % Spectrum::HUES) * (canvas.width - 1) / (Spectrum::HUES - 1).to_f
          y = (spot / Spectrum::HUES) * (canvas.height - 1) / (Spectrum::STEPS - 1).to_f
          canvas.polygon(circle(x, y, RING), Color.new(0, 0, 0))
          canvas.polygon(circle(x, y, RING - 1), Color.new(255, 255, 255))
          canvas.polygon(circle(x, y, RING - 3), Color.new(0, 0, 0))
          canvas.polygon(circle(x, y, RING - 4), @options[:color] || Color.new(0, 0, 0))
        end

        # Frees the picture of the field with it.
        def dispose
          @sheet.dispose if @sheet && !@sheet.disposed?
          @sheet = nil
          super
        end

        private

        # Hands out the picture of the field, painted anew once its room or its scale changed: a
        # gradient down each column of real pixels, from its hue at full saturation to white.
        #
        # @param canvas [Canvas] Where it draws.
        # @return [Bitmap] The picture.
        def sheet(canvas)
          scale = canvas.real_scale
          key = [canvas.width, canvas.height, scale]
          return @sheet if @sheet && !@sheet.disposed? && key == @sheet_key

          @sheet.dispose if @sheet && !@sheet.disposed?
          @sheet = Bitmap.new(canvas.width, canvas.height)
          @sheet_key = key
          paint = Canvas.new(self, SkinSurface.new(@sheet, rect.x, rect.y))
          columns = (canvas.width * scale).round
          unit = scale == 1 ? 1 : 1.0 / scale
          columns.times do |column|
            hue = 360.0 * column / [columns - 1, 1].max
            paint.gradient_box(column * unit, 0, unit, canvas.height, Colors.hsv(hue, 100, VALUE), Colors.hsv(hue, 0, VALUE), true)
          end
          @sheet
        end

        # Tells the corners of a circle.
        #
        # @param x [Float] Its middle's left.
        # @param y [Float] Its middle's top.
        # @param radius [Numeric] Its radius.
        # @return [Array<Array<Float>>] Its corners.
        def circle(x, y, radius)
          Canvas.round_corners(x, y, radius, ROUND)
        end
      end

      # The bar of the color a Spectrum shows, framed in the look's edge.
      class ColorBar < Component
        # Tells the defaults of the options: no color.
        #
        # @return [Hash] The defaults.
        def self.defaults
          super.merge(:color => nil)
        end

        options :color

        # Draws the color in the look's field, framed.
        #
        # @param canvas [Canvas] Where it draws.
        def draw(canvas)
          canvas.fill(0, 0, canvas.width, canvas.height, :field)
          canvas.fill(1, 1, canvas.width - 2, canvas.height - 2, @options[:color]) if @options[:color]
          canvas.frame(0, 0, canvas.width, canvas.height)
        end
      end

      # The brightness bar of a Spectrum: the color shown at full value down to black, with the
      # slider's knob in the look's Accent at its value; the wheel steps it.
      class BrightnessBar < Plane
        # The knob's radius, as a slider's.
        KNOB = Slider::KNOB

        # Tells the defaults of the options: white at its top.
        #
        # @return [Hash] The defaults.
        def self.defaults
          super.merge(:top => Color.new(255, 255, 255))
        end

        options :top

        # Tells the properties C#'s tree walks it by, and that it takes the wheel.
        #
        # @return [Hash{String => Object}] The properties.
        def node_props
          super.update("wheel_told" => true)
        end

        # Takes an event of C#'s tree: the wheel's notches, the rest as a plane takes them.
        #
        # @param name [String] The event.
        # @param values [Array] Its value, if it has one.
        def receive(name, *values)
          return emit(:wheel, values[0]) if name == "wheel"

          super
        end

        # Draws the bar between the knob's room at either side and the knob at the value, lit while
        # focused or hovered.
        #
        # @param canvas [Canvas] Where it draws.
        def draw(canvas)
          width = canvas.width - 2 * KNOB
          canvas.gradient_box(KNOB, 0, width, canvas.height, @options[:top], Color.new(0, 0, 0), true)
          canvas.frame(KNOB, 0, width, canvas.height)
          return if spot < 0

          y = KNOB + (spot * (canvas.height - 2 * KNOB) / (Spectrum::STEPS - 1).to_f).round
          canvas.disc(canvas.width / 2, y, Slider::HALO, :picked) if (focused? || hovered?) && enabled_here?
          canvas.disc(canvas.width / 2, y, KNOB, :primary)
        end
      end
    end
  end
end
