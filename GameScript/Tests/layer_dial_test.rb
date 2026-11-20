#----------------------------------------------------------------
#  layer_dial_test.rb
#
#  Changelog:
#      Paulinchen  2026-11-20: Drew the second dial with its needle across the ring
#                            - Created
#
#----------------------------------------------------------------

# Covers dial of the UI layer in a booted game against FakeTree, through a mod's facing box: the
# way the party leader faces bound to a state in steps of 90 with its marks, which C#'s tree turns
# by the keys and the pointer and tells each new angle and each ended turn of (the rules themselves
# are TreePointerTests' in C#); the angle the mod sets wrapping in; the value shown by a lambda; a
# disabled dial whose ring alone takes no input; and bad steps and marks logged once, on a dial
# whose needle runs across the ring.

require_relative "layer_support"

FACING_BOX = <<-RUBY
  module Facing_Box
    UI = Mod_Framework::UI

    class FacingWindow < UI::Component
      state :facing, 0
      state :off, false
      state(:told) { [] }
      state(:ended) { [] }

      def render
        window "Facing" do
          dial "Facing", bind: :facing, step: 90, key_step: 90, marks: [[0, "Up"], [90, "Right"], [180, "Down"], [270, "Left"]],
                         show_value: ->(angle) { "\#{angle} of 360" }, disabled: off,
                         on_change: ->(angle) { self.told = told + [angle] }, on_change_end: ->(angle) { self.ended = ended + [angle] }
          dial "Wrong", step: 0, marks: [[0, "N"], "E"], needle: :across
        end
      end
    end
  end
RUBY

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree)) do
    ui = Mod_Framework::UI
    load_mod("Patch/Facing_Box.rb", FACING_BOX)
    frame

    lines = logged_lines do
      ui.open(Facing_Box::FacingWindow)
      frame
      Graphics.update
    end
    box = ui::Engine::Layer.tops.last.mount.component
    facing, wrong = nodes_of(tree, "dial").map { |node| ui::Engine::Tree.component(node) }
    dial = facing.parent
    props = tree.nodes[facing.node][:props]
    check("the dial as it opens [angle, label, value shown, what the tree turns it by]",
          [dial.value, dial.children.first.children.map { |label| label.text }, props.values_at("number", "number_step", "turns")],
          [0, ["Facing", "0 of 360"], [0, 90, [90, 45]]])
    check("a step of 0 and a mark that is no [angle, text], each logged once [step, marks, lines]",
          [tree.nodes[wrong.node][:props]["number_step"], wrong.marks, lines.grep(/dial (step|marks):/).size], [1, [[0, "N"]], 2])

    # The tree tells the angles of a drag past the top, then the turn it ended on: the state and
    # on_change hear each, on_change_end the end once.
    tell(tree, [[facing.node, "number", 270]])
    tell(tree, [[facing.node, "number", 0]])
    tell(tree, [[facing.node, "number", 90], [facing.node, "turned", 90]])
    check("after a drag from 270 past the top to 90 [state, told, ended, value shown]",
          [box.facing, box.told, box.ended, dial.children.first.children.last.text], [90, [270, 0, 90], [90], "90 of 360"])

    # The mod sets an angle past a whole turn and between two steps: it wraps in to the nearest
    # step, the tree gets it and nothing is told; the bad params of the render are not logged again.
    again = logged_lines do
      box.facing = 440
      frame
      Graphics.update
    end
    check("after the mod set 440 [angle, the tree's, told, lines]", [dial.value, tree.nodes[facing.node][:props]["number"], box.told.size, again.grep(/dial/)], [90, 90, 3, []])

    # Turned off, only the ring takes no input; its label stays as on any input.
    box.off = true
    frame
    Graphics.update
    check("turned off [the ring takes input, the label row does]",
          [tree.nodes[facing.node][:props]["enabled"], tree.nodes[dial.node][:props]["enabled"]], [false, true])
  end
end
