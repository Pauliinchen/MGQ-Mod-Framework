#----------------------------------------------------------------
#  speech_typing_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-23: Took the game's message from speech_support.rb, which the tests of Speech Bubbles share
#                            - Created
#
#----------------------------------------------------------------

# Covers how a speech page of game_speech.rbx types in a booted game against FakeTree: the game's
# message writes a long line letter by letter through its own wait, as its message plugin does, and
# a page drawn as speech types 35 letters a second, each letter fading in over a few frames as the
# framework draws the window (game_drawing.rbx); confirm shows the rest of the page at once and
# whole, the held message skip writes it at once, and without a speech page the game types at its
# own pace of a letter a frame with nothing fading.

require_relative "speech_support"

# The line the message writes, longer than the frames a test runs.
LINE = "The bunny slimes are weaker than humans, so pushing back a little keeps anything major from happening, " \
       "and nobody in the village needs to be afraid of them."

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => SPEECH_GAME) do
    drawing = Mod_Framework::UI::Engine::GameDrawing
    message = Window_Message.new
    drawing.followed(message)
    written = lambda { drawing.ops(message).map { |op| op[5] }.join }
    drawn = lambda do
      canvas = SpeechCanvas.new
      drawing.draw_ops(canvas, drawing.ops(message), 0, 0)
      canvas.drawn
    end
    run = lambda do |frames, pressed = []|
      frames.times do
        frame(pressed)
        message.update
      end
    end
    seen = lambda { |pieces| pieces.map { |text, span, alpha| alpha ? alpha : (span ? :whole_part : :whole) } }

    # A page drawn as speech: the line types 35 letters a second, the newest letters fading in, the
    # newest the faintest, the older ones whole.
    message.instance_variable_set(:@mf_speech, Mod_Framework::Speech::Page.new(:bubble, "Luka"))
    message.write(LINE)
    run.call(60)
    pieces = drawn.call
    fading = pieces.map { |_text, _span, alpha| alpha }.compact
    check("a speech page types 35 letters a second [letters after 60 frames]", written.call.size, 35)
    check("its newest letters fade in, the newest the faintest, the letters before them drawn whole [first piece, two to four letters fading, newest the faintest, newest at most a third]",
          [seen.call(pieces).first, fading.size.between?(2, 4), fading == fading.sort.reverse && fading.uniq.size == fading.size, fading.last <= 85], [:whole_part, true, true, true])
    check("each letter fading is copied from the one text, in its own columns, side by side [texts drawn, columns]",
          [pieces.map { |text, _span, _alpha| text }.uniq, pieces.each_cons(2).all? { |one, other| one[1][1] == other[1][0] }], [[written.call], true])

    # The letters keep coming; with typing stopped the last of them is whole a few frames later.
    run.call(60)
    check("the pace holds without drifting [letters after 120 frames]", written.call.size, 70)
    message.instance_variable_set(:@fiber, nil)
    run.call(Mod_Framework::UI::Engine::GameDrawing::FADE_FRAMES)
    check("the last letter typed is whole once its fade ends, nothing fading on [pieces, fading frame]", [seen.call(drawn.call), drawing.fade_step(message)], [[:whole], nil])

    # Confirm while the page types shows the rest of it at once, whole, the letters still fading too.
    message.write(LINE)
    run.call(5)
    run.call(1, [:C])
    check("confirm writes the rest of the page at once, every letter whole [letters, pieces, fading frame]",
          [written.call.size, seen.call(drawn.call), drawing.fade_step(message)], [LINE.size, [:whole], nil])

    # The held message skip writes the page at once, nothing fading.
    message.write(LINE)
    run.call(1, [:X])
    check("the held message skip writes the page at once, every letter whole [letters, pieces]", [written.call.size, seen.call(drawn.call)], [LINE.size, [:whole]])

    # Without a speech page the game types a letter a frame, as it always has, and nothing fades.
    message.instance_variable_set(:@mf_speech, nil)
    message.write(LINE)
    run.call(60)
    check("without a speech page the game types at its own pace, nothing fading [letters after 60 frames, pieces]", [written.call.size, seen.call(drawn.call)], [60, [:whole]])
  end
end
