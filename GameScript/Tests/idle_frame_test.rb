#----------------------------------------------------------------
#  idle_frame_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-02: Checked that the screen layer wraps none of the originals the map zoom's hooks keep
#      Paulinchen  2026-11-18: Counted the objects of an idle frame of the rebuilt Gem screen with its fifteen sockets
#                            - Counted the objects of a map frame with the map zoom at 100%
#      Paulinchen  2026-11-11: Loaded the Mod Collection's Equipment Window from Bundled
#      Paulinchen  2026-11-08: Read the samples from their .rb files
#      Paulinchen  2026-11-05: Created
#
#----------------------------------------------------------------

# Covers the objects the framework's scripts make in an idle frame, in a booted game against
# FakeTree: the Mod Collection's Equipment Window open and nothing pressed, as the in-game suite probes it;
# the rebuilt Gem screen, whose fifteen sockets a part follows, most of them out of sight; and a map frame with the map zoom at 100%, whose hero and map spriteset make no object at all.
# Every object brings the game's next garbage collection closer.

require "objspace"
require_relative "scene_views_support"

# The idle frames counted.
IDLE_FRAMES = 30

# The most objects the framework's scripts may make in an idle frame here, under Ruby 3.3; the
# game's Ruby 1.9 makes more of the same, such as every Float.
MOST_OBJECTS = 12

# The most objects an idle frame of a rebuilt game screen may make there: the game's scene runs
# too, and the hooks on its windows and the game's key help line add their own.
MOST_SCREEN_OBJECTS = 36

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

# Defines the game's Gem screen of a member as far as the framework reaches into it: its help, the
# gem's description and fifteen sockets one under another in a viewport that shows four, the
# first with the cursor.
def define_gem_scene
  Object.class_eval <<-RUBY
    class Window_Socket < Window_Base
      def initialize(index); super(0, index * 78, 640, 78); create_contents; draw_text(4, 0, 200, 24, "Socket \#{index + 1}"); end
      def cursor_rect; @cursor_rect ||= CursorRect.new; end
    end
    class Scene_EquipStoneActor < Scene_MenuBase
      def start
        super
        @help_window = Window_Help.new
        @help_window.set_text("Pick a socket.")
        @stones_help_window = Window_Help.new
        @socket_viewport = Viewport.new(0, 72, 640, 312)
        @socket_windows = (0...15).map { |index| Window_Socket.new(index).tap { |socket| socket.viewport = @socket_viewport } }
        @socket_windows[0].cursor_rect.set(Rect.new(0, 0, 60, 24))
      end
    end
  RUBY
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
  boot_tree(tree_dll(tree), :game => lambda { define_game_lists }, :plugins => lambda { define_item_scene; define_gem_scene }) do
    [:Scene_Map, :Scene_Equip].each { |name| Object.const_set(name, Class.new(Scene_Base)) unless Object.const_defined?(name) }
    luka = equip_party
    load_mod("Patch/Equipment_Window.rb", equipment_window_source)
    equipment = Mod_Framework::UI.open(Equipment_Window::EquipWindow, actor: luka)
    40.times { frame }
    each_frame = (framework_objects(IDLE_FRAMES) / IDLE_FRAMES.to_f).round
    check("an idle frame of the Equipment Window makes at most #{MOST_OBJECTS} objects in the framework's scripts", each_frame <= MOST_OBJECTS ? :within : each_frame, :within)
    equipment.close

    # The game defines its scenes before the framework loads; here the stand-ins come after it.
    Mod_Framework::GameScreens.install
    SceneManager.snapshot_for_background
    gem = start_scene(Scene_EquipStoneActor)
    40.times { frame }
    each_frame = (framework_objects(IDLE_FRAMES) / IDLE_FRAMES.to_f).round
    check("an idle frame of the rebuilt Gem screen with fifteen sockets makes at most #{MOST_SCREEN_OBJECTS} objects in the framework's scripts",
          [Mod_Framework::UI::Engine::Layer.tops.last.id, each_frame <= MOST_SCREEN_OBJECTS ? :within : each_frame], ["mf_gem_screen", :within])
    gem.terminate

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
