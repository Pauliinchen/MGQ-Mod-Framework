#----------------------------------------------------------------
#  quests_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Created
#
#----------------------------------------------------------------

# Covers the Quests window of UI Additions, additions_quests.rbx, in one player's way: L opens it with
# the main quest in its head and pane and the other quests in two groups, a quest picked shows its
# texts beside its companion, by the map sprite or, with the Quest Portraits row on Faces, by the face;
# its row off takes its button, and L does nothing. The event lists go to C# once, as a game starts, in
# as many rounds as C# misses some, again once the game holds other common events, and neither lists nor
# values go over while an event runs or in a fight. A new game, a load and a reading that fails empty the
# page until the next reading. A mod's Quests button takes the place of its own. What the quests
# say is C#'s (QuestsTests); the Bar's rule is bar_test.rb's.

require_relative "bar_support"

# An event's command.
QuestCommand = Struct.new(:code, :parameters, :indent)

# What holds a list of commands: a common event or an event's page.
QuestList = Struct.new(:list)

# A database character, whom the avatars show.
QuestActor = Struct.new(:id, :name, :face_name, :face_index, :character_name, :character_index)

# Makes common events 108 and 131, which show a message and play a sound.
#
# @return [Array<QuestList>] The common events by their ids.
def quest_commons
  commons = []
  [108, 131].each { |id| commons[id] = QuestList.new([QuestCommand.new(101, ["", 0], 0), QuestCommand.new(250, [:sound], 0), QuestCommand.new(401, ["Line #{id}"], 0)]) }
  commons
end

# A quest as C# tells it.
#
# @param name [String] Its name.
# @param speaker [String] Who tells it.
# @param portrait [Boolean] Whether the speaker's picture stands beside it.
# @return [Hash] The quest.
def told_quest(name, speaker, portrait = false)
  { "title" => "#{name} - #{speaker}", "label" => portrait ? speaker : "1.", "first" => "#{name} begins.", "speaker" => speaker, "texts" => ["#{name} begins.", "#{name} goes on."],
    "portrait" => portrait }
end

