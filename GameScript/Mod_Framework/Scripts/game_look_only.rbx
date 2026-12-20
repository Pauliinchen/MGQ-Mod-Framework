#----------------------------------------------------------------
#  game_look_only.rbx
#
#  Changelog:
#      Paulinchen  2026-12-24: Let the framework redraw a window of the open scene as the scene's own code
#      Paulinchen  2026-12-20: Read the game's screens through UI.scene_stack
#      Paulinchen  2026-12-02: Lent the wraps of the party's readers and the game's frame methods their originals
#                            - Counted the refusal buzz by the framework frames instead of the game frame count
#                            - Followed the game's characters through a wrap that makes no object per call
#      Paulinchen  2026-11-16: Dropped the recruited companions given apart from the party, which nothing uses any more
#                            - Asked only the favorite key help entry with a state, since the keybinds' wrap hides the arguments
#                            - Left the keybinds of every refused change out of the key help of each look-only game screen
#                            - Listed the recruited companions given apart from the party in a Party Formation's companion list
#                            - Left the keybinds that only buzz out of a look-only Party Formation's key help
#                            - Refused every change the game's Abilities screen makes in a look-only scene
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Game
      # Opens one of the game's character screens, a Scene_MenuBase such as Scene_Status,
      # Scene_Equip, Scene_Ability or the Party Formation Scene_PartyEdit, on any characters: the
      # player's own, or characters a mod made, such as a recruit before joining or another player's
      # character. While it runs, also in every scene called from it, the menu's character is the
      # one shown and Q/W step through the list; the scene's own windows get the listed character for
      # $game_actors[id], and with :party they read the list as the party. Everything else, such as
      # other mods' hooks and HUDs, reads the game's own. With :look_only nothing of the characters,
      # the party, the bag or the player's place changes while it runs.
      #
      # @param scene_class [Class] The scene, a Scene_MenuBase.
      # @param options [Hash] :actors (the Game_Actors, in order), :index (the one shown first, 0
      #   unless given), :party (true reads the list as the party in the scene's windows) and
      #   :look_only (true refuses every change).
      # @yieldparam shown [Game_Actor] The character shown last, once the game is back at the scene
      #   that opened it.
      # @return [Boolean] Whether it opened; another scene class, an empty list, an index outside it
      #   or a second one while one runs is refused.
      def self.open_scene(scene_class, options = {}, &block)
        Engine::LookOnly.open(scene_class, options, block, Engine::Root.mod_file(caller))
      end

      # Tells whether a scene opened with open_scene and :look_only runs, in which a mod's own screen
      # greys what would change gear.
      #
      # @return [Boolean] Whether it does.
      def self.look_only?
        Engine::LookOnly.look_only?
      end
    end

    module Engine
      # The scenes of UI::Game.open_scene: which character they show, what the game's windows read
      # there, and which changes they refuse.
      #
      # The scene's own code is told from everything else by the call stack: the readers answer the
      # list only inside the main of a scene of it, and never inside Graphics.update or
      # Input.update, where mods' hooks, HUDs and the framework's own windows run.
      module LookOnly
        # An open scene: its class, the characters, the one shown, whether the list is the party,
        # whether it only looks, the scene that opened it and how many scenes the game's stack held
        # below that one, the block, the mod's file, the refusals logged so far and the frame of the
        # last buzz.
        View = Struct.new(:scene_class, :actors, :shown, :party, :look_only, :caller, :depth, :block, :mod, :logged, :buzzed)

        # Who wraps the game's methods, for the hooks' log.
        TAG = "Mod Framework look-only scenes"

        # The changes a look-only scene refuses on its characters: every one the game's Status, Equip,
        # Abilities and Party Formation can make.
        ACTOR_CHANGES = [:change_equip, :force_change_equip, :discard_equip, :optimize_equipments, :clear_equipments,
                         :change_ability, :remove_ability_index, :remove_ability_type, :learn_skill, :forget_skill,
                         :change_class, :favorite_edit_flag=]

        # The changes a look-only scene refuses on the party and its bag, the bag since gems move
        # through it.
        PARTY_CHANGES = [:add_actor, :remove_actor, :swap_order, :gain_item, :lose_item]

        # The commands of the game's screens a look-only scene refuses, by screen, with what they
        # would change for the log: the Party Formation's edits and its writing the list into the
        # party as it ends, and the Abilities screen's saved setups.
        #
        # The saved setups are refused as a whole since their Show screen swaps the abilities in
        # place, past every method of the character.
        SCENE_CHANGES = {
          :Scene_PartyEdit => ["the formation", [:swap_member, :move_member, :move_best_place, :on_wait_member_extra, :edit_completion]],
          :Scene_Ability => ["the saved abilities", [:on_ability_type_z]]
        }

        # The commands among SCENE_CHANGES the game runs without a press, refused without a buzz.
        QUIET_CHANGES = [:edit_completion]

        # The key help entries of the game's screens whose keys only reach a change a look-only scene
        # refuses, by screen, each with that refusal: a ShowKey_Help method that writes the entry, or
        # the entry's end after its key where the screen writes it by hand.
        #
        # A ShowKey_Help entry is matched by the method's own text, which holds in every translation
        # and after the keybinds renamed its key.
        REFUSED_KEYS = {
          :Scene_PartyEdit => [[":Remove", :move_member], [":Warp To", :reserve_transfer], [":Favorite", :favorite_edit_flag=],
                               [:favorite_actor, :favorite_edit_flag=]],
          :Scene_Ability => [[:ability_shift_all, :remove_ability_type], [:ability_shift, :remove_ability_index], [:ability_form_call, :on_ability_type_z]],
          :Scene_Equip => [[:equip_shift, :equip_change_ok?]]
        }

        # The ShowKey_Help methods whose text names a state, such as the favorite mark, and the
        # states each is asked with.
        #
        # Told by name, since the keybinds' wrap of the help methods hides how many arguments each
        # takes.
        STATE_HELPERS = [:favorite_actor]
        HELP_STATES = [true, false]

        # The commands of the game's Equip screen that change gear, which a look-only scene disables.
        EQUIP_COMMANDS = [:optimize, :clear]

        # The party's readers the scene's windows read the list through with :party.
        PARTY_READERS = [:members, :all_members, :battle_members, :actors, :include_actors, :include_members, :party_member_max]

        # The party's readers of the menu's character.
        MENU_READERS = [:menu_actor, :menu_actor=, :menu_actor_next, :menu_actor_prev]

        # The game's frame methods, inside which the readers answer the game's own.
        FRAMES = [[:Graphics, :update], [:Input, :update]]

        # The hero's refresh, which the Party Formation calls as it ends and which must take the
        # hero's and the followers' looks from the player's own party.
        HERO_REFRESH = :refresh

        # How many battle members a party has where the game does not tell.
        BATTLE_MEMBERS = 4

        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "game"

        # The open scene, nil while none runs.
        @view = nil

        # Whether the scene whose main runs now belongs to the open scene.
        @inside = false

        # How deep the game's frame methods run now, inside which the scene's own code is not.
        @frames = 0

        # The frame methods as each wrap of this script left them, to tell whether a later wrap lies
        # outside it.
        @frame_wraps = {}

        # How many times the frame methods were wrapped, which names each wrap.
        @frame_tags = 0

        # Opens a scene on characters, see UI::Game.open_scene.
        #
        # @param scene_class [Class] The scene.
        # @param options [Hash] See UI::Game.open_scene.
        # @param block [Proc, nil] Runs with the character shown last once it ended.
        # @param mod [String] The mod's file, for the log.
        # @return [Boolean] Whether it opened.
        def self.open(scene_class, options, block, mod)
          actors = Array(options[:actors]).compact
          index = options.fetch(:index, 0)
          why = refusal(scene_class, actors, index)
          return refuse(scene_class, mod, why) if why

          install
          manager = ::SceneManager
          stack = UI.scene_stack
          @view = View.new(scene_class, actors, actors[index], options[:party] ? true : false, options[:look_only] ? true : false,
                           manager.scene, stack.size, block, mod, {}, nil)
          manager.call(scene_class)
          log("#{@view.look_only ? 'look-only ' : ''}scene #{scene_class} opened on #{actors.size} characters at #{name_of(actors[index])} by #{mod}")
          true
        rescue => e
          @view = nil
          log("opening #{scene_class} for #{mod} FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
          false
        end

        # Tells why a scene cannot open, if it cannot.
        #
        # @param scene_class [Object] The scene asked for.
        # @param actors [Array] The characters.
        # @param index [Object] The one shown first.
        # @return [String, nil] Why, nil when it can.
        def self.refusal(scene_class, actors, index)
          return "the game has no menu scenes" unless Object.const_defined?(:SceneManager) && Object.const_defined?(:Scene_MenuBase)
          return "#{scene_class.inspect} is no menu scene of the game" unless scene_class.is_a?(Class) && scene_class <= ::Scene_MenuBase
          return "no characters were given" if actors.empty?
          return "the index #{index.inspect} lies outside the #{actors.size} characters" unless index.is_a?(Integer) && index >= 0 && index < actors.size

          @view ? "#{@view.scene_class} already runs on other characters" : nil
        end
        private_class_method :refusal

        # Logs a scene that did not open.
        #
        # @param scene_class [Object] The scene asked for.
        # @param mod [String] The mod's file.
        # @param why [String] Why.
        # @return [Boolean] false.
        def self.refuse(scene_class, mod, why)
          log("scene #{scene_class.inspect} refused for #{mod}: #{why}")
          false
        end
        private_class_method :refuse

        # Tells whether a look-only scene runs.
        #
        # @return [Boolean] Whether it does.
        def self.look_only?
          @view && @view.look_only ? true : false
        end

        # Tells whether the scene's own code runs now: the main of a scene of the open scene, outside
        # the game's frame methods.
        #
        # @return [Boolean] Whether it does.
        def self.inside?
          @view && @inside && @frames == 0 ? true : false
        end

        # Runs a block that has a window of the scene running draw itself anew as that scene's own
        # code, also inside a frame method, so the window reads the characters the open scene lists.
        #
        # @return [Object] What the block answers.
        def self.as_scene
          frames = @frames
          @frames = 0
          yield
        ensure
          @frames = frames
        end

        # Tells whether a character is one the open scene lists.
        #
        # @param actor [Object] The character.
        # @return [Boolean] Whether it is.
        def self.listed?(actor)
          @view && @view.actors.any? { |each| each.equal?(actor) } ? true : false
        end

        # Finds the listed character of an id, as $game_actors answers inside the scene; a second
        # persona of a character counts as that character, as the game counts it.
        #
        # @param id [Integer] The id.
        # @return [Game_Actor, nil] The character, nil for none listed.
        def self.listed_of(id)
          found = @view.actors.find { |actor| actor.id == id }
          return found if found || !$game_actors.respond_to?(:original_id)

          original = $game_actors.original_id(id)
          original && original != id ? @view.actors.find { |actor| actor.id == original } : nil
        end
        private_class_method :listed_of

        # Runs a scene's main, noting whether the scene belongs to the open scene, and ends the open
        # scene once the game is back at the scene that opened it. Called around every
        # Scene_Base#main.
        #
        # @param scene [Scene_Base] The scene.
        # @param original [Hooks::Original] Runs the main.
        # @return [Object] What the main returns.
        def self.main(scene, original)
          settle
          return original.call unless @view

          before = @inside
          @inside = own?(scene)
          begin
            original.call
          ensure
            @inside = before
            settle
          end
        end

        # Tells whether a scene belongs to the open scene: a menu scene that runs above the scene
        # that opened it. Another kind, such as a map one of them went to, reads the game's own.
        #
        # @param scene [Scene_Base] The scene.
        # @return [Boolean] Whether it does.
        def self.own?(scene)
          scene.is_a?(::Scene_MenuBase) && !scene.equal?(@view.caller) && opener_kept?
        end
        private_class_method :own?

        # Tells whether the game's stack still holds the scene that opened the open scene where it
        # left it, which ends once the game returns there or drops it.
        #
        # @return [Boolean] Whether it does.
        def self.opener_kept?
          stack = UI.scene_stack
          stack.size > @view.depth && stack[@view.depth].equal?(@view.caller)
        end
        private_class_method :opener_kept?

        # Ends the open scene once the game left it: back at the scene that opened it, or the stack
        # dropped that scene. The block runs with the character shown last.
        def self.settle
          view = @view
          return unless view && (::SceneManager.scene.nil? || !opener_kept?)

          @view = nil
          @inside = false
          log("back from #{view.scene_class}: last shown #{name_of(view.shown)}")
          view.block.call(view.shown) if view.block
        rescue => e
          log("the block of #{view.mod} after #{view.scene_class} FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
        end

        # Forgets the open scene as F12 starts the game's scenes again, without its block.
        def self.reset
          return unless @view

          log("#{@view.scene_class} on other characters ended by an F12 reset; its block does not run")
          @view = nil
          @inside = false
        end

        # Runs a game frame method, or the hero's refresh, with the readers answering the game's own.
        #
        # @param original [Hooks::Original] Runs the method.
        # @return [Object] What the method returns.
        def self.frame(original)
          @frames += 1
          begin
            original.call
          ensure
            @frames -= 1
          end
        end

        # Answers $game_actors[id]: the listed character of that id inside the scene, else the
        # game's own.
        #
        # @param original [Hooks::Original] Reads the game's own.
        # @param id [Integer] The id.
        # @return [Game_Actor, nil] The character.
        def self.actor(original, id)
          return original.call unless inside? && id.is_a?(Integer)

          listed_of(id) || original.call
        end

        # Answers a reader of the party: the list inside a scene opened with :party, else the game's
        # own.
        #
        # @param party [Game_Party] The party.
        # @param reader [Symbol] One of PARTY_READERS.
        # @param original [Hooks::Original] Reads the game's own.
        # @return [Object] What the reader answers.
        def self.party(party, reader, original)
          return original.call unless inside? && @view.party

          actors = @view.actors
          case reader
          when :battle_members then actors.first(party.respond_to?(:max_battle_members) ? party.max_battle_members : BATTLE_MEMBERS)
          when :actors, :include_actors then ids_of(actors)
          when :party_member_max then actors.size
          else actors.dup
          end
        end

        # Makes a copy of the ids of characters, as the party keeps them.
        #
        # @param actors [Array<Game_Actor>] The characters.
        # @return [Object] A Game_Party::Member where the game has it, else an Array.
        def self.ids_of(actors)
          ids = actors.map { |actor| actor.id }
          defined?(::Game_Party::Member) ? ::Game_Party::Member.new(ids) : ids
        end
        private_class_method :ids_of

        # Answers a reader of the menu's character while a scene is open: the one shown, a listed one
        # set shows it, and the steps go through the list in order, wrapping. Else the game's own.
        #
        # @param reader [Symbol] One of MENU_READERS.
        # @param args [Array] Its arguments.
        # @param original [Hooks::Original] Reads the game's own.
        # @return [Object] What the reader answers.
        def self.menu(reader, args, original)
          view = @view
          return original.call unless view

          case reader
          when :menu_actor then view.shown
          when :menu_actor= then listed_set(args[0]) || original.call
          else show(view.actors[(view.actors.index { |actor| actor.equal?(view.shown) }.to_i + (reader == :menu_actor_next ? 1 : -1)) % view.actors.size])
          end
        end

        # Shows a listed character set as the menu's, the one listed of its id for another of that id.
        #
        # @param actor [Game_Actor, nil] The character.
        # @return [Game_Actor, nil] The listed character shown, nil for one not listed.
        def self.listed_set(actor)
          return nil unless actor

          listed = @view.actors.find { |each| each.equal?(actor) } || @view.actors.find { |each| each.id == actor.id }
          listed ? show(listed) : nil
        end
        private_class_method :listed_set

        # Shows a listed character, logging the step.
        #
        # @param actor [Game_Actor] The character.
        # @return [Game_Actor] The character.
        def self.show(actor)
          log("#{@view.scene_class} on other characters shows #{name_of(actor)}") unless actor.equal?(@view.shown)
          @view.shown = actor
        end
        private_class_method :show

        # Refuses a change of a listed character in a look-only scene.
        #
        # @param actor [Game_Actor] The character.
        # @param change [Symbol] One of ACTOR_CHANGES.
        # @param original [Hooks::Original] Makes the change.
        # @return [Object] What the change returns; nil when refused.
        def self.actor_change(actor, change, original)
          return original.call unless look_only? && listed?(actor)

          refused(change, name_of(actor), true)
        end

        # Refuses a change of the party, its bag or the player's place the scene's own code makes in a
        # look-only scene.
        #
        # @param change [Symbol] The change.
        # @param original [Hooks::Original] Makes the change.
        # @return [Object] What the change returns; nil when refused.
        def self.party_change(change, original)
          return original.call unless look_only? && inside?

          refused(change, change == :reserve_transfer ? "the player" : "the party", true)
        end

        # Refuses a command of a game screen in a look-only scene.
        #
        # @param change [Symbol] One of SCENE_CHANGES.
        # @param target [String] What it would change, for the log.
        # @param original [Hooks::Original] Runs the command.
        # @return [Object] What the command returns; nil when refused.
        def self.scene_change(change, target, original)
          return original.call unless look_only?

          refused(change, target, !QUIET_CHANGES.include?(change))
        end

        # Tells whether a listed character can change the item of a slot, false in a look-only
        # scene, so the game's Equip screen greys every slot and buzzes on it.
        #
        # @param actor [Game_Actor] The character.
        # @param original [Hooks::Original] Asks the game.
        # @return [Boolean] Whether it can.
        def self.equip_change_ok(actor, original)
          return original.call unless look_only? && inside? && listed?(actor)

          false
        end

        # Leaves the entries whose keys only reach a refused change out of a game screen's key help
        # in a look-only scene, so it names only what works; each left out once per scene in the log.
        #
        # @param scene [Symbol] The screen's class name, a key of REFUSED_KEYS.
        # @param texts [Object] What the screen's show_key_text answers.
        # @return [Object] It, without those entries in a look-only scene.
        def self.key_help(scene, texts)
          return texts unless look_only? && texts.is_a?(Array)

          refused = REFUSED_KEYS[scene].map { |source, change| [help_texts(source), change] }
          texts.reject do |text|
            found = text.is_a?(String) && refused.find { |sources, _change| sources.any? { |source| source.is_a?(Regexp) ? source =~ text : source == text } }
            note_key(scene, text, found[1]) if found
            found
          end
        end

        # Tells the texts or ends a key help entry of REFUSED_KEYS matches: a ShowKey_Help method's
        # text in each state it writes, or the end of a text written by hand.
        #
        # @param source [Symbol, String] The ShowKey_Help method, or the end.
        # @return [Array<String, Regexp>] The texts, and the end as a pattern; none where the game
        #   lacks the method.
        def self.help_texts(source)
          return [/#{Regexp.escape(source)}\z/] if source.is_a?(String)
          return [] unless defined?(::ShowKey_Help) && ::ShowKey_Help.respond_to?(source)

          return HELP_STATES.map { |state| ::ShowKey_Help.send(source, state).to_s } if STATE_HELPERS.include?(source)

          [::ShowKey_Help.send(source).to_s]
        end
        private_class_method :help_texts

        # Logs a key help entry left out, once per entry and scene.
        #
        # @param scene [Symbol] The screen's class name.
        # @param text [String] The entry.
        # @param change [Symbol] The refused change its key reaches.
        def self.note_key(scene, text, change)
          view = @view
          return if view.logged[[:key_help, scene, text]]

          view.logged[[:key_help, scene, text]] = true
          log("key help of #{scene} leaves out \"#{text}\": #{change} is look only")
        end
        private_class_method :note_key

        # Disables the commands of the game's Equip screen that change gear in a look-only scene.
        #
        # @param window [Window_EquipCommand] The window, which just made its list.
        def self.equip_commands(window)
          return unless look_only?

          list = window.instance_variable_get(:@list)
          Array(list).each { |command| command[:enabled] = false if EQUIP_COMMANDS.include?(command[:symbol]) }
        end

        # Notes a refused change: logged once per change and scene, and a buzz at most once a frame
        # while the scene's own code asked for it.
        #
        # @param change [Symbol] The change.
        # @param target [String] What it would have changed, for the log.
        # @param buzz [Boolean] Whether a press asked for it.
        # @return [nil] Always.
        def self.refused(change, target, buzz)
          view = @view
          scene = ::SceneManager.scene.class
          unless view.logged[[change, scene]]
            view.logged[[change, scene]] = true
            log("refused #{change} on #{target} in #{scene}: look only")
          end
          return nil unless buzz && inside? && view.buzzed != Key.frame

          view.buzzed = Key.frame
          Sound.play_buzzer
          nil
        end
        private_class_method :refused

        # Names a character for the log.
        #
        # @param actor [Game_Actor, nil] The character.
        # @return [String] Its name.
        def self.name_of(actor)
          actor.respond_to?(:name) ? actor.name.to_s : actor.inspect
        end
        private_class_method :name_of

        # Wraps what the scenes read and change, once, and keeps the wraps of the game's frame
        # methods outside every hook registered so far.
        def self.install
          wrap_frames
          return if @installed

          @installed = true
          Hooks.around(::Scene_Base, :main, TAG) { |scene, _args, original| Mod_Framework::UI::Engine::LookOnly.main(scene, original) }
          if defined?(::Game_Player) && ::Game_Player.method_defined?(HERO_REFRESH)
            Hooks.around(::Game_Player, HERO_REFRESH, TAG) { |_player, _args, original| Mod_Framework::UI::Engine::LookOnly.frame(original) }
          end
          Hooks.around(::Game_Actors, :[], TAG, nil, :lend => true) { |_actors, args, original| Mod_Framework::UI::Engine::LookOnly.actor(original, args[0]) }
          install_party
          install_changes
          Hooks.after(::Window_EquipCommand, :make_command_list, TAG) { Mod_Framework::UI::Engine::LookOnly.equip_commands(self) } if defined?(::Window_EquipCommand)
          install_key_help
        end

        # Wraps the key help of the game's screens of REFUSED_KEYS, those the game has.
        def self.install_key_help
          REFUSED_KEYS.each_key do |scene|
            next unless Object.const_defined?(scene) && Object.const_get(scene).method_defined?(:show_key_text)

            Hooks.around(Object.const_get(scene), :show_key_text, TAG) { |_scene, _args, original| Mod_Framework::UI::Engine::LookOnly.key_help(scene, original.call) }
          end
        end
        private_class_method :install_key_help

        # Wraps the party's readers.
        def self.install_party
          PARTY_READERS.each do |reader|
            next unless ::Game_Party.method_defined?(reader)

            Hooks.around(::Game_Party, reader, TAG, nil, :lend => true) { |party, _args, original| Mod_Framework::UI::Engine::LookOnly.party(party, reader, original) }
          end
          MENU_READERS.each do |reader|
            Hooks.around(::Game_Party, reader, TAG, nil, :lend => true) { |_party, args, original| Mod_Framework::UI::Engine::LookOnly.menu(reader, args, original) }
          end
        end
        private_class_method :install_party

        # Wraps the changes a look-only scene refuses, those the game has.
        def self.install_changes
          ACTOR_CHANGES.each do |change|
            next unless ::Game_Actor.method_defined?(change)

            Hooks.around(::Game_Actor, change, TAG) { |actor, _args, original| Mod_Framework::UI::Engine::LookOnly.actor_change(actor, change, original) }
          end
          if ::Game_Actor.method_defined?(:equip_change_ok?)
            Hooks.around(::Game_Actor, :equip_change_ok?, TAG) { |actor, _args, original| Mod_Framework::UI::Engine::LookOnly.equip_change_ok(actor, original) }
          end
          changes = PARTY_CHANGES.select { |change| ::Game_Party.method_defined?(change) }.map { |change| [::Game_Party, change] }
          changes << [::Game_Player, :reserve_transfer] if defined?(::Game_Player)
          changes.each do |owner, change|
            Hooks.around(owner, change, TAG) { |_object, _args, original| Mod_Framework::UI::Engine::LookOnly.party_change(change, original) }
          end
          SCENE_CHANGES.each { |scene, (target, commands)| install_scene_changes(scene, target, commands) }
        end

        # Wraps the commands of one game screen a look-only scene refuses, those the game has.
        #
        # @param scene [Symbol] The screen's class name.
        # @param target [String] What they would change, for the log.
        # @param commands [Array<Symbol>] The commands.
        def self.install_scene_changes(scene, target, commands)
          return unless Object.const_defined?(scene)

          owner = Object.const_get(scene)
          commands.each do |change|
            next unless owner.method_defined?(change) || owner.private_method_defined?(change)

            Hooks.around(owner, change, TAG) { |_scene, _args, original| Mod_Framework::UI::Engine::LookOnly.scene_change(change, target, original) }
          end
        end
        private_class_method :install_scene_changes
        private_class_method :install_changes

        # Wraps Graphics.update and Input.update again where a hook registered since lies outside the
        # last wrap, so every mod's hook on them runs with the game's own readers.
        def self.wrap_frames
          FRAMES.each do |name, method|
            owner = Object.const_get(name).singleton_class
            next if @frame_wraps[[name, method]] == owner.instance_method(method)

            @frame_tags += 1
            Hooks.around(owner, method, "#{TAG} #{@frame_tags}", nil, :lend => true) { |_owner, _args, original| Mod_Framework::UI::Engine::LookOnly.frame(original) }
            @frame_wraps[[name, method]] = owner.instance_method(method)
          end
        end
        private_class_method :wrap_frames

        Run.on_reset("look-only scenes") { Mod_Framework::UI::Engine::LookOnly.reset }
      end
    end
  end
end
