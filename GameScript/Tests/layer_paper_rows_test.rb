#----------------------------------------------------------------
#  layer_paper_rows_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Created
#
#----------------------------------------------------------------

# Covers a paper of the UI layer that scrolls more rows than it holds in a booted game against
# FakeTree, through a diary of 50,000 lines with a heading every ten: the paper makes the rows C#
# asks for and no others, keeps those it still needs, tells the rows in sight, goes to a heading by
# Left and Right and follows a diary that grew.

require_relative "layer_support"

DIARY = <<-RUBY
  module Camp_Diary
    UI = Mod_Framework::UI

    class Diary < UI::Component
      state :total, 50_000
      state :sight

      def lines(first, count)
        (first...first + count).map { |number| number % 10 == 0 ? "Day " + (number / 10).to_s : "Line " + number.to_s }
      end

      def render
        window "Diary", width: 600 do
          paper scroll: :vertical, focusable: true, height: 100, id: :diary, row_count: total, rows_from: ->(first, count) { lines(first, count) },
                on_scroll: ->(rows) { self.sight = rows }, on_side: ->(step) { part(:diary).scroll_to_row(sight[:row] + 10 * step) } do |line, number|
            text line, id: :"line_\#{number}"
          end
        end
      end
    end
  end
RUBY

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree)) do
    ui = Mod_Framework::UI
    load_mod("Patch/Camp_Diary.rb", DIARY)
    frame

    ui.open(Camp_Diary::Diary)
    frame
    Graphics.update
    diary = ui::Engine::Layer.tops.last.mount.component
    root = ui::Engine::Tree.roots.last
    box = root.find(:diary)
    texts = lambda { box.children.map { |row| row.children.map { |part| part.text }.join } }
    check("C# learns how many rows there are and that Left and Right go to the paper, which holds none yet",
          [tree.nodes[box.node][:props].values_at("scroll", "row_total", "sides"), box.children.size], [[true, 50_000, true], 0])

    tell(tree, [[box.node, "rows", 20_009, 3]])
    kept = box.children.last
    check("the paper holds the rows C# asked for, with their numbers",
          [texts.call, box.children.map { |row| tree.nodes[row.node][:props]["row_number"] }], [["Line 20009", "Day 2001", "Line 20011"], [20_009, 20_010, 20_011]])

    tell(tree, [[box.node, "rows", 20_011, 2]])
    check("the rows C# asks for next take the place of the others, and one it holds already stays",
          [texts.call, box.children.first.equal?(kept)], [["Line 20011", "Line 20012"], true])

    # The first row starts above the paper's sight, and the second lies in it whole.
    tree.rects[box.node] = [0, 40, 400, 100]
    tree.post("rects", { box.node => tree.rects[box.node] })
    frame
    sight = box.inner_region
    tree.rects[box.children[0].node] = [sight.x, sight.y - 5, 200, 24]
    tree.rects[box.children[1].node] = [sight.x, sight.y + 19, 200, 24]
    tree.post("scroll", { box.node => [2_001_120, 180, 5_000_000] })
    frame
    Graphics.update
    check("on_scroll tells the row at the top and the rows wholly in sight", diary.sight, { :row => 20_011, :first => 20_013, :last => 20_013, :total => 50_000 })

    tell(tree, [[box.node, "side", -1]])
    check("on_side takes Left, and scroll_to_row tells C# the row", tree.nodes[box.node][:props]["scroll_row"], 20_001)

    diary.total = 20_012
    Graphics.update
    check("a diary that lost its last rows shows those there still are", [tree.nodes[box.node][:props]["row_total"], texts.call], [20_012, ["Line 20011"]])
  end
end
