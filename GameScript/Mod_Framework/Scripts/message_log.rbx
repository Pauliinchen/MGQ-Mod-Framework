#----------------------------------------------------------------
#  message_log.rbx
#
#  Changelog:
#      Paulinchen  2026-12-22: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The Message log: the story's lines since the game started or loaded, as a visual novel's
  # history, newest at the bottom, a faint marker naming the place above the lines said there, the
  # marker of the lines being read kept over the rows. Up opens it while a message waits for the
  # player, and so does the Log button of the box over the Bar; the novel scenes keep their own.
  #
  # It must never interrupt the game, so every entry point rescues.
  module MessageLogView
    UI = Mod_Framework::UI

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "message log"

    # Who hooks the game's message.
    TAG = "Mod Framework message log"

    # The topic of C#'s MessageTopics that lists the log's rows.
    ROWS_TOPIC = "ui.message_log.rows"

    # The keys its key help names: those the rows scroll by, a line and a page, and cancel.
    KEYS = [{ :key => ["Up", "Down"], :text => "Line" }, { :key => ["Page Up", "Page Down"], :text => "Page" }, { :button => :B, :text => "Close" }]

    # The window's title, id and width, and the height of its rows, in the UI's pixels.
    TITLE = "Message log"
    ID = :mf_message_log
    WIDTH = 620
    PAGE_HEIGHT = 400

    # The id of the paper that scrolls the rows, and the start of the ids of the markers.
    PAGE_ID = :mf_message_log_page
    MARKER_ID = "mf_message_log_place_"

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

    # How often the story logged a line or the log was emptied, which renders an open log anew.
    @serial = 0

    # The handle of the open log, nil while it is closed.
    @handle = nil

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

    # Opens the Message log unless it is open.
    def self.open_log
      return if @handle && @handle.open?

      @handle = UI.open(LogWindow) { |_result, why| Mod_Framework::MessageLogView.closed(why) }
      log("the Message log opened")
    rescue => e
      log_once([:open, e.class], "opening the Message log FAILED: #{Logging.failure(e)}")
    end

    # Notes that the log closed.
    #
    # @param why [Symbol] What closed it.
    def self.closed(why)
      @handle = nil
      log("the Message log closed (#{why})")
    end

    # Lists the log's rows.
    #
    # @return [Array<Array>] Each ["line", name, picture, file, index, text] or ["place", name].
    def self.rows
      Array(Mod_Framework.bridge.call(ROWS_TOPIC))
    rescue => e
      log_once([:rows, e.class], "reading the Message log FAILED: #{Logging.failure(e)}")
      []
    end

    # The Message log's window.
    class LogWindow < UI::Component
      watch { Mod_Framework::MessageLogView.serial }

      # The place of the marker the scrolled rows passed last, nil for none.
      state :pinned, nil

      # Describes the window: the count of lines in its title row, a rule, the marker of the lines
      # at the top of the sight over the rows that scroll, newest at the bottom, a rule and the key
      # help.
      def render
        rows = MessageLogView.rows
        count = rows.count { |row| row[0] == "line" }
        newest = rows.rindex { |row| row[0] == "line" }
        window TITLE, id: ID, width: WIDTH, opaque: true, title_note: count == 1 ? "1 line" : "#{count} lines" do
          divider
          heading(rows)
          paper scroll: :vertical, focusable: true, autofocus: true, height: PAGE_HEIGHT, id: PAGE_ID, padding: PAGE_PADDING, border: false, background: false,
                on_scroll: ->(lines) { scrolled(lines) } do
            stack spacing: 2 do
              rows.each_with_index do |row, place|
                next marker(row[1], place) if row[0] == "place" && place > 0

                line(row, place, place == newest) if row[0] == "line"
              end
            end
          end
          divider
          key_help entries: KEYS, chips: true
        end
      end

      # Scrolls to the newest line as the log opens.
      def mounted
        part(PAGE_ID).scroll_to_end
      end

      private

      # Keeps the last marker scrolled up past the top of the sight for the heading.
      #
      # @param lines [Hash] What on_scroll tells.
      def scrolled(lines)
        last = Array(lines[:passed]).reverse.find { |id| marker_id?(id) }
        self.pinned = last ? last.to_s[MARKER_ID.size..-1].to_i : nil
      end

      # Tells whether an id is a marker's.
      #
      # @param id [Symbol, String] The id.
      # @return [Boolean] Whether it is.
      def marker_id?(id)
        id.to_s.start_with?(MARKER_ID)
      end

      # Describes the heading over the rows: the marker the scrolled rows passed last, else the log's
      # first, which the rows leave out so it never shows twice; in the rows' width, left of the
      # paper's scrollbar, so its lines are as long as theirs.
      #
      # @param rows [Array<Array>] The rows.
      def heading(rows)
        row = rows[pinned || 0]
        return unless row && row[0] == "place"

        stack padding: [0, PAGE_PADDING + UI::Engine::Box.plain_bar_room.to_f / UI::Engine::Theme.spacing, 0, PAGE_PADDING] do
          marker_row(row[1])
        end
      end

      # Describes a marker between the rows, with its id, which the pinning reads.
      #
      # @param name [String] The place.
      # @param place [Integer] Its place among the rows.
      def marker(name, place)
        stack id: :"#{MARKER_ID}#{place}", key: place do
          marker_row(name)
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
      # @param place [Integer] Its place among the rows.
      # @param newest [Boolean] Whether it is the newest line.
      def line(row, place, newest)
        stack row: true, spacing: 2, key: place do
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
        case row[2]
        when "face" then avatar face: [row[3], row[4]], shape: :box, width: face, height: face, scale: :auto, sampling: :smooth, border: :edge, border_width: 1
        when "sprite" then avatar character: { :sprite => row[3], :index => row[4] }, image: :sprite, shape: :box, width: face, height: face, scale: :auto, sampling: :sharp, border: :edge, border_width: 1
        else stack width: face, height: face do; end
        end
      end
    end

    Run.on_start("message log", :dll => true) { Mod_Framework::MessageLogView.install }
  end
end
