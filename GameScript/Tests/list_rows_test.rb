#----------------------------------------------------------------
#  list_rows_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Covered a list drawn before it has its data
#      Paulinchen  2026-12-26: Created
#
#----------------------------------------------------------------

# Covers the rows of the game's lists that wait in game_drawing.rbx in a booted game against
# FakeTree: while a redrawn screen is being made and while a list is hidden its rows wait, and they
# draw once, in the font and with the data the game has them drawn in, as the list shows.

require_relative "scene_views_support"

# Has the game's lists draw as Paradox's do: each row once, as it comes in sight. RGSS's Window is
# the stand-in for Window_Base, which keeps the offset its picture shows from.
def draw_lists_by_page
  Object.const_set(:Window, Window_Base)
  Window_Selectable.class_eval do
    define_method(:refresh) { create_contents; draw_all_items }
    define_method(:contents_height) { [height - 2 * padding, row_max * item_height].max }
    define_method(:create_contents) { contents.dispose; self.contents = Bitmap.new([width - 2 * padding, 1].max, contents_height) }
    define_method(:draw_all_items) { @draw = []; draw_page }
    define_method(:draw_page) do
      (top_row * col_max...[(top_row + page_row_max) * col_max + 1, item_max].min).each do |index|
        next if @draw[index]

        @draw[index] = true
        draw_item(index)
      end
    end
    define_method(:page_item_max) { page_row_max * col_max }
    define_method(:index=) { |index| @index = index; draw_page if index != 0 }
  end
end

# A mod that looks at the rows of the party list and changes none.
def look_at_rows
  $rows_asked = 0
  Mod_Framework::UI.patch("Window_MenuActor") { |list| list.rows { |rows| $rows_asked += 1; rows } }
end

# Makes a list as the battle's Window_States_Select is: drawn out of sight before it has a fighter,
# then given 0 for one.
#
# @return [Class] The list's class.
def states_list
  Class.new(Window_Selectable) do
    define_method(:initialize) do
      super(0, 0, 640, 48)
      self.visible = false
      refresh
      @fighter = 0
    end
    define_method(:item_max) { @fighter.nil? ? 0 : @fighter.states.size }
  end
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => lambda { define_game_lists; draw_lists_by_page }, :plugins => lambda { define_item_scene; look_at_rows }) do
    Mod_Framework::GameScreens.install
    scale_layer_runs
    equip_party
    $game_party = FakeMenuParty.new([FakeHero.new(1, "Luka", [nil, nil, nil])])
    $bag = (1..100).map { |number| FakeItem.new("Herb #{number}", :icon => 10) }
    $counts = Hash.new(99)
    rows = Hash.new(0)
    [Window_ItemList, Window_MenuActor].each do |klass|
      draw = klass.instance_method(:draw_item)
      klass.send(:define_method, :draw_item) { |index| rows[klass] += 1; draw.bind(self).call(index) }
    end
    frame

    # The game sorts its bag as the scene starts, which draws the list again.
    open = lambda do
      rows.clear
      scene = Scene_Item.new
      $scene_now = scene
      SceneManager.snapshot_for_background
      scene.start
      scene.instance_variable_get(:@item_window).refresh
      scene.post_start
      2.times { frame }
      scene
    end
    open.call.terminate
    frame
    scene = open.call
    items = scene.instance_variable_get(:@item_window)
    actors = scene.instance_variable_get(:@actor_window)
    long = items.instance_variable_get(:@__mf_rows)
    drawn = Mod_Framework::UI::Engine::GameDrawing.ops(items)
    check("the rows of a list drawn again as its scene starts draw once, but one asked whether the list draws at all, and those of a hidden list not at all " \
          "[the list draws only the rows in view, item rows drawn more than once, whether it drew nothing, rows of the hidden list]",
          [long, rows[Window_ItemList] - items.instance_variable_get(:@draw).compact.size, drawn.empty?, rows[Window_MenuActor]],
          [true, 1, false, 0])

    # Another hero joins in Luka's place while the list of the party is hidden.
    $game_party = FakeMenuParty.new([FakeHero.new(2, "Sonya", [nil, nil, nil])])
    scene.show_sub_window(actors)
    2.times { frame }
    check("a hidden list shows its rows once it shows, as the game's data is then, each drawn once [rows drawn, texts]",
          [rows[Window_MenuActor], Mod_Framework::UI::Engine::GameDrawing.ops(actors).map { |op| op[5] }], [1, ["Sonya"]])

    # A message's choices leave a font of their own as they draw, and the game sizes their window by it.
    draw = Window_MenuActor.instance_method(:draw_item)
    Window_MenuActor.send(:define_method, :draw_item) { |index| contents.font.size = 16; draw.bind(self).call(index) }
    actors.contents.font.size = 20
    scene.hide_sub_window(actors)
    2.times { frame }
    measured = [:text_size, :font].map do |asked|
      actors.refresh
      actors.contents.font.size = 20 if asked == :font
      actors.contents.text_size("Stay") if asked == :text_size
      [rows[Window_MenuActor], actors.contents.font.size]
    end
    check("a text measured on a hidden list is measured in the font its rows leave, and a font set after them stays [rows drawn, the font's size]", measured, [[2, 16], [3, 20]])

    $game_party = FakeMenuParty.new([FakeHero.new(1, "Luka", [nil, nil, nil]), FakeHero.new(2, "Sonya", [nil, nil, nil])])
    actors.refresh
    rows.clear
    $rows_asked = 0
    scene.show_sub_window(actors)
    2.times { frame }
    check("a mod's look of the rows is asked for once for all the rows of a list that waited [rows drawn, times asked]", [rows[Window_MenuActor], $rows_asked], [2, 1])

    states = states_list.new
    drawn = Mod_Framework::UI::Engine::GameDrawing.ops(states)
    frame
    check("a hidden list drawn before it has its data is not asked for its rows again [drawings, failures]", [drawn, $logged.grep(/that waited on a .* FAILED/)], [[], []])
  end
end