in_game_folder do
  tree = FakeTree.new
  fake = bar_dll(tree)
  fake.answer("quickslots.read") { |_request| Array.new(10) }
  fake.answer("quickslots.look") { |_request| Array.new(10) { [nil, nil, []] } }
  fake.answer("quickslots.gate") { |gates| gates["map_free"] ? nil : "an event or a message runs" }
  handed = []
  asks = { "codes" => [101, 401], "commons" => [], "board" => nil, "requests" => true, "switches" => [7, 8], "variables" => [3, 4], "party" => [1, 9], "items" => [5, 6] }
  fake.answer("quests.lists") do |request|
    handed << request
    next asks.merge("commons" => [108], "board" => [228, 37]) if request["anew"]

    request["board"] ? asks.merge("commons" => [131]) : asks
  end
  read = []
  main = told_quest("Main", "Amira")
  groups = [{ "key" => "side", "title" => "Side quests", "none" => "None right now.", "quests" => [] },
            { "key" => "companion", "title" => "Companion quests", "none" => "None right now.", "quests" => [told_quest("Request", "Alma", true)] }]
  breaks = false
  fake.answer("quests.read") do |request|
    raise "the walk broke" if breaks

    read << request
    { "main" => main, "title" => "Main quest", "text" => main["first"], "groups" => groups }
  end
  game = lambda do
    BAR_GAME.call
    DataManager.define_singleton_method(:setup_new_game) {}
    DataManager.define_singleton_method(:extract_save_contents) { |_contents| }
  end
  boot_tree(fake, :game => game) do
    ui = Mod_Framework::UI
    additions = Mod_Framework::Additions
    quests = additions::Quests
    party = [BarActor.new(1, "Alice")]
    items = [5]
    $game_party = Struct.new(:leader, :all_members).new(party[0], party)
    $game_party.define_singleton_method(:has_item?) { |item| items.include?(item.id) }
    $game_system = Struct.new(:menu_disabled).new(false)
    $game_switches = { 7 => true }
    $game_variables = { 3 => 12, 4 => "text" }
    $data_items = Array.new(7) { |id| Struct.new(:id).new(id) }
    $data_actors = []
    $data_actors[540] = QuestActor.new(540, "Amira", "amira_fc", 0, "amira_cip", 0)
    $data_actors[20] = QuestActor.new(20, "Alma", "alma_fc", 0, "alma_cip", 0)
    $data_common_events = quest_commons
    board = Struct.new(:events).new({ 37 => Struct.new(:pages).new([quest_commons[108]]) })
    files = []
    Object.__send__(:define_method, :load_data) { |file| files << file; board }
    DataManager.define_singleton_method(:map_file_name) { |id| "Data/Map#{id}.rvdata2" }
    Cache.define_singleton_method(:character) { |_name| Bitmap.new(96, 128) }
    step = open_bar_map
    2.times { step.call }
    press = lambda do |key|
      $keys = { key => 3 }
      step.call
      $keys = nil
      2.times { step.call }
    end
    view = lambda { ui::Engine::Tree.roots.map { |root| root.find(quests::PAGE_ID) }.compact.last }
    parts = lambda { |part| [part] + (part.respond_to?(:children) ? part.children.map { |child| parts.call(child) }.flatten : []) }
    texts = lambda { |part| parts.call(part).select { |each| each.is_a?(ui::Engine::Label) }.map { |each| each.text } }
    pictures = lambda { |part| parts.call(part).select { |each| each.is_a?(ui::Engine::Avatar) }.map { |each| [each.actor.name, each.image] } }
    head = lambda { view.call.instance_variable_get(:@head) }

    before = [handed.size, read.size]
    DataManager.setup_new_game
    started = [handed.size, read.size]
    press.call(0x4C)
    list = [[101, ["", 0], 0], [401, ["Line 108"], 0]]
    check("a new game hands C# what it misses round by round, only the commands it walks, the board from its map's file, and L opens the window without handing over again",
          [before, started, handed, files], [[0, 0], [3, 0], [{ "anew" => true }, { "commons" => { 108 => list }, "board" => [list] }, { "commons" => { 131 => [list[0], [401, ["Line 131"], 0]] } }], ["Data/Map228.rvdata2"]])
    check("the values go over in one call, each kind in the order C# asked", read,
          [{ "switches" => [true, false], "variables" => [12, nil], "party" => [true, false], "items" => [true, false] }])
    check("the window shows the main quest beside Amira, a group without quests and the companion's request [head, pictures, entries, pane]",
          [texts.call(head.call), pictures.call(head.call), view.call.list.rows.map { |row| [row[:label], row[:text] || row[:heading]] }, texts.call(view.call.pane)],
          [["Main quest", "Main begins."], [["Amira", :sprite]], [[nil, "▾ Side quests (0)"], [nil, "None right now."], [nil, "▾ Companion quests (1)"], ["Alma", "Request begins."]],
           ["Main - Amira", "Main begins.", "Main goes on."]])
    tell(tree, [[view.call.list.node, "change", 3]])
    step.call
    check("the request picked shows its texts beside the companion", [texts.call(view.call.pane), pictures.call(view.call.pane)],
          [["Request - Alma", "Request begins.", "Request goes on."], [["Alma", :sprite]]])
    additions::Bar.close("the test")
    step.call

    Mod_Framework::Options.step(bar_row(additions::PORTRAITS_OPTION), 1)
    press.call(0x4C)
    check("opened again it reads the quests anew without handing the lists over, and Quest Portraits on Faces shows Amira's face",
          [handed.size, read.size, pictures.call(head.call)], [3, 2, [["Amira", :face]]])
    additions::Bar.close("the test")
    step.call

    # The game reads its database anew, such as after F12; then an event runs, then a fight.
    $data_common_events = quest_commons
    waits = [[handed.size, read.size]]
    $game_message = Struct.new(:visible, :busy?).new(true, true)
    (quests::READ_FRAMES + 1).times { step.call }
    quests.page
    waits << [handed.size, read.size]
    $game_message = nil
    map = $scene_now
    $scene_now = Object.new
    quests.page
    waits << [handed.size, read.size]
    $scene_now = map
    quests.page
    waits << [handed.size, read.size]
    check("with other common events the lists go over again, but neither they nor the values while a message shows or in another scene [before, message, scene, map]",
          waits, [[3, 2], [3, 2], [3, 2], [6, 3]])

    # A load of a save, then a reading that fails; the player stands free only later.
    told = lambda { [quests.page["main"] ? true : false, quests.page["groups"].size] }
    $game_message = Struct.new(:visible, :busy?).new(true, true)
    before = told.call
    DataManager.extract_save_contents({})
    pages = [before, told.call]
    $game_message = nil
    pages << told.call
    breaks = true
    $logged = []
    (quests::READ_FRAMES + 1).times { step.call }
    pages << told.call
    step.call
    failed = $logged.grep(/\Aquests: .*failed/i)
    breaks = false
    (quests::READ_FRAMES + 1).times { step.call }
    pages << told.call
    check("a load empties the page until the player stands free, and a reading that fails until the next [main quest, groups]: before, loaded, free, failed, read again",
          [pages, handed.size], [[[true, 2], [false, 0], [true, 2], [false, 0], [true, 2]], 6])
    check("the log tells the failed reading", failed.map { |line| line[/\Aquests: (forgot the quests: the reading failed|reading the quests FAILED)/, 1] },
          ["forgot the quests: the reading failed", "reading the quests FAILED"])

    # The row off, then a mod's Quests window in place of the addition's.
    row = bar_row(additions::QUESTS_OPTION)
    cells = [additions::Bar.icon_cells.size, additions::Bar.on_bar?(quests::QuestsWindow)]
    Mod_Framework::Options.step(row, 1)
    2.times { step.call }
    $logged = []
    press.call(0x4C)
    check("its row off takes the button off the Bar and L does nothing, without a refusal [cells, on the Bar], then [on the Bar, open, log]",
          [row[:name], cells, [additions::Bar.on_bar?(quests::QuestsWindow), additions::Bar.open_window, $logged.grep(/\Abar: /)]], ["[UI Additions] Quests", [1, true], [false, nil, []]])
    Mod_Framework::Options.step(row, 1)
    load_mod("Patch/Party_Quests.rb", <<-RUBY)
      module Party_Quests
        Mod_Framework::Hotkeys.define(:party_quests, :key => "L", :name => "[Party] Quests", :help => "Opens the quests of the party.")
        class QuestsWindow < Mod_Framework::UI::Component
          hotkey :party_quests
          def render; dialog("Quests", id: :party_quests) { text "A quest." }; end
        end
        Mod_Framework::Additions::Bar.button(:party_quests_button, "Quests", 3234, QuestsWindow, :party_quests)
      end
    RUBY
    3.times { step.call }
    press.call(0x4C)
    check("beside a mod's button whose id ends in the addition's one Quests button shows and L opens the mod's window", [additions::Bar.icon_cells.size, additions::Bar.open_window], [1, Party_Quests::QuestsWindow])
  end
end
