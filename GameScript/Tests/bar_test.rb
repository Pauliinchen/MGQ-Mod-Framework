#----------------------------------------------------------------
#  bar_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Counted the Quests window's button among the Bar's
#                            - Checked that a mod's button takes the place of an addition's by its id, whichever joined first, and gives it back
#      Paulinchen  2026-12-24: Covered the Message log's button, and that a log opened during a message lets no other button or slot through
#      Paulinchen  2026-12-21: Checked that the Bar and the Leader HUD keep the gaps C# counts their sizes with in a look whose spacing
#                              unit is 5 px
#                            - Checked that a frame of the Bar and the Leader HUD where nothing changed makes no object
#                            - Created
#
#----------------------------------------------------------------

# Covers the Bar of UI Additions, additions_bar.rbx, in one player's way: with no mod filling it the
# Bar shows on the map with the ten quickslots, the Quests window's button and the own party, the second
# to fourth character while the Leader HUD shows the lead, the first to third while it is off; a mod
# puts two window buttons on it, each named with its keybind in its tooltip and on its cell, a
# rebound key at once, opened and closed by a press and by its keybind, one press switching to the
# other; a frame where nothing changed makes no object in the Bar, the Leader HUD and what they
# read; its badge? shows the dot, a click on which presses the button, and a window whose on_bar?
# says false leaves the Bar and its cell; the mod's party source of four players puts the own lead
# third, left out while the Leader HUD shows and first while it is off; the Bar row Off hides the
# Bar and gives the keybinds back, so the window's own opener opens it, which the Bar still tells and
# closes; after F12 the Bar forgets the window it opened. The Message log's button comes before the
# mods', its keybind has no key until the player binds one, and it switches as theirs do; opened
# during a message, as Up opens it, the log lets no other button and no slot through. In a look whose spacing unit is 5 px the
# Bar's slots and frames and the Leader HUD keep the gaps in the pixels C# counts their sizes with.
# A mod's button whose id ends in an addition's takes its place and its keybind rests, whichever of the
# two joined first and with the Bar's row off too, until the mod's button goes; with the very same id
# only one part has it.
# How the Bar looks is the in-game suite's; its shapes are C#'s (BarShapesTests).

require "objspace"
require_relative "bar_support"

# A mod that puts two windows on the Bar, each opened by its own keybind, and hands the Bar the
# frontline of a party of four players.
BAR_TEST_MOD = <<-RUBY
  module Bar_Test
    UI = Mod_Framework::UI
    Mod_Framework::Hotkeys.define(:bar_test_notes, :key => "K", :name => "[Bar Test] Notes", :help => "Opens the notes.")
    Mod_Framework::Hotkeys.define(:bar_test_map, :key => "J", :name => "[Bar Test] Map", :help => "Opens the map.")

    class Notes < UI::Component
      hotkey :bar_test_notes
      def self.on_bar?; $notes_on_bar; end
      def self.badge?; $notes_badge; end
      def render; dialog("Notes", id: :bar_test_notes) { text "A note." }; end
    end

    class Map < UI::Component
      hotkey :bar_test_map
      def render; dialog("Map", id: :bar_test_map) { text "A map." }; end
    end

    Mod_Framework::Additions::Bar.button(:bar_test_notes_button, "Notes", 100, Notes, :bar_test_notes)
    Mod_Framework::Additions::Bar.button(:bar_test_map_button, "Map", 101, Map, :bar_test_map)
    Mod_Framework::Additions::Bar.party_source do
      ["Ilias", "Tamamo", "Me", "Alma"].each_with_index.map do |player, place|
        { :key => "\#{player}/0", :player => player, :name => "\#{player}'s lead", :face => ["face", place], :level => 10 + place, :hp => 50, :mp => 25,
          :own_lead => player == "Me" }
      end
    end
  end
RUBY

# An addition's window and a mod's in its place, each with its button and a keybind on P.
STAND_IN = { "Patch/Mod_Framework/Scripts/additions_diary.rbx" => ["Own_Diary", :diary, "Diary"], "Patch/Better_Diary.rb" => ["Better_Diary", :better_diary, "Better Diary"] }

