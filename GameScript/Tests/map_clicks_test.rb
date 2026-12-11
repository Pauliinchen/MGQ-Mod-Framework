#----------------------------------------------------------------
#  map_clicks_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-11: Covered a menu beside a follower, which follows it, hides while its sprite does not show and
#                              closes once the game shows another map
#      Paulinchen  2026-12-02: Gave the map its events, tiles and scroll, which a click on the map reads to walk
#      Paulinchen  2026-11-18: Dropped the clicks with the mouse turned off, which the player can no longer turn off
#      Paulinchen  2026-11-16: Checked that a left click on the map presses nothing
#                            - Covered a menu for the mouse alone over the map, which leaves the keys to the game and closes once
#                              the pointer stays off it or on a click outside, which goes no further
#                            - Covered a right click on a HUD part whose greyed inside lets the pointer through
#                            - Covered a right click on a listed character and a left click beside it
#      Paulinchen  2026-11-15: Covered a right click on a HUD part that takes it, which opens no menu
#                            - Covered a follower under the faded map name, on a map drawn at fractions of pixels
#      Paulinchen  2026-11-14: Created
#
#----------------------------------------------------------------

# Covers map_clicks.rbx in a booted game against FakeTree, as a player clicks: on the free map a
# left click presses nothing and a right click opens the menu, but not on a HUD part that takes the right
# click itself, which is told instead; on a message a left click anywhere advances it,
# but not while the game asks; a click on the head of a character a mod listed goes to that mod and
# presses nothing, also under the map name window once its name faded; confirm talks to the listed
# character ahead unless an event starts there; a mod that
# takes them hears a right click on its character instead of the menu opening, and a left click
# beside its characters, which presses nothing; a menu for the mouse alone leaves the keys to
# the game and closes once the pointer stays off it, or on a click outside, which presses nothing;
# and a failing block is logged once.

require_relative "game_lists_support"
require_relative "layer_support"

# The tick's bits of the left button held and gone down, and of the right one.
LEFT_CLICK = 1 | 4
RIGHT_CLICK = 2 | 8

# The game's windows and options, and stand-ins for its map, message, hero and characters: a hero
# whose own check of the tile ahead starts an event while $event_starts, and characters placed in
# Floats, as the game's scrolling places them.
MAP_GAME = lambda do
  define_game_lists
  Object.send(:remove_const, :NWConst) if Object.const_defined?(:NWConst)
  Object.class_eval("module NWConst; module Config; CONTENTS = [{ :key => :return }]; DATA = {}; DATA_TEXT = {}; DEFAULT = {}; MOD_CONTENTS = [{ :key => :return }]; end; end")
  [:Scene_Map, :Game_Message, :Game_Map, :Game_Character, :Game_Player].each { |name| Object.send(:remove_const, name) if Object.const_defined?(name) }
  Object.class_eval <<-RUBY
    class Scene_Map; end
    class Game_Message
      attr_accessor :busy, :visible, :choice
      def busy?; @busy == true; end
      def choice?; @choice == true; end
    end
    class Game_Map
      Interpreter = Struct.new(:running?)
      def map_id; 1; end
      def interpreter; Interpreter.new(false); end
      def round_x_with_direction(x, d); x + (d == 6 ? 1 : d == 4 ? -1 : 0); end
      def round_y_with_direction(y, d); y + (d == 2 ? 1 : d == 8 ? -1 : 0); end
      def round_x(x); x; end
      def round_y(y); y; end
      def display_x; 0; end
      def display_y; 0; end
      def events; {}; end
      def events_xy(x, y); []; end
    end
    class Game_Character
      attr_accessor :x, :y, :character_name, :transparent, :opacity
      def initialize(x, y, name); @x, @y, @character_name, @transparent, @opacity = x, y, name, false, 255; end
      def screen_x; @x * 32.0 + 16; end
      def screen_y; @y * 32.0 + 32; end
      def screen_z; 100; end
      def pos?(x, y); @x == x && @y == y; end
    end
    class Game_Player < Game_Character
      attr_accessor :direction
      def transfer?; false; end
      def move_route_forcing; false; end
      def check_action_event; $event_starts; end
    end
  RUBY
  def Cache.character(name)
    name.start_with?("$") ? Bitmap.new(96, 192) : Bitmap.new(384, 256)
  end
end

# A mod's bar at the bottom of the map with one quickslot, which a right click tells; its count is
# greyed and lets the pointer through to the slot.
BAR_MOD = <<-RUBY
  module Test_Bar
    class Bar < Mod_Framework::UI::Component
      def render
        hud dock: :bottom, frame: false do
          paper clickable: true, id: :test_slot, width: 26, height: 26, on_right_click: -> { $righted << :slot } do
            text "1", id: :test_slot_count, disabled: true, inert: true
          end
        end
      end
    end
  end
RUBY

# Runs a frame with the pointer at a place and a mouse button gone down in it.
#
# @param at [Array<Integer>] The pointer on the game's screen.
# @param buttons [Integer] The tick's mouse bits.
def click_frame(at, buttons)
  $mouse_at = at
  $mouse_buttons = buttons
  frame
  $mouse_buttons = 0
