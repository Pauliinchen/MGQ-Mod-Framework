#----------------------------------------------------------------
#  options_list_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Opened the online keybind by O, as the Quests window of UI Additions has L
#                            - Checked that Default of Interface Positions asks first and puts the boxes back only on Yes
#      Paulinchen  2026-12-24: Named a mod's group Hotkeys, which its heading and the refusal of a key show as Keybinds
#      Paulinchen  2026-12-08: Checked that the list of a row with list: true opens under its value with every value whole in the game's font
#      Paulinchen  2026-12-02: Checked that a row with list: true shows its value with a small down arrow
#                            - Checked that a row with list: true changes only through its list
#      Paulinchen  2026-11-15: Expected a mod's rows in their order without the Hotkeys caption
#      Paulinchen  2026-11-14: Expected the layout in the logged refusal
#      Paulinchen  2026-11-10: Checked that Interface Positions says Moved once a box moved after Default
#      Paulinchen  2026-11-07: Expected the hotkey rows last under the Hotkeys caption
#                            - Added the options list without the removed builder
#      Paulinchen  2026-11-06: Checked that the rows ask for the room of all of them and give back what their window lacks
#                            - Called the engine's classes by their names under UI::Engine
#      Paulinchen  2026-11-05: Named the hotkey that has a refused key as the step 8 spec words it
#                            - Checked that a refused key is logged with its row and owner
#                            - Bound a key row through the wait C#'s tree runs
#      Paulinchen  2026-11-04: Kept a few flows of the Mod Config's rows and checked each outcome on its own
#                            - Rewrote the checks as flow tests of the Mod Config's rows, their values and their key rows
#      Paulinchen  2026-11-01: Bound the sample key rows to L, clear of the framework's Move Mod Down
#      Paulinchen  2026-10-31: Took a bound key named a hotkey
#      Paulinchen  2026-10-30: Covered Left and Right taken only on the rows with a value
#                            - Covered rows of a source of its own
#                            - Kept to the mods' rows beside the framework's own
#                            - Created
#
#----------------------------------------------------------------

# Covers options_list.rbx in a booted game against FakeTree: the rows of Options > Mods under a
# heading per mod with the help line, asking for the room of every row; a value stepped, a button
# row, a key row that refuses taken keys, binds a free one and keeps its key on Esc, and a value a mod
# changed elsewhere; a row with list: true, its value marked with a small down arrow, which Left and
# Right leave and only its list changes, the list opening under the value with every value whole in
# the game's font.

require_relative "tree_support"

$sounds = []

# Windows' codes of the keys the test presses.
ENTER = 0x0D
ESCAPE = 0x1B
KEY_T = 0x54
KEY_O = 0x4F

# The game's options with a few mods' rows in Options > Mods.
GAME = lambda do
  Object.send(:remove_const, :NWConst) if Object.const_defined?(:NWConst)
  Object.class_eval("module NWConst; module Config; CONTENTS = [{ :key => :return }]; DATA = {}; DATA_TEXT = {}; DEFAULT = {}; MOD_CONTENTS = [{ :key => :return }]; end; end")
end

