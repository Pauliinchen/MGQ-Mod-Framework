#----------------------------------------------------------------
#  speech_translations_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-23: Created
#
#----------------------------------------------------------------

# Covers Speech Bubbles (game_speech.rbx) in the versions of the game it meets, booted against
# FakeTree: a translated game whose talk goes on in Japanese, the name in a message's first row; the
# untranslated game, whose message script never sizes its window anew and wraps no row; and a version
# before 3, whose message lacks what the bubbles change. C#'s answers are faked, the sizing and the
# breaking of the rows are not.

require_relative "speech_support"

# The game's map as far as a line without a running event reads it.
TRANSLATIONS_MAP = lambda do
  SPEECH_MAP.call
  Object.class_eval <<-RUBY
    class Game_Map
      attr_reader :map_id, :events, :interpreter, :screen
      def initialize; @map_id, @events, @interpreter, @screen = 12, {}, Game_Interpreter.new, Struct.new(:pictures).new([]); end
      def display_name; "Iliasville"; end
    end
  RUBY
end

# The untranslated game, which wraps no words.
UNTRANSLATED = lambda do
  TRANSLATIONS_MAP.call
  Object.class_eval <<-RUBY
    class Window_Base
      alias_method :wrapped_process_character, :process_character
      def process_character(c, text, pos); c == " " ? process_normal_character(c, pos) : wrapped_process_character(c, text, pos); end
    end
  RUBY
end

# The name box and the window sizing the translations' message script adds, which loads after the
# framework.
NAME_BOX = lambda do
  Object.class_eval <<-RUBY
    class Window_NameMessage
      attr_reader :shown
      def initialize(message); @message_window = message; end
      def start(name, _position); @shown = name; end
      def force_close; @shown = nil; end
    end
    class Window_Message
      attr_reader :name_window
      alias_method :boxless_new_page, :new_page
      def new_page(text, pos); adjust_message_window_size; boxless_new_page(text, pos); end
      def adjust_message_window_size
        self.height, self.width = window_height, window_width
        create_contents
        update_placement
        start_name_window
      end
      def start_name_window
        @name_window ||= Window_NameMessage.new(self)
        @name_window.start(@name_text, 1) unless @name_text.to_s.empty?
      end
    end
  RUBY
end

