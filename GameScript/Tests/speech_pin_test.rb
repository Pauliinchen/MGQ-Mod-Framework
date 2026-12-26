#----------------------------------------------------------------
#  speech_pin_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-26: Took the head's middle from the rows of the face scaled into it
#      Paulinchen  2026-12-24: Stood in for the exact width of a text, which a line is measured by now
#      Paulinchen  2026-12-23: Checked a bubble hanging from its pin at each of its places and near each edge of the screen, in place of the pin sliding along an edge, counting a figure under its pin
#                            - Checked that a map sprite in the pin draws at whole screen pixels per pixel, whole in the head
#                            - Created
#
#----------------------------------------------------------------

# Covers the map pin of Speech Bubbles in a booted game against FakeTree: a bubble hangs from its
# pin at each of its places, the head at the character, its point short of the figure, the name
# label at the far end, and keeps on the screen near its edges; a speaker's bubble holds their face
# in the pin, else their map sprite, and a one-letter line under a long name keeps the label clear
# of the cut; a named speaker whose figure does not show speaks from the same bubble in a screen half,
# the pin's head alone, none without a picture; a bubble whose speaker stops showing stays where it
# was, its pin's head alone, and points again once they show. C#'s answers are faked, the
# framework's drawing is not.

require_relative "speech_support"

# Tells where the outermost drawn pixels of a picture reach toward a side and where along that
# edge they lie, the middle of them: the tip of what points that way.
#
# @param fills [Array<Array>] The fills drawn, each [x, y, width, height, color].
# @param side [Symbol] The side of its character the bubble took.
# @return [Array<Float>] [x, y] of the tip in the picture.
def tip_of(fills, side)
  boxes = fills.map { |fill| [fill[0], fill[1], fill[0] + fill[2], fill[1] + fill[3]] }
  case side
  when :left, :right
    edge = side == :left ? boxes.map { |box| box[2] }.max : boxes.map { |box| box[0] }.min
    rows = boxes.select { |box| box[side == :left ? 2 : 0] == edge }
    [edge, (rows.map { |box| box[1] }.min + rows.map { |box| box[3] }.max) / 2.0]
  else
    edge = side == :above ? boxes.map { |box| box[3] }.max : boxes.map { |box| box[1] }.min
    spans = boxes.select { |box| box[side == :above ? 3 : 1] == edge }
    [(spans.map { |box| box[0] }.min + spans.map { |box| box[2] }.max) / 2.0, edge]
  end
end

