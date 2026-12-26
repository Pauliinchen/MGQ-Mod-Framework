#----------------------------------------------------------------
#  game_messages.rbx
#
#  Changelog:
#      Paulinchen  2026-12-26: Counted a window whose view is still to come as drawn by the framework
#      Paulinchen  2026-12-02: Told the digits of the number input through a wrap that makes no object per call
#      Paulinchen  2026-11-19: Drew the map's windows and the novel's message through the framework's view of the game's windows, placed by patch rows
#                            - Rolled the rolling text over the framework's whole screen
#                            - Drew the novel's message, its backlog with the pages as the framework drew them and the rolling text
#                            - Gave the message view the ids and the box of another message, such as the battle's
#                            - Hid the location on maps without a name and kept the skill name box at one width
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The map's message with the boxes it keeps, the map's name, the medal won, the skill's name,
  # Luka's HP and the rolling text, drawn by the framework while Game Screens says New Look; the
  # novel's message too, the novel run as on the game's 640x480 screen as the battle is, and its
  # backlog with the pages as the framework drew them. The game's windows run on and keep every
  # rule, key, text and timing; the rows below give the views their ids and places, and the views
  # here change a window's layout where a decision asks.
  module GameMessages
    UI = Mod_Framework::UI

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "game messages"

    # The id of the novel's message, which starts the ids of its boxes, and of its backlog.
    NOVEL_ID = :mf_novel_message
    BACKLOG_ID = :mf_novel_backlog

    # The id of the rolling text.
    ROLLING_ID = :mf_rolling_text

    # The rows of the windows, each [the game's window class, what the patch sets]: the messages'
    # ids, which start the ids of the boxes they keep; the number takes the wheel on a digit as Up
    # away from the player and Down toward, as the game's arrows turn it; the map's name and the
    # medal at the top left, the medal under the name; the skill's name at the top middle, 296 wide
    # inside as the game's at 640x480, so it stays 320 wide in the UI's pixels at every UI Size;
    # Luka's HP at the top right.
    ROWS = [["Window_Message", { :id => :mf_message }], ["Window_NovelMessage", { :id => NOVEL_ID }],
            ["Window_NumberInput", { :press => { :wheel => [:UP, :DOWN] } }],
            ["Window_MapName", { :id => :mf_location, :zone => { :at => :top_left, :order => 40, :name => "Location" } }],
            ["Window_GainMedal", { :id => :mf_medal, :zone => { :at => :top_left, :order => 41, :name => "Medal" } }],
            ["Window_SkillName", { :id => :mf_skill_name, :zone => { :at => :top, :name => "Skill Name", :width => 296 } }],
            ["Window_SimpleStatus", { :id => :mf_hero_hp, :zone => { :at => :top_right, :name => "Hero HP" } }]]

    # The frames the map's name and the medal take to come and go, as they fade in their text.
    FADE_FRAMES = 16

    # The width of the map's name and the medal inside their strip at the least, as the game's, and
    # the room the strip keeps beside a longer name, where it thins out.
    STRIP_WIDTH = 216
    NAME_ROOM = 64

    # The backlog's ways of scrolling, which draw its pages anew.
    BACKLOG_SCROLLS = [:cursor_down, :cursor_up, :cursor_pagedown, :cursor_pageup, :refresh_contents]

    # The press: of the backlog's pages: the wheel scrolls them a line, away from the player up,
    # and a right click closes it.
    BACKLOG_PRESS = { :wheel => [:UP, :DOWN], :right_click => :B }

    # The pages the message drew since it opened.
    @pages = 0

    # Gives the views of the map's windows and of the novel's message their ids and places, draws
    # the map's name and the medal on their strips, the novel's backlog and the rolling text through
    # their views while Game Screens says New Look, lays the novel out as on the game's 640x480
    # screen meanwhile, lets the pointer pick the number's digits, and opens the item and gift choice
    # next to the message.
    def self.install
      gate = lambda { UI.new_look? }
      UI::Engine::WindowView.rows(ROWS)
      UI.replace_window(::Window_MapName, LocationView, :if => gate) if defined?(::Window_MapName)
      UI.replace_window(::Window_GainMedal, StripView, :if => gate) if defined?(::Window_GainMedal)
      UI.replace_window(::Window_ScrollText, RollingTextView, :if => gate) if defined?(::Window_ScrollText)
      install_novel(gate) if defined?(::Scene_Novel) && defined?(::Window_NovelMessage) && defined?(::Window_BackLog)
      Hooks.after(::Window_Message, :new_page, LOG_TAG) { |*_args| Mod_Framework::GameMessages.paged(self) }
      Hooks.after(::Window_Message, :close_and_wait, LOG_TAG) { Mod_Framework::GameMessages.closed(self) }
      if defined?(::Window_NumberInput)
        [:item_max, :col_max].each do |name|
          Hooks.around(::Window_NumberInput, name, LOG_TAG, nil, :lend => true) { |window, _args, original| Mod_Framework::GameMessages.digits(window, original) }
        end
      end
      Hooks.after(::Window_KeyItem, :update_placement, LOG_TAG) { Mod_Framework::GameMessages.beside_message(self) } if defined?(::Window_KeyItem)
    end

    # Lays the novel out as on the game's 640x480 screen, draws its backlog through its view and has
    # the backlog keep the pages as the framework drew them, as the game keeps the pages it drew.
    #
    # @param gate [Proc] Answers whether the views draw.
    def self.install_novel(gate)
      Screen::Layer.game_layout(::Scene_Novel, gate)
      UI.replace_window(::Window_BackLog, BacklogView, :if => gate)
      Hooks.before(::Window_NovelMessage, :dispose, LOG_TAG) { Mod_Framework::GameMessages.novel_gone(self) }
      # The game makes the message's contents anew as each text opens, before the backlog copies the
      # page before, which it then finds blank.
      Hooks.before(::Window_NovelMessage, :open_and_wait, LOG_TAG) { Mod_Framework::UI::Engine::GameDrawing.keep_last(self) }
      Hooks.after(::Window_BackLog, :push_contents, LOG_TAG) { Mod_Framework::UI::Engine::GameDrawing.keep_page(self, @message_window) }
      Hooks.after(::Window_BackLog, :shift_contents, LOG_TAG) { Mod_Framework::UI::Engine::GameDrawing.drop_page(self) }
      Hooks.before(::Window_BackLog, :dispose, LOG_TAG) { Mod_Framework::GameMessages.backlog_gone(self) }
      BACKLOG_SCROLLS.each do |name|
        Hooks.after(::Window_BackLog, name, LOG_TAG) { |*_args| Mod_Framework::GameMessages.backlog_scrolled(self) }
      end
    end
    private_class_method :install_novel

    # Has the view of a backlog draw its pages anew as the game scrolls them or opens it.
    #
    # @param backlog [Window_BackLog] The backlog.
    def self.backlog_scrolled(backlog)
      UI::Engine::Serials.bump_id(:windows, backlog.object_id)
    end

    # Logs the pages the novel's message showed and lets go of the page it kept for the backlog, as
    # the game disposes it.
    #
    # @param message [Window_NovelMessage] The novel's message.
    def self.novel_gone(message)
      closed(message)
      UI::Engine::GameDrawing.drop_last(message)
    end

    # Lets go of the pages a backlog kept as the game disposes it, logged.
    #
    # @param backlog [Window_BackLog] The backlog.
    def self.backlog_gone(backlog)
      kept = UI::Engine::GameDrawing.drop_pages(backlog)
      log("the novel's backlog kept #{kept} #{kept == 1 ? 'page' : 'pages'}") if kept > 0
    end

    # Tells whether the framework draws a window in its place, or will as it comes in sight.
    #
    # @param window [Window_Base] The window.
    # @return [Boolean] Whether it does.
    def self.drawn?(window)
      window.instance_variable_get(:@mf_replacement) || UI::Engine::ReplacedWindows.waiting?(window) ? true : false
    end

    # Counts a page of a message the framework draws.
    #
    # @param message [Window_Message] The message window.
    def self.paged(message)
      @pages += 1 if counted?(message) && drawn?(message)
    end

    # Logs the pages a message the framework draws showed, as it closes or its novel ends.
    #
    # @param message [Window_Message] The message window.
    def self.closed(message)
      return unless counted?(message) && @pages > 0

      log("the #{message.instance_of?(::Window_Message) ? 'message' : "novel's message"} view showed #{@pages} #{@pages == 1 ? 'page' : 'pages'}")
      @pages = 0
    end

    # Tells whether the pages of a message are counted for the log: the map's and the novel's.
    #
    # @param message [Window_Message] The message window.
    # @return [Boolean] Whether they are.
    def self.counted?(message)
      message.instance_of?(::Window_Message) || (defined?(::Window_NovelMessage) && message.instance_of?(::Window_NovelMessage)) ? true : false
    end
    private_class_method :counted?

    # Tells the digits of the message's number as its rows and columns while the framework draws it,
    # so the pointer on a digit moves the game's cursor there and a click on one takes the number.
    #
    # @param window [Window_NumberInput] The number.
    # @param original [Hooks::Original] Answers the game's.
    # @return [Integer] The rows or columns.
    def self.digits(window, original)
      UI::Engine::GamePanes.pressed?(window) ? window.instance_variable_get(:@digits_max).to_i : original.call
    end

    # Opens the item and gift choice right next to the message the framework draws, above it, or
    # under a message in the upper half of the screen, where the game opens it at the screen's edge
    # away from the message.
    #
    # @param list [Window_KeyItem] The item or gift choice.
    def self.beside_message(list)
      message = list.instance_variable_get(:@message_window)
      return unless message.is_a?(::Window_Message) && drawn?(message)

      above = list.y <= message.y
      list.y = above ? message.y - list.height : message.y + message.height
      log_once([:items, above], "the item choice opens #{above ? 'above' : 'under'} the message")
    end

    # The medal won at the top left under the map's name, on a strip that thins out to both ends as
    # the game's: the look's plate while the game's windows wear the look, else the game's own strip.
    class StripView < UI::Engine::WindowView
      private

      # Tells the look of the strip, which fades in and out as the game fades its text.
      #
      # @param window [Window_Base] The window.
      # @return [Hash] The params of the hud.
      def zone_look(window)
        return { :frame => false, :motion_frames => FADE_FRAMES } unless UI::Engine::Theme.game_windows?

        { :padding => PLAIN_PADDING, :border => false, :background => { :color => :theme, :fade => [:horizontal, strip_width(window) / 2 + 3 * 4] },
          :motion_frames => FADE_FRAMES }
      end

      # Tells the width of what the strip draws, and that the game's own strip draws in it while the
      # look's plate does not.
      #
      # @param window [Window_Base] The window.
      # @param _zone [Hash] The zone the patch set.
      # @return [Hash] The width: and fills: of its contents.
      def zone_width(window, _zone)
        { :width => strip_width(window), :fills => !UI::Engine::Theme.game_windows? }
      end

      # Tells the width of what the strip draws.
      #
      # @param _window [Window_Base] The window.
      # @return [Integer] The width.
      def strip_width(_window)
        STRIP_WIDTH
      end

      # Tells whether the strip shows: while the game counts the medal's time.
      #
      # @param _window [Window_Base] The window.
      # @return [Boolean] Whether it shows.
      def zone_shows?(_window)
        !$game_temp.nil? && $game_temp.gain_medal_count.to_i > 0
      end
    end

    # The map's name at the top left, as wide as the name needs.
    class LocationView < StripView
      private

      # Tells the width of the name's strip, at least the game's.
      #
      # @param window [Window_MapName] The game's window.
      # @return [Integer] The width.
      def strip_width(window)
        name = $game_map ? $game_map.display_name.to_s : ""
        width = name.empty? ? STRIP_WIDTH : [STRIP_WIDTH, window.text_size(name).width + NAME_ROOM].max
        GameMessages.log_once([:location, name], "the location shows #{name.inspect}, #{width} wide") unless name.empty?
        width
      end

      # Tells whether the strip shows: while the game counts the name's time, the map has a name and
      # its event did not turn the name display off.
      #
      # @remarks The game counts the name's time on a map without a name too, which would show an
      #   empty plate.
      # @param window [Window_MapName] The game's window.
      # @return [Boolean] Whether it shows.
      def zone_shows?(window)
        window.instance_variable_get(:@show_count).to_i > 0 && $game_map.name_display && !$game_map.display_name.to_s.empty?
      end
    end

    # The novel's backlog: its pages one under another as the framework drew them, in a frame of
    # the game's screen's size in the middle of the screen, scrolled as the game scrolls it.
    class BacklogView < UI::Component
      # The game's backlog.
      param :game_window

      # Describes the window.
      def render
        backlog = game_window.window
        return hud(:at => :game_window, :id => BACKLOG_ID) {} unless backlog

        viewport = backlog.instance_variable_get(:@contents_viewport)
        scroll = viewport && !UI.freed?(viewport) ? viewport.oy : 0
        GameMessages.log_once(:backlog, "the novel's backlog draws its pages in a frame in the middle of the screen") if game_window.shown?
        hud at: :game_window, box: :art, id: BACKLOG_ID, z: 1, mouse: :parts, theme: :game, fade: false do
          paper UI::Engine::WindowView::FRAMED.merge(:id => :"#{BACKLOG_ID}_window", :visible => game_window.shown?) do
            contents game_window: backlog, pages: true, scroll: scroll, press: BACKLOG_PRESS, id: :"#{BACKLOG_ID}_pages"
          end
        end
      end
    end

    # The rolling text, such as the Ending's, rolled over the framework's whole screen from its foot
    # to its top, as the game rolls it over its own, in the game's time.
    class RollingTextView < UI::Component
      # The game's rolling text.
      param :game_window

      # Describes the text.
      def render
        window = game_window.window
        return hud(:at => :game_window, :id => ROLLING_ID) {} unless window

        look = UI::Engine::WindowView.look(window)
        height = Screen::Layer.screen(true, Screen::Layer.share)[1] - 2 * UI::Engine::Builtins.spacing(look[:padding])
        GameMessages.log_once([:rolling, height], "the rolling text rolls over #{height} px at the framework's scale") if game_window.shown?
        hud at: :game_window, id: ROLLING_ID, mouse: :parts, theme: :game, fade: false do
          paper look.merge(:id => :"#{ROLLING_ID}_window", :visible => game_window.shown?) do
            contents game_window: window, roll: height
          end
        end
      end
    end

    # Registered as the framework loads, before the mods, so a mod's patch or replacement of these
    # windows loads later and wins.
    install if defined?(::Window_Message)
  end
end
