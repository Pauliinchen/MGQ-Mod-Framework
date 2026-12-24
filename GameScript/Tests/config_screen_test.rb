#----------------------------------------------------------------
#  config_screen_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Checked that the game's list draws on its own contents only once the game gets it back
#      Paulinchen  2026-12-11: Checked that the rows of values show the value arrows, which a click steps, and that their help
#                              leaves its line of Left and Right while the rows have the cursor
#                            - Checked that the value arrows draw in the theme's primary color
#                            - Checked that a help of one line sits on the top line of its room
#                            - Checked that a help of one line sits on the last of the four lines
#                            - Checked that Config's help keeps two lines right on the tabs, a longer one scrolling by itself from its top beside a scrollbar
#      Paulinchen  2026-12-10: Checked that Config's help keeps the room of the game's four lines from the start
#      Paulinchen  2026-12-02: Checked that the rows of Config's one list are as wide as its help
#                            - Checked that Config's help runs on over the game's line breaks inside a sentence
#                            - Checked that the frame draws the translation's tab row as the framework's tabs
#                            - Checked that Options > Mods lies over the translation's rows also while they show none
#                            - Checked that the translation's tabbed Config keeps its tabs one row over its twelve rows
#                            - Checked that Config is titled Settings
#                            - Checked that Config opened without the menu shows the game's word for it as its title
#                            - Created
#
#----------------------------------------------------------------

# Covers how the screen frame sizes Config (layer_scene_views.rbx with the framework's Config row of
# game_screens.rbx) in a booted game against FakeTree: opened without the menu, as from the title,
# it is titled Settings; the game's four-line help shows in a pane of
# two lines that takes every line a longer text wraps into and keeps its tallest height, the
# game's line breaks inside a sentence run on, its line of Left and Right left out while the rows of
# values have the cursor, whose values show the value arrows in the theme's primary color, which a click steps; the options, which the game draws at a fixed place
# narrower than its help, show as wide as the help, twelve rows, the game's list sized to them and scrolled with its cursor; and Options > Mods
# lies exactly over those rows. The newest translation's tabbed Config shows its tab row as the
# framework's tabs, one row high over twelve of its rows, which keep their room while they show none, so Options > Mods lies over
# them.

require_relative "scene_views_support"

$text_colors = {}

# Has a picture also note the color each text was last drawn in.
module TextColors
  # Notes the text's color by the text in $text_colors and draws it as the plain picture does.
  def draw_text(x, y, width, height, text, align = 0)
    $text_colors[text.to_s.strip] = @font.color.to_a.map { |value| value.to_i }
    super
  end
end
Bitmap.send(:prepend, TextColors)

# The game's options screen: its four-line help over its list of 16 options, 14 rows high, each
# row at the game's fixed place 320 pixels wide; every second row a row of values, its value at
# 380 and its help ending in the game's line of Left and Right, which steps it as the game does.
CONFIG_SCENE = <<-'RUBY'
  class Window_Config < Window_Selectable
    attr_reader :values
    def initialize; @values = Hash.new("Off"); super(0, 120, 640, 360); create_contents; refresh; end
    def item_max; 16; end
    def item_rect(index); Rect.new(40, index * item_height, 320, item_height); end
    def sub?(index); index.odd?; end
    def draw_item(index)
      rect = item_rect(index)
      draw_text(rect.x + 20, rect.y, 240, rect.height, "Option #{index + 1}")
      draw_text(380, rect.y, 160, rect.height, @values[index]) if sub?(index)
    end
    def update_help; @help_window.set_text(sub?(index) ? "Change option #{index + 1}.\r\n←/→ Select\r\n#{@values[index]}" : "Open option #{index + 1}."); end
    def cursor_right(wrap = false); step; end
    def cursor_left(wrap = false); step; end
    def step; return unless sub?(index); @values[index] = @values[index] == "Off" ? "On" : "Off"; refresh; end
  end
  class Scene_Config < Scene_MenuBase
    def start
      super
      @help_window = Window_Help.new
      @help_window.height = 120
      @config_window = Window_Config.new
    end
  end
