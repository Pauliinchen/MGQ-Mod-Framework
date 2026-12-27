#----------------------------------------------------------------
#  map_walk.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Left a click on the map without a walk while the player has Click walk off
#                            - Took the mark away before a battle opens over the map
#                            - Marked the goal of a walk on a left click until it ends
#      Paulinchen  2026-12-02: Walked the leader on a left click on the free map, up to an event to act on it
#                            - Followed the hero's move_by_input through a wrap that makes no object per call
#      Paulinchen  2026-11-18: Planned walks across the edge of a looping map
#      Paulinchen  2026-11-16: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Game
      # Walks the hero along the shortest path to a tile of the current map, or up to a character on
      # it, with the game's own steps, so its speed, dash, followers, random battles and touch events
      # stay the game's. At a character the hero turns to it, and with act: :talk confirm is pressed
      # once, so the game talks, loots or boards as the player would. One walk at a time: a new one
      # ends the running one with :stop.
      #
      # @param target [Array<Integer>, Game_Character] A tile [x, y] of the current map, or a character
      #   on it, such as an event, a follower or a character a mod lists.
      # @param options [Hash] :act (:talk, or none to walk only).
      # @yieldparam how [Symbol] How the walk ended, once: :arrival, :input, :no_path, :interruption,
      #   :lost_target or :stop.
      # @return [Boolean] Whether the walk started, also when the hero already stands at the goal and
      #   it ended at once; false, logged and without a block, when it cannot start.
      def self.walk_to(target, options = {}, &block)
        Engine::MapWalk.start(target, options, block, Engine::Root.mod_file(caller))
      end

      # Tells whether a walk of walk_to runs.
      #
      # @return [Boolean] Whether one does.
      def self.walking?
        Engine::MapWalk.walking?
      end

      # Ends a running walk of walk_to with :stop.
      #
      # @return [Boolean] Whether a walk ran.
      def self.stop_walk
        Engine::MapWalk.stop
      end

      # Turns the walk on a left click on the free map off for a mod, or on again: the leader walks
      # on such a click while no mod holds it off, such as on a map of the mod's own.
      #
      # @param id [Symbol] Names the mod's hold in the log, such as :sample_minigame.
      # @param on [Boolean] False holds the click walk off, true lets it go.
      # @return [Boolean] Whether a click walks the leader now.
      def self.click_walk(id, on)
        Engine::MapWalk.click_walk(id, on)
      end
    end

    module Engine
      # The walks of UI::Game.walk_to: C# places a window of the map around the hero and the goal and
      # finds the path over it, and the hero takes it step by step through the game's own move_by_input while no
      # direction is held. A step the game refuses marks its tile blocked and plans again. A left
      # click on the free map that no mod took starts a walk too.
      module MapWalk
        # A walk: its target, whether that is a character, the act at the goal, the block, the mod,
        # its name in the log, the goal tiles, the target's tile they were made for, whether the goal
        # is the target's own tile, the directions left, the steps taken, the plans made again, the
        # tiles the game refused, the frame it started in and whether the last plan followed the
        # target.
        Walk = Struct.new(:target, :character, :act, :block, :mod, :name, :goals, :aim, :own_tile, :path, :steps, :plans,
                          :refused, :started, :followed)

        # Who the hooks are registered by.
        TAG = "Mod Framework map walk"

        # The topic that places a plan's window, WalkTopics.WindowTopic in C#.
        WINDOW_TOPIC = "game.walk_window"

        # The topic that finds the path, WalkTopics.PathTopic in C#.
        PATH_TOPIC = "game.walk_path"

        # The plans a walk makes again at most before it ends.
        MOST_PLANS = 8

        # The seconds of one frame; a plan that takes longer is logged once per map.
        SLOW = 0.016

        # The bit of each direction the hero may leave a tile by, as WalkTopics reads them.
        BITS = { 2 => 1, 4 => 2, 6 => 4, 8 => 8 }

        # The bit of a tile that holds what blocks the hero.
        BLOCKED = 16

        # The acts walk_to knows.
        ACTS = [nil, :talk]

        # The triggers the player starts an event by: the action button, the player's touch and the
        # event's touch.
        PLAYER_TRIGGERS = [0, 1, 2]

        # Who starts the walks of the map's clicks, in the log.
        CLICKER = "click walk"

        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "map walk"

        # The walk that runs, nil for none.
        @walk = nil

        # Whether the hero's move_by_input is hooked, which needs the game and the DLL.
        @hooked = false

        # The map a slow plan was logged on, nil before the first.
        @slow_on = nil

        # The ids of the mods that hold the click walk off.
        @click_off = []

        # The mark on the goal of the last click walk, nil once it no longer shows.
        @mark = nil

        # Starts a walk, see UI::Game.walk_to.
        #
        # @param target [Array<Integer>, Game_Character] The tile or the character.
        # @param options [Hash] :act.
        # @param block [Proc, nil] Hears how the walk ended.
        # @param mod [String] The file of the mod that called.
        # @return [Boolean] Whether it started.
        def self.start(target, options, block, mod)
          walk = Walk.new(target, !target.is_a?(Array), options[:act], block, Mods.name_of(mod) || mod)
          walk.name = "to #{describe(target)}"
          why = refusal(walk)
          path = nil
          unless why
            walk.goals, walk.own_tile = goals_of(walk)
            walk.aim = aim_of(walk)
            walk.refused = []
            walk.steps = walk.plans = 0
            path, why = plan(walk) unless at_goal?(walk, $game_player)
          end
          if why
            log("#{walk.mod} #{walk.name} refused: #{why}")
            return false
          end

          finish(:stop) if @walk
          walk.path = path || []
          walk.started = Key.frame
          @walk = walk
          mark(target) if mod == CLICKER && !walk.path.empty?
          log("#{walk.mod} #{walk.name}, #{count(walk.path.size, 'step')}#{walk.act ? ", act #{walk.act}" : ''}")
          arrive(walk, $game_player) if walk.path.empty?
          true
        end

        # Tells whether a walk runs.
        #
        # @return [Boolean] Whether one does.
        def self.walking?
          !@walk.nil?
        end

        # Ends the running walk with :stop.
        #
        # @return [Boolean] Whether a walk ran.
        def self.stop
          finish(:stop)
        end

        # Takes the hero's step of the frame while a walk runs, in place of the game's move_by_input,
        # which runs as before once a direction, confirm or cancel ends the walk.
        #
        # @param player [Game_Player] The hero.
        # @param original [Hooks::Original] Runs the game's move_by_input.
        # @return [Object] What the game's move_by_input answers, nil while the walk steps.
        def self.player_moves(player, original)
          walk = @walk
          return original.call unless walk

          if walk.started != Key.frame && pressed?
            finish(:input, "a press")
            return original.call
          end
          return original.call if watch(walk)
          return nil if player.moving? || !player.movable?

          advance(walk, player)
          nil
        rescue => e
          log_once([:step, e.class], "a step of a walk FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
          finish(:interruption, "a step failed")
          nil
        end

        # Ends the running walk with :input on a click on the map that no root or game window took,
        # unless the walk started in this frame, such as from that click. Called by MapClicks.
        def self.map_clicked
          finish(:input, "a click on the map") if @walk && @walk.started != Key.frame
        end

        # Walks the leader on a left click on the free map that no mod took: up to the event the
        # player can start drawn in front under the pointer, else one on the tile clicked, and acts
        # on it as confirm or a touch would; else up to an event that blocks that tile; else onto the
        # tile; nowhere while the player has Click walk off or a mod holds it off. Called by MapClicks.
        #
        # @param position [Array<Integer>] Where the pointer is.
        # @return [String] What the click did, for the map click's log line.
        def self.click(position)
          return "pressed nothing, Click walk is off" unless Mouse.on?(:click_walk)
          return "pressed nothing, the click walk is off for #{@click_off.join(', ')}" unless @click_off.empty?

          tile = MapHover.pointer_tile
          return "pressed nothing, the pointer is on no tile" unless tile

          target, act = click_target(position, tile)
          walked = start(target, { :act => act }, nil, CLICKER)
          "#{walked ? 'walks' : 'pressed nothing, no walk'} to #{describe(target)}"
        rescue => e
          log_once([:click, e.class], "a click walk FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
          "pressed nothing, the click walk failed"
        end

        # Holds the click walk off for a mod or lets it go, see UI::Game.click_walk.
        #
        # @param id [Symbol] The mod's hold.
        # @param on [Boolean] False holds it off, true lets it go.
        # @return [Boolean] Whether a click walks the leader now.
        def self.click_walk(id, on)
          held = @click_off.include?(id)
          if on && held
            @click_off.delete(id)
            log("#{id} lets the click walk go")
          elsif !on && !held
            @click_off << id
            log("#{id} holds the click walk off")
          end
          @click_off.empty?
        end

        # Ends the running walk once the map is no longer free, also in another scene where the hero
        # takes no steps, and moves its mark on. Called before every frame is drawn.
        def self.frame
          watch(@walk) if @walk
          follow_mark if @mark
        rescue => e
          log_once([:frame, e.class], "following a walk FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
          finish(:interruption, "following it failed")
        end

        # Frees the mark as the scene ends, before the game takes the picture of the map a menu or a battle
        # opens over.
        def self.scene_ends
          drop_mark
        end

        # Ends the running walk as F12 starts the game anew.
        def self.reset
          finish(:interruption, "F12")
          drop_mark
          @slow_on = nil
        end

        # Hooks the hero's move_by_input and the scene's end, once the game runs with the DLL.
        def self.install
          return unless defined?(::Game_Player) && ::Game_Player.method_defined?(:move_by_input)

          Hooks.around(::Game_Player, :move_by_input, TAG, nil, :lend => true) { |player, _args, original| Mod_Framework::UI::Engine::MapWalk.player_moves(player, original) }
          Hooks.before(::Scene_Base, :pre_terminate, TAG) { Mod_Framework::UI::Engine::MapWalk.scene_ends } if defined?(::Scene_Base)
          @hooked = true
        end

        # Marks the goal of a click walk, in place of the mark that shows.
        #
        # @param target [Array<Integer>, Game_Character] The tile or the character.
        def self.mark(target)
          drop_mark
          @mark = GoalMark.new(target)
          @mark.show
        rescue => e
          mark_failed(e)
        end
        private_class_method :mark

        # Moves the mark on by a frame and forgets it once it no longer shows.
        def self.follow_mark
          @mark = nil unless @mark.frame
        rescue => e
          mark_failed(e)
        end
        private_class_method :follow_mark

        # Logs a mark that failed, once per error, and frees it; the walk goes on.
        #
        # @param error [StandardError] The error.
        def self.mark_failed(error)
          log_once([:mark, error.class], "marking a goal FAILED: #{Logging.failure(error)} at #{Array(error.backtrace).first}")
          drop_mark
        end
        private_class_method :mark_failed

        # Frees the mark at once.
        def self.drop_mark
          mark = @mark
          @mark = nil
          mark.free if mark
        end
        private_class_method :drop_mark

        # Tells why a walk cannot start.
        #
        # @param walk [Walk] The walk.
        # @return [String, nil] Why, nil when it can.
        def self.refusal(walk)
          target = walk.target
          return "its act: is #{walk.act.inspect}, not :talk" unless ACTS.include?(walk.act)
          return "the framework's DLL does not find paths here" unless @hooked && Mod_Framework.bridge.has?(PATH_TOPIC)

          free = Game.map_free_reason
          return "the map is not free (#{free})" if free
          return "a window of the framework holds the game's buttons" if Capture.on?
          return "the target is no tile [x, y] and no map character" unless walk.character ? character?(target) : tile?(target)
          return "the tile is not on the map" unless walk.character || $game_map.valid?(target[0], target[1])
          return "the target is the hero itself" if target.equal?($game_player)

          gone = walk.character ? gone(target) : nil
          gone ? "the target #{gone}" : nil
        end
        private_class_method :refusal

        # Tells the tiles the hero may stand on to reach the target: a tile itself; next to a
        # character on any side, or two tiles away across a counter, as the game's talk reaches it;
        # an event below or above the hero only on its own tile, where the game's talk starts it.
        #
        # @param walk [Walk] The walk.
        # @return [Array] The goal tiles, each [x, y], and whether the goal is the target's own tile.
        def self.goals_of(walk)
          target = walk.target
          return [[[target[0], target[1]]], false] unless walk.character
          return [[[target.x, target.y]], true] if event?(target) && !target.normal_priority?

          goals = []
          BITS.each_key do |direction|
            x = $game_map.round_x_with_direction(target.x, direction)
            y = $game_map.round_y_with_direction(target.y, direction)
            goals << [x, y]
            goals << [$game_map.round_x_with_direction(x, direction), $game_map.round_y_with_direction(y, direction)] if $game_map.counter?(x, y)
          end
          [goals, false]
        end
        private_class_method :goals_of

        # Plans the path from the hero's tile to the nearest goal it can stand on.
        #
        # @param walk [Walk] The walk.
        # @return [Array] The directions, nil for none, and why there are none.
        def self.plan(walk)
          map = $game_map
          area = Mod_Framework.bridge.call(WINDOW_TOPIC, [map.width, map.height, map.loop_horizontal?, map.loop_vertical?,
                                                          [$game_player.x, $game_player.y], walk.goals])
          return [nil, area] if area.is_a?(String)

          left, top, width, height, start, goals = area
          started = Time.now
          tiles = window(left, top, width, height, walk.refused)
          goals = goals.select { |x, y| standable?(tiles[y * width + x]) }
          return [nil, "no tile to stand on at the goal"] if goals.empty?

          path = Mod_Framework.bridge.call(PATH_TOPIC, [width, height, tiles.pack("C*"), start, goals])
          note_slow(Time.now - started, width, height)
          path.is_a?(Array) ? [path, nil] : [nil, "no path (#{width} x #{height} tiles searched)"]
        end
        private_class_method :plan

        # Reads a window of the map for a plan, wrapped where the map loops: for each tile, row by row,
        # the bits of the directions the hero's own map_passable? lets it leave by (vehicles
        # included), and BLOCKED where an event blocks the hero or the game refused a step of this walk.
        #
        # @param left [Integer] The window's left tile.
        # @param top [Integer] Its top tile.
        # @param width [Integer] Its width in tiles.
        # @param height [Integer] Its height in tiles.
        # @param refused [Array<Array<Integer>>] The tiles the game refused.
        # @return [Array<Integer>] One byte a tile.
        def self.window(left, top, width, height, refused)
          player = $game_player
          blocking = {}
          $game_map.events.each_value { |event| blocking[[event.x, event.y]] = true if blocks?(event) }
          refused.each { |tile| blocking[tile] = true }
          tiles = []
          height.times do |row|
            y = $game_map.round_y(top + row)
            width.times do |column|
              x = $game_map.round_x(left + column)
              tiles << tile_bits(player, x, y, blocking)
            end
          end
          tiles
        end
        private_class_method :window

        # Tells whether an event blocks the hero's way: one at its level that it cannot walk through.
        #
        # @param event [Game_Event] The event.
        # @return [Boolean] Whether it does.
        def self.blocks?(event)
          !event.through && event.normal_priority?
        end
        private_class_method :blocks?

        # Tells what a left click walks to: the event the player can start drawn in front under the
        # pointer, else one on the tile, each with :talk; else an event that blocks the tile; else
        # the tile.
        #
        # @param position [Array<Integer>] Where the pointer is.
        # @param tile [Array<Integer>] The tile under the pointer.
        # @return [Array] The target and its act, nil to walk only.
        def self.click_target(position, tile)
          startable = $game_map.events.values.select { |event| startable?(event) }
          picked = MapClicks.pick(position, startable.map { |event| [nil, event] })
          return [picked[1], :talk] if picked

          here = $game_map.events_xy(tile[0], tile[1])
          event = here.find { |candidate| startable?(candidate) }
          return [event, :talk] if event

          event = here.find { |candidate| blocks?(candidate) }
          [event || tile, nil]
        end
        private_class_method :click_target

        # Tells whether the player can start an event, by the game's own rules of its start: a
        # trigger of PLAYER_TRIGGERS and commands to run.
        #
        # @param event [Game_Event] The event.
        # @return [Boolean] Whether the player can.
        def self.startable?(event)
          !event.empty? && event.trigger_in?(PLAYER_TRIGGERS)
        end
        private_class_method :startable?

        # Tells the byte of one tile of a plan's window.
        #
        # @param player [Game_Player] The hero.
        # @param x [Integer] The tile's x.
        # @param y [Integer] The tile's y.
        # @param blocking [Hash] The tiles that block, each [x, y] => true.
        # @return [Integer] The byte.
        def self.tile_bits(player, x, y, blocking)
          return 0 unless $game_map.valid?(x, y)

          bits = blocking[[x, y]] ? BLOCKED : 0
          BITS.each { |direction, bit| bits |= bit if player.map_passable?(x, y, direction) }
          bits
        end
        private_class_method :tile_bits

        # Tells whether the hero can stand on a tile of a plan's window.
        #
        # @param bits [Integer, nil] The tile's byte, nil outside the window.
        # @return [Boolean] Whether it can.
        def self.standable?(bits)
          (bits.to_i & BLOCKED).zero? && (bits.to_i & 15).nonzero? ? true : false
        end
        private_class_method :standable?

        # Logs a plan that took longer than a frame, once per map.
        #
        # @param seconds [Float] What it took.
        # @param width [Integer] Its window's width.
        # @param height [Integer] Its window's height.
        def self.note_slow(seconds, width, height)
          return if seconds < SLOW || @slow_on == $game_map.map_id

          @slow_on = $game_map.map_id
          log("a plan of #{width} x #{height} tiles took #{(seconds * 1000).round} ms on map #{@slow_on}")
        end
        private_class_method :note_slow

        # Ends the walk when the target is gone or started by itself, or when the map is no longer
        # free.
        #
        # @param walk [Walk] The walk.
        # @return [Boolean] Whether it ended.
        def self.watch(walk)
          return finish(:arrival, "it started by itself") if walk.character && started_itself?(walk.target)

          why = Game.map_free_reason
          why ||= "a window of the framework holds the game's buttons" if Capture.on?
          return finish(:interruption, why) if why

          gone = walk.character ? gone(walk.target) : nil
          gone ? finish(:lost_target, "it #{gone}") : false
        end
        private_class_method :watch

        # Takes the walk on while the hero stands still: plans again toward a character that moved,
        # arrives on a goal, else takes the next step.
        #
        # @param walk [Walk] The walk.
        # @param player [Game_Player] The hero.
        def self.advance(walk, player)
          if walk.character && aim_of(walk) != walk.aim
            walk.aim = aim_of(walk)
            walk.goals, walk.own_tile = goals_of(walk)
            return unless replan(walk, true)
          end
          return arrive(walk, player) if at_goal?(walk, player)
          return if walk.path.empty? && !replan(walk, false)

          step(walk, player)
        end
        private_class_method :advance

        # Takes the next step with the game's own move_straight; a step the game refuses marks its
        # tile blocked and plans again.
        #
        # @param walk [Walk] The walk.
        # @param player [Game_Player] The hero.
        def self.step(walk, player)
          direction = walk.path.first
          x = player.x
          y = player.y
          player.move_straight(direction)
          if player.x != x || player.y != y
            walk.path.shift
            walk.steps += 1
          else
            walk.refused << [$game_map.round_x_with_direction(x, direction), $game_map.round_y_with_direction(y, direction)]
            replan(walk, false)
          end
        end
        private_class_method :step

        # Plans the walk again from the hero's tile, up to MOST_PLANS times.
        #
        # @param walk [Walk] The walk.
        # @param followed [Boolean] Whether the target moved.
        # @return [Boolean] Whether a path was found; else the walk ended.
        def self.replan(walk, followed)
          if walk.plans >= MOST_PLANS
            finish(followed || walk.followed ? :lost_target : :no_path, "#{MOST_PLANS} new plans were not enough")
            return false
          end

          walk.plans += 1
          walk.followed = followed
          path, why = plan(walk)
          unless path
            finish(:no_path, why)
            return false
          end

          walk.path = path
          true
        end
        private_class_method :replan

        # Ends the walk on a goal: the hero turns to a character beside it and, with act: :talk,
        # confirm is pressed once.
        #
        # @param walk [Walk] The walk.
        # @param player [Game_Player] The hero.
        def self.arrive(walk, player)
          player.turn_toward_character(walk.target) if walk.character && !walk.own_tile
          talk = walk.act == :talk
          Buttons.press(:C) if talk
          finish(:arrival, nil, talk)
        end
        private_class_method :arrive

        # Ends the running walk, logged, lets its mark go and tells its block how.
        #
        # @param how [Symbol] How it ended.
        # @param why [String, nil] What ended it, for the log.
        # @param pressed [Boolean] Whether confirm was pressed.
        # @return [Boolean] Whether a walk ran.
        def self.finish(how, why = nil, pressed = false)
          walk = @walk
          return false unless walk

          @walk = nil
          @mark.leave if @mark
          log("#{walk.name} ended: #{how}#{why ? " (#{why})" : ''} after #{count(walk.steps, 'step')}, #{count(walk.plans, 'new plan')}#{pressed ? ', pressed C' : ''}")
          tell(walk, how)
          true
        end
        private_class_method :finish

        # Runs a walk's block with how it ended; one that fails is logged once per mod.
        #
        # @param walk [Walk] The walk.
        # @param how [Symbol] How it ended.
        def self.tell(walk, how)
          walk.block.call(how) if walk.block
        rescue => e
          log_once([:failed, walk.mod], "#{walk.mod} FAILED as its walk ended: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
        end
        private_class_method :tell

        # Tells whether a direction, confirm or cancel was pressed in this frame, read through the
        # game's Input, so both layouts and every bound key count.
        #
        # @return [Boolean] Whether one was.
        def self.pressed?
          Input.dir4 > 0 || Input.trigger?(:C) || Input.trigger?(:B)
        end
        private_class_method :pressed?

        # Tells whether the hero stands on a goal.
        #
        # @param walk [Walk] The walk.
        # @param player [Game_Player] The hero.
        # @return [Boolean] Whether it does.
        def self.at_goal?(walk, player)
          walk.goals.include?([player.x, player.y])
        end
        private_class_method :at_goal?

        # Tells the tile of a character target, which a new plan follows when it changes.
        #
        # @param walk [Walk] The walk.
        # @return [Array<Integer>, nil] The tile, nil for a tile target.
        def self.aim_of(walk)
          walk.character ? [walk.target.x, walk.target.y] : nil
        end
        private_class_method :aim_of

        # Tells whether an event target started by itself, as a touch event does when the hero
        # bumps into it or steps on it.
        #
        # @param target [Game_Character] The target.
        # @return [Boolean] Whether it did.
        def self.started_itself?(target)
          return false unless event?(target)
          return true if target.starting

          interpreter = $game_map.interpreter
          interpreter.running? && interpreter.respond_to?(:event_id) && interpreter.event_id == target.id
        end
        private_class_method :started_itself?

        # Tells why a character target can no longer be walked to.
        #
        # @param target [Game_Character] The target.
        # @return [String, nil] Why, such as "was erased"; nil while it can.
        def self.gone(target)
          return "is not on this map" unless MapClicks.on_this_map?(target)
          return "was erased" if target.instance_variable_get(:@erased)
          return "is see-through" if target.transparent

          nil
        end
        private_class_method :gone

        # Tells whether a target is a tile [x, y].
        #
        # @param target [Object] The target.
        # @return [Boolean] Whether it is.
        def self.tile?(target)
          target.size == 2 && target.all? { |place| place.is_a?(Integer) }
        end
        private_class_method :tile?

        # Tells whether a target is a map character.
        #
        # @param target [Object] The target.
        # @return [Boolean] Whether it is.
        def self.character?(target)
          [:x, :y, :screen_x, :move_straight].all? { |method| target.respond_to?(method) }
        end
        private_class_method :character?

        # Tells whether a character is an event of the map.
        #
        # @param character [Game_Character] The character.
        # @return [Boolean] Whether it is.
        def self.event?(character)
          defined?(::Game_Event) && character.is_a?(::Game_Event) ? true : false
        end
        private_class_method :event?

        # Names a target for the log.
        #
        # @param target [Object] The target.
        # @return [String] Such as "event 12 at (14, 9)" or "(12, 8)".
        def self.describe(target)
          return "(#{target[0]}, #{target[1]})" if target.is_a?(Array)
          return target.inspect unless character?(target)

          event?(target) ? "event #{target.id} at (#{target.x}, #{target.y})" : "#{target.class} at (#{target.x}, #{target.y})"
        end
        private_class_method :describe

        # Counts something for the log.
        #
        # @param number [Integer] How many.
        # @param word [String] What, such as "step".
        # @return [String] Such as "1 step" or "7 steps".
        def self.count(number, word)
          "#{number} #{word}#{number == 1 ? '' : 's'}"
        end
        private_class_method :count

        Tree.before_draw("map walk") { Mod_Framework::UI::Engine::MapWalk.frame }
        Run.on_start("map walk", :dll => true) { Mod_Framework::UI::Engine::MapWalk.install }
        Run.on_reset("map walk") { Mod_Framework::UI::Engine::MapWalk.reset }
      end
    end
  end
end
