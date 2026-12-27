#----------------------------------------------------------------
#  speech_speaker_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Covered the history a save finds the Message log again by
#                            - Covered the place the Message log notes for a map without a title
#      Paulinchen  2026-12-26: Covered how much of an event's stack following its common events takes
#      Paulinchen  2026-12-24: Covered the lines of an object the player checks, beside the party leader until a speaker says one
#                            - Covered the Message log a save brings back
#      Paulinchen  2026-12-23: Covered how many Show Texts there are where a line is written
#                            - Created
#
#----------------------------------------------------------------

# Covers what Speech Bubbles (game_speech.rbx) asks C# about a line's speaker in a booted game
# against FakeTree: a line an event says after it moved the party to another map still names the
# page it is written on, and an event of the new map with the same id does not run it; and in a
# game without a name box, as the untranslated one, a message's first row is its name label, left
# out of the text of its bubble and its log. An object the player checks by confirm says its lines
# beside the party leader, in a common event it calls and from a script of it too, until a named line
# or another map ends that, while an event that started by itself says them in the box. The Message
# log comes back with a save, empties for a new game and for a save without it, and never costs a
# save. C#'s answers are faked, the scripts' questions are not.

require_relative "speech_support"

# A command of an event's page, and a page with its commands.
SpeakerCommand = Struct.new(:code, :parameters)
SpeakerPage = Struct.new(:list)

# Makes a page whose Show Texts each say one row.
#
# @param rows [Array<String>] The rows.
# @return [SpeakerPage] The page.
def speaker_page(*rows)
  SpeakerPage.new(rows.map { |row| [SpeakerCommand.new(101, ["hans_fc1", 2, 0, 2]), SpeakerCommand.new(401, [row])] }.flatten)
end

# Makes an event of the map on a page.
#
# @param id [Integer] Its id.
# @param page [SpeakerPage] The page.
# @return [Game_Event] The event.
def speaker_event(id, page)
  event = Game_Event.new(id, 320, 240)
  event.instance_variable_set(:@event, Struct.new(:pages).new([page]))
  event.instance_variable_set(:@page, page)
  event
end

# The game's map, which moves to another map with its own events while its interpreter runs on and
# sets up the event a check started; the common event an interpreter calls is the test's.
SPEAKER_MAP = lambda do
  SPEECH_MAP.call
  Object.class_eval <<-RUBY
    class Game_Map
      attr_reader :map_id, :events, :interpreter, :screen
      def initialize(maps); @maps, @interpreter, @screen = maps, Game_Interpreter.new, Struct.new(:pictures).new([]); end
      def setup(map_id); @map_id, @events = map_id, @maps[map_id]; end
      def start(id); @starting = @events[id]; end
      def setup_starting_event; @interpreter.setup(@starting.instance_variable_get(:@page).list, @starting.id); true; end
      def display_name; { 7 => "", 8 => " " }.fetch(@map_id, "Iliasville"); end
    end
    class Game_Interpreter; def command_117; @call.call; end; end
  RUBY
end

