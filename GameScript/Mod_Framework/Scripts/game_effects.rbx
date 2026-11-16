#----------------------------------------------------------------
#  game_effects.rbx
#
#  Changelog:
#      Paulinchen  2026-11-16: Put one space after the colon of a feature's name, which the game writes with none or two
#                            - Sent the data ids of features packed, since some are no Integer
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Game
      # Tells what a character's job, race, equipment, gems, abilities and states add up to, as the
      # game applies them in battle, each named as the game names it on equipment.
      #
      # @param actor [Game_Actor] The character.
      # @return [Hash, nil] :skill_types (each [name, sealed]), :effects (each [category, text,
      #   formula, times]) and :boosts (each [category, text, formula]): HP, MP and SP first among
      #   the effects, then the rest and the skill chains; the boosts by element, skill type, weapon,
      #   skill, critical and counter, then the rest. formula tells how several sources combine, nil
      #   for one; times how often a kind the game applies one by one applies. nil while the
      #   framework runs without its DLL.
      def self.applied_effects(actor)
        Engine::AppliedEffects.read(actor)
      end
    end

    module Engine
      # Gathers what a character's features are, hands them to C# to combine as the game does
      # (AppliedEffectsTopics), and names each total with the game's own naming methods.
      #
      # Floats and Symbols cannot cross the bridge, so a feature's data id and value cross packed, see
      # pack.
      module AppliedEffects
        # The topic that combines the features, AppliedEffectsTopics.CombineTopic in C#.
        COMBINE_TOPIC = "game.effects.combine"

        # The topic that sorts the named effects, AppliedEffectsTopics.OrderTopic in C#.
        ORDER_TOPIC = "game.effects.order"

        # Each kind of skill cost: its category, the character's rate of every skill and the game's
        # name of the kind.
        COSTS = [["HP", :hp_cost_rate, :HP], ["MP", :mcr, :MP], ["SP", :tp_cost_rate, :TP]]

        # The feature and the data id that give a skill a cost rate of its own.
        OWN_COST = ["FEATURE_BATTLER_ABILITY", "Battler.SKILL_COST_RATE"]

        # The prefix of the game's feature codes among its constants.
        CODE_PREFIX = "FEATURE_"

        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "game"

        # Reads what a character's features add up to, see UI::Game.applied_effects.
        #
        # @param actor [Game_Actor] The character.
        # @return [Hash, nil] The skill types, effects and boosts; nil without the DLL or when the
        #   game lacks what it reads.
        def self.read(actor)
          return nil unless actor && Mod_Framework.available?

          features = features_of(actor)
          combined = Mod_Framework.bridge.call(COMBINE_TOPIC, request(actor, features))
          return log_once(:combine, "what the features of #{Game.actor_ref(actor)} add up to could not be read, see the bridge's lines") unless combined.is_a?(Hash)

          effects = named(combined["effects"], features).map { |category, text, formula| [category, text, formula, 1] } + combined["lines"]
          boosts = named(combined["boosts"], features)
          ordered = Mod_Framework.bridge.call(ORDER_TOPIC, { "effects" => effects, "boosts" => boosts })
          return log_once(:order, "the effects of #{Game.actor_ref(actor)} could not be sorted, see the bridge's lines") unless ordered.is_a?(Hash)

          { :skill_types => skill_types(actor), :effects => ordered["effects"], :boosts => ordered["boosts"] }
        rescue => e
          log_once([:read, e.class], "reading what the features of a character add up to FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
          nil
        end

        # Builds the request of the combine topic: the game's constants and naming methods and the
        # character's features, skill types and skill costs.
        #
        # @param actor [Game_Actor] The character.
        # @param features [Array<RPG::BaseItem::Feature>] Its features.
        # @return [Hash] The request.
        def self.request(actor, features)
          { "constants" => constants, "namers" => namers.map { |code, method| [code, method.to_s] },
            "features" => features.map { |feature| [feature.code, pack(feature.data_id), pack(feature.value)] },
            "skill_types" => skill_type_names, "costs" => costs(actor) }
        end
        private_class_method :request

        # Lists every feature of a character, code by code as the game reads them, from what gives
        # the character features, gathered once.
        #
        # @param actor [Game_Actor] The character.
        # @return [Array<RPG::BaseItem::Feature>] The features.
        def self.features_of(actor)
          codes = constants.select { |name, _value| name.start_with?(CODE_PREFIX) }.map { |_name, value| value }.uniq
          objects = actor.feature_objects
          source = objects.respond_to?(:features) ? objects : actor
          codes.map { |code| Array(source.features(code)) }.flatten
        end
        private_class_method :features_of

        # Reads the game's feature codes and data ids by name, once: NWFeature's codes as
        # FEATURE_ATK_TIMES and the data ids of its modules as Battler.TP_COST_RATE.
        #
        # @return [Hash{String => Integer}] The constants.
        def self.constants
          @constants ||= begin
            found = {}
            if Object.const_defined?(:NWFeature)
              ::NWFeature.constants.each do |name|
                value = ::NWFeature.const_get(name)
                found[name.to_s] = value if value.is_a?(Integer)
                next unless value.is_a?(Module)

                value.constants.each do |inner|
                  id = value.const_get(inner)
                  found["#{name}.#{inner}"] = id if id.is_a?(Integer)
                end
              end
            end
            found
          end
        end
        private_class_method :constants

        # Reads the game's naming method of each feature code, once, as its equipment screens name
        # features.
        #
        # @return [Hash{Integer => Symbol}] The methods by code; empty in a game without them.
        def self.namers
          @namers ||= namer.respond_to?(:enchant_method_table) ? namer.enchant_method_table : {}
        end
        private_class_method :namers

        # An item whose methods name features the way the game's equipment screens do.
        #
        # @return [RPG::BaseItem] The item.
        def self.namer
          @namer ||= ::RPG::BaseItem.new
        end
        private_class_method :namer

        # Reads the skill types' names, as the game's text shows them.
        #
        # @return [Array<String, nil>] Each name by its id.
        def self.skill_type_names
          Array($data_system ? $data_system.skill_types : nil).map { |name| name ? EquipInfo.plain(name) : nil }
        end
        private_class_method :skill_type_names

        # Reads the skill types a character can use, and whether each is sealed.
        #
        # @param actor [Game_Actor] The character.
        # @return [Array<Array>] Each [name, sealed].
        def self.skill_types(actor)
          names = skill_type_names
          actor.added_skill_types.sort.map { |id| [names[id].to_s, actor.skill_type_sealed?(id) ? true : false] }
        end
        private_class_method :skill_types

        # Reads the rates the game prices a character's skills with, per kind of cost: every skill's,
        # each skill type's of the skills it knows, and each skill's that has one of its own.
        #
        # @param actor [Game_Actor] The character.
        # @return [Array<Array>] Per kind [category, every skill's rate, [[skill type, rate], ...],
        #   [[skill, [[skill type, rate], ...], own rate], ...]], the rates packed.
        def self.costs(actor)
          return [] unless actor.respond_to?(:stype_cost_rate) && actor.respond_to?(:skill_cost_rate)

          names = skill_type_names
          skills = actor.skills.reject { |skill| EquipInfo.plain(skill.name).empty? }
          stypes = skills.map { |skill| stypes_of(skill) }.flatten.uniq.sort
          own_ids = own_cost_ids(actor)
          own = skills.select { |skill| own_ids.include?(skill.id) }
          COSTS.select { |_category, method, _type| actor.respond_to?(method) }.map do |category, method, type|
            types = stypes.map { |id| [names[id].to_s, pack(actor.stype_cost_rate(id, type))] }
            owned = own.map do |skill|
              [EquipInfo.plain(skill.name), stypes_of(skill).map { |id| [names[id].to_s, pack(actor.stype_cost_rate(id, type))] }, pack(actor.skill_cost_rate(skill.id, type))]
            end
            [category, pack(actor.send(method)), types, owned]
          end
        end
        private_class_method :costs

        # Tells a skill's types, the several Paradox gives some skills.
        #
        # @param skill [RPG::Skill] The skill.
        # @return [Array<Integer>] The types.
        def self.stypes_of(skill)
          skill.respond_to?(:stypes) ? Array(skill.stypes) : [skill.stype_id]
        end
        private_class_method :stypes_of

        # Tells the skills that have a cost rate of their own.
        #
        # @param actor [Game_Actor] The character.
        # @return [Array<Integer>] Their ids.
        def self.own_cost_ids(actor)
          code, id = OWN_COST.map { |name| constants[name] }
          return [] unless code && id

          objects = actor.feature_objects
          (objects.respond_to?(:features) ? objects : actor).features(code).select { |feature| feature.data_id == id && feature.value.is_a?(Hash) }.map { |feature| feature.value[:id] }.uniq
        end
        private_class_method :own_cost_ids

        # Names the entries the combine topic answered with the game's naming methods: each feature
        # as it is, or with the combined value in place of its own.
        #
        # @param entries [Array<Array>] Each [category, feature's place, combined, value, formula].
        # @param features [Array<RPG::BaseItem::Feature>] The features sent.
        # @return [Array<Array>] Each [category, text, formula], a feature with several names once
        #   per name.
        def self.named(entries, features)
          Array(entries).map do |category, place, combined, value, formula|
            feature = features[place]
            next [] unless feature

            names_of(feature.code, feature.data_id, combined ? unpack(value) : feature.value).map { |text| [category, text, formula] }
          end.flatten(1)
        end
        private_class_method :named

        # Names a feature as the game's equipment screens do, without the game's escape codes.
        #
        # @param code [Integer] The feature's code.
        # @param data_id [Integer] Its data id.
        # @param value [Object] Its value.
        # @return [Array<String>] Its names; empty where the game names none.
        def self.names_of(code, data_id, value)
          method = namers[code]
          return [] unless method

          names = namer.send(method, ::RPG::BaseItem::Feature.new(code, data_id, value))
          Array(names).flatten.compact.map { |name| EquipInfo.plain(name).strip.gsub(LABEL_COLON, ": ") }.reject { |name| name.empty? }
        rescue => e
          log_once([:name, code, data_id, e.class], "the game could not name a feature of code #{code} and data id #{data_id}: #{Logging.failure(e)}")
          []
        end
        private_class_method :names_of

        # The colon after a word that starts a feature's name, such as "Battle Start:50% SP", with
        # the room after it, which the game writes as none or two spaces.
        LABEL_COLON = /(?<=[A-Za-z]):[ ]*(?=\S)/

        # Packs a feature's data id or value for the bridge: a Float as ["f", text], a Symbol as
        # ["y", name], a String as ["t", text], an Array as ["a", items], a Hash as
        # ["h", [[key, value], ...]] and any other object as ["o", nil], which C# leaves as it is.
        #
        # @param value [Object] The value.
        # @return [Object] The packed value.
        def self.pack(value)
          case value
          when Integer, true, false, nil then value
          when Float then ["f", value.to_s]
          when Symbol then ["y", value.to_s]
          when String then ["t", value]
          when Array then ["a", value.map { |item| pack(item) }]
          when Hash then ["h", value.map { |key, item| [pack(key), pack(item)] }]
          else ["o", nil]
          end
        end

        # Unpacks a value C# combined, see pack.
        #
        # @param value [Object] The packed value.
        # @return [Object] The value.
        def self.unpack(value)
          return value unless value.is_a?(Array) && value.size == 2

          tag, content = value
          case tag
          when "f" then content.to_f
          when "y" then content.to_sym
          when "t" then content
          when "a" then content.map { |item| unpack(item) }
          when "h" then Hash[content.map { |key, item| [unpack(key), unpack(item)] }]
          end
        end
      end
    end
  end
end
