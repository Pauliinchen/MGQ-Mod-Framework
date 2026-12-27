#----------------------------------------------------------------
#  map_walk_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Left a click without a walk while Click walk is off, a mod's walk going on
#                            - Covered the mark on the goal of a click walk
#      Paulinchen  2026-12-02: Covered the walk on a left click on the ground, a chest, a door and an event that does nothing
#      Paulinchen  2026-11-18: Answered the window topic of a plan
#      Paulinchen  2026-11-16: Created
#
#----------------------------------------------------------------

# Covers map_walk.rbx in a booted game against FakeTree, as a mod and a player walk the hero: a
# mod's click block walks to an NPC behind a wall with the game's own steps, turns to it and
# presses confirm once, which talks to it, while the click that started the walk did not end it and
# walked nothing itself; a left click on the ground walks there until a direction ends the walk with
# :input and moves the hero that way; a click on a chest walks up and opens it, one on a door walks
# onto it and it starts, one on an event that does nothing walks up to it, and Click walk off, or a
# mod that holds the click walk off, leaves a click without a walk while a mod's own walk still runs; an NPC stepping into the path makes a new plan around
# it; the target leaving the map ends the walk with :lost_target and an event starting with
# :interruption; a walled-in tile answers false and runs nothing. Each start and end is logged. The
# goal of a click walk is marked: round the tile or the NPC clicked, which the mark follows, until the
# walk arrives or stops and the mark faded out, or until the map changes or its viewport is freed; a
# mod's walk_to and a click that walks nowhere mark nothing.

require_relative "game_lists_support"

# The tick's bits of the left button held and gone down.
LEFT_CLICK = 1 | 4

