#----------------------------------------------------------------
#  message_notices_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-23: Created
#
#----------------------------------------------------------------

# Covers the messages message_notices.rbx shows as toasts while Speech Bubbles is on, in a booted
# game against FakeTree whose interpreter runs events as the game's does: a chest's items, the same
# locked chest twice, a line of a called common event, and what keeps its box: a mimic, a line with a
# face, a mod's own interpreter, a battle and Speech Bubbles off; and a mod that hears of each notice. C#'s rule is faked by the marks in the texts; the rule itself
# is tested in C# (MessageNoticesTests).

require_relative "speech_support"

# A command of an event.
NoticeCommand = Struct.new(:code, :parameters)

# An item: its name and icon.
NoticeItem = Struct.new(:name, :icon)

# Makes a Show Text of some rows.
#
# @param face [String] Its face file, "" for none.
# @param rows [Array<String>] Its rows.
# @return [Array<NoticeCommand>] The commands.
def notice_text(face, *rows)
  [NoticeCommand.new(101, [face, 0, 0, 2])] + rows.map { |row| NoticeCommand.new(401, [row]) }
end

# The game's interpreter as far as the notices reach into it: it runs a list of commands to its end,
# shows a Show Text through the message, calls common events in an interpreter of their own, and tells
# the items a command gives as the game's base script does. Its wait ends the message at once and
# keeps its text.
NOTICE_GAME = lambda do
  SPEECH_MAP.call
  Object.class_eval <<-RUBY
    class Game_Message
      def initialize; @texts = []; end
      def add(text); @texts << text; end
      def busy?; !@texts.empty?; end
      def end_page; $boxes << @texts.join("|") if busy?; @texts = []; end
    end
    class Game_Map; attr_accessor :map_id; end
    class Game_Interpreter
      def initialize(depth = 0); @depth = depth; clear; end
      def run
        while @list[@index]
          command = @list[@index]
          @params = command.parameters
          name = "command_" + command.code.to_s
          send(name) if respond_to?(name)
          @index += 1
        end
        wait_for_message
      end
      def wait_for_message; $game_message.end_page; end
      def command_101
        wait_for_message
        while @list[@index + 1] && @list[@index + 1].code == 401
          @index += 1
          $game_message.add(@list[@index].parameters[0])
        end
        wait_for_message
      end
      def command_117
        child = Game_Interpreter.new(@depth + 1)
        child.setup($common_events[@params[0]], event_id)
        child.run
      end
      def command_126; @got = @params; item_command_popup_message; end
      def item_command_popup_message
        @got.each { |item| $game_message.add("\\eC[2]\\eI[" + item.icon.to_s + "]" + item.name + "\\eCC obtained!") }
      end
    end
  RUBY
end

