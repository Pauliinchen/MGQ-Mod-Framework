#----------------------------------------------------------------
#  message_room_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Checked the item choice placed from inside the message band
#      Paulinchen  2026-12-26: Checked that the gift list under a question keeps the game's rows in one column, inside the box over the Bar
#      Paulinchen  2026-12-24: Checked that the box of a question with two choices or a number ends on the top of a box docked at the bottom
#                            - Checked that the choice list ends at the message's right edge on a screen wider than the message's band
#      Paulinchen  2026-12-21: Checked the message the player moves with Alt, the boxes with it following it, on a page change, beside a
#                              docked box and put back by Interface Positions
#                            - Moved into the Mod Framework from MGQ Online's bar_room_test.rb, against any box docked along an edge
#      Paulinchen  2026-12-14: Checked a message and its name box beside a Bar at the bottom at UI Size Medium
#                            - Gave the number input its digits and columns, which the Mod Framework lets the pointer pick
#                            - Checked the room beside the Bar while the Mod Framework draws its UI smaller than the game's screen
#                            - Checked a message beside a Bar at the left in the message band the Mod Framework draws the game's windows in
#                            - Checked the name box at the left of a message beside a Bar at the right
#                            - Checked the choice list and the key item choice lined up with a message narrower than the room
#                            - Checked the gold window at the right edge of a message narrower than the room
#      Paulinchen  2026-11-16: Expected a box over the game's message drawn above it
#                            - Created
#
#----------------------------------------------------------------

# Covers the room of the game's message, game_message_room.rbx: beside a box docked along the left,
# the top or the bottom edge, the game's message, its name box, its gold window, the choice list,
# the number input and the key item choice keep to the room the box leaves, each by the game's own
# rule with that room for the screen, drawn over the message where they cover it; a message that
# shows stays where it is when the box moves; with the box hidden for a CG every box stands where
# the game puts it, while the room before the CG stays at hand for a part that must not jump. The
# player moves the map's message with Alt: it stands where they left it on every page, kept in the
# room, the boxes with it following it, until Interface Positions puts it back. With Speech Bubbles
# the box of a question holds its choices and ends where the room does, and pages by its text. The room the docks
# leave is C#'s (Docks), as the places the player arranges are (LayoutModel); here the fake tree
# and the fake DLL tell them.

require_relative "speech_support"