RUBY

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => lambda { define_game_lists }, :plugins => lambda { define_item_scene; Object.class_eval(CONFIG_SCENE) }) do
    ui = Mod_Framework::UI
    Mod_Framework::GameScreens.install
    scale_layer_runs
    frame

    # The menu's Config: the cursor on the first option, whose help the game sets.
    scene = start_scene(Scene_Config)
    help = scene.instance_variable_get(:@help_window)
    rows = scene.instance_variable_get(:@config_window)
    rows.activate
    rows.select(0)
    help.set_text("The size of the game's window.")
    4.times { frame }
    window = ui::Engine::Layer.tops.last.root.engine
    props = tree.nodes[window.find(:mf_window_help).node][:props]
    check("Config opened without the menu is titled Settings", window.title, "Settings")
    label = window.find(:mf_window_help)
    check("Config's four-line help shows in a pane of two lines from the start, joined to the part under it, a longer text scrolling by itself " \
          "inside them, so Settings keeps its size [fixed size, least size, lines kept, steady, scrolls by itself, its place's mark]",
          props.values_at("size", "min", "most_lines", "steady", "auto_scroll") + [tree.nodes[label.parent.node][:props]["game_places"].first.last],
          [[616, nil], [0, 48], 2, true, true, "joined"])

    # A help of one line sits on the top line of the two lines C# gives its room, the empty line
    # under it.
    tree.rects[label.node] = [label.rect.x, label.rect.y, 616, 48]
    help.set_text("Help.")
    4.times { frame }
    Graphics.update
    check("a help of one line on the top line of its two lines [pixels below the room's top]",
          label.surface.bitmap.texts.reverse.find { |_x, _y, shown| shown == "Help." }[1], 0)
    check("a new help starts at the top of its room", tree.nodes[label.node][:props]["scroll_top"], 0)

    # A help of four lines C# scrolled a line up draws a line higher on its own picture, which cuts
    # it to its room, beside the scrollbar at its right.
    help.set_text("One.\nTwo.\nThree.\nFour.")
    4.times { frame }
    line = label.send(:line_height)
    label.scrolled([line, 2 * line, 4 * line])
    Graphics.update
    picture = label.surface.bitmap
    check("a help C# scrolled a line up draws a line higher on a picture of its room, beside the scrollbar [its text's top, the picture's size, the bar's left]",
          [picture.texts.last[1], [picture.width, picture.height], picture.fills.map { |fill| fill[0] }.max], [-line, [616, 2 * line], 616 - ui::Engine::Style::SCROLLBAR_WIDTH])

    # The player steps through four rows whose game help the game broke inside a sentence, a value's
    # help under its line of keys.
    helps = ["【Battle】Change whether to automatically skip regeneration\r\nmessages each turn.\r\n←/→ Select\r\nOn",
             "【Battle】Change whether to display simple status windows\r\nduring turns.\r\n←/→Select.",
             "Change whether how multi-hit skills is condensed\r\ninto a single total or displayed per hit.\r\n←/→Select",
             "Change settings for loss events\r\n←/→ Select\r\nAlways show loss scenes"]
    shown = helps.map do |each|
      help.set_text(each)
      2.times { frame }
      Mod_Framework::UI::Engine::Layer.tops.last.root.engine.find(:mf_window_help).text
    end
    rows.deactivate
    help.set_text(helps[0])
    2.times { frame }
    waiting = window.find(:mf_window_help).text
    rows.activate
    check("Config's help runs on over the game's line breaks inside a sentence, the value's help on a line of its own also after a line without a period, " \
          "and its line of Left and Right leaves while the rows have the cursor, whose values show the arrows, but stays while another window has it, such as the Volume box",
          shown + [waiting], ["【Battle】Change whether to automatically skip regeneration messages each turn.\nOn",
                              "【Battle】Change whether to display simple status windows during turns.",
                              "Change whether how multi-hit skills is condensed into a single total or displayed per hit.",
                              "Change settings for loss events\nAlways show loss scenes",
                              "【Battle】Change whether to automatically skip regeneration messages each turn.\n←/→ Select\nOn"])

    # The rows of values show the arrows a list draws around their values, from the line of Left and
    # Right in their help; a row whose help has no such line shows its name alone.
    part = window.find(:mf_config_rows)
    tree.rects[part.node] = [12, 80, 592, 288]
    4.times { frame }
    Graphics.update
    drawn = window.surface.bitmap.texts.map { |x, y, text| [x, y, text.strip] }
    line = lambda do |name|
      top = drawn.find { |_x, _y, text| text == name }[1]
      drawn.select { |_x, y, _text| y == top }.sort_by { |x, _y, _text| x }.map { |_x, _y, text| text }
    end
    check("a row of values shows its value between the list's arrows in the theme's primary color, not the game's label color, a row without the line " \
          "of Left and Right in its help its name alone [a row of values, a row without, the arrows' colors]",
          [line.call("Option 2"), line.call("Option 1"), $text_colors.values_at("<", ">")],
          [["Option 2", "<", "Off", ">"], ["Option 1"], [ui::Engine::Theme.live_role(:primary).to_a.map { |value| value.to_i }] * 2])

    # A click on the right half of a value's arrows steps it by the game's own step, as Right does.
    spot = part.instance_variable_get(:@step_spots)[1]
    inner = part.send(:content_rect)
    tree.post("over", window.node)
    frame
    mouse_frame(rows, [inner.x + spot[1] - 2, inner.y + 24 + 5], LEFT_CLICK)
    check("a click on the right arrow of a row of values steps its value by the game's own step and picks the row", [rows.values[1], rows.index], ["On", 1])

    check("Config's rows are as wide as its help, not at the game's fixed place [the first row's left, it spans the list's inside, " \
          "the list's width: the help's window less the room of its scrollbar]",
          [rows.item_rect(0).x, rows.item_rect(0).width == rows.contents_width, rows.width], [0, true, help.width - Mod_Framework::UI::Engine::GameDrawing::BAR_ROOM])

    # The cursor goes down to the last option.
    rows.select(15)
    4.times { frame }
    check("Config shows twelve of its options, the game's list sized to them and scrolled with its cursor to the last [rows, height, first row in sight]",
          [rows.page_row_max, rows.height, rows.top_row], [12, 12 * 24 + 24, 4])

    # The player opens Options > Mods from the options.
    part = window.find(:mf_config_rows)
    tree.rects[part.node] = [12, 80, 560, 288]
    frame
    Mod_Framework::ModConfig.open(scene, rows)
    2.times { frame }
    cover = ui::Engine::Layer.tops.last.root.engine
    check("Options > Mods lies exactly over Config's twelve rows", [cover.id, cover.at, cover.size], [Mod_Framework::ModConfig::ID, [12, 80], [560, 288]])
    drawn = rows.contents.texts.size
    drawing = ui::Engine::GameDrawing
    net = drawing.method(:paint_shown)
    drawing.define_singleton_method(:paint_shown) { nil }
    scene.terminate
    frame
    drawing.define_singleton_method(:paint_shown, net)
    check("Config's list, which the framework hooked before it hooked the game's base window, is drawn on its own contents once the game gets it back, " \
          "without the safety net [the texts behind the screen, none once given back]", [drawn, rows.contents.texts.empty?], [0, false])
  end
