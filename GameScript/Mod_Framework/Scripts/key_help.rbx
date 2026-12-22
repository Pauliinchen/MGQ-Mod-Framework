#----------------------------------------------------------------
#  key_help.rbx
#
#  Changelog:
#      Paulinchen  2026-12-22: Drew each entry's keys in a thin box with :chips
#      Paulinchen  2026-11-18: Told whether a key help shows anything without naming its entries
#                            - Told that a key help without an entry to show shows nothing
#                            - Showed the text alone of an entry that names no key
#                            - Joined an entry's keys and its text with the entry's own :join, such as the game's colon
#                            - Wrote each entry's text with a capital first letter, such as "X or Numpad 0: Close"
#      Paulinchen  2026-11-15: Named a pair that steps back and on, L and R or their game hotkeys, with a slash, such as "Q/W"
#                            - Named a game hotkey entry that follows its buttons as the game's own key help names them
#      Paulinchen  2026-11-07: Removed add_key_help of the old API
#      Paulinchen  2026-11-06: Put the entries that do not fit its width on further lines instead of leaving them out
#                            - Called the engine's classes by their names under UI::Engine
#                            - Put the entries closer together
#      Paulinchen  2026-11-05: Measured texts from the widths of their characters where texts are built from them (UI.text_width)
#      Paulinchen  2026-11-04: Named a hotkey of Hotkeys in an entry by the key bound to it
#                            - Moved the engine's classes and modules under UI::Engine
#      Paulinchen  2026-11-01: Kept the cancel entry whole, leaving out the other entries that do not fit first
#      Paulinchen  2026-10-31: Named every cancel key for the game's cancel and took several buttons and keys in one entry
#      Paulinchen  2026-10-29: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # A line that names keys and what they do, as the game's key help at the foot of its menus does,
      # such as "D: Filter  S: Save favorite  Tab: Search". Its :entries are Hashes of :button (one of
      # the game's buttons, such as :Z, named as the game names it for the player's keyboard or gamepad
      # setting, see Game.key_name; :B names every cancel key, see UI.cancel_keys), :key (a name of
      # its own, such as "Tab") or :hotkey (a hotkey of Hotkeys, named by its key), each an Array too
      # and several in one entry, joined with ", " and a last " or "; a pair that steps back and on,
      # [:L, :R] or the two game hotkeys of them, is joined with a slash, such as "Q/W"; and :text (a
      # text, or a block asked each time it draws, written with a capital first letter; nil or an
      # empty text leaves the entry out) and :join (what stands between the keys and the text, ": "
      # by default). The
      # names draw in the system color and the texts in the plain one, in the small font, each line placed by :align
      # (:end by default); the entries that do not fit its width go on to the next line, so none is
      # left out. An entry that names no key shows its text alone, such as an entry of the game's own
      # key help line, which names its keys in its text. refresh reads the names and the blocks anew, such as after the state they tell
      # changed; the framework refreshes an entry of :B itself once a text field starts or stops
      # typing.
      class KeyHelp < Component
        # What stands between a key's name and its text.
        NAME_JOIN = ": "

        # What stands between the two names of a pair that steps back and on.
        PAIR_JOIN = "/"

        # The buttons of a pair that steps back and on.
        STEP_BUTTONS = ["L", "R"]

        # Room between two entries, small enough that a list's key help with its move and jump keys
        # fits a window 640 wide.
        ENTRY_GAP = 10

        # Where the line may lie in its width.
        ALIGNS = [:start, :center, :end]

        # With :chips, the room between a key's box and its name, and between the box and the text.
        CHIP_PADDING = 4
        CHIP_GAP = 4

        # Tells the defaults of the options: no entries, in the small font, at the end of its width,
        # the keys named before a join.
        #
        # @return [Hash] The defaults.
        def self.defaults
          super.merge(:entries => [], :font_size => :small, :text_align => :end, :chips => false)
        end

        # Tells which properties of C#'s tree each option sets: other entries measure anew.
        #
        # @return [Hash{Symbol => Array<String>}] The properties by option.
        def self.node_keys
          super.merge(:entries => ["measured"], :font_size => ["measured"], :chips => ["measured"])
        end

        options :entries, :font_size, :text_align, :chips

        # Tells the entries it shows now: what stands before each text, its keys' names and the join,
        # and its text, those without a text left out.
        #
        # @return [Array<Array<String>>] The names with their joins and the texts.
        def shown_entries
          Array(@options[:entries]).map do |entry|
            text = entry[:text].respond_to?(:call) ? entry[:text].call : entry[:text]
            next nil if text.nil? || text.to_s.empty?

            names = entry_names(entry)
            name = step_pair?(entry) ? names.join(PAIR_JOIN) : listed(names)
            [name.empty? || @options[:chips] ? name : name + (entry[:join] || NAME_JOIN).to_s, UI.key_action(text)]
          end.compact
        end

        # Tells whether it shows anything: visible with an entry to show.
        #
        # @return [Boolean] Whether it does.
        def shows_anything?
          visible? && Array(@options[:entries]).any? do |entry|
            text = entry[:text].respond_to?(:call) ? entry[:text].call : entry[:text]
            !text.nil? && !text.to_s.empty?
          end
        end

        # Tells whether an entry names the cancel keys, which change while a text field types.
        #
        # @return [Boolean] Whether one does.
        def names_cancel?
          Array(@options[:entries]).any? { |entry| cancels?(entry) }
        end

        # Tells the line as it reads, such as "D: Filter  S: Save favorite".
        #
        # @return [String] The line.
        def line
          shown_entries.map { |named, text| named + text }.join("  ")
        end

        # Reads the names and the texts anew, measures and draws the line again.
        #
        # @return [KeyHelp] Itself.
        def refresh
          relayout
          self
        end

        # Tells its size: every entry on one line in the small font, and as many lines as the entries
        # take in the width C# gave it last.
        #
        # @return [Array<Integer>] Its width and height.
        def measure
          widths = entry_widths
          [widths.inject(0) { |sum, width| sum + width } + ENTRY_GAP * [widths.size - 1, 0].max, line_count(widths) * line_height]
        end

        # Takes the place C# gave it, and is measured again when its entries take other lines there.
        #
        # @param rect [Array<Integer>] Its left, top, width and height on the screen.
        def placed(rect)
          lines = line_count(entry_widths)
          super
          relayout if lines != line_count(entry_widths)
        end

        # Draws the entries line by line, broken as they were measured, each name in the system color
        # before its text, or with :chips in a thin box before its dim text.
        #
        # @param canvas [Canvas] Where it draws.
        def draw(canvas)
          size = UI.font_px(@options[:font_size])
          pieces = shown_entries.map do |named, text|
            [named, text, named.empty? ? 0 : canvas.text_width(named, size) + Canvas::OUTLINE_ROOM + chip_room, canvas.text_width(text, size) + Canvas::OUTLINE_ROOM]
          end
          lines = broken(entry_widths, canvas.width)
          top = [(canvas.height - lines.size * line_height) / 2, 0].max
          lines.each_with_index do |line, row|
            drawn = line.map { |place| pieces[place] }
            total = drawn.inject(0) { |sum, piece| sum + piece[2] + piece[3] } + ENTRY_GAP * (drawn.size - 1)
            x = [start_of(canvas.width, total), 0].max
            y = top + row * line_height
            drawn.each do |name, text, name_width, text_width|
              @options[:chips] ? draw_chip(canvas, x, y, name_width, name, size) : canvas.text(x, y, name_width, line_height, name, :size => size, :color => :system)
              canvas.text(x + name_width, y, text_width, line_height, text, :size => size, :color => @options[:chips] ? :dim : nil)
              x += name_width + text_width + ENTRY_GAP
            end
          end
        end

        private

        # Tells the room :chips adds to a name: its box's padding at both sides and the gap after it.
        #
        # @return [Integer] The pixels, 0 without :chips.
        def chip_room
          @options[:chips] ? 2 * CHIP_PADDING + CHIP_GAP : 0
        end

        # Draws a key's name in a thin box in the theme's edge color.
        #
        # @param canvas [Canvas] Where it draws.
        # @param x [Integer] The box's left.
        # @param y [Integer] The line's top.
        # @param width [Integer] The name's room, the box and the gap after it.
        # @param name [String] The name.
        # @param size [Integer] The font size.
        def draw_chip(canvas, x, y, width, name, size)
          box = width - CHIP_GAP
          canvas.outline(x, y + 1, box, line_height - 2, :edge)
          canvas.text(x + CHIP_PADDING, y, box - 2 * CHIP_PADDING, line_height, name, :size => size)
        end

        # Tells the width of each entry it shows: its name with the join and its text in its font.
        #
        # @return [Array<Integer>] The widths.
        def entry_widths
          bitmap = UI.font_bitmap(UI.font_px(@options[:font_size]))
          shown_entries.map { |named, text| UI.text_width(bitmap, named) + UI.text_width(bitmap, text) + 2 * Canvas::OUTLINE_ROOM + (named.empty? ? 0 : chip_room) }
        end

        # Tells how many lines the entries take in the width C# gave it last, one before it has a width.
        #
        # @param widths [Array<Integer>] The entries' widths.
        # @return [Integer] The lines.
        def line_count(widths)
          @rect && @rect.width > 0 ? [broken(widths, @rect.width).size, 1].max : 1
        end

        # Breaks the entries into lines that fit a width, each line as full as the entries in their
        # order let it be; an entry wider than the width takes a line of its own.
        #
        # @param widths [Array<Integer>] The entries' widths.
        # @param room [Integer] The width.
        # @return [Array<Array<Integer>>] The places of the entries on each line.
        def broken(widths, room)
          lines = []
          used = nil
          widths.each_with_index do |width, place|
            if used && used + ENTRY_GAP + width <= room
              lines.last << place
              used += ENTRY_GAP + width
            else
              lines << [place]
              used = width
            end
          end
          lines
        end

        # Tells whether an entry names the game's cancel button.
        #
        # @param entry [Hash] The entry.
        # @return [Boolean] Whether it does.
        def cancels?(entry)
          Array(entry[:button]).any? { |button| button.to_s.upcase == "B" }
        end

        # Names the keys of an entry: its buttons as the game names them, cancel by every cancel key
        # as UI.cancel_keys does, then its own keys.
        #
        # @param entry [Hash] The entry.
        # @return [Array<String>] The names, each once.
        def entry_names(entry)
          buttons = Array(entry[:button]).map { |button| button.to_s.upcase == "B" ? UI.cancel_names : [Game.key_name(button)] }
          hotkeys = Array(entry[:hotkey]).map { |action| Hotkeys.help_label(action) }
          (buttons.flatten + Array(entry[:key]).map { |key| key.to_s } + hotkeys).reject { |name| name.empty? }.uniq
        end

        # Tells whether an entry names a pair that steps back and on and nothing else: the L and R
        # buttons, or two game hotkeys that step a page, such as Previous Character and Next Character.
        #
        # @param entry [Hash] The entry.
        # @return [Boolean] Whether it does.
        def step_pair?(entry)
          return false if entry[:key]

          buttons = Array(entry[:button])
          hotkeys = Array(entry[:hotkey])
          return hotkeys.empty? && buttons.map { |button| button.to_s.upcase } == STEP_BUTTONS unless buttons.empty?

          hotkeys.size == 2 && hotkeys.all? { |action| GameHotkeys.page_button?(action) }
        end

        # Joins names with ", " and a last " or ", such as "X, Numpad 0 or F11".
        #
        # @param names [Array<String>] The names.
        # @return [String] The list; the name alone for one.
        def listed(names)
          names.size < 2 ? names.join : "#{names[0..-2].join(', ')} or #{names[-1]}"
        end

        # Tells where the line starts in a width by :text_align.
        #
        # @param width [Integer] The width.
        # @param total [Integer] The line's width.
        # @return [Integer] The left.
        def start_of(width, total)
          case UI.choice(@options[:text_align], ALIGNS, :end, "key help align")
          when "start" then 0
          when "center" then (width - total) / 2
          else width - total
          end
        end

        # Tells the height of the line.
        #
        # @return [Integer] The pixels.
        def line_height
          UI.line_height_of(@options[:font_size])
        end
      end
    end
  end
end
