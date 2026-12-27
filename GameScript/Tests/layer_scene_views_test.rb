#----------------------------------------------------------------
#  layer_scene_views_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Expected the pointer on the item pane to leave the game's cursor on its row
#      Paulinchen  2026-12-11: Checked that a name over the player shows on a map drawn behind the window, under it, and hides without one
#      Paulinchen  2026-12-02: Checked that a scene built on the redrawn one opens in the screen frame, not the mod's window
#      Paulinchen  2026-11-18: Checked that the window hides with its parts while the game hides its windows and shows again in its place
#                            - Checked that a window laid over a pane follows the pane as it moves
#                            - Read the lit rows of the target pane as the boxes its cursor lies on
#                            - Covered the map behind the window undarkened under a snapshot the game took unblurred
#                            - Drew the target list through contents, as the game draws it
#                            - Moved the game's item screen and its party into scene_views_support.rb
#                            - Created
#
#----------------------------------------------------------------

# Covers UI.redraw_scene and the parts that follow the game's windows in a booted game against
# FakeTree: a mod draws the game's item screen through a window of its own over the plain map while
# the game's scene runs on; the panes follow the game's help, category, item and target windows, the
# window shows the game's key help line, the pointer works the game's windows through the panes, a
# click anywhere on a target list lit for the whole party uses the item; the window closes with its
# scene, a scene built on the redrawn one opens in the screen frame, not the mod's window, and every
# screen keeps the game's drawing once the Game Screens row says Old Look. A window laid over a pane hides the pane until it closes and
# follows it as it moves. While the game hides its windows, the window hides with its parts. A name over
# the player that names the scene in shown_in: shows on a map drawn behind the window and under it,
# where one without shown_in: hides, and hides once that map is hidden or none is drawn.

require_relative "scene_views_support"

# A mod that draws the game's item screen: the help, the categories, the items, the targets and the
# key help in one window titled as the menu's command.
ITEM_VIEW = <<-RUBY
  module Item_View
    UI = Mod_Framework::UI

    class ItemScreen < UI::Component
      param :scene

      def render
        window "Item", id: :item_view do
          text game_window: scene_window(:help_window), id: :item_view_help
          tabs game_window: scene_window(:category_window), pages: false, id: :item_view_tabs
          list game_window: scene_window(:item_window), columns: 2, rows_shown: 2, id: :item_view_items
          contents game_window: scene_window(:actor_window), id: :item_view_targets
          key_help game: true, id: :item_view_keys
        end
      end
    end

    class Notes < UI::Component
      def render
        window nil, cover: "#item_view_items", id: :item_view_notes do
          text "Notes"
        end
      end
    end

    class Name < UI::Component
      param :tag_id
      param :scenes, nil

      def render
        hud follow: :player, shown_in: scenes, mouse: :none, id: tag_id do
          text "Luka"
        end
      end
    end

    UI.redraw_scene Scene_Item, ItemScreen, if: -> { UI.new_look? }
  end
RUBY

# The sprite the game draws a map character with, 32 pixels high.
class Sprite_Character < Sprite
  attr_reader :character

  # Makes the sprite of a character on a viewport.
  #
  # @param character [Object] The character.
  # @param viewport [Viewport] The viewport.
  def initialize(character, viewport)
    super(viewport)
    @character = character
    @src_rect = Rect.new(0, 0, 32, 32)
  end
end