# The game's message window with Yanfly's, its gold window, name box, choice list, number input and
# key item choice, placed and sized as the game's scripts do, made anew for each boot.
MESSAGE_GAME = lambda do
  %w[Game_Message BackSprite Window_NameMessage Window_Message Window_ChoiceList Window_NumberInput Window_KeyItem].each do |name|
    Object.send(:remove_const, name) if Object.const_defined?(name)
  end
  Object.class_eval <<-RUBY
    class Game_Message; attr_accessor :position; def visible; false; end; end
    class BackSprite
      attr_accessor :x, :y
      attr_reader :bitmap, :src_rect
      def initialize; @x = 0; @y = 0; @bitmap = Struct.new(:width, :height).new(640, 120); @src_rect = Struct.new(:values) { def set(*v); self.values = v; end }.new; end
      def disposed?; false; end
    end
    class Window_Base; attr_accessor :active, :viewport; end
    class Window_NameMessage < Window_Base
      def initialize(message); super(0, 0, 120, 48); @message_window = message; end
      def start(_text, x_position); set_x_position(x_position); set_y_position; @active = true; end
      def set_x_position(_x_position); self.x = [[@message_window.x, Graphics.width - width].min, 0].max; end
      def set_y_position; self.y = $game_message.position.zero? ? @message_window.height : @message_window.y - height; end
    end
    class Window_Message < Window_Base
      attr_reader :gold_window, :name_window, :back_sprite, :contents_made
      def initialize
        super(0, 0, Graphics.width, 120)
        @z = 200
        @contents_made = 0
        @gold_window = Window_Base.new(Graphics.width - 160, 0, 160, 48)
        @name_window = Window_NameMessage.new(self)
        @back_sprite = BackSprite.new
      end
      def create_contents; @contents_made += 1; end
      def window_width; Graphics.width; end
      def new_page(*_args); end
      def close_and_wait; end
      def update_placement
        self.y = $game_message.position * (Graphics.height - height) / 2
        @gold_window.y = y > 0 ? 0 : Graphics.height - @gold_window.height
      end
      def update_back_sprite; @back_sprite.y = y; end
      def adjust_message_window_size
        self.height = 120
        self.width = window_width
        create_contents
        update_placement
        self.x = (Graphics.width - width) / 2
        start_name_window
      end
      def start_name_window; @name_window.start("Granberia", 1); end
    end
    class Window_ChoiceList < Window_Base
      def initialize(message, rows); super(0, 0, 120, rows * 24 + 24); @message_window = message; end
      def update_placement
        self.x = Graphics.width - width
        self.y = @message_window.y >= Graphics.height / 2 ? @message_window.y - height : @message_window.y + @message_window.height
      end
    end
    class Window_NumberInput < Window_Base
      def initialize(message); super(0, 0, 144, 48); @message_window = message; end
      def item_max; 4; end
      def col_max; 4; end
      def update_placement
        self.x = (Graphics.width - width) / 2
        self.y = @message_window.y >= Graphics.height / 2 ? @message_window.y - height - 8 : @message_window.y + @message_window.height + 8
      end
    end
    class Window_KeyItem < Window_Base
      attr_writer :message_window
      def initialize; super(0, 0, 640, 120); end
      def update_placement
        self.y = @message_window.y < Graphics.height / 2 ? Graphics.height - height : 0
      end
    end
  RUBY
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => MESSAGE_GAME) do
    ui = Mod_Framework::UI
    $game_message = Game_Message.new
    $game_message.position = 2
    docked = lambda do |free|
      tree.post("free", free)
      frame
    end

    # A box docked as a column on the left edge: the room beside it is 574 wide from x 66.
    docked.call([66, 0, 574, 480])
    message = Window_Message.new
    $logged = []
    message.adjust_message_window_size
    check("a bottom message stands right of the box, as wide as the room, its contents made for that width",
          [ui.free_rect, message.x, message.width, message.y, message.contents_made], [[66, 0, 574, 480], 66, 574, 360, 2])
    check("its name box above it at its left, its gold window at the room's top right",
          [message.name_window.x, message.name_window.y, message.gold_window.x, message.gold_window.y], [66, 312, 480, 0])
    message.update_back_sprite
    check("its dim background lies under the message alone", [message.back_sprite.x, message.back_sprite.src_rect.values], [66, [0, 0, 574, 120]])
    frame
    check("the log says the room the boxes keep to", $logged.grep(/\Amessage room: /), ["message room: the game's message boxes keep to 66,0 574x480"])
    number = Window_NumberInput.new(message)
    number.update_placement
    check("a number input stands centered in the room, 8 px above the message", [number.x, number.y], [281, 304])

    # Moved to the top edge, the box leaves the message that shows where it is; the next stands under it.
    docked.call([0, 32, 640, 448])
    check("a message that shows stays where it is when the box moves", [message.x, message.y], [66, 360])
    $game_message.position = 0
    message.adjust_message_window_size
    check("a top message stands under the box, as wide as the screen, its name box under it and its gold window at the bottom",
          [message.x, message.y, message.width, message.name_window.y, message.gold_window.y], [0, 32, 640, 152, 432])

    # A column on the bottom edge leaves 196 px: a choice list above the bottom message keeps to the
    # room, over the message's top rather than the box.
    docked.call([0, 0, 640, 196])
    $game_message.position = 2
    message.adjust_message_window_size
    choices = Window_ChoiceList.new(message, 3)
    choices.update_placement
    key_item = Window_KeyItem.new
    key_item.message_window = message
    key_item.update_placement
    check("the bottom message stands on the band, the choice list at the room's top right over the message's top, drawn over it",
          [message.y, choices.x, choices.y, choices.z > message.z], [76, 520, 0, true])
    check("the key item choice as wide as the room at its top, drawn over the message", [key_item.x, key_item.width, key_item.y, key_item.z > message.z],
          [0, 640, 0, true])

    # Hidden for a CG, the box leaves the whole screen: every box where the game puts it; the room
    # before the CG stays at hand for a part that keeps to it meanwhile.
    cutscene = ui::Game.method(:cutscene?)
    ui::Game.define_singleton_method(:cutscene?) { true }
    docked.call([0, 0, 640, 480])
    message.adjust_message_window_size
    choices.update_placement
    check("with the box hidden for a CG the message and the choice list stand where the game puts them, the list at the game's z, " \
          "and the room before the CG stays at hand [message x, y, width, list x, y, z, the room kept]",
          [message.x, message.y, message.width, choices.x, choices.y, choices.z, ui.free_rect(true)], [0, 360, 640, 520, 264, 100, [0, 0, 640, 196]])
    ui::Game.define_singleton_method(:cutscene?, cutscene)

    # At 640 x 480 the framework draws its UI at a share below 1, in a screen of 709 x 532 UI
    # pixels, where the docks lie. Under New Look it draws the game's windows at its own scale in
    # the middle 640 of that screen, 34 px in: a message beside a box at the left takes the room up
    # to the screen's right edge there, and a bottom message keeps above a box at the bottom. The
    # map runs as the game's screen at the game's share of 1.
    layer = Mod_Framework::Screen::Layer
    layer.instance_variable_set(:@share, 0.9023)
    layer.instance_variable_set(:@screen_share, 1)
    docked.call([66, 0, 643, 532])
    message.adjust_message_window_size
    choices.update_placement
    check("with the UI at a share of 0.9023 a message beside a box at the left is the game's 640 wide, centered in the 643 px room " \
          "the band's 34 px in; its gold window at the message's right, as the game's own screen lines it up [message x, width, gold right]",
          [message.x, message.width, message.gold_window.x + message.gold_window.width], [33, 640, 673])
    key_item.update_placement
    check("the choice list ends at the message's right edge and the key item choice is as wide as the message from its left, " \
          "as the game's own screen lines them up with its message [list right, key item x, width]",
          [choices.x + choices.width, key_item.x, key_item.width], [673, 33, 640])
    docked.call([0, 0, 559, 532])
    message.adjust_message_window_size
    check("a message beside a box at the right fills the room from 34 px left of the game's screen, its name box at its left, " \
          "which Yanfly keeps on the game's screen [message x, width, name box x]",
          [message.x, message.width, message.name_window.x], [-34, 559, -34])
    docked.call([0, 0, 709, 500])
    message.adjust_message_window_size
    check("a bottom message keeps above a box at the bottom in the game's pixels [the message's bottom]", message.y + message.height, 451)

    # At UI Size Medium on 960 x 720 the game's screens open at the UI's own share of 0.75, in its
    # screen of 853 x 640: the game's message, as wide as the band, stands centered over a box at the
    # bottom and on it, its name box above it at its left. The room was turned into a 640 x 480
    # screen, which left the message at the screen's left and the name box far above it.
    layer.instance_variable_set(:@share, 0.75)
    layer.instance_variable_set(:@game_share, 0.75)
    layer.instance_variable_set(:@screen_share, 0.75)
    graphics = [Graphics.method(:width), Graphics.method(:height)]
    Graphics.define_singleton_method(:width) { 853 }
    Graphics.define_singleton_method(:height) { 640 }
    band_width = Window_Message.instance_method(:window_width)
    Window_Message.send(:define_method, :window_width) { 640 }
    docked.call([0, 0, 853, 608])
    message.adjust_message_window_size
    check("at UI Size Medium a bottom message stands centered on a box at the bottom, its name box above it at its left " \
          "[message x, width, bottom, name box x, name box bottom]",
          [message.x, message.width, message.y + message.height, message.name_window.x, message.name_window.y + message.name_window.height],
          [106, 640, 608, 106, 488])
    # The game places its boxes in the message's band, the middle 640 of that screen.
    layer.instance_variable_set(:@ui_depth, 1)
    layer.in_band(choices) do
      choices.x = 640 - choices.width
      choices.y = message.y - choices.height
    end
    Mod_Framework::MessageRoom.place_beside_message(choices, :right, 0)
    check("at UI Size Medium the choice list the game placed in the message's band ends at the message's right edge, above it " \
          "[list right, list bottom]", [choices.x + choices.width, choices.y + choices.height], [746, 488])
    key_item.x = 0
    layer.in_band(key_item) { key_item.update_placement }
    check("placed from inside the band too, the item choice stands over the message [x, width]", [key_item.x, key_item.width], [106, 640])
    layer.instance_variable_set(:@ui_depth, 0)
    Window_Message.send(:define_method, :window_width, band_width)
    Graphics.define_singleton_method(:width, graphics[0])
    Graphics.define_singleton_method(:height, graphics[1])
  end
