#----------------------------------------------------------------
#  battle_status_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Created
#
#----------------------------------------------------------------

# Covers the status windows of a battle (game_battle.rbx) and the kept max values they compare
# (game_serials.rbx) in a booted game whose characters work their max HP out as Paradox does: from
# a level, gear, states, buffs and, in a battle, what the other members add, the gear and the
# states through the game's own cache. In a battle that goes on a window draws anew in the step in
# which one of them changes and works out no max value in between, with every hook on its update
# still running.

require_relative "game_lists_support"
require_relative "layer_support"

# Defines the game's battlers, their cache, its party and its status window as far as a max value
# and the window's update reach, each change as the game makes it: hp=, a state and a buff refresh
# the character, a fallen character's buffs go without a refresh, the members' list refreshes itself.
DEFINE_BATTLE = lambda do
  define_game_lists
  Object.class_eval <<-RUBY
    module CacheActorFeatures
      def self.init; @cache = {}; end
      def self.init_actor(actor); @cache[actor] = {}; end
      def self.of(actor, name); (@cache[actor] ||= {})[name] ||= yield; end
      init
    end
    class Game_BattlerBase
      attr_reader :hp, :mp, :tp
      def initialize; @hp = 100; @mp = 30; @tp = 0; @states = []; clear_buffs; end
      def clear_buffs; @buffs = [0] * 8; end
      def param(id)
        $max_reads += 1
        value = (level * 10 + CacheActorFeatures.of(self, :gear) { @gear }) * (1.0 + @buffs[id] * 0.25)
        value *= 1.0 - CacheActorFeatures.of(self, :states) { @states.size } * 0.1
        value *= $game_party.all_members.reject { |each| each.equal?(self) }.inject(1.0) { |sum, each| sum + each.boost } if $game_party.in_battle
        value.to_i
      end
      def mhp; param(0); end
      def mmp; param(1); end
      def hp=(hp); @hp = hp; refresh; end
      def mp=(mp); @mp = mp; refresh; end
      def tp=(tp); @tp = tp; end
      def refresh; end
    end
    class Game_Battler < Game_BattlerBase
      def add_state(id); @states << id; refresh; end
      def remove_state(id); @states.delete(id); refresh; end
      def clear_states; @states = []; end
      def add_buff(id); @buffs[id] += 1; refresh; end
      def remove_all_buffs; clear_buffs; end
    end
    class Game_Actor < Game_Battler
      attr_reader :id, :name, :level
      def initialize(id, name); @id = id; @name = name; @level = 10; @gear = 0; super(); end
      def boost; CacheActorFeatures.of(self, :boost) { @gear == 50 ? 0.5 : 0.0 }; end
      def change_equip(_slot, gear); @gear = gear; refresh; end
      def refresh; CacheActorFeatures.init_actor(self); super; end
    end
    class Game_Actors
      def initialize(*actors); @data = {}; actors.each { |actor| @data[actor.id] = actor }; end
      def [](id); @data[id]; end
    end
    class Game_Unit
      attr_reader :in_battle
      def on_battle_start; @in_battle = true; end
      def on_battle_end; @in_battle = false; end
    end
    class Game_Party < Game_Unit
      class BattleMember
        def initialize; @data = []; end
        def set(ids); @data = ids; refresh; end
        def refresh; end
        def map(&block); @data.map(&block); end
      end
      attr_reader :actors
      def initialize; @actors = BattleMember.new; end
      def all_members; @actors.map { |id| $game_actors[id] }; end
    end
    class Scene_Battle; end
    class Window_BattleActorStatus < Window_Base
      attr_reader :shown, :ticks
      def initialize(x, y); super(x, y, 160, 96); create_contents; refresh; end
      def actor=(actor)
        return if @actor == actor
        @actor = actor
        refresh
      end
      def update
        super
        return unless @actor

        refresh if @hp != @actor.hp || @mp != @actor.mp || @mhp != @actor.mhp || @mmp != @actor.mmp
        @hp = @actor.hp
        @mp = @actor.mp
        @mhp = @actor.mhp
        @mmp = @actor.mmp
      end
      def refresh
        contents.clear
        @shown = @actor && [@actor.hp, @actor.mhp, @actor.mp]
      end
    end
  RUBY
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => DEFINE_BATTLE) do
    $max_reads = 0
    ana = Game_Actor.new(1, "Ana")
    bea = Game_Actor.new(2, "Bea")
    $game_actors = Game_Actors.new(ana, bea)
    $game_party = Game_Party.new
    $game_party.actors.set([1])
    $game_party.on_battle_start
    updates = 0
    Mod_Framework::Hooks.after(Window_BattleActorStatus, :update, "a mod") { updates += 1 }
    window = Window_BattleActorStatus.new(0, 0)
    window.actor = ana
    # Runs a step of the battle and tells what the window shows after it.
    step = lambda do
      window.update
      window.shown
    end
    2.times { step.call }

    reads = $max_reads
    updates = 0
    10.times { step.call }
    check("while nothing changes the window works out no max value, and the hooks on its update run on [max values worked out, updates followed]",
          [$max_reads - reads, updates], [0, 10])

    # Each change shows in the very next step, as the game draws it.
    changes = {}
    changes[:hp] = (ana.hp = 80; step.call)
    changes[:mp] = (ana.mp = 12; step.call)
    changes[:buff] = (ana.add_buff(0); step.call)
    changes[:state] = (ana.add_state(4); step.call)
    changes[:state_gone] = (ana.remove_state(4); step.call)
    changes[:gear] = (ana.change_equip(0, 20); step.call)
    changes[:buffs_cleared] = (ana.remove_all_buffs; step.call)
    check("HP, MP, a buff, a state and its end, gear and buffs cleared without a refresh each show in the same step [HP, max HP, MP]", changes,
          { :hp => [80, 100, 30], :mp => [80, 100, 12], :buff => [80, 125, 12], :state => [80, 112, 12], :state_gone => [80, 125, 12], :gear => [80, 150, 12],
            :buffs_cleared => [80, 120, 12] })

    # What the others of the party add to Ana's max HP, in a battle only.
    joined = {}
    bea.change_equip(0, 50)
    joined[:out] = step.call
    $game_party.actors.set([1, 2])
    joined[:joins] = step.call
    bea.change_equip(0, 0)
    joined[:takes_it_off] = step.call
    bea.change_equip(0, 50)
    joined[:puts_it_on] = step.call
    $game_party.on_battle_end
    joined[:battle_over] = step.call
    $game_party.on_battle_start
    joined[:next_battle] = step.call
    check("a member who joins and the gear that member changes move the others' max HP in the same step, and so do the battle's end and the next one's start [HP, max HP, MP]", joined,
          { :out => [80, 120, 12], :joins => [80, 180, 12], :takes_it_off => [80, 120, 12], :puts_it_on => [80, 180, 12], :battle_over => [80, 120, 12],
            :next_battle => [80, 180, 12] })
  end
end
