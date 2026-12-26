#----------------------------------------------------------------
#  game_frame_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-26: Checked how often a skill list asks for a cost, also one a mod raises
#                            - Checked what a kept item, weapon, armor and skill stands for
#      Paulinchen  2026-12-25: Checked the repairs of a character's data and the ids shared variables are kept under
#                            - Checked the bar over an enemy as the player turns the gauges off and on
#      Paulinchen  2026-12-24: Checked events at rest, also with a mod's hook inside their update, the sprites in sight and away from the screen and the battle members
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
# method of it; its sprites are in sight where the game has them so, the sprites of a town show what
# the game shows while those far away only move, and the party fields the members
# the game picks from it. A character's data is repaired once per persona and again once the notes of
# the repairs are cleared, and a variable is read under the id the game shares it by. A kept item finds
# the data the game finds for it. A skill list draws the costs the game and a mod tell, each worked out
# once a drawing. The bar over an enemy draws while the gauges are on and hides while
# they are off.

require "objspace"
require_relative "support"

# How often the game worked a character's place on the screen out, and asked an event whether it is
# near the screen.
$places = 0
$near_asks = 0

# How often a character's sprite was drawn.
$full_updates = 0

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
  attr_accessor :tile_id, :character_name, :character_index, :pattern, :direction, :opacity, :blend_type, :bush_depth, :transparent, :animation_id, :balloon_id, :icpop_id,
                :zoom_x, :zoom_y, :zoom_anime, :swing_anime, :circle_anime, :angle, :ex_count_max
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
  def update; end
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
  attr_accessor :opacity, :visible, :look, :zoom_x, :zoom_y, :angle
  attr_reader :shown_effects
  def update
    super
    update_bitmap
    update_src_rect
    update_position
    update_other
    update_balloon
    setup_new_effect
    @ex_count = (@ex_count.to_i + 1) % @character.ex_count_max
    self.zoom_x, self.zoom_y, self.angle = @character.zoom_x, @character.zoom_y, @character.angle
  end
  def graphic_changed?; @tile_id != @character.tile_id || @character_name != @character.character_name || @character_index != @character.character_index; end
  def update_bitmap
    return unless graphic_changed?
    @tile_id, @character_name, @character_index = @character.tile_id, @character.character_name, @character.character_index
    @cw = @ch = 32
  end
  def update_src_rect; $full_updates += 1; self.look = [@character.pattern, @character.direction, @character_name]; end
  def update_other; self.opacity, self.visible = @character.opacity, !@character.transparent; end
  def update_balloon; end
  def update_icpop; end
  def setup_new_effect
    return if @character.balloon_id == 0
    (@shown_effects ||= []) << @character.balloon_id
    @character.balloon_id = 0
  end
  def shown; [x, y, z, look, opacity, visible, zoom_x, angle, @ex_count]; end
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

# Runs a town for some frames: people stand in and out of the screen, step in place, change their
# picture and fade, one far away shows a balloon, and the camera scrolls past them and jumps.
#
# @return [Array] Each frame's sprites as they show, nil for one off the screen, each frame's places,
#   the balloons shown and how many updates drew a sprite.
def townsfolk
  $game_map = Game_Map.new
  $full_updates = 0
  people = [[4, 5], [16, 5], [30, 5], [60, 5], [30, 40]].map do |x, y|
    Game_Character.new(x, y).tap do |each|
      each.tile_id = each.character_index = each.animation_id = each.balloon_id = each.icpop_id = each.angle = 0
      each.character_name, each.direction, each.opacity, each.zoom_x, each.zoom_y, each.ex_count_max = "A", 2, 255, 1.0, 1.0, 256
    end
  end
  sprites = people.map { |each| Sprite_Character.new(each).tap { |sprite| sprite.instance_variable_set(:@icpop_duration, 0) } }
  frames = (1..240).map do |frame|
    people.each_with_index { |each, at| each.pattern = frame / 8 % 4; each.opacity = 255 - (frame + at) % 60; each.character_name = "B" if frame == 90; each.transparent = frame > 200 && at == 2 }
    people[3].balloon_id = 7 if frame == 40
    $game_map.display_x += 0.25 if frame > 60 && frame < 180
    $game_map.display_x = 50 if frame == 210
    sprites.each { |sprite| sprite.update }
    [sprites.map { |sprite| sprite.x > -32 && sprite.x < 576 && sprite.y > 0 && sprite.y < 448 ? sprite.shown : nil }, sprites.map { |sprite| [sprite.x, sprite.y, sprite.z] }]
  end
  [frames, sprites.map { |sprite| sprite.shown_effects }, $full_updates]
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

# The game's notes of what it repaired of the characters.
class Game_Temp
  def bugfixed?(key)
    $notes_asked += 1
    @bugfix ||= {}
    return true if @bugfix[key]
    @bugfix[key] = true
    false
  end
  def clear_bugfix_flag; @bugfix = {}; end
end

