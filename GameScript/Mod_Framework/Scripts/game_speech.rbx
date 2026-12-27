#----------------------------------------------------------------
#  game_speech.rbx
#
#  Changelog:
#      Paulinchen  2026-12-28: Let go of the history of the Message log at the title
#      Paulinchen  2026-12-27: Noted a map without a title in the Message log by its own name
#                            - Noted the map in the Message log as a new game or a loaded save opens it
#      Paulinchen  2026-12-26: Noted the caller of a common event before and after the call, not around it
#                            - Made a page that asks with the item choice or the gift list as wide as its rows, the list in the page's font
#                            - Counted the gift list in the height of a box that asks with it
#      Paulinchen  2026-12-24: Showed a line without a speaker beside the party leader in an event the player started by confirm, such as a sign's
#                            - Kept the Message log with each save
#                            - Placed the box of a line without a name by the height it draws, its choices counted, so it ends at the Bar's top
#                            - Measured a line in several colors with each run right after the one before it, as it draws
#                            - Offered Speech Bubbles as a row of UI Additions, whose Off turns the bubbles off too
#      Paulinchen  2026-12-23: Kept the last row of a text in the box over the Bar on its page
#                            - Read a name in a message's first row in every game, where it has no name box code
#                            - Sized the message to its page in the untranslated game too, and back once it closed
#                            - Broke a row too wide for the bubble between two Japanese letters
#                            - Left Speech Bubbles out of a game whose message lacks what they change
#                            - Sized the text of a bubble with a pin as wide as it draws, so its sides keep the same room
#                            - Hung a speaker's bubble from the pin at a corner, above and below stretching right or left of it, the text clear of the cut round the head
#                            - Told C# how many Show Texts there are where a line is written, so the speaker list knows a page that changed
#                            - Told the interpreter that called a common event
#                            - Named the messages that show as toasts in the help of Speech Bubbles
#                            - Handed C# a page's Show Text commands as they are, which it groups as it does the maps' own
#                            - Took no event for a line's runner once the map's events have ended, so a parallel event's line has none
#                            - Knew a line by the map its event started on once the event moved the party, and took no event of the new map for the one that runs it
#                            - Read the name the untranslated game writes as a message's first row, the row left out of the text
#                            - Told C# where each event stands and the faces of each page's lines, to find more speakers
#                            - Bound a line in the speaker list to a figure on another map than the line's
#                            - Drew a speaker's map sprite in the pin at whole screen pixels per pixel, its figure whole in the head
#                            - Widened a bubble to its name label where the name is wider than the text
#                            - Showed a named speaker whose figure does not show in a bubble without a pointer in the middle of a screen half, in place of the plate and the box
#                            - Kept a speaker's bubble where it was once their figure stops showing during the page, its pin's head alone
#                            - Showed the face beside the text of the box over the Bar and of a line without a name in a pin's head alone
#                            - Showed the speaker's face, else their map sprite, in a map pin pointing at them from a bubble, the face left out of a box
#                            - Showed the speaker's name over the Bar on the name label of the other pages
#                            - Filled the speaker's name label with the theme's background, as the box it names
#                            - Sized a page by its own rows where a page break or more rows than fit follow it
#                            - Kept the side or the half the first page of a message took for its next pages, while it lies clear
#                            - Showed the pause sign right after the last letter, the page one sign wider where its last line leaves no room
#                            - Typed a page's letters at 35 a second, each fading in, as visual novels do
#      Paulinchen  2026-12-22: Bound common events' lines in the speaker list, the common event a line runs in followed as the game calls it
#                            - Found more speakers: by the speaker list mods add to, by an event's own name past the party's lines, by the sheets of the game's maps
#                            - Kept a line without a name at the message's own place
#                            - Placed the box of a speaker without a figure in the middle of a screen half, as the plate
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  # Speech Bubbles, an experimental row of UI Additions: the game's own message, its text,
  # name, pause sign, choices and the other boxes it keeps, drawn in the theme's look where the
  # speaker is: in a bubble beside a speaker whose figure shows on the map, its pin pointing at
  # them; in the same bubble without a pointer in the middle of a screen half for a named speaker
  # whose figure does not show; over the Bar in a scene with a full-body picture; beside the party
  # leader for a line no one speaks in an event the player started by confirm, such as a sign's; and
  # at the message's own place for any other line without a name. The game's window still runs every rule, key
  # and timing; this script only sizes it to the text, types its letters at a visual novel's pace,
  # each fading in, and tells its view where it draws. Off, or for a message with a dim or
  # see-through background, the message draws and types as before.
  #
  # It must never interrupt the game, so every entry point rescues.
  module Speech
    UI = Mod_Framework::UI

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "speech"

    # Who hooks the game's message.
    TAG = "Mod Framework speech"

    # The setting that keeps the Speech Bubbles row, 1 for On.
    SETTING = "ui_speech_bubbles"

    # The UI Additions row's key, name, help and values.
    OPTION = :mf_ui_speech_bubbles
    OPTION_NAME = "Speech Bubbles"
    OPTION_HELP = "Experimental. On: the story's lines show beside the character who speaks, in the middle of the screen's left or right half " \
                  "while they are not on the screen, and over the Bar in scenes with a full-body picture. " \
                  "Signs, books and other objects you check show beside your party leader. Items gained, full heals and locked chests " \
                  "show as notices that need no key.\nOff: the game's message box."
    ON = "On"
    OFF = "Off"

    # The topics of C#'s MessageTopics.
    SPEAKER_TOPIC = "ui.messages.speaker"
    ACTORS_TOPIC = "ui.messages.actors"
    MAPS_TOPIC = "ui.messages.maps"
    BIND_TOPIC = "ui.messages.bind"
    NAME_ROW_TOPIC = "ui.messages.name_row"
    PICTURE_TOPIC = "ui.messages.picture"
    HALF_SIDE_TOPIC = "ui.messages.half_side"
    LINE_TOPIC = "ui.message_log.line"
    PLACE_TOPIC = "ui.message_log.place"
    LAST_TOPIC = "ui.message_log.last"

    # The font size and line height the game's message takes in a bubble and a box (20
    # pixels high at 1280x960, as in the decided pictures), and in the box over the Bar (31 pixels).
    # The game moves on by the font's size where the line is lower, so a lower line would push a
    # page's last row to a page of its own.
    FONT = 17
    LINE = 18
    FULL_FONT = 26
    FULL_LINE = 26

    # The side of a face, 48 pixels of a 1280x960 screen.
    FACE = 27

    # Letters that reach as high and as low as a line's letters reach, which a line's room round
    # its letters is measured by (line_room).
    INK_SAMPLE = "Hgjpqy"

    # The side of the head of a bubble's map pin: a face inside its edge.
    PIN = FACE + 2 * UI::Engine::Avatar::PIN_INSET

    # The narrowest text of a bubble, how much wider each try makes it until the page fits the
    # game's rows, and the widest, where the game pages on as it does.
    NARROWEST = 150
    WIDTH_STEP = 40
    WIDEST = 360

    # The rows of a page, as the game's message holds.
    ROWS = 4

    # The letters a page types a second, as visual novels type; the game's own message types one a
    # frame.
    LETTERS_PER_SECOND = 35

    # The rows the box over the Bar holds at the least, so it keeps its height on short lines.
    FULL_ROWS = 2

    # The room between the box over the Bar and the screen's edges, 10 pixels of a 1280x960 screen.
    MARGIN = 6

    # The room inside the boxes, in units of 4 px.
    PADDING = 2

    # The room between a face and the text.
    FACE_GAP = 6

    # The lines before the current one the box over the Bar shows above it, and their opacities,
    # the older fainter, so they fade upward.
    PEEK_LINES = 2
    PEEK_OPACITIES = [150, 220]

    # The band behind the peek: dark at its foot, thinning to nothing toward its top.
    PEEK_BAND = { :color => [0, 0, 0, 210], :fade => [:top, 32] }

    # The look of a page's box: the theme's paper with its room, in a root without a frame of its own.
    PAPER = { :padding => PADDING }

    # What Speech Bubbles changes in the game's message that versions before 3 do not have.
    NEEDED = [:draw_face_hue, :text_auto_reduce?].freeze

    # A message's background that the game draws as its window, the others dim or clear.
    NORMAL_BACKGROUND = 0

    # The event commands of a Show Text and of each of its lines.
    SHOW_TEXT = 101
    SHOW_TEXT_LINE = 401

    # What a page draws: its kind (:bubble beside its speaker, :half in a screen half, :box at the
    # message's place or :full over the Bar), the speaker's plain name, the face [file, index, hue]
    # or nil, the character a bubble follows, the width of its text and its rows, its font and line
    # height, its serial, the half a :half page stands in once picked,
    # the sides a bubble may take in the order a tie prefers them, whether it was logged, the log's
    # picture of the speaker [kind, file, index], what found the speaker, such as "the speaker
    # list", the number of the game's message it is a page of, where the line is written, for the
    # log, the width its text draws in at the scale, the room for the pause sign after its last
    # line too (column), whether it is its message's last page, and the height of the boxes the
    # message keeps under its text (kept_height).
    Page = Struct.new(:kind, :name, :face, :character, :width, :rows, :font, :line, :serial, :side, :sides, :logged, :picture, :by, :message, :written, :column, :last, :kept)

    # What found the place of a line no one speaks beside the party leader, for the log.
    INTERACTION = "interaction"

    # The game's code that opens the window of the party's gold, as its message converts it.
    GOLD_CODE = "\e$"

    # The sides of its speaker a bubble may take, in the order a tie prefers them: away from the
    # leader at the left or at the right first, then above and below.
    BUBBLE_SIDES_LEFT = [:left, :right, :top, :bottom].freeze
    BUBBLE_SIDES_RIGHT = [:right, :left, :top, :bottom].freeze

    # The places of its speaker a bubble with a pin may take, as BUBBLE_SIDES_LEFT and
    # BUBBLE_SIDES_RIGHT order them, above and below stretching right of the pin before left.
    PIN_SIDES_LEFT = [:left, :right, :top_right, :top_left, :bottom_right, :bottom_left].freeze
    PIN_SIDES_RIGHT = [:right, :left, :top_right, :top_left, :bottom_right, :bottom_left].freeze

    @serial = 0

    # The side or the half the first page of a message took that its next pages start from:
    # [the message's number, who speaks (speaker), the side], nil before one.
    @kept_side = nil

    # The number of the game's message that shows now, counted on as the game clears each, over
    # every new game and load, so a page of a message after a load never takes a side kept before.
    @message = 0

    # The pages of the shown map's events whose Show Text lines C# has, by the events' ids, and the
    # map's id.
    @sent_pages = {}
    @sent_map = nil

    # Where a line is written that no page or common event holds, as C#'s speaker list takes it: [map,
    # event, page, common event].
    NOWHERE = [0, 0, 0, 0].freeze

    # Whether C# has the database's actors and the game's map files, whose sheets find a speaker's
    # figure.
    @actors_sent = false

    # Whether the game's message is hooked.
    @installed = false

    # Hooks the game's message and offers the Speech Bubbles row.
    def self.install
      return unless defined?(::Window_Message) && defined?(::Game_Interpreter)

      lacking = NEEDED.reject { |name| ::Window_Message.method_defined?(name) }
      return left_out(lacking) unless lacking.empty?

      UI.replace_window(::Window_Message, SpeechView, :if => lambda { Mod_Framework::Speech.drawn_here? },
                                                       :params => lambda { |_window| { :box => (UI::Engine::ReplacedWindows.scene_box || [nil])[0] } })
      hook_window
      hook_log
      hook_common_events
      hook_interactions
      @installed = true
      Hooks.after(::Scene_Title, :start, TAG) { Mod_Framework::Speech.title_opened } if defined?(::Scene_Title)
      Hooks.after(::Scene_Map, :start, TAG) { Mod_Framework::Speech.map_opened } if defined?(::Scene_Map)
      Options.keep(OPTION, Additions::GROUP + OPTION_NAME, OPTION_HELP, lambda { [ON, OFF] }, lambda { picked? ? ON : OFF },
                   lambda { |value| pick(value == ON) })
    end

    # Leaves Speech Bubbles out of a game whose message it can not change: no row, and Off whatever
    # the settings kept.
    #
    # @param lacking [Array<Symbol>] The methods the game's message does not have.
    def self.left_out(lacking)
      @on = false
      log("Speech Bubbles is left out: this version of the game has no Window_Message##{lacking.join(' and no Window_Message#')}")
    end
    private_class_method :left_out

    # Tells whether the game's message is hooked, so its lines reach the Message log.
    #
    # @return [Boolean] Whether it is; false in a game left out.
    def self.installed?
      @installed
    end

    # Tells whether the Speech Bubbles row says On.
    #
    # @return [Boolean] Whether it does; false until the player picks On.
    def self.picked?
      @on = Settings.setting(SETTING).to_s == "1" if @on.nil?
      @on
    end

    # Tells whether the bubbles show: while UI Additions and its Speech Bubbles row are on.
    #
    # @return [Boolean] Whether they do.
    def self.on?
      picked? && Additions.on?
    end

    # Keeps the Speech Bubbles row's value.
    #
    # @param on [Boolean] Whether On is picked.
    def self.pick(on)
      @on = on
      kept = Settings.store(SETTING, on ? 1 : 0)
      log("Speech Bubbles is #{on ? ON : OFF} from the next line#{kept ? '' : ', not kept'}")
      hand_over
    end
    private_class_method :pick

    # Tells whether the framework draws the game's message here, which a speech page needs: on the
    # map and in a scene laid out as on the game's screen while Game Screens says New Look.
    #
    # @return [Boolean] Whether it does.
    def self.drawn_here?
      UI::Engine::ReplacedWindows.scene_box ? true : false
    end

    # Tells whether a message's page is still to be picked while the game opens it for a speech
    # page, so neither the game's box nor the framework's shows before the page does.
    #
    # @param window [Window_Message] The window.
    # @return [Boolean] Whether it is.
    def self.pending?(window)
      window.instance_variable_get(:@mf_fresh) && on? && window.instance_of?(::Window_Message) && drawn_here? && normal_background? ? true : false
    end

    # Tells whether the game's message draws its own window as its background, as a speech page
    # needs, not the dim strip or nothing.
    #
    # @return [Boolean] Whether it does.
    def self.normal_background?
      $game_message && $game_message.background.to_i == NORMAL_BACKGROUND ? true : false
    end

    # Tells the page a message window draws now.
    #
    # @param window [Window_Message] The window.
    # @return [Page, nil] The page, nil while it draws as the game's.
    def self.page_of(window)
      window.instance_variable_get(:@mf_speech)
    end

    # Hooks the message window: each page picks where it draws, and while a page draws as speech
    # the window takes its size, font and line height, types its letters at LETTERS_PER_SECOND,
    # leaves its face to the view and opens no name box, whose name the view shows.
    def self.hook_window
      paging = lambda { |window| !page_of(window).nil? }
      Hooks.before(::Window_Message, :new_page, TAG) { |text, _pos| Mod_Framework::Speech.paged(self, text) }
      Hooks.around(::Window_Message, :wait_for_one_character, TAG, nil, :guard => paging) { |window, _args, original| Mod_Framework::Speech.typed(window, original) }
      Hooks.before(::Window_Message, :process_all_text, TAG) { @mf_fresh = true }
      Hooks.after(::Window_Message, :close_and_wait, TAG) { Mod_Framework::Speech.closed(self) }
      Hooks.around(::Window_Message, :window_width, TAG, nil, :guard => paging) { |window, _args, _original| Mod_Framework::Speech.page_of(window).width + 2 * window.standard_padding }
      Hooks.around(::Window_Message, :window_height, TAG, nil, :guard => paging) { |window, _args, _original| Mod_Framework::Speech.height_of(window) }
      Hooks.around(::Window_Message, :contents_height, TAG, nil, :guard => paging) { |window, _args, _original| Mod_Framework::Speech.text_height(Mod_Framework::Speech.page_of(window)) }
      Hooks.around(::Window_Message, :line_height, TAG, nil, :guard => paging) { |window, _args, _original| Mod_Framework::Speech.page_of(window).line }
      Hooks.around(::Window_Message, :new_line_x, TAG, nil, :guard => paging) { |_window, _args, _original| 0 }
      Hooks.around(::Window_Message, :draw_face_hue, TAG, nil, :guard => paging) { |_window, _args, _original| nil }
      Hooks.around(::Window_Message, :text_auto_reduce?, TAG, nil, :guard => paging) { |_window, _args, _original| false }
      Hooks.after(::Window_Message, :reset_font_settings, TAG) { |*_args| Mod_Framework::Speech.sized(self) }
      if defined?(::Window_NameMessage)
        named = lambda { |name| !page_of(name.instance_variable_get(:@message_window)).nil? }
        Hooks.around(::Window_NameMessage, :start, TAG, nil, :guard => named) { |_name, _args, _original| nil }
      end
      hook_choices
    end
    private_class_method :hook_window

    # Hooks the lists the message asks with: while the message draws as speech, its choices take the
    # page's font and line height, as the page's text does, and its item choice and gift list the
    # page's font, their rows as high as an icon.
    def self.hook_choices
      choosing = lambda { |list| !page_of(list.instance_variable_get(:@message_window)).nil? }
      Hooks.around(::Window_ChoiceList, :line_height, TAG, nil, :guard => choosing) { |list, _args, _original| Mod_Framework::Speech.page_of(list.instance_variable_get(:@message_window)).line }
      Hooks.after(::Window_ChoiceList, :reset_font_settings, TAG) { |*_args| Mod_Framework::Speech.sized(self, Mod_Framework::Speech.page_of(@message_window)) }
      return unless defined?(::Window_KeyItem) && ::Window_KeyItem.method_defined?(:create_contents)

      Hooks.after(::Window_KeyItem, :create_contents, TAG) { Mod_Framework::Speech.sized(self, Mod_Framework::Speech.page_of(@message_window)) }
    end
    private_class_method :hook_choices

    # Hooks what feeds the Message log: the story's Show Text lines as the game adds them, the map
    # and the battle as places, and the saves, which keep it, a new game starting it empty; notes
    # whether a text belongs to an interaction as the game adds it too, since a script's event may
    # end before the message opens; and counts the game's messages as it clears each, so a page tells
    # the message it belongs to.
    def self.hook_log
      Hooks.after(::Game_Message, :add, TAG) do |_text|
        @mf_story = true if Mod_Framework::Speech.story_line?
        # Set at every text, since one shown as a toast is never cleared.
        @mf_interaction = Mod_Framework::Speech.interaction ? true : nil
      end
      Hooks.after(::Game_Message, :clear, TAG) { @mf_story = @mf_interaction = nil; Mod_Framework::Speech.message_ended }
      Hooks.after(::Game_Map, :setup, TAG) { |*_args| Mod_Framework::Speech.place(Mod_Framework::UI::Game.place_name(self)) }
      Hooks.after(::Scene_Battle, :start, TAG) { Mod_Framework::Speech.place(Mod_Framework::UI::Game.place_name) } if defined?(::Scene_Battle)
      return unless defined?(::DataManager)

      saves = ::DataManager.singleton_class
      Hooks.around(saves, :make_save_contents, TAG) { |_manager, _args, original| Mod_Framework::MessageLogView.saved(original.call) }
      Hooks.after(saves, :extract_save_contents, TAG) { |contents| Mod_Framework::MessageLogView.loaded(contents) }
      Hooks.after(saves, :setup_new_game, TAG) { Mod_Framework::MessageLogView.restore(nil, "a new game") }
    end
    private_class_method :hook_log

    # Hooks the player's check of what confirm starts, by a key or a click, so the lines of the event
    # it starts that no one speaks show beside the party leader (see interaction).
    def self.hook_interactions
      Hooks.after(::Game_Player, :check_action_event, TAG) { Mod_Framework::Speech.checked } if defined?(::Game_Player) && ::Game_Player.method_defined?(:check_action_event)
    end
    private_class_method :hook_interactions

    # Follows the common events the game's interpreters call: the game runs a called common event in
    # an interpreter of its own that it keeps nowhere, so the caller notes it as the interpreter is
    # made, and forgets it as the call or the caller ends. Notes where each interpreter's page is
    # written too, as the game leaves its map (see leaving).
    def self.hook_common_events
      Hooks.before(::Game_Interpreter, :command_117, TAG) { Mod_Framework::Speech.calling(self) }
      Hooks.after(::Game_Interpreter, :command_117, TAG, nil, :paired => true) { Mod_Framework::Speech.call_ended(self) }
      Hooks.after(::Game_Interpreter, :initialize, TAG) { |*_args| Mod_Framework::Speech.called(self) }
      Hooks.after(::Game_Interpreter, :clear, TAG) { @mf_child = @mf_written = @mf_pressed = nil }
      Hooks.before(::Game_Map, :setup, TAG) { |*_args| Mod_Framework::Speech.leaving }
    end
    private_class_method :hook_common_events

    # Notes an interpreter whose Call Common Event starts, for which the game makes the interpreter
    # of the common event next (see called).
    #
    # @param interpreter [Game_Interpreter] The caller.
    def self.calling(interpreter)
      @calling = interpreter
    end

    # Forgets the interpreter of the common event an interpreter called, as the call ends.
    #
    # @param interpreter [Game_Interpreter] The caller.
    def self.call_ended(interpreter)
      @calling = nil
      interpreter.instance_variable_set(:@mf_child, nil)
    end

    # Notes a new interpreter as the one of the common event its caller calls, where a call made it,
    # and its caller on it (see caller_of).
    #
    # @param child [Game_Interpreter] The new interpreter.
    def self.called(child)
      caller = @calling
      return unless caller

      @calling = nil
      caller.instance_variable_set(:@mf_child, child)
      child.instance_variable_set(:@mf_caller, caller)
    end

    # Tells the interpreter that called the common event an interpreter runs.
    #
    # @param interpreter [Game_Interpreter] The interpreter.
    # @return [Game_Interpreter, nil] The caller, nil for one no call made.
    def self.caller_of(interpreter)
      interpreter.instance_variable_get(:@mf_caller)
    end

    # Marks the map's interpreter as run by the player's confirm where that started an event of the
    # map; the game clears the mark with the interpreter, as the event ends or another starts.
    def self.checked
      interpreter = $game_map.interpreter
      interpreter.instance_variable_set(:@mf_pressed, true) if interpreter.running? && interpreter.event_id.to_i > 0
    rescue => e
      log_once([:checked, e.class], "noting the event confirm started FAILED: #{Logging.failure(e)}")
    end

    # Finds the interpreter the player's confirm started that runs now: the one that runs, or a
    # caller of its common event. The game's message notes it at each text it gets (see hook_log).
    #
    # @return [Game_Interpreter, nil] The interpreter, nil in a battle, while none the confirm started
    #   runs, and past the first line a speaker said or a map change.
    def self.interaction
      return nil if $game_party.in_battle

      interpreter = innermost($game_map.interpreter)
      interpreter = caller_of(interpreter) until interpreter.nil? || interpreter.instance_variable_get(:@mf_pressed)
      interpreter
    end

    # Tells whether the message's text belongs to an interaction, as noted when the game added it.
    #
    # @return [Boolean] Whether it does.
    def self.interaction_text?
      $game_message.instance_variable_get(:@mf_interaction) ? true : false
    end
    private_class_method :interaction_text?

    # Ends the interaction the line belongs to, as a speaker says it: what follows without a speaker
    # is narration, which shows at the message's own place.
    def self.interaction_ended
      $game_message.instance_variable_set(:@mf_interaction, nil)
      pressed = interaction
      pressed.instance_variable_set(:@mf_pressed, nil) if pressed
    end
    private_class_method :interaction_ended

    # Notes on the interpreters that run on where their pages are written, as the game leaves the
    # map: the next map's events are not theirs, though one may have the same id. Ends the
    # interaction one of them runs, or a text still to show belongs to, too, as the object the player
    # checked is left behind.
    def self.leaving
      $game_message.instance_variable_set(:@mf_interaction, nil) if $game_message
      interpreter = $game_map.interpreter
      while interpreter
        written = written_at(interpreter)
        interpreter.instance_variable_set(:@mf_written, written) unless written.equal?(NOWHERE)
        interpreter.instance_variable_set(:@mf_pressed, nil)
        interpreter = interpreter.instance_variable_get(:@mf_child)
      end
    rescue => e
      log_once([:leaving, e.class], "noting where the running event started FAILED: #{Logging.failure(e)}")
    end

    # Picks where a page of the game's message draws, sizes the window to its text and logs the
    # story's line as its first page starts, a name the text's first row holds read and left out.
    #
    # @param window [Window_Message] The window.
    # @param text [String] The page's text with the game's codes, and the pages after it.
    def self.paged(window, text)
      fresh = window.instance_variable_get(:@mf_fresh)
      window.instance_variable_set(:@mf_fresh, nil)
      sized_for = window.instance_variable_get(:@mf_speech)
      name, body = named(window, text, fresh)
      shown = body.dup
      page = decide(window, shown, name)
      window.instance_variable_set(:@mf_speech, page)
      interaction_ended unless name.empty?
      page.kept = kept_height(window, page, shown) if page
      text.replace(shown) if page
      if page || sized_for
        resize(window)
        name_box(window, page)
      end
      window.instance_variable_set(:@mf_logged, logged_line(window, body, page, name)) if fresh
      page.logged = window.instance_variable_get(:@mf_logged) ? true : false if page
      UI::Engine::Serials.bump_id(:windows, window.object_id)
    rescue => e
      window.instance_variable_set(:@mf_speech, nil)
      log_once([:paged, e.class], "placing the game's message as speech FAILED, so it draws as the game's: #{Logging.failure(e)}")
    end

    # Tells the speaker's name and the text a page of the game's message shows: the name box's, else
    # the one the message's first row holds, read as the message starts and kept for its next pages,
    # as the untranslated game writes every name and a translation those it has not reached yet.
    #
    # @param window [Window_Message] The window.
    # @param text [String] The page's text with the game's codes, and the pages after it.
    # @param fresh [Boolean] Whether the message starts.
    # @return [Array<String>] [the name, "" for none, the text without the name's row].
    def self.named(window, text, fresh)
      name = window.instance_variable_get(:@name_text).to_s
      return [name, text] unless name.empty?
      return [window.instance_variable_get(:@mf_name).to_s, text] unless fresh

      row = Mod_Framework.bridge.call(NAME_ROW_TOPIC, text)
      window.instance_variable_set(:@mf_name, row ? row[0] : "")
      row || ["", text]
    end
    private_class_method :named

    # Tells the height of the window of a page: of a line without a name in the box, what the box
    # draws, its text and the boxes the message keeps under it, or the pin's head beside them, inside
    # its paper, so the game places the whole box; else the game's for its rows.
    #
    # @param window [Window_Message] The window.
    # @return [Integer] The height.
    def self.height_of(window)
      page = page_of(window)
      return window.fitting_height(page.rows) unless page.kind == :box

      [text_height(page) + page.kept.to_i, head_beside(page) ? PIN : 0].max + paper_room
    end

    # Tells the room a page's paper takes on two opposite sides together: its frame and its padding.
    #
    # @return [Integer] The pixels.
    def self.paper_room
      2 * (UI::Engine::Box::FRAME + UI::Engine::Builtins.spacing(PADDING))
    end
    private_class_method :paper_room

    # Tells the height of a page's text, by which the game pages on, whatever else its window holds.
    #
    # @param page [Page] The page.
    # @return [Integer] The height.
    def self.text_height(page)
      page.rows * page.line
    end

    # Tells the height of the boxes the message keeps under the text of a page in the box, which show
    # once the text is typed: its choices, number or item choice on its last page, at the size the
    # game gives them, and the party's gold.
    #
    # @param window [Window_Message] The window, its page set, whose line height its choices take.
    # @param page [Page] The page.
    # @param text [String] The page's text, and the pages after it.
    # @return [Integer] The height, 0 for a page that keeps none or is no box.
    def self.kept_height(window, page, text)
      return 0 unless page.kind == :box

      gold = window.instance_variable_get(:@gold_window)
      shown = gold && (gold.openness > 0 || text[/\A[^\f]*/].include?(GOLD_CODE)) ? [gold] : []
      shown << asked_window(window) if page.last
      shown.compact.map { |kept| kept.height - kept.padding - UI::Engine::GameDrawing.bottom_padding(kept) }.inject(0, :+)
    rescue => e
      log_once([:kept, e.class], "measuring the choices under a message FAILED, so its box is placed by its text: #{Logging.failure(e)}")
      0
    end
    private_class_method :kept_height

    # Hands out the window of what the message asks of the player, sized by its own rule.
    #
    # @remarks The game sizes it only as it opens, after the text; until its first use the number
    #   input has no height at all.
    # @param window [Window_Message] The window.
    # @return [Window_Base, nil] The window, nil for a message that asks nothing.
    def self.asked_window(window)
      kept = asking(window)
      return nil unless kept

      if kept.is_a?(::Window_ChoiceList)
        kept.refresh
        return nil if kept.item_max == 0
      end
      kept.update_placement
      kept
    end
    private_class_method :asked_window

    # Hands out the window of what the message asks of the player, as it is.
    #
    # @param window [Window_Message] The window.
    # @return [Window_Base, nil] The window, nil for a message that asks nothing.
    def self.asking(window)
      asked = MessageRoom.asked
      asked && window.instance_variable_get(MessageRoom::ASKED[asked])
    end
    private_class_method :asking

    # Tells the width the list a message asks with needs inside its page: a row's of the item choice
    # and the gift list.
    #
    # @param window [Window_Message] The window.
    # @return [Integer] The width, 0 for a message that asks with neither.
    def self.list_width(window)
      defined?(::Window_KeyItem) && asking(window).is_a?(::Window_KeyItem) ? MessageRoom::ITEM_ROW : 0
    end
    private_class_method :list_width

    # Sizes the message to its page, or to the game's own size without one, with contents to match,
    # and places it through the game's placement, which MessageRoom keeps in the free room.
    #
    # @remarks The translations' message script loads after the framework's hooks, so its new_page sizes
    #   the window for the page before, ahead of this hook; the untranslated game never sizes it anew.
    # @param window [Window_Message] The window.
    def self.resize(window)
      window.height = window.window_height
      window.width = window.window_width
      window.create_contents
      window.update_placement
    end
    private_class_method :resize

    # Closes the name box the game opened for a page that shows the name itself, and opens it for
    # one in the game's look, where the game has a name box.
    #
    # @param window [Window_Message] The window.
    # @param page [Page, nil] The page, nil for the game's look.
    def self.name_box(window, page)
      return unless window.respond_to?(:start_name_window)

      page ? window.instance_variable_get(:@name_window).force_close : window.start_name_window
    end
    private_class_method :name_box

    # Ends a message's speech once the game closed it, the window its own size again.
    #
    # @param window [Window_Message] The window.
    def self.closed(window)
      spoken = page_of(window)
      window.instance_variable_set(:@mf_speech, nil)
      window.instance_variable_set(:@mf_logged, nil)
      resize(window) if spoken
    end

    # Waits after a letter of a speech page through the game's own wait, a frame each time, for the
    # frames letter_paced gives it, the letter fading in from the frame it was typed in; where the
    # game's wait goes on at once, as confirm, \> and the message skip make it, every letter the
    # page typed shows whole at once.
    #
    # @param window [Window_Message] The window.
    # @param original [Hooks::Original] The game's wait for one letter.
    def self.typed(window, original)
      drawn = UI::Engine::Key.frame
      letter_paced(window, drawn).times do |waited|
        original.call
        return written_at_once(window) if UI::Engine::Key.frame == drawn + waited
      end
      nil
    end

    # Notes the letter a page drew last as typed in a frame and tells the frames it waits:
    # LETTERS_PER_SECOND share the frames of a second, one or two each at 60 frames a second, the
    # part of a frame left over carried to the next letter, so the pace keeps without drifting.
    #
    # @param window [Window_Message] The window.
    # @param frame [Integer] The frame, Key.frame.
    # @return [Integer] The frames.
    def self.letter_paced(window, frame)
      UI::Engine::GameDrawing.typed(window, frame)
      owed = window.instance_variable_get(:@mf_letter_owed).to_i + Graphics.frame_rate
      frames = owed / LETTERS_PER_SECOND
      window.instance_variable_set(:@mf_letter_owed, owed - frames * LETTERS_PER_SECOND)
      frames
    rescue => e
      log_once([:typed, e.class], "pacing a letter FAILED, so it waits a frame as the game's: #{Logging.failure(e)}")
      1
    end
    private_class_method :letter_paced

    # Shows every letter a page typed whole, once the game writes on without waiting.
    #
    # @param window [Window_Message] The window.
    # @return [nil] Always.
    def self.written_at_once(window)
      UI::Engine::GameDrawing.shown_whole(window)
      nil
    rescue => e
      log_once([:whole, e.class], "showing the typed letters whole FAILED: #{Logging.failure(e)}")
      nil
    end
    private_class_method :written_at_once

    # Sets the font of a page's text, or of its choices, as the game resets its font.
    #
    # @param window [Window_Base] The message or its choice list.
    # @param page [Page, nil] The page, nil while the message draws as the game's.
    def self.sized(window, page = page_of(window))
      window.contents.font.size = page.font if page && !window.contents.disposed?
    rescue => e
      log_once([:sized, e.class], "sizing the speech's font FAILED: #{Logging.failure(e)}")
    end

    # Tells whether the game adds a line of the story's Show Text now: the interpreter of the map,
    # or of the battle, or the common event it runs, stands on a line of a Show Text, which the
    # game adds as it reads it; a script's text, such as a skill's shout, stands on no such line.
    #
    # @return [Boolean] Whether it does.
    def self.story_line?
      interpreter = innermost($game_party.in_battle ? $game_troop.interpreter : $game_map.interpreter)
      list = interpreter.instance_variable_get(:@list)
      command = list && list[interpreter.instance_variable_get(:@index).to_i]
      command && command.code == SHOW_TEXT_LINE ? true : false
    end

    # Picks a page's kind and size: none for another window than the map's message, a dim or
    # see-through background or the row off; the box over the Bar while a full-body picture shows;
    # else by the speaker (see placed).
    #
    # @param window [Window_Message] The window.
    # @param text [String] The page's text.
    # @param name [String] The speaker's name.
    # @return [Page, nil] The page, nil for the game's look.
    def self.decide(window, text, name)
      return nil unless on? && window.instance_of?(::Window_Message) && $game_message
      return refused(:drawn, "Game Screens says Old Look or the framework does not draw this screen's windows") unless drawn_here?
      return refused(:background, "the message's background is dim or see-through") unless normal_background?

      shown = Mod_Framework.bridge.call(PICTURE_TOPIC, "pictures" => shown_pictures, "face" => $game_message.face_name.to_s) || {}
      page = Page.new
      page.face = message_face
      if shown["full_body"]
        page.kind = :full
        page.name = plain_name(name)
        page.face = nil if shown["pictured"]
      else
        placed(page, name)
      end
      size(window, page, text)
      page.serial = (@serial += 1)
      page.message = @message
      page.sides = bubble_sides(page) if page.kind == :bubble
      log("page #{page.serial}: #{page.kind}#{page.name.empty? ? '' : " for #{page.name}"}#{page.character.is_a?(::Game_Event) ? " beside event #{page.character.id}" : ''}#{page.by.to_s.empty? ? '' : " (#{page.by}; #{page.written})"}, #{page.width}x#{page.rows} rows")
      page
    end

    # Logs once per reason why a page draws as the game's while Speech Bubbles is On.
    #
    # @param reason [Symbol] The reason's key.
    # @param why [String] The reason.
    # @return [nil] Always, the game's look.
    def self.refused(reason, why)
      log_once([:refused, reason], "Speech Bubbles is On, but the message draws as the game's: #{why}")
      nil
    end
    private_class_method :refused

    # Tells the plain name of a name box's text.
    #
    # @param name [String] The text.
    # @return [String] The name.
    def self.plain_name(name)
      return "" if name.empty?

      answer = Mod_Framework.bridge.call(SPEAKER_TOPIC, "name" => name, "names" => [])
      answer ? answer["name"].to_s : name
    end
    private_class_method :plain_name

    # Picks where a speaker's page draws by the party member or the map's event C#'s
    # Speakers.Find picks: in a bubble beside their character while its figure shows on the
    # screen (Game.figure_shows?); a named speaker's else in a bubble in a screen half; a line no one
    # speaks beside the party leader where the player checked an object (interaction), and else, as a
    # line without a name, in the box. The log's picture of a speaker without a face is the sprite of
    # that same character.
    #
    # @param page [Page] The page, whose kind, name, character and picture it sets.
    # @param name [String] The name box's text.
    def self.placed(page, name)
      send_actors
      members = $game_party.members
      shown = members.map { |actor| member_character(actor) }
      events = map_events
      running, source, text, texts = running_line
      answer = Mod_Framework.bridge.call(SPEAKER_TOPIC, "name" => name, "face" => $game_message.face_name.to_s, "face_index" => $game_message.face_index.to_i,
                                                        "map" => $game_map.map_id, "party" => $game_party.all_members.map { |actor| actor.name.to_s },
                                                        "members" => members.each_with_index.map { |actor, place| [actor.name.to_s, shown[place] ? true : false] },
                                                        "running" => events.index { |each| each[0].id == running } || -1, "source" => source, "text" => text, "texts" => texts,
                                                        "player" => [$game_player.x, $game_player.y],
                                                        "events" => events.map { |each| [each[0].id] + each.drop(1) })
      sent_lines(events) if answer
      answer ||= {}
      page.name = answer["name"].to_s
      page.by = answer["by"].to_s
      page.written = source_text(source, text)
      member = answer["member"].to_i
      found = answer["event"].to_i
      character = if member >= 0 then shown[member]
                  elsif found >= 0 then events[found][0]
                  end
      interaction_ended if member >= 0 || found >= 0
      return beside_leader(page) if page.name.empty? && interaction_text? && UI::Game.figure_shows?($game_player)

      page.picture = sprite_of(character) unless page.face
      page.kind = if character && UI::Game.figure_shows?(character) then :bubble
                  elsif page.name.empty? then :box
                  else :half
                  end
      page.character = page.kind == :bubble ? character : nil
    end
    private_class_method :placed

    # Places a line no one speaks in a bubble beside the party leader, without a picture, so its tail
    # is the plain one.
    #
    # @param page [Page] The page.
    def self.beside_leader(page)
      page.kind = :bubble
      page.character = $game_player
      page.face = nil
      page.by = INTERACTION
    end
    private_class_method :beside_leader

    # Readies the story's speakers and starts the Message log empty, which lets go of its history's
    # file, so another game can go on with it while this one stands at the title.
    def self.title_opened
      hand_over
      MessageLogView.restore(nil, "the title")
    end

    # Does what the map screen's start asks for: hands C# what the bubbles need and notes the map in
    # the Message log, which a new game or a loaded save has just started anew.
    def self.map_opened
      hand_over
      place(UI::Game.place_name)
    end

    # Hands C# the database's actors and the game's map files while the bubbles are on, as the title
    # or the map shows, which follows a change of the UI Additions row, or the row turns On, so the
    # maps are read before the first line asks for a speaker, and never while they are off.
    def self.hand_over
      send_actors if on?
    rescue => e
      log_once([:title, e.class], "handing C# the actors and the map files FAILED: #{Logging.failure(e)}")
    end

    # Hands C# the database's actors once, in the order of their ids from 1, each [name, face file,
    # face index, character sheet, character index], and the game's map files as the game names them,
    # which C# reads in the background for the sheets they give each speaker; both find a speaker's
    # figure.
    def self.send_actors
      return if @actors_sent

      actors = Array($data_actors).drop(1).map do |actor|
        actor ? [actor.name.to_s, actor.face_name.to_s, actor.face_index.to_i, actor.character_name.to_s, actor.character_index.to_i] : ["", "", 0, "", 0]
      end
      Mod_Framework.bridge.call(ACTORS_TOPIC, actors)
      files = map_files
      Mod_Framework.bridge.call(MAPS_TOPIC, "maps" => files)
      @actors_sent = true
      log("handed C# the sheets of #{actors.size} actors and #{files.size} map files to read")
    end
    private_class_method :send_actors

    # Lists the game's map files as the game names them (DataManager.map_file_name), for the maps
    # its map infos hold, those of the other map folders too.
    #
    # @return [Array<String>] The files, relative to the game's folder.
    def self.map_files
      infos = $data_mapinfos.instance_variable_get(:@data) || [$data_mapinfos]
      ids = []
      infos.each_with_index { |each, folder| each.keys.each { |id| ids << folder * 1000 + id } if each.respond_to?(:keys) }
      ids.map { |id| ::DataManager.map_file_name(id) }
    end
    private_class_method :map_files

    # Tells the line the map's events run now: the id of the event of the innermost running
    # interpreter of the map, as a common event it calls runs for it, while the map it started on
    # shows; where the line is written, in the common event that shows it, called, reserved or run by
    # itself, else on the event's page (see written_at); and, for a line of a Show Text (see
    # story_line?), which Show Text there it is, which the speaker list knows a line by, and how many
    # there are, by which it knows a page that changed. The interpreter stands on the line's last row
    # or the choices after it, past no other Show Text. A parallel event's own interpreter is not
    # read, so its lines, said while the map's own interpreter has ended, have no runner and no source.
    #
    # @return [Array] [event id or 0, [map, event, page, common event], Show Text or 0, Show Texts].
    def self.running_line
      return [0, NOWHERE, 0, 0] if $game_party.in_battle || !$game_map.interpreter.running?

      interpreter = innermost($game_map.interpreter)
      list = interpreter.instance_variable_get(:@list)
      shown = list && $game_message.instance_variable_get(:@mf_story)
      text = shown ? show_texts(list[0..interpreter.instance_variable_get(:@index).to_i]) : 0
      common = UI::Game.common_event_of(list).to_i
      [interpreter.same_map? ? interpreter.event_id.to_i : 0, common > 0 ? [$game_map.map_id, 0, 0, common] : written_at(interpreter), text, show_texts(list)]
    end
    private_class_method :running_line

    # Counts the Show Texts among an interpreter's commands.
    #
    # @param list [Array<RPG::EventCommand>, nil] The commands, nil for none.
    # @return [Integer] The Show Texts.
    def self.show_texts(list)
      Array(list).count { |command| command.code == SHOW_TEXT }
    end
    private_class_method :show_texts

    # Tells where an interpreter's page is written: noted as the game left the map its event started
    # on (see leaving), else the page of the shown map's event whose commands it runs.
    #
    # @param interpreter [Game_Interpreter] The interpreter.
    # @return [Array<Integer>] [map, event, page as the editor numbers it, 0], NOWHERE for commands
    #   of no event's page.
    def self.written_at(interpreter)
      written = interpreter.instance_variable_get(:@mf_written)
      return written if written

      id = interpreter.event_id.to_i
      list = interpreter.instance_variable_get(:@list)
      event = list && id > 0 && interpreter.same_map? ? $game_map.events[id] : nil
      page = event ? Array(event.instance_variable_get(:@event).pages).index { |each| each.list.equal?(list) } : nil
      page ? [$game_map.map_id, id, page + 1, 0] : NOWHERE
    end
    private_class_method :written_at

    # Tells where a line is written, for the log.
    #
    # @param source [Array<Integer>] Where, as running_line tells it.
    # @param text [Integer] Which Show Text there.
    # @return [String] The place.
    def self.source_text(source, text)
      return "no Show Text" if source.equal?(NOWHERE) || text == 0

      "Show Text #{text} of #{source[3] > 0 ? "common event #{source[3]}" : "event #{source[1]}, page #{source[2]}"}, map #{source[0]}"
    end
    private_class_method :source_text

    # Tells the interpreter that runs now: the deepest of the common events an interpreter calls
    # (see hook_common_events).
    #
    # @param interpreter [Game_Interpreter] The interpreter.
    # @return [Game_Interpreter] The one that runs.
    def self.innermost(interpreter)
      while (child = interpreter.instance_variable_get(:@mf_child))
        interpreter = child
      end
      interpreter
    end
    private_class_method :innermost

    # Finds the character of a party member on the map: the player for the leader, else a follower
    # that shows them.
    #
    # @param actor [Game_Actor] The member.
    # @return [Game_Character, nil] The character, nil where none shows them.
    def self.member_character(actor)
      return $game_player if $game_party.leader.equal?(actor)

      $game_player.followers.each { |follower| return follower if follower.actor.equal?(actor) && follower.visible? }
      nil
    end
    private_class_method :member_character

    # Lists the map's events, each with the Show Text commands of its page, whose names C# reads for the
    # event's own name, nil where C# has them already (see sent_lines), its graphic, which C# tells a
    # character by, and where it stands.
    #
    # @return [Array] Each [event, commands or nil, sheet, index, tile, see-through, x, y].
    def self.map_events
      @sent_pages.clear unless @sent_map == $game_map.map_id
      @sent_map = $game_map.map_id
      $game_map.events.values.map do |event|
        [event, page_lines(event), event.character_name.to_s, event.character_index.to_i, event.tile_id.to_i, event.transparent ? true : false, event.x, event.y]
      end
    end
    private_class_method :map_events

    # Tells the Show Text commands of an event's page for C#, which keeps the names in them per event
    # of the shown map, so a map's long pages cross the bridge once.
    #
    # @param event [Game_Event] The event.
    # @return [Array<Array>, nil] Each [code, parameters], none for an event without a page; nil
    #   where C# has them.
    def self.page_lines(event)
      page = event.instance_variable_get(:@page)
      return nil if page && @sent_pages[event.id].equal?(page)

      shown = page ? Array(page.list).select { |command| command.code == SHOW_TEXT || command.code == SHOW_TEXT_LINE } : []
      shown.map { |command| [command.code, command.parameters] }
    end
    private_class_method :page_lines

    # Notes the pages whose Show Text lines C# got with a speaker's question.
    #
    # @param events [Array] The events as map_events lists them.
    def self.sent_lines(events)
      events.each { |each| @sent_pages[each[0].id] = each[0].instance_variable_get(:@page) }
    end
    private_class_method :sent_lines

    # Tells the log's picture of a speaker without a face: its map sprite.
    #
    # @param character [Game_Character, nil] The speaker's character.
    # @return [Array, nil] [:sprite, file, index], nil for none.
    def self.sprite_of(character)
      return nil unless character && !character.character_name.to_s.empty?

      [:sprite, character.character_name.to_s, character.character_index.to_i]
    end
    private_class_method :sprite_of

    # Lists the names of the pictures the map shows.
    #
    # @return [Array<String>] The names.
    def self.shown_pictures
      names = []
      $game_map.screen.pictures.each { |picture| names << picture.name if !picture.name.to_s.empty? && picture.opacity > 0 }
      names
    end
    private_class_method :shown_pictures

    # Sizes a page: the box over the Bar as wide as the screen leaves, the others as narrow as
    # holds the page in the game's rows, no wider than WIDEST and no narrower than the rows broken
    # as Japanese (Measure#break_rows) or as a list it asks with (list_width), with room for the pause
    # sign after its last line (signed), and as high as its lines; and tells whether it is its
    # message's last page.
    #
    # @param window [Window_Message] The window.
    # @param page [Page] The page, whose width, rows, font and line it sets.
    # @param text [String] The page's text, which takes the breaks.
    def self.size(window, page, text)
      full = page.kind == :full
      page.font = full ? FULL_FONT : FONT
      page.line = full ? FULL_LINE : LINE
      widest = full ? full_text_width(page) : WIDEST
      list = full ? 0 : list_width(window)
      width = [full ? widest : NARROWEST, list, measure.break_rows(window.contents, text, widest, page.font)].max
      loop do
        width = [width, widest].min
        fitted = measure.fit(window.contents, text, width, page.font, ROWS)
        lines = fitted[1]
        if lines || width >= widest
          width, lines = signed(window, page, text, snug(window, page, text, fitted, width), lines) unless full
          page.width = [width, list].max
          page.rows = [lines || ROWS, full ? FULL_ROWS : 1].max
          page.column = full ? width : column(window, page, text)
          page.last = lines && text !~ /\f.*\S/m ? true : false
          return
        end
        width += WIDTH_STEP
      end
    end
    private_class_method :size

    # Tells the width a page's text draws in at the scale, where the game wraps it at the page's
    # width: right of its widest line as the canvas draws its last letters (Measure#drawn_ends),
    # and of its last line with the pause sign's room after it.
    #
    # @param window [Window_Message] The window.
    # @param page [Page] The page, its width and font set.
    # @param text [String] The page's text.
    # @return [Integer] The width.
    def self.column(window, page, text)
      measure.fit(window.contents, text, page.width, page.font, ROWS)
      widest, last = measure.drawn_ends
      return page.width unless widest

      [widest, last + UI::Engine::GameDrawing::PAUSE_SIZE + UI::Engine::GameDrawing::PAUSE_GAP].max
    end
    private_class_method :column

    # Widens a page whose last line leaves no room for the pause sign after it by what it lacks,
    # measured again at each width, since the game's wrap may take a word up into the room; up to
    # one sign past WIDEST, where the sign stays inside the page over the end of the line.
    #
    # @param window [Window_Message] The window.
    # @param page [Page] The page.
    # @param text [String] The page's text.
    # @param width [Integer] The width of its text.
    # @param lines [Integer, nil] Its lines there, nil where it pages on.
    # @return [Array] The width and its lines there.
    def self.signed(window, page, text, width, lines)
      room = UI::Engine::GameDrawing::PAUSE_SIZE + UI::Engine::GameDrawing::PAUSE_GAP
      tried = width
      while tried <= WIDEST + room
        _used, fitted, last = measure.fit(window.contents, text, tried, page.font, ROWS)
        return [tried, fitted] if last + room <= tried

        tried = last + room
      end
      [width, lines]
    end
    private_class_method :signed

    # Tells the width a page's text keeps its lines at: its widest line where the game wraps it
    # into the same lines there, or for a text that pages on, into the same rows of the page, else
    # the width it was measured at, since the wrap measures each word whole and a line may need a
    # little more than its letters.
    #
    # @param window [Window_Message] The window.
    # @param page [Page] The page.
    # @param text [String] The page's text.
    # @param fitted [Array] Measure#fit's result at the width it was measured at.
    # @param width [Integer] That width.
    # @return [Integer] The width.
    def self.snug(window, page, text, fitted, width)
      used = fitted[0]
      return width unless used > 0

      again = measure.fit(window.contents, text, used, page.font, ROWS)
      again.values_at(1, 3) == fitted.values_at(1, 3) ? used : width
    end
    private_class_method :snug

    # Tells the width of the text of the box over the Bar: the UI's screen less the room at its
    # edges, inside the paper and beside the face.
    #
    # @param page [Page] The page.
    # @return [Integer] The width.
    def self.full_text_width(page)
      screen = Screen::Layer.screen(true)
      screen[0] - 2 * MARGIN - paper_room - (head_beside(page) ? PIN + FACE_GAP : 0)
    end
    private_class_method :full_text_width

    # Tells how wide a page's bubble is: what it holds (content_width), and the room its tail takes
    # at each side (Bubble.pointer), or with a pin the room around it at its places
    # (Bubble.padding), without the point in a screen half.
    #
    # @param page [Page] The page.
    # @return [Integer] The width.
    def self.bubble_width(page)
      pin = pin_of(page)
      return content_width(page, true) + 2 * UI::Engine::Bubble.pointer(:color => :theme, :point => page.kind == :bubble).inject(:+) unless pin

      sides = page.sides && page.sides.map { |side| UI::Engine::Builtins::FOLLOW_SIDES[side] }
      room = UI::Engine::Bubble.padding(:pin => pin, :sides => sides, :side => page.side || :left, :point => page.kind == :bubble, :straddle => !page.name.to_s.empty?,
                                        :line_room => line_room)
      content_width(page, true) + room[1] + room[3]
    end

    # Tells how wide what a page's bubble holds is: the wider of its text and its name label, with a
    # pin at least as wide as keeps the label clear of the cut round the pin's head
    # (Bubble.label_room), its text as wide as it draws (Page#column); or the widest it may grow,
    # the game's width of its text, so the boxes the message keeps inside it, such as its choices,
    # are never squeezed.
    #
    # @param page [Page] The page.
    # @param widest [Boolean] Whether it tells the widest it may grow.
    # @return [Integer] The width.
    def self.content_width(page, widest = false)
      pin = pin_of(page)
      label = name_width(page)
      text = pin && page.column ? (widest ? [page.column, page.width].max : page.column) : page.width
      [text, pin ? UI::Engine::Bubble.label_room(pin, label) : label].max
    end

    # Tells the room between a page's name label and its text, in units of the theme's spacing: 1,
    # or in a bubble with a pin the least of the stack's spacings that keeps its first line's
    # letters clear of a top corner cut round the pin's head (Bubble.corner_drop).
    #
    # @param page [Page] The page.
    # @return [Numeric] The units.
    def self.label_gap(page)
      pin = pin_of(page)
      return 1 unless pin && !page.name.to_s.empty?

      units = (UI::Engine::Bubble.corner_drop(pin) - UI::Engine::Chips::HEIGHT / 2.0 - line_room[0]) / UI::Engine::Theme.spacing
      UI::Engine::Builtins::STACK_SPACINGS.find { |each| each >= units && each >= 1 } || UI::Engine::Builtins::STACK_SPACINGS.last
    end

    # Hands out a picture in the UI's space, at its scale, set to the font a bubble's canvas draws
    # the game's text in at a size, which a line's drawn width is measured on (LabelCache.exact_width),
    # as the canvas measures where the text ends (GameDrawing.written_end); made anew once the UI's
    # scale changed.
    #
    # @param size [Integer] The font's size.
    # @return [Bitmap] The picture.
    def self.text_picture(size)
      factor = Screen::Layer.ui_factor
      @text_picture = nil if @text_picture && (@text_picture[0] != factor || @text_picture[1].disposed?)
      @text_picture ||= [factor, Screen::Layer.in_ui { ::Bitmap.new(1, 1) }]
      UI::Engine::Style.use_font(@text_picture[1], size, UI::Engine::Style::TEXT)
      @text_picture[1]
    end

    # Tells the rows a line of a bubble's text leaves above and below its letters, measured once
    # on INK_SAMPLE in the game's font at FONT drawn into a line of LINE pixels; none where the
    # pixels cannot be read.
    #
    # @return [Array<Integer>] The rows above and below.
    def self.line_room
      @line_room ||= begin
        picture = Screen::Layer.plain { ::Bitmap.new(LINE * INK_SAMPLE.size, LINE) }
        begin
          picture.font.size = FONT
          picture.draw_text(0, 0, picture.width, LINE, INK_SAMPLE)
          drawn = picture.respond_to?(:get_pixel) ? UI::Engine::Trim.scanned(picture, picture.rect) : picture.rect
          [drawn.y, LINE - drawn.y - drawn.height].freeze
        ensure
          picture.dispose
        end
      end
    end

    # Tells the engine's avatar of the pin a page's bubble hangs from, as the bubble takes it.
    #
    # @param page [Page] The page.
    # @return [Hash, nil] The avatar, see Builtins.cell_avatar; nil for a page that is no bubble or
    #   shows no picture.
    def self.pin_of(page)
      head = (page.kind == :bubble || page.kind == :half) && head_of(page)
      head ? UI::Engine::Builtins.cell_avatar(head) : nil
    end

    # Tells how wide a page's name label is, as its chip measures itself.
    #
    # @param page [Page] The page.
    # @return [Integer] The width, 0 without a name.
    def self.name_width(page)
      name = page.name.to_s
      return 0 if name.empty?

      @name_label ||= UI::Engine::Chip.new(nil, :font_size => UI::Engine::Chips.defaults[:font_size], :height => UI::Engine::Chips::HEIGHT)
      @name_label.measured_width(name)
    end
    private_class_method :name_width

    # Tells the avatar of the map pin that shows a speaker: their face, else their map sprite, as
    # the Message log shows them (picture_params), the sprite at whole screen pixels per pixel, its
    # figure whole in the pin's head; nil for a speaker with neither.
    #
    # @param page [Page] The page.
    # @return [Hash, nil] The avatar's params.
    def self.head_of(page)
      picture = speaker_picture(page.face, page.picture)
      return nil unless picture

      head = picture_params(*picture).merge(:shape => :pin, :width => PIN, :height => PIN)
      head[:scale] = :pixel if head[:image] == :sprite
      head
    end

    # Tells the pin's head a box shows beside its text, the box over the Bar and a line without a
    # name, which hold no bubble.
    #
    # @param page [Page] The page.
    # @return [Hash, nil] The avatar's params, nil for a page that shows none.
    def self.head_beside(page)
      page.kind == :box || page.kind == :full ? head_of(page) : nil
    end

    # Tells the face the game's message shows.
    #
    # @return [Array, nil] [file, index, hue], nil for none.
    def self.message_face
      face = $game_message.face_name.to_s
      face.empty? ? nil : [face, $game_message.face_index.to_i, $game_message.face_hue.to_i]
    end
    private_class_method :message_face

    # Tells a speaker's picture: their face, else their map sprite.
    #
    # @param face [Array, nil] Their face: [file, index, hue].
    # @param sprite [Array, nil] Their map sprite: [:sprite, file, index].
    # @return [Array, nil] [:face, file, index, hue] or the sprite, nil for neither.
    def self.speaker_picture(face, sprite)
      face ? [:face, face[0], face[1], face[2]] : sprite
    end
    private_class_method :speaker_picture

    # Tells the avatar's params of a speaker's picture: their face, scaled smooth, or their map
    # sprite, which keeps its pixels sharp.
    #
    # @param kind [Symbol, String] :face or :sprite.
    # @param file [String] The face's or the sprite's file.
    # @param index [Integer] Its place in the file.
    # @param hue [Integer] The hue a face draws in, 0 for its own colors.
    # @return [Hash, nil] The params, nil for another kind.
    def self.picture_params(kind, file, index, hue = 0)
      case kind.to_s
      when "face" then { :face => [file, index], :hue => hue.to_i, :scale => :auto, :sampling => :smooth }
      when "sprite" then { :character => { :sprite => file, :index => index }, :image => :sprite, :scale => :auto, :sampling => :sharp }
      end
    end

    # Hands out the measure of the game's wrap.
    #
    # @return [Measure] The measure.
    def self.measure
      @measure ||= Measure.new
    end
    private_class_method :measure

    # Feeds the Message log the story's line as its first page starts: its name, its picture and
    # its text without codes; novel scenes keep their own backlog.
    #
    # @param window [Window_Message] The window.
    # @param text [String] The text with the game's codes.
    # @param page [Page, nil] The page.
    # @param name [String] The speaker's name.
    # @return [Boolean] Whether the line was logged.
    def self.logged_line(window, text, page, name)
      return false if defined?(::Window_NovelMessage) && window.is_a?(::Window_NovelMessage)
      return false unless $game_message && $game_message.instance_variable_get(:@mf_story)

      name = page ? page.name : plain_name(name)
      picture = speaker_picture(message_face, page && page.picture)
      logged = Mod_Framework.bridge.call(LINE_TOPIC, "name" => name, "picture" => picture ? picture[0].to_s : "", "file" => picture ? picture[1] : "",
                                                     "index" => picture ? picture[2] : 0, "text" => text)
      return false if logged.to_s.empty?

      MessageLogView.logged
      log("logged a line#{name.empty? ? '' : " of #{name}"}")
      true
    end
    private_class_method :logged_line

    # Feeds the Message log a place, such as the map's name; one without a name is left out.
    #
    # @param name [String] The place.
    def self.place(name)
      return if name.to_s.strip.empty?

      Mod_Framework.bridge.call(PLACE_TOPIC, name.to_s)
      log("the Message log notes the place #{name}")
    rescue => e
      log_once([:place, e.class], "noting a place for the Message log FAILED: #{Logging.failure(e)}")
    end

    # Lists the lines before the current one the box over the Bar shows above it.
    #
    # @param page [Page] The page.
    # @return [Array<Array>] Each ["line", name, picture, file, index, text].
    def self.peek(page)
      Array(Mod_Framework.bridge.call(LAST_TOPIC, [PEEK_LINES, page.logged ? 1 : 0]))
    rescue => e
      log_once([:peek, e.class], "reading the lines before FAILED: #{Logging.failure(e)}")
      []
    end

    # Picks the half of the screen a bubble without a pointer stands in: the one the message's first
    # page took (kept_side), else, see C#'s Speakers.HalfSide, the one whose middle covers fewer of
    # the characters that show, by number and then by area.
    #
    # @param page [Page] The page, whose side it keeps.
    # @param size [Array<Integer>] The bubble's [width, height].
    # @return [Symbol] :left or :right.
    def self.half_side(page, size)
      return page.side if page.side

      page.side = kept_side(page)
      return page.side if page.side

      left = half_box(:left, size)
      right = half_box(:right, size)
      leader = UI::Game.anchor_of($game_player)
      free = UI.free_rect
      page.side = side_of(left, right, nil, leader ? leader[:x] : free[0], free[0] + free[2] / 2)
      log("page #{page.serial}: the #{page.kind} stands in the #{page.side} half, which covers fewer characters")
      page.side
    end

    # Counts on to the game's next message, as the game clears the one before.
    def self.message_ended
      @message += 1
    end

    # Notes the side or the half a page took as the next page of its message shows, the first
    # page's of each message only, for the message's next pages to start from (kept_side).
    #
    # @param page [Page] The page shown before.
    # @param side [Symbol, nil] The side of its speaker a bubble took, as the bubble names it, or
    #   the half of a bubble in a screen half; nil for none.
    def self.passed(page, side)
      return if side.nil? || (@kept_side && @kept_side[0] == page.message)

      @kept_side = [page.message, speaker(page), side]
      log("page #{page.serial}: the #{page.kind} took the #{side} #{page.kind == :bubble ? 'side' : 'half'}, which the message's next pages start from")
    end

    # Tells the side or the half a page starts from: the one the first page of its message took
    # where the same speaker speaks in the same kind of page, else none.
    #
    # @param page [Page] The page.
    # @return [Symbol, nil] The side or the half, nil for none.
    def self.kept_side(page)
      kept = @kept_side
      kept && kept[0] == page.message && kept[1] == speaker(page) ? kept[2] : nil
    end

    # Tells who speaks on a page, which the side a message's first page took holds for.
    #
    # @param page [Page] The page.
    # @return [Array] Its kind, the speaker's name and the character a bubble follows.
    def self.speaker(page)
      [page.kind, page.name, page.character]
    end
    private_class_method :speaker

    # Tells the sides of its speaker a bubble may take, in the order a tie prefers them: beside the
    # speaker first, away from the leader, or for the leader toward the room's middle; then above
    # and below. The bubble picks among them (see the hud's sides:).
    #
    # @param page [Page] The page.
    # @return [Array<Symbol>] The sides.
    def self.bubble_sides(page)
      at = UI::Game.anchor_of(page.character)
      leader = page.character.equal?($game_player) ? nil : UI::Game.anchor_of($game_player)
      free = UI.free_rect
      middle = leader ? leader[:x] : free[0] + free[2] / 2
      toward_left = at && (leader ? at[:x] < middle : at[:x] > middle)
      return (toward_left ? PIN_SIDES_LEFT : PIN_SIDES_RIGHT) if head_of(page)

      toward_left ? BUBBLE_SIDES_LEFT : BUBBLE_SIDES_RIGHT
    end
    private_class_method :bubble_sides

    # Asks C#'s Speakers.HalfSide which of two boxes covers fewer of the characters that show.
    #
    # @param left [Array<Integer>] The box at the left, [x, y, width, height].
    # @param right [Array<Integer>] The box at the right.
    # @param except [Game_Character, nil] A character left out, such as the speaker.
    # @param leader_x [Integer] The leader's middle, which a tie keeps away from.
    # @param middle [Integer] Where the tie's sides part.
    # @return [Symbol] :left or :right.
    def self.side_of(left, right, except, leader_x, middle)
      Mod_Framework.bridge.call(HALF_SIDE_TOPIC, [left, right, UI::Game.character_boxes(except), leader_x, middle]).to_s == "left" ? :left : :right
    end
    private_class_method :side_of

    # Tells the place of a bubble in the middle of a half of the room the docked boxes leave.
    #
    # @param side [Symbol] :left or :right.
    # @param size [Array<Integer>] Its [width, height].
    # @return [Array<Integer>] [x, y, width, height].
    def self.half_box(side, size)
      free = UI.free_rect
      middle = free[0] + (side == :left ? free[2] / 4 : free[2] * 3 / 4)
      [middle - size[0] / 2, free[1] + (free[3] - size[1]) / 2, size[0], size[1]]
    end


    # A window that runs the game's wrap of a text without drawing it, so a page's width is what the
    # game's own wrap, codes and icons make of it.
    class Measure < ::Window_Base
      # The letters Japanese may break a row before and after: kana, kanji, and the marks that end a
      # sentence or a part of it.
      JAPANESE = /[\u3001\u3002\u3005-\u3007\u3041-\u3096\u309D-\u309F\u30A1-\u30FA\u30FC-\u30FF\u3400-\u4DBF\u4E00-\u9FFF\uF900-\uFAFF]/

      # The letters no row starts with: closing marks, small letters, marks that go on and spaces.
      NO_START = " \u3000\u3001\u3002,.\uFF0C\uFF0E\u30FB\uFF65:;\uFF1A\uFF1B?!\uFF1F\uFF01\u203C\u2047\u2048\u2049" \
                 "\u30FC\uFF70\u2010\u2013\u2014\u2015\u301C\uFF5E~\u2025\u2026\u3005\u303B\u309D\u309E\u30FD\u30FE\u309B\u309C" \
                 ")]}\u2019\u201D\u3009\u300B\u300D\u300F\u3011\u3015\u3017\u3019\u301F\uFF09\uFF3D\uFF5D\uFF63\u266A\u2661\u2665" \
                 "\u3041\u3043\u3045\u3047\u3049\u3063\u3083\u3085\u3087\u308E\u3095\u3096\u30A1\u30A3\u30A5\u30A7\u30A9\u30C3\u30E3\u30E5\u30E7\u30EE\u30F5\u30F6"

      # The letters no row ends with: opening marks.
      NO_END = "([{\u2018\u201C\u3008\u300A\u300C\u300E\u3010\u3014\u3016\u3018\u301D\uFF08\uFF3B\uFF5B\uFF62"

      # What the wrap reads as the window's contents: its font, its width and its text widths.
      Sheet = Struct.new(:bitmap, :width) do
        # Tells the font.
        #
        # @return [Font] The font.
        def font
          bitmap.font
        end

        # Sets the font.
        #
        # @param font [Font] The font.
        def font=(font)
          bitmap.font = font
        end

        # Measures a text.
        #
        # @param text [String] The text.
        # @return [Rect] Its size.
        def text_size(text)
          bitmap.text_size(text)
        end

        # Tells the height, which never ends a page.
        #
        # @return [Integer] The height.
        def height
          Graphics.height
        end
      end

      # Makes the measure without a window of the game's, so no view, hook or sprite follows it.
      def initialize
        @sheet = Sheet.new(nil, 0)
        wrap = defined?(::KZIsAwesome::WordWrap) ? ::KZIsAwesome::WordWrap : nil
        @wordwrap = wrap ? wrap::DEFAULT_WORDWRAP : true
        @convert_newlines = wrap ? wrap::DEFAULT_WHITESPACE : false
        @collapse_whitespace = wrap ? wrap::DEFAULT_COLLAPSE : true
        @right_margin = wrap ? wrap::DEFAULT_RIGHT_MARGIN : 0
      end

      # Wraps a text at a width as the game would and tells how wide its widest line is, measured on
      # the message's own contents, whose font the game sets anew as the page starts.
      #
      # @param bitmap [Bitmap] The message's contents.
      # @param text [String] The text with the game's codes.
      # @param width [Integer] The width.
      # @param size [Integer] The font size.
      # @param rows [Integer] The most lines that fit.
      # @return [Array] [the widest line, the lines, nil where the text needs more than rows, the
      #   width of the page's last line, the letters the page holds where it needs more than rows,
      #   else nil].
      def fit(bitmap, text, width, size, rows)
        ready(bitmap, width, size)
        @rows = rows
        @lines = 1
        @widest = 0
        @last = nil
        @held = nil
        @drawn_widest = 0
        @drawn_row = nil
        @failed = false
        # The game ends each line of a page with a line break, which starts no row after the last.
        text = text.sub(/\n+\z/, "")
        @length = text.size
        pos = { :x => 0, :y => 0, :new_x => 0, :height => size }
        full = catch(:full) do
          process_character(text.slice!(0, 1), text, pos) until text.empty?
          false
        end
        @widest = [@widest, pos[:x]].max
        [@widest, full ? nil : @lines, @last || pos[:x], @held]
      rescue => e
        @failed = true
        Speech.log_once([:measure, e.class], "measuring a page FAILED, so it takes the widest box: #{Logging.failure(e)}")
        [width, nil, 0, nil]
      end

      # Breaks the rows of a text that are wider than a width where Japanese may break them, by its
      # rules for the marks a row must not start or end with, as the game's own wrap breaks at
      # spaces alone, and in the untranslated game nowhere, where a space breaks a row here too. The
      # breaks go into the text.
      #
      # @param bitmap [Bitmap] The message's contents.
      # @param text [String] The text with the game's codes, and the pages after it, changed in place.
      # @param width [Integer] The width.
      # @param size [Integer] The font size.
      # @return [Integer] The width of the widest row with a Japanese letter, 0 for none.
      def break_rows(bitmap, text, width, size)
        ready(bitmap, width, size)
        @row = []
        @breaks = []
        @widest_broken = 0
        left = text.dup
        pos = { :x => 0, :y => 0, :new_x => 0, :height => size }
        until left.empty?
          @place = text.size - left.size
          process_character(left.slice!(0, 1), left, pos)
        end
        break_row(pos)
        @breaks.reverse_each { |place| text.insert(place, "\n") }
        @widest_broken
      rescue => e
        Speech.log_once([:break, e.class], "breaking the rows of a page FAILED, so they stay as the game writes them: #{Logging.failure(e)}")
        0
      ensure
        @row = nil
      end

      # Moves on past a letter, and breaks the row before it grows too wide.
      #
      # @param c [String] The letter.
      # @param pos [Hash] Where it stands.
      def process_normal_character(c, pos)
        x = pos[:x]
        super
        note_letter(c, x, pos) if @row && !c.empty?
      end

      # Moves on past an icon, and breaks the row before it grows too wide.
      #
      # @param icon_index [Integer] The icon.
      # @param pos [Hash] Where it stands.
      def process_draw_icon(icon_index, pos)
        x = pos[:x]
        super
        note_letter(nil, x, pos) if @row
      end

      # Tells the wrap of the translations how wide the next word is: nothing for one with a
      # Japanese letter while the rows are broken as Japanese, so the row runs on into it.
      #
      # @param c [String] The space before the word.
      # @param text [String] The text after it.
      # @return [Integer] The width.
      def get_next_word_size(c, text)
        @row && text[/\A\S*/] =~ JAPANESE ? 0 : super
      end

      # Tells where the line being fitted ends as the canvas draws it: right of its last icon, or of
      # its last run of text (run_end), as GameDrawing.written_end tells it.
      #
      # @return [Integer] The pixels from the line's start, 0 for a line that draws nothing.
      def line_end
        last = @drawn.last
        return 0 unless last
        return last[1] if last[0] == :icon

        run_end(last).ceil
      end

      # Tells the contents the wrap reads.
      #
      # @return [Sheet] The contents.
      def contents
        @sheet
      end

      # Notes a text the line draws, which draws nothing: joined into runs as the game's drawings
      # are (GameDrawing.join), see drawn_ends.
      #
      # @param args [Array] The game's arguments: x, y, width, height, the text and how it lines
      #   up, or a rect for the first four.
      def draw_text(*args)
        shown, align = args[0].is_a?(Rect) ? [args[1], args[2]] : [args[4], args[5]]
        shown = shown.to_s
        UI::Engine::GameDrawing.join(@drawn, @sheet.bitmap, UI::Engine::GameDrawing.box(args), shown, align.to_i) unless shown.empty?
      end

      # Notes an icon the line draws, which draws nothing, see drawn_ends.
      #
      # @param _index [Integer] The icon.
      # @param x [Integer] Its left.
      # @param _args [Array] The game's other arguments.
      def draw_icon(_index, x, *_args)
        @drawn << [:icon, x + UI::Game::ICON_SIDE]
      end

      # Tells where the lines of the text fitted last end as the canvas draws them at the scale (see
      # line_end): the widest line's end, and the page's last line's, the last row's where the text
      # pages on; nil where the fit failed.
      #
      # @return [Array<Integer>, nil] The widest line's end and the last line's.
      def drawn_ends
        return nil if @failed

        last = @drawn_row || line_end
        [[@drawn_widest, last].max, last]
      end

      # Tells a color without the window's skin.
      #
      # @param _number [Integer] The game's color.
      # @return [Color] White.
      def text_color(_number)
        Color.new(255, 255, 255)
      end

      # Counts a line, and stops past the rows, the line that ends there the page's last, noting
      # the letters the page holds; while the rows are broken (break_rows) it only ends the row.
      #
      # @param text [String] The text left.
      # @param pos [Hash] Where the text stands.
      def process_new_line(text, pos)
        if @row
          break_row(pos)
          return super
        end

        @widest = [@widest, pos[:x]].max
        @last = pos[:x] if @lines == @rows
        ended = line_end
        @drawn_widest = [@drawn_widest, ended].max
        @drawn_row = ended if @lines == @rows
        @drawn.clear
        super
        @lines += 1
        return unless @lines > @rows

        @held = @length - text.size
        throw :full, true
      end

      # Ends the page at a page break, so the page is the text before it, in its own lines; while the
      # rows are broken (break_rows) the next page's rows follow.
      #
      # @param text [String] The text left.
      # @param pos [Hash] Where the text stands.
      def process_new_page(text, pos)
        @row ? process_new_line(text, pos) : throw(:full, false)
      end

      private

      # Tells where a run of text of the line being fitted ends: its drawn width in the canvas's font
      # at the UI's scale (Speech.text_picture) from where it starts (GameDrawing.text_start).
      #
      # @param op [Array] The run, see GameDrawing.join.
      # @return [Numeric] The pixels from the line's start, unrounded.
      def run_end(op)
        start = UI::Engine::GameDrawing.text_start(op) { |run| run_end(run) }
        start + UI::Engine::LabelCache.exact_width(Speech.text_picture(op[8]), op[5], op[8])
      end

      # Sets the contents the wrap reads for a text from its start.
      #
      # @param bitmap [Bitmap] The message's contents.
      # @param width [Integer] The width.
      # @param size [Integer] The font size.
      def ready(bitmap, width, size)
        @sheet.bitmap = bitmap
        @sheet.width = width
        @sheet.bitmap.font.size = size
        @lastc = "\n"
        @drawn = []
      end

      # Notes a letter of the row being broken, and breaks the row once it is too wide.
      #
      # @param letter [String, nil] The letter, nil for an icon.
      # @param x [Integer] Its left.
      # @param pos [Hash] Where the text after it stands.
      def note_letter(letter, x, pos)
        @row << [letter, @place, x]
        while pos[:x] > @sheet.width && (at = last_break)
          left = @row[at][2]
          @breaks << @row[at][1]
          widen(left)
          @row = @row.drop(at).map { |each, place, from| [each, place, from - left] }
          pos[:x] -= left
        end
      end

      # Ends the row being broken.
      #
      # @param pos [Hash] Where the text after it stands.
      def break_row(pos)
        widen(pos[:x])
        @row = []
      end

      # Notes how wide a row with a Japanese letter is, no wider than a row may be.
      #
      # @param width [Integer] Its width.
      def widen(width)
        @widest_broken = [@widest_broken, [width, @sheet.width].min].max if japanese_row?
      end

      # Tells whether the row being broken holds a Japanese letter.
      #
      # @return [Boolean] Whether it does.
      def japanese_row?
        @row.any? { |letter, _place, _x| letter =~ JAPANESE }
      end

      # Finds the last letter of the row a row may start with; where the row has none, as in a long
      # run of dots, its last letter, unless its words are the game's wrap's.
      #
      # @return [Integer, nil] The letter's place in the row, nil for none.
      def last_break
        last = @row.size - 1
        last.downto(1) { |at| return at if break_between?(@row[at - 1][0], @row[at][0]) }
        last > 0 && (japanese_row? || !words_wrapped?) ? last : nil
      end

      # Tells whether a row may end after a letter and the next start with the one behind it: beside a
      # Japanese letter, and after a space where the game wraps no words; an icon stays with the text
      # after it, which it belongs to.
      #
      # @param before [String, nil] The letter, nil for an icon.
      # @param after [String, nil] The one behind it.
      # @return [Boolean] Whether it may.
      def break_between?(before, after)
        return false if before.nil? || NO_END.include?(before) || (after && NO_START.include?(after))

        before =~ JAPANESE || after =~ JAPANESE || (before == " " && !words_wrapped?) ? true : false
      end

      # Tells whether the game wraps a text's words, as the word wrap of the translations does.
      #
      # @return [Boolean] Whether it does.
      def words_wrapped?
        ::Window_Base.method_defined?(:get_next_word_size)
      end
    end

    # The game's message in the theme's look where the speaker is, see Speech; the game's message
    # as the framework draws it (WindowView) while no speech page shows.
    class SpeechView < UI::Engine::WindowView
      # The ids of the bubble, the box and the box over the Bar.
      BUBBLE_ID = :mf_speech_bubble
      BOX_ID = :mf_speech_box
      FULL_ID = :mf_speech_full

      # The id of the empty hud while a page is still to be picked.
      PENDING_ID = :mf_speech_pending

      # The frames a page's root takes to come, the look's, and to go, one, so the next page's never
      # lies over it.
      MOTION = [nil, 1]

      # The look of a box the message keeps inside the speech box: no frame, and no room around it.
      BARE = PLAIN.merge(:padding => 0)

      # The name of a bubble in a screen half while the player moves it.
      BUBBLE_NAME = "Message bubble"

      # The text of the button that opens the Message log.
      LOG_BUTTON = "Log"

      # Describes the message: the speech page's root, nothing while the page is still to be
      # picked, else the game's message as the framework draws it.
      def render
        window = game_window.window
        page = window ? Speech.page_of(window) : nil
        passed(page)
        return hud(:at => :game_window, :id => PENDING_ID) {} if !page && window && Speech.pending?(window)
        return super unless page

        case page.kind
        when :bubble, :half then bubble_page(window, page)
        when :full then full_page(window, page)
        else usual_box(window, page)
        end
      end

      private

      # Hands Speech the side or the half the page shown before took once the next page of its
      # message shows, read from the bubble it lies in while that one still holds it.
      #
      # @param page [Page, nil] The page that shows now.
      def passed(page)
        shown = @shown_page
        return if shown.equal?(page)

        @shown_page = page
        Speech.passed(shown, shown.kind == :bubble ? own_side : shown.side) if shown && page && page.message == shown.message
      end

      # Describes the bubble of a page hanging from the pin with the speaker's face: beside the
      # speaker whose figure shows or above or below them, at the place with room, the place the
      # message's first page took while it lies clear, following them as they walk, off the other
      # bubbles, the pin's point aimed at them and staying where it was once their figure stops
      # showing; else without a point in the middle of the screen's half that covers fewer
      # characters, the pin's head on its top corner toward the screen's middle, moved with Alt
      # until the next line.
      #
      # @param window [Window_Message] The window.
      # @param page [Page] The page.
      def bubble_page(window, page)
        look = { color: :theme, straddle: !page.name.to_s.empty?, mouse: :parts, id: BUBBLE_ID, key: page.serial, width: outer_width(page), pin: Speech.head_of(page),
                 line_room: Speech.line_room, motion_frames: MOTION, hide_while: hidden }
        if page.kind == :bubble
          bubble(look.merge(follow: page.character, sides: page.sides, preferred_side: Speech.kept_side(page), on_screen: true, stacking: true, stay: true)) { body(window, page) }
        else
          size = own_size
          @half_size = size if size && size[0] > 0
          half = Speech.half_side(page, @half_size || estimated_size(page))
          bubble(look.merge(at: lambda { half_spot(page, @half_size) }, side: half, place_name: BUBBLE_NAME, save_place: false)) { body(window, page) }
        end
      end

      # Tells where a bubble in a screen half stands: in the middle of its half.
      #
      # @param page [Page] The page.
      # @param size [Array<Integer>, nil] The size it was laid out at, nil before.
      # @return [Array<Integer>] [x, y].
      def half_spot(page, size)
        kept_spot(:half, page, size) do
          size ||= estimated_size(page)
          box = Speech.half_box(Speech.half_side(page, size), size)
          [box[0], box[1]]
        end
      end

      # Tells the size a page's bubble takes before it was laid out: its widest and its rows.
      #
      # @param page [Page] The page.
      # @return [Array<Integer>] [width, height].
      def estimated_size(page)
        [outer_width(page), page.rows * page.line]
      end

      # Hands out the spot the block works out, kept while the page and the size it was worked out
      # for stay the same, so a place read every frame makes no objects.
      #
      # @param name [Symbol] The spot's name.
      # @param page [Page, nil] The page.
      # @param size [Array<Integer>, nil] The size the root was laid out at, nil before.
      # @yieldreturn [Array<Integer>] The spot.
      # @return [Array<Integer>] [x, y].
      def kept_spot(name, page, size)
        kept = (@spots ||= {})[name]
        return kept[2] if kept && kept[0].equal?(page) && kept[1].equal?(size)

        (@spots[name] = [page, size, yield])[2]
      end

      # Describes the box of a line without a name where the game places its message, as its own view
      # lays it (at: :game_window): in the room the docks leave, at the line's position or where the
      # player moved the message.
      #
      # @param window [Window_Message] The window.
      # @param page [Page] The page.
      def usual_box(window, page)
        hud at: :game_window, id: BOX_ID, key: page.serial, mouse: :parts, motion_frames: MOTION, hide_while: hidden do
          paper(PAPER) { body(window, page) }
        end
      end

      # Describes the box over the Bar in a scene with a full-body picture, the lines before it above
      # it and the button that opens the Message log.
      #
      # @param window [Window_Message] The window.
      # @param page [Page] The page.
      def full_page(window, page)
        size = own_size
        @full_size = size if size && size[0] > 0
        lines = Speech.peek(page)
        rows = lines.each_with_index.map do |row, place|
          { :parts => [{ :text => "#{row[1]}  ", :color => :primary }, row[5].to_s], :opacity => Speech::PEEK_OPACITIES[place + Speech::PEEK_LINES - lines.size] }
        end
        hud id: FULL_ID, at: lambda { full_spot }, movable: false, layer: :over, frame: false, mouse: :parts, motion_frames: MOTION, hide_while: hidden do
          stack spacing: 0 do
            unless rows.empty?
              stack background: Speech::PEEK_BAND, padding: [0, Speech::PADDING] do
                log rows, rows_shown: PEEK_LINES, scrollbar: false
              end
            end
            paper(PAPER) do
              stack row: true, justify: page.name.to_s.empty? ? :end : :space_between do
                name_chip(page)
                button LOG_BUTTON, variant: :filled, color: :primary, size: :small, on_click: -> { MessageLogView.open_log }
              end
              text_row(window, page)
            end
          end
        end
      end

      # Tells where the box over the Bar stands: at the bottom middle of the screen, over the Bar.
      #
      # @return [Array<Integer>] [x, y].
      def full_spot
        kept_spot(:full, nil, @full_size) do
          screen = Screen::Layer.screen(true)
          size = @full_size || [screen[0], 0]
          [(screen[0] - size[0]) / 2, screen[1] - Speech::MARGIN - size[1]]
        end
      end

      # Describes what a bubble and a box hold: the name in the corner, and the text with the pin's
      # head of a box beside it and the boxes the message keeps, such as its choices.
      #
      # @param window [Window_Message] The window.
      # @param page [Page] The page.
      def body(window, page)
        stack spacing: Speech.label_gap(page), min_size: [Speech.content_width(page), 0] do
          name_chip(page)
          text_row(window, page)
        end
      end

      # Describes the speaker's name on a chip in the theme's background, as the box it names.
      #
      # @param page [Page] The page.
      def name_chip(page)
        return if page.name.to_s.empty?

        chip_set { chip page.name, color: :back }
      end

      # Describes the pin's head beside the column of the text the game draws, where a box shows it
      # there (Speech.head_beside), and the boxes the message keeps under it.
      #
      # @param window [Window_Message] The window.
      # @param page [Page] The page.
      def text_row(window, page)
        beside, inner = kept_of(window)
        head = Speech.head_beside(page)
        stack row: true, gap: Speech::FACE_GAP do
          avatar head.merge(point: :none) if head
          stack spacing: 0 do
            contents column_params(window, page, inner)
            kept(window, beside)
          end
        end
      end

      # Tells the params of the part that draws the game's text: the window's (contents_params), its
      # pause sign after the last letter, as high as the text where the window is as high as the whole
      # box (Speech.height_of), and in a bubble with a pin as wide as the text draws (Page#column), so
      # its sides keep the same room, while the window keeps the width it wraps at.
      #
      # @param window [Window_Message] The window.
      # @param page [Page] The page.
      # @param inner [Boolean] Whether the windows it keeps inside it draw too.
      # @return [Hash] The params.
      def column_params(window, page, inner)
        params = UI::Engine::WindowView.contents_params(window, inner).merge(:pause_at => :text_end)
        params[:shown_height] = Speech.text_height(page) if page.kind == :box
        params[:shown_width] = page.column if params[:width] && page.column && Speech.pin_of(page)
        params
      end

      # Describes the boxes the message keeps beside it, such as its choices, inside the speech box
      # without a frame or room of their own, so their rows line up with the text; its name box left
      # out.
      #
      # @param window [Window_Message] The window.
      # @param beside [Array] The boxes it keeps, [variable, window] each.
      def kept(window, beside)
        beside.each do |name, kept|
          next if name == :@name_window

          box_of kept, kept_id(UI::Engine::GameWindows.sets(window)[:id].to_sym, name, kept), shows?(kept), false, BARE
        end
      end

      # Tells the widest a bubble grows: its text and the room around it, see Speech.bubble_width.
      #
      # @param page [Page] The page.
      # @return [Integer] The width.
      def outer_width(page)
        Speech.bubble_width(page)
      end

      # Tells when a speech root fades out: while the game hides its message, such as by F8.
      #
      # @return [Proc] The hiding.
      def hidden
        @hidden ||= lambda { !game_window.shown? }
      end
    end

    Run.on_start("speech", :dll => true) { Mod_Framework::Speech.install }
  end

  module UI
    # Binds story lines of an event's page to the figure that speaks them, in the speaker list, which
    # wins over every guess of where a speaker stands. A line is known by its map, its event, the
    # event's page as the editor numbers it and which Show Text of the page it is, from 1, never by
    # the speaker's name, which a translation changes.
    #
    #   UI.speaker(12, 37, 1, 40, [4])
    #
    # @param map_id [Integer] The map's id.
    # @param event_id [Integer] The event's id.
    # @param page [Integer] The event's page, from 1.
    # @param figure [Integer, Symbol] The id of the event that shows the speaker, :player,
    #   :this_event for the event that runs the page, or :box for no figure.
    # @param texts [Array<Integer>, nil] Which Show Texts of the page, from 1; nil for every named
    #   line of the page no party member speaks.
    # @param figure_map [Integer, nil] The map the figure's event is on, for lines the page shows
    #   after it moved the party there; nil for the event's own map.
    # @return [Boolean] Whether the lines were bound; the log says why not.
    def self.speaker(map_id, event_id, page, figure, texts = nil, figure_map = nil)
      bind_lines("event #{event_id}, page #{page} on map #{map_id}", { "map" => map_id.to_i, "event" => event_id.to_i, "page" => page.to_i, "figure_map" => figure_map.to_i }, figure, texts)
    end

    # Binds story lines of a common event to the figure that speaks them, in the speaker list, on
    # one map or on every map that calls it.
    #
    #   UI.common_speaker(360, :player, [1])
    #
    # @param common_event_id [Integer] The common event's id.
    # @param figure [Integer, Symbol] The id of the event that shows the speaker, which needs a map,
    #   :player, :this_event for the event that runs the common event, or :box for no figure.
    # @param texts [Array<Integer>, nil] Which Show Texts of the common event, from 1; nil for every
    #   named line of it no party member speaks.
    # @param map_id [Integer, nil] The map the lines are bound on, nil for every map.
    # @return [Boolean] Whether the lines were bound; the log says why not.
    def self.common_speaker(common_event_id, figure, texts = nil, map_id = nil)
      bind_lines("common event #{common_event_id}#{map_id ? " on map #{map_id}" : ''}", { "common" => common_event_id.to_i, "map" => map_id.to_i }, figure, texts)
    end

    # Adds lines to the speaker list and logs what became of them.
    #
    # @param where [String] Where the lines are written, for the log.
    # @param source [Hash] Where they are written, as C#'s speaker list takes it.
    # @param figure [Integer, Symbol] The figure.
    # @param texts [Array<Integer>, nil] Their Show Texts, nil for all.
    # @return [Boolean] Whether they were bound.
    def self.bind_lines(where, source, figure, texts)
      where += ", Show Texts #{Array(texts).join(', ')}" if texts
      answer = Mod_Framework.bridge.call(Speech::BIND_TOPIC, source.merge("texts" => texts ? Array(texts).map { |each| each.to_i } : nil,
                                                                         "figure" => figure.is_a?(Symbol) ? figure.to_s : figure))
      bound = answer == true
      Speech.log(bound ? "the speaker list bound the lines of #{where} to #{figure}" : "the speaker list left out the lines of #{where}: #{answer || 'the framework did not answer'}")
      bound
    end
    private_class_method :bind_lines
  end
end
