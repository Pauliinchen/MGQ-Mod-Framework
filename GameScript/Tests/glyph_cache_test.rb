#----------------------------------------------------------------
#  glyph_cache_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Checked that a see-through text draws whole, and a narrowed one with its outline as see-through as its letters
#      Paulinchen  2026-12-26: Checked that a window measures a title again only once its text, a value in it or its contents change
#                            - Checked that a text in a row lower than its font's line draws in a box that holds the whole line
#      Paulinchen  2026-12-24: Checked that a short text in a wide box takes only its letters' room
#                            - Checked that the game's windows measure their texts from the kept widths
#                            - Checked that a narrowed title is built from copies also in a frame with no characters left
#      Paulinchen  2026-12-02: Checked that a text drawn again works out its look once and keeps nothing more
#      Paulinchen  2026-11-15: Checked that a narrowed title drawn whole keeps its letters on the line of their outlines
#      Paulinchen  2026-11-07: Drew a cached text with the outline and opacity the cache now takes
#      Paulinchen  2026-11-06: Removed the check of the timing of both ways to draw a text
#                            - Called the engine's classes by their names under UI::Engine
#      Paulinchen  2026-11-05: Checked that a text needing more characters than a frame draws whole and builds them in a
#                              later frame
#      Paulinchen  2026-11-04: Checked the room for the outline of a text at the edge of a window
#                            - Kept a few flows of texts drawn from copies of their characters and checked each outcome on its own
#                            - Rewrote the checks as flow tests of texts drawn from copies of their characters
#                            - Checked each rule in one check
#                            - Covered the characters on shared sheets
#                            - Created
#
#----------------------------------------------------------------

# Covers glyph_cache.rbx in a booted game: a text built from copies of its characters where
# draw_text would put them, each character drawn once per look, Japanese characters drawn as a
# text first needs them, the texts left to draw_text, the cache kept within its budget on a few
# shared sheets, the texts a game's window measures, and a text in a row lower than its font's line.

require "objspace"
require_relative "game_lists_support"

# The draws of a text counted.
DRAWS = 30

# The objects a draw of a text whose characters were drawn before makes in glyph_cache.rbx: its
# code points, the key of its font, the key of its look, and the characters handed out.
MOST_DRAW_OBJECTS = 8

