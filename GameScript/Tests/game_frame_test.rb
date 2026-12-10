#----------------------------------------------------------------
#  game_frame_test.rb
#
#  Changelog:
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
# whether they are near the screen. A frame of both makes no object in the part's wraps.

require "objspace"
require_relative "support"

# How often the game worked a character's place on the screen out, and asked an event whether it is
# near the screen.
$places = 0
$near_asks = 0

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

# The game's character, with its place on the screen as Game_CharacterBase works it out.
class Game_Character
  attr_accessor :real_x, :real_y
  def initialize(x, y); @real_x = x; @real_y = y; @priority_type = 1; end
  def screen_x; $places += 1; $game_map.adjust_x(@real_x) * 32 + 16; end
  def screen_y; $game_map.adjust_y(@real_y) * 32 + 32 - 4; end
  def screen_z; @priority_type * 100; end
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

# The game's event, its own move as Game_Event has it.
class Game_Event
  attr_reader :moves
  attr_accessor :stop_count
  def initialize(move_type, stop_count, x, y); @move_type = move_type; @move_frequency = 3; @stop_count = stop_count; @real_x = x; @real_y = y; @moves = []; end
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
  def move_type_random; @moves << :random; end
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
load_scripts "logging", "hooks", "frame_times"
lines = logged_lines { load_scripts "game_frame" }
part_walk, part_places = walk
part_moves, part_asks = town(town_events)

check("a walking character's sprite and its animation take the places the game gives them, frame by frame", part_walk, game_walk)
check("the character's place is worked out once per update without an animation and twice while one runs",
      [game_places, part_places], [24, 5 + 7 * 2])
check("the events of the town move as the game moves them, and only those that may move are asked whether they are near the screen",
      [part_moves, game_asks, part_asks], [game_moves, 24, 14])
check("both fixes are logged as the framework loads", lines.grep(/game frame: (a character's sprite|an event asks)/).size, 2)

$game_map = Game_Map.new
sprite = Sprite_Character.new(Game_Character.new(9, 7))
standing = Game_Event.new(0, 100, 10, 8)
check("a frame of a sprite without an animation and an event that stands makes no object in the wraps",
      objects_made { 100.times { sprite.update_position; standing.update_self_movement } }, 0)