# Stand-ins for the game's map, message, hero and events: a map of 12 x 8 tiles whose walls are
# $game_map.walls, a hero who steps at once with move_straight as the game's step check allows,
# starts a touch event below it that it steps on and talks to the event ahead on confirm, events with
# the game's trigger, priority and command list, and Input.dir4 answering $dir4.
WALK_GAME = lambda do
  define_game_lists
  Object.send(:remove_const, :NWConst) if Object.const_defined?(:NWConst)
  Object.class_eval("module NWConst; module Config; CONTENTS = [{ :key => :return }]; DATA = {}; DATA_TEXT = {}; DEFAULT = {}; MOD_CONTENTS = [{ :key => :return }]; end; end")
  [:Scene_Map, :Game_Message, :Game_Map, :Game_Character, :Game_Event, :Game_Player].each { |name| Object.send(:remove_const, name) if Object.const_defined?(name) }
  Object.class_eval <<-RUBY
    module Input; def self.dir4; $dir4.to_i; end; end
    class Scene_Map
      def initialize; @spriteset = Object.new; @spriteset.instance_variable_set(:@viewport1, Viewport.new); end
    end
    class Game_Message
      attr_accessor :busy, :visible
      def busy?; @busy == true; end
    end
    class Game_Map
      Interpreter = Struct.new(:running, :event_id) do
        def running?; running; end
      end
      attr_accessor :events, :walls, :map_id, :display_x, :display_y
      attr_reader :interpreter
      def initialize
        @events, @walls, @interpreter = {}, [], Interpreter.new(false, 0)
        @map_id, @display_x, @display_y = 1, 0, 0
      end
      def width; 12; end
      def height; 8; end
      def loop_horizontal?; false; end
      def loop_vertical?; false; end
      def valid?(x, y); x >= 0 && x < 12 && y >= 0 && y < 8; end
      def round_x(x); x; end
      def round_y(y); y; end
      def round_x_with_direction(x, d); x + (d == 6 ? 1 : d == 4 ? -1 : 0); end
      def round_y_with_direction(y, d); y + (d == 2 ? 1 : d == 8 ? -1 : 0); end
      def counter?(x, y); false; end
      def adjust_x(x); x - @display_x; end
      def adjust_y(y); y - @display_y; end
      def events_xy(x, y); @events.values.select { |event| event.pos?(x, y) }; end
    end
    class Game_Character
      attr_accessor :x, :y, :character_name, :transparent, :opacity, :direction, :through
      def initialize(x, y); @x, @y, @character_name, @transparent, @opacity, @direction, @through = x, y, "$Villager", false, 255, 2, false; end
      def real_x; @x; end
      def real_y; @y; end
      def screen_x; @x * 32 + 16; end
      def screen_y; @y * 32 + 32; end
      def screen_z; 100; end
      def tile_id; 0; end
      def pos?(x, y); @x == x && @y == y; end
      def normal_priority?; true; end
      def move_straight(d); end
      def turn_toward_character(character)
        sx, sy = @x - character.x, @y - character.y
        @direction = sx.abs > sy.abs ? (sx > 0 ? 4 : 6) : (sy > 0 ? 8 : 2)
      end
    end
    class Game_Event < Game_Character
      attr_accessor :id, :starting, :map_id, :talks, :trigger, :priority, :list
      def initialize(id, x, y)
        super(x, y)
        @id, @starting, @map_id, @talks, @trigger, @priority, @list = id, false, 1, 0, 0, 1, [:text, :end]
      end
      def normal_priority?; @priority == 1; end
      def trigger_in?(triggers); triggers.include?(@trigger); end
      def empty?; !@list || @list.size <= 1; end
    end
    class Game_Player < Game_Character
      attr_reader :steps
      def initialize(x, y); super(x, y); @steps = []; end
      def transfer?; false; end
      def move_route_forcing; false; end
      def moving?; false; end
      def movable?; !$game_message.busy?; end
      def map_passable?(x, y, d); !$game_map.walls.include?([x, y]); end
      def passable?(x, y, d)
        x2, y2 = $game_map.round_x_with_direction(x, d), $game_map.round_y_with_direction(y, d)
        $game_map.valid?(x2, y2) && map_passable?(x, y, d) && map_passable?(x2, y2, 10 - d) &&
          $game_map.events.values.none? { |event| event.pos?(x2, y2) && !event.through && event.normal_priority? }
      end
      def move_straight(d)
        @steps << d
        @direction = d
        return unless passable?(@x, @y, d)

        @x, @y = $game_map.round_x_with_direction(@x, d), $game_map.round_y_with_direction(@y, d)
        $game_map.events_xy(@x, @y).each { |event| event.starting = true if !event.normal_priority? && event.trigger_in?([1, 2]) && !event.empty? }
      end
      def move_by_input
        move_straight(Input.dir4) if movable? && Input.dir4 > 0
      end
      def check_action_event
        x, y = $game_map.round_x_with_direction(@x, @direction), $game_map.round_y_with_direction(@y, @direction)
        event = $game_map.events.values.find { |each| each.pos?(x, y) }
        event.talks += 1 if event
        !event.nil?
      end
      def update
        move_by_input
        check_action_event if movable? && Input.trigger?(:C)
      end
    end
  RUBY
  def Cache.character(_name)
    @sheet ||= Bitmap.new(96, 192)
  end
end

# Runs one frame of the map: the frame before shows, Input reads the frame's buttons, then the hero
# updates as Scene_Map updates it.
#
# @param pressed [Array<Symbol>] The game's buttons pressed in this frame.
def walk_frame(pressed = [])
  frame(pressed)
  $game_player.update
end

# Runs map frames until no walk runs, at most a number of them.
#
# @param most [Integer] The most frames.
def walk_on(most = 40)
  most.times do
    break unless Mod_Framework::UI::Game.walking?

    walk_frame
  end
end

# Puts the hero on a tile, facing down, and forgets its steps.
#
# @param x [Integer] The tile's x.
# @param y [Integer] The tile's y.
def place_hero(x, y)
  $game_player.x, $game_player.y, $game_player.direction = x, y, 2
  $game_player.steps.clear
end

# Runs a map frame with a left click at a point of the screen.
#
# @param at [Array<Integer>] The pointer on the game's screen.
def click_frame(at)
  $mouse_at = at
  $mouse_buttons = LEFT_CLICK
  walk_frame
  $mouse_buttons = 0
end

# Tells the tiles marked in the view, each by where the middle of its mark lies.
#
# @return [Array<Array<Float>>] The tiles, [x, y] from the view's top left.
def marked_tiles
  map = $scene_now.instance_variable_get(:@spriteset).instance_variable_get(:@viewport1)
  marks = ObjectSpace.each_object(Sprite).select { |sprite| !sprite.disposed? && sprite.viewport.equal?(map) }
  marks.map { |mark| [(mark.x - mark.ox + mark.src_rect.width / 2) / 32.0 - 0.5, (mark.y - mark.oy + mark.src_rect.height / 2) / 32.0 - 0.5] }