end

# The player moves the map's message with Alt while a choice waits: the message follows the drag,
# its name box and the choice list follow it by their own rules, and a drag onto a box docked at the
# bottom keeps it above that box. Left there, the next page and a message at the top stand there too,
# kept below a box docked at the top; Interface Positions puts it back where the room places it, at
# the size the room gave the page.
in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  fake.answer("ui.layout.reset") { |_request| [0, 0, 0, 0] }
  boot_tree(fake, :game => MESSAGE_GAME) do
    layout = Mod_Framework::UI::Engine::Layout
    Window_Message.send(:define_method, :window_width) { 480 }
    $game_message = Game_Message.new
    $game_message.position = 2
    tree.post("free", [0, 0, 640, 448])
    frame
    message = Window_Message.new
    message.adjust_message_window_size
    choices = Window_ChoiceList.new(message, 3)
    message.instance_variable_set(:@choice_window, choices)
    choices.active = true
    choices.update_placement
    frame
    rule = Mod_Framework::UI::Engine::Adopt.rules.find { |each| each.id == :game_Window_Message }
    check("the map's message is a box the player moves with Alt, named Message, and above the box at the bottom it stands centered " \
          "with its name box above it and the choice list above its right end [registered, message x, y, name y, list x, y]",
          [$registered.any? { |request| request[0, 2] == ["game_Window_Message", "Message"] }, message.x, message.y, message.name_window.y, choices.x, choices.y],
          [true, 80, 328, 280, 440, 232])

    drag = lambda do |rect, event|
      tree.rects[rule.node] = rect
      fake.post("ui.layout", event)
      frame
      frame
    end
    drag.call([20, 10, 480, 120], "dragging" => true)
    check("dragged to the top left, the message follows; the name box, with no room above it, and the choice list stand under it " \
          "[message x, y, name x, y, list x, y]",
          [message.x, message.y, message.name_window.x, message.name_window.y, choices.x, choices.y], [20, 10, 20, 130, 380, 130])
    drag.call([20, 400, 480, 120], "dragging" => true)
    check("dragged onto the box at the bottom, the message stays above it [message y]", message.y, 328)
    drag.call([20, 10, 480, 120], "dragging" => false, "store" => { "game_Window_Message" => "top_left,20,10,480,120" })

    choices.active = false
    message.adjust_message_window_size
    check("left there, the next page stands there with its name box under it [message x, y, name x, y]",
          [message.x, message.y, message.name_window.x, message.name_window.y], [20, 10, 20, 130])
    $game_message.position = 0
    tree.post("free", [0, 32, 640, 448])
    frame
    message.adjust_message_window_size
    check("a message at the top stands there too, kept below a box docked at the top [message x, y, name y]",
          [message.x, message.y, message.name_window.y], [20, 32, 152])

    tree.post("free", [0, 32, 400, 448])
    frame
    message.adjust_message_window_size
    layout.reset_all("picked Default in Options > Mods")
    frame
    frame
    check("Interface Positions puts it back where the room places a top message, as narrow as the room beside a box docked at the " \
          "right, its name box under it [message x, y, width, name y]",
          [message.x, message.y, message.width, message.name_window.y], [0, 32, 400, 152])
  end
