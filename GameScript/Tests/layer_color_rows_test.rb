#----------------------------------------------------------------
#  layer_color_rows_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-02: Checked that full rows fit the width of the hive they lie under
#                            - Created
#
#----------------------------------------------------------------

# Covers the Recent and Saved rows of color_picker in a booted game against FakeTree and a fake of
# C#'s rows, through a mod's hive picker: the rows show the colors the settings kept, a hexagon
# settled on goes to C# and its answer to the rows and the settings, + saves the color shown, and a
# click on a recent color picks it again; once the player filled both rows, each with the most colors
# a row holds and Saved with its +, fits the width of the hive; a picker with recent: false shows
# only Saved.

require_relative "layer_support"

GLOW_COLOR = <<-RUBY
  module Glow_Color
    UI = Mod_Framework::UI

    class GlowColorWindow < UI::Component
      state :glow

      def render
        window "Glow color" do
          color_picker "Glow color", bind: :glow, swatches: :hive, sliders: false
          color_picker "Edge color", bind: :glow, swatches: false, recent: false, saved: true
        end
      end
    end
  end
RUBY

# The most colors a row holds, as C# answers it.
MOST = 11

# A hive as C# lays out one of ten rings: the white middle, red and greys, a grey for each color
# that fills a row.
HIVE = { "size" => [18_475, 23_000], "side" => 5000,
         "cells" => [[10_000, 10_000, 0, 1000, -1], [10_000, 1000, 0, 500, -1]] + (1..MOST).map { |grey| [1000 * grey, 20_000, 0, 0, grey * 20] } }

in_game_folder do
  tree = FakeTree.new
  dll = tree_dll(tree)
  asked = []
  rows = [["#112233"], ["#445566"]]
  dll.answer("ui.picker.hive") { |_request| HIVE }
  dll.answer("ui.picker.rows") do |request|
    asked << request
    rows = [([request["use"]] + rows[0]).uniq.first(MOST), rows[1]] if request["use"]
    rows = [rows[0], (rows[1] + [request["save"]]).uniq.last(MOST)] if request["save"]
    rows + [MOST]
  end
  boot_tree(dll) do
    ui = Mod_Framework::UI
    engine = ui::Engine
    Mod_Framework::Settings.store("color_recent", "#112233")
    Mod_Framework::Settings.store("color_saved", "#445566")
    load_mod("Patch/Glow_Color.rb", GLOW_COLOR)
    frame
    ui.open(Glow_Color::GlowColorWindow)
    frame
    Graphics.update
    box = engine::Layer.tops.last.mount.component
    boxes = tree.nodes.keys.sort.map { |node| engine::Tree.component(node) }.select { |part| part.is_a?(engine::SwatchBox) }
    shown = lambda { |part| part.children.map { |row| row.visible ? row.children[1..-1].map { |swatch| swatch.is_a?(engine::SaveSwatch) ? "+" : swatch.hex } : nil } }
    check("the rows as the picker opens [C# asked, the hive picker's rows, the edge picker's rows]",
          [asked.first, shown.call(boxes[0]), shown.call(boxes[1])],
          [{ "restore" => [["#112233"], ["#445566"]] }, [["#112233"], ["#445566", "+"]], [nil, ["#445566", "+"]]])

    # A press on red and its end: red goes to the front of Recent and into the settings.
    plane = nodes_of(tree, "plane").first
    tell(tree, [[plane, "pick", 1], [plane, "done", 1]])
    frame
    check("after red was settled on [asked, Recent shown, the setting]",
          [asked.last, shown.call(boxes[0])[0], Mod_Framework::Settings.setting("color_recent")], [{ "use" => "#FF0000" }, ["#FF0000", "#112233"], "#FF0000,#112233"])

    # + saves the color shown, in both pickers' rows.
    add = boxes[1].children[1].children.last
    tell(tree, [[add.node, "click"]])
    frame
    check("after + [asked, Saved in both pickers]", [asked.last, shown.call(boxes[0])[1], shown.call(boxes[1])[1]],
          [{ "save" => "#FF0000" }, ["#445566", "#FF0000", "+"], ["#445566", "#FF0000", "+"]])

    # A click on the older recent color picks it again.
    older = boxes[0].children[0].children[2]
    tell(tree, [[older.node, "click"]])
    frame
    check("after a click on #112233 [state, asked]", [box.glow, asked.last], ["#112233", { "use" => "#112233" }])

    # The player settles on a grey after another and saves each, until both rows are full: each
    # row, its caption, its squares and the gaps between them, fits the width of the hive above.
    (2..MOST + 1).each do |spot|
      tell(tree, [[plane, "pick", spot], [plane, "done", spot]])
      frame
      tell(tree, [[add.node, "click"]])
      frame
    end
    width = lambda do |row|
      parts = row.children
      parts[0].width + parts[1..-1].map { |part| part.measure[0] }.inject(0, :+) + row.instance_variable_get(:@options)[:gap] * (parts.size - 1)
    end
    hive = engine::Hive.size[0]
    check("the full rows under the hive [colors in Recent, in Saved, Recent fits, Saved with its + fits]",
          [shown.call(boxes[0])[0].size, shown.call(boxes[0])[1].size - 1, width.call(boxes[0].children[0]) <= hive, width.call(boxes[0].children[1]) <= hive],
          [MOST, MOST, true, true])
  end
end
