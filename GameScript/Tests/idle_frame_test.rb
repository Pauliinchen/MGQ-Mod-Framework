#----------------------------------------------------------------
#  idle_frame_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-02: Checked that the screen layer wraps none of the originals the map zoom's hooks keep
#      Paulinchen  2026-11-18: Counted the objects of a map frame with the map zoom at 100%
#      Paulinchen  2026-11-11: Loaded the Mod Collection's Equipment Window from Bundled
#      Paulinchen  2026-11-08: Read the samples from their .rb files
#      Paulinchen  2026-11-05: Created
#
#----------------------------------------------------------------

# Covers the objects the framework's scripts make in an idle frame, in a booted game against
# FakeTree: the Mod Collection's Equipment Window open and nothing pressed, as the in-game suite probes it;
# and a map frame with the map zoom at 100%, whose hero and map spriteset make no object at all.
# Every object brings the game's next garbage collection closer.

require "objspace"
require_relative "game_lists_support"
require_relative "layer_support"
require_relative "equip_support"

# The idle frames counted.
IDLE_FRAMES = 30

# The most objects the framework's scripts may make in an idle frame here, under Ruby 3.3; the
# game's Ruby 1.9 makes more of the same, such as every Float.
MOST_OBJECTS = 12

# Counts the objects the framework's scripts make over a number of frames.
#
# @param frames [Integer] The frames.
# @return [Integer] The objects, made in a file of the framework's scripts.
def framework_objects(frames)
  GC.disable
  ObjectSpace.trace_object_allocations { frames.times { frame } }
  count = 0
  ObjectSpace.each_object { |object| count += 1 if ObjectSpace.allocation_sourcefile(object).to_s.end_with?(".rbx") }
  count
ensure
  GC.enable
end

# Counts the objects a block makes over a number of runs, wherever they are made, after a first
# run that fills Ruby's caches of the methods it calls.
#
# @param runs [Integer] The runs.
# @return [Integer] The objects.
def objects_made(runs)
  GC.disable
  counts = [1, runs].map do |each|
    before = GC.stat(:total_allocated_objects)
    each.times { yield }
    GC.stat(:total_allocated_objects) - before
  end
  counts.last
ensure
  GC.enable
end

# Defines the game's map, hero and map spriteset as far as the map zoom hooks them, each doing
# nothing, the save the zoom keeps at 100% and the frame's count.
def define_map
  Object.class_eval <<-RUBY
    class Game_Map; def setup(_map_id); end; end
    class Game_CharacterBase; def screen_x; 48; end; def screen_y; 64; end; end
    class Game_Player < Game_CharacterBase; def perform_transfer; end; end
    class Spriteset_Map
      def create_viewports; @viewport1 = nil; end
      def update_characters; end
      def update_viewports; end
      def update; update_characters; update_viewports; end
    end
    def DataManager.save_game(_index); true; end
    def Graphics.frame_count; 0; end
  RUBY
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => lambda { define_game_lists }) do
    [:Scene_Map, :Scene_Equip].each { |name| Object.const_set(name, Class.new(Scene_Base)) unless Object.const_defined?(name) }
    luka = equip_party
    load_mod("Patch/Equipment_Window.rb", equipment_window_source)
    Mod_Framework::UI.open(Equipment_Window::EquipWindow, actor: luka)
    40.times { frame }
    each_frame = (framework_objects(IDLE_FRAMES) / IDLE_FRAMES.to_f).round
    check("an idle frame of the Equipment Window makes at most #{MOST_OBJECTS} objects in the framework's scripts", each_frame <= MOST_OBJECTS ? :within : each_frame, :within)

    define_map
    Mod_Framework::MapZoom.install
    hero = Game_Player.new
    spriteset = Spriteset_Map.new
    made = objects_made(IDLE_FRAMES) do
      hero.screen_x
      hero.screen_y
      spriteset.update
    end
    check("a map frame with the map zoom at 100% makes no object in the hero's place or the map's spriteset", made, 0)
  end
end
