#----------------------------------------------------------------
#  instant_menus_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-11: Covered a second map's sprites freed behind the menus, the kept ones let go of beside a second, and
#                              kept sprites that fail to come back
#                            - Covered a second map's sprites freed behind the menus without the DLL
#      Paulinchen  2026-12-02: Checked that a mod hears Map hidden and Map shown, and no Map shown after kept sprites let go of
#                            - Covered the map's sprites kept behind the menus, made anew below the free address space they
#                              need, and let go of as a save is written or loaded
#                            - Created
#
#----------------------------------------------------------------

# Covers instant_menus.rbx in a booted game: the menu opened from the map, a menu opened from it and
# both closed again switch with no freeze and no transition, the switches summed in one log line,
# while a battle, a battle reached from the menus and a load from the title keep the game's freeze
# and fade. The map's sprites stay hidden behind the menus and show again as they close; with too
# little free address space, and after a save written or loaded in the menus, the map makes them
# anew. A mod hears Map hidden and Map shown in place of the map's ending and start, which do not
# run while the sprites are kept. A second map's sprites made behind the menus share the kept
# sprites' parallax, and freeing either leaves it alive for the other, with or without the DLL;
# kept sprites that still fail to come back are let go of, and the map makes new ones.

require_relative "tree_support"

# The game's scenes as far as their switches go: each scene freezes the screen as it ends and
# shows itself through a transition as it starts, the screen's freezes and transitions going into
# $screen; the map makes its sprites as it starts and frees them as it ends, counted in $made,
# $updates and $freed, its parallax taken from Paradox's picture cache, whose picture every map's
# sprites share and dispose as the game's do, and RGSS failing an update on a disposed one; a save's
# writing and loading, which gives the game another map.
GAME = <<-RUBY
  module Graphics
    def self.freeze; $screen << :freeze; end
    def self.transition(duration = 10, *rest); $screen << :transition; end
  end
  module DataManager
    def self.save_game(index); true; end
    def self.load_game(index); $game_map = InstantMap.new(228, {}); true; end
  end
  module Cache
    @cache = {}
    def self.parallax(name); normal_bitmap("Graphics/Parallaxes/" + name); end
    def self.normal_bitmap(path)
      check_filesize
      @cache[path] = Bitmap.new(1088, 832) unless @cache[path] && !@cache[path].disposed?
      @cache[path]
    end
    def self.check_filesize; end
  end
  class Spriteset_Map
    attr_reader :parallax
    def initialize
      $made += 1
      @viewport1, @viewport2, @viewport3 = Viewport.new, Viewport.new, Viewport.new
      @tilemap = Sprite.new(@viewport1)
      @parallax = Sprite.new(@viewport1)
      @parallax.bitmap = Cache.parallax("Sky")
      update
    end
    def update
      raise RGSSError, "disposed bitmap" if @parallax.bitmap.disposed?
      $updates += 1
    end
    def dispose; @parallax.bitmap.dispose; @parallax.dispose; @tilemap.dispose; $freed += 1; end
    def shown; [@viewport1, @viewport2, @viewport3].map { |viewport| viewport.visible }; end
  end
  class Scene_Base
    def start; end
    def post_start; perform_transition; end
    def perform_transition; Graphics.transition(10); end
    def terminate; Graphics.freeze; end
  end
  class Scene_Map < Scene_Base
    attr_reader :spriteset
    def start; create_spriteset; end
    def terminate; super; dispose_spriteset; end
    def create_spriteset; @spriteset = Spriteset_Map.new; end
    def dispose_spriteset; @spriteset.dispose; end
  end
  class Scene_MenuBase < Scene_Base; end
  class Scene_Menu < Scene_MenuBase; end
  class Scene_Item < Scene_MenuBase; end
  class Scene_Save < Scene_MenuBase; end
  class Scene_Load < Scene_MenuBase; end
  class Scene_Battle < Scene_Base; end
  class Scene_Title < Scene_Base; end
RUBY

# The game's map: its id and its events.
InstantMap = Struct.new(:map_id, :events)

# Switches to a scene as SceneManager does: the scene running ends once the next one is the scene,
# then the next one starts, and a frame passes.
#
# @param next_scene [Class, Scene_Base] The next scene's class, or the scene itself, as the map that
#   waited below the menus.
# @return [Scene_Base] The next scene.
def switch(next_scene)
  from = $scene_now
  to = next_scene.is_a?(Class) ? next_scene.new : next_scene
  $scene_now = to
  from.terminate
  to.start
  to.post_start
  frame
  to
