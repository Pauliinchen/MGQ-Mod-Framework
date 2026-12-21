#----------------------------------------------------------------
#  idle_frame_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-21: Loaded the framework's Equipment Window of UI Additions
#      Paulinchen  2026-12-11: Checked that a picture disposed makes no object in the picture cache's ownership
#      Paulinchen  2026-12-09: Left the lists of arguments of the frame times' calls of the DLL out of the objects counted
#      Paulinchen  2026-12-02: Checked that an idle key help works out its keys no more
#                            - Counted objects with the collector off only up to a count of objects
#                            - Checked that no key going down leaves the buttons unwalked for their hotkeys
#                            - Checked that a picture asked of the game's cache makes no object in the fix of its size
#                            - Checked that a game window dressed and kept at its anchor makes no object
#                            - Checked that a game method followed before and after makes no object
#                            - Checked that the party's readers wrapped for the screens to look at only make no object
#                            - Checked that asking for the keys of the hotkeys makes no object
#                            - Checked that a map frame at 50% makes no object in the view's size and the events near it
#                            - Checked that a map back at 100% after a zoom runs the game's own camera and characters and makes no object
#                            - Checked that the screen layer wraps none of the originals the map zoom's hooks keep
#                            - Counted the objects of the hooks on the methods the game's map calls every frame
#                            - Counted the objects of a map frame the screen layer runs in the game's space from the UI's
#      Paulinchen  2026-11-18: Counted the objects of an idle frame of the rebuilt Gem screen with its fifteen sockets
#                            - Counted the objects of a map frame with the map zoom at 100%
#      Paulinchen  2026-11-11: Loaded the Mod Collection's Equipment Window from Bundled
#      Paulinchen  2026-11-08: Read the samples from their .rb files
#      Paulinchen  2026-11-05: Created
#
#----------------------------------------------------------------

# Covers the objects the framework's scripts make in an idle frame, in a booted game against
# FakeTree: the hooks on what the game's map calls every frame, the hero's dash and walk and a
# message with its choices, make none; the framework's Equipment Window open with nothing
# pressed stays within a few, as the in-game suite probes it, and looks through none of its buttons
# for their hotkeys while no key goes down, nor works out the keys of its key help again, and so
# does the rebuilt Gem screen,
# whose fifteen sockets a part follows, most of them out of sight; and a map frame with the map
# zoom at 100% makes none in its hero and map spriteset, nor once the screen layer runs the
# spriteset in the game's space from the UI's, which wraps none of the originals the map zoom's
# hooks keep, as each wrap adds a call to every frame; nor zoomed out, as the camera reads the view's
# size and every event asks whether it is near the view; nor after the map zoomed out and back, when
# the game's own camera and characters run again. Asking for the keys of the hotkeys, as every
# frame does, makes none either, nor does a game method a mod follows before and after, nor a game
# window dressed in its look and kept at the anchor a patch gave it, nor a picture asked of the
# game's cache, whose size the framework checks, nor do the
# party's readers the screens to look at only wrap for the session. Every object brings the game's
# next garbage collection closer.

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

# The hotkeys whose keys a frame asks for: the notices' answers and the jump hotkey.
ASKED_HOTKEYS = [:accept, :decline, :list_jump]

# The picture the game asks its cache for.
PICTURE = "Graphics/Pictures/Probe"

# The members of the party the screens to look at only read.
NO_MEMBERS = [].freeze

# The script of the frame times, whose calls of the DLL each make the list of their arguments in
# Win32API, a cost of the timing measured in the game, not of the code it times.
FRAME_TIMES = "frame_times.rbx"

# Counts the objects the framework's scripts make while a block runs, and the lists of arguments
# a call made here makes for a wrap.
#
# @yield The block.
# @return [Integer] The objects, made in a file of the framework's scripts, but the lists of
#   arguments made in FRAME_TIMES, or here.
def framework_objects
  ObjectSpace.trace_object_allocations_clear
  counting = lambda do
    count = 0
    ObjectSpace.each_object do |object|
      file = ObjectSpace.allocation_sourcefile(object).to_s
      count += 1 if (file.end_with?(".rbx") && !(file.end_with?(FRAME_TIMES) && object.is_a?(Array))) || file == __FILE__
    end
    count
  end
  without_collector(counting) { ObjectSpace.trace_object_allocations { yield } }
