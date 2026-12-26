#----------------------------------------------------------------
#  menu_open_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-26: Checked that a scene gone back to from one without a component draws its list once
#                            - Checked that the rows of a list are measured without painting them
#      Paulinchen  2026-12-24: Checked that the texts of a redrawn list are recorded at the engine's widths without measuring each text
#      Paulinchen  2026-12-02: Created
#
#----------------------------------------------------------------

# Covers the making of a redrawn screen's windows in game_drawing.rbx in a booted game against
# FakeTree: the menu's Item opened again draws its item list once, at the size its part gave it the
# first time, while the scene still sees the size the game gave it until the screen frame sizes it;
# the list shows the same rows each time; and a list whose part asks another size than before is
# drawn anew at that size. A list drawn in several fonts records its texts at the widths the engine
# tells, which measures only a text that is not built from its characters.

require_relative "scene_views_support"

# Opens Item, counting the rows its item list draws, and closes it again.
#
# @param scene [Scene_Item] The scene.
# @return [Array] The rows drawn, the list's width as the scene's start ended and once it shows,
#   the texts its pane shows and the size of its contents.
def open_item(scene = Scene_Item.new)
  drawn = $drawn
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

# Makes the engine measure as RGSS does: each character a step by its font, a text wider by what
# its first character reaches left of its start, and note the texts the framework has a recorded
# picture measure.
def measure_as_engine
  $measured = []
  Bitmap.class_eval do
    def text_size(text)
      $measured << text if instance_variable_get(:@mf_ops) && caller_locations(1, 1)[0].path.end_with?(".rbx")
      steps = text.to_s.each_char.map { |char| @font.size / 2 + (@font.bold ? 1 : 0) + char.ord % 3 }
      reach = @font.italic && text.to_s =~ /\A[A-Z]/ ? 2 : 0
      Rect.new(0, 0, steps.inject(reach, :+), @font.size)
    end
  end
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

    # The player goes to a mod's scene the framework draws no component for and back to the same scene.
    left = Scene_Item.new
    open_item(left)
    $scene_now = Class.new(Scene_Base).new
    $scene_now.start
    $scene_now.post_start
    check("Item gone back to from a scene without a component draws its list once too [rows drawn]", open_item(left)[0], $bag.size)

    # The decided rows of Item change to five, so its list's part asks another height than before.
    Mod_Framework::UI.redraw_scene(Scene_Item, :rows => { :item_window => 5 })
    other = open_item
    check("a list whose part asks another size than the first time draws anew at that size, its contents as large as its inside [rows drawn, width, contents]",
          [other[0] >= $bag.size, other[2], other[4]], [true, 632, [632 - 24, 5 * 24]])

    scene = start_scene(Scene_Item)
    items = scene.instance_variable_get(:@item_window)
    engine = Mod_Framework::UI::Engine::GameDrawing
    recorded = engine.ops(items).size
    painted = 0
    Bitmap.send(:prepend, Module.new { define_method(:draw_text) { |*args| painted += 1; super(*args) } })
    layout = engine.row_layout(items)
    check("the rows of a list are measured without painting them, its own drawings kept [a row's height, names left of values, painted, drawings kept]",
          [layout[:height], layout[:value] > layout[:text], painted, engine.ops(items).size],
          [24, true, 0, recorded])
    scene.terminate
    frame

    # The list draws each row in a font of its own.
    marked = "Cafe\u0301"
    $bag = ["Herb", "Seed", "\u52C7\u8005", marked].map { |name| FakeItem.new(name, :icon => 10) }
    fonts = [[20, true, false, true], [18, false, true, true], [22, true, true, false], [24, false, false, true]]
    Window_ItemList.class_eval do
      alias_method :width_test_draw_item, :draw_item
      define_method(:draw_item) do |index|
        font = contents.font
        font.size, font.bold, font.italic, font.outline = fonts[index]
        width_test_draw_item(index)
      end
    end
    Mod_Framework::UI::Engine::GlyphCache.on = true
    measure_as_engine
    scene = start_scene(Scene_Item)
    items = scene.instance_variable_get(:@item_window)
    widths = Mod_Framework::UI::Engine::GameDrawing.ops(items).map { |op| [op[5], op[10]] }
    asked = $measured.uniq
    told = $bag.each_with_index.flat_map do |item, index|
      font = items.contents.font
      font.size, font.bold, font.italic, font.outline = fonts[index]
      [item.name, ":99"].map { |text| [text, items.contents.text_size(text).width] }
    end
    check("a list drawn bold, slanted, larger and without outline records each text at the engine's width, which measures only the one with a combining mark",
          [widths, asked], [told, [marked]])
  end
end