end

# Tells what the screen did over a block: its freezes and transitions.
#
# @yield The block.
# @return [Array<Symbol>] What it did, in order.
def screen_over
  $screen = []
  yield
  $screen
end

# Tells the script's log lines that hold a text.
#
# @param text [String] The text.
# @return [Array<String>] The lines, from the text on.
def lines_of(text)
  $logged.grep(/\Ainstant menus: .*#{Regexp.escape(text)}/).map { |line| line[line.index(text)..-1] }
end

# Tells how many sprites of the map were made and freed over a block.
#
# @yield The block.
# @return [Array<Integer>] The sprites made and freed.
def sprites_over
  made = $made
  freed = $freed
  yield
  [$made - made, $freed - freed]
end

in_game_folder do
  dll = tree_dll(FakeTree.new)
  dll.answer("memory.read") { |_request| { "used" => 2400, "free" => $free, "private" => 1500 } }
  boot_tree(dll, :plugins => lambda { Object.class_eval(GAME) }) do
    $game_map = InstantMap.new(228, {})
    $screen = []
    $made = $updates = $freed = 0
    $free = 1500
    map = $scene_now = Scene_Map.new
    map.start
    frame
    heard = []
    Mod_Framework::InstantMenus.on_map_hidden("Some Mod") { |spriteset| heard << [:hidden, spriteset.shown] }
    Mod_Framework::InstantMenus.on_map_shown("Some Mod") { |spriteset| heard << [:shown, spriteset.equal?(map.spriteset), spriteset.shown] }

    shown = nil
    hidden = nil
    updates = nil
    sprites = sprites_over do
      shown = screen_over do
        switch(Scene_Menu)
        hidden = map.spriteset.shown
        switch(Scene_Item)
        switch(Scene_Menu)
        updates = $updates
        switch(map)
      end
    end
    check("the menu opened from the map, Item opened from it and both closed again switch with no freeze and no transition, " \
          "the four switches summed in one log line [screen, log]",
          [shown, lines_of("back on map")], [[], ["back on map 228 from Scene_Menu at once; switches at once since leaving it: 4"]])
    check("the map's sprites stay hidden behind the menus and show again, brought up to date, as they close, none made or " \
          "freed [made and freed, viewports shown behind the menus and after, updates as they close, log]",
          [sprites, hidden, map.spriteset.shown, $updates - updates, lines_of("sprites of map")],
          [[0, 0], [false, false, false], [true, true, true], 1,
           ["sprites of map 228 behind Scene_Menu, 1500 MB of address space free", "sprites of map 228 again"]])
    check("a mod hears Map hidden as the map hides behind the menus and Map shown as it shows again, with the map's sprites "           "[notices with the sprites, whether they are the map's and the viewports shown]",
          heard, [[:hidden, [false, false, false]], [:shown, true, [true, true, true]]])
    heard.clear

    $free = 400
    low = sprites_over do
      switch(Scene_Menu)
      switch(map)
    end
    $free = 1500
    check("with less free address space than the map's sprites need behind the menus, the game frees them and makes them " \
          "anew as the menus close [made and freed, log]",
          [low, lines_of("sprites of map").last], [[1, 1], "sprites of map 228 anew after Scene_Menu: 400 MB of address space free, keeping them needs 512 MB"])

    saved = sprites_over do
      switch(Scene_Menu)
      switch(Scene_Save)
      DataManager.save_game(1)
      switch(Scene_Menu)
      switch(map)
    end
    after_save = heard.dup
    loaded = sprites_over do
      switch(Scene_Menu)
      switch(Scene_Load)
      DataManager.load_game(1)
      map = switch(Scene_Map)
    end
    check("a save written or loaded in the menus lets go of the kept sprites, so the map makes them anew [made and freed by " \
          "the save and by the load, log]",
          [saved, loaded, lines_of("kept sprites of map 228:")],
          [[1, 1], [1, 1], ["kept sprites of map 228: a save was written", "kept sprites of map 228: a save was loaded"]])
    check("a mod hears no Map hidden while the game frees the sprites and no Map shown after kept sprites were let go of, "           "as the map makes them anew [notices up to the save and up to the load]",
          [after_save, heard], [[[:hidden, [false, false, false]]], [[:hidden, [false, false, false]]] * 2])

    battle = nil
    sprites = sprites_over do
      battle = screen_over do
        switch(Scene_Battle)
        switch(Scene_Map)
        switch(Scene_Menu)
        switch(Scene_Battle)
        switch(Scene_Title)
        switch(Scene_Load)
        switch(Scene_Map)
      end
    end
    check("a battle from the map and from the menus and a load from the title keep the game's freeze and fade, the menus " \
          "left for the battle logging the switch made at once and letting go of the kept sprites [screen of each switch " \
          "but the menu's opening, log, made and freed]",
          [battle, lines_of("left the menus"), lines_of("kept sprites of map 228:").last, sprites],
          [[:freeze, :transition] * 6, ["left the menus for Scene_Battle with the game's fade; switches at once since leaving the map: 1"],
           "kept sprites of map 228: Scene_Battle comes next", [2, 2]])

    map = $scene_now
    kept = map.spriteset
    second = nil
    shared = nil
    alive = nil
    sprites = sprites_over do
      switch(Scene_Menu)
      second = Spriteset_Map.new
      shared = second.parallax.bitmap.equal?(kept.parallax.bitmap)
      Mod_Framework::InstantMenus.drop("the game ran low on memory")
      second.update
      alive = !second.parallax.bitmap.disposed?
      second.dispose
      switch(map)
    end
    check("the map's kept sprites let go of while a second map's sprites live behind the menus, as on low memory, leave the " \
          "parallax they share alive, so the second map still updates, and the map makes its sprites anew [shared, alive after " \
          "the second's update, made and freed]",
          [shared, alive, sprites], [true, true, [2, 2]])

    kept = map.spriteset
    shared = nil
    sprites = sprites_over do
      switch(Scene_Menu)
      second = Spriteset_Map.new
      shared = second.parallax.bitmap.equal?(kept.parallax.bitmap)
      second.dispose
      switch(map)
    end
    check("a second map's sprites made and freed behind the menus, as a mod makes them, leave the parallax they share with the " \
          "map's kept sprites alive, so the map shows those again [shared, same sprites, parallax disposed, made and freed, log]",
          [shared, map.spriteset.equal?(kept), kept.parallax.bitmap.disposed?, sprites, lines_of("sprites of map").last],
          [true, true, false, [1, 1], "sprites of map 228 again"])

    kept = map.spriteset
    sprites = sprites_over do
      switch(Scene_Menu)
      gone = Bitmap.new(1, 1)
      gone.dispose
      kept.parallax.bitmap = gone
      switch(map)
    end
    check("kept sprites that fail to come back, such as on a picture disposed outside the cache, are let go of and the map " \
          "makes new ones in place of the game closing [new sprites, made and freed, log]",
          [map.spriteset.equal?(kept), sprites,
           lines_of("kept sprites of map 228:").last.start_with?("kept sprites of map 228: bringing them back FAILED: RGSSError: disposed bitmap")],
          [false, [1, 1], true])
  end
end

# The game as it starts again after the boot before: the scenes that boot defined go, so the game
# defines them on the scene it starts from, and pictures dispose as RGSS's do, so only this boot's
# hooks follow them.
STARTED_AGAIN = lambda do
  [:Scene_Map, :Scene_MenuBase, :Scene_Menu, :Scene_Item, :Scene_Save, :Scene_Load, :Scene_Battle, :Scene_Title].each do |name|
    Object.send(:remove_const, name)
  end
  Bitmap.class_eval { def dispose; @disposed = true; end }
end

# Without the DLL, as where it fails to load, the menus still keep the map's sprites, so the cache
# owns its pictures there too.
in_game_folder do
  boot_tree(FakeBridge.new, :dll => false, :game => STARTED_AGAIN, :plugins => lambda { Object.class_eval(GAME) }) do
    $game_map = InstantMap.new(228, {})
    $screen = []
    $made = $updates = $freed = 0
    map = $scene_now = Scene_Map.new
    map.start
    frame
    kept = map.spriteset
    shared = nil
    sprites = sprites_over do
      switch(Scene_Menu)
      second = Spriteset_Map.new
      shared = second.parallax.bitmap.equal?(kept.parallax.bitmap)
      second.dispose
      switch(map)
    end
    check("without the DLL, a second map's sprites made and freed behind the menus leave the parallax they share with the " \
          "map's kept sprites alive, so the map shows those again [shared, same sprites, parallax disposed, made and freed]",
          [shared, map.spriteset.equal?(kept), kept.parallax.bitmap.disposed?, sprites], [true, true, false, [1, 1]])
  end
end