in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  speaker = {}
  boot_tree(fake, :game => SPEECH_MAP) do
    speech = Mod_Framework::Speech
    ui = Mod_Framework::UI
    engine = ui::Engine
    faces = Bitmap.new(384, 384)
    walk = Bitmap.new(96, 128)
    walk.define_singleton_method(:get_pixel) { |_x, _y| Color.new(255, 255, 255, 255) }
    Cache.define_singleton_method(:face) { |_name| faces }
    Cache.define_singleton_method(:character) { |_name| walk }
    fake.answer(speech::SPEAKER_TOPIC) { |_request| speaker }
    fake.answer(speech::HALF_SIDE_TOPIC) { |_request| "left" }
    fake.answer(engine::Root::LEAST_COVERING_TOPIC) { |_request| 0 }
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
    frame

    # A bubble hangs from its pin at each of its six places: the pin's head lies at the slime,
    # beside her level with her head or over and under her middle, its point aimed at her figure
    # and stopping short of it, and the name label lies at the end of the top edge away from the
    # pin, clear of the cut round the head.
    anchor = ui::Game.anchor_of(slime)
    figure = ui::Game.figure_bounds(slime, anchor)
    pin = engine::Builtins.cell_avatar(:face => ["Slime_face", 0], :width => 29, :height => 29)
    inner = pin[:width] - 2 * engine::Avatar::PIN_INSET
    reach = engine::Bubble.pin_reach(pin) + engine::Bubble::PIN_SHORT
    clear = engine::Bubble.cut_radius(pin) + engine::Bubble::PIN_CLEAR
    # The middle of the head the face was drawn in last: the rows of its last drawing, each lower.
    head_of = lambda do |bubble|
      sprite = bubble.base_surface.instance_variable_get(:@sprite)
      drawn = bubble.base_surface.bitmap.copies.select { |copy| copy[2].equal?(faces) }
      rows = [drawn.pop]
      rows.unshift(drawn.pop) while !drawn.empty? && drawn.last[1] < rows.first[1]
      [sprite.x + rows.map { |copy| copy[0] }.min + inner / 2.0, sprite.y + (rows.map { |copy| copy[1] }.min + rows.map { |copy| copy[1] }.max + 1) / 2.0]
    end
    hang = lambda do |sides|
      bubble = engine::Bubble.new(:follow => slime, :sides => sides, :color => :theme, :pin => pin, :straddle => true, :size => [180, 110], :on_screen => true, :keep => true)
      label = TestPart.new
      bubble.add(label)
      bubble.open
      2.times do
        frame
        Graphics.update
      end
      [bubble, label]
    end
    spot_of = lambda do |place, box|
      case place
      when :right then [box[0] + box[2] + reach, box[1] + box[3] / 4.0]
      when :left then [box[0] - reach, box[1] + box[3] / 4.0]
      when :above_right, :above_left then [box[0] + box[2] / 2.0, box[1] - reach]
      else [box[0] + box[2] / 2.0, box[1] + box[3] + reach]
      end
    end
    places = [:right, :left, :above_right, :above_left, :below_right, :below_left]
    hung = places.map do |place|
      bubble, label = hang.call([place])
      head = head_of.call(bubble)
      want = spot_of.call(place, figure)
      sprite = bubble.base_surface.instance_variable_get(:@sprite)
      side = engine::Root.side_of(place)
      tip = tip_of(bubble.base_surface.bitmap.fills, side)
      tip = [sprite.x + tip[0], sprite.y + tip[1]]
      short = case side
              when :right then tip[0] - (figure[0] + figure[2])
              when :left then figure[0] - tip[0]
              when :above then figure[1] - tip[1]
              else tip[1] - (figure[1] + figure[3])
              end
      drawn = sprite.x + label.rect.x - bubble.rect.x + label.offset[0]
      far = engine::Bubble::PIN_CORNERS[place].to_s.end_with?("left") ? drawn - head[0] : head[0] - (drawn + label.rect.width)
      bubble.close
      frame
      [bubble.send(:followed_side), (head[0] - want[0]).abs <= 1 && (head[1] - want[1]).abs <= 1, short.between?(2, 8), far >= clear]
    end
    check("a bubble hangs from its pin at each of its places, the head at the figure, the point short of it, the label at the far end clear of the cut " \
          "[place, head where the place puts it, point a few pixels short of the figure, label clear of the cut]",
          hung, places.map { |place| [place, true, true, true] })

    # A place counts the figures under its body and under its pin, each its own box: with a
    # neighbour one tile above her, the places above hand C# a pin over the neighbour; in the bunny
    # scene's row, Hans and a second slime right of her and a bunny slime below Hans, the place at
    # her right hands C# a pin over Hans.
    asked = []
    fake.answer(engine::Root::LEAST_COVERING_TOPIC) { |request| asked << request; 0 }
    covered_by_pin = lambda do |others, sides|
      asked.clear
      $game_map.events.update(others)
      shown_sprites = $scene_now.instance_variable_get(:@spriteset).instance_variable_get(:@character_sprites)
      added = others.values.map { |other| FakeCharacterSprite.new(other, $scene_now.map) }
      shown_sprites.concat(added)
      frame
      pinned, = hang.call(sides)
      pinned.close
      frame
      handed = asked.last[0].first
      nearest = others.values.first
      neighbour = Rect.new(*ui::Game.figure_bounds(nearest, ui::Game.anchor_of(nearest)))
      others.keys.each { |id| $game_map.events.delete(id) }
      added.each { |each| shown_sprites.delete(each) }
      frame
      [handed.size, ui.overlaps?(neighbour, *handed[1]), ui.overlaps?(neighbour, *handed[0])]
    end
    above = covered_by_pin.call({ 2 => Game_Event.new(2, 320, 208) }, [:above_right, :right])
    row = covered_by_pin.call({ 2 => Game_Event.new(2, 352, 240), 3 => Game_Event.new(3, 384, 240), 4 => Game_Event.new(4, 352, 272) }, [:right, :above_right])
    fake.answer(engine::Root::LEAST_COVERING_TOPIC) { |_request| 0 }
    check("a place hands C# its body and its pin as boxes, the pin over a neighbour one tile above and over Hans in the bunny scene's row " \
          "[neighbour above: boxes, pin over it, body over it; bunny row at her right: boxes, pin over Hans, body over him]",
          [above, row], [[2, true, false], [2, true, false]])

    # Above a speaker near the screen's top, as Slime Girl A stood in the bunny scene, the bubble
    # tests its place from its name label's top, the highest it draws: it fits where that top meets
    # the screen's top, and not a pixel higher.
    named, label = hang.call([:above_right])
    head_y = named.send(:pin_frame, :above_right)[5]
    drawn_top = named.rect.y + named.empty_room(:above_right)[0]
    tight = head_y - (drawn_top - named.rect.y) + named.send(:pin_kept)[5]
    fits = [tight, tight - 1].map do |top|
      near_top = { :x => 320, :y => top + 16, :width => 8, :height => 16 }
      !named.send(:side_shift, :above_right, near_top, named.rect.width, named.rect.height, 0).nil?
    end
    named.close
    frame
    check("above a speaker near the screen's top the bubble tests its place from its label's top [highest drawn row is the label's top, fits at the screen's top, fits a pixel higher]",
          [drawn_top == label.rect.y, fits], [true, [true, false]])

    # A speaker who steps on the spot and turns, whose figure reaches higher in some frames than in
    # others, moves her bubble by nothing and draws it anew for nothing.
    stepper = Bitmap.new(96, 128)
    stepper.define_singleton_method(:get_pixel) { |x, y| Color.new(255, 255, 255, y % 16 >= 2 + x / 8 % 3 * 2 + y / 16 % 4 ? 255 : 0) }
    sheets = Cache.method(:character)
    Cache.define_singleton_method(:character) { |name| name == "Stepper" ? stepper : walk }
    slime.character_name = "Stepper"
    body = ui::Game.send(:character_sprite, slime)
    body.bitmap = stepper
    body.src_rect = Rect.new(8, 0, 8, 16)
    walker, = hang.call([:above_right])
    still = lambda { [walker.base_surface.instance_variable_get(:@sprite).x, walker.base_surface.instance_variable_get(:@sprite).y, walker.send(:followed_aim)] }
    before = still.call
    moves = [[0, 0], [16, 0], [8, 16], [8, 48]].map do |x, y|
      body.src_rect = Rect.new(x, y, 8, 16)
      2.times do
        frame
        Graphics.update
      end
      still.call == before
    end
    walker.close
    frame
    Cache.define_singleton_method(:character, sheets)
    slime.character_name = "Slime"
    body.bitmap = nil
    body.src_rect = Rect.new(0, 0, 32, 32)
    check("a speaker who steps and turns moves her bubble by nothing [step left, step right, turn left, turn up]", moves, [true] * 4)

    # With HUDs that stay put close at both her sides, beside her is taken, so her bubble goes above
    # her stretching right, the first such place a tie prefers.
    huds = [Rect.new(figure[0] - 60, figure[1] - 20, 50, figure[3] + 120), Rect.new(figure[0] + figure[2] + 10, figure[1] - 20, 50, figure[3] + 120)]
    fixed = [engine::Tree.method(:each_fixed), engine::Tree.method(:covers_fixed?)]
    engine::Tree.define_singleton_method(:each_fixed) { |_asker, &block| huds.each(&block) }
    engine::Tree.define_singleton_method(:covers_fixed?) { |_asker, left, top, width, height| huds.any? { |hud| ui.overlaps?(hud, left, top, width, height) } }
    boxed, = hang.call(places)
    taken = boxed.send(:followed_side)
    boxed.close
    frame
    engine::Tree.define_singleton_method(:each_fixed, fixed[0])
    engine::Tree.define_singleton_method(:covers_fixed?, fixed[1])
    check("with HUDs close at both her sides her bubble goes above her stretching right [place]", taken, :above_right)

    # Near each edge of the screen the slime's bubble takes a place that lies on the screen whole,
    # its head no further from where that place puts it than the grace a bubble moves by.
    edges = [[20, 240], [620, 240], [320, 40], [320, 470]].map do |x, y|
      slime.screen_x = x
      slime.screen_y = y
      bubble, = hang.call(places)
      place = bubble.send(:followed_side)
      head = head_of.call(bubble)
      want = spot_of.call(place, ui::Game.figure_bounds(slime, ui::Game.anchor_of(slime)))
      room = bubble.empty_room(place)
      sprite = bubble.base_surface.instance_variable_get(:@sprite)
      whole = sprite.x + room[3] >= 0 && sprite.y + room[0] >= 0 && sprite.x + bubble.rect.width - room[1] <= Graphics.width && sprite.y + bubble.rect.height - room[2] <= Graphics.height
      bubble.close
      frame
      [whole, (head[0] - want[0]).abs <= engine::Root.grace && (head[1] - want[1]).abs <= engine::Root.grace]
    end
    slime.screen_x = 320
    slime.screen_y = 240
    check("near each edge of the screen a bubble takes a place that lies on the screen whole, its head within the grace of its spot [left, right, top, bottom: on the screen, head near]",
          edges, [[true, true]] * 4)

    # The slime speaks with her face: her bubble's pin holds the face; without a face it holds her
    # map sprite, as the Message log shows her.
    message = Window_Message.new
    shown = lambda { engine::Layer.tops.find { |each| each.id.to_s == "mf_message" }.root.engine }
    page = lambda do |text|
      message.new_page(text, {})
      3.times { frame }
      shown.call
    end
    speaker = { "name" => "Slime Girl", "member" => -1, "event" => 0 }
    $game_message.face_name = "Slime_face"
    $game_message.face_index = 2
    face_bubble = page.call("Hop hop!")
    faced = face_bubble.instance_variable_get(:@options)[:pin]
    face_rows = face_bubble.base_surface.bitmap.copies.select { |copy| [copy[2].width, copy[2].height] == [inner, inner] }
    $game_message.clear
    $game_message.face_name = ""
    sprite_bubble = page.call("Hop hop!")
    sprited = sprite_bubble.instance_variable_get(:@options)[:pin]
    check("a speaker's bubble holds their face in its pin, else their map sprite [face, its place, picture shown; sprite, its place, picture shown]",
          [faced[:actor].face_name, faced[:actor].face_index, faced[:image], sprited[:actor].character_name, sprited[:actor].character_index, sprited[:image]],
          ["Slime_face", 2, :face, "Slime", 0, :sprite])

    # Her map sprite in the pin draws whole at one screen pixel per pixel, in one piece on the
    # middle of the head the face fills; a sprite too big for the head even so shrinks to fit,
    # area-averaged, its corners inside the round head.
    head_x = face_rows.map { |copy| copy[0] }.min + (pin[:width] - 2 * engine::Avatar::PIN_INSET) / 2.0
    head_y = (face_rows.map { |copy| copy[1] }.min + face_rows.map { |copy| copy[1] }.max + 1) / 2.0
    middle = lambda do |bubble, picture, size|
      drawn = bubble.base_surface.bitmap.copies.select { |copy| copy[2].equal?(picture) }
      drawn.map { |copy| [copy[0] + size[0] / 2.0 - head_x, copy[1] + size[1] / 2.0 - head_y].map { |off| off.abs <= 0.5 } }
    end
    figure_part = engine::Figure.of(sprited[:actor])[1]
    small = middle.call(sprite_bubble, walk, [figure_part.width, figure_part.height])
    plans = []
    fake.answer(engine::Scaled::TOPIC) { |request| plans << request; [request[2], request[3], ["stretch", []], ["stretch", []]] }
    fake.answer(engine::Scaled::COPY_TOPIC) { |_request| true }
    $game_message.clear
    slime.character_name = "$Big"
    big_bubble = page.call("Hop hop!")
    slime.character_name = "Slime"
    plan = plans.last
    shrunk = plan && big_bubble.base_surface.bitmap.copies.find { |copy| copy[2].width == plan[2] && copy[2].height == plan[3] }
    check("a map sprite in the pin draws whole at one screen pixel per pixel on the head's middle, one too big shrinks smoothly into the round head " \
          "[speaker's sampling, small sprite: copies, centered; big sprite: shrunk size inside the head, smooth, drawn]",
          [sprited[:sampling], small, plan && Math.sqrt(plan[2]**2 + plan[3]**2) <= inner, plan && plan[5], shrunk ? true : false],
          [:pixel, [[true, true]], true, "smooth", true])

    # A one-letter line under a long name widens its bubble, so the label at the end away from the
    # pin keeps clear of the cut round the head.
    $game_message.clear
    $game_message.face_name = "Slime_face"
    speaker = { "name" => "Slime Girl of the Western Meadow", "member" => -1, "event" => 0 }
    short = page.call("A")
    speaker = { "name" => "Slime Girl", "member" => -1, "event" => 0 }
    label = short
    label = label.children.first while label.respond_to?(:children) && !label.children.empty?
    place = short.send(:followed_side)
    drawn = short.base_surface.instance_variable_get(:@sprite).x + label.rect.x - short.rect.x + label.offset[0]
    head = [short.base_surface.instance_variable_get(:@sprite).x + short.send(:pin_frame, place)[4]]
    far = engine::Bubble::PIN_CORNERS[place].to_s.end_with?("left") ? drawn - head[0] : head[0] - (drawn + label.rect.width)
    check("a one-letter line under a long name widens its bubble, the label clear of the cut round the head [label to the head's middle, at least]",
          far >= clear, true)

    # Where the scale draws letters narrower than the game measures them, the text of a bubble with
    # a pin is as wide as it draws, as one run of letters, the room for the pause sign after its
    # last line, while the game's window keeps the width it wraps at; so the text keeps the same
    # room at both sides. An icon at the end of the widest line counts whole, and a text that pages
    # on after its four rows keeps the sign's room after its fourth.
    drawn = engine::LabelCache.method(:exact_width)
    engine::LabelCache.define_singleton_method(:exact_width) { |_picture, text, _size| text.size * 9 }
    sign = engine::GameDrawing::PAUSE_SIZE + engine::GameDrawing::PAUSE_GAP
    letter = message.contents.text_size("G").width
    columns = ["Hop hop!\nGonna make", "Hop\nGonna\eI[5]", "A\nB\nC\nGonna make\nE"].map do |text|
      $game_message.clear
      page.call(text)
      [speech.page_of(message).column, speech.page_of(message).width]
    end
    engine::LabelCache.define_singleton_method(:exact_width, drawn)
    check("where letters draw narrower than the game measures them, a pinned bubble's text is as wide as it draws, the pause sign's room after its last line " \
          "[letters, an icon ending the widest line, the fourth of five rows the widest: as wide as it draws, narrower than the game's width]",
          columns.map { |column, width| [column, column <= width] }, [[10 * 9 + sign, true], [5 * letter + 24 + sign, true], [10 * 9 + sign, true]])

    # While her figure does not show, off the screen, see-through, at opacity 0 or erased, she
    # speaks from a bubble standing in a screen half with her face in the pin's head alone; erased
    # and without a face, she has no picture left, so it shows no head.
    sprite = ui::Game.send(:character_sprite, slime)
    hiding = [[lambda { slime.screen_x = 2000 }, lambda { slime.screen_x = 320 }], [lambda { slime.transparent = true }, lambda { slime.transparent = false }],
              [lambda { sprite.opacity = 0 }, lambda { sprite.opacity = 255 }], [lambda { slime.character_name = "" }, lambda { slime.character_name = "Slime" }]]
    standing = hiding.map do |hide, show|
      $game_message.clear
      $game_message.face_name = "Slime_face"
      hide.call
      shown_bubble = page.call("Where did I go?")
      show.call
      options = shown_bubble.instance_variable_get(:@options)
      [shown_bubble.is_a?(engine::Bubble), options[:point], options[:pin] ? options[:pin][:image] : nil]
    end
    $game_message.clear
    $game_message.face_name = ""
    slime.character_name = ""
    bare = page.call("Nobody sees me.").instance_variable_get(:@options)
    slime.character_name = "Slime"
    check("a speaker whose figure does not show speaks from a bubble in a screen half, the face in the pin's head alone, none without a picture " \
          "[off the screen, see-through, opacity 0, erased: bubble, points, head; erased without a face: points, head]",
          standing + [[bare[:point], bare[:pin]]], [[true, false, :face]] * 4 + [[false, nil]])

    # Off the screen she speaks from the left half, her pin's head on the bubble's top corner toward
    # the screen's middle, with no point.
    $game_message.clear
    $game_message.face_name = "Slime_face"
    slime.screen_x = 2000
    half = page.call("Over here!")
    slime.screen_x = 320
    hung_at = half.send(:pin_frame, half.send(:drawn_place))
    check("off the screen her bubble stands in the left half, the pin's head on its top corner toward the middle, no point [right of its middle, at its top, pointer]",
          [hung_at[4] > half.rect.width / 2, hung_at[5] == hung_at[1], half.send(:pointer_look, half.send(:drawn_place))], [true, true, :head])

    # She turns see-through while her bubble shows: it stays where it was, shown, its pin's head
    # alone; as she shows again, its pin points at her again.
    $game_message.clear
    $game_message.face_name = "Slime_face"
    followed = page.call("Now you see me.")
    before = followed.base_surface.instance_variable_get(:@sprite)
    place = [before.x, before.y]
    slime.transparent = true
    3.times do
      frame
      Graphics.update
    end
    after = followed.base_surface.instance_variable_get(:@sprite)
    staying = followed.send(:pointer_look, followed.send(:followed_side))
    slime.transparent = false
    2.times { frame }
    check("a bubble whose speaker stops showing stays where it was, shown, its pin's head alone, and points again as they show [place kept, hidden, pointer; pointer again]",
          [[after.x, after.y] == place, followed.instance_variable_get(:@hidden) ? true : false, staying, followed.send(:pointer_look, followed.send(:followed_side))],
          [true, false, :head, :pin])
  end
end
