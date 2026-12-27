#----------------------------------------------------------------
#  message_log.rbx
#
#  Changelog:
#      Paulinchen  2026-12-28: Drew the lines of the place over the rows as long as those between them
#      Paulinchen  2026-12-27: Showed every line of the history, only the rows around those in sight made
#                            - Went to the place before and after by Left and Right
#                            - Kept with each save where its history had got to
#      Paulinchen  2026-12-24: Put a button on the Bar and a keybind that open the Message log at any time
#                            - Kept the log's rows with each save
#                            - Said so where the log has no lines yet
#      Paulinchen  2026-12-23: Took a line's picture from the speech's picture of a speaker, which a bubble's pin shows too
#      Paulinchen  2026-12-22: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The Message log: every line of the story, up to where the save loaded was made, as a visual novel's
  # history, newest at the bottom, a faint marker naming the place above the lines said there, the
  # marker of the lines being read kept over the rows. Its button on the Bar and its keybind open it
  # on the map, Up while a message waits for the player, and the Log button of the box over the Bar;
  # the novel scenes keep their own.
  #
  # It must never interrupt the game, so every entry point rescues.
  module MessageLogView
    UI = Mod_Framework::UI

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "message log"

    # Who hooks the game's message.
    TAG = "Mod Framework message log"

    # The topics of C#'s MessageTopics that tell what a save keeps of the log and start it anew from that.
    SAVED_TOPIC = "ui.message_log.saved"
    RESTORE_TOPIC = "ui.message_log.restore"

    # The topics that count the log's rows and lines, read rows and find the places around a row.
    SIZE_TOPIC = "ui.message_log.size"
    ROWS_TOPIC = "ui.message_log.rows"
    PLACES_TOPIC = "ui.message_log.places"

    # What the contents of a save keep the newest rows under, and the history's id and position.
    SAVE_KEY = :mod_framework_message_log
    HISTORY_KEY = :mod_framework_message_history

    # The keys its key help names: those the rows scroll by, a line and a page, those that go to the
    # place before and after, and cancel.
    KEYS = [{ :key => ["Up", "Down"], :text => "Line" }, { :key => "Page Up or Down", :text => "Page" }, { :key => ["Left", "Right"], :text => "Place" },
            { :button => :B, :text => "Close" }]

    # The window's title, id and size in the UI's pixels; the rows take what the rest leaves of it.
    TITLE = "Message log"
    ID = :mf_message_log
    WIDTH = 620
    HEIGHT = 522

    # What the window says without a line.
    EMPTY = "No lines yet"

    # The keybind that opens the log, its button on the Bar and that button's icon.
    HOTKEY = :mf_message_log
    BUTTON = :mf_message_log_button
    ICON = 4

    # The id of the paper that scrolls the rows.
    PAGE_ID = :mf_message_log_page

    # The room around the rows inside the paper, in units of spacing.
    PAGE_PADDING = 1

    # The width of the names' column.
    NAME_WIDTH = 96

    # The size of a line's text and the height of each of its lines, in the UI's pixels: about 16
    # pixels a character and 42 between lines on a 1280x960 screen, as the approved look has them.
    TEXT_SIZE = 22
    TEXT_LINE = 23

    # The width of the bar in the theme's main color before the newest line's text.
    BAR_WIDTH = 2

    # The marks around a place's name.
    DIAMOND = "\u25c6"

    # How often the story logged a line or a save or a new game started the log anew, which renders
    # an open log anew.
    @serial = 0

    # What a save keeps as C# told it last and the serial it was told at, nil before.
    @kept = nil
    @kept_at = nil

    # Hooks Up on a message that waits for the player.
    def self.install
      return unless defined?(::Window_Message)

      Hooks.after(::Window_Message, :update, TAG) { Mod_Framework::MessageLogView.update(self) }
    end

    # Opens the log as Up is pressed while the map's or the battle's message waits for the player,
    # as the game opens the novel's backlog.
    #
    # @param window [Window_Message] The message.
    def self.update(window)
      return unless window.pause && Input.trigger?(:UP)
      return if defined?(::Window_NovelMessage) && window.is_a?(::Window_NovelMessage)

      open_log
    rescue => e
      log_once([:update, e.class], "opening the Message log by Up FAILED: #{Logging.failure(e)}")
    end

    # Notes that the log changed, so an open log shows it.
    def self.logged
      @serial += 1
    end

    # Tells how often the log changed.
    #
    # @return [Integer] The count.
    def self.serial
      @serial
    end

    # Opens the Message log unless it is open, whatever opened it.
    def self.open_log
      return if UI::Engine::HotkeyOpener.new(LogWindow).open?

      log("the Message log opened") if UI.open(LogWindow) { |_result, why| Mod_Framework::MessageLogView.closed(why) }
    rescue => e
      log_once([:open, e.class], "opening the Message log FAILED: #{Logging.failure(e)}")
    end

    # Notes that the log closed.
    #
    # @param why [Symbol] What closed it.
    def self.closed(why)
      log("the Message log closed (#{why})")
    end

    # Tells what a save keeps of the log: the newest rows, plain arrays, texts and numbers, and the
    # history's id and position, read anew once the log changed.
    #
    # @remarks The game makes a save's contents at the start of every battle too.
    # @return [Array] The rows, see rows, and the id and position as a text or nil.
    def self.kept
      return @kept if @kept_at == @serial

      @kept = Array(Mod_Framework.bridge.call!(SAVED_TOPIC))
      @kept_at = @serial
      @kept
    rescue => e
      log_once([:kept, e.class], "reading the Message log FAILED: #{Logging.failure(e)}")
      [[], nil]
    end

    # Counts the log.
    #
    # @return [Array<Integer>] Its rows, and the lines among them.
    def self.size
      ask(SIZE_TOPIC, nil, [0, 0])
    end

    # Reads rows of the log, oldest first.
    #
    # @param first [Integer] The first row's number, counted from 0.
    # @param count [Integer] How many.
    # @return [Array<Array>] Each ["line", name, picture, file, index, text] or ["place", name].
    def self.rows(first, count)
      ask(ROWS_TOPIC, [first, count], [])
    end

    # Finds the places around a row.
    #
    # @param row [Integer] The row's number.
    # @return [Array<Integer, nil>] The rows of the place it was said at, of the place before that and of the next one.
    def self.places(row)
      ask(PLACES_TOPIC, row, [])
    end

    # Asks C# about the log.
    #
    # @param topic [String] The topic.
    # @param request [Object] What it takes.
    # @param none [Object] The answer while C# gives none.
    # @return [Object] The answer.
    def self.ask(topic, request, none)
      Mod_Framework.bridge.call!(topic, request)
    rescue => e
      log_once([:ask, topic, e.class], "reading the Message log (#{topic}) FAILED: #{Logging.failure(e)}")
      none
    end
    private_class_method :ask

    # Adds what a save keeps of the log to its contents.
    #
    # @param contents [Hash] The contents the game made.
    # @return [Hash] The contents.
    def self.saved(contents)
      contents[SAVE_KEY], history = kept
      contents[HISTORY_KEY] = history if history
      contents
    rescue => e
      log_once([:saved, e.class], "keeping the Message log with the save FAILED: #{Logging.failure(e)}")
      contents
    end

    # Starts the log anew from the contents of a save the game loaded.
    #
    # @param contents [Hash] The contents.
    def self.loaded(contents)
      history = contents[HISTORY_KEY]
      restore([contents[SAVE_KEY], history && history.to_s], contents.key?(SAVE_KEY) ? "a save" : "a save without a log")
    end

    # Starts the log anew from what a save kept, empty for a save without it, for a new game and for
    # what the bridge refuses.
    #
    # @param saved [Array, nil] What kept told, nil for none.
    # @param why [String] What starts it anew, for the log.
    def self.restore(saved, why)
      lines = Mod_Framework.bridge.call(RESTORE_TOPIC, saved) || Mod_Framework.bridge.call(RESTORE_TOPIC)
      logged
      log("the Message log starts with #{lines.to_i == 1 ? '1 line' : "#{lines.to_i} lines"} (#{why})")
    rescue => e
      log_once([:restore, e.class], "starting the Message log anew FAILED: #{Logging.failure(e)}")
    end

    Hotkeys.define(HOTKEY, :key => :none, :name => "#{Additions::GROUP}#{TITLE}", :help => "Opens the Message log on the map: the lines of the story.",
                           :scenes => Object.const_defined?(:Scene_Map) ? ::Scene_Map : nil, :log => self)

    # The Message log's window.
    class LogWindow < UI::Component
      hotkey HOTKEY

      # Tells whether the log's button is on the Bar: where the game's lines reach the log.
      #
      # @return [Boolean] Whether it is.
      def self.on_bar?
        Speech.installed?
      end

      watch { Mod_Framework::MessageLogView.serial }

      # The row of the place that is kept over the rows, nil for none.
      state(:pinned) { MessageLogView.places([MessageLogView.size[0] - 1, 0].max)[0] }

      # Describes the window: the count of lines in its title row, a rule, the marker of the lines
      # at the top of the sight over the rows that scroll, newest at the bottom, or that there are no
      # lines yet, a rule and the key help.
      def render
        total, lines = MessageLogView.size
        window TITLE, id: ID, width: WIDTH, height: HEIGHT, opaque: true, close_outside: true, title_note: lines == 1 ? "1 line" : "#{lines} lines" do
          divider
          heading
          lines == 0 ? page { no_lines } : rows(total)
          divider
          key_help entries: KEYS, chips: true
        end
      end

      # Scrolls to the newest line as the log opens.
      def mounted
        part(PAGE_ID).scroll_to_end
      end

      private

      # Describes what the paper says without a line, in its middle.
      def no_lines
        stack grow: 1, justify: :center do
          text EMPTY, color: :dim, align: :center
        end
      end

      # Describes the paper that scrolls.
      #
      # @param more [Hash] Its params besides its look.
      # @yield What it holds.
      def page(more = {}, &block)
        paper({ scroll: :vertical, focusable: true, autofocus: true, grow: 1, id: PAGE_ID, padding: PAGE_PADDING, border: false, background: false }.merge(more), &block)
      end

      # Describes the rows: the markers and the lines, without the first marker, which is over them
      # while they are in sight.
      #
      # @param total [Integer] How many there are.
      def rows(total)
        page(spacing: 2, row_count: total, rows_from: ->(first, count) { MessageLogView.rows(first, count) }, on_scroll: ->(sight) { scrolled(sight) },
             on_side: ->(step) { go_to_place(step) }) do |row, number|
          next line(row, number == total - 1) if row[0] == "line"

          marker_row(row[1]) if number > 0
        end
      end

      # Keeps the place of the last row scrolled up past the top of the sight, wholly or in part, for
      # the heading.
      #
      # @param sight [Hash] What on_scroll tells.
      def scrolled(sight)
        whole = sight[:first] == sight[:row] + 1
        self.pinned = MessageLogView.places([whole ? sight[:row] - 1 : sight[:row], 0].max)[0]
      end

      # Goes to the first line of the place before or after the one over the rows.
      #
      # @param step [Integer] -1 for the place before, 1 for the one after.
      def go_to_place(step)
        _at, before, after = MessageLogView.places(pinned || 0)
        place = step < 0 ? before : after
        part(PAGE_ID).scroll_to_row(place + 1) if place
      end

      # Describes the heading over the rows: the place of the lines at the top of the sight, in the
      # rows' width, left of the paper's scrollbar, so its lines are as long as theirs.
      def heading
        row = pinned && MessageLogView.rows(pinned, 1)[0]
        return unless row

        stack row: true, spacing: 0, padding: [0, PAGE_PADDING] do
          stack(grow: 1) { marker_row(row[1]) }
          stack(width: UI::Engine::Box.framed_bar_room(PAGE_PADDING * UI::Engine::Theme.spacing)) {}
        end
      end

      # Describes a marker's look: thin lines across most of the row and the place's name between
      # diamonds, slanted and faint.
      #
      # @param name [String] The place.
      def marker_row(name)
        stack row: true, align_self: :stretch, spacing: 2 do
          divider grow: 1, faint: true, align_self: :center
          text "#{DIAMOND}  #{name}  #{DIAMOND}", typo: :caption, italic: true, faint: true, align: :center
          divider grow: 1, faint: true, align_self: :center
        end
      end

      # Describes a line: the face or the sprite, the name, a bar in the theme's main color for the
      # newest line, and the text.
      #
      # @param row [Array] ["line", name, picture, file, index, text].
      # @param newest [Boolean] Whether it is the newest line.
      def line(row, newest)
        stack row: true, spacing: 2 do
          picture(row)
          text row[1].to_s, typo: :body2, color: :primary, width: NAME_WIDTH
          stack width: BAR_WIDTH, align_self: :stretch, background: newest ? :primary : false do; end
          text row[5].to_s, font_size: TEXT_SIZE, line_height: TEXT_LINE, wrap: true, grow: 1
        end
      end

      # Describes a line's picture: the speaker's face, else their map sprite, else the room alone.
      #
      # @param row [Array] The line.
      def picture(row)
        face = Speech::FACE
        params = Speech.picture_params(row[2], row[3], row[4])
        return stack(width: face, height: face) {} unless params

        avatar params.merge(shape: :box, width: face, height: face, border: :edge, border_width: 1)
      end
    end

    # At load rather than as the game starts, so it stands before the buttons of the mods.
    Additions::Bar.button(BUTTON, TITLE, ICON, LogWindow, HOTKEY)
    Run.on_start("message log", :dll => true) { Mod_Framework::MessageLogView.install }
  end
end
