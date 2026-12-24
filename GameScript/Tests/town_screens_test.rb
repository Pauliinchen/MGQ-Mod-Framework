#----------------------------------------------------------------
#  town_screens_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-02: Checked that Reinforcement keeps its catalysts beside its gear sized wider than the game's
#      Paulinchen  2026-11-20: Covered the Shop in the screen frame and dropped the room of Who will equip this?, which lies above the frame now
#      Paulinchen  2026-11-19: Checked the amount's cursor box and Who will equip this? kept inside the window
#                            - Created
#
#----------------------------------------------------------------

# Covers the Shop and Warp in the screen frame with the framework's rows (game_screens.rbx) and the
# amount of game_mouse.rbx in a booted game against FakeTree: the Shop opens as one window titled
# Shop with its commands and the gold alone, the game's empty frame under them drawing nothing; Buy
# shows the goods beside the status pane; the amount takes the goods' place with its cursor box, the
# wheel over it steps it, a click buys and a right click cancels; Reinforcement keeps its catalysts
# beside its gear, which it sizes wider than the game's; Warp opens over the map it keeps in its own
# viewport; and on the game's own Warp a click on a world while the places have the cursor
# shows that world's places, the cursor kept on its row.

require_relative "scene_views_support"

# The tick's bits of the right button held and gone down.
RIGHT_CLICK = 2 | 8

