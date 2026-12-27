#----------------------------------------------------------------
#  game_battle.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Noted when a battle had faded in only while a copy of the game waits for its start
#      Paulinchen  2026-12-26: Drew a line of the battle log's list with the game's codes in it through the game's own reading of them
#                            - Copied the game for a retry as the battle's scene is made, not in its first moving frame
#                            - Loaded the pictures behind the battle in the frames of the wipe before it
#      Paulinchen  2026-12-24: Ran the game's update of a status window only once its character's HP, MP or max values changed
#      Paulinchen  2026-11-19: Drew the battle's windows through the framework's view of the game's windows, placed by patch rows
#                            - Let the pointer pass through the vitals, which lie over the cards of the poker skill
#                            - Drew the enemies' Status of the untranslated game as a plain box
#                            - Kept the game's 1 px inset left and right of a popup's text
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The battle's windows drawn by the framework while Game Screens says New Look. The battle runs as
  # on the game's 640x480 screen, so its windows keep the game's sizes and places to one another,
  # and their views lie in that screen laid at the bottom middle of the framework's, while the art
  # keeps the resolution's size. The game's windows run on and keep every rule, key, text and
  # timing; the rows below give the views their ids and places, and the views here change a
  # window's layout where a decision asks. Old Look gives every window back to the game.
  module GameBattle
    UI = Mod_Framework::UI

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "game battle"

    # The id of the battle's message, which starts the ids of its boxes.
    MESSAGE_ID = :mf_battle_message

    # The rows of the battle's windows, each [the game's window class, what the patch sets]: the
    # band, its lists and target lists, the log, the help and the chain's question over the skill
    # list, the Items Consumed box, the message above the band, Actions Remaining at the top left
    # after Location (40) and Medal (41); the popups, which PopupsView draws together, keep the
    # game's drawing.
    ROWS = [["Window_PartyCommand", { :id => :mf_battle_party_commands }], ["Window_ActorCommand", { :id => :mf_battle_actor_commands }],
            ["Window_AutoBattleCommand", { :id => :mf_battle_auto }], ["Window_BattleStatus", { :id => :mf_battle_status }],
            ["Window_BenchStatus", { :id => :mf_battle_bench }], ["Window_BattleActor", { :id => :mf_battle_actor_targets }],
            ["Window_BattleEnemy", { :id => :mf_battle_enemy_targets }], ["Window_BattleLog", { :id => :mf_battle_log }],
            ["Window_BattleSkill", { :id => :mf_battle_skills }], ["Window_BattleItem", { :id => :mf_battle_items }],
            ["Window_Help_Color", { :id => :mf_battle_help }], ["Window_PopupConfirm", { :id => :mf_battle_question, :z => 1 }],
            ["Window_ItemCost", { :id => :mf_battle_items_used }], ["Window_BattleMessage", { :id => MESSAGE_ID, :z => 1 }],
            ["Window_Actor_Actions", { :id => :mf_battle_actions, :zone => { :at => :top_left, :order => 42, :name => "Actions Remaining" } }],
            ["Window_PopUpResult", { :draw => :game }]]

    # The id of the vitals, which ends in each one's place from the left.
    VITALS_ID = :mf_battle_vitals

    # The battle log's list, a window of the English translation.
    LOG_LIST = "Window_ModLog"

    # What starts one of the game's codes in a text.
    CODE = /[\e\\]/

    # The windows that open over the battle from a party command, each [class, id, the command's
    # symbol, whether its key help shows]: Status and the Combat Log's list, titled by the command.
    TITLED = [["Window_BattlerStates", :mf_battle_states, :battle_states, true], [LOG_LIST, :mf_battle_log_list, :xlog, false]]

    # The id of the enemies' Status, which the untranslated game shows in a second window under the
    # allies' and which takes no title.
    STATES_ENEMIES_ID = :mf_battle_states_enemies

    # The largest Status with its title, as measured in the game: its rows, its frame and the title row.
    STATES_SIZE = [640, 500]

    # The title row of Status and of the log list: its height and the room under it, in pixels and
    # in units of 4 px.
    TITLE_HEIGHT = 24
    TITLE_GAP = 1
    TITLE_ROOM = TITLE_HEIGHT + 4 * TITLE_GAP

    # The game's words of the titles where the battle's party commands lack the command.
    TITLE_WORDS = { :battle_states => "Status", :xlog => "Log" }

    # The place of the top left zone the popups take, after Actions Remaining.
    POPUPS_ORDER = 43

    # The frames a popup takes to slide in, as the game's.
    POPUP_FRAMES = 9

    # The room left and right of a popup's text, as the game's popup window keeps around it.
    POPUP_INSET = 1

    # The pictures behind the battle, as the game's Cache and, with _name, its battle's sprites name them.
    BACKS = [:battleback1, :battleback2]

    # The popups the battle showed since it started, for the log.
    @popups = 0

    # Lays the battle out as on the game's 640x480 screen while Game Screens says New Look, with the
    # views of its windows in the game's screen at the bottom middle; gives the views their ids and
    # places, Status and the log list their titles and the vitals their places; keeps the Items
    # Consumed box inside the skill list and shows the popups at the top left.
    def self.install
      gate = lambda { UI.new_look? }
      Screen::Layer.game_layout(::Scene_Battle, gate, :bottom)
      UI::Engine::WindowView.rows(ROWS)
      register("Window_BattleActorStatus") do |klass|
        rest_status(klass)
        UI.replace_window(klass, UI::Engine::WindowView, :if => gate, :params => lambda { |window| { :view => :"#{VITALS_ID}_#{window.x / [window.width, 1].max + 1}", :box => :bottom, :mouse => :none } })
      end
      TITLED.each do |name, id, command, keys|
        options = { :if => gate, :params => lambda { |window| titled_params(window, id, command, keys) } }
        options[:size] = STATES_SIZE if keys
        register(name) do |klass|
          UI.replace_window(klass, TitledView, options)
          read_codes(klass) if name == LOG_LIST
        end
      end
      if defined?(::Window_ItemCost)
        [:refresh, :set_size].each { |name| Hooks.after(::Window_ItemCost, name, LOG_TAG) { |*_args| Mod_Framework::GameBattle.cost_in_list(self) } }
      end
      return unless defined?(::PopupResults) && defined?(::Window_PopUpResult)

      Hooks.before(::Window_PopUpResult, :refresh, LOG_TAG) { Mod_Framework::GameBattle.record_popup(self) }
      Hooks.after(::PopupResults, :refresh, LOG_TAG) { Mod_Framework::GameBattle.popups_changed(self, true) }
      Hooks.after(::PopupResults, :clear, LOG_TAG) { Mod_Framework::GameBattle.popups_changed(self, false) }
      Hooks.after(::Scene_Battle, :terminate, LOG_TAG) { Mod_Framework::GameBattle.hide_popups }
    end

    # Has the wipe into a battle load the pictures behind it, a picture a frame, which the battle's
    # scene then finds in the game's Cache.
    def self.load_backs
      Hooks.before(::Scene_Map, :perform_battle_transition, LOG_TAG) do
        names = ::Spriteset_Battle.allocate
        BACKS.each do |back|
          Screen::Transition.ahead do
            name = names.send("#{back}_name")
            ::Cache.send(back, name) if name
          end
        end
      end
    end

    # Has the status windows run the update of their parent class alone while they show what they drew
    # last (status_drawn?), since the game's own update works the max HP and MP out twice a window on
    # every frame.
    #
    # @remarks It goes in before the window is replaced, so the hooks on its update stay around it.
    # @param klass [Class] The game's Window_BattleActorStatus.
    def self.rest_status(klass)
      Hooks.around(klass, :update, LOG_TAG, nil, :lend => true, :guard => lambda { |window| Mod_Framework::GameBattle.status_drawn?(window) }) do |window, _args, _original|
        klass.superclass.instance_method(:update).bind(window).call
      end
    end
    private_class_method :rest_status

    # Tells whether a status window shows its character's HP, MP and max values as they are, as the
    # game's update compares them.
    #
    # @param window [Window_BattleActorStatus] The window.
    # @return [Boolean] Whether it does; false without a character.
    def self.status_drawn?(window)
      actor = window.instance_variable_get(:@actor)
      return false unless actor

      window.instance_variable_get(:@hp) == actor.hp && window.instance_variable_get(:@mp) == actor.mp &&
        window.instance_variable_get(:@mhp) == UI::Game.mhp(actor) && window.instance_variable_get(:@mmp) == UI::Game.mmp(actor)
    end

    # Replaces a window class of the game by its name: now where the game has it, else as the game
    # starts, for a class a translation's script after the framework defines, such as the Combat
    # Log's list, unless a mod replaced it meanwhile; logged where the game lacks it.
    #
    # @param name [String] The class.
    # @yield [klass] Replaces the class.
    def self.register(name, &block)
      return yield(Object.const_get(name)) if Object.const_defined?(name)

      Run.on_start("game battle #{name}", :log => self) do
        klass = Object.const_defined?(name) ? Object.const_get(name) : nil
        if klass.nil?
          log("this game has no #{name}, so the battle leaves that window to the game")
        elsif UI::Engine::ReplacedWindows.replaced?(klass)
          log("a mod replaced #{name} already, so its component draws it in battle")
        else
          block.call(klass)
        end
      end
    end
    private_class_method :register

    # Has the battle log's list draw a line with the game's codes in it, such as an item's name in its
    # color, as the battle's own log draws it.
    #
    # @remarks The list draws its lines as plain text, which shows a code's letters; a line without
    #   one stays so, since the game draws a text with codes letter by letter.
    # @param klass [Class] The list's class.
    def self.read_codes(klass)
      Hooks.around(klass, :draw_text, LOG_TAG) do |window, args, original|
        args[0].is_a?(::Rect) && args[1].to_s =~ CODE ? Mod_Framework::GameBattle.draw_coded(window, args[0], args[1]) : original.call
      end
    end
    private_class_method :read_codes

    # Draws a line with the game's codes in a row, in a smaller font where it is wider than the row,
    # as the game squeezes a plain line.
    #
    # @param window [Window_ModLog] The list.
    # @param row [Rect] The row.
    # @param line [String] The line.
    def self.draw_coded(window, row, line)
      wide = window.text_size_ex(line).width
      size = wide > row.width ? "\eFZ[#{::Font.default_size * row.width / wide}]" : ""
      window.draw_text_ex(row.x, row.y, size + line)
      window.reset_font_settings
    end

    # Tells the params of the view of a window a party command opens: plain for a second window of
    # the scene's Status, titled by the command for any other.
    #
    # @param window [Window_Base] The window.
    # @param id [Symbol] The view's id.
    # @param command [Symbol] The command's symbol.
    # @param keys [Boolean] Whether the game's key help shows.
    # @return [Hash] The params.
    def self.titled_params(window, id, command, keys)
      return { :view => STATES_ENEMIES_ID, :z => 1, :box => :bottom } if second_states?(window)

      { :view => id, :party_command => command, :keys => keys }
    end
    private_class_method :titled_params

    # Tells whether a window is a second Status of the battle, the enemies' of the untranslated game.
    #
    # @remarks The scene keeps a Status only once the game made it, so the window being made while
    #   the scene keeps none is the first.
    # @param window [Window_Base] The window.
    # @return [Boolean] Whether it is.
    def self.second_states?(window)
      scene = ::SceneManager.scene
      first = scene.is_a?(::Scene_Battle) ? scene.instance_variable_get(:@states_window) : nil
      first.instance_of?(window.class) && !first.equal?(window)
    end
    private_class_method :second_states?

    # Tells the game's name of a party command, the title of the window it opens.
    #
    # @param symbol [Symbol] The command's symbol, such as :battle_states.
    # @return [String] The name.
    def self.command_name(symbol)
      scene = ::SceneManager.scene
      commands = scene ? scene.instance_variable_get(:@party_command_window) : nil
      list = commands ? commands.instance_variable_get(:@list) : nil
      found = list.is_a?(Array) ? list.find { |command| command[:symbol] == symbol } : nil
      found ? found[:name].to_s : TITLE_WORDS[symbol].to_s
    end

    # Lays the Items Consumed box of a skill list the framework draws over the list's bottom right
    # corner, inside the list, or over its top right corner while the cursor lies under the
    # bottom one, as the game lays it at the screen's corners.
    #
    # @param box [Window_ItemCost] The box.
    def self.cost_in_list(box)
      list = box.instance_variable_get(:@super_window)
      return unless list.is_a?(::Window_BattleSkill) && GameMessages.drawn?(list) && !box.disposed?

      bottom = list.y + list.height
      box.x = list.x + list.width - box.width
      box.y = list.respond_to?(:cursor_y_down) && list.cursor_y_down > bottom - box.height ? list.y : bottom - box.height
      log_once(:cost, "the Items Consumed box lies inside the skill list's corner")
    end

    # Records what a popup draws from its first drawing on, so the popups' view draws it.
    #
    # @param popup [Window_PopUpResult] The popup.
    def self.record_popup(popup)
      UI::Engine::GameDrawing.followed(popup) if UI.new_look? && ::SceneManager.scene.is_a?(::Scene_Battle)
    end

    # Has the popups' view render the popups anew as one comes or all clear, and shows it in the
    # battle while Game Screens says New Look.
    #
    # @param results [PopupResults] The battle's popups.
    # @param added [Boolean] Whether one came.
    def self.popups_changed(results, added)
      UI::Engine::Serials.bump_id(:windows, results.object_id)
      if added
        @popups += 1
        show_popups(results)
      elsif @popups > 0
        log("the popups' view showed #{@popups} #{@popups == 1 ? 'popup' : 'popups'} until they cleared")
        @popups = 0
      end
    end

    # Shows the popups' view of a battle's popups, once per battle.
    #
    # @param results [PopupResults] The battle's popups.
    def self.show_popups(results)
      return unless UI.new_look? && ::SceneManager.scene.is_a?(::Scene_Battle)
      return if @shown && @shown.shown? && @shown_for.equal?(results)

      @shown.hide(:at_once => true) if @shown && @shown.shown?
      @shown_for = results
      @shown = UI.show(PopupsView, :results => results)
    end
    private_class_method :show_popups

    # Takes the popups' view off as the battle ends.
    def self.hide_popups
      @shown.hide(:at_once => true) if @shown && @shown.shown?
      @shown = @shown_for = nil
    end

    # A window that opens over the battle from a party command, Status or the log list: framed, the
    # command's name as its title row, at the game's place in the battle's screen with its title
    # above it, Status with the game's key help over its foot; without a command a plain box.
    class TitledView < UI::Engine::WindowView
      # The party command's symbol, whose name is the title, nil for a plain box.
      param :party_command, nil

      # Whether the game's key help shows over its foot.
      param :keys, false

      # Describes the window.
      def render
        return super unless party_command

        window = game_window.window
        return hud(:at => [0, 0], :id => view, :frame => false) {} unless window

        on = UI::Engine::Theme.game_windows?
        width = UI::Engine::WindowView.inside_width(window)
        GameBattle.log_once([:view, view], "#{view} draws #{window.class} with the title #{GameBattle.command_name(party_command).inspect}")
        hud at: lambda { spot(window) }, id: view, z: 1, frame: false, movable: false, mouse: :parts, theme: :game, fade: false do
          paper UI::Engine::WindowView.look(window).merge(:id => :"#{view}_window", :visible => game_window.shown?) do
            stack spacing: TITLE_GAP do
              text GameBattle.command_name(party_command), height: TITLE_HEIGHT, typo: on ? :h6 : :body1, color: on ? :title : :heading, id: :"#{view}_title"
              if keys
                stack layered: true, justify: :end do
                  contents game_window: window, width: width
                  key_help game: true, id: :"#{view}_keys"
                end
              else
                contents game_window: window, width: width
              end
            end
          end
        end
      end

      private

      # Tells where the window lies: at the game's place in the battle's screen, its title row above
      # it, inside the framework's screen.
      #
      # @param window [Window_Base] The window.
      # @return [Array<Integer>] Its left and its top.
      def spot(window)
        return [0, 0] if window.disposed?

        left, top = UI::Engine::Placement.in_bottom_box(window)
        [left, [top - TITLE_ROOM, 0].max]
      end
    end

    # The copy of the whole game a retry goes back to, which the game makes right after the battle faded
    # in: made as the battle's scene is, while the screen still stands, and handed to the game there. A
    # mod that waits or changes a switch before the battle starts, such as one that gathers other
    # players, has the game copy itself as before.
    module RetryCopy
      # The parts by which a save's contents are told from other data.
      PARTS = [:system, :party, :troop]

      # The copy that waits for the battle's start, nil for none.
      @copy = nil

      # The switches and variables as they were copied.
      @values = nil

      # The frame the battle had faded in by.
      @shown_at = nil

      # Whether the battle's start runs, which makes the game's copy.
      @starting = false

      # Makes the copy as the battle's scene is made, past what others do as it starts, and hands it over
      # as the battle starts.
      def self.install
        Hooks.before(::Scene_Battle, :post_start, LOG_TAG) { Mod_Framework::GameBattle::RetryCopy.make }
        Hooks.after(::Scene_Base, :post_start, LOG_TAG) { Mod_Framework::GameBattle::RetryCopy.shown }
        Hooks.around(::BattleManager.singleton_class, :battle_start, LOG_TAG) { |_manager, _args, original| Mod_Framework::GameBattle::RetryCopy.starting { original.call } }
        Hooks.around(::Marshal.singleton_class, :dump, LOG_TAG, nil, :lend => true) do |_marshal, args, original|
          Mod_Framework::GameBattle::RetryCopy.take(args) || original.call
        end
      end

      # Makes the copy, unless the scene goes on with a battle that started before.
      def self.make
        @copy = nil
        @shown_at = nil
        return if $game_party.in_battle

        @values = values
        @copy = ::Marshal.dump(::DataManager.make_save_contents)
      rescue => e
        GameBattle.log("copying the game for a retry FAILED, so the battle's start does it: #{Logging.failure(e)}")
      end

      # Notes the frame the battle had faded in by, where a copy waits for its start.
      #
      # @remarks Asked in no other scene, since the game's Graphics.frame_count raises on the title until a
      #   game starts.
      def self.shown
        @shown_at = ::Graphics.frame_count if @copy
      end

      # Runs the battle's start, after which a copy it did not take is let go of.
      #
      # @yield Runs it.
      # @return [Object] What the block returns.
      def self.starting
        @starting = true
        yield
      ensure
        @starting = false
        @copy = nil
      end

      # Hands the copy over where the battle's start copies the game.
      #
      # @param args [Array] What Marshal.dump was given.
      # @return [String, nil] The copy, nil for other data and outside the battle's start.
      def self.take(args)
        return nil unless @starting && @copy && args.size == 1 && args[0].is_a?(Hash) && PARTS.all? { |part| args[0].key?(part) }

        copy = @copy
        @copy = nil
        return copy if @shown_at == ::Graphics.frame_count && @values == values

        GameBattle.log("something changed the game before the battle started, so it is copied for a retry anew")
        nil
      end

      # Reads the switches and variables of the game.
      #
      # @return [Array<Array>] The values of both.
      def self.values
        [$game_switches, $game_variables].map { |kept| kept.instance_variable_get(:@data).dup }
      end
      private_class_method :values
    end

    # The popups of the battle's start skills, weaknesses and bonuses at the top left, one under
    # another on strips without a frame, sliding in as the first comes.
    class PopupsView < UI::Component
      # The battle's popups.
      param :results

      # Describes the strips.
      def render
        UI::Engine::Serials.read(:windows, results.object_id)
        popups = live_popups
        hud({ :anchor => :top_left, :order => POPUPS_ORDER, :id => :mf_battle_popups, :place_name => "Battle Popups", :mouse => :none, :theme => :game,
              :frame => false, :enter => :slide, :motion_frames => POPUP_FRAMES, :hide_while => lambda { live_popups.empty? } }) do
          stack spacing: 0 do
            popups.each_with_index do |popup, index|
              paper UI::Engine::WindowView.strip([0, POPUP_INSET]).merge(:id => :"mf_battle_popup_#{index + 1}", :key => popup.object_id) do
                contents game_window: popup
              end
            end
          end
        end
      end

      private

      # Tells the popups the battle shows now.
      #
      # @return [Array<Window_PopUpResult>] The popups.
      def live_popups
        windows = results.instance_variable_get(:@windows)
        windows.is_a?(Array) ? windows.select { |popup| UI::Engine::GamePanes.live?(popup) } : []
      end
    end

    # Registered as the framework loads, before the mods, so a mod's patch or replacement of these
    # windows loads later and wins.
    install if defined?(::Scene_Battle)
    Run.on_start(LOG_TAG) do
      load_backs if defined?(::Spriteset_Battle) && ::Scene_Map.method_defined?(:perform_battle_transition)
      RetryCopy.install if defined?(::BattleManager) && ::BattleManager.respond_to?(:battle_start) && defined?(::DataManager)
    end
  end
end
