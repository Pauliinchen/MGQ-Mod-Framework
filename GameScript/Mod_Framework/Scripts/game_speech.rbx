#----------------------------------------------------------------
#  game_speech.rbx
#
#  Changelog:
#      Paulinchen  2026-12-23: Sized a page by its own rows where a page break or more rows than fit follow it
#                            - Kept the side or the half the first page of a message took for its next pages, while it lies clear
#                            - Showed the pause sign right after the last letter, the page one sign wider where its last line leaves no room
#                            - Typed a page's letters at 35 a second, each fading in, as visual novels do
#      Paulinchen  2026-12-22: Kept a line without a name at the message's own place
#                            - Placed the box of a speaker without a figure in the middle of a screen half, as the plate
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  # Speech Bubbles, an experimental row of Settings > Display: the game's own message, its text,
  # name, pause sign, choices and the other boxes it keeps, drawn in the theme's look where the
  # speaker is: in a bubble beside a speaker on the map, on a plate in the middle of a screen half
  # for a party member not on the map, over the Bar in a scene with a full-body picture, and in a
  # box placed as the plate for a speaker the map does not show, at the message's own place for a
  # line without a name. The game's window still runs every rule, key and timing; this script only
  # sizes it to the text, types its letters at a visual novel's pace, each fading in, and tells its
  # view where it draws. Off, or for a message with a dim or see-through background, the message
  # draws and types as before.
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

    # The Settings > Display row's key, name, help and values.
    OPTION = :mf_ui_speech_bubbles
    OPTION_NAME = "Speech Bubbles"
    OPTION_HELP = "Experimental. On: the story's lines show beside the character who speaks, a companion's beside the leader, " \
                  "and over the Bar in scenes with a full-body picture.\nOff: the game's message box."
    ON = "On"
    OFF = "Off"

    # The topics of C#'s MessageTopics.
    SPEAKER_TOPIC = "ui.messages.speaker"
    ACTORS_TOPIC = "ui.messages.actors"
    PICTURE_TOPIC = "ui.messages.picture"
    PLATE_SIDE_TOPIC = "ui.messages.plate_side"
    LINE_TOPIC = "ui.message_log.line"
    PLACE_TOPIC = "ui.message_log.place"
    LAST_TOPIC = "ui.message_log.last"
    CLEAR_TOPIC = "ui.message_log.clear"

    # The font size and line height the game's message takes in a bubble, a plate and a box (20
    # pixels high at 1280x960, as in the decided pictures), and in the box over the Bar (31 pixels).
    FONT = 17
    LINE = 18
    FULL_FONT = 26
    FULL_LINE = 25

    # The side of a face, 48 pixels of a 1280x960 screen.
    FACE = 27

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

    # A message's background that the game draws as its window, the others dim or clear.
    NORMAL_BACKGROUND = 0

    # The event command of a line of a Show Text.
    SHOW_TEXT_LINE = 401

    # A name box's text, as the game's events write it: \n<Name>, \nc<Name> and the other places.
    NAMED = /\\n[1-5cr]?<(.+?)>/i

    # What a page draws: its kind (:bubble, :plate, :box or :full), the speaker's plain name, the
    # face [file, index, hue] or nil, the character a bubble follows, the width of its text and its
    # rows, its font and line height, its serial, the half a plate or a box stands in once picked,
    # the sides a bubble may take in the order a tie prefers them, whether it was logged, and the
    # log's picture of the speaker [kind, file, index].
    Page = Struct.new(:kind, :name, :face, :character, :width, :rows, :font, :line, :serial, :side, :sides, :logged, :picture)

    # The sides of its speaker a bubble may take, in the order a tie prefers them: away from the
    # leader at the left or at the right first, then above and below.
    BUBBLE_SIDES_LEFT = [:left, :right, :top, :bottom].freeze
    BUBBLE_SIDES_RIGHT = [:right, :left, :top, :bottom].freeze

    # The first characters of a character sheet's name that make it an object sheet, such as
    # !Flame or !$Door, as the game reads them.
    OBJECT_SHEET = /\A[!$]?!/

    @serial = 0

    # The own names of the shown map's events by their ids, each [page, name], and the map's id.
    @names = {}
    @names_map = nil

    # Whether C# has the database's actors, whose sheets find a speaker's figure.
    @actors_sent = false

    # Hooks the game's message and offers the Speech Bubbles row.
    def self.install
      return unless defined?(::Window_Message) && defined?(::Game_Interpreter)

      UI.replace_window(::Window_Message, SpeechView, :if => lambda { Mod_Framework::Speech.drawn_here? },
                                                       :params => lambda { |_window| { :box => (UI::Engine::ReplacedWindows.scene_box || [nil])[0] } })
      hook_window
      hook_log
      Options.keep(OPTION, Options::GROUP + OPTION_NAME, OPTION_HELP, lambda { [ON, OFF] }, lambda { on? ? ON : OFF },
                   lambda { |value| pick(value == ON) }, :tab => Options::DISPLAY_TAB)
    end

    # Tells whether the Speech Bubbles row says On.
    #
    # @return [Boolean] Whether it does; false until the player picks On.
    def self.on?
      @on = Settings.setting(SETTING).to_s == "1" if @on.nil?
      @on
    end

    # Keeps the Speech Bubbles row's value.
    #
    # @param on [Boolean] Whether On is picked.
    def self.pick(on)
      @on = on
      kept = Settings.store(SETTING, on ? 1 : 0)
      log("Speech Bubbles is #{on ? ON : OFF} from the next line#{kept ? '' : ', not kept'}")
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
      Hooks.around(::Window_Message, :window_height, TAG, nil, :guard => paging) { |window, _args, _original| window.fitting_height(Mod_Framework::Speech.page_of(window).rows) }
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

    # Hooks the message's choice list: while its message draws as speech, its choices take the
    # page's font and line height, as the page's text does.
    def self.hook_choices
      choosing = lambda { |list| !page_of(list.instance_variable_get(:@message_window)).nil? }
      Hooks.around(::Window_ChoiceList, :line_height, TAG, nil, :guard => choosing) { |list, _args, _original| Mod_Framework::Speech.page_of(list.instance_variable_get(:@message_window)).line }
      Hooks.after(::Window_ChoiceList, :reset_font_settings, TAG) { |*_args| Mod_Framework::Speech.sized(self, Mod_Framework::Speech.page_of(@message_window)) }
    end
    private_class_method :hook_choices

    # Hooks what feeds the Message log: the story's Show Text lines as the game adds them, the map and the battle as places,
    # and a new game or a loaded save, which starts it empty; and counts the game's messages as it
    # clears each, so a page tells the message it belongs to.
    def self.hook_log
      Hooks.after(::Game_Message, :add, TAG) { |_text| @mf_story = true if Mod_Framework::Speech.story_line? }
      Hooks.after(::Game_Message, :clear, TAG) { @mf_story = nil; Mod_Framework::Speech.message_ended }
      Hooks.after(::Game_Map, :setup, TAG) { |*_args| Mod_Framework::Speech.place(display_name) }
      Hooks.after(::Scene_Map, :start, TAG) { Mod_Framework::Speech.place($game_map.display_name) } if defined?(::Scene_Map)
      Hooks.after(::Scene_Battle, :start, TAG) { Mod_Framework::Speech.place($game_map.display_name) } if defined?(::Scene_Battle)
      [:setup_new_game, :load_game].each do |name|
        Hooks.after(::DataManager.singleton_class, name, TAG) { |*_args| Mod_Framework::Speech.cleared(name) } if defined?(::DataManager)
      end
    end
    private_class_method :hook_log

    # Picks where a page of the game's message draws, sizes the window to its text and logs the
    # story's line as its first page starts.
    #
    # @param window [Window_Message] The window.
    # @param text [String] The page's text with the game's codes, and the pages after it.
    def self.paged(window, text)
      fresh = window.instance_variable_get(:@mf_fresh)
      window.instance_variable_set(:@mf_fresh, nil)
      sized_for = window.instance_variable_get(:@mf_speech)
      page = decide(window, text)
      window.instance_variable_set(:@mf_speech, page)
      resize(window, page) if page || sized_for
      window.instance_variable_set(:@mf_logged, logged_line(window, text, page)) if fresh
      page.logged = window.instance_variable_get(:@mf_logged) ? true : false if page
      UI::Engine::Serials.bump_id(:windows, window.object_id)
    rescue => e
      window.instance_variable_set(:@mf_speech, nil)
      log_once([:paged, e.class], "placing the game's message as speech FAILED, so it draws as the game's: #{Logging.failure(e)}")
    end

    # Sizes the message to its page anew, and closes the name box the game opened for it where the
    # page shows the name itself.
    #
    # @remarks The game's message plugin loads after the framework's hooks, so its new_page sizes the
    #   window for the page before, ahead of this hook.
    # @param window [Window_Message] The window.
    # @param page [Page, nil] The page, nil for the game's look.
    def self.resize(window, page)
      return unless window.respond_to?(:adjust_message_window_size, true)

      window.send(:adjust_message_window_size)
      name = window.instance_variable_get(:@name_window)
      name.force_close if page && name && name.respond_to?(:force_close)
    end
    private_class_method :resize

    # Ends a message's speech once the game closed it.
    #
    # @param window [Window_Message] The window.
    def self.closed(window)
      window.instance_variable_set(:@mf_speech, nil)
      window.instance_variable_set(:@mf_logged, nil)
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
      interpreter = $game_party.in_battle ? $game_troop.interpreter : $game_map.interpreter
      while (child = interpreter.instance_variable_get(:@child)) && child.running?
        interpreter = child
      end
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
    # @return [Page, nil] The page, nil for the game's look.
    def self.decide(window, text)
      return nil unless on? && window.instance_of?(::Window_Message) && $game_message
      return refused(:drawn, "Game Screens says Old Look or the framework does not draw this screen's windows") unless drawn_here?
      return refused(:background, "the message's background is dim or see-through") unless normal_background?

      name = window.instance_variable_get(:@name_text).to_s
      face = $game_message.face_name.to_s
      shown = Mod_Framework.bridge.call(PICTURE_TOPIC, "pictures" => shown_pictures, "face" => face) || {}
      page = Page.new
      page.face = face.empty? ? nil : [face, $game_message.face_index.to_i, $game_message.face_hue.to_i]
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
      log("page #{page.serial}: #{page.kind}#{page.name.empty? ? '' : " for #{page.name}"}#{page.character.is_a?(::Game_Event) ? " beside event #{page.character.id}" : ''}, #{page.width}x#{page.rows} rows")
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
    # Speakers.Find picks: in a bubble beside their character while it shows on the screen; on the
    # plate for a party member the map does not show; else in the box. The log's
    # picture of a speaker without a face is the sprite of that same character.
    #
    # @param page [Page] The page, whose kind, name, character and picture it sets.
    # @param name [String] The name box's text.
    def self.placed(page, name)
      send_actors
      members = $game_party.members
      shown = members.map { |actor| member_character(actor) }
      events = map_events
      running = running_event_id
      answer = Mod_Framework.bridge.call(SPEAKER_TOPIC, "name" => name, "face" => $game_message.face_name.to_s, "face_index" => $game_message.face_index.to_i,
                                                        "members" => members.each_with_index.map { |actor, place| [actor.name.to_s, shown[place] ? true : false] },
                                                        "running" => events.index { |each| each[0].id == running } || -1,
                                                        "events" => events.map { |each| each.drop(1) }) || {}
      page.name = answer["name"].to_s
      member = answer["member"].to_i
      found = answer["event"].to_i
      character = if member >= 0 then shown[member]
                  elsif found >= 0 then events[found][0]
                  end
      page.picture = sprite_of(character) unless page.face
      page.kind = if character && on_screen?(character) then :bubble
                  elsif member >= 0 then :plate
                  else :box
                  end
      page.character = page.kind == :bubble ? character : nil
    end
    private_class_method :placed

    # Hands C# the database's actors once, each [name, face file, face index, character sheet,
    # character index], whose sheets find a speaker's figure.
    def self.send_actors
      return if @actors_sent

      actors = Array($data_actors).compact.map do |actor|
        [actor.name.to_s, actor.face_name.to_s, actor.face_index.to_i, actor.character_name.to_s, actor.character_index.to_i]
      end
      Mod_Framework.bridge.call(ACTORS_TOPIC, actors)
      @actors_sent = true
      log("handed C# the sheets of #{actors.size} actors")
    end
    private_class_method :send_actors

    # Tells the id of the map's event that runs the current line: that of the innermost running
    # interpreter of the map, as a common event it calls runs for it; a parallel event's own
    # interpreter is not read, so its lines skip that source.
    #
    # @return [Integer] The id, 0 for none.
    def self.running_event_id
      return 0 if $game_party.in_battle

      interpreter = $game_map.interpreter
      while (child = interpreter.instance_variable_get(:@child)) && child.running?
        interpreter = child
      end
      interpreter.event_id.to_i
    end
    private_class_method :running_event_id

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

    # Lists the map's events nearest the player first, each with its own name (that of the first
    # named line of its page, as the story names an event's figure), the sheet it shows now and
    # whether it shows a character: a sheet that is no object sheet, no tile, not see-through.
    #
    # @return [Array] Each [event, own name or "", sheet, index, shows a character].
    def self.map_events
      found = $game_map.events.values.map do |event|
        sheet = event.character_name.to_s
        figure = !sheet.empty? && sheet !~ OBJECT_SHEET && event.tile_id.to_i == 0 && !event.transparent
        [event, own_name(event).to_s, sheet, event.character_index.to_i, figure]
      end
      found.sort_by { |each| (each[0].x - $game_player.x).abs + (each[0].y - $game_player.y).abs }
    end
    private_class_method :map_events

    # Tells an event's own name: that of the first named line of its page, kept per page for the
    # map shown, so the pages of maps left behind are let go.
    #
    # @param event [Game_Event] The event.
    # @return [String, nil] The name, nil for none.
    def self.own_name(event)
      page = event.instance_variable_get(:@page)
      return nil unless page

      @names.clear unless @names_map == $game_map.map_id
      @names_map = $game_map.map_id
      key = event.id
      known = @names[key]
      return known[1] if known && known[0].equal?(page)

      line = Array(page.list).find { |command| command.code == SHOW_TEXT_LINE && command.parameters[0].to_s =~ NAMED }
      name = line ? line.parameters[0].to_s[NAMED, 1] : nil
      @names[key] = [page, name]
      name
    end
    private_class_method :own_name

    # Tells whether a character shows on the game's screen, its feet at most a tile below it.
    #
    # @param character [Game_Character] The character.
    # @return [Boolean] Whether it does.
    def self.on_screen?(character)
      return false unless UI::Game.anchor_of(character)

      character.screen_x.between?(0, Graphics.width) && character.screen_y.between?(0, Graphics.height + Screen::Tilemap::TILE)
    end
    private_class_method :on_screen?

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
    # holds the page in the game's rows, no wider than WIDEST, with room for the pause sign after
    # its last line (signed), and as high as its lines.
    #
    # @param window [Window_Message] The window.
    # @param page [Page] The page, whose width, rows, font and line it sets.
    # @param text [String] The page's text.
    def self.size(window, page, text)
      full = page.kind == :full
      page.font = full ? FULL_FONT : FONT
      page.line = full ? FULL_LINE : LINE
      widest = full ? full_text_width(page) : WIDEST
      width = full ? widest : NARROWEST
      loop do
        width = [width, widest].min
        fitted = measure.fit(window.contents, text, width, page.font, ROWS)
        lines = fitted[1]
        if lines || width >= widest
          width, lines = signed(window, page, text, snug(window, page, text, fitted, width), lines) unless full
          page.width = width
          page.rows = [lines || ROWS, full ? FULL_ROWS : 1].max
          return
        end
        width += WIDTH_STEP
      end
    end
    private_class_method :size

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
      screen[0] - 2 * MARGIN - 2 * UI::Engine::Builtins.spacing(PADDING) - (page.face ? FACE + FACE_GAP : 0)
    end
    private_class_method :full_text_width

    # Tells how wide a page's box is: its text, the face and the room around them.
    #
    # @param page [Page] The page.
    # @return [Integer] The width.
    def self.box_width(page)
      page.width + (page.face ? FACE + FACE_GAP : 0) + 2 * UI::Engine::Builtins.spacing(PADDING)
    end

    # Tells how wide a page's bubble is: its box and the room its tail takes at each side.
    #
    # @param page [Page] The page.
    # @return [Integer] The width.
    def self.bubble_width(page)
      box_width(page) + 2 * UI::Engine::Bubble::THEME_TAIL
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
    # @return [Boolean] Whether the line was logged.
    def self.logged_line(window, text, page)
      return false if defined?(::Window_NovelMessage) && window.is_a?(::Window_NovelMessage)
      return false unless $game_message && $game_message.instance_variable_get(:@mf_story)

      name = page ? page.name : plain_name(window.instance_variable_get(:@name_text).to_s)
      picture = if !$game_message.face_name.to_s.empty? then [:face, $game_message.face_name.to_s, $game_message.face_index.to_i]
                elsif page && page.picture then page.picture
                end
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

    # Starts the Message log empty for a new game or a loaded save.
    #
    # @param why [Symbol] :setup_new_game or :load_game.
    def self.cleared(why)
      Mod_Framework.bridge.call(CLEAR_TOPIC)
      MessageLogView.logged
      log("the Message log starts empty (#{why})")
    rescue => e
      log_once([:cleared, e.class], "emptying the Message log FAILED: #{Logging.failure(e)}")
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

    # Picks the half of the screen a plate or a box stands in: the one the message's first page
    # took (kept_side), else, see C#'s Speakers.PlateSide, the one whose middle covers fewer of the
    # characters that show, by number and then by area.
    #
    # @param page [Page] The page, whose side it keeps.
    # @param size [Array<Integer>] The plate's or the box's [width, height].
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
    #   the half of a plate or a box; nil for none.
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
      toward_left ? BUBBLE_SIDES_LEFT : BUBBLE_SIDES_RIGHT
    end
    private_class_method :bubble_sides

    # Asks C#'s Speakers.PlateSide which of two boxes covers fewer of the characters that show.
    #
    # @param left [Array<Integer>] The box at the left, [x, y, width, height].
    # @param right [Array<Integer>] The box at the right.
    # @param except [Game_Character, nil] A character left out, such as the speaker.
    # @param leader_x [Integer] The leader's middle, which a tie keeps away from.
    # @param middle [Integer] Where the tie's sides part.
    # @return [Symbol] :left or :right.
    def self.side_of(left, right, except, leader_x, middle)
      Mod_Framework.bridge.call(PLATE_SIDE_TOPIC, [left, right, UI::Game.character_boxes(except), leader_x, middle]).to_s == "left" ? :left : :right
    end
    private_class_method :side_of

    # Tells the place of a plate or a box in the middle of a half of the room the docked boxes
    # leave.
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
        @sheet.bitmap = bitmap
        @sheet.width = width
        @sheet.bitmap.font.size = size
        @rows = rows
        @lines = 1
        @widest = 0
        @last = nil
        @lastc = "\n"
        @held = nil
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
        Speech.log_once([:measure, e.class], "measuring a page FAILED, so it takes the widest box: #{Logging.failure(e)}")
        [width, nil, 0, nil]
      end

      # Tells the contents the wrap reads.
      #
      # @return [Sheet] The contents.
      def contents
        @sheet
      end

      # Draws nothing.
      #
      # @param _args [Array] The game's arguments.
      def draw_text(*_args); end

      # Draws nothing.
      #
      # @param _args [Array] The game's arguments.
      def draw_icon(*_args); end

      # Tells a color without the window's skin.
      #
      # @param _number [Integer] The game's color.
      # @return [Color] White.
      def text_color(_number)
        Color.new(255, 255, 255)
      end

      # Counts a line, and stops past the rows, the line that ends there the page's last, noting
      # the letters the page holds.
      #
      # @param text [String] The text left.
      # @param pos [Hash] Where the text stands.
      def process_new_line(text, pos)
        @widest = [@widest, pos[:x]].max
        @last = pos[:x] if @lines == @rows
        super
        @lines += 1
        return unless @lines > @rows

        @held = @length - text.size
        throw :full, true
      end

      # Ends the page at a page break, so the page is the text before it, in its own lines.
      #
      # @param _text [String] The text left.
      # @param _pos [Hash] Where the text stands.
      def process_new_page(_text, _pos)
        throw :full, false
      end
    end

    # The game's message in the theme's look where the speaker is, see Speech; the game's message
    # as the framework draws it (WindowView) while no speech page shows.
    class SpeechView < UI::Engine::WindowView
      # The ids of the bubble, the plate, the box and the box over the Bar.
      BUBBLE_ID = :mf_speech_bubble
      PLATE_ID = :mf_speech_plate
      BOX_ID = :mf_speech_box
      FULL_ID = :mf_speech_full

      # The id of the empty hud while a page is still to be picked.
      PENDING_ID = :mf_speech_pending

      # The frames a page's root takes to come, the look's, and to go, one, so the next page's never
      # lies over it.
      MOTION = [nil, 1]

      # The look of a box the message keeps inside the speech box: no frame, and no room around it.
      BARE = PLAIN.merge(:padding => 0)

      # The names of the plate and the box while the player moves them.
      PLATE_NAME = "Message plate"
      BOX_NAME = "Message box"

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
        when :bubble then bubble_page(window, page)
        when :plate then plate_page(window, page)
        when :full then full_page(window, page)
        else box_page(window, page)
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

      # Describes a bubble beside the speaker, on the side with room, the side the message's first
      # page took while it lies clear, following them as they walk, off the other bubbles.
      #
      # @param window [Window_Message] The window.
      # @param page [Page] The page.
      def bubble_page(window, page)
        bubble follow: page.character, sides: page.sides, preferred_side: Speech.kept_side(page), on_screen: true, stacking: true, color: :theme, straddle: !page.name.to_s.empty?, mouse: :parts, id: BUBBLE_ID,
               key: page.serial, width: outer_width(page), motion_frames: MOTION, hide_while: hidden do
          body(window, page)
        end
      end

      # Describes the plate of a party member not on the map: in the middle of the screen's half
      # that covers fewer characters, moved with Alt until the next line.
      #
      # @param window [Window_Message] The window.
      # @param page [Page] The page.
      def plate_page(window, page)
        size = own_size
        @plate_size = size if size && size[0] > 0
        hud id: PLATE_ID, place_name: PLATE_NAME, key: page.serial, at: lambda { half_spot(:plate, page, @plate_size) }, save_place: false, layer: :over,
            frame: false, link: :player, mouse: :parts, motion_frames: MOTION, hide_while: hidden do
          paper(PAPER) { body(window, page) }
        end
      end

      # Tells where a plate or a box stands: in the middle of its half.
      #
      # @param name [Symbol] :plate or :box, the spot's name.
      # @param page [Page] The page.
      # @param size [Array<Integer>, nil] The size it was laid out at, nil before.
      # @return [Array<Integer>] [x, y].
      def half_spot(name, page, size)
        kept_spot(name, page, size) do
          size ||= [outer_width(page), page.rows * page.line]
          box = Speech.half_box(Speech.half_side(page, size), size)
          [box[0], box[1]]
        end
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

      # Describes the box of a speaker the map does not show: placed as the plate, without its line,
      # as there is no figure to point at; a line without a name keeps the message's own place.
      #
      # @param window [Window_Message] The window.
      # @param page [Page] The page.
      def box_page(window, page)
        return usual_box(window, page) if page.name.to_s.empty?

        size = own_size
        @box_size = size if size && size[0] > 0
        hud id: BOX_ID, place_name: BOX_NAME, key: page.serial, at: lambda { half_spot(:box, page, @box_size) }, save_place: false, layer: :over,
            frame: false, mouse: :parts, motion_frames: MOTION, hide_while: hidden do
          paper(PAPER) { body(window, page) }
        end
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
              stack row: true, justify: :space_between do
                text page.name.to_s, color: :primary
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

      # Describes what a bubble, a plate and a box hold: the name in the corner, and the face beside
      # the text and the boxes the message keeps, such as its choices.
      #
      # @param window [Window_Message] The window.
      # @param page [Page] The page.
      def body(window, page)
        stack spacing: 1 do
          name_chip(page)
          text_row(window, page)
        end
      end

      # Describes the speaker's name on a label in the theme's main color: a chip on a bubble and a
      # box, a slanted tab on a plate.
      #
      # @param page [Page] The page.
      def name_chip(page)
        return if page.name.to_s.empty?

        chip_set { chip page.name, color: :primary, shape: page.kind == :plate ? :tab : :pill }
      end

      # Describes the face beside the column of the text the game draws and the boxes the message
      # keeps under it.
      #
      # @param window [Window_Message] The window.
      # @param page [Page] The page.
      def text_row(window, page)
        beside, inner = kept_of(window)
        stack row: true, gap: Speech::FACE_GAP do
          if page.face
            avatar face: page.face[0, 2], hue: page.face[2], shape: :box, width: Speech::FACE, height: Speech::FACE, scale: :auto, sampling: :smooth
          end
          stack spacing: 0 do
            contents UI::Engine::WindowView.contents_params(window, inner).merge(:pause_at => :text_end)
            kept(window, beside)
          end
        end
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

      # Tells the widest a bubble grows: its text, the face and the room around them.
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
end
