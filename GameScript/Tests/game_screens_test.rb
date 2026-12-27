#----------------------------------------------------------------
#  game_screens_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Expected the item pane to frame the row under the pointer and leave the game's cursor on its row
#                            - Checked that Skill Erase's question lies over the list of types the game makes after it
#      Paulinchen  2026-12-26: Checked that Difficulty's number box lies framed over the middle, not at the cell the game opens it at
#      Paulinchen  2026-12-24: Checked that the game's windows behind the screen draw nothing until the game gets one back
#                            - Checked that a list the game hides itself under Old Look draws once it shows again
#                            - Checked that a text a window erases is gone from its pane, and one erased in part is cut there
#                            - Checked that a window that shows through four windows it keeps, as the gems of Equip Info, shows them in its pane
#                            - Checked that a window with a frame that a list keeps inside it shows in a box of its own over the list
#      Paulinchen  2026-12-12: Checked that a list holding a hidden window inside it keeps the width the frame gives it
#                            - Checked that Warp's bar of worlds takes at least its window's width, not a fixed width
#                            - Checked that Warp's question lies framed over the places after a world of one place shrank them
#                            - Checked that a menu command and a tab whose badge a patch gives as a block show its count in the screen frame
#                            - Checked that the panes reorder with every part keeping its node once the game keeps a window in a list
#                            - Checked that a box larger than the windows under it lies in a frame, its window taking the lower height its room gives
#                            - Checked that the box asks C# for whole rows of its list and the help's place is marked as a help
#                            - Checked that the window takes back the height it had with the items once the target list hides
#      Paulinchen  2026-12-02: Checked that a box over the middle lies in a frame at the padding of a paper
#                            - Checked that a menu screen no call tunes opens in the screen frame
#                            - Checked that Status's accessories draw smaller where draw_text would cut them and a long name it squeezes whole keeps its size
#                            - Checked that the target list shows alone as the game opens it beside the item windows it narrows
#                            - Checked that the window keeps its tallest height while the key help hides, until other windows show
#                            - Checked that a name squeezed into its own box keeps its size, and one cut by its part draws smaller
#                            - Checked that a name too long to squeeze whole into its own box draws in a smaller font
#                            - Checked that Item shows its decided ten rows, not the game's
#      Paulinchen  2026-11-20: Covered Item in the screen frame: its windows as the game sizes them, the target list shown alone
#      Paulinchen  2026-11-19: Checked that a name the game draws right before icons ends before the first icon
#                            - Checked that a name too long to squeeze whole before icons draws in a smaller font
#      Paulinchen  2026-11-18: Ran the scale layer, which Item's window taller than 640x480 needs
#                            - Checked that the item list keeps room for its scrollbar beside its rows and that an empty help takes no room
#                            - Checked that a HUD still fading out as the map ends leaves the screen before the snapshot
#                            - Checked that a trimmed list Paradox draws as it scrolls is as wide as all its rows
#                            - Checked that HUDs hide behind the screen, that a pane keeps drawing its window on new contents and that
#                              only the windows a contents part follows stay recorded
#                            - Created
#
#----------------------------------------------------------------

# Covers the screen frame (layer_scene_views.rbx) with the framework's Item row (game_screens.rbx)
# in a booted game against FakeTree: the menu's Item opens one window titled Item, its list at the
# ten rows decided for it, a HUD of the map leaving the screen at once before the snapshot of the
# background, also one still fading out, and showing again once the screen closed; its item pane draws the game's item list as the game draws
# it, scrolled with the game's cursor, also once the list draws on new contents as after a size change,
# framing the row under the pointer, a click using the item under it; only the windows a contents part follows stay recorded for it, and
# the game's windows behind the screen draw nothing until the game gets one back; the key
# help shows the game's line with each key apart from its text and hides while the game empties
# the line, the window keeping its tallest height until other windows show; Options > Mods would lie over the
# pane; a trimmed list that draws its rows as they scroll into sight is as wide as all its rows;
# a name the game draws right before icons, such as a catalyst's before its sockets, ends before
# the first icon's ink; a name draw_text squeezes whole keeps its size, such as Job Change's tier,
# while one it would cut draws smaller, such as Status's accessories in their own box;
# the panes reorder once the game keeps a window in a list, every part keeping its node; a list
# holding a hidden window inside it keeps the width the frame gives it;
# the target list shows alone while the game picks a target; a box over the middle lies in a frame
# at the padding of a paper, also one larger than the windows under it, whose window takes the
# lower height its room gives, so its rows scroll, the box asking for whole rows of its list in the
# room the marked help leaves; a menu screen no call tunes, such as
# Equip, opens in the frame with no options; a menu command whose badge a patch gives as a block
# shows its count there, on a list and on a tab bar; Warp's bar of worlds takes at least the width
# of the game's window, wider where its tabs need it; Warp's question lies framed over its places
# also once a world of one place shrank them to one row; Difficulty's number box lies framed over the
# middle of its window; and under Old Look the game's windows
# draw as before, unrecorded, one the game hides itself once it shows it again.

