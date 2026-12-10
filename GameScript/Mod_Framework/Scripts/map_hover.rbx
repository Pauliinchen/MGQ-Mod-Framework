#----------------------------------------------------------------
#  map_hover.rbx
#
#  Changelog:
#      Paulinchen  2026-12-02: Read the side of a map tile from the framework's tilemap
#                            - Looked for the game windows and characters under a still pointer only every few frames, making no object meanwhile
#      Paulinchen  2026-11-18: Followed the pointer on the map in the game's space and at the map's zoom
#      Paulinchen  2026-11-15: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Game
      # Tells the map tile under the pointer while a click there would reach the map's characters:
      # on the free map, the mouse on the game's windows working and the pointer on no root, game
      # window or one of the framework's own; for a mod that marks the tile itself.
      #
      # @return [Array<Integer>, nil] The tile's [x, y] on the map, nil while no click would reach
      #   it.
      def self.pointer_tile
        Engine::MapHover.pointer_tile
      end
    end

    module Engine
      # The pointer's hover on the map characters a registration of UI::Game.on_character takes with
      # :hover: while a click there would reach a listed character, the one in front under the
      # pointer, picked as a click picks it, is hovered; its registration's block hears :hover as the
      # pointer comes onto it and :leave as it goes. A registration whose lambda or block fails is
      # logged once and hovers no more until the next map.
      module MapHover
        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "map characters"

        # Who the hooks are registered by.
        TAG = "Mod Framework map hover"

        # The frames a still pointer over a still map keeps its hover before it is tested again, so
        # a character that walks under it or away from it is noticed.
        RECHECK = 10

        # The registration and the character hovered, nil for none.
        @hovered = nil

        # The hovers per registration on this map, by id.
        @counts = {}

        # The map whose hovers are counted, nil before the first.
        @map = nil

        # Whether a test of what lies under the pointer stands, and the map's scroll it saw.
        @tested = false
        @tested_x = nil
        @tested_y = nil

        # The frames since the last test.
        @since = 0

        # Follows the pointer for the frame and tells the blocks of the character left and the one
        # come onto. Called before every frame is drawn.
        def self.frame
          return Screen::Layer.in_space(false) { frame } if Screen::Layer.ui?

          registrations = MapClicks.hovering
          if registrations.empty? && @hovered.nil?
            @tested = false
            return
          end

          follow_map
          change(hovered_now(registrations))
        rescue => e
          log_once([:frame, e.class], "following the pointer over the map characters FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
          @hovered = nil
          @tested = false
        end

        # Turns a registration's hover off until the next map, after its lambda or block failed.
        #
        # @param registration [MapClicks::Registration] The registration.
        def self.turn_off(registration)
          return if registration.off_map == @map

          registration.off_map = @map
          log("#{registration.id} hovers no more on this map")
        end

        # Ends the hover as the scene ends, before the map's sprites go, and logs the map's count.
        def self.scene_ends
          change(nil)
          @tested = false
          log_counts
        end

        # Forgets the hover as F12 starts the game anew.
        def self.reset
          @hovered = nil
          @counts = {}
          @map = nil
          @tested = false
        end

        # Tells the map tile under the pointer, see UI::Game.pointer_tile.
        #
        # @return [Array<Integer>, nil] The tile's [x, y], nil while no click would reach it.
        def self.pointer_tile
          return Screen::Layer.in_space(false) { pointer_tile } if Screen::Layer.ui?
          return nil unless free?

          position = Mouse.position
          return nil if MapClicks.game_window_at?(position)
          return MapZoom.tile_at(position) if MapZoom.zoomed?

          tile = Screen::Tilemap::TILE.to_f
          [$game_map.round_x(($game_map.display_x + position[0] / tile).floor), $game_map.round_y(($game_map.display_y + position[1] / tile).floor)]
        end

        # Hooks the scene's end, once the game runs with the DLL.
        def self.start
          Hooks.before(::Scene_Base, :terminate, TAG) { Mod_Framework::UI::Engine::MapHover.scene_ends } if defined?(::Scene_Base)
        end

        # Tells the registration and the character a click would reach under the pointer now: on the
        # free map, the mouse on the game's windows working and on no root, game window or one of
        # the framework's own, the one in front. The game windows and the characters under it are
        # tested only when the pointer moved, the map scrolled or RECHECK frames passed.
        #
        # @param registrations [Array<MapClicks::Registration>] The registrations, those turned off
        #   on this map among them.
        # @return [Array, nil] The [registration, character], nil for none.
        def self.hovered_now(registrations)
          unless hovering?(registrations, nil) && free?
            @tested = false
            return nil
          end

          @since += 1
          return @hovered if still? && @since < RECHECK && (@hovered.nil? || hovering?(registrations, @hovered[0]))

          @tested = true
          @tested_x = $game_map.display_x
          @tested_y = $game_map.display_y
          @since = 0
          position = Mouse.position
          return nil if MapClicks.game_window_at?(position)

          MapClicks.pick(position, MapClicks.listed_characters(registrations.select { |registration| registration.off_map != @map }))
        end
        private_class_method :hovered_now

        # Tells whether a registration still hovers on this map.
        #
        # @param registrations [Array<MapClicks::Registration>] The registrations.
        # @param registration [MapClicks::Registration, nil] The one asked about, nil for any.
        # @return [Boolean] Whether it does.
        def self.hovering?(registrations, registration)
          registrations.any? { |each| each.off_map != @map && (registration.nil? || each.equal?(registration)) }
        end
        private_class_method :hovering?

        # Tells whether the pointer lies where a click would reach the map's characters but for a
        # game window: on the free map with the mouse on the game's windows working.
        #
        # @return [Boolean] Whether it does.
        def self.free?
          MapClicks.map_scene? && Game.map_free? && GameMouse.free? && Mouse.over?
        end
        private_class_method :free?

        # Tells whether neither the pointer moved nor the map scrolled since the last test.
        #
        # @return [Boolean] Whether they did not.
        def self.still?
          @tested && !Mouse.moved? && $game_map.display_x == @tested_x && $game_map.display_y == @tested_y
        end
        private_class_method :still?

        # Tells the registrations' blocks the character the pointer left and the one it came onto.
        #
        # @param now [Array, nil] The [registration, character] hovered now, nil for none.
        def self.change(now)
          was = @hovered
          return if was && now && was[0].equal?(now[0]) && was[1].equal?(now[1])
          return if was.nil? && now.nil?

          @hovered = now
          tell(was[0], was[1], :leave) if was
          return unless now

          @counts[now[0].id] = @counts[now[0].id].to_i + 1
          tell(now[0], now[1], :hover)
        end
        private_class_method :change

        # Runs a registration's block with a character and how, if it has a block; one that fails
        # is logged once per registration and turns its hover off until the next map.
        #
        # @param registration [MapClicks::Registration] The registration.
        # @param character [Game_Character] The character.
        # @param how [Symbol] :hover or :leave.
        def self.tell(registration, character, how)
          registration.block.call(character, how) if registration.block
        rescue => e
          log_once([:failed, registration.id], "#{registration.id} FAILED as the pointer hovered: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
          turn_off(registration)
          @hovered = nil if @hovered && @hovered[0].equal?(registration)
        end
        private_class_method :tell

        # Logs the hovers on the map that ends, and lets every registration hover again on the next
        # map.
        def self.follow_map
          map = $game_map && $game_map.respond_to?(:map_id) ? $game_map.map_id : nil
          return if map == @map

          log_counts
          @map = map
          @tested = false
        end
        private_class_method :follow_map

        # Logs the hovers per registration, when there were any, and starts counting anew.
        def self.log_counts
          @counts.each { |id, count| log("#{id} was hovered #{count} #{count == 1 ? 'time' : 'times'} on map #{@map}") }
          @counts = {}
        end
        private_class_method :log_counts

        Tree.before_draw("map hover") { Mod_Framework::UI::Engine::MapHover.frame }
        Run.on_start("map hover", :dll => true) { Mod_Framework::UI::Engine::MapHover.start }
        Run.on_reset("map hover") { Mod_Framework::UI::Engine::MapHover.reset }
      end
    end
  end
end
