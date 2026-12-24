#----------------------------------------------------------------
#  speech_speaker_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Covered the Message log a save brings back
#      Paulinchen  2026-12-23: Covered how many Show Texts there are where a line is written
#                            - Created
#
#----------------------------------------------------------------

# Covers what Speech Bubbles (game_speech.rbx) asks C# about a line's speaker in a booted game
# against FakeTree: a line an event says after it moved the party to another map still names the
# page it is written on, and an event of the new map with the same id does not run it; and in a
# game without a name box, as the untranslated one, a message's first row is its name label, left
# out of the text of its bubble and its log. C#'s answers are faked, the scripts' questions are not.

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

# The game's map, which moves to another map with its own events while its interpreter runs on.
SPEAKER_MAP = lambda do
  SPEECH_MAP.call
  Object.class_eval <<-RUBY
    class Game_Map
      attr_reader :map_id, :events, :interpreter, :screen
      def initialize(maps); @maps, @interpreter, @screen = maps, Game_Interpreter.new, Struct.new(:pictures).new([]); end
      def setup(map_id); @map_id, @events = map_id, @maps[map_id]; end
      def display_name; "Iliasville"; end
    end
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
    $game_player = SpeechPlayer.new(100, 400)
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
    say = lambda do |index, text|
      interpreter = $game_map.interpreter
      interpreter.instance_variable_set(:@index, index)
      $game_message.clear
      $game_message.add(text)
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
  end
end