# The game's characters, who keep a persona's id, and the repairs it runs on each look-up.
class Game_BattlerBase; end
class Game_Actor < Game_BattlerBase
  REPAIRS = { :bugfix_empty_data => :empty_data, :bugfix_learned_ability_type => :actor_learned_ability_type, :bugfix_skills => :actor_skill, :bugfix_class_lv => :class_lv }
  attr_accessor :id
  attr_reader :repaired
  def initialize(id); @id = id; @repaired = []; end
  REPAIRS.each { |name, note| define_method(name) { @repaired << [note, id] unless $game_temp.bugfixed?([note, id]) } }
end
class Game_Actors
  attr_accessor :bugfix_ignore_flag
  def initialize; @data = Hash[(1..3).map { |id| [id, Game_Actor.new(id)] }]; end
  def [](id); bugfix(id); @data[id]; end
  def bugfix(actor_id)
    return if bugfix_ignore_flag
    Game_Actor::REPAIRS.each_key { |name| @data[actor_id].send(name) }
  end
end

# Looks characters up while the repairs are left out, as they are repaired, after one's persona
# changed and after the title cleared the notes.
#
# @return [Array] What was repaired of each character, and how often the game asked its notes.
def repaired
  $game_temp = Game_Temp.new
  $notes_asked = 0
  actors = Game_Actors.new
  looks = lambda { 5.times { (1..3).each { |id| actors[id] } } }
  actors.bugfix_ignore_flag = true
  looks.call
  actors.bugfix_ignore_flag = false
  looks.call
  actors[2].id = 20
  looks.call
  $game_temp.clear_bugfix_flag
  looks.call
  [(1..3).map { |id| actors[id].repaired }, $notes_asked]
end

# The game's variables, some of which share their value.
module NWConst
  module Var
    COMMON_VARIABLE = [[2002, 2003], [2051, 2542, 2939], [2542, 9]]
  end
end
class Game_Variables
  def common_variable_id(variable_id)
    NWConst::Var::COMMON_VARIABLE.each { |data| return data.min if data.include?(variable_id) }
    variable_id
  end
end

# Tells the ids a few variables are read under.
#
# @return [Array<Integer>] The ids.
def shared
  [1, 9, 2002, 2003, 2051, 2542, 2939, 3000].map { |id| Game_Variables.new.common_variable_id(id) }
end

# What the game keeps items, equipment and skills by, with its lists of them.
module RPG
  class BaseItem < Struct.new(:id, :unique)
    def uniq_item?; unique; end
  end
  class UsableItem < BaseItem; end
  class Skill < UsableItem; end
  class Item < UsableItem; end
  class EquipItem < BaseItem; end
  class Weapon < EquipItem; end
  class Armor < EquipItem; end
end
$data_skills, $data_items, $data_weapons, $data_armors = [RPG::Skill, RPG::Item, RPG::Weapon, RPG::Armor].map { |kind| [nil, kind.new(1), kind.new(2)] }
class Game_BaseItem
  def initialize; @class = nil; @item_id = 0; @object = nil; end
  def is_skill?; @class <=> RPG::Skill; end
  def is_item?; @class <=> RPG::Item; end
  def is_weapon?; @class <=> RPG::Weapon; end
  def is_armor?; @class <=> RPG::Armor; end
  def object; @object || (container ? container[@item_id] : nil); end
  def container
    $asked_lists += 1
    return $data_skills if is_skill?
    return $data_items if is_item?
    return $data_weapons if is_weapon?
    return $data_armors if is_armor?
    nil
  end
  def object=(item)
    @object = item && item.uniq_item? ? item : nil
    @item_id = item ? item.id : 0
    @class = item ? item.class : nil
  end
end

# Tells what a kept item stands for as it holds one of each list, one past its list's end, one made
# for a character alone and none.
#
# @return [Array] The items, and how often the game looked for a list.
def kept
  $asked_lists = 0
  item = Game_BaseItem.new
  held = [$data_skills[1], $data_items[2], $data_weapons[1], $data_armors[2], RPG::Armor.new(9), RPG::Weapon.new(3, true), nil]
  [held.map { |each| item.object = each; item.object }, $asked_lists]
end

# A character's costs and the list that draws them.
class Game_BattlerBase
  attr_accessor :mp
  { :skill_hp_cost => 0, :skill_mp_cost => 5, :skill_tp_cost => 0, :skill_gold_cost => 1 }.each do |name, cost|
    define_method(name) { |skill| $costs_told += 1; cost * skill.id }
  end
end
class Window_SkillList
  attr_accessor :actor
  attr_reader :rows
  def refresh; @rows = [$data_skills[1], $data_skills[2]].map { |skill| [enable?(skill), actor.skill_mp_cost(skill), actor.skill_gold_cost(skill), enable?(skill)] }; end
  def enable?(skill); actor.skill_hp_cost(skill) == 0 && actor.skill_mp_cost(skill) <= actor.mp; end
end

