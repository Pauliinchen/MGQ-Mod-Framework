#----------------------------------------------------------------
#  color_rows.rbx
#
#  Changelog:
#      Paulinchen  2026-12-10: Made the Recent row and the Saved row an area each
#      Paulinchen  2026-12-02: Named the + Save this color
#                            - Made the rows one area of the jump keybind
#                            - Sized the squares of the rows so a full Saved row with its + fits the room given, the + a square of its own
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # The Recent and Saved rows that every color picker of every mod shares, kept once for every
      # save in the framework's settings: Recent the colors picked last, newest first, Saved the
      # player's own colors, a 12th dropping the oldest. C#'s SwatchRows owns their rules; this
      # module hands it each change, keeps what it answers and has every picker that shows the rows
      # show them anew.
      module SwatchRows
        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "color rows"

        # The topic of PickerTopics in C#.
        TOPIC = "ui.picker.rows"

        # The settings that keep the rows, each its colors joined by commas.
        RECENT_SETTING = "color_recent"
        SAVED_SETTING = "color_saved"

        # The rows as C# answered them last, [recent, saved]; nil until read.
        @rows = nil

        # The pickers that show the rows now.
        @pickers = []

        # Tells the rows, read from the settings the first time.
        #
        # @return [Array(Array<String>, Array<String>, Integer)] Recent, newest first, Saved, oldest
        #   first, and the most colors a row holds; without the DLL both rows empty and no most.
        def self.rows
          @rows ||= ask("restore" => [kept(RECENT_SETTING), kept(SAVED_SETTING)]) || [[], []]
        end

        # Tells the most colors a row holds, as C# answered it.
        #
        # @return [Integer, nil] The colors, nil without the DLL.
        def self.most
          rows[2]
        end

        # Puts a color the player picked at the front of Recent.
        #
        # @param color [String] The color as "#RRGGBB".
        def self.use(color)
          change("use", color)
        end

        # Saves a color at the end of Saved.
        #
        # @param color [String] The color as "#RRGGBB".
        def self.save(color)
          change("save", color)
        end

        # Notes a picker that shows the rows, so it shows them anew once they change.
        #
        # @param picker [ColorPicker] The picker.
        def self.follow(picker)
          @pickers << picker unless @pickers.any? { |each| each.equal?(picker) }
        end

        # Lets go of a picker that no longer shows the rows.
        #
        # @param picker [ColorPicker] The picker.
        def self.forget(picker)
          @pickers.reject! { |each| each.equal?(picker) }
        end

        # Hands C# a change and keeps what it answers: the settings keep the rows that changed, and
        # every picker that shows them shows them anew.
        #
        # @param kind [String] "use" or "save".
        # @param color [String] The color as "#RRGGBB".
        def self.change(kind, color)
          before = rows
          answer = ask(kind => color)
          return log("#{kind} #{color} refused: #{answer}") if answer.is_a?(String)
          return if answer.nil? || answer == before

          @rows = answer
          store(RECENT_SETTING, answer[0]) unless answer[0] == before[0]
          store(SAVED_SETTING, answer[1]) unless answer[1] == before[1]
          log(kind == "use" ? "recent #{color}" : "saved #{color}, #{answer[1].size} saved")
          @pickers.each { |picker| picker.show_rows unless picker.disposed? }
        rescue => e
          log_once(:change, "changing the color rows FAILED: #{e.class}: #{e.message}")
        end

        # Asks C#'s rows.
        #
        # @param request [Hash] The change.
        # @return [Array, String, nil] The rows, why the change was refused, or nil without the DLL.
        def self.ask(request)
          return nil unless Mod_Framework.available? && Mod_Framework.bridge.has?(TOPIC)

          Mod_Framework.bridge.call(TOPIC, request)
        end
        private_class_method :ask

        # Reads a row the settings keep.
        #
        # @param setting [String] The setting.
        # @return [Array<String>] Its colors.
        def self.kept(setting)
          Settings.setting(setting).to_s.split(",").map { |color| color.strip }.reject { |color| color.empty? }
        end
        private_class_method :kept

        # Keeps a row in the settings.
        #
        # @param setting [String] The setting.
        # @param colors [Array<String>] Its colors.
        def self.store(setting, colors)
          log("the row #{setting} is not kept") unless Settings.store(setting, colors.join(","))
        end
        private_class_method :store
      end

      # The Recent and Saved rows of a ColorPicker: a caption and the colors of each as swatches,
      # which confirm or a click picks, and a + square after the saved ones that saves the color
      # shown. With :room, the width the rows may take, the squares are as large as lets a full Saved
      # row with its + fit it, at most a picker's swatch. Each row is an area of its own.
      #
      # Events: pick (a color picked from a row), save (the + pressed).
      class SwatchBox < Stack
        # The captions of the rows.
        RECENT = "Recent"
        SAVED = "Saved"

        # The width of a caption.
        CAPTION = 44

        # Tells the defaults of the options: both rows, in a column, the squares at their full side.
        #
        # @return [Hash] The defaults.
        def self.defaults
          super.merge(:layout => :column, :gap => ColorPicker::SWATCH_GAP, :recent => true, :saved => true, :value => nil, :room => nil)
        end

        options :recent, :saved, :room

        # Makes both rows.
        #
        # @param options [Hash] :recent, :saved, :value, :room and the options of a container.
        def initialize(options = {})
          super
          @recent = add_row(RECENT)
          @saved = add_row(SAVED)
          @add = SaveSwatch.new(:tooltip => "Save this color")
          @add.on(:click) { emit(:save) }
          fill
        end

        # Tells the color shown, which the rows frame where they hold it.
        #
        # @return [String, nil] The color as "#RRGGBB".
        def value
          @options[:value]
        end

        # Frames the swatches of a color.
        #
        # @param color [String, nil] The color as "#RRGGBB".
        def value=(color)
          @options[:value] = color
          frame
        end

        # Picks a swatch's color, as its click asks.
        #
        # @param color [String] The color as "#RRGGBB".
        def pick(color)
          emit(:pick, color)
        end

        # Shows the rows' colors anew, as SwatchRows holds them.
        def fill
          recent, saved = SwatchRows.rows
          fill_row(@recent, @options[:recent] ? recent : nil)
          fill_row(@saved, @options[:saved] ? saved : nil)
          @add.side = side
          @saved.add(@add) if @options[:saved]
          frame
        end

        private

        # Follows a changed option: a row shown or hidden, or another room, fills anew.
        #
        # @param name [Symbol] The option.
        def changed(name)
          super
          fill if [:recent, :saved, :room].include?(name) && @saved
        end

        # Tells the side of a square: as large as lets a full Saved row, its caption, the most colors
        # a row holds and the +, fit the room, at most a picker's swatch; that swatch without a room.
        #
        # @return [Integer] The side.
        def side
          room = @options[:room]
          most = SwatchRows.most
          return ColorPicker::SWATCH unless room && most

          [[(room - CAPTION) / (most + 1) - ColorPicker::SWATCH_GAP, ColorPicker::SWATCH].min, 1].max
        end

        # Makes a row with its caption, an area of its own.
        #
        # @param caption [String] The caption.
        # @return [Stack] The row.
        def add_row(caption)
          row = add(Stack.new(:layout => :row, :gap => ColorPicker::SWATCH_GAP, :align => :start, :area => true))
          row.add(Label.new(:text => caption, :color => :system, :width => CAPTION))
          row
        end

        # Fills a row with a swatch per color after its caption, or hides it.
        #
        # @param row [Stack] The row.
        # @param colors [Array<String>, nil] The colors, nil to hide the row.
        def fill_row(row, colors)
          row.visible = !colors.nil?
          row.children[1..-1].each { |child| row.remove(child) }
          Array(colors).each { |color| row.add(Swatch.new(:color => color, :hex => color, :tooltip => color, :side => side)) }
        end

        # Frames the swatches that hold the color shown.
        def frame
          [@recent, @saved].each do |row|
            row.children.each { |swatch| swatch.picked = swatch.hex == value if swatch.is_a?(Swatch) && !swatch.equal?(@add) }
          end
        end
      end

      # The + square at the end of a SwatchBox's Saved row, a Swatch that holds no color but a +,
      # which confirm or a click presses.
      #
      # Events: click.
      class SaveSwatch < Swatch
        # The room between the square's edge and the ends of its +.
        PLUS_INSET = 3

        # The thickness of the +.
        PLUS_WIDTH = 2

        # Takes an event of C#'s tree: a click presses it, as a button.
        #
        # @param name [String] The event.
        # @param values [Array] Its value, if it has one.
        def receive(name, *values)
          name == "click" ? emit(:click) : super
        end

        private

        # Draws a + in the text color inside the plate.
        #
        # @param canvas [Canvas] Where it draws.
        # @param side [Integer] The side of the square.
        def draw_inside(canvas, side)
          arm = side - 2 * PLUS_INSET
          middle = (side - PLUS_WIDTH) / 2
          canvas.fill(PLUS_INSET, middle, arm, PLUS_WIDTH, :text)
          canvas.fill(middle, PLUS_INSET, PLUS_WIDTH, arm, :text)
        end
      end
    end
  end
end
