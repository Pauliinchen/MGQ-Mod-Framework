#----------------------------------------------------------------
#  speech_pause_sign_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-23: Checked that the pause sign waits for the last letter to be whole and follows the text as the canvas draws it
#                            - Checked that a page a page break or more rows follow is sized by its own rows
#                            - Created
#
#----------------------------------------------------------------

# Covers where a speech page of game_speech.rbx shows the pause sign in a booted game against
# FakeTree: once the last letter typed is whole, right after it as the canvas draws the text, in the
# middle of its line, as the framework draws the window (game_drawing.rbx); and the page is made a sign wider
# where its last line is its widest, measured again where the game's wrap then takes a word up,
# while a page whose last line leaves room keeps its width; a page the game pages on from is sized
# by its own rows.

require_relative "speech_support"

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => SPEECH_GAME) do
    engine = Mod_Framework::UI::Engine
    speech = Mod_Framework::Speech
    room = engine::GameDrawing::PAUSE_SIZE + engine::GameDrawing::PAUSE_GAP
    message = Window_Message.new
    engine::GameDrawing.followed(message)
    # The message wrote its line and waits for a key: the sign waits while the last letter fades in,
    # then shows right after it where the canvas draws the text a pixel narrower a letter than the
    # game moves on, in the middle of its line, the gap of PAUSE_GAP between.
    line = "Hop hop!"
    message.instance_variable_set(:@mf_speech, speech::Page.new(:bubble, "Luka"))
    message.write(line)
    while message.instance_variable_get(:@fiber)
      frame
      message.update
    end
    message.pause = true
    drawn = Window_Message::LETTER - 1
    signs = lambda do
      canvas = SpeechCanvas.new(drawn)
      engine::GameContents.new(:window => message, :pause_at => :text_end).draw(canvas)
      canvas.copies
    end
    fading = signs.call
    engine::GameDrawing::FADE_FRAMES.times { frame }
    side = engine::GameDrawing::PAUSE_SIZE
    check("the pause sign waits while the last letter fades in, then shows right after it as the canvas draws the text, in the middle of its line [signs while fading, x, y]",
          [fading.size, signs.call.last].flatten, [0, line.size * drawn + engine::GameDrawing::PAUSE_GAP, (24 - side) / 2])

    letter = speech::FONT / 2
    sized = lambda do |text|
      page = speech::Page.new(:bubble, "Slime Girl A")
      speech.send(:size, message, page, text)
      [page.width, page.rows]
    end

    # A last line wider than any before it: the page is a sign wider than that line.
    check("a page whose last line is its widest is made a sign wider than that line [width, rows]",
          sized.call("Hi\n#{'a' * 20}"), [20 * letter + room, 2])

    # A last line as wide as the page, where a sign wider lets the wrap take a word up a line: the
    # page is measured again and keeps the width that holds the sign after its new last line.
    check("where the wider page lets the wrap take a word up, the page is measured again, its last line with room for the sign [width, rows]",
          sized.call("#{'a' * 13} bbbbb #{'c' * 18}"), [18 * letter + room, 2])

    # A short last line leaves room: the page keeps the width of its widest line.
    check("a page whose last line leaves room for the sign keeps the width of its widest line [width, rows]",
          sized.call("#{'a' * 20}\nHi"), [20 * letter, 2])

    # A short line the game pages on from, by a page break or by more rows than the page holds:
    # the page is sized as its own rows alone.
    check("a page a page break or more rows follow is sized as its own rows alone [page break, more rows]",
          [sized.call("Hop hop!\fThe second page holds a line much longer than the first."), sized.call("a\nb\nc\nd\ne")],
          [sized.call("Hop hop!"), sized.call("a\nb\nc\nd")])
  end
end
