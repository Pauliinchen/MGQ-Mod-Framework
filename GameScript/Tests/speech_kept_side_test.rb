#----------------------------------------------------------------
#  speech_kept_side_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-23: Created
#
#----------------------------------------------------------------

# Covers how the pages of one message of the game keep their place in a booted game against
# FakeTree, as Speech Bubbles draws them (game_speech.rbx): the next page of a message takes the
# side of its speaker the bubble of its first page took, or the half of the screen its plate took,
# though C# would pick another, and the next message picks afresh; C#'s answers are faked, the
# framework's hand-off from page to page is not.

require_relative "speech_support"
require_relative "character_support"

# The game's map, its party and their characters as far as Speech Bubbles reads them, and the
# game's message open, as the game opens it to show a page.
SPEECH_MAP = lambda do
  SPEECH_GAME.call
  %w[Scene_Map Game_Event].each { |name| Object.send(:remove_const, name) if Object.const_defined?(name) }
  Object.class_eval <<-RUBY
    class Scene_Map < CharacterScene; def start; end; end
    class Window_Message
      attr_accessor :viewport, :active, :pause, :arrows_visible, :ox, :oy
      alias_method :closed_initialize, :initialize
      def initialize
        closed_initialize
        @openness, @visible, @opacity, @contents_opacity, @active, @pause, @arrows_visible, @ox, @oy = 255, true, 255, 255, false, false, true, 0, 0
      end
    end
    class Game_Interpreter; def event_id; 0; end; end
    class Game_Message; attr_accessor :face_index, :face_hue; end
    class Game_Event < FakeCharacter
      attr_reader :id
      def initialize(id, screen_x, screen_y); super(screen_x, screen_y); @id = id; end
      def character_name; "Slime"; end
      def character_index; 0; end
      def tile_id; 0; end
    end
  RUBY
end

# A party member: its name.
Member = Struct.new(:name)

# The game's player: a character with the party's followers, none of whom shows.
class SpeechPlayer < FakeCharacter
  # Tells the followers.
  #
  # @return [Array] None.
  def followers
    []
  end

  # Tells its sheet.
  #
  # @return [String] The sheet.
  def character_name
    "Hero"
  end
end

in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  speaker = {}
  plate_side = "left"
  least = 0
  boot_tree(fake, :game => SPEECH_MAP) do
    speech = Mod_Framework::Speech
    ui = Mod_Framework::UI
    fake.answer(speech::SPEAKER_TOPIC) { |_request| speaker }
    fake.answer(speech::PLATE_SIDE_TOPIC) { |_request| plate_side }
    fake.answer(ui::Engine::Root::LEAST_COVERING_TOPIC) { |(boxes, _figures)| least == :last ? boxes.size - 1 : least }
    speech.instance_variable_set(:@on, true)
    slime = Game_Event.new(1, 320, 240)
    $game_player = SpeechPlayer.new(100, 400)
    leader = Member.new("Luka")
    $game_party = Struct.new(:members, :all_members, :leader, :in_battle).new([leader, Member.new("Alice")], [leader], leader, false)
    $game_map = Struct.new(:map_id, :events, :interpreter, :screen).new(1, { 1 => slime }, Game_Interpreter.new, Struct.new(:pictures).new([]))
    $game_message = Game_Message.new
    $game_message.background = 0
    $game_message.face_name = ""
    $game_message.clear
    $scene_now = Scene_Map.new([slime, $game_player])
    message = Window_Message.new
    frame
    page = lambda do |text|
      message.new_page(text, {})
      3.times { frame }
    end
    shown = lambda { ui::Engine::Layer.tops.find { |each| each.id.to_s == "mf_message" }.root.engine }
    bubble_side = lambda { shown.call.send(:followed_side) }

    # A slime on the map speaks from a bubble beside her on the side C# picks: its first place, the
    # right, then its last, below, for every page after; the next page of the message keeps the right.
    speaker = { "name" => "Slime Girl", "member" => -1, "event" => 0 }
    page.call("Yay, time to eat.")
    first = bubble_side.call
    least = :last
    page.call("Bunnies are tasty.")
    second = bubble_side.call
    $game_message.clear
    page.call("Hop hop!")
    fresh = bubble_side.call
    check("the next page of a message takes the side its first bubble took, though C# picks another, and the next message picks afresh [first, next page, next message]",
          [first, second, fresh], [:right, :right, :below])

    # A companion not on the map speaks from a plate in the half C# picks: the left, then the right
    # for every page after; the next page of the message keeps the left half.
    plate_half = lambda do
      rect = shown.call.rect
      rect.x + rect.width / 2 < Graphics.width / 2 ? :left : :right
    end
    $game_message.clear
    speaker = { "name" => "Alice", "member" => 1, "event" => -1 }
    page.call("Luka, over here.")
    first = plate_half.call
    plate_side = "right"
    page.call("The slimes are weak.")
    second = plate_half.call
    $game_message.clear
    page.call("Let us go.")
    fresh = plate_half.call
    check("the next page of a message keeps the half its first plate stood in, though C# picks the other, and the next message picks afresh [first, next page, next message]",
          [first, second, fresh], [:left, :left, :right])
  end
end
