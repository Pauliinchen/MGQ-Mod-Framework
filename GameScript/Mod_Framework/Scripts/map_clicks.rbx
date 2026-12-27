#----------------------------------------------------------------
#  map_clicks.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Moved the cursor over the pictures of a scene to a cell only for a click on it
#                            - Left the second click of a double click to the message or scene that took the first
#      Paulinchen  2026-12-26: Left the open gift list and extended choices alone on a click outside them, as the other choices
#      Paulinchen  2026-12-11: Asked Game.character? whether a listed value is a map character
#      Paulinchen  2026-12-02: Read the side of a map tile from the framework's tilemap
#                            - Walked the leader on a left click on the free map that no mod took
#      Paulinchen  2026-11-20: Told whether a scene is of a class click_scene kept, for the screen frame that leaves it alone
#      Paulinchen  2026-11-19: Let the pointer work a cursor the game moves over pictures of its scene, such as the poker's cards
#                            - Found a game window under a click on the part that draws it, where a part of the framework draws it
#                            - Pressed confirm for a click and cancel for a right click on a scene click_scene names
#      Paulinchen  2026-11-18: Took clicks on map characters at the map's zoom and game windows in their screen's pixels
#      Paulinchen  2026-11-16: Ended a walk of walk_to on a click on the map
#                            - Left a left click on the map, free or busy, without a confirm
#                            - Left a click that closes a root of the framework outside it to that root
#                            - Let a registration take right clicks on its characters and left clicks beside them
#                            - Told a mod whether a window of the framework holds the game's buttons
#      Paulinchen  2026-11-15: Let a registration take clicks, talk, the pointer's hover or a few of them
#                            - Let a registration take every event of the map that has a sprite with :events
#                            - Asked C# for the character in front only when the pointer lies on a frame
#                            - Sent the frames of the characters in whole pixels, as the bridge takes them
#                            - Let a game window that draws nothing, such as the faded map name, leave its clicks to the map
#      Paulinchen  2026-11-14: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Game
      # Lets a mod take clicks, talk and the pointer's hover on characters of the map it lists, such
      # as the characters of other players: a left click on a listed character's drawn sprite runs
      # the block with :click and presses nothing; confirm on a free map, once the game's own check
      # of the tile ahead started no event, runs it with :talk for the first listed character on the
      # tile the hero faces; the pointer coming onto a listed character runs it with :hover and
      # going with :leave, while a click there would reach it. A right click on a listed character
      # runs it with :right_click and presses nothing; a left click on the free map that hit none of
      # its listed characters runs it with nil and :miss; a left click on the map itself presses
      # nothing and walks the leader there, see walk_to.
      # Registering an id again replaces it.
      #
      # A registration without :right_click leaves the right click to the game's cancel, which
      # opens its menu, as on any spot of the map.
      #
      # @param id [Symbol] Names the registration in the log, such as :sample_party_view.
      # @param options [Hash] :characters (:events for every event of the current map that has a
      #   sprite, or a lambda answering the Game_Characters of the current map it takes, asked at
      #   each click and each talk, and while it takes :hover as the pointer moves or the map
      #   scrolls and every few frames, so it must be cheap), :takes (what it takes: :click, :talk,
      #   :hover, :right_click and :miss; [:click, :talk] by default; without :click a click on its
      #   characters goes on as if the registration were not there).
      # @yieldparam character [Game_Character, nil] The character hit, talked to, hovered or left;
      #   nil for :miss.
      # @yieldparam how [Symbol] :click, :talk, :hover, :leave, :right_click or :miss.
      # @return [Boolean] Whether it was registered; one without :characters or a block, or with a
      #   :takes it does not know, is refused.
      def self.on_character(id, options = {}, &block)
        Engine::MapClicks.register(id, options, block, Engine::Root.mod_file(caller))
      end

      # Has a click on a scene of a class press confirm once and a right click cancel once, for a
      # scene that shows no window and reads the game's keys itself, such as the game's CG viewers.
      #
      # @param scene_class [Class] The scene's class; a scene built on it is not meant.
      def self.click_scene(scene_class)
        Engine::MapClicks.click_scene(scene_class)
      end

      # Lets the pointer work a cursor the game moves over pictures of its scene, such as the
      # poker's cards: a click on a cell presses the game's step buttons until the scene's cursor
      # is on it and then confirm, and a right click anywhere presses cancel, while the cells take
      # the pointer; for pictures without a cursor, such as a slot machine, a click
      # on a cell presses confirm at once. Registering an id again replaces it.
      #
      # @param id [Symbol] Names the cells in the log, such as :poker_cards.
      # @param options [Hash] :cells (a lambda answering each cell's [x, y, width, height] in the
      #   pixels of the scene's pictures, in the order the cursor steps through them, or nil while
      #   they take no pointer; asked every frame, so it must be cheap), :index (a lambda answering
      #   the cell the cursor is on; none for pictures without a cursor), :steps (the buttons that
      #   step the cursor back and on, [:LEFT, :RIGHT] by default), :reader ([class, method], the
      #   game's method right before which the scene reads the keys, such as the cards' update; the
      #   buttons are pressed there, so a scene that reads Input anew in between still sees them).
      # @return [Boolean] Whether they were registered; cells without an id or :cells are refused.
      def self.art_cells(id, options = {})
        Engine::MapClicks.art_cells(id, options)
      end

      # Tells whether a window of the framework holds the game's buttons, such as an open window, a
      # dialog or a wheel, which the map's clicks and talk wait for; for a mod's own click on the
      # map that follows the same rule.
      #
      # @return [Boolean] Whether one does.
      def self.buttons_held?
        Engine::Capture.on?
      end
    end

    module Engine
      # The mouse on the map and on the game's messages, in both layouts: a click on a framework
      # root or a game window stays theirs; art cells a mod registered that take the pointer work
      # the scene's cursor first; while a root holds the game's buttons nothing more
      # happens; while a message shows a left click anywhere presses confirm and a right click
      # cancel, but nothing while the game asks with its choices, number or item; on a scene
      # click_scene names a left click presses confirm and a right click cancel; on a free map a
      # left or right click on a character a mod listed for it goes to that mod; else on the map,
      # free or busy, a right click presses cancel and a left click nothing, which on the free map
      # walks the leader (MapWalk.click); then a left click on the free map tells its miss to every
      # mod none of whose characters it hit.
      module MapClicks
        # A mod's registration: its id, the lambda listing its characters, its block, the mod's file,
        # whether its block failed once, what it takes, and the map its hover is off on after a
        # failure there.
        Registration = Struct.new(:id, :characters, :block, :mod, :failed, :takes, :off_map)

        # What a registration takes unless it names it, and what it may name.
        TAKES = [:click, :talk]
        TAKES_ALL = [:click, :talk, :hover, :right_click, :miss]

        # What a registration takes for each mouse button on one of its characters.
        CLICK_TAKES = { :left => :click, :right => :right_click }

        # Who the hooks are registered by.
        TAG = "Mod Framework map clicks"

        # The topic that picks the character under the pointer, CharacterTopics.HitTopic in C#.
        HIT_TOPIC = "game.character_hit"

        # The registrations by id, in the order they were made.
        @registrations = {}

        # The registrations that take :hover, kept as they register, so an idle frame makes nothing.
        @hovering = []

        # The frame of Key.frame whose clicks were followed, nil before the first.
        @followed = nil

        # The misses per registration on @missed_on, by id.
        @misses = {}

        # The scenes a click presses confirm on and a right click cancel, by class (click_scene).
        @click_scenes = []

        # A registration of art cells (UI::Game.art_cells): its id, its lambdas of the cells and the
        # cursor's cell, its step buttons, the cell clicked, which the cursor is on its way to, and
        # the buttons it presses as the scene reads the keys, nil without a reader.
        Cells = Struct.new(:id, :cells, :index, :steps, :aim, :pending)

        # The step buttons of art cells that name none: back and on.
        CELL_STEPS = [:LEFT, :RIGHT]

        # The art cells by id, in the order they were registered.
        @art = {}

        # The map whose misses are counted, nil before the first.
        @missed_on = nil

        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "map characters"

        # Keeps a mod's registration of map characters.
        #
        # @param id [Symbol] The registration's name.
        # @param options [Hash] :characters and :takes, see UI::Game.on_character.
        # @param block [Proc] Takes a click, a talk, a hover or a leave.
        # @param mod [String] The file of the mod that registered.
        # @return [Boolean] Whether it was kept.
        def self.register(id, options, block, mod)
          characters = options[:characters]
          takes = options.key?(:takes) ? Array(options[:takes]) : TAKES
          why = if !id.is_a?(Symbol) || !(characters == :events || characters.respond_to?(:call)) || block.nil? then "it needs a Symbol, :characters and a block"
                elsif takes.empty? || !(takes - TAKES_ALL).empty? then "its :takes names #{takes.inspect}, not some of #{TAKES_ALL.inspect}"
                end
          if why
            log("#{id.inspect} of #{mod} refused: #{why}")
            return false
          end

          again = @registrations.key?(id)
          @registrations[id] = Registration.new(id, characters, block, mod, false, takes, nil)
          @hovering = taking(:hover)
          log("#{id} #{again ? 're-registered' : 'registered'} by #{Mods.name_of(mod) || mod}, taking #{takes.join(', ')}")
          true
        end

        # Keeps a scene class a click presses confirm on and a right click cancel.
        #
        # @param scene_class [Class] The scene's class.
        # @return [Boolean] Whether it was kept; anything but a class is refused.
        def self.click_scene(scene_class)
          unless scene_class.is_a?(Class)
            log("click_scene refused #{scene_class.inspect}: it needs a scene's class")
            return false
          end

          @click_scenes << scene_class unless @click_scenes.include?(scene_class)
          log("a click on #{scene_class} presses confirm, a right click cancel")
          true
        end

        # Keeps art cells, see UI::Game.art_cells.
        #
        # @param id [Symbol] The cells' name.
        # @param options [Hash] :cells, :index and :steps.
        # @return [Boolean] Whether they were kept.
        def self.art_cells(id, options)
          unless id.is_a?(Symbol) && options[:cells].respond_to?(:call)
            log("art cells #{id.inspect} refused: they need a Symbol and :cells")
            return false
          end

          klass, name = options[:reader]
          @art[id] = Cells.new(id, options[:cells], options[:index], options[:steps] || CELL_STEPS, nil, klass ? [] : nil)
          Hooks.before(klass, name, "#{TAG} #{id}") { |*_args| Mod_Framework::UI::Engine::MapClicks.cells_read(id) } if klass
          log("art cells #{id} #{options[:index] ? 'move the cursor to the cell clicked' : 'take a click as confirm'}#{klass ? ", pressed as #{klass}##{name} reads the keys" : ''}")
          true
        end

        # Presses the buttons the pointer pressed on art cells in this frame, as the scene reads
        # the keys.
        #
        # @param id [Symbol] The cells' name.
        def self.cells_read(id)
          cells = @art[id]
          return unless cells && cells.pending && !cells.pending.empty?

          cells.pending.each { |button| Buttons.press(button) }
          cells.pending.clear
        end

        # Presses a game button for art cells: at once, or as the scene reads the keys where the
        # cells name a reader.
        #
        # @param cells [Cells] The registration.
        # @param button [Symbol] The game's button.
        def self.cell_button(cells, button)
          cells.pending ? cells.pending << button : Buttons.press(button)
        end
        private_class_method :cell_button

        # Has the pointer work the art cells that take it now, once a frame: steps the cursor to the
        # cell clicked and presses confirm once it is there, and cancel for a right click anywhere.
        #
        # @param position [Array<Integer>] The pointer, in the game's pixels.
        # @return [Boolean] Whether they took the frame's click.
        def self.follow_cells(position)
          @art.each_value do |cells|
            boxes = cells.cells.call
            next cells.aim = nil unless boxes

            return true if work_cells(cells, boxes, scene_point(position))
          end
          false
        rescue => e
          log_once([:cells, e.class], "the pointer on art cells FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
          false
        end
        private_class_method :follow_cells

        # Works one registration's cells for the pointer.
        #
        # @param cells [Cells] The registration.
        # @param boxes [Array<Array<Integer>>] Its cells now, each [x, y, width, height].
        # @param point [Array<Integer>] The pointer, in the pixels of the scene's pictures.
        # @return [Boolean] Whether it took the frame's click.
        def self.work_cells(cells, boxes, point)
          at = boxes.index { |x, y, width, height| point[0] >= x && point[1] >= y && point[0] < x + width && point[1] < y + height }
          index = cells.index ? cells.index.call : nil
          if Mouse.right_clicked?
            cells.aim = nil
            return cell_press(cells, :B, "right click")
          end
          if at && Mouse.click_for?(index ? nil : cells)
            return cell_press(cells, :C, "click on cell #{at}") if index.nil? || index == at

            cells.aim = at
            step_cells(cells, index)
            return true
          end
          step_cells(cells, index) if cells.aim && index
          false
        end
        private_class_method :work_cells

        # Presses a step button toward the cell clicked, or confirm once the cursor is on it.
        #
        # @param cells [Cells] The registration.
        # @param index [Integer, nil] The cursor's cell.
        def self.step_cells(cells, index)
          return cells.aim = nil if index.nil?

          if index == cells.aim
            cell_press(cells, :C, "click on cell #{index}")
            cells.aim = nil
          else
            cell_button(cells, cells.steps[cells.aim > index ? 1 : 0])
            log_once([:cells_step, cells.id], "a click steps the cursor of #{cells.id} to its cell")
          end
        end
        private_class_method :step_cells

        # Presses a game button for art cells, logged.
        #
        # @param cells [Cells] The registration.
        # @param button [Symbol] The game's button.
        # @param what [String] What the pointer did, for the log.
        # @return [Boolean] True, the click taken.
        def self.cell_press(cells, button, what)
          cell_button(cells, button)
          Log.write("art cells #{cells.id}: #{what} pressed #{button}")
          true
        end
        private_class_method :cell_press

        # Turns a point of the game's pixels into the pixels of the scene's pictures, which lie in
        # the scene's space at the share it opened at.
        #
        # @param position [Array<Integer>] The point.
        # @return [Array<Integer>] The point in the scene's pixels.
        def self.scene_point(position)
          from = Screen::Layer.space_share
          share = Screen::Layer.screen_share
          from == share ? position : Screen::Layer.shared(position, from, share)
        end
        private_class_method :scene_point

        # Lists the registrations that take something.
        #
        # @param what [Symbol] One of TAKES_ALL.
        # @return [Array<Registration>] The registrations, in the order they were made.
        def self.taking(what)
          @registrations.values.select { |registration| registration.takes.include?(what) }
        end

        # Lists the registrations that take :hover, the same list until one registers.
        #
        # @return [Array<Registration>] The registrations, in the order they were made.
        def self.hovering
          @hovering
        end

        # Picks the listed character drawn in front under a point, as a click hits it: C# is asked
        # only when the point lies on the frame of one.
        #
        # @param position [Array<Integer>] The point.
        # @param listed [Array<Array>] Each [registration, character].
        # @return [Array, nil] The [registration, character] picked, nil for none.
        def self.pick(position, listed)
          return MapZoom.in_world_at(position) { |world| pick(world, listed) } if MapZoom.zoomed? && !Screen::Layer.world?

          x, y = position
          under = []
          frames = []
          listed.each_with_index do |(_registration, character), place|
            frame = frame_of(character)
            next unless frame && x >= frame[0] && x < frame[2] && y >= frame[1] && y < frame[3]

            under << place
            frames << frame
          end
          return nil if under.empty?

          picked = Mod_Framework.bridge.call(HIT_TOPIC, [x, y, frames])
          picked.is_a?(Integer) && under[picked] ? listed[under[picked]] : nil
        end

        # Follows the frame's clicks once, right after the tick read the mouse. Called after every
        # Input.update.
        def self.follow
          return Screen::Layer.in_space(false) { follow } if Screen::Layer.ui?
          return if @followed == Key.frame

          @followed = Key.frame
          unless @art.empty?
            @art.each_value { |cells| cells.pending.clear if cells.pending }
            position = GameMouse.free? ? Mouse.position : nil
            return if position && follow_cells(position)
          end
          left = Mouse.clicked?
          right = Mouse.right_clicked?
          return unless (left || right) && GameMouse.free? && !Tree.click_closes?

          position = Mouse.position
          return unless position && !game_window_at?(position) && (!left || Mouse.click_for?(clicked))

          click(left ? :left : :right, position)
        rescue => e
          log_once([:follow, e.class], "a click on the map or a message FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
        end

        # Tells what a click beside every root and game window works: the message window while a message
        # shows, else the scene.
        #
        # @return [Object, nil] It, nil without a scene.
        def self.clicked
          scene = Game.current_scene
          (message_shows? && scene.instance_variable_get(:@message_window)) || scene
        end
        private_class_method :clicked

        # Runs the game's check of the tile ahead, and the talk of a listed character on the tile the
        # hero faces when it started nothing.
        #
        # @param player [Game_Player] The hero.
        # @param original [Hooks::Original] Runs the game's check.
        # @return [Object] What the check answers, true once a listed character was talked to.
        def self.check_action(player, original)
          started = original.call
          return started if started || @registrations.empty? || !Game.map_free? || Capture.on?

          talk(player) || started
        end

        # Hooks the frame, the scene's end and the hero's check, once the game runs with the DLL.
        def self.start
          Hooks.outermost(::Input.singleton_class, :update, :after, TAG) { Mod_Framework::UI::Engine::MapClicks.follow }
          Hooks.before(::Scene_Base, :terminate, TAG) { Mod_Framework::UI::Engine::MapClicks.log_misses } if defined?(::Scene_Base)
          return unless defined?(::Game_Player) && ::Game_Player.method_defined?(:check_action_event)

          Hooks.around(::Game_Player, :check_action_event, TAG) { |player, _args, original| Mod_Framework::UI::Engine::MapClicks.check_action(player, original) }
        end

        # Takes a click that no root and no game window took.
        #
        # @param button [Symbol] :left or :right.
        # @param position [Array<Integer>] Where the pointer is.
        def self.click(button, position)
          if message_shows?
            return if asking? && button == :left

            return press(button, position, "message click")
          end
          return press(button, position, "scene click") if click_scene?
          return unless map_scene?

          MapWalk.map_clicked
          free = Game.map_free?
          taker = free ? hit(button, position) : nil
          if taker.nil? && button == :left
            Log.write("map click: left at (#{position[0]}, #{position[1]}) #{free ? MapWalk.click(position) : 'pressed nothing'}")
          elsif taker.nil?
            press(button, position, "map click")
          end
          miss(taker, position) if free && button == :left
        end
        private_class_method :click

        # Presses confirm for a left click and cancel for a right click, once, logged.
        #
        # @param button [Symbol] :left or :right.
        # @param position [Array<Integer>] Where the pointer is.
        # @param what [String] What was clicked, for the log.
        def self.press(button, position, what)
          game_button = button == :left ? :C : :B
          Buttons.press(game_button)
          Log.write("#{what}: #{button} at (#{position[0]}, #{position[1]}) pressed #{game_button}")
        end
        private_class_method :press

        # Hands a click on a listed character to its registration that takes that button.
        #
        # @param button [Symbol] :left or :right.
        # @param position [Array<Integer>] Where the pointer is.
        # @return [Registration, nil] The registration that took it, nil for none.
        def self.hit(button, position)
          how = CLICK_TAKES[button]
          found = pick(position, listed_characters(taking(how)))
          return nil unless found

          registration, character = found
          Log.write("map click: #{button} at (#{position[0]}, #{position[1]}) taken by #{registration.id} (#{describe(character)})")
          run(registration, character, how)
          registration
        end
        private_class_method :hit

        # Tells a left click on the free map to every registration that takes :miss and none of
        # whose characters it hit, in the order they were made, and counts it for the log.
        #
        # A registration without :click took no click, so its own characters are tested for the hit.
        #
        # @param taker [Registration, nil] The registration that took the click, nil for none.
        # @param position [Array<Integer>] Where the pointer is.
        def self.miss(taker, position)
          missed = taking(:miss).reject do |registration|
            registration.equal?(taker) || (!registration.takes.include?(:click) && pick(position, listed_characters([registration])))
          end
          return if missed.empty?

          count_misses(missed)
          missed.each { |registration| run(registration, nil, :miss) }
        end
        private_class_method :miss

        # Counts misses on the current map, logging the counts of the map before once the map
        # changed.
        #
        # @param registrations [Array<Registration>] The registrations that heard a miss.
        def self.count_misses(registrations)
          map = $game_map.map_id
          log_misses unless map == @missed_on
          @missed_on = map
          registrations.each { |registration| @misses[registration.id] = @misses[registration.id].to_i + 1 }
        end
        private_class_method :count_misses

        # Logs the misses per registration, when there were any, and starts counting anew. Called
        # as a scene ends and once a miss falls on another map.
        def self.log_misses
          @misses.each { |id, count| log("#{id} heard #{count} #{count == 1 ? 'click' : 'clicks'} beside its characters on map #{@missed_on}") }
          @misses = {}
        end

        # Forgets the counted misses as F12 starts the game anew.
        def self.reset
          @misses = {}
          @missed_on = nil
        end

        # Runs the block of the first registration with a listed character on the tile the hero
        # faces, in the order of the registrations and then of their lists.
        #
        # @param player [Game_Player] The hero.
        # @return [Boolean] Whether one was talked to.
        def self.talk(player)
          x = $game_map.round_x_with_direction(player.x, player.direction)
          y = $game_map.round_y_with_direction(player.y, player.direction)
          listed_characters(taking(:talk)).each do |registration, character|
            next unless character.pos?(x, y) && !character.equal?(player)

            log("#{registration.id} talked to (#{describe(character)})")
            run(registration, character, :talk)
            return true
          end
          false
        end
        private_class_method :talk

        # Lists the characters of the current map of some registrations, each with its
        # registration.
        #
        # @param registrations [Array<Registration>] The registrations.
        # @return [Array<Array>] Each [registration, character], in the order of the registrations
        #   and of their lists.
        def self.listed_characters(registrations)
          listed = []
          registrations.each do |registration|
            characters(registration).each { |character| listed << [registration, character] if on_this_map?(character) }
          end
          listed
        end

        # Asks a registration for its characters; a lambda that fails lists none, logged once.
        #
        # @param registration [Registration] The registration.
        # @return [Array<Game_Character>] The characters.
        def self.characters(registration)
          return map_events if registration.characters == :events

          Array(registration.characters.call).select { |character| Game.character?(character) }
        rescue => e
          log_once([:characters, registration.id, e.class], "#{registration.id} FAILED to list its characters: #{Logging.failure(e)}")
          MapHover.turn_off(registration) if registration.takes.include?(:hover)
          []
        end
        private_class_method :characters

        # Lists the events of the current map that have a sprite, the characters of :events.
        #
        # @return [Array<Game_Event>] The events.
        def self.map_events
          return [] unless $game_map

          $game_map.events.values.select { |event| event.tile_id.to_i > 0 || !event.character_name.to_s.empty? }
        end
        private_class_method :map_events

        # Runs a registration's block; one that fails is logged once and presses nothing.
        #
        # @param registration [Registration] The registration.
        # @param character [Game_Character, nil] The character, nil for :miss.
        # @param how [Symbol] :click, :talk, :right_click or :miss.
        def self.run(registration, character, how)
          registration.block.call(character, how)
        rescue => e
          return if registration.failed

          registration.failed = true
          log("#{registration.id} FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
        end
        private_class_method :run

        # Tells the rectangle of a character's drawn frame on the screen, as Sprite_Character cuts
        # it from its sheet: a sheet named with $ holds 3 x 4 frames, any other 12 x 8, and a tile
        # is one tile; the frame stands on screen_y, centred on screen_x, both cut to whole pixels as
        # the sprite takes them.
        #
        # @param character [Game_Character] The character.
        # @return [Array<Integer>, nil] Left, top, right, bottom, screen_z and screen_y; nil for a
        #   character that is see-through, draws nothing or is off the screen.
        def self.frame_of(character)
          return nil if character.transparent || character.opacity.to_i <= 0

          width, height = frame_size(character)
          return nil unless width

          x = character.screen_x.to_i
          y = character.screen_y.to_i
          left = x - width / 2
          top = y - height
          return nil if left + width <= 0 || top + height <= 0 || left >= Graphics.width || top >= Graphics.height

          [left, top, left + width, y, character.screen_z.to_i, y]
        end
        private_class_method :frame_of

        # Tells the size of a character's frame.
        #
        # @param character [Game_Character] The character.
        # @return [Array<Integer>, nil] Width and height; nil for a character that draws nothing.
        def self.frame_size(character)
          return [Screen::Tilemap::TILE, Screen::Tilemap::TILE] if character.respond_to?(:tile_id) && character.tile_id.to_i > 0

          name = character.character_name.to_s
          return nil if name.empty?

          sheet = Cache.character(name)
          single = name[/\A[!$]./].to_s.include?("$")
          single ? [sheet.width / 3, sheet.height / 4] : [sheet.width / 12, sheet.height / 8]
        end
        private_class_method :frame_size

        # Tells whether a character stands on the current map: one that names its map, as an event
        # does, names this one.
        #
        # @param character [Game_Character] The character.
        # @return [Boolean] Whether it does.
        def self.on_this_map?(character)
          map = character.respond_to?(:map_id) ? character.map_id : character.instance_variable_get(:@map_id)
          map.nil? || map == $game_map.map_id
        end

        # Names a character for the log.
        #
        # @param character [Game_Character] The character.
        # @return [String] Such as "character of event 41".
        def self.describe(character)
          defined?(::Game_Event) && character.is_a?(::Game_Event) ? "character of event #{character.id}" : "#{character.class} at #{character.x},#{character.y}"
        end
        private_class_method :describe

        # Tells whether the game shows a message, also one hidden by the message window's hide.
        #
        # @return [Boolean] Whether it does.
        def self.message_shows?
          $game_message && ($game_message.busy? || $game_message.visible) ? true : false
        end
        private_class_method :message_shows?

        # Tells whether the game asks with its message, such as with its choices (MessageRoom::ASKED).
        #
        # @return [Boolean] Whether it does.
        def self.asking?
          MessageRoom.asked ? true : false
        end
        private_class_method :asking?

        # Tells whether a scene is of a class click_scene kept.
        #
        # @param scene [Scene_Base, nil] The scene, the running one by default.
        # @return [Boolean] Whether it is.
        def self.click_scene?(scene = Game.current_scene)
          scene && @click_scenes.include?(scene.class) ? true : false
        end

        # Tells whether the map is the scene.
        #
        # @return [Boolean] Whether it is.
        def self.map_scene?
          Object.const_defined?(:Scene_Map) && Game.current_scene.is_a?(::Scene_Map)
        end

        # Tells whether a game window of the scene shows under a point, which takes the click itself.
        #
        # One that draws nothing takes none: Scene_Map keeps its see-through map name window open over
        # the top left for good.
        #
        # @param position [Array<Integer>] The point.
        # @return [Boolean] Whether one does.
        def self.game_window_at?(position)
          share = Screen::Layer.screen_share
          if Screen::Layer.space_share != share || Screen::Layer.world?
            point = Screen::Layer.shared(position, Screen::Layer.space_share, share)
            return Screen::Layer.in_scene(share) { game_window_at?(point) }
          end

          scene = Game.current_scene
          return false unless scene

          scene.instance_variables.any? do |name|
            window = scene.instance_variable_get(name)
            window.is_a?(::Window_Base) && !window.disposed? && window.visible && window.openness >= 255 && draws?(window) && inside?(window, position)
          end
        end

        # Tells whether a game window draws anything: its frame or its contents.
        #
        # @param window [Window_Base] The game window.
        # @return [Boolean] Whether it does.
        def self.draws?(window)
          window.opacity.to_i > 0 || window.contents_opacity.to_i > 0
        end
        private_class_method :draws?

        # Tells whether a point lies on a game window, or on the part that draws it where a part of the
        # framework draws it.
        #
        # @param window [Window] The game window.
        # @param position [Array<Integer>] The point.
        # @return [Boolean] Whether it does.
        def self.inside?(window, position)
          pane = GamePanes.inside?(window, position)
          return pane unless pane.nil?

          left, top = UI.window_origin(window)
          position[0] >= left && position[1] >= top && position[0] < left + window.width && position[1] < top + window.height
        end
        private_class_method :inside?

        Run.on_start("map clicks", :dll => true) { Mod_Framework::UI::Engine::MapClicks.start }
        Run.on_reset("map clicks") { Mod_Framework::UI::Engine::MapClicks.reset }
      end
    end
  end
end
