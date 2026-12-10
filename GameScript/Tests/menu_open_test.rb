#----------------------------------------------------------------
#  menu_open_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-02: Created
#
#----------------------------------------------------------------

# Covers the making of a redrawn screen's windows in game_drawing.rbx in a booted game against
# FakeTree: the menu's Item opened again draws its item list once, at the size its part gave it the
# first time, while the scene still sees the size the game gave it until the screen frame sizes it;
# the list shows the same rows each time; and a list whose part asks another size than before is
# drawn anew at that size.

require_relative "scene_views_support"

# Opens Item, counting the rows its item list draws, and closes it again.
#
# @return [Array] The rows drawn, the list's width as the scene's start ended and once it shows,
#   the texts its pane shows and the size of its contents.
def open_item
  drawn = $drawn
  scene = Scene_Item.new
  $scene_now = scene
  SceneManager.snapshot_for_background
  scene.start
  made = scene.instance_variable_get(:@item_window).width
  scene.post_start
  2.times { frame }
  items = scene.instance_variable_get(:@item_window)
  texts = window_texts(Mod_Framework::UI::Engine::Layer.tops.last.root.engine)
  result = [$drawn - drawn, made, items.width, texts, [items.contents.width, items.contents.height]]
  scene.terminate
  frame
  result
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => lambda { define_game_lists }, :plugins => lambda { define_item_scene }) do
    Mod_Framework::GameScreens.install
    scale_layer_runs
    equip_party
    $game_party = FakeMenuParty.new([FakeHero.new(1, "Luka", [nil, nil, nil])])
    $bag = (1..30).map { |number| FakeItem.new("Herb #{number}", :icon => 10) }
    $counts = Hash.new(99)
    $used = []
    $drawn = 0
    Window_ItemList.class_eval do
      alias_method :menu_open_test_draw_item, :draw_item
      def draw_item(index)
        $drawn += 1
        menu_open_test_draw_item(index)
      end
    end
    frame

    first = open_item
    again = open_item
    check("Item opened again draws its list once, at the width of its part, the scene seeing the game's width until the " \
          "screen frame sizes it [drawn more the first time, rows drawn again, the width as made and once shown]",
          [first[0] > again[0], again[0], first[1, 2], again[1, 2]], [true, $bag.size, [640, 632], [640, 632]])
    check("the list shows the same rows each time", again[3], first[3])

    # The decided rows of Item change to five, so its list's part asks another height than before.
    Mod_Framework::UI.redraw_scene(Scene_Item, :rows => { :item_window => 5 })
    other = open_item
    check("a list whose part asks another size than the first time draws anew at that size, its contents as large as its inside [rows drawn, width, contents]",
          [other[0] >= $bag.size, other[2], other[4]], [true, 632, [632 - 24, 5 * 24]])
  end
end