# Sets the talk up and hands out what says a line as the game's message does: the name the name box
# code gave, "" for none, and the text; it returns the text left to the window.
#
# @param fake [FakeDll] C#.
# @param logged [Array] Takes each line the Message log gets, [name, text].
# @return [Array] [the message window, what says a line].
def talk(fake, logged)
  speech = Mod_Framework::Speech
  fake.answer(speech::SPEAKER_TOPIC) { |request| { "name" => request["name"], "member" => -1, "event" => -1, "by" => "nobody found" } }
  fake.answer(speech::NAME_ROW_TOPIC) { |text| text =~ /\A【(.+)】\n/ ? [$1, $'] : nil }
  fake.answer(speech::LINE_TOPIC) { |request| logged << [request["name"], request["text"]]; request["text"] }
  fake.answer(speech::HALF_SIDE_TOPIC) { |_request| "left" }
  speech.instance_variable_set(:@on, true)
  $game_player = SpeechPlayer.new(100, 400)
  leader = Member.new("Luka")
  $game_party = Struct.new(:members, :all_members, :leader, :in_battle).new([leader], [leader], leader, false)
  $game_map = Game_Map.new
  $game_message = Game_Message.new
  $game_message.background = 0
  $game_message.face_name = ""
  $scene_now = Scene_Map.new([$game_player])
  message = Window_Message.new
  say = lambda do |name, text|
    $game_message.clear
    $game_message.instance_variable_set(:@mf_story, true)
    message.process_all_text
    message.instance_variable_set(:@name_text, name)
    message.new_page(text, {})
    text
  end
  [message, say]
end

in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  logged = []
  boot_tree(fake, :game => TRANSLATIONS_MAP, :plugins => NAME_BOX) do
    speech = Mod_Framework::Speech
    message, say = talk(fake, logged)

    # A talk whose translation ends in the middle: a named line, one in Japanese with its name as the
    # first row, a sign's text, and with the bubbles off the named line again, in the game's look.
    tree.post("free", [100, 0, 540, 480])
    frame
    lines = [["Slime", "Yay, more food!"], ["", "【ハンス】\nルカ、助かったよ！"], ["", "The door is locked."]].map do |name, text|
      left = say.call(name, text)
      [speech.page_of(message).name, left, message.name_window.shown]
    end
    beside = message.x + message.width / 2
    check("beside a box docked at the left a page stands in the middle of the free room", beside, 370)
    speech.instance_variable_set(:@on, false)
    say.call("Slime", "Yay, more food!")
    check("in a translated game a name comes from the name box, else from the message's first row, which leaves its text; the box shows only in the game's look " \
          "[each line's name, text, name box; the name box with the bubbles off; the log]",
          [lines, message.name_window.shown, logged.first(3)],
          [[["Slime", "Yay, more food!", nil], ["ハンス", "ルカ、助かったよ！", nil], ["", "The door is locked.", nil]], "Slime",
           [["Slime", "Yay, more food!"], ["ハンス", "ルカ、助かったよ！"], ["", "The door is locked."]]])
  end
end

in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  logged = []
  boot_tree(fake, :game => UNTRANSLATED) do
    speech = Mod_Framework::Speech
    message, say = talk(fake, logged)
    room = 2 * message.standard_padding
    sizes = lambda { [message.width, message.height, message.contents.width, message.contents.height] }

    # The untranslated game's window takes the size of each page, and its own again for a dim
    # message of the same talk and once it closed.
    say.call("", "【ハンス】\nルカ、助かったよ！")
    page = speech.page_of(message)
    bubble = sizes.call
    $game_message.background = 1
    say.call("", "ここは静かだ。")
    dim = sizes.call
    $game_message.background = 0
    say.call("", "【ハンス】\nルカ、助かったよ！")
    message.close_and_wait
    check("the untranslated game's window is as large as its page, and as the game made it for a dim message and once closed [bubble, dim, closed]",
          [bubble, dim, sizes.call], [[page.width + room, page.rows * speech::LINE + room, page.width, page.rows * speech::LINE], [344, 120, 320, 96], [344, 120, 320, 96]])
    check("a short line's bubble is narrower than the narrowest try and one row high [narrower, rows]", [page.width < speech::NARROWEST, page.rows], [true, 1])

    # Beside a box docked at the left the window stands in the middle of the free room.
    tree.post("free", [100, 0, 540, 480])
    frame
    say.call("", "【ハンス】\nルカ、助かったよ！")
    check("beside a docked box the untranslated game's page stands in the middle of the free room", message.x + message.width / 2, 370)
    tree.post("free", [0, 0, 640, 480])
    frame

    # Rows of one letter more than the widest text holds, by what stands at their end.
    full = speech::WIDEST / (speech::FONT / 2)
    row = "あ" * (full - 1)
    ends = ["いう", "い。", "きゃ", "「い」", "\eI[5]い", "い……"]
    broken = ends.map { |last| say.call("", row + last)[(full - 1)..-1] }
    check("a row breaks between two letters, never before a closing mark, a small letter or dots, nor after an opening mark or an icon #{ends.inspect}",
          broken, ["い\nう", "\nい。", "\nきゃ", "\n「い」", "\n\eI[5]い", "\nい……"])
    check("a run of dots, which no row may start with, still breaks where the row is full, and a mod's English row at its space",
          [say.call("", "…" * (full + 2)), say.call("", "#{'a' * (full - 3)} bbbb")], ["#{'…' * full}\n……", "#{'a' * (full - 3)} \nbbbb"])

    # The game moves on from row to row by the higher of the line and the font.
    kinds = [false, true].map do |full_body|
      fake.answer(speech::PICTURE_TOPIC) { |_request| { "full_body" => full_body, "pictured" => full_body } }
      $game_message.clear
      message.process_all_text
      message.new_page("余のこの有様は、なんらかの魔術によるものだ。\n退行魔術か何かで、こんな姿にされたのだ……", place = {})
      [speech.page_of(message).kind, message.contents.height >= 2 * place[:height]]
    end
    check("a text of two rows keeps both on its page, in the box of a line without a name and over the Bar", kinds, [[:box, true], [:full, true]])
    fake.answer(speech::PICTURE_TOPIC) { |_request| nil }

    # A line of five rows once broken pages on after four, and its log keeps the line as it was.
    logged.clear
    long = "あ" * (full * 4) + "い" * 3
    text = say.call("", "【ハンス】\n#{long}")
    first = speech.page_of(message)
    rest = text.split("\n", 5)[4]
    message.new_page(rest, {})
    second = speech.page_of(message)
    check("a line broken into five rows takes two pages of one speaker, and the Message log gets it unbroken [rows, width; rows, name; the log]",
          [[first.rows, first.width >= speech::WIDEST], [second.rows, second.name], logged], [[speech::ROWS, true], [1, "ハンス"], [["ハンス", long]]])
  end
end

in_game_folder do
  boot_tree(tree_dll(FakeTree.new), :game => TRANSLATIONS_MAP) do
    speech = Mod_Framework::Speech
    offered = []
    Mod_Framework::Options.define_singleton_method(:keep) { |key, *_rest| offered << key }
    speech.install
    whole = offered.dup
    offered.clear
    speech::NEEDED.each { |name| Window_Message.send(:undef_method, name) }
    speech.instance_variable_set(:@on, true)
    lines = logged_lines { speech.install }
    check("a version whose message lacks what the bubbles change gets no row, and they are off whatever was kept [rows offered with it, without, on]",
          [whole, offered, speech.on?], [[speech::OPTION], [], false])
    check("the log names what it lacks", lines.grep(/Speech Bubbles is left out/).map { |line| line[/this version.*/] },
          ["this version of the game has no Window_Message#draw_face_hue and no Window_Message#text_auto_reduce?"])
  end
end