end

# Tells whether the hero stands next to a character and faces it.
#
# @param character [Game_Character] The character.
# @return [Boolean] Whether it does.
def facing?(character)
  ahead = [$game_map.round_x_with_direction($game_player.x, $game_player.direction), $game_map.round_y_with_direction($game_player.y, $game_player.direction)]
  ahead == [character.x, character.y]
end

in_game_folder do
  tree = FakeTree.new
  dll = tree_dll(tree)
  dll.answer("input.controls") { |_layout| nil }
  dll.answer("game.character_hit") { |(x, y, frames)| frames.index { |left, top, right, bottom| x >= left && x < right && y >= top && y < bottom } }
  # WalkTopics.WindowTopic in C#, which WalkTopicsTests covers: here the whole map, which does not loop.
  dll.answer("game.walk_window") { |(width, height, _loops_x, _loops_y, hero, goals)| [0, 0, width, height, hero, goals] }
  # WalkTopics.PathTopic in C#, which WalkTopicsTests covers: the first shortest path the window's
  # bits allow, found breadth first.
  dll.answer("game.walk_path") do |(width, height, tiles, start, goals)|
    bits = tiles.unpack("C*")
    paths = { start => [] }
    queue = [start]
    found = nil
    until queue.empty? || found
      x, y = queue.shift
      found = paths[[x, y]] if goals.include?([x, y])
      { 2 => [0, 1, 1, 8], 4 => [-1, 0, 2, 4], 6 => [1, 0, 4, 2], 8 => [0, -1, 8, 1] }.each do |direction, (dx, dy, bit, back)|
        next_x, next_y = x + dx, y + dy
        next if paths.key?([next_x, next_y]) || next_x < 0 || next_y < 0 || next_x >= width || next_y >= height
        there = bits[next_y * width + next_x]
        next if (bits[y * width + x] & bit).zero? || (there & back).zero? || (there & 16).nonzero?

        paths[[next_x, next_y]] = paths[[x, y]] + [direction]
        queue << [next_x, next_y]
      end
    end
    found
  end
  boot_tree(dll, :game => WALK_GAME) do
    ui = Mod_Framework::UI
    $game_map = Game_Map.new
    $game_map.walls = (0..5).map { |y| [4, y] }
    $game_message = Game_Message.new
    $game_player = Game_Player.new(1, 2)
    $scene_now = Scene_Map.new
    npc = Game_Event.new(7, 7, 2)
    $game_map.events = { 7 => npc }
    ended = []
    frame

    # A click on the NPC behind the wall: the hero walks around it with move_straight, turns to the
    # NPC and confirm talks to it once; the click that started the walk did not end it.
    started = nil
    ui::Game.on_character(:test_walk, :takes => [:click], :characters => lambda { [npc] }) do |event, _how|
      started = ui::Game.walk_to(event, :act => :talk) { |how| ended << how }
    end
    click_frame([npc.screen_x, npc.screen_y - 16])
    walk_on
    frame
    check("a click's walk to the NPC behind the wall [started, ended, facing it, its talks, the steps taken]",
          [started, ended, facing?(npc), npc.talks, $game_player.steps.size], [true, [:arrival], true, 1, 13])
    check("the walk's start and end are logged, and the mod's click walked nothing itself",
          [$logged.grep(/map walk: .* to event 7 at \(7, 2\), 13 steps, act talk/).size,
           $logged.grep(/map walk: to event 7 at \(7, 2\) ended: arrival after 13 steps, 0 new plans, pressed C/).size,
           $logged.grep(/map walk: click walk/).size], [1, 1, 0])

    # A left click on the ground walks the hero there; Up after two steps ends the walk and moves
    # the hero up.
    place_hero(1, 6)
    click_frame([10 * 32 + 16, 6 * 32 + 16])
    walk_frame
    $dir4 = 8
    walk_frame
    $dir4 = 0
    frame
    check("a click on the ground walks there until Up after two steps moves the hero up, logged",
          [ui::Game.walking?, [$game_player.x, $game_player.y], $logged.grep(/map click: left at \(336, 208\) walks to \(10, 6\)/).size,
           $logged.grep(/map walk: click walk to \(10, 6\), 9 steps\z/).size, $logged.grep(/map walk: to \(10, 6\) ended: input \(a press\) after 2 steps/).size],
          [false, [3, 5], 1, 1, 1])

    # A click on a chest's lid, on the tile above it, walks up to it, turns to it and opens it
    # with confirm once.
    chest = Game_Event.new(9, 9, 4)
    $game_map.events[9] = chest
    place_hero(1, 6)
    click_frame([chest.screen_x, chest.screen_y - 40])
    walk_on
    frame
    check("a click on a chest walks up, turns to it and opens it once, logged",
          [facing?(chest), chest.talks, ui::Game.walking?, $logged.grep(/map click: left at \(304, 120\) walks to event 9 at \(9, 4\)/).size,
           $logged.grep(/map walk: to event 9 at \(9, 4\) ended: arrival after \d+ steps, 0 new plans, pressed C/).size],
          [true, 1, false, 1, 1])
    $game_map.events.delete(9)

    # A door below the hero that starts on touch and draws nothing: a click on its tile walks onto
    # it, and it starts as the hero steps on it, without a confirm.
    door = Game_Event.new(10, 2, 0)
    door.character_name, door.priority, door.trigger = "", 0, 1
    $game_map.events[10] = door
    place_hero(1, 6)
    click_frame([2 * 32 + 16, 16])
    walk_on
    check("a click on a door walks onto it and it starts, logged",
          [[$game_player.x, $game_player.y], door.starting, door.talks, $logged.grep(/map walk: to event 10 at \(2, 0\) ended: arrival \(it started by itself\)/).size],
          [[2, 0], true, 0, 1])
    $game_map.events.delete(10)

    # A sign that does nothing is walked up to and nothing is pressed; while a mod holds the click
    # walk off, a click walks nowhere.
    sign = Game_Event.new(11, 9, 6)
    sign.list = [:end]
    $game_map.events[11] = sign
    place_hero(6, 6)
    click_frame([sign.screen_x, sign.screen_y - 16])
    walk_on
    frame
    faced = facing?(sign)
    held = ui::Game.click_walk(:test_minigame, false)
    place_hero(6, 6)
    click_frame([10 * 32 + 16, 3 * 32 + 16])
    walk_frame
    released = ui::Game.click_walk(:test_minigame, true)
    check("a click on an event that does nothing walks up to it and presses nothing; held off, a click walks nowhere, logged",
          [faced, sign.talks, held, $game_player.steps, released,
           $logged.grep(/map walk: to event 11 at \(9, 6\) ended: arrival after 2 steps, 0 new plans\z/).size,
           $logged.grep(/map click: left at \(336, 112\) pressed nothing, the click walk is off for test_minigame/).size],
          [true, 0, false, [], true, 1, 1])
    $game_map.events.delete(11)

    # With Click walk off a click on the ground walks nowhere, while a mod's walk_to still walks.
    ui::Engine::Mouse.turn(:click_walk, false)
    place_hero(6, 6)
    click_frame([10 * 32 + 16, 3 * 32 + 16])
    clicked = ui::Game.walking?
    walked = ui::Game.walk_to([8, 6])
    walk_on
    ui::Engine::Mouse.turn(:click_walk, true)
    check("Click walk off leaves a click on the ground without a walk, logged, a mod's walk going on [walking, a mod's walk, the hero's tile, logged]",
          [clicked, walked, [$game_player.x, $game_player.y], $logged.grep(/map click: left at \(336, 112\) pressed nothing, Click walk is off/).size],
          [false, true, [8, 6], 1])

    # An NPC steps into the path: the refused step makes a new plan around it.
    place_hero(1, 6)
    ended.clear
    ui::Game.walk_to([10, 6]) { |how| ended << how }
    2.times { walk_frame }
    $game_map.events[8] = Game_Event.new(8, 4, 6)
    walk_on
    frame
    $game_map.events.delete(8)
    check("an NPC in the path makes a new plan around it [ended, the hero's tile, logged]",
          [ended, [$game_player.x, $game_player.y], $logged.grep(/to \(10, 6\) ended: arrival after \d+ steps, 1 new plan\z/).size], [[:arrival], [10, 6], 1])

    # The target leaves the map; an event starts.
    place_hero(1, 6)
    ended.clear
    ui::Game.walk_to(npc) { |how| ended << how }
    2.times { walk_frame }
    npc.map_id = 2
    walk_frame
    npc.map_id = 1
    ui::Game.walk_to(npc) { |how| ended << how }
    walk_frame
    $game_map.interpreter.running, $game_map.interpreter.event_id = true, 3
    walk_frame
    $game_map.interpreter.running = false
    check("the target leaving the map and an event starting end the walk, logged",
          [ended, $logged.grep(/ended: lost_target \(it is not on this map\)/).size, $logged.grep(/ended: interruption \(an event runs\)/).size],
          [[:lost_target, :interruption], 1, 1])

    # The mark of a click walk on the ground keeps its tile as the map scrolls and fades out over the
    # look's fade frames once the hero arrived; one on the NPC follows it until the walk stops.
    fade = Mod_Framework::UI::Engine::Theme.frames(:fade)
    place_hero(1, 6)
    click_frame([10 * 32 + 16, 6 * 32 + 16])
    frame
    marked = [marked_tiles]
    $game_map.display_x = 2.5
    frame
    marked << marked_tiles
    $game_map.display_x = 0
    walk_on
    marked << marked_tiles
    fade.times { frame }
    marked << marked_tiles
    check("a click on the ground marks its tile until the hero arrived and the mark faded [at the click, scrolled, at the arrival, faded]",
          marked, [[[10.0, 6.0]], [[7.5, 6.0]], [[10.0, 6.0]], []])

    place_hero(1, 6)
    ui::Game.on_character(:test_walk, :takes => [:right_click], :characters => lambda { [npc] }) { |_event, _how| }
    click_frame([npc.screen_x, npc.screen_y - 16])
    frame
    marked = [marked_tiles]
    npc.x = 8
    frame
    marked << marked_tiles
    ui::Game.stop_walk
    fade.times { frame }
    marked << marked_tiles
    npc.x = 7
    check("a click on the NPC marks its tile, follows it and goes as the walk stops", marked, [[[7.0, 2.0]], [[8.0, 2.0]], []])

    # The map changes and the viewport is freed under a mark; a mod's walk and a click that walks
    # nowhere mark nothing; without animations the mark goes with the walk.
    click_frame([10 * 32 + 16, 6 * 32 + 16])
    frame
    marked = [marked_tiles.size]
    $game_map.map_id = 2
    frame
    marked << marked_tiles.size
    $game_map.map_id = 1
    ui::Game.stop_walk
    click_frame([10 * 32 + 16, 6 * 32 + 16])
    frame
    marked << marked_tiles.size
    $scene_now.instance_variable_get(:@spriteset).instance_variable_get(:@viewport1).dispose
    frame
    marked << marked_tiles.size
    $scene_now = Scene_Map.new
    ui::Game.walk_to([10, 6])
    frame
    marked << marked_tiles.size
    ui::Game.stop_walk
    click_frame([10 * 32 + 16, 6 * 32 + 16])
    Mod_Framework::UI::Engine::MapWalk.reset
    marked << marked_tiles.size
    click_frame([4 * 32 + 16, 16])
    frame
    marked << marked_tiles.size
    Mod_Framework::UI::Engine::Animations.turn(false)
    click_frame([10 * 32 + 16, 6 * 32 + 16])
    frame
    marked << marked_tiles.size
    ui::Game.stop_walk
    marked << marked_tiles.size
    Mod_Framework::UI::Engine::Animations.turn(true)
    check("marks [a click, another map, a click, its viewport freed, a mod's walk, F12, a wall clicked, a click without animations, its stop]",
          marked, [1, 0, 1, 0, 0, 0, 0, 1, 0])
    check("no mark failed", $logged.grep(/marking a goal FAILED/), [])

    # A tile walled in on every side cannot be walked to.
    $game_map.walls += [[9, 1], [11, 1], [10, 0], [10, 2]]
    ended.clear
    refused = ui::Game.walk_to([10, 1]) { |how| ended << how }
    frame
    check("a walled-in tile answers false and runs nothing, logged",
          [refused, ended, ui::Game.walking?, $logged.grep(/map walk: .* to \(10, 1\) refused: no path \(\d+ x \d+ tiles searched\)/).size], [false, [], false, 1])
  end
end