# Answers the DLL's topics of the rows as C# does for these names and keys.
#
# @param fake [FakeBridge] The DLL's side.
# @return [FakeBridge] It.
def with_options_topics(fake)
  fake.answer("options.groups") do |names|
    groups = []
    current = "Global"
    names.each_with_index do |name, place|
      current = name =~ /\A\[([^\]]+)\]\s*/ ? $1 : (name =~ /\A(\s|->)/ ? current : "Global")
      group = groups.find { |each| each[0] == current } || (groups << [current, []]).last
      group[1] << [place, name.sub(/\A\[[^\]]+\]\s*/, "")]
    end
    groups
  end
  fake.answer("keys.names") { |codes| codes.map { |code| { ENTER => "Enter", ESCAPE => "Esc", KEY_T => "T", KEY_O => "O" }[code] || "F5" } }
  fake.answer("keys.bindable") { |_request| [ENTER, ESCAPE, KEY_T, KEY_O] }
  fake.answer("keys.judge") { |code| { ENTER => "game", ESCAPE => "keep" }[code] || "bind" }
  fake
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(with_options_topics(tree_dll(tree)), :game => GAME) do
    ui = Mod_Framework::UI
    config = NWConst::Config
    $game_system = Struct.new(:conf, :window_tone).new({}, Tone.new)
    changes = []
    $chat_key = 0x74
    config::DATA[:mod_cap] = [1, 0]
    config::DATA_TEXT[:mod_cap] = { 1 => { :name => "On", :help => "Caps the level." }, 0 => { :name => "Off", :help => "No cap." } }
    config::DEFAULT[:mod_cap] = 1
    config::DATA[:mod_speed] = [1, 2]
    config::DEFAULT[:mod_speed] = 1
    menu = config::MOD_CONTENTS
    menu.insert(-2, { :key => :mod_cap, :name => "[Level Cap] Level Cap", :sub => true, :help => "The cap.", :on_change => lambda { |value| changes << value } })
    menu.insert(-2, { :key => :mod_write, :name => "     -> Write Now", :sub => false, :help => "Writes it." })
    menu.insert(-2, { :key => :mod_speed, :name => "[Online Hotkeys] Speed", :sub => true, :help => "How fast." })
    menu.insert(-2, { :key => :mod_chat, :name => "[Online Hotkeys] Chat", :keybind => true, :help => "Opens the chat.",
                      :value => lambda { $chat_key }, :on_change => lambda { |code| $chat_key = code } })
    menu.insert(-2, { :key => :mod_open, :name => "[Online Hotkeys] Open", :keybind => true, :help => "Opens it.", :value => lambda { KEY_O } })
    frame

    # The player opens the mods' rows, steps a value and presses a button row.
    pressed = []
    window = ui::Engine::Window.new(:size => [400, 300])
    options = window.add(ui::Engine::OptionsList.new(:only => lambda { |row| row[:key].to_s.start_with?("mod_") }, :handler => lambda { |key| pressed << key; key == :mod_write }))
    window.open
    frame
    list = options.list
    check("the mods' rows show under a heading per mod in their order with their values", list.rows.map { |row| row[:heading] || [row[:text], row[:value]] },
          ["Level Cap", ["Level Cap", "On"], ["     -> Write Now", nil], "Online Keybinds", ["Speed", "1"], ["Chat", "F5"], ["Open", "O"]])
    props = tree.nodes[list.node][:props]
    check("the rows ask for the room of all seven and give back what the window lacks [height, gives back]", [props["measured"][1], props["shrink"]],
          [7 * props["row_height"], true])
    tree.post("events", [[list.node, "side", 1, 1]])
    frame
    check("Right steps the value into the save", $game_system.conf[:mod_cap], 0)
    tree.post("events", [[list.node, "submit", 2]])
    frame
    check("confirm on a button row has the handler press it", pressed, [:mod_write])

    # The player binds a key row: C#'s tree waits with the other rows' keys taken; a key of the
    # game and a taken one are refused, a free one binds, and once it is let go the wait ends; Esc
    # keeps the key.
    list.index = 5
    tree.post("events", [[list.node, "submit", 5]])
    frame
    Graphics.update
    taken = tree.nodes[list.node][:props]["capture"]
    check("the wait C#'s tree runs, with the keys the other rows have [Open's, Chat's own]", [taken[KEY_O], taken[0x74]], ["[Online Hotkeys] Open", nil])
    refused = logged_lines do
      tree.post("events", [[list.node, "refused", ENTER, "game", nil]])
      frame
    end
    check("a key of the game is refused", options.help.text, "Enter is one of the game's own keys.\r\nPress another key, or Esc to keep F5.")
    check("the refusal is logged with the row, the key and its owner", refused.grep(/key capture/),
          ["key capture: :mod_chat refused Enter in Classic (key code 13): one of the game's keys"])
    tree.post("events", [[list.node, "refused", KEY_O, "hotkey", "[Online Hotkeys] Open"]])
    frame
    check("a key another row has is refused", options.help.text, "O is already the key of [Online Keybinds] Open.\r\nPress another key, or Esc to keep F5.")
    tree.post("events", [[list.node, "captured", KEY_T]])
    frame
    check("a free key binds", [$chat_key, list.row_at(5)[:value]], [KEY_T, "T"])
    tree.post("events", [[list.node, "released"]])
    frame
    Graphics.update
    check("the wait ends once the key is let go", [ui::Engine::OptionsList.waiting?, tree.nodes[list.node][:props]["capture"]], [false, nil])
    tree.post("events", [[list.node, "submit", 5]])
    frame
    tree.post("events", [[list.node, "kept", ESCAPE, "key"], [list.node, "released"]])
    frame
    check("Esc keeps the key", [$chat_key, list.row_at(5)[:value], ui::Engine::OptionsList.waiting?], [KEY_T, "T", false])
    window.close

    # The player picks Default in Interface Positions and answers No, then Yes, then moves a box with
    # Alt while the row shows; it showed Default until another row changed.
    layout = ui::Engine::Layout
    layout.register(:notes_box, "Notes box")
    layout.take_event("store" => { "notes_box" => "5,5,300,120" })
    positions = ui::Engine::Window.new(:size => [400, 100])
    row = positions.add(ui::Engine::OptionsList.new(:headings => false, :only => lambda { |each| each[:key] == layout::OPTION })).list
    positions.open
    frame
    asked = [false, true].map do |yes|
      tree.post("events", [[row.node, "side", 0, 1]])
      frame
      open = ui::Engine::Confirm.open?
      moved = layout.moved?(:notes_box)
      answer(yes)
      [open, moved, layout.moved?(:notes_box)]
    end
    check("Default of Interface Positions asks and puts the boxes back only on Yes [asks, moved while it asks, moved after]",
          asked, [[true, true, true], [true, true, false]])
    ui::Engine::OptionsList::VALUES_EVERY.times { frame }
    after_default = row.row_at(0)[:value]
    layout.take_event("store" => { "notes_box" => "40,40,300,120" })
    ui::Engine::OptionsList::VALUES_EVERY.times { frame }
    check("Interface Positions says Moved once a box moved after Default [after Default, after the move]", [after_default, row.row_at(0)[:value]], ["Default", "Moved"])
    positions.close

    # A row picked from its list alone, as Resolution: Right leaves it, its list changes it.
    $size = "640x480"
    Mod_Framework::Options.keep(:mod_size, "[Online] Size", "The window's size.", lambda { ["640x480", "1024x768"] }, lambda { $size },
                                lambda { |value| $size = value }, :list => true)
    def Font.default_size; 24; end
    sizes_page = Class.new(ui::Component) do
      def render
        window nil, id: :mod_sizes_window, theme: :game, width: 400 do
          options_list rows: -> { Mod_Framework::Options.rows.select { |each| each[:key] == :mod_size } }, headings: false, id: :mod_sizes
        end
      end
    end
    sizes = ui.open(sizes_page)
    frame
    size_row = ui::Engine::Placement.find("#mod_sizes").list
    size_row.game_rows = { :height => 24, :box => [0, 360], :text => 4, :value => 200, :font => 24, :width => 360 }
    tree.rects[size_row.node] = [20, 40, 360, 24]
    frame
    tree.post("events", [[size_row.node, "side", 0, 1]])
    frame
    stepped = [$size, size_row.row_at(0).values_at(:value, :right), tree.nodes[size_row.node][:props]["value_rows"]]
    tree.post("events", [[size_row.node, "submit", 0]])
    frame
    menu = ui::Engine::Tree.roots.last
    picks = menu.children.find { |child| child.is_a?(ui::Engine::List) }
    value = size_row.value_box(0)
    room = menu.width - 2 * ui::Engine::Window::PADDING - ui::Engine::Canvas::OUTLINE_ROOM - 2 * ui::Engine::List::GAME_INSET
    check("the list of a row with list: true, drawn as the game's rows, opens under the value column, at least as wide as it, its widest value whole " \
          "in the game's font [its top left, the value's left, as wide as the value, room for 1024x768 at 12 px a letter]",
          [menu.at, value.x, menu.width >= value.width, room >= 8 * 12], [[220, 64], 220, true, true])
    tree.post("events", [[picks.node, "change", 1], [picks.node, "submit", 1]])
    frame
    Graphics.update
    check("a row with list: true shows its value with a small down arrow in place of the arrows, Right leaves it, and only a pick from the list confirm opens changes it " \
          "[after Right: value, arrows and shown, rows with arrows; after the pick]",
          [stepped, $size], [["640x480", [nil, "640x480 ▾"], []], "1024x768"])
    sizes.close
  end
end
