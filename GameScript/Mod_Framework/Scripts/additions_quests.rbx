#----------------------------------------------------------------
#  additions_quests.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module Additions
    # The Quests window of UI Additions: the main quest as Amira tells it in the head, her side quests
    # and what the companions ask for on the Pocket Castle's board in the list, and the quest picked in
    # the reading pane. The quests are the game's own texts: the event lists that tell them go over to
    # C#'s QuestWalk once, as a game starts or a save loads, and each reading hands over the values
    # their branches ask for, so the window tells what the game would tell now, in the language of
    # the game.
    #
    # It must never interrupt the game, so every entry point rescues.
    module Quests
      # The window's title, its id and the id of its page.
      TITLE = "Quests"
      ID = :mf_quests
      PAGE_ID = :mf_quests_page

      # The keybind that opens the window, its button on the Bar and that button's icon, a list with
      # a quill. A mod that brings a Quests window of its own takes the button's place by its id, see
      # Bar.stands_in?.
      HOTKEY = :mf_quests
      BUTTON = :quests_button
      ICON = 3234

      # The keys its key help names.
      KEYS = [{ :key => "Up or Down", :text => "pick" }, { :key => "Page Up or Down", :text => "read on" }, { :button => :B, :text => "close" }]

      # The topics that take the event lists and read the quests, see QuestTopics in C#.
      LISTS_TOPIC = "quests.lists"
      READ_TOPIC = "quests.read"

      # The character who tells the main quest and the side quests, Amira.
      TELLER = 540

      # Frames between two readings while the window is open, three seconds, and between two looks at
      # whether one is due.
      READ_FRAMES = 180
      WATCH_FRAMES = 10

      # The page before a reading.
      NO_PAGE = { "main" => nil, "title" => nil, "text" => nil, "groups" => [] }

      # Why the window closes or does not open while its row is off.
      ROW_OFF = "its row is off"

      # The page as C# told it last, the frame it was read at, and how often it changed.
      @page = NO_PAGE
      @read_at = nil
      @serial = 0

      # The common events whose lists C# has, and the ids of the values it asked for.
      @handed = nil
      @asked = nil

      extend Logging

      # What starts this script's lines in the log.
      LOG_TAG = "quests"

      # Tells the quests, read anew once the last reading is READ_FRAMES old, for a mod too, such as
      # one that shows the main quest in a window of its own.
      #
      # @return [Hash] "main" (the main quest, nil while there is none), "title" and "text" (what the
      #   head says) and "groups", each "key", "title", "none" (what it says without quests) and
      #   "quests"; a quest is its "title", "label", "first" (its first sentence), "speaker", "texts"
      #   and "portrait".
      def self.page
        frame = UI::Engine::Key.frame
        read if @read_at.nil? || frame - @read_at >= READ_FRAMES || frame < @read_at
        @page
      end

      # Tells how often the page changed, once a due reading was made.
      #
      # @return [Integer] The count.
      def self.serial
        page
        @serial
      end

      # Follows a new game and the load of a save once the game runs, as the Message log does.
      def self.install
        return unless defined?(::DataManager)

        saves = ::DataManager.singleton_class
        Hooks.after(saves, :extract_save_contents, LOG_TAG) { |_contents| Mod_Framework::Additions::Quests.start_over("a save loaded") }
        Hooks.after(saves, :setup_new_game, LOG_TAG) { Mod_Framework::Additions::Quests.start_over("a new game") }
      end

      # Forgets the quests of the game before, and hands the event lists over while the screen
      # changes anyway, so the window's first opening waits for none; not for a window whose button
      # rests.
      #
      # @param why [String] What began, for the log.
      def self.start_over(why)
        @read_at = nil
        forget(why)
        hand_over unless handed? || Bar.rests?(QuestsWindow)
      rescue => e
        log_once([:start_over, e.class], "handing over the event lists FAILED: #{Logging.failure(e)}")
      end

      # Empties the page, logged where it told anything.
      #
      # @param why [String] Why, for the log.
      def self.forget(why)
        return if @page.equal?(NO_PAGE)

        @page = NO_PAGE
        @serial += 1
        log("forgot the quests: #{why}")
      end
      private_class_method :forget

      # Tells whether C# has the lists of the game's common events as they are now.
      #
      # @return [Boolean] Whether it has.
      def self.handed?
        $data_common_events.equal?(@handed)
      end
      private_class_method :handed?

      # Reads the quests from what the game holds now, the event lists handed over first where C# has
      # them not; while an event, a message or another scene runs, the last page stays, and after a
      # reading that failed the page is empty.
      def self.read
        return unless UI::Game.map_free?

        @read_at = UI::Engine::Key.frame
        hand_over unless handed?
        started = Time.now
        told = Mod_Framework.bridge.call!(READ_TOPIC, values)
        return if told == @page

        @page = told
        @serial += 1
        counts = told["groups"].map { |group| "#{group['quests'].size} #{group['title'].downcase}" }
        log("read #{told['main'] ? 'the main quest' : 'no main quest'}, #{counts.join(', ')} in #{elapsed(started)} ms")
      rescue => e
        forget("the reading failed")
        log_once([:read, e.class], "reading the quests FAILED: #{Logging.failure(e)}")
      end

      # Hands C# the event lists that tell the quests until it misses none, since a list may call
      # another common event, and keeps the ids of the values it asks for.
      def self.hand_over
        started = Time.now
        commons = $data_common_events
        asked = Mod_Framework.bridge.call!(LISTS_TOPIC, "anew" => true)
        ids = []
        while asked["board"] || !asked["commons"].empty?
          lists = {}
          asked["commons"].each { |id| lists[id] = commands(commons[id], asked["codes"]) }
          ids += asked["commons"]
          request = { "commons" => lists }
          request["board"] = board_pages(asked["board"], asked["codes"]) if asked["board"]
          asked = Mod_Framework.bridge.call!(LISTS_TOPIC, request)
        end
        @asked = asked
        @handed = commons
        log("handed C# the board and the common events #{ids.join(', ')} in #{elapsed(started)} ms")
        log_once(:board, "the Pocket Castle's board holds no requests to read") unless asked["requests"]
      end
      private_class_method :hand_over

      # Lists the commands of a common event or an event's page that C# walks.
      #
      # @param holder [RPG::CommonEvent, RPG::Event::Page, nil] What holds the list, nil for none.
      # @param codes [Array<Integer>] The codes C# walks.
      # @return [Array<Array>] Each [code, parameters, indent].
      def self.commands(holder, codes)
        list = holder ? holder.list : []
        list.select { |command| codes.include?(command.code) }.map { |command| [command.code, command.parameters, command.indent] }
      end
      private_class_method :commands

      # Reads the board's pages from its map's file.
      #
      # @param place [Array<Integer>] The board's map and event.
      # @param codes [Array<Integer>] The codes C# walks.
      # @return [Array<Array>] The commands of each page, none for a game without the board.
      def self.board_pages(place, codes)
        event = load_data(::DataManager.map_file_name(place[0])).events[place[1]]
        event ? event.pages.map { |page| commands(page, codes) } : []
      rescue => e
        log_once([:board, e.class], "reading the Pocket Castle's board FAILED: #{Logging.failure(e)}")
        []
      end
      private_class_method :board_pages

      # Lists the values C# asked for, each kind in the order of its ids.
      #
      # @return [Hash] "switches", "variables", "party" and "items".
      def self.values
        party = $game_party.all_members.map { |actor| actor.id }
        { "switches" => @asked["switches"].map { |id| $game_switches[id] == true },
          "variables" => @asked["variables"].map { |id| (value = $game_variables[id]).is_a?(Integer) ? value : nil },
          "party" => @asked["party"].map { |id| party.include?(id) },
          "items" => @asked["items"].map { |id| (item = $data_items[id]) && $game_party.has_item?(item) ? true : false } }
      end
      private_class_method :values

      # Tells the milliseconds since a time, for the log.
      #
      # @param started [Time] The time.
      # @return [Float] The milliseconds, to a tenth.
      def self.elapsed(started)
        ((Time.now - started) * 1000).round(1)
      end
      private_class_method :elapsed

      # Tells why the window may not be open now.
      #
      # @return [String, nil] Why, nil while it may.
      def self.held_back
        Additions.quests? ? UI::Game.map_free_reason : ROW_OFF
      end

      # Tells the picture of a character as the Quest Portraits row picks it: their face, else their
      # map sprite.
      #
      # @param actor [Game_Actor, RPG::Actor, nil] The character.
      # @return [Hash, nil] The params of an avatar, nil without a character.
      def self.portrait(actor)
        return nil unless actor

        { :character => actor, :image => Additions.quest_faces? && !actor.face_name.to_s.empty? ? :face : :sprite }
      end

      # Finds a character by the name that tells a quest: the one of that name in the party, else the
      # game's first with that name and a map sprite.
      #
      # @remarks Companions with several forms share a name, so the party's form comes first.
      # @param name [String] The name.
      # @return [Game_Actor, RPG::Actor, nil] The character, nil for a name nobody has.
      def self.teller(name)
        members = $game_party.all_members
        members += $game_party.stand_members.to_a if $game_party.respond_to?(:stand_members)
        (members + $data_actors.compact).find { |actor| actor && actor.name == name && !actor.character_name.to_s.empty? }
      rescue => e
        log_once([:teller, e.class], "finding how #{name} looks FAILED: #{Logging.failure(e)}")
        nil
      end

      Hotkeys.define(HOTKEY, :key => "L", :name => "#{GROUP}#{TITLE}", :help => "Opens and closes the Quests window.",
                             :scenes => Object.const_defined?(:Scene_Map) ? ::Scene_Map : nil, :log => self, :buzz => true)

      # The Quests window: a page view of the main quest in the head, the other quests in two groups
      # and the quest picked in the pane.
      class QuestsWindow < UI::Component
        hotkey HOTKEY

        # Tells whether the window's button is on the Bar: while the Quests row is on.
        #
        # @return [Boolean] Whether it is.
        def self.on_bar?
          Additions.quests?
        end

        # Where the window starts, read as it opens: the framework's default place, clear of the Bar.
        state(:first_place) { UI.default_place }

        # The quest picked, :main for the main quest in the head.
        state :picked, nil

        watch(:every => WATCH_FRAMES) { Mod_Framework::Additions::Quests.serial }

        # Reads the quests afresh and picks the main quest.
        def setup
          Quests.read
          self.picked = :main if Quests.page["main"]
        end

        # Describes the window.
        def render
          told = Quests.page
          window nil, first_place.merge(id: ID, place_name: TITLE, close_outside: true, resizable: true, if: -> { Quests.held_back || true }) do
            text TITLE, color: :title, most_lines: 1
            page_view groups: groups_of(told), row: ->(quest) { { text: quest["first"], label: quest["label"] } }, bind: :picked, id: PAGE_ID, height: :fill do
              page_head title: told["title"], avatar: Quests.portrait($data_actors[TELLER]), pick: told["main"] ? :main : nil do
                text told["text"].to_s, typo: :body2, wrap: true
              end
              page_pane pane_of(quest_picked(told))
            end
            key_help entries: KEYS
          end
        end

        private

        # Lists the page's groups as the page view takes them.
        #
        # @param told [Hash] The page.
        # @return [Array<Hash>] The groups.
        def groups_of(told)
          told["groups"].map { |group| { key: group["key"], title: group["title"], items: group["quests"], none: group["none"] } }
        end

        # Finds the quest picked on a page.
        #
        # @param told [Hash] The page.
        # @return [Hash, nil] The quest, nil once the page tells it no more.
        def quest_picked(told)
          return told["main"] if picked == :main

          told["groups"].map { |group| group["quests"] }.flatten(1).find { |quest| quest == picked }
        end

        # Tells what the pane shows of a quest: its title, beside a companion's picture, and what is
        # said.
        #
        # @param quest [Hash, nil] The quest, nil for none.
        # @return [Hash] The params of the pane.
        def pane_of(quest)
          return {} unless quest

          { title: quest["title"], texts: quest["texts"], avatar: quest["portrait"] ? Quests.portrait(Quests.teller(quest["speaker"])) : nil }
        end
      end

      # At load, after the Message log's, so both stand before the buttons of the mods.
      Bar.button(BUTTON, TITLE, ICON, QuestsWindow, HOTKEY)
      Run.on_start(LOG_TAG, :dll => true) { Mod_Framework::Additions::Quests.install }
    end
  end
end