require_relative "scene_views_support"

# A mod that adds a Medals command to the menu and a New tab to the medals' tabs, each with a badge
# of the new medals given as a block.
MEDALS = <<-RUBY
  Mod_Framework::UI.patch "Window_MenuCommand" do |t|
    t.append do
      command "Medals", id: :medals, badge: -> { $new_medals }, badge_color: :info
    end
  end
  Mod_Framework::UI.patch "Window_MedalTabs" do |t|
    t.append do
      command "New", id: :new_medals, badge: -> { $new_medals }
    end
  end
RUBY

# A mod with a banner HUD on the map and a location banner that closes as the map ends.
SCREEN_HUD = <<-RUBY
  module Screen_Hud
    class Banner < Mod_Framework::UI::Component
      def render
        hud anchor: :top_left do
          text "Now playing"
        end
      end
    end

    class Location < Mod_Framework::UI::Component
      def render
        hud anchor: :top do
          text "Labyrinth of Chaos"
        end
      end
    end
  end
RUBY

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => lambda { define_game_lists }, :plugins => lambda { define_item_scene }) do
    ui = Mod_Framework::UI
    # The game defines its scenes before the framework loads; here the stand-ins come after it.
    Mod_Framework::GameScreens.install
    scale_layer_runs
    equip_party
    $game_party = FakeMenuParty.new([FakeHero.new(1, "Luka", [nil, nil, nil]), FakeHero.new(2, "Alice", [nil, nil, nil])])
    $bag = (1..30).map { |number| FakeItem.new("Herb #{number}", :icon => 10) }
    $counts = Hash.new(99)
    $used = []
    frame

    # A HUD on the map; the menu's Item: the framework's window over the map, the game's list at its
    # own size.
    load_mod("Patch/Screen_Hud.rb", SCREEN_HUD)
    ui.show(Screen_Hud::Banner)
    frame
    banner = ui::Engine::Layer.tops.last.root.engine
    ui.show(Screen_Hud::Location)
    frame
    location = ui::Engine::Layer.tops.last.root.engine
    on_map = banner.visible?
    location.close
    leaving = ui::Engine::Tree.fading_roots.include?(location)
    scene = Scene_Item.new
    $scene_now = scene
    SceneManager.snapshot_for_background
    at_snapshot = [banner.visible?, banner.instance_variable_get(:@fade)]
    left = !ui::Engine::Tree.fading_roots.include?(location)
    scene.start
    # A command window draws itself again on new contents before the screen shows, as the game's do.
    scene.instance_variable_get(:@category_window).refresh
    scene.post_start
    frame
    items = scene.instance_variable_get(:@item_window)
    scene.instance_variable_get(:@category_window).deactivate
    items.activate
    items.select(0)
    Sprite_ShowKey.new.set_text(["S:Save favorite", "D:Display only favorites"])
    4.times { frame }
    view = ui::Engine::Layer.tops.last
    window = view.root.engine
    pane = window.find(:mf_window_item_list)
    tree.rects[pane.node] = [100, 120, 616, 240]
    2.times { frame }
    check("Item opens as one window titled as the menu's command, the game's list sized to the ten rows decided for it, not the game's three, its rows narrower by the scrollbar's room beside them",
          [view.id, window.title, [items.width, items.page_row_max]], ["mf_item_screen", "item", [632, 10]])
    check("a HUD of the map leaves the screen at once before the snapshot of the background and stays hidden behind the screen [on the map, at the snapshot, behind it]",
          [on_map, at_snapshot, banner.visible?], [true, [false, 0.0], false])
    check("a HUD still fading out as the map ends, such as a location banner, leaves the screen at once before the snapshot [fading as the map ends, gone at the snapshot]",
          [leaving, left], [true, true])
    categories = scene.instance_variable_get(:@category_window)
    check("only the windows a contents part follows stay recorded for a part once the screen shows [the item list, the categories]",
          [items, categories].map { |each| ui::Engine::GameDrawing.ops(each).empty? }, [false, true])
    # The game redraws both lists while the framework draws them, then gets the categories back.
    [items, categories].each { |each| each.refresh }
    held = [items, categories].map { |each| each.contents.texts.size }
    ui::Engine::GameWindows::Hidden.follow(categories, :followed, false)
    back = categories.contents.texts.map { |_x, _y, text| text }
    ui::Engine::GameWindows::Hidden.follow(categories, :followed, true)
    check("the game's windows behind the screen draw nothing on their own contents, also as the game redraws them, until the game gets one back " \
          "[the texts on the item list's and on the categories', the categories' once given back]", [held, back], [[0, 0], ["Item", "Weapons", "Key Items"]])
    check("the item pane draws the rows of the game's list in sight as the game draws them, each count as \":99\"",
          [window_texts(window).include?("Herb 20"), window_texts(window).include?("Herb 21"), window_texts(window).count(":99")], [true, false, 20])
    keys = window.find(:mf_item_keys)
    check("the key help shows the game's line, each key with its colon apart from what it does",
          [keys.shown_entries, keys.line], [[["S:", "Save favorite"], ["D:", "Display only favorites"]], "S:Save favorite  D:Display only favorites"])

    # A box opens over the screen and the game empties its key help line while it shows, as
    # Ability's set box does: the key help hides and the window keeps its tallest height for the
    # panes, so the box lies where the game puts it; the window forgets that height only once other
    # windows show, as the target list alone further down.
    resets = lambda { tree.changes.count { |change| Array(change["set"]).any? { |node, props| node == window.node && props.key?("steady") } } }
    kept = resets.call
    Sprite_ShowKey.new.set_text("")
    4.times { frame }
    hidden = [keys.visible?, window.instance_variable_get(:@options)[:steady], resets.call - kept]
    Sprite_ShowKey.new.set_text(["S:Save favorite", "D:Display only favorites"])
    4.times { frame }
    check("the key help hides while the game empties its line, as while a box shows, the window keeping its tallest height, and names the keys again after " \
          "[shown, the window steady, its height forgotten]", [hidden, [keys.visible?, keys.line]], [[false, true, 0], [true, "S:Save favorite  D:Display only favorites"]])

    # The cursor on a row without a help: the help takes no room until the game sets a text again,
    # the window taking the height of what shows each time.
    help = scene.instance_variable_get(:@help_window)
    help.set_text("Restores 30 HP.")
    4.times { frame }
    kept = resets.call
    help.set_text("")
    4.times { frame }
    empty = [window.find(:mf_window_help).visible?, resets.call - kept]
    help.set_text("Restores 50 HP.")
    4.times { frame }
    check("the help takes no room while the game's help is empty and shows again with a text, the window forgetting its tallest height each time " \
          "[empty, with a text]", [empty, [window.find(:mf_window_help).visible?, resets.call - kept]], [[false, 1], [true, 2]])

    # The game keeps a window it made first in a list it makes later, as Stat Change keeps its
    # comparison: that pane moves to the end, and every part keeps its node in C#'s tree in the new
    # order, so C# keeps what it holds of each, such as the help's tallest height.
    holder = window.find(:mf_window_help).parent
    order = lambda { holder.children.map { |part| part.node } }
    before = order.call
    sent = tree.changes.size
    scene.instance_variable_set(:@info_windows, [scene.instance_variable_get(:@actor_window)])
    ui::Engine::SceneViews.windows_changed
    4.times { frame }
    after = order.call
    removed = tree.changes.drop(sent).map { |change| Array(change["remove"]) }.flatten & before
    in_tree = tree.nodes[holder.node][:children].dup
    scene.instance_variable_set(:@info_windows, nil)
    ui::Engine::SceneViews.windows_changed
    4.times { frame }
    check("the panes reorder once the game keeps a window in a list it makes later, every part keeping its node in C#'s tree " \
          "[the same parts, another order, none removed, C#'s order the same, back once the list is gone]",
          [after.sort == before.sort, after != before, removed, in_tree == after, order.call == before], [true, true, [], true, true])

    # The skill list keeps its Items Consumed box hidden at the bottom right of the game's screen,
    # inside the list: the list's pane keeps the width the frame gives it.
    given = window.find(:mf_window_item_list).instance_variable_get(:@options)[:width]
    cost = Window_Base.new(items.x + items.width - 200, items.y + 40, 200, 120)
    cost.visible = false
    items.instance_variable_set(:@item_cost_window, cost)
    ui::Engine::SceneViews.windows_changed
    4.times { frame }
    held = window.find(:mf_window_item_list).instance_variable_get(:@options)[:width]
    cost.z = items.z + 100
    cost.define_singleton_method(:refresh) do
      create_contents
      draw_text(0, 0, 176, 24, "Herb x1")
    end
    cost.refresh
    cost.visible = true
    ui::Engine::SceneViews.windows_changed
    4.times { frame }
    panes = [cost, items].map { |each| ui::Engine::GamePanes.pane_of(each) }
    tree.rects[panes[0].node] = [400, 240, 176, 96]
    3.times { frame }
    check("the skill list's Items Consumed box, which has a frame, shows in a framed box of its own over the list, not on the list's rows [drawn by a part of its own, framed, its text]",
          [!panes[0].nil? && !panes[0].equal?(panes[1]), panes[0].parent.is_a?(ui::Engine::Box), window_texts(window).include?("Herb x1")], [true, true, true])
    # The gems of Equip Info: a window that draws nothing itself and shows while one of the four
    # framed windows of its list does, which draw in its pane.
    Object.class_eval <<-RUBY
      class Window_GemPage < Window_Base
        attr_reader :gems
        def initialize
          super(0, 56, 640, 368)
          @gems = (0...4).map { |index| Window_Base.new(0, 56 + index * 92, 640, 92) }
          @gems.each { |gem| gem.visible = false; gem.create_contents }
          @visible = false
        end
        def visible; @gems.any? { |gem| gem.visible }; end
      end
    RUBY
    gems = Window_GemPage.new
    scene.instance_variable_set(:@gem_window, gems)
    ui::Engine::SceneViews.windows_changed
    4.times { frame }
    gems.gems.each { |gem| gem.draw_text(0, 0, 176, 24, "Ruby"); gem.visible = true }
    4.times { frame }
    pane = ui::Engine::GamePanes.pane_of(gems)
    tree.rects[pane.node] = [40, 56, 616, 344]
    3.times { frame }
    check("a window that shows through the framed windows of a list it keeps, as the gems of Equip Info, shows them in its own pane",
          [pane.visible?, window_texts(window).count("Ruby")], [true, 4])
    scene.remove_instance_variable(:@gem_window)
    (gems.gems + [gems]).each { |each| each.dispose }

    # A window without a refresh keeps its text as its part gives it another size.
    plain = Window_Base.new(0, 0, 200, 100)
    plain.create_contents
    ui::Engine::GameDrawing.followed(plain)
    plain.draw_text(0, 0, 176, 24, "Accuracy -50%")
    ui::Engine::GameDrawing.fit(plain, 176, 24, nil, false)
    check("a window without a refresh keeps its text at another size", [plain.height, ui::Engine::GameDrawing.ops(plain).map { |op| op[5] }], [48, ["Accuracy -50%"]])
    plain.dispose
    items.remove_instance_variable(:@item_cost_window)
    cost.dispose
    ui::Engine::SceneViews.windows_changed
    4.times { frame }
    check("a list holding a hidden window inside it, as the skill list its Items Consumed box, keeps the width the frame gives it " \
          "[without the window, with it]", [given, held], [616, 616])

    # The game's cursor moves past the rows in sight: the pane scrolls with the game's list.
    items.select(25)
    4.times { frame }
    check("the item pane scrolls with the game's list as its cursor moves down, showing the cursor's row",
          [items.top_row, window_texts(window).include?("Herb 26"), window_texts(window).include?("Herb 2")], [3, true, false])

    # A size change gives the list new contents and draws it anew: the pane goes on drawing it.
    items.contents = Bitmap.new(616, 720)
    items.refresh
    4.times { frame }
    check("the item pane goes on drawing the game's list once the list draws on new contents, as after a size change", window_texts(window).include?("Herb 26"), true)

    # The pointer on a row of the pane frames it and leaves the game's cursor; a click picks and uses
    # that item through the game's handler.
    tree.post("over", window.node)
    frame
    mouse_frame(items, [100 + 320, 120 + 5])
    pointed = [items.index, window.find(:mf_window_item_list).instance_variable_get(:@lit)]
    mouse_frame(items, [100 + 320, 120 + 5], LEFT_CLICK)
    check("the pointer on the item pane frames the row under it, the game's cursor staying on its row, and a click uses that item [cursor, framed, clicked, used]",
          [*pointed, items.index, $used], [25, [items, 7], 7, ["Herb 8"]])
    check("Options > Mods would lie over the part that draws the game's window it covers", Mod_Framework::ModConfig.over(items), "#mf_window_item_list")

    # A list Paradox draws page by page as it scrolls, its widest row out of sight: trim: narrows its
    # window to that row too, so the window keeps its width as the cursor moves down.
    lazy = Class.new(Window_Selectable) do
      def initialize; super(0, 0, 640, 96); @draw = []; create_contents; draw_page; end
      def item_max; 8; end
      def draw_item(index); draw_text(40, index * 24, 320, 24, index == 7 ? "Not Displayed" : "On"); end
      def draw_page; (top_row...top_row + page_row_max).each { |index| next if @draw[index]; @draw[index] = true; draw_item(index) }; end
    end.new
    ui::Engine::GameDrawing.watch(lazy)
    ui::Engine::GameDrawing.fit(lazy, nil, nil, nil, true)
    check("a trimmed list Paradox draws as it scrolls is as wide as its widest row, also one out of sight",
          lazy.width, 40 + "Not Displayed".size * 12 + ui::Engine::GameDrawing::TRIM_ROOM + 2 * lazy.padding)

    # The engine's draw_text as the game tests measured it on a picture at 640x480 stands in for the
    # names below: a text too wide for its box narrows its letters, to no less than about a quarter
    # of the font size, and lines up in the box; one that needs them narrower starts at the box's
    # left and is cut there.
    # Bitmap's own draw_text, under LeadingBlanks, which is prepended to it.
    engine_draw = Bitmap.instance_method(:draw_text).super_method
    engine_clear = Bitmap.instance_method(:clear)
    Bitmap.class_eval do
      define_method(:draw_text) do |x, y, width, height, text, align = 0|
        natural = text_size(text).width
        drawn = natural <= width ? natural : text.to_s.size * ((font.size * 261 + 40) / 1000)
        left = drawn < width && align == 2 ? x + width - drawn : x
        (@inks ||= []) << [left, [left + drawn, x + width].min]
        engine_draw.bind(self).call(x, y, width, height, text, align)
      end
      define_method(:clear) { @inks = []; engine_clear.bind(self).call }
      define_method(:get_pixel) { |x, _y| Color.new(255, 255, 255, (@inks || []).any? { |from, to| x >= from && x < to } ? 255 : 0) }
    end

    # Reinforcement's catalysts as the game draws them: two sockets inside the box of a long name,
    # whose ink starts 6 pixels into each icon, the item's icon left of the name, a name without
    # sockets, and a long name that draw_text squeezes whole into the shortened box at its own size,
    # its letters no narrower than a quarter of the font size.
    sheet = Class.new(Bitmap) { def get_pixel(x, _y); Color.new(255, 255, 255, x % 24 < 6 ? 0 : 255); end }.new(384, 384)
    ui::Engine::GameDrawing.instance_variable_set(:@iconset, sheet)
    catalysts = Window_Base.new(0, 0, 260, 96)
    catalysts.contents = Bitmap.new(236, 72)
    ui::Engine::GameDrawing.watch(catalysts)
    [[212, 0], [224, 0], [0, 0], [212, 48], [224, 48]].each { |x, y| catalysts.contents.blt(x, y, sheet, Rect.new(24, 0, 24, 24)) }
    catalysts.contents.draw_text(24, 0, 200, 24, "Dragon Scale Armor")
    catalysts.contents.draw_text(24, 24, 212, 24, "Herb")
    catalysts.contents.draw_text(24, 48, 200, 24, "Dark Goddess Overlord's Book+21")
    canvas = Class.new do
      attr_reader :texts, :width
      def initialize(width = 640); @texts = []; @width = width; end
      def height; 480; end
      def text(x, _y, width, _height, text, options = {}); @texts << [x, width, text, options[:size]]; end
      def blt(*_args); end
    end.new
    ui::Engine::GameDrawing.draw(canvas, catalysts, 0, 0)
    check("a name the game draws right before icons ends before the first icon's ink, a name without icons after it keeps its box, " \
          "a long name draw_text squeezes whole into the shortened box keeps its size [each name's left, width, font size]",
          canvas.texts, [[24, 194, "Dragon Scale Armor", 24], [24, 212, "Herb", 24], [24, 194, "Dark Goddess Overlord's Book+21", 24]])

    # Status's equipment slots of page 2 as the game draws them, each name in a box of 128 pixels,
    # whose accessories draw_text would cut at the game's size, and Job Change's tier that draw_text
    # squeezes whole into its box of 108 pixels, on a part that keeps the boxes whole.
    slots = Window_Base.new(0, 0, 160, 120)
    slots.contents = Bitmap.new(136, 96)
    ui::Engine::GameDrawing.watch(slots)
    slots.contents.draw_text(4, 0, 128, 24, "Head Info")
    slots.contents.draw_text(4, 24, 128, 24, "Attribute Accessory Info")
    slots.contents.draw_text(4, 48, 128, 24, "General Accessory Info")
    slots.contents.draw_text(4, 72, 108, 24, "Intermediate Jobs")
    pane = canvas.class.new(136)
    ui::Engine::GameDrawing.draw(pane, slots, 0, 0)
    check("a name draw_text squeezes whole into its own box keeps its size, one it would cut there draws as much smaller as it draws whole in " \
          "[each name's width, font size]",
          pane.texts.map { |_x, width, text, size| [width, text, size] },
          [[128, "Head Info", 24], [128, "Attribute Accessory Info", 22], [128, "General Accessory Info", 22], [108, "Intermediate Jobs", 24]])

    Bitmap.class_eval do
      define_method(:draw_text, engine_draw)
      define_method(:clear, engine_clear)
      remove_method(:get_pixel)
    end

    # A mod that narrows a job's name erases the full one by its letters, a pixel or two inside the
    # box the game drew it in, and draws it again; another erases the end of a row's text for a count.
    rewritten = Window_Base.new(0, 0, 260, 96)
    rewritten.contents = Bitmap.new(236, 72)
    ui::Engine::GameDrawing.watch(rewritten)
    drawn_on = rewritten.contents
    drawn_on.font.size = 20
    drawn_on.draw_text(100, 0, 120, 24, "Dragon Tamer")
    drawn_on.clear_rect(100, 1, 120, 22)
    drawn_on.draw_text(100, 0, 100, 24, "Drgn Tamer")
    drawn_on.draw_text(0, 24, 200, 24, "Healing Herb")
    drawn_on.clear_rect(60, 24, 176, 24)
    drawn_on.draw_text(60, 24, 40, 24, "x12")
    drawn_on.draw_text(0, 48, 200, 24, "Whole Row")
    drawn_on.clear_rect(0, 48, 200, 2)
    cut = Class.new(canvas.class) do
      def text(x, y, _width, _height, text, options = {}); @texts << [x, y, text, options[:span] && options[:span][1]]; end
    end.new
    ui::Engine::GameDrawing.draw(cut, rewritten, 0, 0)
    check("a text whose letters a window erases is gone, one erased in part ends where it was erased, and one erased only above its letters " \
          "stays whole [each text's left, top, text and the column it is cut at]",
          cut.texts, [[100, 0, "Drgn Tamer", nil], [0, 24, "Healing Herb", 60], [60, 24, "x12", nil], [0, 48, "Whole Row", nil]])

    # The game picks a target as its confirm on an item used on allies does: the target list, made
    # before the item windows, opens beside them on the side away from the cursor's column and the
    # game narrows their viewport to the room left. The target list shows alone, and the window
    # takes its height; the items come back once the game hides it, and the window takes back the
    # height it had while they showed, not the target list's.
    tree.post("over", nil)
    tree.rects[window.node] = [0, 0, 664, 476]
    2.times { frame }
    kept = resets.call
    actors = scene.instance_variable_get(:@actor_window)
    sides = [6, 7].map do |row|
      items.select(row)
      scene.send(:show_sub_window, actors)
      actors.select(1)
      4.times { frame }
      tree.rects[window.node] = [0, 0, 664, 300]
      frame
      shown = [:mf_window_help, :mf_window_item_category, :mf_window_item_list, :mf_window_menu_actor, :mf_item_keys].map { |id| window.find(id).visible? }
      scene.send(:hide_sub_window, actors)
      4.times { frame }
      tree.rects[window.node] = [0, 0, 664, 476]
      frame
      [shown, window.find(:mf_window_item_list).visible?]
    end
    check("while the game picks a target the target list shows alone with the key help, the cursor in either column, and the items come back " \
          "once the game hides it, the window forgetting its tallest height each time and taking back the height it had with the items " \
          "[[shown, the items back] by column, forgotten, its least size]",
          [sides, resets.call - kept, window.instance_variable_get(:@options)[:min_size]], [[[[false, false, false, true, true], true]] * 2, 4, [0, 476]])

    # A box the game opens over the middle, as Ability's set box: its frame holds it at the padding
    # of a paper, not the wider one of a game window over the map, which pushed the box over the rows
    # above it.
    Object.class_eval("class Window_SetBox < Window_Command; def make_command_list; add_command('Load', :load); add_command('Save', :save); end; end")
    box = Window_SetBox.new(240, 132)
    scene.instance_variable_set(:@set_box_window, box)
    4.times { frame }
    framed = window.find(:mf_window_set_box).parent
    plain = window.find(:mf_window_item_list).parent
    check("a box over the middle lies in a frame at the padding of a paper [over the others, its padding]",
          [framed.is_a?(ui::Engine::Box) && framed != plain, tree.nodes[framed.node][:props]["padding"]],
          [true, [8, 8, 8, 8]])
    box.dispose
    scene.instance_variable_set(:@set_box_window, nil)
    4.times { frame }

    # A box the game draws above the others in the middle, larger than each window under it, as
    # "Who will equip this?" for a large party: it lies in a frame too, and once the window's room
    # gives its list less height than the game's window has, the window takes that height, so its
    # rows that fit show and the rest scroll.
    Object.class_eval <<-RUBY
      class Window_LongBox < Window_Selectable
        def initialize; super(170, 40, 300, 400); self.z = 200; create_contents; refresh; select(0); activate; end
        def item_max; 30; end
        def draw_item(index); rect = item_rect(index); draw_text(rect.x, rect.y, rect.width, rect.height, "Member \#{index + 1}"); end
      end
    RUBY
    long = Window_LongBox.new
    scene.instance_variable_set(:@long_box_window, long)
    4.times { frame }
    rows = window.find(:mf_window_long_box)
    tree.rects[rows.node] = [182, 52, 276, 200]
    4.times { frame }
    asked = tree.nodes[rows.node][:props].values_at("whole_rows", "rows_top", "row_height")
    marks = tree.nodes[rows.parent.parent.node][:props]["game_places"].map { |place| place[4..-1] }
    check("a box the game draws above the others in the middle lies in a frame also where it is larger than each window under them, " \
          "and its window takes the lower height its room gives, so of its 30 rows those that fit show and the rest scroll; it asks C# for whole rows of its list, " \
          "which starts at its top, in the room the help leaves, whose place is marked [framed, the rows it shows, whole rows asked, the help marked]",
          [rows.parent.is_a?(ui::Engine::Box), long.page_row_max, asked, marks.include?(["help"])], [true, 8, [true, 0, 24], true])
    long.dispose
    scene.instance_variable_set(:@long_box_window, nil)
    4.times { frame }
    scene.terminate
    2.times { frame }
    check("the HUD shows again once the screen closed", banner.visible?, true)

    # A menu screen of the game that no call tunes, such as Equip while no mod replaces it, opens in
    # the screen frame with no options.
    Object.class_eval <<-RUBY
      class Scene_Equip < Scene_MenuBase
        def start; super; @help_window = Window_Help.new; @help_window.set_text("A plain sword."); end
      end
    RUBY
    equip = start_scene(Scene_Equip)
    2.times { frame }
    view = ui::Engine::Layer.tops.last
    help = view.root.engine.find(:mf_window_help)
    check("a menu screen of the game that no call tunes opens in the screen frame under the id of its class, its help shown " \
          "[the window, the help shown, the failures logged]",
          [view.id, help ? help.visible? : nil, layer_lines.grep(/Scene_Equip.*FAILED/)], ["mf_scene_equip", true, []])
    equip.terminate
    2.times { frame }

    # The menu with a command a mod added and a tab bar with one, each badge a block that counts two
    # new medals.
    Object.class_eval <<-RUBY
      class Window_MenuCommand < Window_Command
        def make_command_list; add_command("Items", :item); end
      end
      class Window_HorzCommand < Window_Command; end
      class Window_MedalTabs < Window_HorzCommand
        def make_command_list; add_command("All", :all); end
      end
      class Scene_Menu < Scene_MenuBase
        def start; super; @command_window = Window_MenuCommand.new(0, 0); @tabs_window = Window_MedalTabs.new(160, 0); end
      end
    RUBY
    $new_medals = 2
    load_mod("Patch/Medals.rb", MEDALS)
    menu = start_scene(Scene_Menu)
    window = ui::Engine::Layer.tops.last.root.engine
    commands = window.find(:mf_window_menu_command)
    inside = window.content_rect
    tree.rects[commands.node] = [inside.x, inside.y, 160, 48]
    2.times { frame }
    tabs = window.find(:mf_window_medal_tabs)
    check("a menu command whose badge a patch gives as a block shows its count in the screen frame",
          commands.inner_surface.bitmap.texts.map { |text| text[2] }.sort, %w(2 Items Medals))
    check("a tab of a command a patch gives a badge as a block shows its count in the screen frame [each tab's text, count]",
          tabs.instance_variable_get(:@header).children.map { |tab| [tab.text, tab.badge] }, [["All", nil], ["New", 2]])
    menu.terminate
    2.times { frame }

    # Warp as the framework's row tunes it, its places in the room of fifteen rows: a world of one
    # place shrinks the game's places to one row, and the question the game opens next still lies
    # framed over them, in the middle, not laid under them.
    Object.class_eval <<-RUBY
      class Window_WarpHelp < Window_Help
        def initialize; super; self.width = 480; self.height = 48; set_text("Please select a location."); end
      end
      class Window_SelectArea < Window_HorzCommand
        def window_width; 480; end
        def window_height; 48; end
        def make_command_list; ["Singularity World", "Angelic Dominion", "Monster Realm", "Merged World"].each { |name| add_command(name, :world) }; end
      end
      class Window_SelectPlace < Window_Selectable
        def initialize; super(0, 96, 480, 384); show_world(30); end
        def item_max; @count; end
        def col_max; 2; end
        def show_world(count); @count = count; self.height = fitting_height([(count + 1) / 2, 15].min); create_contents; refresh; select(0); activate; end
        def draw_item(index); rect = item_rect(index); draw_text(rect.x, rect.y, rect.width, rect.height, "Place \#{index + 1}"); end
      end
      class Window_PopupConfirm < Window_Command
        def initialize; super(103, 189); self.z = 200; self.visible = false; deactivate; end
        def window_width; 434; end
        def window_height; 102; end
        def make_command_list; add_command("Yes", :ok); add_command("No", :cancel); end
      end
      class Scene_Warp < Scene_MenuBase
        def start
          super
          @help_window = Window_WarpHelp.new
          @select_area_window = Window_SelectArea.new(0, 48)
          @select_place_window = Window_SelectPlace.new
          @popup_confirm_window = Window_PopupConfirm.new
        end
      end
    RUBY
    ui.redraw_scene(Scene_Warp, Mod_Framework::GameScreens::SCREENS["Scene_Warp"])
    warp = start_scene(Scene_Warp)
    places = warp.instance_variable_get(:@select_place_window)
    places.show_world(1)
    4.times { frame }
    question = warp.instance_variable_get(:@popup_confirm_window)
    places.deactivate
    question.visible = true
    question.activate
    4.times { frame }
    window = ui::Engine::Layer.tops.last.root.engine
    box = window.find(:mf_window_popup_confirm).parent
    room = tree.nodes[window.find(:mf_window_warp_help).parent.node][:props]["game_places"][2]
    check("a box the game opens over a window whose room height: keeps lies framed over it also once the game makes that window lower, " \
          "as Warp's question after a world of one place [the places' height, framed, their top and height on the game's screen]",
          [places.height, box.is_a?(ui::Engine::Box), room.values_at(1, 3)], [48, true, [96, 384]])
    bar = tree.nodes[window.find(:mf_window_select_area).node][:props]
    check("Warp's bar of worlds asks C# for no fixed width but at least the inside width of the game's window, so it grows to what its tabs need " \
          "[its fixed size, its least size]", bar.values_at("size", "min"), [nil, [456, nil]])
    warp.terminate
    2.times { frame }

    # Skill Erase as the game makes it: the question first and hidden, high above the list of types it
    # makes after it, which is the smaller of the two and lies under the question's first words.
    Object.class_eval <<-RUBY
      module SkillForget
        class Window_SkillCommandF < Window_Command
          def window_width; 160; end
          def window_height; 168; end
          def make_command_list; ["Wing", "Nature", "Breath"].each { |name| add_command(name, :skill) }; end
        end
        class Scene_ForgetSkill < Scene_MenuBase
          def start
            super
            @popup_window = Window_PopupConfirm.new
            @popup_window.z = 500
            @command_window = Window_SkillCommandF.new(0, 72)
          end
        end
      end
    RUBY
    erase_row = Mod_Framework::GameScreens::SCREENS["SkillForget::Scene_ForgetSkill"]
    ui.redraw_scene(SkillForget::Scene_ForgetSkill, erase_row)
    erase = start_scene(SkillForget::Scene_ForgetSkill)
    over = lambda { ui::Engine::ScreenFrame.panes(erase, erase_row).reject { |pane| pane.hidden }.map { |pane| [pane.name, pane.over ? true : false] } }
    before = over.call
    erase.instance_variable_get(:@popup_window).visible = true
    4.times { frame }
    window = ui::Engine::Layer.tops.last.root.engine
    boxed = [:mf_window_popup_confirm, :mf_skill_forget_window_skill_command_f].map { |id| window.find(id).parent.is_a?(ui::Engine::Box) }
    check("Skill Erase's question lies framed over the list of types, which stays part of the window as before it opened " \
          "[the panes and whether each lies over the others: before, while it asks; the question framed, the list framed]",
          [before, over.call, boxed], [[[:command_window, false]], [[:command_window, false], [:popup_window, true]], [true, false]])
    erase.terminate
    2.times { frame }

    # Difficulty's list keeps the number box, which the game opens at the list's Custom cell.
    Object.class_eval <<-RUBY
      class Window_NumberBox < Window_Selectable
        def initialize; super(0, 0, 64, 48); self.visible = false; create_contents; draw_text(0, 0, 40, 24, "02"); end
      end
      class Window_DifficultySetting < Window_Selectable
        def initialize; super(0, 0, 640, 480); @custom_window = Window_NumberBox.new; create_contents; refresh; select(0); activate; end
        def item_max; 8; end
        def draw_item(index); rect = item_rect(index); draw_text(rect.x, rect.y, rect.width, rect.height, "Enemy \#{index + 1}"); end
        def open_custom; @custom_window.x, @custom_window.y = 412, 48; @custom_window.visible = true; end
      end
      class Scene_ParamSetting < Scene_MenuBase
        def start; super; @param_setting_window = Window_DifficultySetting.new; end
      end
    RUBY
    ui.redraw_scene(Scene_ParamSetting, Mod_Framework::GameScreens::SCREENS["Scene_ParamSetting"])
    difficulty = start_scene(Scene_ParamSetting)
    difficulty.instance_variable_get(:@param_setting_window).open_custom
    4.times { frame }
    window = ui::Engine::Layer.tops.last.root.engine
    box = window.find(:mf_window_number_box).parent
    places = tree.nodes[window.find(:mf_window_difficulty_setting).parent.node][:props]["game_places"]
    check("Difficulty's number box lies framed over the middle of its window, not at the cell the game opens it at [framed, its place among the panes]",
          [box.is_a?(ui::Engine::Box), places.last], [true, [288, 216, 64, 48, true]])
    difficulty.terminate
    2.times { frame }

    # Old Look: the game draws its item screen, and nothing records its drawing.
    ui::Engine::SceneViews.send(:pick, false)
    old = start_scene(Scene_Item)
    check("under Old Look the game's item list draws itself and its drawing is not recorded",
          [old.instance_variable_get(:@item_window).instance_variable_get(:@visible), old.instance_variable_get(:@item_window).contents.is_a?(ui::Engine::GameDrawing::Recorder)],
          [true, false])
    # The game hides its list, draws it anew with one item less and shows it again.
    list = old.instance_variable_get(:@item_window)
    list.visible = false
    before = list.contents.texts.size
    $bag.pop
    list.refresh
    hidden = list.contents.texts.size
    list.visible = true
    check("under Old Look a list the game redraws while it hides it draws once the game shows it again [its texts before, while hidden, shown again]",
          [before, hidden, list.contents.texts.size], [60, 0, 58])
    old.terminate
  end
end
