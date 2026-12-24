#----------------------------------------------------------------
#  mods_title_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Covered how often the Mods box, the Mod List and the browser check the mods' files
#      Paulinchen  2026-12-02: Read Browser and Mods alone in the Mods box and the title command Settings opening Settings
#      Paulinchen  2026-11-15: Read Keybinds in the Mods box and opened the Keybinds window from it
#      Paulinchen  2026-11-07: Took a Title mod of no name as the example
#                            - Checked which menu List and Configuration open instead of a tab
#      Paulinchen  2026-11-06: Told the end of a fetch without the relay's list
#                            - Called the engine's classes by their names under UI::Engine
#                            - Opened the mod browser of the UI layer from Browser
#                            - Opened the Mods screen of the UI layer from List and Configuration
#                            - Covered the title's Mods box as a window of the UI layer joined to the title's commands
#      Paulinchen  2026-11-05: Covered the mods' commands put on the title's commands and into the box's list through UI.patch,
#                              and none without the DLL
#      Paulinchen  2026-11-04: Checked each outcome of the title's Mods box on its own
#                            - Rewrote the checks as flow tests of the title's Mods box
#      Paulinchen  2026-11-01: Covered the one cursor of the Mods box and the title commands, and cancel doing nothing in
#                              the box
#                            - Covered the Mods box beside the title commands instead of the box in the corner
#                            - Covered List opening with the focus put into the Mods page and the cursor on the first
#                              mod, which a confirm then turns off
#      Paulinchen  2026-10-30: Covered the updates named in the tooltip of Mod browser
#                            - Covered Mod browser opening the mod browser
#                            - Created
#
#----------------------------------------------------------------

# Covers mods_title.rbx in a booted game against FakeTree: the title's Mods box, a window of the UI
# layer joined to the title's commands, with Browser counting the updates once the fetch ended and
# Mods its dot once a mod has trouble; Mods and Browser each opening their screen, which hides the box and the commands until it closes and the box then takes the keys back; a
# mod's own row in the box's list, which another mod patches; a Title mod's command on the title's
# commands; the title command Settings before Shutdown opening Settings with the settings a new
# game starts with, the cursor back on it as the title returns; and neither box nor row without the
# DLL's list.

require_relative "mods_support"
require_relative "layer_support"

$sounds = []

# A Title mod that puts its command on the title, and one into the Mods box while $shop is true.
# The game's Config, its settings and the title's scene, as far as Settings at the title meets them.
CONFIG = <<-GAME
  module NWConst; module Config; CONTENTS = [{ :key => :return }]; DATA = {}; DATA_TEXT = {}; DEFAULT = { :volume_bgm => 70 }; end; end
  class Game_System
    attr_accessor :window_tone
    def initialize; init_config; @window_tone = Tone.new; end
    def init_config; @data_config = NWConst::Config::DEFAULT.dup; end
    def conf; @data_config; end
  end
  class Scene_Config < Scene_Base
    def start; create_config_window; end
    def create_config_window; end
  end
  class Scene_Title < Scene_Base
    attr_reader :command_window
    def create_command_window; @command_window = Window_TitleCommand.new; end
  end
  class Window_TitleCommand
    def select_symbol(symbol); select(symbols.index(symbol)); end
  end
  def SceneManager.call(scene_class); $called = scene_class; end
GAME

ARENA = "Mod_Framework::Mods.title_command(\"Arena\") { |window| window.activate }\n" \
              "Mod_Framework::Mods.title_command(\"Shop Editor\", :in => :mods, :if => lambda { $shop }) { |_window| $shop_picked = true }\n"