end

# The newest translation's tabbed options screen: a row of its five tabs over the window of the
# picked tab's rows, which shows no row until a tab is confirmed.
TABBED_CONFIG_SCENE = <<-'RUBY'
  class Window_BetterConfigTabs < Window_Selectable
    attr_reader :tabs
    def initialize
      @tabs = %w[General Extra Display Keybinds Mods].map { |name| { :name => name, :items => [] } }
      super(0, 120, 640, fitting_height(1)); create_contents; refresh; select(0); activate
    end
    def item_max; @tabs.size; end
    def col_max; item_max; end
    def item_width; (width - padding * 2) / col_max; end
    def draw_item(index); rect = item_rect(index); draw_text(rect.x, rect.y, rect.width, rect.height, @tabs[index][:name]); end
  end
  class Window_BetterConfigItems < Window_Selectable
    def initialize; @items = []; super(0, 120 + fitting_height(1), 640, 480 - 120 - fitting_height(1)); create_contents; refresh; end
    def set_items(items); @items = items; refresh; select(0); end
    def clear_items; @items = []; refresh; select(-1); end
    def item_max; @items.size; end
    def draw_item(index); rect = item_rect(index); draw_text(rect.x + 20, rect.y, 240, rect.height, @items[index]); end
  end
  class Scene_Config < Scene_MenuBase
    def start
      super
      @help_window = Window_Help.new
      @help_window.height = 120
      @config_window = Window_BetterConfigTabs.new
      @item_window = Window_BetterConfigItems.new
    end
  end