end

in_game_folder do
  tree = FakeTree.new
  dll = tree_dll(tree)
  dll.answer("input.controls") { |_layout| nil }
  # C#'s pick of the frame under the pointer, as CharacterTopics answers it for frames that do not overlap.
  dll.answer("game.character_hit") { |(x, y, frames)| frames.index { |left, top, right, bottom| x >= left && x < right && y >= top && y < bottom } }
  boot_tree(dll, :game => MAP_GAME) do
    ui = Mod_Framework::UI
    $game_map = Game_Map.new
    $game_message = Game_Message.new
    $game_player = Game_Player.new(5, 5, "Actor1")
    $game_player.direction = 2
    $event_starts = false
    $scene_now = Scene_Map.new
    frame

    # On the free map a left click presses nothing, so the hero talks to nothing it faces, and a
    # right click opens the menu, each logged.
    click_frame([400, 300], LEFT_CLICK)
    talked = Input.trigger?(:C)
    click_frame([400, 300], RIGHT_CLICK)
    menu = Input.trigger?(:B)
    frame
    check("on the free map a left click presses nothing and a right click cancel, each logged",
          [talked, menu, $logged.grep(/map click: (left at \(400, 300\) pressed nothing|right at \(400, 300\) pressed B)/).size], [false, true, 2])

    # A quickslot of a HUD at the bottom takes the right click: the HUD takes the pointer there, so
    # the slot is told and the game's menu stays shut.
    $righted = []
    load_mod("Patch/Test_Bar.rb", BAR_MOD)
    ui.show(Test_Bar::Bar)
    frame
    slot = ui::Engine::Layer.tops.last.root.engine.find(:test_slot)
    tree.post("over", ui::Engine::Layer.tops.last.root.engine.node)
    frame
    tree.post("events", [[slot.node, "right_click"]])
    click_frame([320, 465], RIGHT_CLICK)
    count = ui::Engine::Layer.tops.last.root.engine.find(:test_slot_count)
    check("a right click on a HUD part with on_right_click runs it and opens no menu; its greyed count lets the pointer through [sent, told, menu, count]",
          [tree.nodes[slot.node][:props]["right_clicks"], $righted, Input.trigger?(:B), tree.nodes[count.node][:props].values_at("enabled", "inert")],
          [true, [:slot], false, [false, true]])
    tree.post("over", nil)
    frame

    # A menu for the mouse alone at the pointer, as a right click on another player opens it: the
    # pointer rests 4 px inside its top left corner and no row is lit; it holds no keys, so cancel
    # reaches the map; the pointer off it and back within 90 frames keeps it, off it for 90 frames
    # closes it; the next one closes on a click outside, which presses nothing on the map.
    answers = []
    $mouse_at = [300, 200]
    frame
    open_mouse_menu = lambda do
      ui.menu(["Invite", "Trade"], at: :pointer, opens: :down, mouse_only: true, close_on_leave: 90) { |choice, _index, why| answers << [choice, why] }
      frame
      menu = ui::Engine::Tree.roots.last
      tree.rects[menu.node] = [menu.at[0], menu.at[1], menu.width, 80]
      frame
      menu
    end
    menu = open_mouse_menu.call
    list = menu.children.find { |child| child.is_a?(ui::Engine::List) }
    frame([:B])
    cancelled = Input.trigger?(:B)
    check("a menu for the mouse alone at the pointer [its top left, the row lit, keys held, foot line, cancel reaches the map, still open]",
          [menu.at, list.index, ui::Engine::Capture.on?, menu.find(:mf_menu_keys), cancelled, menu.open?], [[296, 196], -1, false, nil, true, true])
    $mouse_at = [600, 450]
    60.times { frame }
    $mouse_at = [300, 210]
    frame
    $mouse_at = [600, 450]
    60.times { frame }
    kept = menu.open?
    31.times { frame }
    2.times { frame }
    check("off it for 60 frames and back keeps it; off it for 90 frames closes it, logged", [kept, menu.open?, answers, $logged.grep(/a menu closed without a choice: the pointer left it for 90 frames/).size],
          [true, false, [[nil, "the pointer left it"]], 1])
    answers.clear
    $mouse_at = [300, 200]
    frame
    menu = open_mouse_menu.call
    tree.post("events", [[menu.node, "close", "outside"]])
    click_frame([600, 450], LEFT_CLICK)
    pressed = Input.trigger?(:C)
    2.times { frame }
    check("a click outside closes it and presses nothing on the map", [menu.open?, pressed, answers], [false, false, [[nil, "a click outside"]]])

    # On a message a click anywhere advances it, but not while the game asks.
    $game_message.busy = true
    click_frame([30, 30], LEFT_CLICK)
    advanced = Input.trigger?(:C)
    $game_message.choice = true
    click_frame([30, 30], LEFT_CLICK)
    check("a left click advances a message, and picks nothing outside the game's choices", [advanced, Input.trigger?(:C)], [true, false])
    $game_message.busy = $game_message.choice = false

    # A tall follower below the hero: a click on its head, on the tile above its feet, goes to the mod.
    follower = Game_Character.new(5, 6, "$Tall")
    took = []
    ui::Game.on_character(:test_followers, :characters => lambda { [follower] }) { |character, how| took << [character, how] }
    click_frame([176, 6 * 32 - 8], LEFT_CLICK)
    pressed = Input.trigger?(:C)
    frame
    check("a left click on a listed character's head runs its block with :click and presses nothing",
          [took, pressed, $logged.grep(/map click: left at \(176, 184\) taken by test_followers/).size], [[[follower, :click]], false, 1])

    # Scene_Map keeps its see-through map name window open over the top left: once the name faded,
    # a click on the head of a follower under it still goes to the mod.
    took.clear
    name_window = Window_Base.new(0, 0, 240, 48)
    name_window.opacity = name_window.contents_opacity = 0
    $scene_now.instance_variable_set(:@map_name_window, name_window)
    follower.x, follower.y = 3, 0
    click_frame([112, 12], LEFT_CLICK)
    check("a left click on a follower's head under the faded map name runs its block", took, [[follower, :click]])
    follower.x, follower.y = 5, 6

    # Confirm facing the follower talks to it, but not where the game's own event starts.
    took.clear
    $game_player.check_action_event
    $event_starts = true
    $game_player.check_action_event
    check("confirm talks to the listed character ahead unless an event starts", took, [[follower, :talk]])

    # A mod that marks a character picked: a right click on it opens no game menu, a left click on
    # it picks it, and a left click beside it drops the pick and presses nothing.
    took.clear
    ui::Game.on_character(:test_followers, :takes => [:click, :right_click, :miss], :characters => lambda { [follower] }) { |character, how| took << [character, how] }
    click_frame([176, 184], RIGHT_CLICK)
    menu = Input.trigger?(:B)
    click_frame([176, 184], LEFT_CLICK)
    click_frame([400, 300], LEFT_CLICK)
    talked = Input.trigger?(:C)
    frame
    check("a right click on a listed character runs :right_click and opens no menu; a left click beside it runs :miss and presses nothing",
          [took, menu, talked, $logged.grep(/map click: right at \(176, 184\) taken by test_followers/).size],
          [[[follower, :right_click], [follower, :click], [nil, :miss]], false, false, 1])

    # A block that fails is logged once and presses nothing.
    ui::Game.on_character(:test_followers, :characters => lambda { [follower] }) { |_character, _how| raise ArgumentError, "no party" }
    click_frame([176, 184], LEFT_CLICK)
    click_frame([176, 184], LEFT_CLICK)
    pressed = Input.trigger?(:C)
    frame
    check("a failing block is logged once and presses nothing",
          [$logged.grep(/map characters: test_followers FAILED: ArgumentError: no party/).size, pressed], [1, false])

    # A right click on the follower opens a menu beside its sprite, given the follower itself: C#
    # learns the sprite's place, right of it and lined up with its top; the place follows the
    # follower as it steps on, and the menu hides while the sprite does not show.
    sprite = Sprite.new
    sprite.src_rect = Rect.new(0, 0, 32, 48)
    sprite.define_singleton_method(:character) { follower }
    spriteset = Object.new
    spriteset.instance_variable_set(:@character_sprites, [sprite])
    $scene_now.instance_variable_set(:@spriteset, spriteset)
    closed = []
    ui::Game.on_character(:test_followers, :takes => [:right_click], :characters => lambda { [follower] }) do |character, _how|
      ui.menu(["Talk", "Turn to me"], beside: character) { |choice, _index, why| closed << [choice, why] }
    end
    click_frame([176, 184], RIGHT_CLICK)
    frame
    menu = ui::Engine::Tree.roots.last
    props = tree.nodes[menu.node][:props]
    check("a menu beside the follower [its id, the sprite's place, the side, lined up with its top]",
          [menu.id, props["beside"], props["side"], props["line_up"]], [:mf_menu, [160, 176, 32, 48], "right", "start"])
    follower.x = 6
    frame
    stepped = props["beside"]
    sprite.visible = false
    frame
    hidden = [props["visible"], menu.open?]
    sprite.visible = true
    frame
    check("the menu follows the follower a tile right, hides while its sprite does not show and shows again",
          [stepped, hidden, props["visible"]], [[192, 176, 32, 48], [false, true], true])

    # With the map zoomed to 200% the sprite's place is twice as large on the screen; once the game
    # shows another map, where the follower has no sprite, the menu closes without a choice.
    Mod_Framework::Screen::Layer.with_zoom(2) { frame }
    zoomed = props["beside"]
    $game_map.define_singleton_method(:map_id) { 2 }
    sprite.visible = false
    2.times { frame }
    check("the menu at a zoom of 200%, and after the game showed another map [the place, open, the block told]",
          [zoomed, menu.open?, closed], [[384, 352, 64, 96], false, [[nil, "its mod closed it"]]])
  end
end
