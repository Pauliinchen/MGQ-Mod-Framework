#----------------------------------------------------------------
#  title_screen_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Expected a click on the commands' part to hand the keys back and pick the command
#      Paulinchen  2026-12-03: Turned the game's windows to their own skin by Game Screens Old Look
#      Paulinchen  2026-11-20: Found the title's commands by the id the screen frame gives their part
#      Paulinchen  2026-11-18: Created
#
#----------------------------------------------------------------

# Covers the title's commands the framework draws under New Look (game_screens.rbx) with a mod's
# box joined to them in a booted game against FakeTree: the commands draw as one window centered
# on the game's own, which draws nothing, and a window on layer: :over stays, since the title shows no
# map behind it; a box with join: beside "#mf_title_screen" sits beside that window, casts its
# shadow while the game's windows wear the look, and shares one cursor with the game's commands: Left hands it the keys and the commands' part shows no cursor,
# a click on that part hands the keys back and picks the command under it, and a screen the box opens hides both
# until it closes.

require_relative "scene_views_support"

# A mod with a clock over the game's windows at the title and a box joined to the title's commands the framework draws.
TITLE_MOD = <<-RUBY
  module Title_Box
    UI = Mod_Framework::UI

    class Clock < UI::Component
      def render
        window nil, layer: :over, anchor: :top_right, closable: false do
          text "12:00"
        end
      end
    end

    class Box < UI::Component
      def render
        window "Extras", beside: "#mf_title_screen", side: :left, join: true do
          list ["Credits", "Gallery"], on_submit: ->(_page) { $screen = UI.open(Page) }
        end
      end
    end

    class Page < UI::Component
      def render
        window "Credits" do
          text "Thanks"
        end
      end
    end
  end
RUBY

# Defines the game's title as far as the framework reaches into it: the scene with its commands,
# open, the cursor on Continue.
def define_title_scene
  Object.class_eval <<-RUBY
    class Scene_Title < Scene_Base
      def start
        @command_window = Window_TitleCommand.new
        @command_window.openness = 255
        @command_window.select(1)
      end
      def update; @command_window.update; end
    end
  RUBY
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => lambda { define_game_lists }, :plugins => lambda { define_item_scene; define_title_scene }) do
    ui = Mod_Framework::UI
    # The game defines its scenes before the framework loads; here the stand-ins come after it.
    Mod_Framework::GameScreens.install
    load_mod("Patch/Title_Box.rb", TITLE_MOD)
    ui.open(Title_Box::Clock)
    frame
    clock = ui::Engine::Layer.tops.last.root.engine

    # The title: its commands as one window without a title over the game's, which draws nothing.
    scene = start_scene(Scene_Title)
    commands = scene.instance_variable_get(:@command_window)
    3.times { frame }
    view = ui::Engine::Layer.tops.find { |top| top.id.to_s == "mf_title_screen" }
    window = view.root.engine
    list = window.find(:mf_window_title_command)
    check("the title's commands open as one window without a title centered on the game's commands, which draw nothing, its rows the game's, " \
          "the cursor on Continue, and the clock over the game's windows stays",
          [window.title, tree.nodes[window.node][:props]["side"], list.rows.map { |row| row[:text] }, list.index,
           ui::Engine::GameWindows::Hidden.hidden?(commands), clock.visible?],
          [nil, "over", ["New Game", "Continue", "Auto Continue", "Library", "Shutdown"], 1, true, true])

    # The box sits beside that window and waits; Left hands it the keys, the commands' part shows no cursor.
    ui.open(Title_Box::Box)
    frame
    box = ui::Engine::Tree.roots.last
    rows = box.children.first
    step = lambda do |pressed, states = nil, events = nil|
      tree.post("states", states) if states
      tree.post("events", events) if events
      frame(pressed)
      scene.update
    end
    step.call([])
    check("the box sits beside the window of the title's commands and waits", [tree.nodes[box.node][:props]["beside"], box.captures], [window.node, false])
    depths = lambda { [window, box].map { |root| root.send(:shadow_depth) } }
    worn = depths.call
    ui::Engine::SceneViews.send(:pick, false)
    check("the box casts the look's shadow as the window of the title's commands does under Game Screens New Look, neither under Old Look, " \
          "the game's own skin",
          [worn.uniq.size, worn.first > 0, depths.call], [1, true, [0, 0]])
    ui::Engine::SceneViews.send(:pick, true)
    step.call([:LEFT])
    step.call([], rows.node => ui::Engine::Tree::FOCUSED)
    step.call([])
    check("Left hands the box the keys: the game's commands wait, their part shows no cursor and keeps its place",
          [box.captures, commands.active, list.index, commands.index], [true, false, -1, 1])

    # The pointer on the commands' part leaves the keys where they are; one click on it hands them
    # back and picks the command under it.
    # The part lies away from where the game keeps its window, as once the player moved it with Alt.
    tree.rects[list.node] = [40, 40, 190, 120]
    continued = []
    commands.set_handler(:continue, lambda { continued << commands.index; commands.activate })
    $mouse_at = [60, 50]
    step.call([])
    $mouse_at = [60, 76]
    step.call([])
    pointed = [box.captures, commands.active]
    $mouse_buttons = 1 | 4
    step.call([])
    $mouse_buttons = 0
    step.call([])
    step.call([])
    check("the pointer on the commands' part leaves the box the keys; a click there hands them back and picks the command under it",
          [pointed, box.captures, commands.active, list.index, continued], [[true, false], false, true, 1, [1]])

    # A screen the box opens hides the box and the title's commands until it closes.
    step.call([:LEFT])
    step.call([], rows.node => ui::Engine::Tree::FOCUSED)
    step.call([], nil, [[rows.node, "submit", 0]])
    step.call([])
    hidden = [commands.visible, window.visible?, tree.nodes[box.node][:props]["visible"]]
    $screen.close
    step.call([])
    step.call([])
    check("a screen the box opens hides the box and the commands until it closes [while open, after]",
          [hidden, [commands.visible, window.visible?, tree.nodes[box.node][:props]["visible"]]], [[false, false, false], [true, true, true]])
    scene.terminate
  end
end