end

# Counts every object a block makes, also those Ruby makes for itself, such as for instance_exec,
# less those counting makes.
#
# @yield The block, run once before it is counted.
# @return [Integer] The objects.
def all_objects
  counting = GC.stat(:total_allocated_objects)
  counting = GC.stat(:total_allocated_objects) - counting
  yield
  before = GC.stat(:total_allocated_objects)
  yield
  GC.stat(:total_allocated_objects) - before - counting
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

# Defines the game's map, hero, events and map spriteset as far as the map zoom hooks them, a map
# of 60x60 tiles whose camera sits at its corner, the save the zoom keeps at 100% and the frame's
# count.
def define_map
  Object.class_eval <<-RUBY
    class Game_Map
      attr_reader :display_x, :display_y
      def initialize; @display_x = @display_y = @parallax_x = @parallax_y = 0; end
      def setup(_map_id); end
      def map_id; 23; end
      def width; 60; end
      def height; 60; end
      def loop_horizontal?; false; end
      def loop_vertical?; false; end
      def scrolling?; false; end
      def screen_tile_x; 20; end
      def screen_tile_y; 15; end
      def set_display_pos(x, y); @display_x = [[x, 0].max, 40].min; @display_y = [[y, 0].max, 45].min; end
      def adjust_x(x); x - @display_x; end
      def adjust_y(y); y - @display_y; end
      %w[scroll_down scroll_up scroll_right scroll_left].each { |name| define_method(name) { |_distance| nil } }
    end
    class Game_CharacterBase; def screen_x; 48; end; def screen_y; 64; end; def real_x; 1; end; def real_y; 2; end; end
    class Game_Player < Game_CharacterBase
      def perform_transfer; end
      def center_x; (Graphics.width / 32 - 1) / 2.0; end
      def center_y; (Graphics.height / 32 - 1) / 2.0; end
    end
    class Game_Event < Game_CharacterBase
      attr_writer :real_x
      def real_x; @real_x || 1; end
      def near_the_screen?(dx = 12, dy = 8); true; end
    end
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

# Defines Paradox's picture cache as far as the framework fixes it: each picture asked for checks
# the cache's size first.
def define_picture_cache
  Cache.instance_variable_set(:@cache, PICTURE => Bitmap.new(1, 1))
  def Cache.check_filesize; nil; end
  def Cache.normal_bitmap(path); check_filesize; @cache[path]; end
end

# Defines the game's characters and party as far as the screens to look at only wrap them.
def define_party
  Object.class_eval <<-RUBY
    class Game_Actor; end
    class Game_Actors; def [](_id); nil; end; end
    class Game_Party
      def members; NO_MEMBERS; end
      def menu_actor; nil; end
      def menu_actor=(_actor); end
      def menu_actor_next; end
      def menu_actor_prev; end
    end
    class Game_Player; def reserve_transfer(_map_id, _x, _y); end; end
  RUBY
end

