#----------------------------------------------------------------
#  game_frame_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Checked events at rest, also with a mod's hook inside their update, the sprites in sight and the battle members
#      Paulinchen  2026-12-09: Loaded the frame times, which the hooks call
#      Paulinchen  2026-12-02: Counted objects with the collector off only up to a count of objects
#                            - Created
#
#----------------------------------------------------------------

# Covers game_frame.rbx against the game's own scripts for the map frame, as the game has them: a
# character walks under a scrolling camera with and without an animation on its sprite, and the
# events of a town stand, wait and move. Each runs once as the game alone and once with the part, and
# the sprite's place, the animation's place and the events' moves must match, while the part works
# the character's place out once per update without an animation and asks only events that may move
# whether they are near the screen. A frame of both makes no object. The events of a world map run
# their whole update, each keeping what the game gives it frame by frame, also once a mod hooks a
# method of it; its sprites are in sight where the game has them so, and the party fields the members
# the game picks from it.

require "objspace"
require_relative "support"

# How often the game worked a character's place on the screen out, and asked an event whether it is
# near the screen.
$places = 0
$near_asks = 0

# How often an update went through all of the game's own.
$updates = 0

# The game's screen.
module Graphics
  def self.width; 544; end
  def self.height; 416; end
end

# The game's map, its camera off the map's corner and its edges not looping.
class Game_Map
  attr_accessor :display_x, :display_y
  def initialize; @display_x = 3.25; @display_y = 1.5; end
  def loop_horizontal?; false; end
  def loop_vertical?; false; end
  def adjust_x(x); x - @display_x; end
  def adjust_y(y); y - @display_y; end
end

# The game's character, with its place on the screen and its update as Game_CharacterBase has them.
class Game_CharacterBase
  attr_accessor :real_x, :real_y
  def initialize(x, y)
    @real_x = @x = x
    @real_y = @y = y
    @priority_type = 1
    @jump_count = @anime_count = @stop_count = 0
    @pattern = @original_pattern = 1
    @walk_anime = true
  end
  def moving?; @real_x != @x || @real_y != @y; end
  def jumping?; @jump_count > 0; end
  def update
    $updates += 1
    update_animation
    return update_jump if jumping?
    return update_move if moving?
    return update_stop
  end
  def update_jump; @jump_count -= 1; end
  def update_move; @real_x = [@real_x + 0.25, @x].min; end
  def update_stop; @stop_count += 1 unless @locked; end
  def update_animation
    update_anime_count
    if @anime_count > 18 - real_move_speed * 2
      update_anime_pattern
      @anime_count = 0
    end
  end
  def real_move_speed; 4; end
  def update_anime_count
    if moving? && @walk_anime
      @anime_count += 1.5
    elsif @step_anime || @pattern != @original_pattern
      @anime_count += 1
    end
  end
  def update_anime_pattern; @pattern = !@step_anime && @stop_count > 0 ? @original_pattern : (@pattern + 1) % 4; end
  def screen_x; $places += 1; $game_map.adjust_x(@real_x) * 32 + 16; end
  def screen_y; $game_map.adjust_y(@real_y) * 32 + 32 - 4; end
  def screen_z; @priority_type * 100; end
end
class Game_Character < Game_CharacterBase
  def update_stop
    super
    update_routine_move if @move_route_forcing
  end
  def update_routine_move; @x += 1; @stop_count = 0; @move_route_forcing = false; end
end

# The engine's sprite, which keeps its place in whole pixels.
class Sprite
  attr_reader :x, :y, :z
  def initialize; @x = @y = @z = 0; end
  def x=(value); @x = value.to_i; end
  def y=(value); @y = value.to_i; end
  def z=(value); @z = value.to_i; end
end

# What Sprite_Base keeps of the animation it runs.
class Sprite_Base < Sprite
  Animation = Struct.new(:position)
  def animation?; @animation != nil; end
  def start_animation(position); @animation = Animation.new(position); @ani_ox = x; @ani_oy = y; @ani_sprites = [Sprite.new, Sprite.new]; end
  def end_animation; @animation = nil; end
  def animation_places; [@ani_ox, @ani_oy] + @ani_sprites.map { |sprite| [sprite.x, sprite.y] }; end
end

# The game's character sprite, then VXAce_SP1 on it, as the game's scripts define them.
class Sprite_Character < Sprite_Base
  def initialize(character); super(); @character = character; end
  def update_position
    self.x = @character.screen_x
    self.y = @character.screen_y
    self.z = @character.screen_z
  end