# The player as a box that follows it reads it: its middle and feet on the screen and its tile.
FakePlayer = Struct.new(:screen_x, :screen_y, :x, :y, :transparent)

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => lambda { define_game_lists }, :plugins => lambda { define_item_scene }) do
    ui = Mod_Framework::UI
    equip_party
    $game_party = FakeMenuParty.new([FakeHero.new(1, "Luka", [nil, nil, nil]), FakeHero.new(2, "Alice", [nil, nil, nil])])
    $bag = [FakeItem.new("Herb", :icon => 10), FakeItem.new("Seed", :icon => 11), FakeItem.new("Elixir", :icon => 12)]
    $counts = { "Herb" => 99, "Seed" => 3, "Elixir" => 1 }
    $used = []
    load_mod("Patch/Item_View.rb", ITEM_VIEW)
    frame

    # The menu's Item: the window over the plain map, the game's windows drawing nothing.
    SceneManager.snapshot_for_background
    scene = start_scene(Scene_Item)
    help = scene.instance_variable_get(:@help_window)
    items = scene.instance_variable_get(:@item_window)
    help.set_text("Restores HP to one ally.")
    frame
    frame
    view = ui::Engine::Layer.tops.last
    window = view.root.engine
    list = window.find(:item_view_items)
    background = scene.instance_variable_get(:@background_sprite)
    check("the item screen opens as a window titled Item over the map neither blurred nor darkened, while the game's help window draws nothing and the game still sees it",
          [view.id, window.title, background.bitmap.blurred?, background.color.alpha, help.instance_variable_get(:@visible), help.visible],
          ["item_view", "Item", false, 0, false, true])
    check("the panes show the game's help, its categories with the greyed one, and its items with the one not usable here greyed",
          [window.find(:item_view_help).text, window.find(:item_view_tabs).tab(2).enabled?, list.rows.map { |row| [row[:item].name, row[:disabled] == true] }],
          ["Restores HP to one ally.", false, [["Herb", false], ["Seed", true], ["Elixir", false]]])

    # The game moves its cursor from the categories into the items; its key help changes with it.
    scene.instance_variable_get(:@category_window).deactivate
    items.activate
    items.select(2)
    Sprite_ShowKey.new.set_text(["S:Save favorite", "D:Display only favorites"])
    4.times { frame }
    check("the item pane follows the game's cursor, lit while its window is active, and the window's foot shows the game's key help line in its words while the game's line draws nothing",
          [list.index, list.send(:cursor_lit?), window.find(:item_view_keys).line, $key_line],
          [2, true, "S:Save favorite  D:Display only favorites", ""])

    # The pointer on the item pane leaves the game's cursor on its row; a click uses the item under it.
    tree.rects[list.node] = [100, 200, 400, 48]
    tree.post("over", window.node)
    frame
    row_one = [100 + 300, 200 + 5]
    mouse_frame(items, row_one)
    pointed = items.index
    mouse_frame(items, [100 + 10, 200 + 5], LEFT_CLICK)
    check("the pointer on the item pane leaves the game's cursor on its row, and a click picks and uses the item under it through the game's handler",
          [pointed, items.index, $used], [2, 0, ["Herb"]])

    # The game opens its target list for an item used on the whole party.
    actors = scene.instance_variable_get(:@actor_window)
    actors.visible = true
    actors.cursor_all = true
    actors.activate
    actors.select(0)
    frame
    frame
    targets = window.find(:item_view_targets)
    tree.rects[targets.node] = [100, 260, 448, 200]
    frame
    frame
    drawn = window_texts(window)
    $used = []
    mouse_frame(actors, [300, 420], LEFT_CLICK)
    check("the target pane shows each member as the game draws her, every row lit, and a click anywhere on it uses the item on the whole party",
          [targets.visible?, targets.send(:cursor_boxes, actors).map { |box| box.y }, %w[Luka Alice].all? { |text| drawn.include?(text) }, $used],
          [true, [0, 24], true, [:all]])

    # A window laid over the item pane hides it until it closes.
    tree.post("over", nil)
    notes = ui.open(Item_View::Notes)
    frame
    cover = ui::Engine::Layer.tops.last.root.engine
    covered = [cover.at, list.opacity]
    tree.rects[list.node] = [140, 230, 400, 48]
    frame
    frame
    moved = [cover.at, cover.size]
    notes.close
    frame
    check("a window with cover: \"#id\" takes the item pane's place and hides it, follows the pane as it moves, and the pane shows again as the window closes",
          [covered, moved, list.opacity], [[[100, 200], 0], [[140, 230], [400, 48]], 255])

    # The game hides its windows behind a screen of its own, as its Equip Info, with no key help.
    games = [help, scene.instance_variable_get(:@category_window), items, actors]
    place = window.rect.to_a
    games.each { |each| each.visible = false }
    Sprite_ShowKey.new.set_text(nil)
    frame
    hidden = [window.visible?, tree.nodes[window.node][:props]["visible"]]
    games.each { |each| each.visible = true }
    frame
    frame
    check("the window hides at once with its parts while the game hides its windows, and shows again in its place with them",
          [hidden, window.visible?, window.rect.to_a], [[false, false], true, place])

    # A name over the player asked for in the item screen, and one asked for nowhere: with no map
    # behind the window both hide; on a map drawn behind it the asked name lies on that map's
    # viewport, under the window, and hides again once that map is hidden, as an instant menu keeps it.
    $game_player = FakePlayer.new(320, 240, 5, 7, false)
    asked = ui.show(Item_View::Name, tag_id: :item_view_asked, scenes: [Scene_Item])
    unasked = ui.show(Item_View::Name, tag_id: :item_view_unasked)
    root_of = lambda { |handle| ui::Engine::Layer.tops.find { |each| each.id == handle.id }.root.engine }
    frame
    without_map = [root_of.call(asked).visible?, root_of.call(unasked).visible?]
    map = Viewport.new
    Sprite_Character.new($game_player, map)
    frame
    Graphics.update
    name_sprite = root_of.call(asked).base_surface.instance_variable_get(:@sprite)
    on_map = [root_of.call(asked).visible?, name_sprite && name_sprite.viewport.equal?(map) ? true : false, window.surface_viewport.nil? && window.z > map.z, root_of.call(unasked).visible?]
    map.visible = false
    frame
    check("the names [without a map behind the window], [on a map behind it: the asked one shows on that map's viewport under the window, the other hides], " \
          "[the asked one once that map is hidden]",
          [without_map, on_map, root_of.call(asked).visible?], [[false, false], [true, true, true, false], false])
    asked.hide
    unasked.hide
    $game_player = nil

    # The scene ends; a storehouse built on it opens in the screen frame, and the Old Look keeps the
    # game's drawing.
    scene.terminate
    frame
    closed = view.closed
    tops = ui::Engine::Layer.tops.size
    store = start_scene(Scene_Storehouse)
    stored = [ui::Engine::Layer.tops.size - tops, ui::Engine::Layer.tops.last.id]
    store.terminate
    ui::Engine::SceneViews.send(:pick, false)
    old = start_scene(Scene_Item)
    check("the window closes with its scene; a scene built on the item screen opens in the screen frame, not the mod's window, " \
          "and every screen under Old Look keeps the game's own drawing",
          [closed, *stored, ui::Engine::Layer.tops.size, old.instance_variable_get(:@item_window).instance_variable_get(:@visible), ui.new_look?],
          [true, 1, "mf_scene_storehouse", tops, true, false])
    old.terminate

    # The English translation keeps its snapshot unblurred; the map behind still shows undarkened.
    ui::Engine::SceneViews.send(:pick, true)
    $unblurred_snapshot = true
    SceneManager.snapshot_for_background
    plain = start_scene(Scene_Item)
    background = plain.instance_variable_get(:@background_sprite)
    check("under a snapshot the game took unblurred, the map behind the window shows that snapshot undarkened",
          [background.bitmap.equal?(SceneManager.background_bitmap), background.color.alpha], [true, 0])
    plain.terminate
  end
end