# Loads one of STAND_IN as if from its file.
#
# @param path [String] The file.
def load_diary(path)
  name, id, title = STAND_IN[path]
  Object.__send__(:remove_const, name) if Object.const_defined?(name)
  eval(<<-RUBY, TOPLEVEL_BINDING, path)
    module #{name}
      Mod_Framework::Hotkeys.define(:#{id}, :key => "P", :name => "#{title}", :help => "Opens it.")
      class Diary < Mod_Framework::UI::Component
        hotkey :#{id}
        def self.on_bar?; #{id == :diary ? 'true' : '$better_on_bar'}; end
        def render; dialog("#{title}", id: :#{id}) { text "A page." }; end
      end
      Mod_Framework::Additions::Bar.button(:#{id}_button, "#{title}", 100, Diary, :#{id})
    end
  RUBY
end

# The spacing unit of the look the Bar is shown in last, in pixels, which no built-in look has.
WIDE_SPACING = 5

# The scripts a frame of the Bar where nothing changed makes no object in: the Bar, the Leader HUD
# beside it, the rows they read and the places the framework tells. The party frames and the slots
# read their facts every 15 frames.
STEADY_SCRIPTS = %w[additions.rbx additions_bar.rbx additions_leader_hud.rbx layout.rbx]

# The frames a steady Bar is counted over.
STEADY_FRAMES = 30

# Counts the objects STEADY_SCRIPTS make while a block runs.
#
# @yield The block.
# @return [Integer] The objects.
def steady_objects
  ObjectSpace.trace_object_allocations_clear
  counting = lambda do
    count = 0
    ObjectSpace.each_object { |object| count += 1 if STEADY_SCRIPTS.include?(File.basename(ObjectSpace.allocation_sourcefile(object).to_s)) }
    count
  end
  without_collector(counting) { ObjectSpace.trace_object_allocations { yield } }
end

# Lists the names of the frames the Bar shows, read anew.
#
# @return [Array<String>] Each frame's character.
def frame_names
  Mod_Framework::Additions::PartyFrames.instance_variable_set(:@read_at, nil)
  Mod_Framework::Additions::PartyFrames.frames.map { |frame| frame.name }
end

in_game_folder do
  tree = FakeTree.new
  shapes_asked = []
  fake = bar_dll(tree, shapes_asked)
  fake.answer("quickslots.read") { |_request| Array.new(10) }
  fake.answer("quickslots.look") { |_request| Array.new(10) { [nil, nil, []] } }
  fake.answer("quickslots.gate") { |gates| gates["map_free"] ? (gates["busy"] ? "a wheel or a dialog is open" : nil) : "an event or a message runs" }
  boot_tree(fake, :game => BAR_GAME) do
    ui = Mod_Framework::UI
    bar = Mod_Framework::Additions::Bar
    options = Mod_Framework::Options
    additions = Mod_Framework::Additions
    party = %w[Alice Tamamo Alma Erubetie].each_with_index.map { |name, place| BarActor.new(place + 1, name) }
    $game_party = Struct.new(:leader, :all_members).new(party[0], party)
    $game_system = Struct.new(:menu_disabled).new(false)
    step = open_bar_map
    step.call
    top = lambda { ui::Engine::Layer.tops.find { |each| each.id.to_s == "bar" } }
    props = lambda { tree.nodes[top.call.root.engine.node][:props] }
    drawn = lambda { |kind| tree.nodes.keys.map { |node| ui::Engine::Tree.component(node) }.grep(ui::Engine::DrawnPart).map { |part| part.drawn }.grep(kind) }
    quickslots = Mod_Framework::Additions::Quickslots
    texts = lambda { drawn.call(quickslots::QuickslotFace).map { |face| face.key_label } + drawn.call(quickslots::KeyLabel).map { |label| label.key_name } }
    registered = $registered.find { |request| request[0].to_s.include?("/bar") }
    check("with no mod filling it the Bar shows on the map along the bottom edge, its place kept under UI Additions, " \
          "its shapes asked for the ten slots, the cell of the Quests button and three frames, and the slots' keys 1 to 0 written",
          [props.call.values_at("layout_id", "visible"), shapes_asked.last.values_at("slots", "icons", "frames"), texts.call & %w[1 5 0]],
          [["UI_Additions/bar", true], [10, [22], 3], %w[1 5 0]])
    off = lambda { |row| options.step(bar_row(row), 1) }
    hud_on = frame_names
    off.call(additions::LEADER_HUD_OPTION)
    hud_off = frame_names
    off.call(additions::LEADER_HUD_OPTION)
    check("its frames show the own party's second to fourth while the Leader HUD shows the lead, and the first to third while it is off",
          [hud_on, hud_off], [%w[Tamamo Alma Erubetie], %w[Alice Tamamo Alma]])

    # A mod puts its two windows on the Bar and hands it the frontline of its party.
    $notes_on_bar = true
    load_mod("Patch/Bar_Test.rb", BAR_TEST_MOD)
    3.times { step.call }
    check("the mod's buttons widen the Bar's cells, each named with its keybind, the key written on its cell",
          [shapes_asked.last["icons"], bar.tooltip(Bar_Test::Notes), bar.tooltip(Bar_Test::Map), texts.call & %w[K J]],
          [[22, 29, 22], "Notes (K)", "Map (J)", %w[K J]])
    Mod_Framework::Hotkeys.bind(:bar_test_notes, 0x76)
    Mod_Framework::Hotkeys.unbind(:bar_test_map)
    step.call
    check("a rebound key shows on its cell and in its tooltip at once, and a keybind without a key shows none",
          [texts.call & %w[F7 K J], bar.tooltip(Bar_Test::Notes), bar.tooltip(Bar_Test::Map)], [["F7"], "Notes (F7)", "Map"])
    Mod_Framework::Hotkeys.bind(:bar_test_notes, 0x4B)
    Mod_Framework::Hotkeys.bind(:bar_test_map, 0x4A)
    bar.press(Bar_Test::Notes, "click")
    opened = bar.open_window
    bar.press(Bar_Test::Map, "click")
    switched = [bar.open_window, ui::Engine::Layer.tops.map { |each| each.id.to_s } & %w[bar_test_notes bar_test_map]]
    bar.press(Bar_Test::Map, "click")
    closed = bar.open_window
    $keys = { 0x4B => 3 }
    step.call
    $keys = nil
    step.call
    by_key = bar.open_window
    check("a press opens a window, a press on another switches in one, a press on the open one closes it, and the keybind opens it too",
          [opened, switched, closed, by_key], [Bar_Test::Notes, [Bar_Test::Map, ["bar_test_map"]], nil, Bar_Test::Notes])
    bar.close("the test")
    # The party frames read the mod's frontline only every READ_FRAMES frames, so the count starts after.
    additions::PartyFrames::READ_FRAMES.times { step.call }
    check("#{STEADY_FRAMES} frames of the Bar with its two buttons and of the Leader HUD where nothing changed make no object in their scripts",
          steady_objects { STEADY_FRAMES.times { step.call } }, 0)

    $notes_badge = true
    step.call
    dots = drawn.call(bar::BadgeDot)
    dots.first.pressed
    step.call
    by_dot = bar.open_window
    bar.close("the test")
    $notes_on_bar = false
    $logged = []
    step.call
    bar.press(Bar_Test::Notes, "click")
    step.call
    check("the badge shows its dot, a click on its room presses its button, and a window whose on_bar? says false leaves the Bar, " \
          "its cell gone and a press refused",
          [dots.map { |dot| dot.shown }, by_dot, shapes_asked.last["icons"], bar.open_window, $logged.grep(/\Abar: Notes \(K\) refused/)],
          [[true], Bar_Test::Notes, [22, 22], nil, ["bar: Notes (K) refused by click: not on the Bar now"]])
    $notes_on_bar = true

    hud_on = frame_names
    off.call(additions::LEADER_HUD_OPTION)
    hud_off = frame_names
    off.call(additions::LEADER_HUD_OPTION)
    check("the frames take the party source's frontline: the own lead, third there, left out while the Leader HUD shows and first while it is off",
          [hud_on, hud_off], [["Ilias's lead", "Tamamo's lead", "Alma's lead"], ["Me's lead", "Ilias's lead", "Tamamo's lead"]])

    # Where the game's lines reach the log, its button stands first and has no key until one is bound.
    log = Mod_Framework::MessageLogView
    slot_gates = nil
    fake.answer(log::SAVED_TOPIC) { |_request| [[], nil] }
    fake.answer("quickslots.plan") { |request| slot_gates = request["gates"]; { "act" => "refuse" } }
    Mod_Framework::Speech.instance_variable_set(:@installed, true)
    2.times { step.call }
    unbound = bar.tooltip(log::LogWindow)
    Mod_Framework::Hotkeys.bind(log::HOTKEY, 0x76)
    bar.press(log::LogWindow, "click")
    step.call
    opened = [bar.open_window, tree.nodes.keys.any? { |node| (part = ui::Engine::Tree.component(node)).respond_to?(:text) && part.text == log::EMPTY }]
    bar.press(Bar_Test::Map, "click")
    check("the Message log's button is the Bar's first, without a key until one is bound, opens the log, which says it has no lines, and " \
          "switches to another window [cells, first, tooltip, bound, opened, switched]",
          [shapes_asked.last["icons"].size, bar.entries.first.window, unbound, bar.tooltip(log::LogWindow), opened, bar.open_window],
          [4, log::LogWindow, "Message log", "Message log (F7)", [log::LogWindow, true], Bar_Test::Map])
    bar.close("the test")

    # During a message Up opens the log over it: no other button and no slot gets through.
    $game_message = Struct.new(:visible, :busy?).new(true, true)
    2.times { step.call }
    2.times { log.open_log }
    $logged = []
    bar.press(Bar_Test::Map, "click")
    additions::Quickslots.press(1, false)
    step.call
    tops = ui::Engine::Layer.tops.map { |each| each.id.to_s }
    check("with the log opened during a message, once however often asked, another button is refused with why, a slot is held back, and the log stays " \
          "[open windows, tooltip, the slot's map_free, log]",
          [tops.select { |id| %w[mf_message_log bar_test_map].include?(id) }, bar.tooltip(Bar_Test::Map), slot_gates["map_free"], $logged.grep(/\Abar: Map/)],
          [["mf_message_log"], "Map (J)\nan event or a message runs", false, ["bar: Map (J) refused by click: an event or a message runs"]])
    $game_message = nil
    bar.close("the test")
    step.call

    # The Bar row Off hides the Bar and gives the keybinds back; the window's own opener opens it.
    $logged = []
    off.call(additions::BAR_OPTION)
    step.call
    $keys = { 0x4B => 3 }
    step.call
    $keys = nil
    step.call
    opened_by_key = [ui::Engine::Layer.tops.map { |each| each.id.to_s } & %w[bar_test_notes], bar.open_window]
    bar.close("the test")
    step.call
    check("the Bar row Off hides the Bar and gives its keybinds back, the keybind opens the window by its own opener, and the Bar tells and closes it",
          [props.call["visible"], Mod_Framework::Hotkeys.claimed_by(:bar_test_notes), opened_by_key, ui::Engine::Layer.tops.map { |each| each.id.to_s } & %w[bar_test_notes],
           $logged.grep(/\Abar: (off|bar_test_notes)/)],
          [false, nil, [["bar_test_notes"], Bar_Test::Notes], [], ["bar: off by its row, keybinds given back", "bar: bar_test_notes closed: the test"]])

    # F12 closes every window without telling the Bar, which forgets the window it opened.
    off.call(additions::BAR_OPTION)
    step.call
    bar.press(Bar_Test::Notes, "click")
    ui::Engine::Layer.reset
    Mod_Framework::Run.instance_variable_get(:@resets).each { |tag, block, _log| block.call if %w[input bar quickslots].include?(tag) }
    forgotten = bar.open_window
    bar.press(Bar_Test::Notes, "click")
    check("after F12 the Bar forgets the window it opened, so a press opens it again", [forgotten, bar.open_window], [nil, Bar_Test::Notes])
  end
end

# In a look whose spacing unit is 5 px, the Bar and the Leader HUD keep the gaps C# counts their sizes with.
in_game_folder do
  tree = FakeTree.new
  fake = bar_dll(tree)
  fake.answer("quickslots.read") { |_request| Array.new(10) }
  fake.answer("quickslots.look") { |_request| Array.new(10) { [nil, nil, []] } }
  fake.answer("ui.theme.preset") { |_request| nil }
  fake.answer("ui.theme.pick") { |name| [name, nil] }
  fake.answer("ui.theme.resolve") { |name| Mod_Framework::UI::Engine::Theme::BUILT_INS.first.merge("name" => name, "spacing" => WIDE_SPACING) }
  boot_tree(fake, :game => BAR_GAME) do
    engine = Mod_Framework::UI::Engine
    party = %w[Alice Tamamo Alma Erubetie].each_with_index.map { |name, place| BarActor.new(place + 1, name) }
    $game_party = Struct.new(:leader, :all_members).new(party[0], party)
    $game_system = Object.new
    engine::Theme.apply("Wide", "the test")
    open_bar_map.call
    gap = lambda { |part| part && tree.nodes[part.node][:props]["gap"] }
    by_id = lambda { |id| tree.nodes.keys.map { |node| engine::Tree.component(node) }.find { |part| part.id.to_s == id } }
    stack_gaps = lambda do |part|
      own = part.is_a?(engine::Stack) ? [gap.call(part)] : []
      own + (part.respond_to?(:children) ? part.children.map { |child| stack_gaps.call(child) }.flatten : [])
    end
    hud = engine::Layer.tops.find { |each| each.id.to_s == "lh_leader_hud" }
    check("in a look whose spacing unit is 5 px the Bar shows its slots and frames as far apart as C#'s shapes count them, and the Leader HUD " \
          "its picture, rows and level bars as its step's facts say, its other gaps in units of 5 px [the Bar's, the Leader HUD's gaps]",
          [[gap.call(by_id.call("bar_slots")), gap.call(by_id.call("bar_party"))], stack_gaps.call(hud.root.engine)],
          [[BAR_MEASURES["cell_gap"]] * 2, [WIDE_SPACING, BAR_HUD_FACTS["picture_gap"], BAR_HUD_FACTS["row_gap"], 2 * WIDE_SPACING, BAR_HUD_FACTS["level_gap"]]])
  end
end

# A mod's window in place of an addition's, by its button's id, in both orders of joining.
[STAND_IN.keys, STAND_IN.keys.reverse].each do |order|
  in_game_folder do
    tree = FakeTree.new
    fake = bar_dll(tree)
    fake.answer("quickslots.read") { |_request| Array.new(10) }
    fake.answer("quickslots.look") { |_request| Array.new(10) { [nil, nil, []] } }
    fake.answer("quickslots.gate") { |_gates| nil }
    boot_tree(fake, :game => BAR_GAME) do
      bar = Mod_Framework::Additions::Bar
      $game_party = Struct.new(:leader, :all_members).new(BarActor.new(1, "Alice"), [BarActor.new(1, "Alice")])
      $game_system = Struct.new(:menu_disabled).new(false)
      $better_on_bar = true
      shown = lambda { bar.entries.count { |entry| bar.on_bar?(entry.window) } }
      others = shown.call
      order.each { |path| load_diary(path) }
      step = open_bar_map
      3.times { step.call }
      press_p = lambda do
        $keys = { 0x50 => 3 }
        step.call
        $keys = nil
        step.call
        opened = bar.open_id.to_s
        bar.close("the test")
        step.call
        opened
      end
      seen = lambda { [shown.call - others, bar.tooltip(Own_Diary::Diary), bar.tooltip(Better_Diary::Diary)] }
      taken = [seen.call, press_p.call]
      parts = lambda { bar.instance_variable_get(:@buttons).count { |button| button.component.__send__(:__mount).node.params[:id] == :diary_button } }
      turn_row = lambda { Mod_Framework::Options.step(bar_row(Mod_Framework::Additions::BAR_OPTION), 1) }
      turn_row.call
      step.call
      taken << press_p.call
      turn_row.call
      $better_on_bar = false
      2.times { step.call }
      back = [seen.call, press_p.call]
      check("#{order.map { |path| File.basename(path) }.join(' before ')}: the mod's button shows alone and P opens its window, with the Bar's row off too, and the " \
            "addition's comes back once the mod's goes [buttons, the addition's tooltip, the mod's], P's window, P's with the row off",
            [taken, back], [[[1, "", "Better Diary (P)"], "better_diary", "better_diary"], [[1, "Diary (P)", "Better Diary (P)"], "diary"]])

      bar.button(:diary_button, "Better Diary", 100, Better_Diary::Diary, :better_diary)
      2.times { step.call }
      hidden = [parts.call, press_p.call]
      $better_on_bar = true
      2.times { step.call }
      check("a mod's button of the addition's very id leaves one part of that id while it is hidden and while it shows [parts, P's window]",
            [hidden, [parts.call, press_p.call]], [[1, "diary"], [1, "better_diary"]])
    end
  end
end