end
class Sprite_Character
  alias vxace_sp1_update_position update_position
  def update_position
    move_animation(@character.screen_x - x, @character.screen_y - y)
    vxace_sp1_update_position
  end
  def is_visibility?
    w, h = if @tile_id == 0
             [@cw * 2 || 0, @ch * 2 || 0]
           else
             [64, 64]
           end
    0 <= @character.screen_x + w && @character.screen_x - w <= Graphics.width &&
      0 <= @character.screen_y + h && @character.screen_y - h <= Graphics.height
  end
  def sized(tile_id, width, height); @tile_id = tile_id; @cw = width; @ch = height; self; end
  def move_animation(dx, dy)
    if @animation && @animation.position != 3
      @ani_ox += dx
      @ani_oy += dy
      @ani_sprites.each do |sprite|
        sprite.x += dx
        sprite.y += dy
      end
    end
  end
end

# The game's event, its own move and update as Game_Event has them.
class Game_Event < Game_Character
  attr_reader :moves
  attr_accessor :stop_count
  def initialize(move_type, stop_count, x, y, state = {})
    super(x, y)
    @move_type = move_type
    @move_frequency = 3
    @stop_count = stop_count
    @moves = []
    state.each { |name, value| instance_variable_set("@#{name}", value) }
  end
  def update
    super
    check_event_trigger_auto
    return unless @interpreter
    @moves << :own_run
  end
  def update_stop
    super
    update_self_movement unless @move_route_forcing
  end
  def check_event_trigger_auto; @moves << :started if @trigger == 3; end
  def state; [@real_x, @anime_count, @pattern, @stop_count, @jump_count, @moves.dup]; end
  def update_self_movement
    if near_the_screen? && @stop_count > stop_count_threshold
      case @move_type
      when 1;  move_type_random
      when 2;  move_type_toward_player
      when 3;  move_type_custom
      end
    end
  end
  def near_the_screen?(dx = 12, dy = 8)
    $near_asks += 1
    ax = $game_map.adjust_x(@real_x) - Graphics.width / 2 / 32
    ay = $game_map.adjust_y(@real_y) - Graphics.height / 2 / 32
    ax >= -dx && ax <= dx && ay >= -dy && ay <= dy
  end
  def stop_count_threshold; 30 * (5 - @move_frequency); end
  def move_type_random; @moves << :random; @x += 1; @stop_count = 0; end
  def move_type_toward_player; @moves << :toward; end
  def move_type_custom; @moves << :custom; end
end

# Walks a character for some frames under a camera that scrolls, its sprite running an animation from
# the fourth frame to the seventh, then one on the screen as a whole, which stays where it is.
#
# @return [Array] Each frame's sprite place and animation places, and the places worked out.
def walk
  $game_map = Game_Map.new
  hero = Game_Character.new(9, 7)
  sprite = Sprite_Character.new(hero)
  $places = 0
  frames = (1..12).map do |frame|
    sprite.start_animation(1) if frame == 4
    sprite.end_animation if frame == 8
    sprite.start_animation(3) if frame == 10
    hero.real_x += 0.125
    hero.real_y -= 0.0625
    $game_map.display_x += 0.0625
    sprite.update_position
    [sprite.x, sprite.y, sprite.z, sprite.animation? ? sprite.animation_places : nil]
  end
  [frames, $places]
end

# The events of a town: one that stands, ones that wander near and far, one still waiting, one that
# walks toward the player and one on a route.
#
# @return [Array<Game_Event>] The events.
def town_events
  [Game_Event.new(0, 100, 10, 8), Game_Event.new(1, 100, 10, 8), Game_Event.new(1, 10, 10, 8),
   Game_Event.new(1, 100, 40, 8), Game_Event.new(2, 100, 12, 9), Game_Event.new(3, 59, 9, 7)]
end

# Runs a few frames of the town's events, each waiting one frame longer per frame.
#
# @param events [Array<Game_Event>] The events.
# @return [Array] Each event's moves and how many times the game asked whether one is near the screen.
def town(events)
  $game_map = Game_Map.new
  $near_asks = 0
  4.times do
    events.each do |event|
      event.update_self_movement
      event.stop_count += 1
    end
  end
  [events.map { |event| event.moves }, $near_asks]
end

# An event of each kind a world map has: standing still, held by a talk, wandering, waiting for its
# next step, stepping in place, turned back to its picture, jumping, on a route, one that starts by
# itself and one that runs beside the others.
#
# @return [Array<Game_Event>] The events.
def world_events
  [Game_Event.new(0, 0, 10, 8), Game_Event.new(0, 5, 10, 8, :locked => true), Game_Event.new(1, 0, 10, 8), Game_Event.new(1, 55, 10, 8),
   Game_Event.new(0, 0, 10, 8, :step_anime => true), Game_Event.new(0, 1, 10, 8, :pattern => 2), Game_Event.new(0, 0, 10, 8, :jump_count => 6),
   Game_Event.new(0, 0, 10, 8, :move_route_forcing => true), Game_Event.new(0, 0, 10, 8, :trigger => 3), Game_Event.new(0, 0, 10, 8, :interpreter => true)]