end

# The game's map with the choice list, the number input and the gift list a message keeps, each sized
# as the game sizes it only once it is placed, the number made without a height; the gift list of four
# rows in two columns as wide as the game's screen.
QUESTION_GAME = lambda do
  SPEECH_MAP.call
  [:Window_NumberInput, :Window_KeyItem].each { |name| Object.send(:remove_const, name) if Object.const_defined?(name) }
  Object.class_eval <<-RUBY
    class Window_ChoiceList
      attr_accessor :viewport, :active, :pause, :arrows_visible, :ox, :oy
      def initialize(message)
        super(0, 0, 120, 48)
        @message_window, @openness, @ox, @oy, @contents_opacity, @opacity = message, 0, 0, 0, 255, 255
      end
      def refresh; end
      def item_max; $game_message.choices.size; end
      def update_placement; self.height = item_max * line_height + 24; end
    end
    class Window_NumberInput < Window_Base
      attr_accessor :viewport, :active, :pause, :arrows_visible, :ox, :oy
      def initialize(message)
        super(0, 0, 0, 0)
        @message_window, @openness, @ox, @oy, @contents_opacity, @opacity = message, 0, 0, 0, 255, 255
      end
      def item_max; 4; end
      def col_max; 4; end
      def update_placement; self.width, self.height = 104, 48; end
    end
    class Window_KeyItem < Window_Base
      attr_accessor :viewport, :active, :pause, :arrows_visible, :ox, :oy
      def initialize(message)
        super(0, 0, 640, 120)
        @message_window, @openness, @ox, @oy, @contents_opacity, @opacity = message, 0, 0, 0, 255, 255
        create_contents
      end
      def standard_padding; 12; end
      def spacing; 32; end
      def col_max; 2; end
      def item_max; 6; end
      def item_width; (width - 2 * standard_padding + spacing) / col_max - spacing; end
      def create_contents; self.contents = Bitmap.new(width - 24, height - 24); end
      def update_placement; self.y = 0; end
    end
    class Window_PresentItem < Window_KeyItem; end
    class Game_Message
      attr_accessor :digits, :present_actor_id
      def num_input?; !digits.nil?; end
      def present_choice?; present_actor_id.to_i > 0; end
    end
  RUBY