in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  toasts = []
  asked = []
  boot_tree(fake, :game => NOTICE_GAME) do
    speech = Mod_Framework::Speech
    notices = Mod_Framework::MessageNotices
    $boxes = []
    fake.answer(notices::NOTICE_TOPIC) do |running|
      asked << running.map { |list, at| [Marshal.load(list).size, at] }
      list, at = running[0]
      commands = Marshal.load(list)
      rows = commands[at + 1..-1].take_while { |command| command.code == 401 }
      [commands[at].code == 126 || rows.any? { |row| row.parameters[0].include?("locked") || row.parameters[0].include?("restored") }, "a reason"]
    end
    fake.answer(notices::TEXT_TOPIC) { |text| [text.gsub(/\eC\[\d+\]|\eI\[\d+\]|\eCC/, "").tr("\n", " "), text[/\eI\[(\d+)\]/, 1] && $1.to_i] }
    queued = 3000
    fake.answer("notices.toast") { |toast| toasts << toast if queued; queued }
    shown = lambda { |kept| Mod_Framework::UI::Engine::Notices.instance_variable_get(:@toasts).values.last(kept).map { |toast| [toast[:text], toast[:icon]] } }

    speech.instance_variable_set(:@on, true)
    $game_party = Struct.new(:in_battle).new(false)
    $game_message = Game_Message.new
    $game_map = Game_Map.new
    $game_map.map_id = 9
    $scene_now = Scene_Map.new([])
    frame
    run = lambda do |list, kind = Game_Interpreter|
      $boxes.clear
      toasts.clear
      asked.clear
      interpreter = kind.new
      interpreter.setup(list, 4)
      interpreter.run
    end

    # A chest with two items and a line of talk after them: both go into toasts, the talk shows at once.
    run.call([NoticeCommand.new(126, [NoticeItem.new("Potion", 192), NoticeItem.new("Herb", 193)])] + notice_text("hans_fc1", "\\n<Hans>Well done!"))
    check("each item of a chest gets a toast of its own with its icon, and only the talk after them shows in the message [toasts, their keys, boxes]",
          [shown.call(2), toasts.map { |toast| toast[2] }, $boxes], [[["Potion obtained!", 192], ["Herb obtained!", 193]], [nil, nil], ["\\n<Hans>Well done!"]])

    # The same locked chest twice: the second toast takes the first one's place, and the event runs on after its rows.
    2.times { run.call(notice_text("", "The chest", "is locked...") + notice_text("hans_fc1", "Too bad.")) }
    first_key = toasts[0][2]
    run.call(notice_text("", "The chest", "is locked..."))
    check("a locked chest pressed again replaces its toast, and the event goes on after its rows [toast, same key, boxes]",
          [shown.call(1), first_key == toasts[0][2] && !first_key.nil?, $boxes], [[["The chest is locked...", nil]], true, []])

    # A heal in a common event: C# hears of the caller too, and of none after the call.
    $common_events = { 24 => notice_text("", "HP and MP restored!") }
    run.call([NoticeCommand.new(121, []), NoticeCommand.new(117, [24])] + notice_text("", "A mimic appears!"))
    check("a common event's line goes to C# with the event that called it, and the line after the call alone [commands and place of each]; the mimic keeps its box",
          [asked, toasts.size, $boxes], [[[[2, 0], [4, 1]], [[4, 2]]], 1, ["A mimic appears!"]])

    # A mod's own interpreter, such as one that replays another player's event, keeps its messages, and
    # a mod hears of each notice of the game's.
    heard = []
    Mod_Framework::Hooks.after(notices.singleton_class, :notice, "Test Mod") { |*notice| heard << notice.first(2) }
    chest = [NoticeCommand.new(126, [NoticeItem.new("Potion", 192)])] + notice_text("", "The chest is locked...")
    run.call(chest, Class.new(Game_Interpreter))
    own = [asked.size, toasts.size, $boxes.dup]
    $common_events = { 24 => chest }
    run.call([NoticeCommand.new(117, [24])], Class.new(Game_Interpreter))
    called = [asked.size, toasts.size, $boxes.dup]
    boxes = ["\eC[2]\eI[192]Potion\eCC obtained!", "The chest is locked..."]
    check("an interpreter of a mod's own class leaves every message to the game, those of a common event it calls too [asked, toasts, boxes]",
          [own, called], [[0, 0, boxes]] * 2)
    run.call(chest)
    check("a mod that hooks after notice hears each one's text and icon", heard, [["Potion obtained!", 192], ["The chest is locked...", nil]])

    # In a battle, with a message that fails to become a toast, and with Speech Bubbles off.
    $game_party.in_battle = true
    run.call(chest)
    battle = [asked.size, toasts.size, $boxes.dup]
    $game_party.in_battle = false
    queued = nil
    run.call(chest)
    failed = [toasts.size, $boxes.dup]
    speech.instance_variable_set(:@on, false)
    run.call(chest)
    off = [asked.size, toasts.size, $boxes.dup]
    check("a battle, a toast that fails and Speech Bubbles off leave every message to the game [asked, toasts, boxes]", [battle, failed, off], [[0, 0, boxes], [0, boxes], [0, 0, boxes]])
  end
end
