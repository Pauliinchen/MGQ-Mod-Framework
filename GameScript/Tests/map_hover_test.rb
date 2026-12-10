#----------------------------------------------------------------
#  map_hover_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-02: Counted objects with the collector off only up to a count of objects
#                            - Checked that a still pointer makes no object in the hover between its asks
#                            - Listed the events of a tile, which a click on the map reads to walk
#      Paulinchen  2026-11-18: Dropped the hover with the mouse turned off, which the player can no longer turn off
#      Paulinchen  2026-11-16: Checked that a click on a character only hovered presses nothing
#      Paulinchen  2026-11-15: Created
#
#----------------------------------------------------------------

# Covers the hover on map characters in a booted game against FakeTree, as a player points: a
# registration that takes only :hover; the pointer on another player's character tells the block
# :hover and off it :leave; over a game window and during a message there is no hover; UI::Game.pointer_tile names the tile under the pointer, nil over a game window,
# and another one as the map scrolls under a still pointer; a still pointer asks for the characters
# again only every few frames, which still finds a character that walks under it, and makes no
# object between those asks; a click on the
# character presses nothing; a block that fails is logged once and hovers no more until the
# next map; the hovers of a map are counted in the log; characters: :events hovers an NPC and never
# an event without a sprite.

require "objspace"
require_relative "game_lists_support"

# The tick's bits of the left button held and gone down.
LEFT_CLICK = 1 | 4

# The game's windows and options, and stand-ins for its map, message and characters: a sheet of one
# character ($) whose frames are 32 x 48.
HOVER_GAME = lambda do
  define_game_lists
  Object.send(:remove_const, :NWConst) if Object.const_defined?(:NWConst)
  Object.class_eval("module NWConst; module Config; CONTENTS = [{ :key => :return }]; DATA = {}; DATA_TEXT = {}; DEFAULT = {}; MOD_CONTENTS = [{ :key => :return }]; end; end")
  [:Scene_Map, :Game_Message, :Game_Map, :Game_Character].each { |name| Object.send(:remove_const, name) if Object.const_defined?(name) }
  Object.class_eval <<-RUBY
    class Scene_Map; end
    class Game_Message
      attr_accessor :busy, :visible
      def busy?; @busy == true; end
    end
    class Game_Map
      Interpreter = Struct.new(:running?)
      attr_accessor :map_id, :display_x, :display_y, :events
      def initialize; @map_id, @display_x, @display_y, @events = 1, 0, 0, {}; end
      def interpreter; Interpreter.new(false); end
      def round_x(x); x; end
      def round_y(y); y; end
      def events_xy(x, y); @events.values.select { |event| event.x == x && event.y == y }; end
    end
    class Game_Character
      attr_accessor :x, :y, :character_name, :transparent, :opacity, :tile_id
      def initialize(x, y, name); @x, @y, @character_name, @transparent, @opacity, @tile_id = x, y, name, false, 255, 0; end
      def screen_x; (@x - $game_map.display_x) * 32 + 16; end
      def screen_y; (@y - $game_map.display_y) * 32 + 32; end
      def screen_z; 100; end
    end
  RUBY
  def Cache.character(_name)
    @sheet ||= Bitmap.new(96, 192)
  end
end

# Counts the objects the hover and the map's clicks make while a block runs.
#
# @yield The block.
# @return [Integer] The objects made in map_hover.rbx and map_clicks.rbx.
def hover_objects
  ObjectSpace.trace_object_allocations_clear
  counting = lambda do
    count = 0
    ObjectSpace.each_object { |object| count += 1 if HOVER_FILES.include?(File.basename(ObjectSpace.allocation_sourcefile(object).to_s)) }
    count
  end
  without_collector(counting) { ObjectSpace.trace_object_allocations { yield } }
end

# The scripts of the hover and the map's clicks.
HOVER_FILES = ["map_hover.rbx", "map_clicks.rbx"]

# Puts the pointer at a place and lets two frames pass: the tick reads it, then the frame draws.
#
# @param at [Array<Integer>] The pointer on the game's screen.
def point(at)
  $mouse_at = at
  frame
  frame
end

