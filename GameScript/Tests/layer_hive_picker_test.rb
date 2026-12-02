#----------------------------------------------------------------
#  layer_hive_picker_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-02: Created
#
#----------------------------------------------------------------

# Covers color_picker swatches: :hive of the UI layer in a booted game against FakeTree, through a
# mod's mark color box: the hive goes to C#'s tree as a plane of the hive's shape, a press on a
# hexagon picks its color at once, the arrows move the keys' cursor without picking, confirm picks
# the hexagon under it, and a color the mod sets puts the cursor on its hexagon.

require_relative "layer_support"

MARK_COLOR = <<-RUBY
  module Mark_Color
    UI = Mod_Framework::UI

    class MarkColorWindow < UI::Component
      state :mark
      state(:told) { [] }

      def render
        window "Mark color" do
          color_picker "Mark color", bind: :mark, swatches: :hive, sliders: false, on_change: ->(color) { self.told = told + [color] }
        end
      end
    end
  end
RUBY

# A small hive as C# lays one out: the white middle, red and cyan at full strength, and a grey.
HIVE = { "size" => [3000, 4000], "side" => 5000,
         "cells" => [[10_000, 10_000, 0, 1000, -1], [10_000, 1000, 0, 500, -1], [10_000, 19_000, 180, 500, -1], [10_000, 30_000, 0, -1, 128]] }

in_game_folder do
  tree = FakeTree.new
  dll = tree_dll(tree)
  asked = []
  dll.answer("ui.picker.hive") { |request| asked << request; HIVE }
  boot_tree(dll) do
    ui = Mod_Framework::UI
    load_mod("Patch/Mark_Color.rb", MARK_COLOR)
    frame
    ui.open(Mark_Color::MarkColorWindow)
    frame
    Graphics.update
    box = ui::Engine::Layer.tops.last.mount.component
    plane = nodes_of(tree, "plane").first
    hive = ui::Engine::Tree.component(plane)
    check("the hive in C#'s tree [shape, spot, size at hexagons of 12 pixels, asked rings]",
          [tree.nodes[plane][:props]["plane"], tree.nodes[plane][:props]["number"], tree.nodes[plane][:props]["measured"], asked.first[0]],
          [["hive", 10], -1, [36, 48], 10])

    # A press on the red hexagon picks it at once.
    tell(tree, [[plane, "pick", 1]])
    check("after a press on the red hexagon [state, told]", [box.mark, box.told], ["#FF0000", ["#FF0000"]])

    # The arrows move the keys' cursor onto cyan, which picks nothing until confirm.
    tell(tree, [[plane, "spot", 2]])
    check("after Down onto cyan [state]", box.mark, "#FF0000")
    tell(tree, [[plane, "click"]])
    check("after confirm [state, told]", [box.mark, box.told.last], ["#00FFFF", "#00FFFF"])

    # The mod sets the grey: the keys' cursor stands on its hexagon.
    box.mark = "#808080"
    frame
    Graphics.update
    check("after the mod set the grey [the hive's color, its spot]", [hive.value, tree.nodes[plane][:props]["number"]], ["#808080", 3])
  end
end