# Defines the game's window as far as its measuring reaches, and the height screen_classes.rbx keeps
# of a font's line.
DEFINE_WINDOW = lambda do
  define_game_lists
  Bitmap.class_eval { define_method(:mf_line_height) { font.size } }
  Window_Base.class_eval do
    define_method(:text_size) { |text| contents.text_size(text) }
    define_method(:reset_font_settings) { contents.font.size = 24 }
    define_method(:convert_escape_characters) { |text| text.gsub("\\V") { $value.to_s }.gsub("\\", "\e") }
    define_method(:text_size_ex) do |text|
      $laid_out += 1
      reset_font_settings
      width = 0
      convert_escape_characters(text).gsub(/\e\{/) { contents.font.size += 8; "" }.each_char { |letter| width += text_size(letter).width }
      Rect.new(0, 0, width, contents.font.size)
    end
  end
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => DEFINE_WINDOW) do
    ui = Mod_Framework::UI
    cache = ui::Engine::GlyphCache
    cache.on = true
    picture = lambda do
      bitmap = Bitmap.new(200, 24)
      ui::Engine::Style.use_font(bitmap, 20, ui::Engine::Style::TEXT)
      bitmap
    end

    # A text is built from copies of its characters where draw_text puts it, outlines first and
    # letters over them, each character drawn once.
    bitmap = picture.call
    check("a text is built from copies of its characters", cache.draw(bitmap, 10, 0, 200, 24, "Ab"), true)
    check("outlines go first and letters over them where draw_text puts them", bitmap.texts, [[10, 0, "A"], [20, 0, "b"], [10, 0, "A"], [20, 0, "b"]])

    # A text drawn again, as a window refreshes, works out its look once and keeps nothing more.
    redraws = lambda { DRAWS.times { cache.draw(bitmap, 10, 0, 200, 24, "Ab") } }
    redraws.call
    made = without_collector(lambda { ObjectSpace.each_object.count { |object| ObjectSpace.allocation_sourcefile(object).to_s.end_with?("glyph_cache.rbx") } }) do
      ObjectSpace.trace_object_allocations_clear
      ObjectSpace.trace_object_allocations { redraws.call }
    end
    held = lambda { [:@faces, :@metrics].map { |name| ObjectSpace.memsize_of(cache.instance_variable_get(name)) } }
    before = held.call
    redraws.call
    check("a text drawn again makes few objects and keeps nothing more [objects a draw, the looks and fonts held grew]",
          [made / DRAWS, held.call != before], [MOST_DRAW_OBJECTS, false])
    whole = ui::Engine::LabelCache.draw("é", 20, ui::Engine::Style::TEXT, nil, nil, 100, 24, 0, nil).bitmap
    ui::Engine::Key.next_frame
    window = ui::Engine::Window.new(:at => [0, 0], :size => [200, 100]).open
    window.add_label("Ab")
    frame
    frame
    Graphics.update
    contents = window.base_surface.bitmap.texts.find { |text| text[2] == "A" }
    check("a character's copy, a text draw_text draws whole and a text at the edge of a window keep room left of their first letter for its outline",
          [bitmap.rooms["A"] > 0, whole.rooms["é"] > 0, contents && contents[0] > 0], [true, true, true])
    window.close
    frame
    copied = cache.size[0]
    cache.draw(picture.call, 0, 0, 200, 24, "bAbA")
    ui::Engine::Key.next_frame
    japanese = picture.call
    check("Japanese characters are drawn as a text first needs them", cache.draw(japanese, 0, 0, 200, 24, "勇者ルカ"), true)
    cache.width(japanese, "勇者ルカ")

    # Texts left to draw_text: a combining mark, a text too wide for its box, every text while the
    # cache is off.
    check("a text with a combining mark is left to draw_text", cache.draw(picture.call, 0, 0, 200, 24, "é"), false)
    cache.draw(picture.call, 0, 0, 30, 24, "Wide")
    cache.on = false
    cache.draw(picture.call, 0, 0, 200, 24, "Ab")
    cache.on = true

    # Many different characters stay within the budget on the few shared sheets, none made anew as
    # full sheets are cleared (ddb8f1fa).
    made = []
    Bitmap.class_eval do
      alias_method :uncounted_initialize, :initialize
      define_method(:initialize) { |*args| uncounted_initialize(*args); made << self }
    end
    cache.clear
    many = picture.call
    made.clear
    3000.times do |index|
      ui::Engine::Key.next_frame
      cache.draw(many, 0, 0, 200, 24, [0x4E00 + index].pack("U"))
    end
    check("many characters stay within the budget", cache.size[1] <= cache::BUDGET, true)
    check("the characters lie on the few shared sheets and the picture that measures", made.size, cache::MOST_SHEETS + 1)
    first = picture.call
    count = made.size
    cache.draw(first, 0, 0, 200, 24, "一")
    cache.clear
    check("the cleared cache frees every picture it made", made.reject { |made_one| made_one.equal?(first) || made_one.disposed? }, [])
    Bitmap.class_eval { alias_method :initialize, :uncounted_initialize }

    # A font that sets a pair closer than its letters, and one whose copies look otherwise than
    # draw_text, are left to draw_text, each logged once.
    cache.clear
    Bitmap.class_eval do
      alias_method :whole_text_size, :text_size
      define_method(:text_size) { |text| size = whole_text_size(text); text.to_s.include?("AV") ? Rect.new(0, 0, size.width - 2, size.height) : size }
    end
    kerned = nil
    ui::Engine::Key.next_frame
    lines = logged_lines { kerned = cache.draw(picture.call, 0, 0, 200, 24, "Ab") }
    Bitmap.class_eval { alias_method :text_size, :whole_text_size }
    check("a font that kerns is left to draw_text, logged", [kerned, lines.grep(/sets "AV" closer than its letters/).size], [false, 1])
    cache.clear
    Bitmap.class_eval { define_method(:get_pixel) { |x, _y| Color.new(255, 255, 255, texts.any? { |left, _top, _text| left == x } ? 255 : 0) } }
    looked = nil
    ui::Engine::Key.next_frame
    lines = logged_lines { looked = cache.draw(picture.call, 0, 0, 200, 24, "Ab") }
    Bitmap.class_eval { remove_method :get_pixel }
    check("a font whose copies look otherwise is left to draw_text, logged", [looked, lines.grep(/of the sample's pixels differ/).size], [false, 1])

    # A frame builds the characters of its first text, but a later text of the same frame that needs
    # more than the frame has left draws whole and builds them in a later frame.
    cache.clear
    ui::Engine::Key.next_frame
    first_text = cache.draw(picture.call, 0, 0, 200, 24, "Attack")
    later_text = cache.draw(picture.call, 0, 0, 200, 24, "Defense")
    ui::Engine::Key.next_frame
    check("texts of one frame [the first built, a later one whole, the later one built a frame on]",
          [first_text, later_text, cache.draw(picture.call, 0, 0, 200, 24, "Defense")], [true, false, true])

    # A title a little too wide for its box draws narrower from copies of its characters, also in a
    # frame that has no characters left to build: each is drawn once, its letter with the outline on,
    # see-through, since draw_text sets a text without its outline a pixel lower.
    cache.clear
    ui::Engine::Key.next_frame
    cache.draw(picture.call, 0, 0, 200, 24, "Attack")
    passes = []
    Bitmap.prepend(Module.new { define_method(:draw_text) { |*args| passes << [args[4].strip, font.outline, font.out_color.alpha > 0]; super(*args) } })
    title = "Final Rapier"
    natural = Bitmap.new(1, 1).tap { |measure| measure.font.size = 20 }.text_size(title).width
    label = ui::Engine::LabelCache.draw(title, 20, ui::Engine::Style::TEXT, nil, nil, natural - 10, 24, 0, :squeeze)
    lefts = label.bitmap.texts.last(title.delete(" ").size).map(&:first)
    check("a narrowed title in a frame with no characters left [each new character drawn as its outline and its letter, as outline on and " \
          "outline seen; the steps from letter to letter and over the space, 10 and 20 where not narrowed; its last letter inside its width]",
          [passes, lefts.each_cons(2).map { |one, other| other - one }.uniq.sort, lefts.last + 10 - lefts.first <= natural - 10],
          [(title.delete(" ").chars.uniq - ["A", "t", "a", "c", "k"]).flat_map { |letter| [[letter, true, true], [letter, true, false]] }, [9, 18], true])

    # The price of a disabled row and a faint text draw whole, also in a frame with characters left,
    # since whole outlines under see-through letters look drawn twice; a narrowed one, which draw_text
    # cannot draw, has outlines as see-through as its letters.
    inks = []
    Bitmap.prepend(Module.new { define_method(:draw_text) { |*args| inks << [font.color.alpha.round, font.out_color.alpha.round]; super(*args) } })
    built = lambda do |alpha, edge, way|
      cache.clear
      ui::Engine::Key.next_frame
      inks.clear
      row = picture.call
      row.font.color = Color.new(255, 255, 255, alpha)
      row.font.out_color = Color.new(0, 0, 0, edge)
      [cache.send(way, row, 10, 0, 100, 24, "75"), inks.uniq]
    end
    check("a see-through text is left to draw_text, a plain one built [built, how opaque the letters and the outline of each character are drawn]: " \
          "disabled, faint, plain, disabled and narrowed",
          [built.call(160, 255, :draw), built.call(128, 128, :draw), built.call(255, 255, :draw), built.call(160, 255, :draw_narrowed)],
          [[false, []], [false, []], [true, [[255, 255], [255, 0]]], [true, [[160, 255], [160, 0]]]])

    # A short text at the right of a wide box takes little of a sheet and still starts where its box
    # puts it, since texts kept as wide as their boxes left room for half as many.
    ui::Engine::Key.next_frame
    labels = ui::Engine::LabelCache
    label = labels.draw("Ab", 20, ui::Engine::Style::TEXT, nil, nil, 200, 24, 2, nil)
    wide = labels.width("Ab", 20)
    check("a short text at the right of a wide box [the room it takes, how far into the box it starts, its first letter where the label tells]",
          [label.rect.width <= wide + 4 * labels::MARGIN, label.lead, label.bitmap.texts.last(2).first[0]], [true, 200 - wide, label.rect.x + label.left])

    # A window of the game lays a line out letter by letter: the engine measures each letter once,
    # and every size is the one the engine tells, also of what is no text to build.
    asked = []
    Bitmap.prepend(Module.new { define_method(:text_size) { |text| asked << text; super(text) } })
    window = Window_Base.new(0, 0, 200, 60)
    window.create_contents
    lay_out = lambda { "Learned a new skill".each_char.map { |letter| window.text_size(letter).to_a } }
    lay_out.call
    asked.clear
    letters = lay_out.call
    measured_again = asked.size
    odd = ["", 99, "e\u0301"].map { |text| window.text_size(text).to_a }
    $laid_out = 0
    $value = 7
    title = lambda { |text| 5.times.map { window.text_size_ex(text).to_a }.uniq + [$laid_out, window.contents.font.size] }
    titles = [title.call("Cost \\V"), ($value = 10; title.call("Cost \\V")), title.call("Big \\{one"), (window.create_contents; title.call("Cost \\V"))]
    check("a title measured five times over [its size, how often it was laid out by then, the font it leaves]: a plain one once, again with another value in it, " \
          "one with a code each time, and anew on new contents",
          titles, [[[0, 0, 72, 24], 1, 24], [[0, 0, 84, 24], 2, 24], [[0, 0, 112, 32], 7, 32], [[0, 0, 84, 24], 8, 24]])
    window.contents.font.size = 32
    large = window.text_size("L").to_a
    sheet = Struct.new(:font) { define_method(:text_size) { |text| Rect.new(0, 0, text.size, 1) } }.new(window.contents.font)
    window.define_singleton_method(:contents) { sheet }
    check("a window's letters laid out again [texts the engine measured, each letter's size], what is no text to build, a letter in another font size, " \
          "and in a window that only measures, on no picture",
          [measured_again, letters.uniq, odd, large, window.text_size("L").to_a],
          [0, [[0, 0, 12, 24]], ["", 99, "e\u0301"].map { |text| [0, 0, text.to_s.size * 12, 24] }, [0, 0, 16, 32], [0, 0, 1, 1]])

    # Job Change's stats: a line of the game's font at 14 is 18 pixels high, 20 with its outline, in
    # rows of 16, and draw_text leaves out what lies past its box.
    Bitmap.class_eval { define_method(:mf_line_height) { 18 } }
    boxes = []
    Bitmap.prepend(Module.new { define_method(:draw_text) { |*args| boxes << args[3]; super(*args) } })
    drawn = lambda do |outline, height|
      cache.clear
      ui::Engine::Key.next_frame
      boxes.clear
      label = ui::Engine::LabelCache.draw("Magic", 14, ui::Engine::Style::TEXT, outline, nil, 160, height, 0, nil)
      [boxes.uniq, label.rect.height - 2 * label.top]
    end
    check("a text in a row lower than its line draws in a box as high as the line, with an outline and without one, and in a higher row as high as the row " \
          "[the heights draw_text gets, the room on its picture]",
          [drawn.call(nil, 16), drawn.call(false, 16), drawn.call(nil, 24)], [[[20], 20], [[18], 18], [[24], 24]])
  end
end