end

# With Speech Bubbles on, a question of one row over a Bar at the bottom: the box the framework
# draws, its text and the two choices, the number or the gifts under it, ends on the Bar's top, and so
# does a line that asks nothing; the text pages by its own rows, whatever the box holds, and the gifts
# keep a row's width in one column of the box.
in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  boot_tree(fake, :game => QUESTION_GAME) do
    ui = Mod_Framework::UI
    engine = ui::Engine
    speech = Mod_Framework::Speech
    fake.answer(speech::SPEAKER_TOPIC) { |_request| { "name" => "", "member" => -1, "event" => -1, "by" => "" } }
    speech.instance_variable_set(:@on, true)
    leader = Member.new("Luka")
    $game_player = Game_Player.new(100, 400)
    $game_party = Struct.new(:members, :all_members, :leader, :in_battle).new([leader], [leader], leader, false)
    $game_map = Struct.new(:map_id, :events, :interpreter, :screen).new(1, {}, Game_Interpreter.new, Struct.new(:pictures).new([]))
    $game_message = Game_Message.new
    $game_message.background = 0
    $game_message.position = 2
    $game_message.face_name = ""
    $scene_now = Scene_Map.new([$game_player])
    tree.post("free", [0, 0, 640, 448])
    frame
    message = Window_Message.new
    choices = Window_ChoiceList.new(message)
    message.instance_variable_set(:@choice_window, choices)
    number = Window_NumberInput.new(message)
    message.instance_variable_set(:@number_window, number)
    gifts = Window_PresentItem.new(message)
    message.instance_variable_set(:@present_window, gifts)
    # The height of what the box draws: its contents parts under one another and its paper's frame and room.
    drawn = lambda do
      parts = tree.nodes.values.select { |node| engine::Tree.component(tree.nodes.key(node)).is_a?(engine::GameContents) && node[:props]["visible"] != false }
      parts.map { |node| Array(node[:props]["size"])[1] || node[:props]["measured"][1] }.inject(0, :+) + 2 * (engine::Box::FRAME + engine::Builtins.spacing(speech::PADDING))
    end
    ends = lambda do |asked, digits, gifted = 0|
      $game_message.present_actor_id = gifted
      $game_message.choices = asked
      $game_message.digits = digits
      message.process_all_text
      message.new_page("Open it?", {})
      opened = gifted > 0 ? gifts : digits ? number : asked.empty? ? nil : choices
      [choices, number, gifts].each { |window| window.openness = window.equal?(opened) ? 255 : 0 }
      opened.update_placement if opened
      3.times { frame }
      [speech.page_of(message).kind, message.y + drawn.call, message.contents.height]
    end
    check("the box of a question with two choices, with a number or with gifts ends on the Bar's top, as that of a line alone, and its text pages by its " \
          "one row [kind, the box's bottom, the height of the text's contents; two choices, a number, gifts, alone]",
          [ends.call(%w[Yes No], nil), ends.call([], 4), ends.call([], nil, 1), ends.call([], nil)], [[:box, 448, speech::LINE]] * 4)

    ends.call([], nil, 1)
    gifts.create_contents
    narrow = [gifts.col_max, gifts.item_width, gifts.x == message.x, gifts.width == message.width, gifts.contents.font.size]
    speech.instance_variable_set(:@on, false)
    message.new_page("Open it?", {})
    gifts.width = 632
    check("the gifts show one column of whole rows inside the box, in its font, and the game's two in a list as wide as its screen beside a scrollbar " \
          "[columns, a row's width, at the box's left, as wide as it, the font; columns, a row's width]",
          [narrow, gifts.col_max, gifts.item_width], [[1, 280, true, true, speech::FONT], 2, 288])
  end
end
