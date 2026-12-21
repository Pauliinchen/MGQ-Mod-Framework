#----------------------------------------------------------------
#  top_left_windows_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-21: Created
#
#----------------------------------------------------------------

# Covers the game's windows at the top left of the map under Old Look, where the game draws them
# itself: the map's name and the medal keep below the boxes of the top left zone, go back to where
# the game put them once none takes room there, and keep right of a box docked along the left edge.

require_relative "game_lists_support"
require_relative "layer_support"

# The game's map name and medal windows, where the game puts them.
TOP_LEFT_GAME = lambda do
  Object.class_eval <<-RUBY
    class Window_MapName < Window_Base; def initialize; super(0, 0, 240, 48); end; end
    class Window_GainMedal < Window_Base; def initialize; super(0, 48, 240, 48); end; end
  RUBY
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => TOP_LEFT_GAME) do
    Mod_Framework::UI::Engine::SceneViews.send(:pick, false)
    name = Window_MapName.new
    medal = Window_GainMedal.new
    places = lambda do
      [name, medal].each(&:update)
      [[name.x, name.y], [medal.x, medal.y]]
    end
    frame

    tree.post("docks", "top_left" => 60)
    frame
    below = places.call
    tree.post("docks", "top_left" => 0)
    frame
    back = places.call
    tree.post("free", [66, 0, 574, 480])
    frame
    beside = places.call
    check("under Old Look the map's name and the medal keep below the top left boxes, go back once none shows there, and keep right of a box docked at the left " \
          "[below, back, beside]",
          [below, back, beside], [[[0, 64], [0, 112]], [[0, 0], [0, 48]], [[66, 0], [66, 48]]])
  end
end
