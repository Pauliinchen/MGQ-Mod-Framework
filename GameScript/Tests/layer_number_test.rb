#----------------------------------------------------------------
#  layer_number_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Woke the field with the digit C# names
#      Paulinchen  2026-11-18: Covered the number box's field waiting as it opens and a digit typing in place of the number
#                            - Expected the number box's confirm and digits in one entry of its key line
#      Paulinchen  2026-11-07: Asked UI.number without digits:
#      Paulinchen  2026-11-06: Asked UI.number through a numeric field, as the digit field is gone
#                            - Checked that a digit starts typing the coins, kept within the purse by Enter and put back by cancel
#      Paulinchen  2026-11-05: Created
#
#----------------------------------------------------------------

# Covers UI.number of the UI layer (design v2 section 5.3) in a booted game against FakeTree: the
# number box asking how many herbs to buy, its numeric field waiting for confirm or a digit as it
# opens, a digit typing in place of the number with the key line naming the keys of typing, and
# answered with the number kept within its max:, then asked again and taken back by its handle.

require_relative "layer_support"

in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  fake.answer("ui.edit.open") { |_request| 1 }
  fake.answer("ui.edit.close") { |_id| nil }
  fake.answer("ui.edit.set") { |_request| nil }
  fake.answer("ui.edit.view") { |_request| nil }
  fake.answer("ui.edit.type") { |request| { "text" => request["text"], "cursor" => 1, "outcomes" => ["typed"] } }
  boot_tree(fake) do
    ui = Mod_Framework::UI
    frame

    # The number box asks for herbs: at most 20, answered with 20 and the number shown.
    answers = []
    handle = ui.number(5, max: 20, title: "Herbs", note: "The cook sells 20.", ok: "Buy") { |herbs, shown| answers << [herbs, shown] }
    frame
    Graphics.update
    box = ui::Engine::Tree.roots.last
    field = tree.nodes.keys.select { |node| tree.nodes[node][:kind] == "numeric_field" }.max
    buttons = box.children[2].children
    check("the number box [title, note, buttons, open?, id]", [box.title, box.children[1].text, buttons.map { |button| button.text }, handle.open?, handle.id],
          ["Herbs", "The cook sells 20.", ["Buy", "Back"], true, :mf_number])
    digits = ui::Engine::Tree.component(field)
    key_line = lambda { frame; tree.nodes.keys.sort.map { |node| ui::Engine::Tree.component(node) }.grep(ui::Engine::KeyHelp).last.line }
    tell(tree, [[field, "focus"]])
    check("as the box opens [the field types, the key line]", [ui.typing?, key_line.call], [false, "Z or 0-9: Type  X or Numpad 0: Back"])
    tell(tree, [[field, "wake", [0x31, "1"]]])
    check("after 1 [the field types, its text, the key line]", [ui.typing?, digits.editor && digits.editor.text, key_line.call],
          [true, "1", "Z: Buy  Up/Down: Change  Esc: Undo"])
    tell(tree, [[field, "revert"]])
    tell(tree, [[field, "number", 35]])
    tell(tree, [[buttons[0].node, "click"]])
    check("the answer within max: and the number shown, and the box closed", [answers, handle.open?], [[[20, 35]], false])

    # Asked again and taken back by the mod: the block hears nil.
    again = ui.number(3) { |herbs, shown| answers << [herbs, shown] }
    frame
    again.close
    frame
    check("the box taken back by its handle", [answers.last, again.open?], [[nil, 3], false])

    lines = logged_lines { ui.number(1, adornmnet: "G") }
    check("the log line of a wrong param", lines.grep(/UI\.number takes no adornmnet:; did you mean adornment:\?/).size, 1)
  end
end
