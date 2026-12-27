#----------------------------------------------------------------
#  battle_start_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Covered the title, which has no frame count
#      Paulinchen  2026-12-26: Created
#
#----------------------------------------------------------------

# Covers the copy of the game a retry goes back to (game_battle.rbx): made once a battle, as its scene
# starts, with the game as it is then; the battle's start takes it in place of a copy of its own, any
# other data it copies is copied, and a battle whose copy failed, or that waited or had a switch
# changed before it started, makes the game's own.

require_relative "game_lists_support"
require_relative "layer_support"

# Defines the battle's start as far as the copy reaches, noting each copy of the game.
DEFINE_START = lambda do
  define_game_lists
  Object.class_eval <<-RUBY
    class Game_Party
      attr_accessor :gold, :in_battle
      def initialize; @gold = 10; end
    end
    module DataManager
      def self.make_save_contents
        $copied << SceneManager.scene.moment
        raise "no contents" if $no_contents.to_i > 0 && ($no_contents -= 1)
        { :system => 1, :party => $game_party, :troop => 2, :switches => $game_switches, :moment => SceneManager.scene.moment }
      end
    end
    module BattleManager
      class << self; attr_reader :retry_data, :other; end
      def self.battle_start
        @other = Marshal.dump({ :party => 5 })
        @retry_data = Marshal.dump(DataManager.make_save_contents)
        $game_party.gold += 100
        $game_party.in_battle = true
      end
    end
    module Graphics; def self.frame_count; 0 + $frame; end; end
    class Game_Switches; def initialize; @data = [nil, false]; end; def on; @data[1] = true; end; def on?; @data[1]; end; end
    class Game_Variables; def initialize; @data = [nil, 3]; end; end
  RUBY
end

# Defines the battle's scene, once the boot has set the game's scenes up.
DEFINE_SCENE = lambda do
  Object.class_eval <<-RUBY
    class Scene_Base; def post_start; $frame += 30 if $frame; end; end
    class Scene_Battle < Scene_Base
      attr_reader :moment
      def start; @moment = :made; end
      def post_start; super; $game_party.in_battle ? @moment = :goes_on : battle_start; end
      def battle_start; @moment = :moves; $held_up.call if $held_up; BattleManager.battle_start; end
    end
  RUBY
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => DEFINE_START, :plugins => DEFINE_SCENE) do
    # Starts a battle's scene and the battle in it, and tells the gold a retry goes back to and the moment it
    # was copied at.
    battle = lambda do
      $copied = []
      $game_party.in_battle = false
      $scene_now = Scene_Battle.new
      SceneManager.scene.start
      SceneManager.scene.post_start
      [:party, :moment].map { |part| Marshal.load(BattleManager.retry_data)[part] }.map { |part| part.is_a?(Symbol) ? part : part.gold }
    end
    # The title, where the game's Graphics.frame_count raises as it has no count yet.
    $scene_now = Scene_Base.new
    SceneManager.scene.post_start
    frame
    check("the title notes no frame for a retry, which only a battle's copy needs [failures]", $logged.grep(/game battle failed/), [])

    $frame = 0
    $game_switches = Game_Switches.new
    $game_variables = Game_Variables.new
    $game_party = Game_Party.new
    first = battle.call
    second = battle.call
    check("a retry goes back to the game as the battle's scene was made, in each battle, and what else the start copies is its own [the gold and the moment of both, other data]",
          [first, second, Marshal.load(BattleManager.other)], [[10, :made], [110, :made], { :party => 5 }])

    $held_up = lambda { $frame += 1; $game_party.gold += 5 }
    waited = battle.call
    $held_up = lambda { $game_switches.on }
    changed = battle.call << Marshal.load(BattleManager.retry_data)[:switches].on?
    $held_up = nil
    check("a battle that waited, or had a switch changed, before it started goes back to the game as it started [the gold, the moment, the switch]",
          [waited, changed], [[215, :moves], [315, :moves, true]])

    $no_contents = 1
    failed = [battle.call, $copied]
    SceneManager.scene.post_start
    check("a copy that fails is left to the battle's start, and the scene of a battle that goes on makes none [the gold, the moments the game was copied at]",
          [failed, $copied.size], [[[$game_party.gold - 100, :moves], [:made, :moves]], 2])
  end
end
