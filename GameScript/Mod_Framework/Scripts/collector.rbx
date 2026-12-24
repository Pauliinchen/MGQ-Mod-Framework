#----------------------------------------------------------------
#  collector.rbx
#
#  Changelog:
#      Paulinchen  2026-12-24: Drew the new map in the hold of a map change, before the collection there
#      Paulinchen  2026-12-10: Held the collections while the work given to Collector.collect runs, so one collection follows it
#                            - Added Collector.pause, which holds the collections across frames until the next collect
#                            - Collected through Collector.collect when the game runs low on memory, so a pause ends there
#                            - Added Collector.collect, which collects at once however long ago the last collection was
#      Paulinchen  2026-12-02: Let go of the map's sprites kept behind the menus while the game runs low on memory
#                            - Held the game's own collection in a scene transition until ten seconds passed since the last one
#      Paulinchen  2026-11-12: Collected only behind a map change fade, since the game collects in every scene transition itself
#      Paulinchen  2026-11-11: Collected behind a dark scene change only after the next scene started, and never at a battle start
#                            - Collected behind a fade or a battle start once ten seconds passed since the last collection
#      Paulinchen  2026-11-09: Had the DLL let the game's program use up to 4 GB once the game runs on the PC
#                            - Collected and let go of pictures at once while the game runs low on memory, and let mods read the memory
#                            - Collected at most once a minute and counted a collection the game ran since the last frame
#      Paulinchen  2026-11-06: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # Starts a garbage collection in the hold of a map change behind a fade once DUE seconds passed
      # since the last collection, the game's own or the framework's. So the collections the game's
      # heap needs come there rather than while the player walks.
      #
      # A collection of a late-game heap takes about 220 ms, which a covered screen hides, while a
      # menu or any screen that answers a key press on a visible frame would show it. The game
      # collects inside every scene transition itself, holding the frozen picture of a menu as it
      # opens or closes that long, so a transition collects only once DUE seconds passed too.
      module Collector
        # The seconds after a collection, the game's own or the framework's, from which a covered
        # moment collects.
        #
        # The game's own collection comes 20 to 26 seconds after one.
        DUE = 10

        # The tag the collector's hook registers under.
        HOOK_TAG = "Mod Framework collector"

        # GC.count as the last frame ended or the framework last collected; nil before the first
        # reading.
        @count = nil

        # The time GC.count was last seen to change or the framework last collected; nil before
        # either.
        @collected_at = nil

        # Whether pause holds the collections until the next collect.
        @paused = false

        # Whether another script held the collections as pause began, so collect leaves them held.
        @held_before_pause = false

        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "collector"

        # Notes a collection the game ran. Called after every Graphics.update and before a covered
        # moment collects.
        def self.note_frame
          count = GC.count
          return if count == @count

          @collected_at = Time.now.to_f unless @count.nil?
          @count = count
        end

        # Collects and logs it once DUE seconds passed since the last collection, or none was seen.
        #
        # @param moment [String] What covers the screen, such as "the map change to map 51".
        # @return [Boolean] Whether it collected.
        def self.collect_if_due(moment)
          since = since_collected(Time.now.to_f)
          return false if since && since < DUE

          collect(moment)
        end

        # Collects at once and logs it, however long ago the last collection was, such as where
        # play begins behind a covered screen; a block given runs first with the collections held.
        #
        # The block's bytes count toward Ruby's malloc limit, which would start collections on the
        # way and one more at the first object after the hold; GC.start follows the hold with no
        # object between, so its one collection frees what they would.
        #
        # @param moment [String] What covers the screen, such as "the start of play".
        # @yield Runs the work whose garbage the collection frees, such as packing.
        # @return [Boolean] true.
        def self.collect(moment)
          since = since_collected(Time.now.to_f)
          started = hold do
            yield if block_given?
            Time.now.to_f
          end
          resume
          GC.start
          @collected_at = Time.now.to_f
          @count = GC.count
          last = since ? format("%.0f s after the last collection", since) : "the first collection seen"
          log(format("collected at %s in %.0f ms, %s", moment, (@collected_at - started) * 1000.0, last))
          true
        end

        # Holds the collections from now on, across frames, until the next collect, such as while the
        # start's loading packs on the title, so its garbage costs that one collection.
        def self.pause
          return if @paused

          @paused = true
          @held_before_pause = GC.disable
        end

        # Tells whether pause holds the collections.
        #
        # @return [Boolean] Whether it does.
        def self.paused?
          @paused
        end

        # Lets the collections run again after pause, unless another script held them before it.
        def self.resume
          return unless @paused

          @paused = false
          GC.enable unless @held_before_pause
        end
        private_class_method :resume

        # Runs a scene transition with the game's collection inside it held, unless DUE seconds
        # passed since the last collection; the heap's collections then come at map change fades.
        #
        # @yield Runs the transition.
        # @return [Object] What the transition answers.
        def self.transition
          since = since_collected(Time.now.to_f)
          return yield unless since && since < DUE

          hold do
            log(format("held the game's collection in a scene transition, %.0f s after the last collection", since))
            yield
          end
        end

        # Runs a block with the collections held, and lets them run again afterwards unless another
        # script held them already.
        #
        # @yield Runs the work.
        # @return [Object] What the block answers.
        def self.hold
          held = GC.disable
          yield
        ensure
          GC.enable unless held
        end
        private_class_method :hold

        # Tells the seconds since the last collection, the game's own or the framework's, once a
        # collection the game ran is noted.
        #
        # @param now [Float] The time now.
        # @return [Float, nil] The seconds, nil while none was seen.
        def self.since_collected(now)
          note_frame
          @collected_at ? now - @collected_at : nil
        end
        private_class_method :since_collected

        # Draws the new map and collects in the hold of a map change while a fade covers the screen.
        # Called before Scene_Map#post_transfer, after the player moved.
        #
        # @param scene [Scene_Map] The map.
        # @return [Boolean] Whether it collected.
        def self.transferred(scene)
          fade = $game_temp.fade_type
          # The white fade and an event's fadeout lie below the framework's windows, so a text field
          # being typed into would show the stop.
          covered = fade == 0 || ((fade == 1 || $game_map.screen.brightness == 0) && !UI.typing?)
          return false unless covered

          draw_map(scene)
          collect_if_due("the map change to map #{$game_map.map_id}")
        end

        # Has the map's sprites follow the new map: its tiles, characters and background.
        #
        # @remarks The game waits a quarter of a second in the dark next and catches up on a step that
        #   took longer, so there this costs nothing; as the picture lights up it is a stop.
        # @param scene [Scene_Map] The map.
        def self.draw_map(scene)
          spriteset = scene.instance_variable_get(:@spriteset)
          spriteset.update if spriteset
        end
        private_class_method :draw_map

        # Follows the map changes once the game runs.
        def self.install
          return unless defined?(::Scene_Map) && (::Scene_Map.method_defined?(:post_transfer) || ::Scene_Map.private_method_defined?(:post_transfer))

          Hooks.before(::Scene_Map, :post_transfer, HOOK_TAG) { Mod_Framework::UI::Engine::Collector.transferred(self) }
        end
      end

      # Collects at once and lets go of kept pictures while the game runs low on memory: every
      # CHECK_FRAMES the DLL reads the game's free address space and answers low below its floor,
      # at most once every 20 seconds (MemoryGuard in C#).
      #
      # A 32-bit game ends without a word once a picture finds no room in its address space.
      module MemoryGuard
        # The frames between two checks, 5 seconds at the game's 60 frames a second; counted in
        # frames, since a time read on every frame makes objects.
        CHECK_FRAMES = 300

        # The topic of a check, MemoryTopics.CheckTopic in C#.
        CHECK_TOPIC = "memory.check"

        # The moment its collection names in the log.
        LOW_MEMORY = "the game running low on memory"

        # How many picture files and sized copies of its own the framework keeps while memory runs low.
        PICTURES_LEFT = 4

        # How many pictures the game's own cache keeps while memory runs low.
        GAME_PICTURES_LEFT = 20

        # The frames since the last check, which the first frame starts with.
        @frames = CHECK_FRAMES

        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "memory"

        # Checks the memory every CHECK_FRAMES, and collects and lets go of pictures while it runs
        # low. Called after every Graphics.update.
        def self.check
          @frames += 1
          return if @frames < CHECK_FRAMES

          @frames = 0
          bridge = Mod_Framework.bridge
          return unless bridge.has?(CHECK_TOPIC)

          reading = bridge.call(CHECK_TOPIC)
          trim(reading) if reading.is_a?(Hash) && reading["low"]
        end

        # Lets go of the pictures kept least long ago, never one that shows, and of the map's sprites
        # kept behind the menus, and collects.
        #
        # @param reading [Hash] The check's reading, see Mod_Framework.memory.
        def self.trim(reading)
          started = Time.now.to_f
          gone = UI.trim_pictures(PICTURES_LEFT) + GameMenus::PictureCache.forget(GAME_PICTURES_LEFT)
          InstantMenus.drop("the game ran low on memory")
          Collector.collect(LOW_MEMORY)
          after = Mod_Framework.memory
          log(format("the game ran low on memory, %d MB of address space free with %d MB used and %d MB private: let go of %d pictures and collected in %.0f ms, %s MB free now",
                     reading["free"], reading["used"], reading["private"], gone, (Time.now.to_f - started) * 1000.0, after ? after["free"].to_s : "?"))
        end
        private_class_method :trim
      end
    end

    # Once the game runs, the collector follows the map changes.
    Run.on_start("collector") { Mod_Framework::UI::Engine::Collector.install }
  end

  # The topic that reads the game's memory, MemoryTopics.ReadTopic in C#.
  MEMORY_TOPIC = "memory.read"

  # Reads the game's memory now: from the system's memory status on Windows, by walking the address
  # space under Wine, so a mod reads it at most every few seconds or at a screen change.
  #
  # @return [Hash{String => Integer}, nil] The megabytes of address space "used" and "free", and the
  #   "private" bytes; nil without the DLL and on JoiPlay.
  def self.memory
    bridge.has?(MEMORY_TOPIC) ? bridge.call(MEMORY_TOPIC) : nil
  end

  # The topic that lets the game's program use up to 4 GB from its next start,
  # GameExeTopics.LargeAddressTopic in C#.
  LARGE_ADDRESS_TOPIC = "game_exe.large_address"

  # Once the game runs on the PC, the DLL lets its program use up to 4 GB from the next start;
  # JoiPlay runs no Game.exe.
  Run.on_start("game exe 4 GB", :dll => true) do
    bridge = Mod_Framework.bridge
    bridge.call(LARGE_ADDRESS_TOPIC) if Mod_Framework.platform != Mod_Framework::JOIPLAY && bridge.has?(LARGE_ADDRESS_TOPIC)
  end
end