in_game_folder do
  tree = FakeTree.new
  dll = tree_dll(tree)
  dll.answer("input.controls") { |_layout| nil }
  dll.answer("game.character_hit") { |(x, y, frames)| frames.index { |left, top, right, bottom| x >= left && x < right && y >= top && y < bottom } }
  boot_tree(dll, :game => HOVER_GAME) do
    ui = Mod_Framework::UI
    $game_map = Game_Map.new
    $game_message = Game_Message.new
    $scene_now = Scene_Map.new
    ghost = Game_Character.new(5, 6, "$Ghost")
    stranger = Game_Character.new(9, 6, "$Ghost")
    heard = []
    asked = 0
    $hover_fails = false
    ui::Game.on_character(:test_players, :takes => [:hover], :characters => lambda { asked += 1; [ghost, stranger] }) do |character, how|
      raise ArgumentError, "no party" if $hover_fails

      heard << [how, character.equal?(ghost) ? :ghost : :stranger]
    end
    frame

    on_ghost = [5 * 32 + 16, 6 * 32 + 30]
    point(on_ghost)
    check("the pointer on a listed character tells the block :hover", heard, [[:hover, :ghost]])

    point([400, 100])
    check("off the character the block hears :leave", heard.last, [:leave, :ghost])

    # During a message and over a game window: no hover.
    hovers = lambda { heard.clear; point(on_ghost); point([400, 100]); heard.size }
    $game_message.busy = true
    during_message = hovers.call
    $game_message.busy = false
    window = Window_Base.new(150, 180, 100, 60)
    window.openness = 255
    $scene_now.instance_variable_set(:@help_window, window)
    over_window = hovers.call
    $scene_now.instance_variable_set(:@help_window, nil)
    check("no hover during a message or over a game window", [during_message, over_window], [0, 0])

    # The tile under the pointer, none over a game window, and another one as the map scrolls.
    point(on_ghost)
    on_map = ui::Game.pointer_tile
    $scene_now.instance_variable_set(:@help_window, window)
    under_window = ui::Game.pointer_tile
    $scene_now.instance_variable_set(:@help_window, nil)
    $game_map.display_x = 2
    scrolled = ui::Game.pointer_tile
    heard.clear
    frame
    $game_map.display_x = 0
    frame
    check("the tile under the pointer, over a game window and with the map scrolled two tiles", [on_map, under_window, scrolled], [[5, 6], nil, [7, 6]])
    check("the map scrolling the character away from a still pointer and back tells :leave and :hover", heard, [[:leave, :ghost], [:hover, :ghost]])
    point([400, 100])

    # A still pointer asks again only every few frames, which finds the stranger walking under it.
    heard.clear
    point([7 * 32 + 16, 6 * 32 + 30])
    asked = 0
    stranger.x = 7
    12.times { frame }
    check("a still pointer asks for the characters once in ten frames and finds one that walks under it", [asked, heard], [1, [[:hover, :stranger]]])
    frame until asked == 2
    check("between those asks a still pointer makes no object in the hover", [hover_objects { 8.times { frame } }, asked], [0, 2])

    # A click on the hovered character presses nothing, as the registration takes no clicks.
    $mouse_buttons = LEFT_CLICK
    frame
    $mouse_buttons = 0
    check("a click on a character a registration only hovers presses nothing", Input.trigger?(:C), false)

    # A block that fails is logged once and hovers no more on this map; the next map hovers again.
    point([400, 100])
    $hover_fails = true
    point(on_ghost)
    point([400, 100])
    point(on_ghost)
    failed = [$logged.grep(/test_players FAILED as the pointer hovered: ArgumentError: no party/).size, $logged.grep(/test_players hovers no more on this map/).size]
    $hover_fails = false
    point([400, 100])
    heard.clear
    $game_map.map_id = 2
    point(on_ghost)
    check("a failing block is logged once and hovers no more until the next map", [failed, heard], [[1, 1], [[:hover, :ghost]]])
    check("the hovers of a map are counted in the log as it ends", $logged.grep(/map characters: test_players was hovered \d+ times on map 1/).size, 1)

    # Every event of the map with a sprite, such as an NPC; an event without one is never hovered.
    npc = Game_Character.new(12, 3, "$Villager")
    $game_map.events = { 1 => npc, 2 => Game_Character.new(14, 3, "") }
    events_heard = []
    ui::Game.on_character(:test_events, :takes => [:hover], :characters => :events) { |character, how| events_heard << [how, character.equal?(npc) ? :npc : :spot] }
    point([12 * 32 + 16, 3 * 32 + 30])
    point([14 * 32 + 16, 3 * 32 + 30])
    check("characters: :events hovers the NPC and never the event without a sprite", events_heard, [[:hover, :npc], [:leave, :npc]])
  end
end
