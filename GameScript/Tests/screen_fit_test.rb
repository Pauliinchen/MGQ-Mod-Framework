#----------------------------------------------------------------
#  screen_fit_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-02: Declared every screen the framework draws, of which Item with its target list is the tallest
#      Paulinchen  2026-11-20: Ran Item as on the game's 640x480 screen, its frame at the framework's share
#      Paulinchen  2026-11-19: Took the novel as the scene the framework leaves to the game, as it now draws the Storehouse and the Library
#      Paulinchen  2026-11-18: Covered Item keeping the game's own screen where the scale layer cannot run
#                            - Created
#
#----------------------------------------------------------------

# Covers the scale to fit of the framework's UI in a booted game against FakeTree: every screen the
# framework draws declares its largest window, the tallest Item with its target list, taller than
# the game's 640x480, so at UI Size Large all of the framework's UI draws at the one share that
# holds it whole, at 640x480 as at 1280x960, while Medium already holds it; the game's Item scene runs as on the game's
# 640x480 screen, as the novel does; the target list keeps the game's full height; and a click on
# the item pane picks the row under the pointer. Where the scale layer cannot run, Item,
# taller than 640x480, keeps the game's own screen.

require_relative "scene_views_support"

# The share at which the UI's screen holds Item with its target list, 532 high, whole.
FIT_SHARE = 480 / 532.0

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => lambda { define_game_lists }, :plugins => lambda { define_item_scene; Object.class_eval("class Scene_Novel < Scene_MenuBase; end") }) do
    ui = Mod_Framework::UI
    layer = Mod_Framework::Screen::Layer
    Mod_Framework::GameScreens::SCREENS.each_key do |name|
      *spaces, last = name.split("::")
      space = spaces.inject(Object) { |outer, inner| outer.const_defined?(inner, false) ? outer.const_get(inner, false) : outer.const_set(inner, Module.new) }
      space.const_set(last, Class.new(Scene_MenuBase)) unless space.const_defined?(last, false)
    end
    Mod_Framework::GameScreens.install
    equip_party
    $game_party = FakeMenuParty.new([FakeHero.new(1, "Luka", [nil, nil, nil]), FakeHero.new(2, "Alice", [nil, nil, nil])])
    $bag = (1..30).map { |number| FakeItem.new("Herb #{number}", :icon => 10) }
    $counts = Hash.new(99)
    $used = []
    scale_layer_runs
    frame

    # The shares at 640x480 Large, then at 1280x960 Large and Medium: [the framework's, the game's
    # screens', the UI's screen].
    shares = lambda { [layer.share.round(4), layer.game_share, layer.screen(true)] }
    layer.pick_share(1)
    small_screen = shares.call
    layer.instance_variable_set(:@factor, 2)
    layer.pick_share(1)
    large = shares.call
    layer.pick_share(0.75)
    medium = shares.call
    layer.instance_variable_set(:@factor, 1)
    layer.pick_share(1)
    check("one share for all of the framework's UI holds the tallest screen it declares, Item with its target list, whole at Large, at 640x480 as at 1280x960; Medium holds it already",
          [small_screen, large, medium], [[FIT_SHARE.round(4), 1, [709, 532]], [FIT_SHARE.round(4), 1, [709, 532]], [0.75, 0.75, [853, 640]]])

    # The menu's Item and the novel run as on the game's 640x480 screen.
    scene = Scene_Item.new
    $scene_now = scene
    SceneManager.snapshot_for_background
    drawn = ui::Engine::SceneViews.drawn?(scene)
    novel = Scene_Novel.new
    other = layer.run_scene(novel, ui::Engine::SceneViews.drawn?(novel)) { layer.space_share }
    layer.run_scene(scene, drawn) do
      check("Item runs as on the game's 640x480 screen, as the novel does [Item, Scene_Novel]", [layer.space_share, other], [1, 1])
      scene.start
      scene.post_start
      frame
      items = scene.instance_variable_get(:@item_window)
      scene.instance_variable_get(:@category_window).deactivate
      items.activate
      items.select(0)
      4.times { frame }
      window = ui::Engine::Layer.tops.last.root.engine
      tree.rects[window.find(:mf_window_item_list).node] = [100, 120, 616, 240]
      2.times { frame }

      # A click on the second item, the first row's right column, in the UI's pixels at the
      # framework's share.
      tree.post("over", window.node)
      frame
      mouse_frame(items, [100 + 320, 120 + 5])
      mouse_frame(items, [100 + 320, 120 + 5], LEFT_CLICK)
      check("a click on the item pane picks the row under the pointer at the framework's share", [items.index, $used], [1, ["Herb 2"]])

      # The game picks a target: the target list keeps the game's four full rows.
      tree.post("over", nil)
      actors = scene.instance_variable_get(:@actor_window)
      actors.visible = true
      actors.activate
      4.times { frame }
      targets = window.find(:mf_window_menu_actor)
      check("the target list keeps the game's full height", [targets.visible?, targets.measure[1]], [true, actors.height - 2 * actors.padding])
      scene.terminate
    end

    # Without the scale layer, as on JoiPlay, Item keeps the game's own screen, logged once.
    scale_layer_runs(false)
    tops = ui::Engine::Layer.tops.size
    logged = $logged.size
    plain = 2.times.map do
      game_scene = start_scene(Scene_Item)
      shown = [ui::Engine::SceneViews.drawn?(game_scene), ui::Engine::Layer.tops.size, game_scene.instance_variable_get(:@item_window).instance_variable_get(:@visible)]
      game_scene.terminate
      frame
      shown
    end
    told = $logged.drop(logged).count { |line| line.include?("Scene_Item keeps the game's own screen") }
    check("without the scale layer Item, taller than 640x480, keeps the game's own screen each time, logged once [drawn, windows, items shown]",
          plain + [told], [[false, tops, true], [false, tops, true], 1])
  end
end
