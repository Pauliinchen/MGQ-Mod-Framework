#----------------------------------------------------------------
#  game_frame.rbx
#
#  Changelog:
#      Paulinchen  2026-12-26: Worked a skill's costs out once while a skill list draws, where the game asks up to three times for each
#                            - Found the item, equipment or skill behind a kept one by its class at once
#      Paulinchen  2026-12-25: Repaired a character's data only until it was done once, not on every look-up
#                            - Found a shared variable's id in a table instead of going through every pair
#                            - Hid the bar over an enemy while the player has the gauges off, where the game cleared it on every frame
#      Paulinchen  2026-12-24: Left the sprite of a character away from the screen at moving with it
#                            - Stood in for the game's battle members, which made a list of the whole party every time
#                            - Asked a character's sprite on the world map for its place once instead of four times
#                            - Left out the steps of an event at rest that change nothing
#                            - Put its code into the game's methods in place of wraps
#      Paulinchen  2026-12-02: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # Leaves out the work of the game's own frame that changes nothing or is done several times over,
  # since the game runs it for every event, sprite and party member on every frame. The map, its
  # characters and its events do what they did without it.
  #
  # Its code goes in as the framework loads, before any mod, not at the game's run as the other
  # hooks do: each stands in for one layer of the game's own scripts, which a mod's wrap above it
  # must keep calling.
  module GameFrame
    # Who the code is registered by.
    TAG = "Mod Framework game frame"

    # The name under which VXAce_SP1 keeps the game's own position update of a character's sprite.
    PLACE = :vxace_sp1_update_position

    # The methods an event at rest runs on every frame though they change nothing but its wait, each
    # [class, method].
    REST = [[:Game_CharacterBase, :update], [:Game_Character, :update], [:Game_CharacterBase, :update_stop], [:Game_Character, :update_stop]] +
           [:update_animation, :update_anime_count, :moving?, :jumping?, :update_stop, :update_self_movement, :check_event_trigger_auto].map { |name| [:Game_Event, name] }

    # The methods the update of a character's sprite runs besides moving it, each [class, method].
    SPRITE_STEPS = [[:Sprite_Base, :update]] + [:update_bitmap, :update_src_rect, :update_other, :update_balloon, :setup_new_effect, :update_icpop].map { |name| [:Sprite_Character, name] } +
                   [:ex_count_max, :icpop_id].map { |name| [:Game_CharacterBase, name] }

    # How far past the screen's edge a character's sprite lies before it rests, in pixels beside its
    # own size, so a shadow it throws back onto the screen keeps moving with it.
    AWAY = 128

    # How many updates of a character's sprite pass between two looks whether it lies away.
    LOOKS = 16

    # How far a character's sprite reaches beside and above its place by the game's own look at it, as
    # code: twice its picture's width and height, or two tiles for a tile.
    REACH = [:@cw, :@ch].map { |side| "(@tile_id == 0 ? #{side} * 2 : 64)" }

    # The game's repairs of a character's data, by the note each leaves once it ran.
    REPAIRS = { :empty_data => :bugfix_empty_data, :actor_learned_ability_type => :bugfix_learned_ability_type,
                :actor_skill => :bugfix_skills, :class_lv => :bugfix_class_lv }

    # The game's lists a kept item, piece of equipment or skill is found in, by its class, the one
    # asked for most first.
    LISTS = { :Armor => "$data_armors", :Weapon => "$data_weapons", :Skill => "$data_skills", :Item => "$data_items" }

    # The game's methods that tell what a skill costs a character.
    COSTS = [:skill_hp_cost, :skill_mp_cost, :skill_tp_cost, :skill_gold_cost]

    # What each of COSTS told while a skill list draws, by [the method, the character, the skill]; nil
    # at any other time.
    @costs = nil

    # Whether COSTS were wrapped.
    @costs_wrapped = false

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "game frame"

    # Puts each part into the game where it has what the part stands in for.
    def self.install
      sprite_places
      event_moves
      events_at_rest
      sprites_in_sight
      sprites_away
      battle_members
      repairs
      shared_variables
      kept_items
    end

    # Puts code before a game method into the method.
    #
    # @param path [Symbol] The game's class.
    # @param name [Symbol] The method.
    # @param effect [String] What the code does, for the log.
    # @param code [String] The code, in which the method's arguments are a1, a2 and so on.
    # @param answers [Array<Array(Symbol, Symbol)>] The methods the code answers for, see Hooks.inline.
    # @param needs [Symbol] A method of the class the code calls.
    # @param after [String, nil] The code after the method, nil for none.
    def self.stand_in(path, name, effect, code, answers = [], needs = name, after = nil)
      owner = ::Object.const_get(path)
      owner.instance_method(needs)
      Hooks.inline(owner, name, TAG, :before => code, :after => after, :answers => answers.map { |each, method| [::Object.const_get(each), method] })
      log(effect)
    rescue NameError => e
      log("left #{path}##{name} as the game has it: #{e.message}")
    end
    private_class_method :stand_in

    # Writes the code that answers for a character's sprite that lies past an edge of the screen.
    #
    # @param x [String] The code of its place across.
    # @param y [String] That of its place down, asked only where it lies on the screen across.
    # @param room [Integer] How far past the edge it still counts as on the screen, beside its reach.
    # @param answer [Boolean] What the code answers then.
    # @return [String] The code.
    def self.past_edge(x, y, room, answer)
      [[x, "width"], [y, "height"]].each_with_index.map do |(place, side), index|
        "place = #{place}\nreach = #{room} + #{REACH[index]}\nreturn #{answer} if place + reach < 0 || place - reach > ::Graphics.#{side}\n"
      end.join
    end
    private_class_method :past_edge

    # Writes the code that tells whether an event stays where it is by its own move, as the game asks
    # past whether it is near the screen.
    #
    # @param waited [String] The code of how long it stood still.
    # @return [String] The code.
    def self.stays(waited)
      "(@move_type == 0 || #{waited} <= stop_count_threshold)"
    end
    private_class_method :stays

    # Has a character's sprite work out where its animation moves only while an animation runs.
    #
    # VXAce_SP1 works out the character's place on the screen on every update to move the sprite's
    # animation along, and the game's own update works it out again; without an animation the move
    # does nothing, so the update runs the game's own alone.
    def self.sprite_places
      stand_in(:Sprite_Character, :update_position, "a character's sprite works out its animation's move only while an animation runs",
               "return #{PLACE} unless animation?", [], PLACE)
    end

    # Has an event check its move type and wait before the game asks whether it is near the screen.
    #
    # The game asks every event standing still on every frame, at four Floats, though only an event
    # that moves on its own and waited long enough moves; both are its own conditions after that one.
    def self.event_moves
      stand_in(:Game_Event, :update_self_movement, "an event asks whether it is near the screen only once it may move on its own",
               "return if #{stays('@stop_count')}")
    end

    # Has an event that stands still, plays no animation, runs nothing of its own and may not move
    # yet only wait one frame longer, which is all its update then does.
    def self.events_at_rest
      stand_in(:Game_Event, :update, "an event at rest only waits", <<-RUBY, REST)
        if @interpreter.nil? && @trigger != 3 && !@move_route_forcing && !@step_anime && @pattern == @original_pattern &&
           @jump_count == 0 && @real_x == @x && @real_y == @y &&
           (@anime_count == 0 || @anime_count <= 18 - real_move_speed * 2) && #{stays('@stop_count + 1')} && instance_of?(::Game_Event)
          @stop_count += 1 unless @locked
          return
        end
      RUBY
    end

    # Has a character's sprite work out its place on the screen once as the world map asks whether it
    # is in sight, where the game works each side of it out twice.
    def self.sprites_in_sight
      stand_in(:Sprite_Character, :is_visibility?, "a character's sprite works its place out once as the world map asks whether it is in sight",
               past_edge("@character.screen_x", "@character.screen_y", 0, false) + "return true")
    end

    # Has the sprite of a character away from the screen only move with it until it comes back near
    # or shows an animation, a balloon or an icon, as the game leaves such sprites out on the world
    # map; its picture, look and effects follow again before it is seen.
    def self.sprites_away
      ::Sprite_Character.class_eval(<<-RUBY, __FILE__, __LINE__ + 1) if defined?(::Sprite_Character)
        # Tells whether it lies away from the screen, see Mod_Framework::GameFrame::AWAY.
        #
        # @return [Boolean] Whether it does.
        def mf_away?
          #{past_edge('x', 'y', AWAY, true)}
          false
        end
      RUBY
      stand_in(:Sprite_Character, :update, "the sprite of a character away from the screen only moves with it", <<-RUBY, SPRITE_STEPS, :graphic_changed?, <<-AFTER)
        if @mf_away && @character.animation_id == 0 && @character.balloon_id == 0 && @character.icpop_id == 0 && !graphic_changed? &&
           @character.zoom_x <= 2 && @character.zoom_y <= 2 && !@character.zoom_anime && !@character.circle_anime
          update_position
          if mf_away?
            @ex_count = (@ex_count + 1) % @character.ex_count_max
            return
          end
        end
      RUBY
        if @mf_away || @ex_count % #{LOOKS} == 0
          @mf_away = @animation.nil? && @balloon_sprite.nil? && @icpop_duration == 0 && instance_of?(::Sprite_Character) &&
                     ::Mod_Framework::Screen::Layer.own_space?(self) && mf_away?
        end
      AFTER
    end

    # Has the party look for its battle members only until it has as many as fight, where the game
    # goes through every member each time.
    def self.battle_members
      stand_in(:Game_Party, :battle_members, "the party looks for its battle members only until it has them all", <<-RUBY, [[:Game_Party, :all_members]])
        found = []
        most = max_battle_members
        actors.each do |id|
          break if found.size >= most

          actor = $game_actors[id]
          found << actor if actor.exist?
        end
        return found
      RUBY
    end

    # Has the characters repair one's data only until each of the game's repairs ran for it, where
    # the game asks each of them on every look-up, at four lists.
    #
    # @remarks A done character is noted among the game's own notes of the repairs, by its id alone
    #   where theirs are lists, so clearing those has it repaired again.
    def self.repairs
      done = "done = $game_temp.instance_variable_get(:@bugfix)\nid = @data[a1].id\n"
      steps = REPAIRS.values.map { |name| [:Game_Actor, name] } + [[:Game_Temp, :bugfixed?]]
      stand_in(:Game_Actors, :bugfix, "a character's data is repaired only until it was done once",
               "#{done}return if done && done[id]", steps, :bugfix_ignore_flag,
               "#{done}done[id] = true if done && #{REPAIRS.keys.inspect}.all? { |step| done[[step, id]] }")
    end

    # Has the variables find the one an id shares its value with in a table, where the game goes
    # through every pair on each read of a variable.
    def self.shared_variables
      stand_in(:Game_Variables, :common_variable_id, "a shared variable's id is found in a table",
               "return ::Mod_Framework::GameFrame.shared_ids.fetch(a1, a1) if a1.is_a?(::Integer)")
    end

    # Has a kept item, piece of equipment or skill find what it stands for by its class at once, where
    # the game asks for each class in turn, twice over; a character's traits ask for every piece of
    # equipment many times.
    def self.kept_items
      finds = LISTS.map { |name, list| "return #{list}[@item_id] if kind.equal?(::RPG::#{name})\n" }.join
      stand_in(:Game_BaseItem, :object, "a kept item finds its data by its class at once",
               "return @object if @object\nkind = @class\nreturn nil unless kind\n#{finds}",
               [:container, :is_skill?, :is_item?, :is_weapon?, :is_armor?].map { |name| [:Game_BaseItem, name] })
    end

    # Has the bar over an enemy hide while the player has the gauges off and nothing else is drawn on
    # it, where the game shows it empty and works its place and the enemy's HP out on every frame.
    def self.empty_bars
      stand_in(:Sprite_Battler, :determine_visible, "the bar over an enemy hides while the gauges are off", <<-RUBY, [], :update_hp_bar)
        gauge = $game_system.conf[:mod_hpgauge]
        if (gauge.nil? || gauge == 0) && !::DTP_HP::USE_TEXT && !::DTP_HP::USE_MP_BAR && ::DTP_HP::DISPLAY_ICON <= 0
          @hp_bar.visible = false if @hp_bar.visible
          return
        end
      RUBY
    end

    # Has a skill list work each cost of a skill out once as it draws, for the row's number and for
    # whether the character can pay, since a mod may make a cost slow to tell.
    #
    # @remarks The costs are wrapped as the first list draws, since the mods of a save load as the
    #   player enters it, and what they add to a cost is kept only by a wrap outside theirs. The class
    #   that has a cost is wrapped, since a wrap in Game_Actor would hide what a later mod changes there.
    def self.skill_costs
      return unless defined?(::Window_SkillList)

      Hooks.around(::Window_SkillList, :refresh, TAG) { |_list, _args, original| Mod_Framework::GameFrame.keep_costs { original.call } }
    end

    # Wraps each of COSTS so it is worked out once while the costs are kept.
    def self.wrap_costs
      return if @costs_wrapped

      @costs_wrapped = true
      COSTS.select { |name| ::Game_Actor.method_defined?(name) }.each do |name|
        Hooks.around(::Game_Actor.instance_method(name).owner, name, TAG, nil, :guard => "::Mod_Framework::GameFrame.costs_kept?") do |actor, args, original|
          Mod_Framework::GameFrame.cost([name, actor, args[0]], original)
        end
      end
    end
    private_class_method :wrap_costs

    # Runs a block with the costs of the skills kept.
    #
    # @yield Draws a skill list.
    # @return [Object] What the block returns.
    def self.keep_costs
      wrap_costs
      before = @costs
      @costs = {}
      yield
    ensure
      @costs = before
    end

    # Tells whether the costs of the skills are kept now.
    #
    # @return [Boolean] Whether they are.
    def self.costs_kept?
      @costs ? true : false
    end

    # Tells a cost of a skill, worked out the first time.
    #
    # @param key [Array] The method, the character and the skill.
    # @param original [Hooks::Original] Works it out.
    # @return [Integer] The cost.
    def self.cost(key, original)
      @costs.fetch(key) { @costs[key] = original.call }
    end

    # Tells the id each shared variable's value is kept under, by its own id, read once from the
    # game's pairs.
    #
    # @return [Hash{Integer => Integer}] The ids.
    def self.shared_ids
      @shared_ids ||= ::NWConst::Var::COMMON_VARIABLE.reverse.each_with_object({}) { |ids, table| ids.each { |id| table[id] = ids.min } }
    end

    install
    # The bar comes with a plugin of the translation, which loads after the framework.
    Run.on_start(TAG) do
      Mod_Framework::GameFrame.empty_bars
      Mod_Framework::GameFrame.skill_costs
    end
  end
end
