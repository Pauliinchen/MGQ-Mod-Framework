#----------------------------------------------------------------
#  speech_kept_side_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-23: Kept the place of a bubble that hangs from its pin, below the speaker stretching left the last
#                            - Kept the half of a companion's bubble in a screen half, which takes the plate's place
#                            - Took the game's map of Speech Bubbles from the support the speech tests share
#                            - Created
#
#----------------------------------------------------------------

# Covers how the pages of one message of the game keep their place in a booted game against
# FakeTree, as Speech Bubbles draws them (game_speech.rbx): the next page of a message takes the
# side of its speaker the bubble of its first page took, or the half of the screen it stood in,
# though C# would pick another, and the next message picks afresh; C#'s answers are faked, the
# framework's hand-off from page to page is not.

require_relative "speech_support"

in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  speaker = {}
  half_side = "left"
  least = 0
  boot_tree(fake, :game => SPEECH_MAP) do
    speech = Mod_Framework::Speech
    ui = Mod_Framework::UI
    fake.answer(speech::SPEAKER_TOPIC) { |_request| speaker }
    fake.answer(speech::HALF_SIDE_TOPIC) { |_request| half_side }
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

    # A slime on the map speaks from a bubble hanging from her pin at the place C# picks: its first
    # place, the right, then its last, below her stretching left, for every page after; the next
    # page of the message, three lines high, keeps the right.
    speaker = { "name" => "Slime Girl", "member" => -1, "event" => 0 }
    page.call("Yay, time to eat.")
    first = bubble_side.call
    least = :last
    page.call("Bunnies are tasty.\nSo are slimes,\nand so are you.")
    second = bubble_side.call
    $game_message.clear
    page.call("Hop hop!")
    fresh = bubble_side.call
    check("the next page of a message takes the side its first bubble took, though C# picks another, and the next message picks afresh [first, next page, next message]",
          [first, second, fresh], [:right, :right, :below_left])

    # A companion not on the map speaks from a bubble in the half C# picks: the left, then the
    # right for every page after; the next page of the message keeps the left half.
    half_of = lambda do
      rect = shown.call.rect
      rect.x + rect.width / 2 < Graphics.width / 2 ? :left : :right
    end
    $game_message.clear
    speaker = { "name" => "Alice", "member" => 1, "event" => -1 }
    page.call("Luka, over here.")
    first = half_of.call
    half_side = "right"
    page.call("The slimes are weak.")
    second = half_of.call
    $game_message.clear
    page.call("Let us go.")
    fresh = half_of.call
    check("the next page of a message keeps the half its first bubble stood in, though C# picks the other, and the next message picks afresh [first, next page, next message]",
          [first, second, fresh], [:left, :left, :right])
  end
end