in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  asked = []
  logged = []
  boot_tree(fake, :game => SPEAKER_MAP) do
    speech = Mod_Framework::Speech
    engine = Mod_Framework::UI::Engine
    fake.answer(speech::SPEAKER_TOPIC) { |request| asked << request; { "name" => request["name"], "member" => -1, "event" => -1, "by" => "nobody found" } }
    fake.answer(speech::NAME_ROW_TOPIC) { |text| text =~ /\A【(.+)】\n/ ? [$1, $'] : nil }
    fake.answer(speech::LINE_TOPIC) { |request| logged << [request["name"], request["text"]]; request["text"] }
    fake.answer(speech::HALF_SIDE_TOPIC) { |_request| "left" }
    speech.instance_variable_set(:@on, true)
    walk = speaker_page("\\n<Hans>This way!", "\\n<Hans>Here we are.")
    other = speaker_page("\\n<Soldier>Halt!")
    $game_player = Game_Player.new(100, 400)
    leader = Member.new("Luka")
    $game_party = Struct.new(:members, :all_members, :leader, :in_battle).new([leader], [leader], leader, false)
    $game_map = Game_Map.new(12 => { 40 => speaker_event(40, walk) }, 7 => { 40 => speaker_event(40, other) })
    $game_map.setup(12)
    $game_message = Game_Message.new
    $game_message.background = 0
    $game_message.face_name = ""
    $game_message.clear
    $scene_now = Scene_Map.new([$game_player])
    message = Window_Message.new
    # Says a line; a block runs between its text and its page, as the game opens the window between.
    say = lambda do |index, text, &opening|
      interpreter = $game_map.interpreter
      interpreter.instance_variable_set(:@index, index)
      $game_message.clear
      $game_message.add(text)
      opening.call if opening
      message.process_all_text
      message.new_page(text, {})
      3.times { frame }
      asked.last
    end

    # Event 40 of map 12 says its first Show Text there, moves the party to map 7, which has an
    # event 40 too, and says its second; a page run from the start on map 7 is that map's again.
    $game_map.interpreter.setup(walk.list, 40)
    before = say.call(1, "This way!")
    $game_map.setup(7)
    after = say.call(3, "Here we are.")
    $game_map.interpreter.setup(other.list, 40)
    next_page = say.call(1, "Halt!")
    check("a line said after its event moved the party names the page it is written on, and no event of the new map runs it [running, source, Show Text, Show Texts; before, after, the new map's own event]",
          [before, after, next_page].map { |request| request.values_at("running", "source", "text", "texts") },
          [[0, [12, 40, 1, 0], 1, 2], [-1, [12, 40, 1, 0], 2, 2], [0, [7, 40, 1, 0], 1, 1]])
    check("each event goes to C# with its page's Show Text commands and where it stands",
          before["events"], [[40, [[101, ["hans_fc1", 2, 0, 2]], [401, ["\\n<Hans>This way!"]], [101, ["hans_fc1", 2, 0, 2]], [401, ["\\n<Hans>Here we are."]]], "Slime", 0, 0, false, 5, 7]])

    # Once the map's events have ended, a line, such as a parallel event's, has no runner.
    $game_map.interpreter.instance_variable_set(:@fiber, nil)
    ended = say.call(1, "Halt!")
    check("a line said once the map's events have ended has no event that runs it [running, source, Show Text, Show Texts]", ended.values_at("running", "source", "text", "texts"), [-1, [0, 0, 0, 0], 0, 0])

    # The untranslated game: the first row is the name label, for the message's next page too.
    logged.clear
    text = "【ハンス】\nルカ、助かったよ！"
    say.call(1, text)
    label = speech.page_of(message)
    message.new_page("ありがとう。", {})
    check("a message's first row is its speaker's name, left out of its text and its log, for its next page too [name, text left, rows, log, next page's name]",
          [label.name, text, label.rows, logged, speech.page_of(message).name], ["ハンス", "ルカ、助かったよ！", 1, [["ハンス", "ルカ、助かったよ！"]], "ハンス"])

    # A sign the player checks: its lines show beside the party leader with no name and no face, one
    # in a common event it calls too; Hans says one, and the next without a name is in the box. A
    # script at the end of its page adds a text of its own, which is no line of the story.
    sign = speaker_page("Iliasville.", "It is old.", "\\n<Hans>Do not lean on it!", "He walks off.")
    sign.list << SpeakerCommand.new(355, ["$game_message.add('It creaks.')"])
    $game_map = Game_Map.new(12 => { 41 => speaker_event(41, sign) }, 7 => {})
    $game_map.setup(12)
    place = lambda do |index, line, name = "", &opening|
      message.instance_variable_set(:@name_text, name)
      say.call(index, line, &opening)
      page = speech.page_of(message)
      [page.kind, page.character.equal?($game_player), page.name, speech.pin_of(page).nil?]
    end
    beside_leader = [:bubble, true, "", true]
    in_box = [:box, false, "", true]
    $game_map.start(41)
    $game_player.check_action_event
    $logged = []
    $game_message.face_name = "sign_fc1"
    first = place.call(1, "Iliasville.")
    $game_message.face_name = ""
    told = $logged.grep(/\Aspeech: page .*interaction/).size
    called = open = nil
    $game_map.interpreter.instance_variable_set(:@call, lambda do
      open = caller[1, 2].map { |frame| File.basename(Mod_Framework::Logging.frame_parts(frame)[0]) }
      common = Game_Interpreter.new(1)
      common.setup(speaker_page("It is old.").list, 41)
      common.instance_variable_set(:@index, 1)
      called = place.call(3, "It is old.")
    end)
    $game_map.interpreter.command_117
    check("following a common event's call leaves one call of the hooks open on the event's stack, between the game's command and its caller", open, ["hooks.rbx", "speech_speaker_test.rb"])
    named = place.call(5, "Do not lean on it!", "Hans")
    after = place.call(7, "He walks off.")
    check("a sign the player checks speaks beside the party leader without a name and a face, in a common event it calls too, and in the box " \
          "once Hans said a line; the log names the interaction [first, called, Hans's kind, after, log lines]",
          [first, called, named[0], after, told], [beside_leader, beside_leader, :half, in_box, 1])
    $game_player.check_action_event
    again = place.call(1, "Iliasville.")
    story = logged.size
    # The script is the event's last command and waits for nothing, so the event ends before its page.
    scripted = place.call(8, "It creaks.") do
      $game_map.interpreter.instance_variable_set(:@fiber, nil)
      $game_map.interpreter.clear
    end
    scripted_lines = logged.size - story
    $game_player.check_action_event
    leaving = place.call(8, "It creaks.") { $game_map.setup(7) }
    moved = place.call(3, "It is old.")
    $game_map.setup(12)
    $game_map.setup_starting_event
    by_itself = place.call(1, "Iliasville.")
    check("checked again it speaks beside the leader, the text its last script adds too, which the Message log leaves out, but in the box once the map changed, " \
          "and where the event started by itself [checked, script, script's log lines, added before the map changed, moved, by itself]",
          [again, scripted, scripted_lines, leaving, moved, by_itself], [beside_leader, beside_leader, 0, in_box, in_box, in_box])

    # The Message log notes a map by its title, else by its own name in the game's data; a map with
    # neither leaves the place before as it is.
    noted = []
    fake.answer(speech::PLACE_TOPIC) { |name| noted << name; nil }
    $data_mapinfos = { 7 => Struct.new(:name).new("Iliasville Indoors"), 12 => Struct.new(:name).new("Village") }
    [12, 7, 8, 12].each { |map| $game_map.setup(map) }
    check("a map without a title is noted by its own name", noted, ["Iliasville", "Iliasville Indoors", "Iliasville"])
    noted.clear
    DataManager.setup_new_game
    $scene_now.start
    check("the map screen notes the map once a new game has emptied the log", noted, ["Iliasville"])
    $data_mapinfos = nil
    $game_map.setup(7)

    # The Message log goes into a save as its newest rows and, under a key of its own, its history's
    # id and position, read once until a line is logged, and comes back as the save loads; a new
    # game and a save without it start it empty; C# refusing to tell it or to take it back leaves the
    # save and the load whole.
    log = Mod_Framework::MessageLogView
    rows = [["place", "Iliasville"], ["line", "Hans", "", "", 0, "Hello."]]
    listed = 0
    restored = []
    fake.answer(log::SAVED_TOPIC) { |_request| listed += 1; [rows, "ab:12"] }
    fake.answer(log::RESTORE_TOPIC) { |request| restored << request; Array(request).size }
    log.logged
    saves = Array.new(2) { DataManager.make_save_contents }
    party = $game_party
    DataManager.setup_new_game
    DataManager.extract_save_contents(Marshal.load(Marshal.dump(log::SAVE_KEY => saves[1][log::SAVE_KEY], log::HISTORY_KEY => saves[1][log::HISTORY_KEY])))
    DataManager.extract_save_contents(:party => party)
    check("the log is in each save beside the game's own contents, listed once, and a new game, the save and one without a log start it anew [kept, listed, restored]",
          [saves.map { |save| [save[log::SAVE_KEY], save[log::HISTORY_KEY], save[:party].equal?(party)] }, listed, restored],
          [[[rows, "ab:12", true]] * 2, 1, [nil, [rows, "ab:12"], [nil, nil]]])
    restored.clear
    DataManager.extract_save_contents(:party => party, log::SAVE_KEY => [Member.new("Luka")])
    fake.answer(log::SAVED_TOPIC) { |_request| raise "no rows" }
    log.logged
    broken = DataManager.make_save_contents
    check("a log of a class C# refuses loads empty, and a log C# cannot list is saved empty [restored, party loaded, saved]",
          [restored, $game_party.equal?(party), broken], [[nil], true, { :party => party, log::SAVE_KEY => [] }])
  end
end