# Loads a mod that raises a cost, as a save's mods load once the player enters it.
def raise_costs
  Game_BattlerBase.class_eval do
    unraised = instance_method(:skill_mp_cost)
    define_method(:skill_mp_cost) { |skill| $costs_told += 1; unraised.bind(self).call(skill) * 2 }
  end
end

# Draws a character's skill list, then again with less MP.
#
# @return [Array] The rows of each drawing, and how often a cost was worked out.
def skill_rows
  $costs_told = 0
  list = Window_SkillList.new
  list.actor = Game_Actor.new(1)
  rows = [20, 10].map { |mp| list.actor.mp = mp; list.refresh; list.rows }
  [rows, $costs_told]
end

# The bar over an enemy, with the gauge drawn on it, as the translation's bar plugin draws it.
module DTP_HP
  USE_TEXT = USE_MP_BAR = false
  DISPLAY_ICON = 0
end
class Sprite_Battler < Sprite_Base
  Bar = Struct.new(:visible, :drawn)
  attr_reader :hp_bar, :works
  def determine_visible; @hp_bar.visible = true; end
  def update_hp_bar
    @hp_bar ||= Bar.new(true, [])
    determine_visible
    return unless @hp_bar.visible
    @works = works.to_i + 1
    @hp_bar.drawn.clear
    @hp_bar.drawn << :gauge unless [nil, 0].include?($game_system.conf[:mod_hpgauge])
  end
end

# Runs the bar over an enemy with the gauges off, on, off and never set.
#
# @return [Array] What the bar shows each frame, and how often the game worked it out.
def bars
  $game_system = Struct.new(:conf).new({ :mod_hpgauge => 0 })
  sprite = Sprite_Battler.new
  shown = [0, 0, 1, 1, 0, 0, nil].map do |gauge|
    $game_system.conf[:mod_hpgauge] = gauge
    sprite.update_hp_bar
    sprite.hp_bar.visible ? sprite.hp_bar.drawn.dup : []
  end
  [shown, sprite.works]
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
game_folk = townsfolk
game_fielded = fielded
game_repaired, game_notes = repaired
game_shared = shared
game_kept, game_lists = kept
game_bars = bars
# The screen's layer comes without the classes that draw, as on an engine they are not made for.
load_scripts "logging", "hooks", "frame_times", "run", "bridge", "settings", "screen", "screen_layer"
lines = logged_lines { load_scripts "game_frame" }
part_walk, part_places = walk
part_moves, part_asks = town(town_events)
part_world, part_updates = world
part_folk = townsfolk

check("a walking character's sprite and its animation take the places the game gives them, frame by frame", part_walk, game_walk)
check("the character's place is worked out once per update without an animation and twice while one runs",
      [game_places, part_places], [24, 5 + 7 * 2])
check("the events of the town move as the game moves them, and only those that may move are asked whether they are near the screen",
      [part_moves, game_asks, part_asks], [game_moves, 24, 11])
check("every part is logged as the framework loads", [lines.grep(/game frame: (a character's|an event|the party|the sprite|a shared|a kept)/).size, lines.grep(/as the game has it/)], [9, []])
check("the events of a world map keep what the game gives them frame by frame, those at rest without the rest of their update",
      [part_world == game_world, game_updates, part_updates], [true, 1500, 515])
check("a sprite of the world map is in sight where the game has it so", [sight, game_sight.flatten.uniq.size], [game_sight, 2])
check("the sprites of a town show frame by frame what the game shows, with their places and balloons also away from the screen, where they are drawn no more",
      [part_folk[0, 2] == game_folk[0, 2], game_folk[1][3], game_folk[2], part_folk[2] < game_folk[2] * 2 / 3], [true, [7], 1200, true])
check("the party fields the members the game picks", [fielded, game_fielded[0]], [game_fielded, [3, 5, 6, 7]])

part_repaired, part_notes = repaired
check("a character is repaired once, again as another persona and again once the notes are cleared, and the notes are asked only until then",
      [part_repaired, part_repaired[1].size, game_notes, part_notes], [game_repaired, 12, 196, 28])
check("a variable is read under the id the game shares it by", [shared, shared.uniq.size], [game_shared, 5])
check("a kept item, weapon, armor or skill is what the game finds, without a look for its list", [kept, game_lists], [[game_kept, 0], 11])
Mod_Framework::Run.begin_run
check("the bar over an enemy shows what the game shows, worked out only with a gauge", [bars[0], game_bars[1], bars[1]], [game_bars[0], 7, 2])

raise_costs
rows = [20, 10].map { |mp| [[mp >= 10, 10, 1, mp >= 10], [mp >= 20, 20, 2, mp >= 20]] }
check("a skill list draws the costs a mod that loads late raises, as the character's MP drop, each worked out once a drawing", [skill_rows, Game_Actor.new(1).skill_mp_cost($data_skills[2])],
      [[rows, 16], 20])
raise_costs
check("a mod that raises a cost once a list has drawn raises it for the characters too", Game_Actor.new(1).skill_mp_cost($data_skills[2]), 40)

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
