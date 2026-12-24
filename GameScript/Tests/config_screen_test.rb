#----------------------------------------------------------------
#  config_screen_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-02: Checked that Config is titled Settings
#                            - Checked that Config opened without the menu shows the game's word for it as its title
#                            - Created
#
#----------------------------------------------------------------

# Covers how the screen frame sizes Config (layer_scene_views.rbx with the framework's Config row of
# game_screens.rbx) in a booted game against FakeTree: opened without the menu, as from the title,
# it is titled Settings; the game's four-line help shows in a pane of
# two lines that takes every line a longer text wraps into and keeps its tallest height; the options
# show twelve rows, the game's list sized to them and scrolled with its cursor; and Options > Mods
# lies exactly over those rows.

require_relative "scene_views_support"

# The game's options screen: its four-line help over its list of 16 options, 14 rows high.
CONFIG_SCENE = <<-'RUBY'
  class Window_Config < Window_Selectable
    def initialize; super(0, 120, 640, 360); create_contents; refresh; end
    def item_max; 16; end
    def draw_item(index); rect = item_rect(index); draw_text(rect.x, rect.y, 240, rect.height, "Option #{index + 1}"); end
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
    check("Config's four-line help shows in a pane of two lines that keeps every line a longer text wraps into and its tallest height " \
          "[fixed size, least size, lines kept (0 for every one), steady]",
          props.values_at("size", "min", "most_lines", "steady"), [[616, nil], [0, 48], 0, true])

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
    scene.terminate
    frame
  end
end