# Defines the game's Shop and Warp as far as the framework reaches into them: the Shop's help, gold,
# commands, empty frame, goods, amount and status pane, where Buy and a pick on the goods lead; and
# Warp's worlds over its places, which follow the world picked.
def define_town_scenes
  Object.class_eval <<-RUBY
    class Window_Base
      def show; self.visible = true; self; end
      def hide; self.visible = false; self; end
    end
    class Window_Gold < Window_Base
      def initialize; super(480, 72, 160, 48); create_contents; draw_text(0, 0, 136, 24, "6994933 G"); end
    end
    class Window_ShopCommand < Window_Command
      def initialize; super(0, 72); end
      def window_width; 480; end
      def window_height; 48; end
      def make_command_list; add_command("Buy", :buy); add_command("Sell", :sell); add_command("Leave", :cancel); end
    end
    class Window_ShopBuy < Window_Selectable
      def initialize; super(0, 120, 304, 360); @data = $bag; create_contents; refresh; end
      def item_max; @data.size; end
      def draw_item(index); rect = item_rect(index); draw_text(rect.x, rect.y, rect.width, rect.height, @data[index].name); end
    end
    class Window_ShopNumber < Window_Selectable
      attr_reader :number
      def initialize; super(0, 120, 304, 360); @number = 1; create_contents; end
      def start_number; @number = 1; cursor_rect.set(Rect.new(120, 0, 160, 24)); show.activate; end
      def update
        super
        return unless active
        @number += 1 if Input.repeat?(:RIGHT)
        @number -= 1 if Input.repeat?(:LEFT) && @number > 1
      end
    end
    class Window_ShopStatus < Window_Base
      def initialize; super(304, 120, 336, 360); create_contents; draw_text(4, 0, 300, 24, "Number Owned"); end
    end
    class Scene_Shop < Scene_MenuBase
      def start
        super
        @help_window = Window_Help.new
        @gold_window = Window_Gold.new
        @command_window = Window_ShopCommand.new
        @command_window.set_handler(:buy, lambda { @dummy_window.hide; @buy_window.show.activate; @status_window.show })
        @dummy_window = Window_Base.new(0, 120, 640, 360)
        @number_window = Window_ShopNumber.new
        @number_window.hide
        @number_window.set_handler(:ok, lambda { $bought << @number_window.number; buy_again })
        @number_window.set_handler(:cancel, lambda { $bought << :cancel; buy_again })
        @status_window = Window_ShopStatus.new
        @status_window.hide
        @buy_window = Window_ShopBuy.new
        @buy_window.hide
        @buy_window.set_handler(:ok, lambda { @buy_window.hide; @number_window.start_number })
      end
      def buy_again; @number_window.hide; @buy_window.show.activate; end
    end
    class Scene_Smith < Scene_MenuBase
      def start
        super
        @help_window = Window_Help.new
        @item_window = Window_ItemList.new(0, 168, 350, 264)
        @material_item_window = Window_ItemList.new(350, 168, 290, 264)
        @item_window.activate
        @item_window.select(0)
      end
    end
    module Foo; module Warp; end; end
    class Foo::Warp::Window_SelectArea < Window_Command
      attr_accessor :place_window
      def initialize; super(80, 24); end
      def window_width; 480; end
      def window_height; 48; end
      def col_max; 3; end
      def item_width; 152; end
      def make_command_list; ["Singularity World", "Angelic Dominion", "Monster Realm"].each { |name| add_command(name, :ok, true, name.to_sym) }; end
      def current_ext; current_data[:ext]; end
      def update_help; @place_window.category = current_ext; end
    end
    class Foo::Warp::Window_SelectPlace < Window_Command
      attr_reader :category
      def initialize; super(80, 72); end
      def window_width; 480; end
      def window_height; 384; end
      def col_max; 2; end
      def item_width; 224; end
      def category=(category); @category = category; refresh; end
      def make_command_list
        names = @category == :"Monster Realm" ? ["Hellgondo", "Gold Port"] : ["Pocket Castle", "Ilias Temple", "Iliasville", "Iliasburg"]
        names.each { |name| add_command(name, :ok) }
      end
    end
    class Sprite; attr_writer :viewport; end
    class Scene_Warp < Scene_MenuBase
      def start
        super
        @background_sprite.viewport = Viewport.new
        @select_place_window = Foo::Warp::Window_SelectPlace.new
        @select_area_window = Foo::Warp::Window_SelectArea.new
        @select_area_window.place_window = @select_place_window
        @select_area_window.update_help
        @select_area_window.deactivate
        @select_place_window.activate
        @select_place_window.select(3)
      end
    end
  RUBY
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => lambda { define_game_lists }, :plugins => lambda { define_item_scene; define_town_scenes }) do
    ui = Mod_Framework::UI
    # The game defines its scenes before the framework loads; here the stand-ins come after it.
    Mod_Framework::GameScreens.install
    scale_layer_runs
    $bag = (1..20).map { |number| FakeItem.new("Herb #{number}", :icon => 10) }
    $bought = []
    frame

    # The Shop opens on its commands: a small window of the commands and the gold.
    SceneManager.snapshot_for_background
    scene = start_scene(Scene_Shop)
    3.times { frame }
    view = ui::Engine::Layer.tops.last
    window = view.root.engine
    parts = [:mf_window_shop_command, :mf_window_gold, :mf_window_shop_buy, :mf_window_shop_status, :mf_window_shop_number]
    dummy = scene.instance_variable_get(:@dummy_window)
    check("the Shop opens as one window titled Shop with its commands and the gold alone, the game's empty frame under them drawing nothing",
          [view.id, window.title, parts.map { |id| window.find(id).visible? }, window.find(:mf_window_base).visible?, ui::Engine::GameWindows::Hidden.hidden?(dummy)],
          ["mf_shop_screen", "Shop", [true, true, false, false, false], false, true])

    # Buy: the goods beside the status pane.
    commands = scene.instance_variable_get(:@command_window)
    frame([:C])
    commands.update
    3.times { frame }
    check("Buy shows the goods beside the status pane", parts.map { |id| window.find(id).visible? }, [true, true, true, true, false])

    # A pick on the goods: the amount in their place, which the wheel steps and a click buys.
    goods = scene.instance_variable_get(:@buy_window)
    goods.select(0)
    frame([:C])
    goods.update
    3.times { frame }
    number = scene.instance_variable_get(:@number_window)
    amount = window.find(:mf_window_shop_number)
    tree.rects[amount.node] = [12, 100, 280, 336]
    tree.post("over", window.node)
    frame
    check("the amount shows its cursor box where the game sets it around the number, without a row picked [index, boxes]",
          [number.index, amount.send(:cursor_boxes, number).map { |box| box.to_a }], [-1, [[120, 0, 160, 24]]])
    shown = [window.find(:mf_window_shop_buy).visible?, amount.visible?]
    $wheel = 1
    mouse_frame(number, [100, 200])
    $wheel = 1
    mouse_frame(number, [100, 200])
    $wheel = -1
    mouse_frame(number, [100, 200])
    $wheel = 1
    mouse_frame(number, [400, 200])
    stepped = number.number
    mouse_frame(number, [100, 200], LEFT_CLICK)
    check("the amount takes the goods' place; each notch of the wheel over it steps it once, away from the player up, toward down, none beside it; " \
          "a click buys that many, logged once [goods, amount shown; the amount; bought]",
          [shown, stepped, $bought, $logged.grep(/works a Window_ShopNumber as an amount/).size], [[false, true], 2, [2], 1])
    frame([:C])
    goods.update
    3.times { frame }
    mouse_frame(number, [100, 200], RIGHT_CLICK)
    check("a right click on the amount cancels it, the goods back", [$bought, goods.active], [[2, :cancel], true])

    tree.post("over", nil)
    scene.terminate
    3.times { frame }

    # Reinforcement widens its gear past the game's width; the catalysts stay beside it.
    $counts = Hash.new(1)
    smith = start_scene(Scene_Smith)
    3.times { frame }
    gear = smith.instance_variable_get(:@item_window)
    panes = ui::Engine::ScreenFrame.panes(smith, Mod_Framework::GameScreens::SCREENS["Scene_Smith"])
    catalysts = panes.find { |pane| pane.name == :material_item_window }
    check("Reinforcement's gear, sized wider than the game's for its part, keeps the catalysts beside it, not over it " \
          "[the gear wider than the game's, the catalysts over, their place]",
          [gear.width > 350, catalysts.over, catalysts.place], [true, false, [350, 168, 290, 264]])
    smith.terminate
    3.times { frame }

    # Warp puts the map behind it in its own viewport, which lies over the window: the map lies on
    # the screen under the window.
    SceneManager.snapshot_for_background
    warp = start_scene(Scene_Warp)
    3.times { frame }
    view = ui::Engine::Layer.tops.last
    check("Warp opens as one window titled Warp, the map behind it on the screen under the window, not in the scene's viewport over it",
          [view.id, view.root.engine.title, warp.instance_variable_get(:@background_sprite).viewport], ["mf_warp_screen", "Warp", nil])
    warp.terminate
    3.times { frame }

    # The game's own Warp: a click on another world while the places have the cursor.
    ui::Engine::SceneViews.send(:pick, false)
    warp = start_scene(Scene_Warp)
    worlds = warp.instance_variable_get(:@select_area_window)
    places = warp.instance_variable_get(:@select_place_window)
    $sounds = []
    mouse_frame(worlds, [80 + 12 + 2 * 152 + 40, 24 + 12 + 10], LEFT_CLICK)
    frame
    check("on Warp a click on a world while the places have the cursor shows that world's places, the cursor on its row's left column, the places keeping the keys, logged " \
          "[world, places, cursor, places active, worlds active, sounds]",
          [worlds.current_ext, places.category, places.index, places.active, worlds.active, $sounds, $logged.grep(/Warp: a click on Monster Realm/).size],
          [:"Monster Realm", :"Monster Realm", 1, true, false, [:cursor], 1])
    warp.terminate
  end
end
