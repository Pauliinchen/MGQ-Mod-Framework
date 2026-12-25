#----------------------------------------------------------------
#  additions_leader_hud.rbx
#
#  Changelog:
#      Paulinchen  2026-12-24: Asked the game for the leader once a frame, not for each value the HUD shows
#                            - Read the leader's max HP and MP from the kept values
#                            - Left the colors of the HP and MP bars and the shade of the borders to the unit frame
#      Paulinchen  2026-12-21: Moved into the Mod Framework's UI Additions from MGQ Online, drawn as a unit frame beside the boxes of other zones
#                            - Read the leader's look, name, HP and MP without making an object while they stay
#      Paulinchen  2026-12-15: Asked where the HUD, the party box and a box that takes its steps lie through their handles
#      Paulinchen  2026-12-14: Lined the level up at the right of its box, so a larger font grows away from the HUD's frame
#                            - Named Settings > Mods in the log texts
#      Paulinchen  2026-11-16: Offered its steps and its look at a width to the Target frame, which its look option names
#                            - Scaled the leader's picture to fill its square at every step
#                            - Moved the top left windows right of a box docked at the left
#                            - Resized the HUD by Alt and drag in six steps whose look follows the width
#                            - Replaced the Leader HUD Size option and keybind by the Leader HUD Look option
#                            - Left out the steps that reach the party box beside it, step 1 always offered
#      Paulinchen  2026-11-15: Called the hotkeys keybinds in the help players read
#      Paulinchen  2026-11-09: Framed each level bar in a darker shade of its own color
#                            - Made the leader's square as tall as the name and both bars beside it
#                            - Drew the level bars as the Mod Framework's progress bars with a border of their own color
#      Paulinchen  2026-11-08: Showed the leader as an avatar of the Mod Framework
#                            - Gave its UI ids the mgq_online_ prefix
#      Paulinchen  2026-11-06: Read the room at the top left through the Mod Framework's UI.room
#                            - Renamed add_options to offer_rows, which the Mod Framework's scan no longer takes for a call of the old UI
#                            - Drew the HUD as a hud of the Mod Framework's UI layer
#      Paulinchen  2026-11-05: Kept and read its switches in Player.ini as true or false, which the DLL writes as 1 or 0
#      Paulinchen  2026-11-01: Built the HUD on the Mod Framework's components, docked at the top left under the game's windows
#                            - Asked the wheels of the Mod Framework whether one is open
#      Paulinchen  2026-10-31: Kept its rows and its place through the Mod Framework
#      Paulinchen  2026-10-23: Kept the HUD off the live map behind menus
#      Paulinchen  2026-10-13: Turned the HUD on and off in single player by a row of its own in MGQ Online SP
#      Paulinchen  2026-10-12: Let other boxes draw a face or a map sprite as the HUD does
#                            - Held the Small HUD to its own least size at the edges of the screen
#                            - Logged a refused hotkey through MGQ_MpHotkeys.log_refusal
#                            - Read the map's viewport through MGQ_MpGame
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module Additions
    # The Leader HUD of UI Additions: the party's leader at the top left of the map, until the
    # player moves it, with their name and base level, their HP and MP, and how far they are to
    # their next base, job and race level, drawn as a unit frame. The player resizes it with Alt and
    # drag in the unit frame's six steps, leaving out those that would reach a box of another zone in
    # its row, and its look follows the Leader HUD Look row. It shows while UI Additions and the
    # Leader HUD row are on, on the map only, and hides under the game's message at the top.
    module LeaderHud
      # The HUD's place id, which names its place in the framework's settings.
      ID = :lh_leader_hud

      # The HUD's name while the player arranges the boxes.
      PLACE_NAME = "Leader HUD"

      # Its place among the parts at the top left, before the notices.
      ORDER = 10

      # The least pixels its steps keep from a box of another zone in its row.
      NEIGHBOR_GAP = 8

      # The levels whose bars show across the bottom, in their order, each with the colors the HUD
      # names for its left end and its right end.
      LEVELS = [[:base, [:lh_base_left, [200, 150, 40]], [:lh_base_right, [255, 220, 110]]],
                [:class, [:lh_job_left, [40, 150, 70]], [:lh_job_right, [110, 220, 120]]],
                [:tribe, [:lh_race_left, [130, 70, 190]], [:lh_race_right, [200, 140, 255]]]]

      # The name the HUD writes without a leader.
      NO_NAME = "".freeze

      # The leader the HUD shows, with the frame and the party they were asked for in.
      @leader = nil
      @leader_frame = nil
      @leader_party = nil

      # The leader's look as the HUD read it last: [id, face file, face index, figure file, figure
      # index], nil without a leader.
      @looks = nil

      # Counts every change of the leader's look and of the look the row picked, the last of which
      # it keeps.
      @look_serial = 0
      @option = nil

      # The leader's name as the HUD wrote it last, frozen.
      @name = nil

      # The leader's HP and MP as the HUD wrote them last, each [value, max] frozen, by :hp and :mp.
      @points = {}

      extend Logging

      # What starts this script's lines in the log.
      LOG_TAG = "leader hud"

      # Finds the party's leader the HUD shows, asked of the game once a frame.
      #
      # @remarks The game lists the whole party to tell its leader.
      # @return [Game_Actor, nil] The leader, nil without a party.
      def self.leader
        party = $game_party
        frame = UI::Engine::Key.frame
        return @leader if frame == @leader_frame && party.equal?(@leader_party)

        @leader_frame = frame
        @leader_party = party
        @leader = party && party.leader
      end

      # Tells whether the HUD hides this frame: while it is off, the party has no leader or the
      # game's message shows at the top.
      HIDDEN = lambda { !Additions.leader_hud? || LeaderHud.leader.nil? || UI::Game.top_message? }

      # Tells what renders the HUD anew: the leader and their face and figure, and the look the row
      # picked; logs the step the HUD settled at.
      #
      # @return [Integer] The count of their changes.
      def self.look
        actor = leader
        option = Additions.leader_hud_look
        note_step
        return @look_serial if @look_serial > 0 && option == @option && looks_same?(actor)

        @option = option
        @looks = actor ? [actor.id, actor.face_name, actor.face_index, actor.character_name, actor.character_index] : nil
        @look_serial += 1
      end

      # Tells whether a leader looks as the HUD read them last: the same character, face and figure.
      #
      # @param actor [Game_Actor, nil] The leader, nil for none.
      # @return [Boolean] Whether they do.
      def self.looks_same?(actor)
        kept = @looks
        return kept.nil? unless actor

        kept && kept[0] == actor.id && kept[1] == actor.face_name && kept[2] == actor.face_index && kept[3] == actor.character_name &&
          kept[4] == actor.character_index ? true : false
      end
      private_class_method :looks_same?

      # Tells the leader's name, the same frozen text while it stays, so the frame reads it unchanged.
      #
      # @return [String] The name, empty without a leader.
      def self.leader_name
        actor = leader
        name = actor ? actor.name.to_s : NO_NAME
        @name = name.dup.freeze unless name == @name
        @name
      end

      # Tells the leader's HP or MP and its most, the same frozen pair while they stay.
      #
      # @param kind [Symbol] :hp or :mp.
      # @return [Array<Integer>, nil] [value, max], nil without a leader.
      def self.points(kind)
        actor = leader
        return nil unless actor

        now = kind == :hp ? actor.hp : actor.mp
        most = kind == :hp ? UI::Game.mhp(actor) : UI::Game.mmp(actor)
        kept = @points[kind]
        return kept if kept && kept[0] == now && kept[1] == most

        @points[kind] = [now, most].freeze
      end

      # Keeps the line of the step the HUD draws, which note_step logs once the player stopped
      # arranging.
      #
      # @param line [String, nil] Such as "step 4 (288 px), Large (Auto)".
      def self.shown_line=(line)
        @shown_line = line
      end

      # Logs the step the HUD shows once the player stopped arranging, each new one once.
      def self.note_step
        return if @shown_line.nil? || @shown_line == @logged_line || UI.arranging?

        @logged_line = @shown_line
        log(@shown_line)
      end

      # Shows the HUD as a map scene starts, unless it shows already: the first time, and again
      # after F12 took every component away.
      def self.keep
        @handle = UI.show(Frame) unless @handle && @handle.shown?
      end

      # Names the colors of the unit frame's bars and of the level bars, and shows the HUD at the start
      # of each map scene, once the game runs.
      def self.install
        (UI::Engine::Builtins::UNIT_FRAME_BARS.values + LEVELS.map { |_kind, left, right| [left, right] }).flatten(1).each { |name, value| UI.color(name, value) }
        Hooks.after(::Scene_Map, :start, LOG_TAG) { Mod_Framework::Additions::LeaderHud.keep } if defined?(::Scene_Map)
      end

      # The HUD on the map: a hud at the top left, under the game's windows, which fades out while
      # HIDDEN answers true. Its bars read the leader every frame; another leader, look or width
      # renders it anew.
      class Frame < UI::Component
        watch(:every => 10) { Mod_Framework::Additions::LeaderHud.look }

        # Describes the HUD: the leader's unit frame at the step of its width.
        def render
          look = Additions.leader_hud_look
          size = own_size
          width = size && size[0] > 0 ? size[0] : nil
          facts = UI::Engine::Builtins.unit_frame_facts(width, look)
          LeaderHud.shown_line = facts["line"].to_s if facts && width
          hud id: ID, place_name: PLACE_NAME, anchor: :top_left, order: ORDER, shown_in: [::Scene_Map], width: UI.unit_frame_width(look),
              resizable: :width, sizes: UI.unit_frame_steps, neighbor_gap: NEIGHBOR_GAP, hide_while: HIDDEN do
            unit_frame step_width: width, look: look, picture: :party_leader, name: -> { LeaderHud.leader_name }, level: -> { leader_level },
                       hp: -> { LeaderHud.points(:hp) }, mp: -> { LeaderHud.points(:mp) }, level_bars: level_bars
          end
        end

        private

        # Tells the leader's base level.
        #
        # @return [Integer, nil] The level, nil without a leader.
        def leader_level
          leader = LeaderHud.leader
          leader && leader.base_level.to_i
        end

        # Describes the bars of the leader's levels, each framed as the unit frame's HP and MP bars.
        #
        # @return [Array<Hash>] Each { value:, colors:, border: }.
        def level_bars
          LEVELS.map do |kind, left, right|
            { :value => lambda { (leader = LeaderHud.leader) ? UI::Game.level_progress(leader, kind) : 0.0 }, :colors => [left[0], right[0]],
              :border => UI::Engine::Builtins.unit_frame_border(left[1]) }
          end
        end
      end

      Run.on_start(LOG_TAG, :dll => true) { Mod_Framework::Additions::LeaderHud.install }
    end
  end
end