in_game_folder do
  tree = FakeTree.new
  game = lambda do
    define_game_lists
    Object.class_eval "class Game_CharacterBase; end; class Game_Player < Game_CharacterBase; def dash?; Input.press?(:A); end; def move_by_input; Input.dir4; end; end"
  end
  boot_tree(tree_dll(tree), :game => game, :plugins => lambda { define_item_scene; define_gem_scene }) do
    hero = Game_Player.new
    message = Window_Message.new
    message.choices = Window_Selectable.new(0, 0, 200, 100)
    map_frame = lambda { IDLE_FRAMES.times { hero.dash?; hero.move_by_input; message.update } }
    map_frame.call
    check("the hooks on what the game's map calls every frame make no object", framework_objects(&map_frame), 0)

    # The frame's hotkeys, the notices and every button that shows its key ask for keys in both
    # layouts every frame.
    hotkeys = Mod_Framework::Hotkeys
    keys_frame = lambda { IDLE_FRAMES.times { ASKED_HOTKEYS.each { |action| hotkeys.code(action); hotkeys.code(action, :wasd) } } }
    keys_frame.call
    check("asking for the keys of the hotkeys in both layouts makes no object while no key changes", framework_objects(&keys_frame), 0)

    # A mod follows a game method of two arguments, as the game calls it every frame, with a block
    # before it that takes none and one after it that takes both.
    followed = Class.new { def place(x, y); x + y; end }
    Mod_Framework::Hooks.before(followed, :place, "Idle test") { @placing = true }
    Mod_Framework::Hooks.after(followed, :place, "Idle test") { |x, _y| @placed = x }
    probe = followed.new
    follow_frame = lambda { IDLE_FRAMES.times { probe.place(1, 2) } }
    check("a game method followed before and after makes no object, its blocks run on it with its arguments",
          [all_objects(&follow_frame), probe.place(3, 4), probe.instance_variable_get(:@placed)], [0, 7, 3])

    [:Scene_Map, :Scene_Equip].each { |name| Object.const_set(name, Class.new(Scene_Base)) unless Object.const_defined?(name) }
    luka = equip_party
    load_mod(EQUIPMENT_WINDOW_FILE, equipment_window_source)
    equipment = Mod_Framework::UI.open(Equipment_Window::EquipWindow, actor: luka)
    40.times { frame }
    each_frame = (framework_objects { IDLE_FRAMES.times { frame } } / IDLE_FRAMES.to_f).round
    check("an idle frame of the Equipment Window makes at most #{MOST_OBJECTS} objects in the framework's scripts", each_frame <= MOST_OBJECTS ? :within : each_frame, :within)
    walked = 0
    counting = true
    Mod_Framework::UI::Engine::ButtonHotkeys.singleton_class.prepend(Module.new { define_method(:press_in) { |*args| walked += 1 if counting; super(*args) } })
    IDLE_FRAMES.times { frame }
    counting = false
    check("the buttons of the Equipment Window are not looked through for their hotkeys while no key goes down", walked, 0)
    refreshed = 0
    counting = true
    Mod_Framework::UI::Engine::Layer.singleton_class.prepend(Module.new { define_method(:refresh_key_help) { |*args| refreshed += 1 if counting; super(*args) } })
    IDLE_FRAMES.times { frame }
    counting = false
    check("the key help of the Equipment Window works out its keys again only once what it names changed", refreshed, 0)
    equipment.close

    # The game defines its scenes before the framework loads; here the stand-ins come after it.
    Mod_Framework::GameScreens.install
    SceneManager.snapshot_for_background
    gem = start_scene(Scene_EquipStoneActor)
    40.times { frame }
    each_frame = (framework_objects { IDLE_FRAMES.times { frame } } / IDLE_FRAMES.to_f).round
    check("an idle frame of the rebuilt Gem screen with fifteen sockets makes at most #{MOST_SCREEN_OBJECTS} objects in the framework's scripts",
          [Mod_Framework::UI::Engine::Layer.tops.last.id, each_frame <= MOST_SCREEN_OBJECTS ? :within : each_frame], ["mf_gem_screen", :within])
    gem.terminate

    define_map
    Mod_Framework::MapZoom.install
    spriteset = Spriteset_Map.new
    zoom_frame = lambda { IDLE_FRAMES.times { hero.screen_x; hero.screen_y; spriteset.update } }
    zoom_frame.call
    check("a map frame with the map zoom at 100% makes no object in the hero's place or the map's spriteset", framework_objects(&zoom_frame), 0)

    # The wheel zooms out a step and back in; each step shows over its frames.
    zoom = Mod_Framework::MapZoom
    $game_map = Game_Map.new
    $game_player = hero
    event = Game_Event.new
    hooked = [[Game_Map, :screen_tile_x], [Game_Player, :center_x], [Game_CharacterBase, :screen_x], [Game_Event, :near_the_screen?]]
    own = hooked.map { |owner, name| owner.instance_method(name) }
    far = Game_Event.new
    far.real_x = 55
    zoom.go(zoom::HOME - 2)
    zoom::FRAMES.times { zoom.advance }
    zoomed_frame = lambda { IDLE_FRAMES.times { $game_map.screen_tile_x; $game_map.screen_tile_y; event.near_the_screen?; far.near_the_screen? } }
    zoomed_frame.call
    check("a map frame at 50% makes no object as the camera reads the view and the events ask whether they are near it",
          [Mod_Framework::Screen::Layer.zoom, $game_map.screen_tile_x, event.near_the_screen?, far.near_the_screen?, framework_objects(&zoomed_frame)],
          [0.5, 40.0, true, false, 0])
    zoom.go(zoom::HOME)
    zoom::FRAMES.times { zoom.advance }
    home_frame = lambda { IDLE_FRAMES.times { hero.screen_x; $game_map.screen_tile_x; hero.center_x; event.near_the_screen?; spriteset.update } }
    home_frame.call
    check("a map back at 100% after a zoom runs the game's own camera, characters and events and makes no object in them",
          [Mod_Framework::Screen::Layer.zoom, hooked.each_with_index.map { |(owner, name), index| owner.instance_method(name) == own[index] },
           framework_objects(&home_frame)], [1, [true, true, true, true], 0])

    # Above 640x480 the screen layer runs the map's spriteset in the game's space from the UI's.
    originals = Spriteset_Map.public_instance_methods(false).select { |name| Spriteset_Map.instance_method(name).original_name != name }
    Mod_Framework::Screen::Layouts.install
    check("the screen layer wraps none of the originals the map zoom's hooks keep of the map's spriteset",
          [originals.empty?, originals.select { |name| Mod_Framework::Hooks.hooked(Spriteset_Map, name) > 0 }], [false, []])
    layer = Mod_Framework::Screen::Layer
    ui_frame = lambda { IDLE_FRAMES.times { layer.in_ui { spriteset.update } } }
    ui_frame.call
    check("a map frame the screen layer runs in the game's space from the UI's makes no object in the map's spriteset", framework_objects(&ui_frame), 0)

    # Every frame dresses each game window in the look its theme names and keeps it where a patch
    # anchored it, while the pointer rests.
    engine = Mod_Framework::UI::Engine
    window = Window_Base.new(0, 0, 200, 100)
    window.ui_theme = false
    window.instance_variable_set(:@mf_patch_state, :sets => { :anchor => :bottom_right, :theme => :game })
    window_frame = lambda { IDLE_FRAMES.times { engine::Theme.dress(window); engine::GameWindows.send(:keep_sets, window) } }
    window_frame.call
    check("a game window dressed in the game's look and kept at its anchor makes no object in a frame",
          [framework_objects(&window_frame), window.x, window.y], [0, 440, 380])

    # Paradox's picture cache checks its size at every picture the game asks for, many a frame, and
    # the cache owns every picture it hands out, which a dispose asks.
    define_picture_cache
    Mod_Framework::UI::Engine::GameMenus::PictureCache.own_pictures
    Mod_Framework::UI::Engine::GameMenus::PictureCache.install
    plain = Bitmap.new(1, 1)
    picture_frame = lambda { IDLE_FRAMES.times { Cache.normal_bitmap(PICTURE); plain.dispose } }
    picture_frame.call
    check("a picture asked of the game's cache and a picture of no cache disposed make no object in the fix of its size and " \
          "the cache's ownership", framework_objects(&picture_frame), 0)

    # The first screen opened on other characters to look at only wraps the party's readers, which
    # the game reads many times a frame, for the rest of the session.
    define_party
    Mod_Framework::UI::Engine::LookOnly.install
    party = Game_Party.new
    party_frame = lambda { IDLE_FRAMES.times { party.members; party.menu_actor } }
    party_frame.call
    check("the party's readers wrapped for the screens to look at only make no object", framework_objects(&party_frame), 0)
  end
end