in_game_folder do
  tree = FakeTree.new
  $mods = fresh_mods
  $asked = 0
  $fetching = true
  $shop = false
  game = lambda do
    define_mods_game
    File.write("Patch/Online_Arena.rb", ARENA)
  end
  boot_tree(with_mods_topics(tree_dll(tree)), :game => game, :plugins => lambda { Object.class_eval(CONFIG) }) do
    mods = Mod_Framework::Mods
    ui = Mod_Framework::UI
    title = Window_TitleCommand.new
    title.openness = 255
    $scene_now = Object.new
    $scene_now.instance_variable_set(:@command_window, title)
    step = lambda do |events|
      tree.post("events", events) unless events.empty?
      frame
      Graphics.update
      title.update
    end
    open_screen = lambda { ui::Engine::Layer.tops.reverse.find { |top| !top.closed && !top.mount.component.is_a?(mods::TitleModsBox) } }
    focus_asked = lambda { (tree.changes.reverse.find { |change| change.key?("focus_in") } || {})["focus_in"] }

    # The box as the title shows it, before and after the fetch.
    handle = nil
    opened = checks_in do
      handle = mods::Title.open_box
      step.call([])
    end
    box = ui::Engine::Layer.tops.last.root.engine
    list = nodes_of(tree, "list").last
    rows = lambda { ui::Engine::Tree.component(list).rows }
    check("the box stands beside the title's commands, joined to them, with its heading over Browser and Mods",
          [handle.id, tree.nodes[box.node][:props]["captures"], box.children.first.children.first.text, rows.call.map { |row| row[:text] }],
          ["mf_title_mods", false, "Mods", ["Browser", "Mods"]])
    $fetching = false
    $dll.post("mods.fetched", "site" => true)
    step.call([])
    check("once the fetch ended Browser counts the updates, and Mods shows no dot while no mod has trouble",
          [rows.call[0][:badge], rows.call[1][:badge]], [1, false])

    # Mods opens the Mod List, which hides the box and the commands; closing it gives the
    # box the keys back and shows the dot of a mod that now misses a requirement.
    tree.post("states", list => ui::Engine::Tree::FOCUSED)
    opened += checks_in { step.call([[list, "change", 1], [list, "submit", 1]]) }
    screen = open_screen.call
    check("Mods opens the Mod List over the hidden box and commands",
          [screen.id, title.visible, tree.nodes[box.node][:props]["visible"]], ["mf_mods", false, false])
    $mods.find { |mod| mod["name"] == "Map_Display" }["needs"] = [["Level Cap", "2.0", "missing", "", ""]]
    closed = checks_in do
      screen.root.engine.close(:script)
      2.times { step.call([]) }
    end
    check("closing it shows both again, asks the box to take the keys and puts the dot on Mods",
          [title.visible, tree.nodes[box.node][:props]["visible"], focus_asked.call, rows.call[1][:badge]], [true, true, box.node, true])

    # Browser opens the mod browser.
    opened += checks_in { step.call([[list, "change", 0], [list, "submit", 0]]) }
    browser = mods::Browser.current
    check("Browser opens the mod browser on the UI layer, which hides the commands", [browser.is_a?(mods::ModBrowser), title.visible], [true, false])
    closed += checks_in do
      browser.close
      2.times { step.call([]) }
    end
    check("the box, the Mod List and the browser each check the mods' files once as they open and once as they close",
          [opened, closed], [%w[mods.state mods.state mods.browse], %w[mods.state mods.state]])

    # A mod's own row in the box, renamed by another mod's patch, runs its block; it leaves once its
    # :if is false.
    $shop = true
    load_mod("Patch/Shop_Names.rb", "Mod_Framework::UI.patch(\"#mf_title_mods_list\") { |t| t.rows { |rows| rows.map { |row| row[:id] == :mods_online_arena_shop_editor ? row.merge(:text => \"Shop\") : row } } }")
    mods::Title.show_badges
    step.call([])
    check("the box's list takes the mod's row at its end, renamed by another mod", rows.call.map { |row| row[:text] }, ["Browser", "Mods", "Shop"])
    step.call([[list, "change", 2], [list, "submit", 2]])
    check("its row runs the mod's block", $shop_picked, true)
    $shop = false
    mods::Title.show_badges
    step.call([])
    check("it leaves once its :if is false", rows.call.size, 2)

    # A mod's command on the title's commands comes through a patch, before Shutdown, once its mod
    # is on.
    mods::Loader.follow_changes(mods.state, [])
    title.refresh
    arena = title.symbols.index(:mods_online_arena_arena)
    check("a Title mod's command stands on the title's commands before Shutdown once its mod is on", arena && title.symbols[arena + 1], :mf_settings)

    # Settings stands before Shutdown; it opens the game's Config with the settings a new game starts
    # with in place of those of a game played before, and the title comes back with its cursor on it.
    $game_system = Game_System.new
    $game_system.conf[:volume_bgm] = 30
    settings = title.symbols.index(:mf_settings)
    Mod_Framework::SettingsScreen.open_from_title
    back = Scene_Title.new
    back.create_command_window
    check("Settings stands before Shutdown and opens the game's Config with a new game's settings, the cursor back on it as the title returns",
          [title.symbols[settings + 1], $called, $game_system.conf[:volume_bgm], back.command_window.current_symbol], [:shutdown, Scene_Config, 70, :mf_settings])
    handle.close
  end
end

# Without the DLL's list of mods there is no box, and a mod's command with :in => :mods shows
# nowhere.
in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => lambda { define_game_lists }) do
    title = Window_TitleCommand.new
    title.openness = 255
    Mod_Framework::Mods.title_command("Shop Editor", :in => :mods) { |window| window.activate }
    frame
    title.update
    check("without the DLL's list a mod's command with :in => :mods shows neither a box nor a command",
          [Mod_Framework::Mods::Title.open_box, Mod_Framework::UI::Engine::Layer.tops.size, title.symbols.include?(:mods_shop_editor)], [nil, 0, false])
  end
end
