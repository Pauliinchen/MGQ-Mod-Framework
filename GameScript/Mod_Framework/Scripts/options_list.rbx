#----------------------------------------------------------------
#  options_list.rbx
#
#  Changelog:
#      Paulinchen  2026-12-24: Called the hotkeys of a group keybinds in its heading and in the refusal of a key
#      Paulinchen  2026-12-11: Drew a key row's key without the arrows only a row of values steps by
#                            - Left a line that names Left and Right out of the help, as the rows show the arrows that step a value
#      Paulinchen  2026-12-10: Passed :up_cancels on to the list
#      Paulinchen  2026-12-08: Opened the list of a row's values under the row's value, as a select's list
#      Paulinchen  2026-12-03: Drew the rows as a game list window draws its rows with :game_rows
#      Paulinchen  2026-12-02: Grew the help line for a longer help instead of cutting it
#                            - Showed the rows of a list without headings in the order given
#                            - Started the cursor on the row of :start
#      Paulinchen  2026-12-02: Marked the value of a row with :list with a small down arrow
#                            - Changed a row with :list only through its list, its value shown without arrows
#      Paulinchen  2026-11-18: Handed a help whole to the part that draws the game's help window, which wraps it itself
#                            - Broke a help in the font the game's help window draws in
#                            - Opened the list of a row's values on confirm
#      Paulinchen  2026-11-15: Refused a key a WASD row holds unsaved on the other rows, and named the key that ends a row's wait and
#                              the row as the list shows it in its help
#                            - Drew a key row's key dim while its :dim says so, and held a game hotkey's own WASD key as a default
#                            - Showed the rows anew at once once the keys changed, such as after a switch of the layout
#                            - Drew a note row as a dim line the cursor passes over
#                            - Logged the held keys as the keybinds page
#                            - Drew a thin line under each heading, so a heading reads apart from a row in the warning color
#                            - Showed a row's list_name among headings, and named a heading's place in the warning
#                            - Asked in the warning whether to take a key from every row that holds it, red only while it asks
#                            - Warned of a key row put back on its default whose key a bound key holds, and of a later key that
#                              takes the default's key, and saved it so
#                            - Held a key row's new key until it is saved, with a warning for a key another hotkey holds, and kept the
#                              held keys in C# until saved or dropped
#                            - Showed the headings its rows hold in their order, and a mod's rows in their order without a caption
#      Paulinchen  2026-11-14: Named the layout in a waiting row's help, refused a key WASD takes, took a row's own default keys
#                              though another hotkey has them, let game hotkeys of two menu screens share a key, pressed a
#                              button row through its :press and buzzed a key row that cannot move
#      Paulinchen  2026-11-11: Stopped giving its list :keep_cursor, which only a filter read
#      Paulinchen  2026-11-10: Showed a row's value anew once a mod changed it elsewhere, such as Interface Positions after a box moved
#      Paulinchen  2026-11-07: Showed the Hotkeys caption only under a mod's other rows
#                            - Listed each mod's hotkey rows after its other rows, under a small Hotkeys caption
#                            - Showed a help of its caller's while its rows lack the focus
#                            - Removed add_options of the old API
#                            - Ran the rows blocks of UI.patch on the rows it shows
#                            - Marked a greyed row with :disabled
#      Paulinchen  2026-11-06: Ended a help longer than the help line's two lines in "..." instead of cutting its third line
#                            - Called the engine's classes by their names under UI::Engine
#                            - Showed the rows of one mod as Options > Mods groups them, without the headings if asked, and
#                              told when the focus comes onto the rows and leaves them
#                            - Broke a help as one text where its own lines take more lines than the help window has
#                            - Showed the help in another help window at once
#                            - Left the ends of the list to the rules of every list, as the Mods screen moved to the UI layer
#                            - Took another source, filter, empty text or help window of the rows while it shows
#      Paulinchen  2026-11-05: Showed the help in a game window of the scene with :help_window, broken to its width, in place of
#                              the help line
#                            - Showed a waiting key row as waiting also once its source made its rows anew
#                            - Asked for the new key and named the hotkey that has a refused key as the step 8 spec words it
#                            - Logged each key a key row refused and each keep of its key
#                            - Had a key row wait for its key through C#'s tree, as every field that binds a hotkey does
#      Paulinchen  2026-11-04: Moved the engine's classes and modules under UI::Engine
#      Paulinchen  2026-11-01: Let the list hand the focus on by Up on its first row and Down on its last
#      Paulinchen  2026-10-31: Named a bound key a hotkey
#                            - Showed only the rows whose :if allows
#      Paulinchen  2026-10-30: Listed rows of a source of its own, such as the key rows of hotkeys not loaded
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # The keys the player gave the key rows of an options list with :hold_keys, and the keys rows
      # lost to them as the player confirmed the warning, which C#'s HeldHotkeys keeps in the order
      # given until they are saved or dropped, so they outlast the list's part.
      module HeldKeys
        # The topics of C#'s HeldHotkeys, OptionsTopics.HoldTopic, HeldTopic, HoldersTopic,
        # TakeTopic and DropTopic.
        HOLD_TOPIC = "hotkeys.hold"
        HELD_TOPIC = "hotkeys.held"
        HOLDERS_TOPIC = "hotkeys.holders"
        TAKE_TOPIC = "hotkeys.take"
        DROP_TOPIC = "hotkeys.drop"

        # How often the held keys changed, which an options list reads to show them anew.
        @serial = 0

        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "keybinds page"

        class << self
          # @return [Integer] How often the held keys changed.
          attr_reader :serial
        end

        # Holds a key for a key row in the place of what it held, or drops the row's change.
        #
        # @param row [Hash] The key row.
        # @param code [Integer] Windows' code of the key, 0 to drop the change.
        # @param own [Boolean] Whether the key is one of the row's own default keys.
        def self.hold(row, code, own)
          Mod_Framework.bridge.call(HOLD_TOPIC, [row[:key].to_s, code.to_i, claim_of(row, own).to_s])
          @serial += 1
        end

        # Tells whether a key row has its default, as its key reads its default's name.
        #
        # @param row [Hash] The key row.
        # @return [Boolean] Whether it has; false for a row that knows no default.
        def self.on_default?(row)
          return false unless row[:default_label].respond_to?(:call)

          Options.value_text(row) == Options.text(row[:default_label])
        end

        # Names the rows that hold a key a key row wants, as the page shows them, held keys counted.
        #
        # @param row [Hash] The key row.
        # @param code [Integer] Windows' code of the key.
        # @param own [Boolean] Whether the key is one of the row's own default keys.
        # @param rows [Array<Hash>] The rows of the list.
        # @return [Array<Symbol>] The holders' keys, none for a free key or without the DLL.
        def self.holders(row, code, own, rows)
          return [] unless Mod_Framework.available?

          Array(Mod_Framework.bridge.call(HOLDERS_TOPIC, [row[:key].to_s, code.to_i, claim_of(row, own).to_s, sent(rows)])).map { |key| key.to_sym }
        end

        # Takes a key for a key row from every row that holds it, as the player confirmed the warning:
        # each holder's loss is held, then the row's key, or the row's change dropped when the key
        # puts it back as saved.
        #
        # @param row [Hash] The key row.
        # @param code [Integer] Windows' code of the key.
        # @param own [Boolean] Whether the key is one of the row's own default keys.
        # @param back [Boolean] Whether the key puts the row back as saved.
        # @param rows [Array<Hash>] The rows of the list.
        # @return [Array<Symbol>] The holders' keys.
        def self.take(row, code, own, back, rows)
          return [] unless Mod_Framework.available?

          taken = Mod_Framework.bridge.call(TAKE_TOPIC, [row[:key].to_s, code.to_i, claim_of(row, own).to_s, back, sent(rows)])
          @serial += 1
          Array(taken).map { |key| key.to_sym }
        end

        # Lists the held keys in the order given.
        #
        # @return [Array<Hash>] Each {:key (the row's key), :code (0 for a row that lost its key),
        #   :claim (:bound, :default or :none, see claim_of), :taker (the key of the row that took
        #   the key of a row that lost it, nil for a key the player gave)}; none without the DLL.
        def self.changes
          return [] unless Mod_Framework.available?

          Array(Mod_Framework.bridge.call(HELD_TOPIC)).map do |key, code, claim, taker|
            { :key => key.to_sym, :code => code.to_i, :claim => claim.to_s.to_sym, :taker => taker && taker.to_sym }
          end
        end

        # Tells whether a key is held.
        #
        # @return [Boolean] Whether one is.
        def self.held?
          !changes.empty?
        end

        # Drops every held key, logged with why.
        #
        # @param why [String] Why, such as "Cancel".
        # @return [Integer] How many there were.
        def self.drop(why)
          return 0 unless Mod_Framework.available?

          count = Mod_Framework.bridge.call(DROP_TOPIC).to_i
          @serial += 1
          log("dropped #{UI.counted(count, 'unsaved change')} in #{Controls.name} (#{why})") if count > 0
          count
        end

        # Writes every held key in the order given, a row's loss of its key before the key the taker
        # binds: a hotkey's loss through Hotkeys.unbind, any other row's by binding it no key.
        #
        # @param rows [Array<Hash>] The rows the keys were held for.
        # @return [Integer] How many changes were written.
        def self.save(rows)
          held = changes
          held.each do |change|
            row = rows.find { |each| each[:key] == change[:key] }
            next log("#{change[:key]} held a key but has no row now; not saved") unless row
            next Options.bind(row, change[:code]) unless change[:code] == Hotkeys::UNBOUND

            taker = rows.find { |each| each[:key] == change[:taker] }
            lose(row, taker ? Options.text(taker[:name]).strip : change[:taker].to_s)
          end
          Mod_Framework.bridge.call(DROP_TOPIC)
          @serial += 1
          held.size
        end

        # Takes a row's key away as it lost it to another row.
        #
        # @param row [Hash] The key row.
        # @param taker [String] The name of the row that took the key, for the log.
        def self.lose(row, taker)
          hotkey = row[:action] || row[:remembered]
          return Hotkeys.unbind(hotkey, nil, taker) if hotkey

          log("#{Options.text(row[:name]).strip} lost #{Options.value_text(row)} to #{taker} in #{Controls.name} and has no key")
          Options.bind(row, Hotkeys::UNBOUND)
        end
        private_class_method :lose

        # Tells whether a key row is a game hotkey's, which follows its buttons where another row
        # has no key, as a game hotkey has no None.
        #
        # @param row [Hash] The key row.
        # @return [Boolean] Whether it is.
        def self.game?(row)
          row[:action] && GameHotkeys.use(row[:action]) ? true : false
        end

        # Lists the key rows as C#'s HeldHotkeys reads them: each key, saved key, menu screen and
        # whether the player bound it.
        #
        # @param rows [Array<Hash>] The rows of the list.
        # @return [Array<Array>] The rows.
        def self.sent(rows)
          rows.select { |row| Options.key_row?(row) }.map { |row| [row[:key].to_s, saved_code(row), screen_of(row), !on_default?(row)] }
        end
        private_class_method :sent

        # Tells how a held key holds its key against the other rows: a key the player bound, else the
        # row's own default, which a game hotkey without a default key of its own holds as its buttons
        # and so as no key.
        #
        # @param row [Hash] The key row.
        # @param own [Boolean] Whether the key is one of the row's own default keys.
        # @return [Symbol] :bound, :default or :none, as C#'s HeldHotkeys names them.
        def self.claim_of(row, own)
          return :bound unless own

          game?(row) && Hotkeys.default_code(row[:action]) == Hotkeys::UNBOUND ? :none : :default
        end
        private_class_method :claim_of

        # Reads the key a row holds saved.
        #
        # @param row [Hash] The key row.
        # @return [Integer] Windows' code of the key, 0 for none.
        def self.saved_code(row)
          Options.current(row).to_i
        end
        private_class_method :saved_code

        # Tells the menu screen of a row's game hotkey, whose key a game hotkey of another menu screen
        # shares.
        #
        # @param row [Hash] The key row.
        # @return [String, nil] The screen, nil for any other row.
        def self.screen_of(row)
          row[:action] ? GameHotkeys.menu_screen(GameHotkeys.use(row[:action])) : nil
        end
        private_class_method :screen_of
      end

      # The rows of Options > Mods (Options.rows) as a list, under a heading per mod, each heading with
      # a thin line under it in the theme's edge color, with a help line under it that tells the cursor row's help, as Mod Config Remake showed them. Up and
      # Down move between the rows; Left, Right and a click on a value's arrows step a row's value;
      # confirm steps it on, presses a button row or has a key row wait for its next key. A row with
      # :list shows its value with a small down arrow in place of the arrows and changes only through
      # the list confirm opens. While a key row waits, C#'s tree holds every other part from the keys
      # and the pointer (KeyCapture): a free key binds as it is let go, a cancel key and a gamepad's
      # cancel keep the old key, and a click outside the list ends the wait too.
      #
      # With :hold_keys a key let go is held in HeldKeys instead of bound: the row draws in the
      # warning color until the held keys are saved or dropped. A key other rows hold opens a
      # question that names them and their places, the row in the error color while it shows:
      # Confirm holds the key and the holders' loss of it, each drawn in the warning color, Cancel
      # leaves the row as it was. Without :hold_keys a key another hotkey holds is refused.
      #
      # Options: :rows (a block that lists the rows in place of those of Options > Mods, such as key
      # rows of hotkeys whose mods are not loaded; a key is refused when another of these rows has
      # it; a row { :heading => text, :size => :normal } heads the rows under it, its :place the place a
      # warning names for them in place of the heading, a row { :note => text } draws one dim line that
      # takes no cursor, and rows that hold a heading or a note show in their order, each by its
      # :list_name or else its name without its mod's, without the headings of the mods; a key row's
      # :dim, a block, draws its key in the dim text color while it answers true, unless the row is
      # held or warned; a key row with :wasd_key_row keeps its key, held too, from the other rows,
      # which refuse it as one of the WASD keys; a key row's :keep_key names the key that ends its
      # wait in its help where Esc puts it back on its default),
      # :hold_keys (true holds the keys, see above), :untitled (the place a warning names for a row
      # under no heading, such as "Base Game"), :mod (the name of the mod whose rows alone show, see Options.rows_of),
      # :headings (false leaves out the heading of each mod and shows the rows in their order), :only (a block of a row: only the rows it answers true
      # for show), :help_line (false leaves the help line out, for a screen that shows the help in a
      # window of its own through the help event), :help_window (a game window with set_text, such
      # as the Options screen's help window, which shows the help in place of the help line),
      # :handler (a block of a button row's key that presses it and answers whether it did; without
      # one a button row buzzes; a row's own :press goes first), :patched_rows (blocks that each take the rows shown and answer those
      # to show, such as a row merged with :disabled => true, greyed out), :help (a text the help shows
      # while the rows lack the focus, such as what the list beside them does), :start (the key of the
      # row the cursor starts on), :empty_text, :rows_shown, :game_rows and :up_cancels (the list's).
      #
      # Events: help (the cursor row's help, whenever it changes), change (row, value: a row's value
      # stepped or a key bound), enter (the focus came onto the rows), leave (the focus left them).
      class OptionsList < Stack
        # The least height of the help line: two lines of the small font; a longer help makes it
        # taller, and it keeps the most it held.
        HELP_HEIGHT = 40

        # The height of one line of the help.
        HELP_ROW = 20

        # Where the game's help window starts its text, from the left of its contents.
        HELP_WINDOW_LEFT = 4

        # The list's text when no row shows.
        EMPTY_TEXT = "None of your mods has options."

        # What a value in a row's list of values says when it is the one in use.
        IN_USE_TIP = "In use."

        # What follows the value of a row with :list, which tells that confirm opens its list.
        DOWN_MARK = " ▾"

        # The frames between two reads of the rows' values while it shows, since a mod may change a
        # value elsewhere, such as Interface Positions once the player moved a box.
        VALUES_EVERY = 10

        # What a key row's value reads while it waits for its key.
        WAITING_TEXT = "Press a key . . ."

        # The help while a key row waits: its name, the layout in use, the key that ends the wait and
        # the row's key.
        WAIT_HELP = "Press the new key for %s in %s.\r\n%s keeps %s."

        # The help after a key was refused: why, the key that ends the wait and the row's key.
        REFUSED_HELP = "%s\r\nPress another key, or %s to keep %s."

        # The key that ends a key row's wait unless the row names another.
        KEEP_KEY = "Esc"

        # Why a key another key row has is refused: the key and that row's name.
        TAKEN = "%s is already the key of %s."

        # The warning as a key other rows hold is pressed: the key, each holder's name in its place,
        # and their names again.
        TAKEN_WARNING = "%s is already the key of %s.\r\nConfirm takes it from %s."

        # How the warning names one holder: its name and its place.
        HOLDER_IN = "%s in %s"

        # What joins the holders' names in the warning.
        HOLDERS_JOINED = " and "

        # The warning's choices.
        TAKE_TEXT = "Confirm"
        KEEP_TEXT = "Cancel"

        # The second line of a held row's help: its key saved, and its default where it has one.
        HELD_HELP = "Not saved yet (was %s). Default: %s."
        HELD_HELP_NO_DEFAULT = "Not saved yet (was %s)."

        # Why a key the game reads itself is refused: the key.
        GAME_KEY = "%s is one of the game's own keys."

        # Why a key the framework reads itself is refused: the key.
        FRAMEWORK_KEY = "%s is one of the framework's own keys."

        # Why a key pressed with another is refused.
        CHORD = "Press one key alone."

        # Why a key WASD gives a game button that Classic does not is refused in WASD: the key.
        WASD_KEY = "%s is one of the WASD keys."

        # Tells whether a key row of an open options list waits for its key, while every hotkey stays
        # quiet.
        #
        # @return [Boolean] Whether one does.
        def self.waiting?
          KeyCapture.waiting?
        end

        # Shows a help in a game window, such as the game's help window. A part that draws the window
        # wraps the help to its own width, so the help goes to it as written. Else each line is
        # broken at its words to the window's width in the font the window draws in; where that
        # takes more lines than the window has, the whole help broken as one text; and the lines
        # past the window's last one joined onto that line, as the untranslated game's help window
        # has two lines and the translation's four.
        #
        # The lines are broken here because the translation's help window breaks a long line itself
        # and then draws the next line over what it broke off.
        #
        # @param window [Window_Help] The window.
        # @param text [String] The help, its lines separated by "\r\n".
        def self.show_in(window, text)
          lines = text.to_s.split(/\r?\n/)
          return window.set_text(lines.join("\n")) if GamePanes.pane_of(window)

          room = (window.height - window.standard_padding * 2) / window.line_height
          if window.respond_to?(:contents) && window.respond_to?(:contents_width)
            window.send(:reset_font_settings) if window.respond_to?(:reset_font_settings, true)
            width = window.contents_width - HELP_WINDOW_LEFT
            broken = lines.map { |line| fitted_lines(window.contents, line, width) }.flatten(1)
            broken = fitted_lines(window.contents, lines.join(" "), width) if broken.size > room
            lines = broken
          end
          lines[room - 1..-1] = lines[room - 1..-1].join(" ") if room >= 1 && lines.size > room
          window.set_text(lines.join("\n"))
        rescue => e
          Tree.log_once([:help_window, e.class], "showing the help in a #{window.class} FAILED: #{Logging.failure(e)}")
        end

        # Breaks a line at its words into lines no wider than a width in a picture's font.
        #
        # @param picture [Bitmap] The picture whose font measures the words.
        # @param line [String] The line.
        # @param width [Integer] The width in pixels.
        # @return [Array<String>] The lines, the line alone when it fits.
        def self.fitted_lines(picture, line, width)
          lines = []
          line.split(" ").each do |word|
            joined = lines.empty? ? word : "#{lines.last} #{word}"
            if !lines.empty? && picture.text_size(joined).width <= width
              lines[-1] = joined
            else
              lines << word
            end
          end
          lines.empty? ? [line] : lines
        end

        # Tells the defaults of the options: a column 4 apart that takes its parent's room, every row,
        # with its help line.
        #
        # @return [Hash] The defaults.
        def self.defaults
          super.merge(:layout => :column, :gap => 4, :grow => 1, :rows => nil, :mod => nil, :headings => true, :only => nil, :help_line => true, :help_window => nil,
                      :handler => nil, :empty_text => EMPTY_TEXT, :rows_shown => :fill, :patched_rows => nil, :help => nil, :hold_keys => false, :untitled => nil, :start => nil,
                      :game_rows => nil, :up_cancels => false)
        end

        options :rows, :mod, :headings, :only, :help_window, :handler, :empty_text, :patched_rows, :help, :hold_keys, :untitled, :start, :game_rows,
                :up_cancels

        # @return [List] The list of the rows.
        attr_reader :list

        # @return [Label, nil] The help line, nil without one.
        attr_reader :help

        # @return [String, nil] The help it told last, nil before the first.
        attr_reader :shown_help

        # Makes the list and the help line and reads the rows.
        #
        # @param options [Hash] Its options, see the class.
        def initialize(options = {})
          super
          @waiting_row = nil
          @pending = nil
          @inside = false
          build
          refresh
          start_on(@options[:start]) if @options[:start]
        end

        # Reads the rows anew, as a row's name, value or state may have changed, the cursor kept on its
        # place.
        #
        # @return [OptionsList] Itself.
        def refresh
          rows = @options[:rows] ? Array(@options[:rows].call) : Options.rows
          @source = rows
          rows = @options[:mod] ? Options.rows_of(@options[:mod], rows) : rows.select { |row| Options.shown?(row) }
          only = @options[:only]
          rows = rows.select { |row| only.call(row) } if only
          Array(@options[:patched_rows]).each { |patch| rows = patch.call(rows) }
          @held = @options[:hold_keys] ? HeldKeys.changes : []
          @held_serial = HeldKeys.serial
          @keys_serial = Serials.serial(:keys)
          @list.rows = list_rows(rows)
          @shown_rows = rows
          @shown_values = values_of(rows)
          show_help
          self
        end

        # Shows the rows anew at once once the keys or the held keys changed, such as after a switch
        # of the layout, and reads the rows' values every VALUES_EVERY frames while it shows, since one
        # may change elsewhere; not while a key row waits for its key.
        #
        # @return [Boolean] Always true, while it shows.
        def frame_tick
          @ticks = @ticks.to_i + 1
          return true if @waiting_row

          moved = Serials.serial(:keys) != @keys_serial || (@options[:hold_keys] && HeldKeys.serial != @held_serial)
          refresh if moved || ((@ticks % VALUES_EVERY).zero? && values_of(@shown_rows) != @shown_values)
          true
        end

        # Draws it, and reads its rows' values from then on while it shows.
        #
        # @param canvas [Canvas] Where it draws.
        def draw(canvas)
          Tree.ticking(self, true)
          super
        end

        # Follows a changed option: another source or filter of the rows reads them anew, another
        # empty text goes to the list, another help window or help shows the help.
        #
        # @param name [Symbol] The option.
        def changed(name)
          super
          return unless @list

          case name
          when :rows, :mod, :headings, :only, :patched_rows, :hold_keys then refresh
          when :empty_text then @list.empty_text = @options[:empty_text]
          when :game_rows then @list.game_rows = @options[:game_rows]
          when :up_cancels then @list.up_cancels = @options[:up_cancels]
          when :help_window
            @shown_help = nil
            show_help
          when :help then show_help
          end
        end

        # Gives the list the focus.
        #
        # @return [OptionsList] Itself.
        def focus
          @list.focus
          self
        end

        # Tells whether one of its key rows waits for its key.
        #
        # @return [Boolean] Whether one does.
        def waiting?
          @waiting_row ? true : false
        end

        private

        # Puts the cursor on a row by its key, where it shows.
        #
        # @param key [Symbol] The row's key.
        def start_on(key)
          place = @list.rows.index { |row| row.is_a?(Hash) && row[:data] && row[:data][:key] == key }
          return unless place

          @list.index = place
          show_help
        end

        # Makes the list, the help line and their wiring.
        def build
          @list = add_list(:rows => [], :rows_shown => @options[:rows_shown], :grow => 1, :sides => true, :quiet => true,
                           :empty_text => @options[:empty_text], :game_rows => @options[:game_rows],
                           :up_cancels => @options[:up_cancels])
          if @options[:help_line] && !@options[:help_window]
            add_divider
            @help = add_label("", :wrap => true, :font_size => :small, :row_height => HELP_ROW, :min_size => [0, HELP_HEIGHT], :steady => true)
          end
          @list.on(:change) { |_row, _place| show_help }
          @list.on(:submit) { |row, _place| confirm(row[:data]) if row.is_a?(Hash) && row[:data] }
          @list.on(:side) { |row, _place, step| side(row[:data], step) if row.is_a?(Hash) && row[:data] }
          @list.on(:captured) { |code| take_key(code.to_i) }
          @list.on(:refused) { |code, owner, taker| refuse(code.to_i, owner, taker) }
          @list.on(:kept) do |code, how|
            KeyCapture.kept(code, how)
            finish_wait
          end
          @list.on(:released) do
            KeyCapture.finish(@list)
            warn_taken
          end
          @list.on(:focus) { focus_moved(true) }
          @list.on(:blur) { focus_moved(false) }
        end

        # Tells the help and the enter or leave event as the focus comes onto the rows or leaves them.
        #
        # @param inside [Boolean] Whether the rows have the focus now.
        def focus_moved(inside)
          @inside = inside
          show_help
          emit(inside ? :enter : :leave)
        end

        # Turns the rows of Options > Mods into the list's: rows that hold a heading or a note, and every
        # row while :headings is false, in their order, a note as a dim line without a line under it,
        # each other row by its :list_name or else its name without its mod's; else a heading per mod,
        # every heading with its line, then its rows in their order by their names without the mod's,
        # each with its value.
        #
        # @param rows [Array<Hash>] The rows of Options > Mods.
        # @return [Array<Hash>] The list's rows.
        def list_rows(rows)
          if @options[:headings] == false || rows.any? { |row| row[:heading] || row[:note] }
            return rows.map do |row|
              next { :heading => Options.text(row[:heading]), :size => row[:size], :line => true } if row[:heading]
              next { :heading => Options.text(row[:note]), :size => :normal, :color => :dim } if row[:note]

              list_row(row, row[:list_name] ? Options.text(row[:list_name]) : short_name(row))
            end
          end

          names = rows.map { |row| Options.text(row[:name]) }
          Options.groups(names).map do |group, members|
            [{ :heading => Hotkeys.shown_name(group), :line => true }] + members.map { |place, name| list_row(rows[place], name) }
          end.flatten(1)
        end

        # Tells the values rows show, nil for a row without one.
        #
        # @param rows [Array<Hash>] The rows of Options > Mods.
        # @return [Array<String, nil>] The values as the rows show them.
        def values_of(rows)
          rows.map { |row| row[:sub] || Options.key_row?(row) ? Options.value_text(row) : nil }
        end

        # Turns one row of Options > Mods into the list's: only a row of values shows the arrows that
        # step it, not a key row.
        #
        # @param row [Hash] The row.
        # @param name [String] Its name without its mod's.
        # @return [Hash] The list's row.
        def list_row(row, name)
          shown = { :text => name, :data => row, :search => name, :disabled => !Options.enabled?(row) }
          if @waiting_row && (row.equal?(@waiting_row) || row[:key] == @waiting_row[:key])
            shown[:value] = WAITING_TEXT
            shown[:right_color] = :system
          elsif @pending && row[:key] == @pending[:row][:key]
            shown[:value] = pending_value
            shown[:color] = :error
          elsif held_of(row)
            shown[:value] = shown_value(row)
            shown[:color] = :warning
          elsif row[:list]
            shown[:right] = Options.value_text(row) + DOWN_MARK
          elsif row[:sub] || Options.key_row?(row)
            shown[:value] = Options.value_text(row)
            shown[:right_color] = :dim if row[:dim].respond_to?(:call) && row[:dim].call
          end
          shown[:arrows] = false if shown.key?(:value) && !row[:sub]
          shown
        end

        # Shows the cursor row's help, the key row's while it waits, or :help while the rows lack the
        # focus, and tells the help blocks when it changed.
        def show_help
          text = @waiting_row ? wait_help : (@options[:help] && !@inside ? @options[:help].to_s : cursor_help)
          @help.text = text if @help
          return if text == @shown_help

          @shown_help = text
          OptionsList.show_in(@options[:help_window], text) if @options[:help_window]
          emit(:help, text)
        end

        # Writes the cursor row's help, without a line that names Left and Right, as mods made for
        # Mod Config Remake write, since the rows show the arrows that step a value.
        #
        # @return [String] The help, "" for no row.
        def cursor_help
          row = @list.row_at(@list.index)
          return "" unless row.is_a?(Hash) && row[:data]

          GamePanes.without_steps(held_of(row[:data]) ? held_help(row[:data]) : Options.help_text(row[:data]))
        end

        # Writes the help of a row whose key is held: its own, then that it is not saved yet.
        #
        # @param row [Hash] The row.
        # @return [String] The help.
        def held_help(row)
          default = default_text(row)
          line = default ? format(HELD_HELP, Options.value_text(row), default) : format(HELD_HELP_NO_DEFAULT, Options.value_text(row))
          "#{Options.text(row[:help])}\r\n#{line}"
        end

        # Names the key a key row shows: its held key, a key of its default by the default's name, a
        # key it lost as None or, for a row with an :input_label such as a game hotkey's, the input it
        # follows then; else its saved key.
        #
        # @param row [Hash] The key row.
        # @return [String] The key's name.
        def shown_value(row)
          held = held_of(row)
          return Options.value_text(row) unless held
          return key_text(row, held[:code], held[:claim]) unless held[:code] == Hotkeys::UNBOUND

          (row[:input_label] ? Options.text(row[:input_label]) : nil) || Options::Keys.name(Hotkeys::UNBOUND)
        end

        # Names the key the row the warning asks about shows while it asks.
        #
        # @return [String] The key's name.
        def pending_value
          key_text(@pending[:row], @pending[:code], @pending[:own] ? :default : :bound)
        end

        # Names a key a row is given: a key of its default by the default's name, else the key.
        #
        # @param row [Hash] The key row.
        # @param code [Integer] Windows' code of the key.
        # @param claim [Symbol] How the row holds it, see HeldKeys.changes.
        # @return [String] The key's name.
        def key_text(row, code, claim)
          (claim == :bound ? nil : default_text(row)) || Options::Keys.name(code)
        end

        # Finds a row's held key.
        #
        # @param row [Hash] The row.
        # @return [Hash, nil] The held key, nil for none.
        def held_of(row)
          (@held || []).find { |change| change[:key] == row[:key] }
        end

        # Finds a row of the source by its key.
        #
        # @param key [Symbol] The key.
        # @return [Hash, nil] The row, nil for none.
        def source_row(key)
          (@source || []).find { |row| row[:key] == key }
        end

        # Names the key a row has while the player bound none, from its :default_label.
        #
        # @param row [Hash] The row.
        # @return [String, nil] The key's name, nil for a row that knows no default.
        def default_text(row)
          row[:default_label].respond_to?(:call) ? Options.text(row[:default_label]) : nil
        end

        # Names the place of a row for a warning: the :place of the heading over it, else that heading,
        # else :untitled.
        #
        # @param row [Hash] The row.
        # @return [String] The place.
        def place_of(row)
          heading = nil
          (@source || []).each do |each|
            # A rows: block may answer new copies of its rows on every refresh.
            break if each.equal?(row) || (row[:key] && each[:key] == row[:key])

            heading = each if each[:heading]
          end
          heading ? Options.text(heading[:place] || heading[:heading]) : @options[:untitled].to_s
        end

        # Writes what the waiting key row asks for, naming it as the list shows it, after a refusal why
        # the key was refused.
        #
        # @return [String] The help.
        def wait_help
          key = shown_value(@waiting_row)
          keep = @waiting_row[:keep_key] || KEEP_KEY
          return format(REFUSED_HELP, @refusal, keep, key) if @refusal

          named = @waiting_row[:list_name] ? Options.text(@waiting_row[:list_name]) : short_name(@waiting_row)
          format(WAIT_HELP, named, Controls.name, keep, key)
        end

        # Names a row without its mod, for the help.
        #
        # @param row [Hash] The row.
        # @return [String] The name.
        def short_name(row)
          Options.text(row[:name]).sub(/\A\s*\[[^\]]+\]\s*/, "").sub(/\A[\s\->]+/, "").strip
        end

        # Takes confirm on a row: a row of values steps on, a key row waits for its key unless its
        # :fixed tells why it cannot move, a button row presses through its :press, else the handler.
        #
        # @param row [Hash] The row of Options > Mods.
        def confirm(row)
          return UI.buzz unless Options.enabled?(row)
          return open_values(row) if row[:list]
          return change(row, 1) if row[:sub]

          if Options.key_row?(row)
            fixed = row[:fixed].respond_to?(:call) ? row[:fixed].call : nil
            return fixed ? UI.buzz(fixed) : start_wait(row)
          end
          return press(row) if row[:press].respond_to?(:call)

          handler = @options[:handler]
          handler && handler.call(row[:key]) ? UI.confirm_sound : UI.buzz
        end

        # Takes Left or Right, or a click on a value's arrows, on a row of values; a row with :list
        # changes only through its list.
        #
        # @param row [Hash] The row of Options > Mods.
        # @param step [Integer] -1 or 1.
        def side(row, step)
          return if !row[:sub] || row[:list]
          return UI.buzz unless Options.enabled?(row)

          change(row, step)
        end

        # Steps a row's value, with the cursor's sound.
        #
        # @param row [Hash] The row of Options > Mods.
        # @param step [Integer] -1 or 1.
        def change(row, step)
          return UI.buzz unless Options.step(row, step)

          Sound.play_cursor
          refresh
          emit(:change, row, Options.current(row))
        end

        # Opens the list of a row's values under the row's value, the one in use greyed out; the value
        # picked goes to the row as a step would.
        #
        # @param row [Hash] The row of Options > Mods.
        def open_values(row)
          values = Options.values_of(row)
          now = Options.current(row)
          choices = values.map { |value| value == now ? { :text => value.to_s, :disabled => true, :tooltip => IN_USE_TIP } : value.to_s }
          params = { :row => list.index.to_i }
          params[:under] = "##{id}" if id
          opened = UI.menu(choices, params) do |choice, index, why|
            next Options.log("closed the list of #{row[:key]} without a pick: #{why}") unless choice

            Options.pick(row, values[index])
            refresh
            emit(:change, row, Options.current(row))
          end
          opened ? UI.confirm_sound : UI.buzz
        end

        # Has a key row wait for its next key, the keys of the other key rows taken unless it holds
        # the keys.
        #
        # @param row [Hash] The key row.
        def start_wait(row)
          UI.confirm_sound
          @waiting_row = row
          @refusal = nil
          @kept_keys = @options[:hold_keys] ? held_wasd_keys(row) : {}
          KeyCapture.start(@list, @options[:hold_keys] ? @kept_keys : taken_keys(row), row[:action] || row[:key], own_keys(row))
          refresh
        end

        # Tells the keys the other WASD rows hold unsaved, which the waiting row may not take.
        #
        # @param row [Hash] The waiting key row.
        # @return [Hash{Integer => String}] Each key with the name of the row that holds it.
        def held_wasd_keys(row)
          kept = {}
          (@held || []).each do |change|
            other = source_row(change[:key])
            next unless other && other[:wasd_key_row] && change[:key] != row[:key] && change[:code] > 0

            kept[change[:code]] = Options.text(other[:name]).strip
          end
          kept
        end

        # Lists the keys that put a row back on its default, which it takes though another has them.
        #
        # @param row [Hash] The key row.
        # @return [Array<Integer>] Windows' codes.
        def own_keys(row)
          row[:own_keys].respond_to?(:call) ? Array(row[:own_keys].call) : []
        end

        # Presses a button row through its own :press, which answers whether it did.
        #
        # @param row [Hash] The button row.
        def press(row)
          row[:press].call ? UI.confirm_sound : UI.buzz
        rescue => e
          Tree.log("the button row #{row[:key]} failed: #{Logging.failure(e)}")
          UI.buzz
        end

        # Tells the keys the other key rows have, which the waiting row may not take: for a hotkey's
        # row the other hotkeys' as Hotkeys.taken_keys tells them, so game hotkeys of two menu
        # screens may share a key, then those of the rows of no hotkey defined now, such as
        # remembered ones.
        #
        # @param row [Hash] The waiting key row.
        # @return [Hash{Integer => String}] Each key with the name of the row that has it.
        def taken_keys(row)
          taken = row[:action] ? Hotkeys.taken_keys(row[:action]) : {}
          (@source || Options.rows).each do |other|
            next if other.equal?(row) || !Options.key_row?(other) || (row[:action] && other[:action])

            code = Options.current(other).to_i
            taken[code] ||= Options.text(other[:name]).strip if code > 0
          end
          taken
        end

        # Binds the key C#'s tree took for the waiting key row and tells change, or with :hold_keys
        # holds it; the wait ends.
        #
        # @param code [Integer] Windows' code of the key.
        def take_key(code)
          row = @waiting_row
          return unless row
          return hold(row, code) if @options[:hold_keys]

          Options.bind(row, code)
          finish_wait
          emit(:change, row, code)
        end

        # Holds the key C#'s tree took for the waiting key row: the row's saved key, or a key of its
        # default while it has its default, drops its change. A key other rows hold waits for the
        # warning, which opens once the key is let go, the row red meanwhile. The wait ends.
        #
        # @param row [Hash] The key row.
        # @param code [Integer] Windows' code of the key.
        def hold(row, code)
          own = own_keys(row).include?(code)
          back = code == Options.current(row).to_i || (own && HeldKeys.on_default?(row))
          holders = HeldKeys.holders(row, code, own, @source || []).map { |key| source_row(key) }.compact
          unless holders.empty?
            @pending = { :row => row, :code => code, :own => own, :back => back, :holders => holders }
            HeldKeys.log("#{held_line(row, code)}, which #{full_names(holders)} #{holders.size == 1 ? 'holds' : 'hold'}; warned")
            return finish_wait
          end

          HeldKeys.hold(row, back ? 0 : code, own)
          HeldKeys.log(back ? "#{Options.text(row[:name]).strip} back on its saved key, nothing to save" : "#{held_line(row, code)}, not saved yet")
          finish_wait
        end

        # Opens the warning of a key other rows hold, once that key is let go: Confirm takes the key
        # from them, Cancel leaves the row as it was; either way no row stays red.
        def warn_taken
          pending = @pending
          return unless pending && !pending[:asked]

          pending[:asked] = true
          key = Options::Keys.name(pending[:code])
          places = pending[:holders].map { |holder| format(HOLDER_IN, short_name(holder), place_of(holder)) }
          names = pending[:holders].map { |holder| short_name(holder) }
          text = format(TAKEN_WARNING, key, places.join(HOLDERS_JOINED), names.join(HOLDERS_JOINED))
          asked = UI.confirm(text, :yes => TAKE_TEXT, :no => KEEP_TEXT, :lit => :yes) { |yes| answer_taken(pending, yes) }
          answer_taken(pending, false, "the warning did not open; another question is open") unless asked
        end

        # Takes the key the warning asked about from its holders, or leaves the row as it was.
        #
        # @param pending [Hash] What the warning asked about.
        # @param yes [Boolean] Whether the player answered Confirm.
        # @param why [String] Why the key is not taken, for the log.
        def answer_taken(pending, yes, why = "Cancel")
          @pending = nil if @pending.equal?(pending)
          row = pending[:row]
          line = held_line(row, pending[:code])
          if yes
            HeldKeys.take(row, pending[:code], pending[:own], pending[:back], @source || [])
            HeldKeys.log("#{line}, taken from #{full_names(pending[:holders])} (#{TAKE_TEXT}), not saved yet")
          else
            HeldKeys.log("#{line} dropped, #{full_names(pending[:holders])} #{pending[:holders].size == 1 ? 'keeps' : 'keep'} it (#{why})")
          end
          refresh unless disposed?
        end

        # Words the log line of a key given a row.
        #
        # @param row [Hash] The key row.
        # @param code [Integer] Windows' code of the key.
        # @return [String] The line's start.
        def held_line(row, code)
          "#{Options.text(row[:name]).strip} held on #{Options::Keys.name(code)} in #{Controls.name} (key code #{code})"
        end

        # Names rows by their full names, for the log.
        #
        # @param rows [Array<Hash>] The rows.
        # @return [String] The names.
        def full_names(rows)
          rows.map { |row| Options.text(row[:name]).strip }.join(HOLDERS_JOINED)
        end

        # Tells why a key was refused in the help, and logs it.
        #
        # @param code [Integer] Windows' code of the key.
        # @param owner [String] Whose the key is: "game", "framework", "hotkey" or "chord".
        # @param taker [String, nil] The row that has it, nil for any other owner.
        def refuse(code, owner, taker)
          KeyCapture.refused(code, owner, taker)
          key = Options::Keys.name(code)
          @refusal = case owner
                     when "hotkey" then (@kept_keys || {}).key?(code) ? format(WASD_KEY, key) : format(TAKEN, key, Hotkeys.shown_name(taker.to_s))
                     when "framework" then format(FRAMEWORK_KEY, key)
                     when "chord" then CHORD
                     when "wasd" then format(WASD_KEY, key)
                     else format(GAME_KEY, key)
                     end
          show_help
        end

        # Ends the wait: the rows show anew.
        def finish_wait
          @waiting_row = nil
          @refusal = nil
          refresh
        end
      end
    end
  end
end
