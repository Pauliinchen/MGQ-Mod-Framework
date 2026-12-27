#----------------------------------------------------------------
#  layer_paper_scroll_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-28: Covered the frame of the focus, whole beside a list and none where only the box takes the focus
#      Paulinchen  2026-12-22: Covered the ids of the parts scrolled up past the top that on_scroll tells
#      Paulinchen  2026-11-06: Covered the focus coming onto the box and leaving it, and cancel on it walking back
#      Paulinchen  2026-11-05: Created
#
#----------------------------------------------------------------

# Covers a paper of the UI layer that scrolls its text (design v2 section 5.2) in a booted game
# against FakeTree, through the side of a mod list: the mod's About text in a box the keys stop on,
# which tells the lines in sight as the player scrolls it and when the focus comes onto it and
# leaves it, and sends cancel back to the part the focus came from.

require_relative "layer_support"

MOD_SIDE = <<-RUBY
  module Camp_Side
    UI = Mod_Framework::UI

    class ModSide < UI::Component
      state :mod, "Map Display"
      state :in_sight
      state :reading, false

      def render
        window "Mods", width: 600 do
          stack row: true do
            list ["Map Display", "Level Cap"], bind: :mod, width: 200
            paper scroll: :vertical, focusable: true, height: 100, grow: 1, key: mod, id: :about_box, on_scroll: ->(lines) { self.in_sight = lines },
                  on_enter: -> { self.reading = true }, on_leave: -> { self.reading = false } do
              text "About", id: :about
              text "Shows the map's name for a few seconds after each map change, in the corner the player picks.", wrap: true, id: :description
            end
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
    load_mod("Patch/Camp_Side.rb", MOD_SIDE)
    frame

    ui.open(Camp_Side::ModSide)
    frame
    Graphics.update
    side = ui::Engine::Layer.tops.last.mount.component
    root = ui::Engine::Tree.roots.last
    box = root.find(:about_box)

    # The box scrolls, the keys stop on it, at its ends it keeps the focus, and cancel on it walks
    # back the way the focus came, as from a page.
    check("C# learns a box that scrolls, a key stop that keeps its ends and a way in [scroll, focusable, keep_ends, tab_page]",
          tree.nodes[box.node][:props].values_at("scroll", "focusable", "keep_ends", "tab_page"), [true, true, true, true])

    # The focus coming onto the box and leaving it tells on_enter and on_leave.
    tell(tree, [[box.node, "focus"]])
    entered = side.reading
    tell(tree, [[box.node, "blur"]])
    check("the focus onto the box and off it [reading after focus, after blur]", [entered, side.reading], [true, false])

    # The frame of the focus draws under the picture of what the box scrolls and over it, so no side
    # of it is hidden; where C# tells that only the box takes the focus, none draws. The picture draws
    # anew each time the frame comes or goes.
    drawn = []
    inside = 0
    box.define_singleton_method(:draw_part) { |canvas| inside += 1; super(canvas) }
    box.define_singleton_method(:draw_focus) { |canvas| drawn << canvas.instance_variable_get(:@bitmap); super(canvas) }
    framed = [ui::Engine::Tree::FOCUSED, ui::Engine::Tree::FOCUSED | ui::Engine::Tree::ALONE, ui::Engine::Tree::FOCUSED, 0].map do |bits|
      drawn.clear
      inside = 0
      tree.post("states", box.node => bits)
      frame
      Graphics.update
      [drawn.uniq.size, inside]
    end
    check("the pictures the frame of the focus draws on and how often what the box scrolls draws [beside the list, alone, beside the list again, without the focus]", framed, [[2, 1], [0, 1], [2, 1], [0, 1]])

    # Scrolled down two lines: the heading and the description's first line lie above the box, its
    # next three lines show, and three more lie below it.
    about = root.find(:about)
    description = root.find(:description)
    line = description.lines_and_height[1]
    top = box.inner_region.y
    tree.rects[about.node] = [0, top - 2 * line, 280, line]
    tree.rects[description.node] = [0, top - line, 280, 6 * line]
    tree.post("scroll", { box.node => [2 * line, 3 * line, 7 * line] })
    frame
    Graphics.update
    check("on_scroll tells the lines in sight, how many there are and the parts scrolled up past the top", side.in_sight,
          { :first => 3, :last => 5, :total => 7, :passed => [:about, :description] })
  end
end