end

# Runs the events of a world map for some frames.
#
# @return [Array] Each frame's state of every event, and how many updates went through all of the game's
#   own.
def world
  $game_map = Game_Map.new
  $updates = 0
  events = world_events
  [(1..150).map { events.map { |event| event.update; event.state } }, $updates]
end

# Tells which sprites of a world map are in sight: ones across every edge of the screen, a tile and
# a large character.
#
# @return [Array<Boolean>] Whether each is.
def sight
  $game_map = Game_Map.new
  [[0, 32, 32], [0, 96, 96], [5, nil, nil]].map do |tile_id, width, height|
    [[9, 7], [-1, 7], [-4, 7], [22, 7], [27, 7], [9, -1], [9, -6], [9, 16], [9, 22]].map do |x, y|
      Sprite_Character.new(Game_Character.new(x, y)).sized(tile_id, width, height).is_visibility?
    end
  end
end

# The game's party of many members, the first of whom are away.
class Game_Party
  Member = Struct.new(:id, :here) do
    def exist?; here; end
  end
  attr_accessor :actors
  def max_battle_members; 4; end
  def all_members; actors.collect { |id| $game_actors[id] }; end
  def battle_members; all_members.select { |actor| actor.exist? }[0, max_battle_members]; end
end
$game_actors = Hash[(1..9).map { |id| [id, Game_Party::Member.new(id, id > 2 && id != 4)] }]

# Tells the battle members of a full party, a small one and an empty one.
#
# @return [Array<Array<Integer>>] The members' ids.
def fielded
  [(1..9).to_a, [5, 1, 3], []].map do |ids|
    party = Game_Party.new
    party.actors = ids
    party.battle_members.map { |member| member.id }
  end
end

# Counts the objects a block's code and the code it calls make on the block's second run, after the
# first made what is made once.
#
# @yield The block.
# @return [Integer] The objects.
def objects_made
  yield
  ObjectSpace.trace_object_allocations_clear
  counting = lambda do
    count = 0
    ObjectSpace.each_object { |object| count += 1 if ObjectSpace.allocation_sourcefile(object) }
    count
  end
  without_collector(counting) { ObjectSpace.trace_object_allocations { yield } }
end

game_walk, game_places = walk
game_moves, game_asks = town(town_events)
game_world, game_updates = world
game_sight = sight
game_fielded = fielded
load_scripts "logging", "hooks", "frame_times"
lines = logged_lines { load_scripts "game_frame" }
part_walk, part_places = walk
part_moves, part_asks = town(town_events)
part_world, part_updates = world

check("a walking character's sprite and its animation take the places the game gives them, frame by frame", part_walk, game_walk)
check("the character's place is worked out once per update without an animation and twice while one runs",
      [game_places, part_places], [24, 5 + 7 * 2])
check("the events of the town move as the game moves them, and only those that may move are asked whether they are near the screen",
      [part_moves, game_asks, part_asks], [game_moves, 24, 11])
check("every part is logged as the framework loads", [lines.grep(/game frame: (a character's sprite|an event|the party)/).size, lines.grep(/as the game has it/)], [5, []])
check("the events of a world map keep what the game gives them frame by frame, those at rest without the rest of their update",
      [part_world == game_world, game_updates, part_updates], [true, 1500, 515])
check("a sprite of the world map is in sight where the game has it so", [sight, game_sight.flatten.uniq.size], [game_sight, 2])
check("the party fields the members the game picks", [fielded, game_fielded[0]], [game_fielded, [3, 5, 6, 7]])

$game_map = Game_Map.new
sprite = Sprite_Character.new(Game_Character.new(9, 7))
standing = Game_Event.new(0, 100, 10, 8)
check("a frame of a sprite without an animation and an event that stands makes no object",
      objects_made { 100.times { sprite.update_position; standing.update } }, 0)

$heard = 0
Mod_Framework::Hooks.after(Game_CharacterBase, :update_stop, "a mod", nil, :gate => "a mod's gate") { $heard += 1 }
Mod_Framework::Hooks.gate("a mod's gate", true)
check("a mod's hook inside an event's update hears of every event, and the game's result stays", [world, $heard > 1000], [[game_world, game_updates], true])
Mod_Framework::Hooks.gate("a mod's gate", false)
check("the events rest again once that hook is off", world, [game_world, part_updates])