RUBY

in_game_folder do
  tree = FakeTree.new
  game = lambda do
    [:Window_Help, :Window_ItemCategory, :Window_ItemList, :Window_MenuActor, :Scene_Storehouse, :Scene_Item, :Scene_Config, :Scene_MenuBase,
     :Window_Config].each { |name| Object.send(:remove_const, name) if Object.const_defined?(name) }
    define_game_lists
  end
  boot_tree(tree_dll(tree), :game => game, :plugins => lambda { define_item_scene; Object.class_eval(TABBED_CONFIG_SCENE) }) do
    Mod_Framework::GameScreens.install
    scale_layer_runs
    frame

    # The player steps to Extra on the translation's tab row, which the frame draws as its own tabs.
    scene = start_scene(Scene_Config)
    tabs = scene.instance_variable_get(:@config_window)
    items = scene.instance_variable_get(:@item_window)
    tabs.select(1)
    4.times { frame }
    bar = Mod_Framework::UI::Engine::Layer.tops.last.root.engine.find(:mf_window_better_config_tabs)
    shown = bar.is_a?(Mod_Framework::UI::Engine::Tabs) ? [(0...bar.pages.size).map { |place| bar.tab(place).text }, bar.index] : bar.class
    check("the frame draws the translation's tab row as the framework's tabs, named as its groups, the tab picked under its cursor [names, picked]",
          shown, [%w[General Extra Display Keybinds Mods], 1])

    # The player confirms General: its 30 rows show under the tabs.
    tabs.select(0)
    tabs.deactivate
    items.set_items(Array.new(30) { |index| "Option #{index + 1}" })
    items.activate
    items.select(29)
    4.times { frame }
    check("the translation's tabs keep their one row, its rows show twelve under them, scrolled with the cursor to the last " \
          "[the tabs' height, the rows shown, the first row in sight]", [tabs.height, items.page_row_max, items.top_row], [48, 12, 18])

    # The player confirms Mods, a tab of the framework: the translation's rows clear, and Options >
    # Mods opens over their room.
    window = Mod_Framework::UI::Engine::Layer.tops.last.root.engine
    part = window.find(:mf_window_better_config_items)
    tree.rects[part.node] = [12, 104, 616, 312]
    items.deactivate
    items.clear_items
    4.times { frame }
    Mod_Framework::ModConfig.open(scene, items)
    2.times { frame }
    cover = Mod_Framework::UI::Engine::Layer.tops.last.root.engine
    check("the translation's rows keep their room while they show none, and Options > Mods lies exactly over it [the room shows, the page's place, its size]",
          [tree.nodes[part.node][:props]["visible"] != false, cover.at, cover.size], [true, [12, 104], [616, 312]])
    scene.terminate
    frame
  end
end
