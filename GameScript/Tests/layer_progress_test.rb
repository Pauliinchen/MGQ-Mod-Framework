#----------------------------------------------------------------
#  layer_progress_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-23: Covered two split bars filling their box from edge to edge, the second taking the odd pixel
#                            - Stood in for the box a bitmap rounds at the real pixels, which a bar now takes its edges from
#      Paulinchen  2026-12-22: Covered a bar's border one real pixel thick meeting its fill at a factor of 1.5
#      Paulinchen  2026-12-21: Covered a bar's thickness rounded to the nearest real pixel
#                            - Covered two bars split from one box touching each other with no seam wherever they lie
#                            - Covered bars drawn on whole real pixels at a UI factor of 1.82, drawn whole or anew in part, and a bar
#                              filled from the bottom
#      Paulinchen  2026-12-10: Covered the options of a live bar worked out only once its live values change, and a value text
#                              that turns from live to plain on a render
#      Paulinchen  2026-11-09: Covered a bar whose border is a shade of its live fill color
#                            - Covered the refusal of framed:, which border: replaces
#      Paulinchen  2026-11-07: Covered the fill of a bar that drains as it falls, rises at once and drops at once without animations
#                            - Placed the parts a test places inside the content of their root, which draws only there
#      Paulinchen  2026-11-06: Covered a line of gold that shows the first of its texts that fits
#      Paulinchen  2026-11-05: Created
#
#----------------------------------------------------------------

# Covers progress of the UI layer (design v2 section 5.4) in a booted game against FakeTree, through
# a mod's camp HUD and a stand-in for C#'s clock: an HP bar bound to the leader's live HP with its
# label and its value, whose fill drains as it falls and whose loss stays as a trail, a thin bar of a wait whose length nobody knows, whose stripe sweeps along it,
# a line of the party's gold that shows the first of its ever shorter texts that fits its room,
# and a thin MP bar whose border is a darker shade of its live fill color; framed: is refused,
# naming border:. At a UI factor of 1.82 the MP bar draws equally thick wherever it lies, on the
# same real pixels drawn whole or anew in part, and a narrow bar fills from the bottom.

require_relative "layer_support"

CAMP_BARS = <<-RUBY
  module Camp_Bars
    UI = Mod_Framework::UI

    class Bars < UI::Component
      def render
        hud anchor: :top_left, id: :camp_bars, fade: false do
          progress value: -> { $camp_hp }, max: 252, label: "HP", value_text: -> { "\#{$camp_hp} / 252" }, trail: true, id: :camp_hp, width: 200
          progress indeterminate: true, size: :small, id: :camp_wait, width: 200
          text -> { ["Gold: \#{$camp_gold} G", "\#{$camp_gold} G", "\#{$camp_gold / 1000}k"] }, id: :camp_gold
          progress value: 40, color: -> { $camp_mp_color }, border: :shade, size: :small, id: :camp_mp, width: 200
          progress value: 25, fill_from: :bottom, border: false, id: :camp_side, width: 6
          progress value: 100, color: "#C04040", fill_from: :bottom, border: false, id: :camp_hp_half, width: 4, split: [0, 2]
          progress value: 100, color: "#4040C0", fill_from: :bottom, border: false, id: :camp_mp_half, width: 4, split: [1, 2]
        end
      end
    end
  end
RUBY

in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  $clock_ms = 0
  fake.answer("notices.clock") { |_request| $clock_ms }
  boot_tree(fake) do
    ui = Mod_Framework::UI
    load_mod("Patch/Camp_Bars.rb", CAMP_BARS)
    $camp_hp = 189
    $camp_gold = 12345
    $camp_mp_color = "#40C080"
    frame
    ui.show(Camp_Bars::Bars)
    frame
    Graphics.update
    root = ui::Engine::Layer.tops.last.root.engine
    hp = root.find(:camp_hp)
    wait = root.find(:camp_wait)
    drawn = lambda { root.base_surface.bitmap.texts.map { |text| text[2] } }

    # The HP bar is filled to 189 of 252 and draws HP at its left and the numbers at its right.
    check("the HP bar's rate", hp.rate.round(2), 0.75)
    check("its texts drawn", drawn.call & ["HP", "189 / 252"], ["HP", "189 / 252"])

    # A hit drains the fill down over the clock's seconds while what was lost stays as a trail for
    # its two seconds, and the numbers follow at once; a rise shows at once and ends both.
    state = lambda do
      frame
      Graphics.update
      fill = hp.instance_variable_get(:@fill)
      [fill && fill.round(2), hp.instance_variable_get(:@trail), hp.value]
    end
    $camp_hp = 63
    hit = state.call
    $clock_ms = 50
    draining = state.call
    $camp_hp = 31
    again = state.call
    $clock_ms = 1000
    drained = state.call
    $camp_hp = 189
    risen = state.call
    check("the HP bar's [fill, trail, value text] at a hit, 50 ms on, at a second hit then, 1 second on and after a rise",
          [hit, draining, again, drained, risen],
          [[0.75, 0.75, "63 / 252"], [0.57, 0.75, "63 / 252"], [0.57, 0.75, "31 / 252"], [nil, 0.75, "31 / 252"], [nil, nil, "189 / 252"]])

    # With the Animations row Off a hit takes the fill down at once.
    ui::Engine::Animations.turn(false)
    $camp_hp = 63
    off = state.call
    ui::Engine::Animations.turn(true)
    check("the HP bar's fill at a hit while animations are off", off[0], nil)

    # The wait bar is 4 pixels high without texts, and its stripe moves on from frame to frame.
    check("the wait bar's size", tree.nodes[wait.node][:props]["size"], [200, 4])
    tree.rects[wait.node] = [root.content_rect.x, 40, 200, 4]
    frame
    stripe = lambda do
      Graphics.update
      root.base_surface.bitmap.fills.select { |fill| fill[1] == 41 && fill[3] == 2 && fill[2] < 198 }.last
    end
    before = stripe.call
    10.times { frame }
    after = stripe.call
    check("the stripe ten frames on reaches further right", before && after && after[0] + after[2] > before[0] + before[2], true)

    # The gold line shows its whole text where it has the room, a shorter one where the HUD is
    # narrower, with the whole text as its tooltip, and the shortest where none fits.
    gold = root.find(:camp_gold)
    gold_drawn = lambda do |width|
      tree.rects[gold.node] = [root.content_rect.x, 50, width, 24]
      2.times { frame }
      Graphics.update
      [root.base_surface.bitmap.texts.select { |text| text[1] == 50 }.last[2], gold.tooltip]
    end
    check("the gold line 300, 100 and 40 pixels wide [text drawn, tooltip]", [gold_drawn.call(300), gold_drawn.call(100), gold_drawn.call(40)],
          [["Gold: 12345 G", nil], ["12345 G", "Gold: 12345 G"], ["12k", "Gold: 12345 G"]])

    # The MP bar's border of one pixel is a darker shade of its fill, and follows its live color.
    mp = root.find(:camp_mp)
    tree.rects[mp.node] = [root.content_rect.x, 80, 200, 8]
    mp_drawn = lambda do
      2.times { frame }
      Graphics.update
      fills = root.base_surface.bitmap.fills
      [fills.select { |fill| fill[1] == 81 && fill[3] == 6 && fill[2] == 79 }.last[4], fills.select { |fill| fill[1] == 80 && fill[2] == 200 && fill[3] == 1 }.last[4]]
    end
    green = mp_drawn.call
    $camp_mp_color = "#C04040"
    red = mp_drawn.call
    check("the MP bar's [fill, border] in green and once its color turned red", [green, red],
          [[[64, 192, 128, 255], [32, 96, 64, 255]], [[192, 64, 64, 255], [96, 32, 32, 255]]])

    # At a UI factor of 1.82 the bars land on the screen's real pixels by their own sizes: the MP bar
    # 4 px high is 7 real pixels high at ten places a pixel apart, and the narrow bar filled from the
    # bottom fills the lowest quarter of its track, inside it. At 1.5 the MP bar's fill meets its
    # border of one pixel, with no line of the well between. Every picture stands in for one at the
    # factor, taking boxes in the game's pixels, and the root's picture is read after each draw.
    $factor = 1.82
    Bitmap.send(:define_method, :mf_scale_value) { $factor }
    Bitmap.send(:define_method, :mf_cover) { |x, y, width, height, source| blt(x, y, source, Rect.new(0, 0, width, height)) }
    Bitmap.send(:define_method, :mf_outline) do |x, y, width, height|
      left, top, across, down = Mod_Framework::Screen::Layer.box(x, y, width, height, $factor)
      [left, top, left + across - 1, 1, top + down - 1, 1]
    end
    Bitmap.send(:define_method, :mf_real_box) do |x, y, width, height|
      layer = Mod_Framework::Screen::Layer
      away_x, away_y = (respond_to?(:mf_away) && mf_away) || [0, 0]
      left, top, across, down = layer.box(x + away_x, y + away_y, width, height, $factor)
      [left - layer.real(away_x, $factor), top - layer.real(away_y, $factor), across, down]
    end
    Bitmap.send(:define_method, :mf_native_fill_rect) { |x, y, width, height, color| fill_rect(*[x, y, width, height].map { |each| each / $factor.to_f } + [color]) }
    real_boxes = lambda do |part, x, y, width, height|
      root.base_surface.bitmap.clear
      tree.rects[part.node] = [x, y, width, height]
      2.times { frame }
      Graphics.update
      bitmap = root.base_surface.bitmap
      left = x - root.base_surface.x
      top = y - root.base_surface.y
      inside = bitmap.fills.select { |fill| fill[0] > left - 1 && fill[0] < left + width && fill[1] > top - 1 && fill[1] < top + height }
      inside.map { |fill| Mod_Framework::Screen::Layer.box(fill[0], fill[1], fill[2], fill[3], $factor) + [fill[4]] }
    end
    thick = (100...110).map { |y| real_boxes.call(mp, root.content_rect.x, y, 200, 4).max_by { |box| box[2] * box[3] }[3] }.uniq
    side = real_boxes.call(root.find(:camp_side), root.content_rect.x + 150, 60, 6, 30)
    track, filled = side.max_by { |box| box[3] }, side.min_by { |box| box[3] }
    check("the MP bar's real height at ten places at a factor of 1.82", thick, [7])
    thin = (100...110).map { |y| real_boxes.call(mp, root.content_rect.x, y, 200, 2).max_by { |box| box[2] * box[3] }[3] }.uniq
    check("the MP bar 2 px high at ten places at a factor of 1.82: 3.64 real pixels rounded to the nearest", thin, [4])
    check("the narrow bar's fill from the bottom [same bottom, quarter of the track, inside it]",
          [filled[1] + filled[3] == track[1] + track[3], filled[3] == (track[3] * 0.25).round, filled[0] >= track[0] && filled[0] + filled[2] <= track[0] + track[2]],
          [true, true, true])

    # Two bars split from one box 4 px wide, as the HP and MP bars of a party frame, touch each other
    # with no seam and fill the box from edge to edge, the second taking the pixel an even split
    # leaves over, at ten places at each factor, also at 1.2, where each rounded in its own box would
    # leave a gap.
    halves = [root.find(:camp_hp_half), root.find(:camp_mp_half)]
    split = [0.9, 1.2, 1.82].map do |factor|
      $factor = factor
      (150...160).map do |x|
        first, second = halves.zip([[192, 64, 64, 255], [64, 64, 192, 255]]).map do |part, color|
          real_boxes.call(part, root.content_rect.x + x, 60, 4, 30)
          fill = root.base_surface.bitmap.fills.select { |each| each[4].map { |value| value.to_i } == color }.last
          Mod_Framework::Screen::Layer.box(fill[0], fill[1], fill[2], fill[3], factor)
        end
        near, _top, span = Mod_Framework::Screen::Layer.box(root.content_rect.x + x - root.base_surface.x, 0, 4, 1, factor)
        [second[0] - first[0] - first[2], [0, 1].include?(second[2] - first[2]), first[0] == near, second[0] + second[2] == near + span]
      end.uniq
    end
    $factor = 1.82
    check("two split bars at ten places at factors of 0.9, 1.2 and 1.82 [the gap between them, the second as thick or a pixel " \
          "thicker, starting on the box's near edge, ending on its far edge]",
          split, [[[0, true, true, true]]] * 3)

    # Drawn anew on a spare picture of a part of the root's picture, which is copied in at the part's
    # rounded place, the MP bar's track lands on the same real pixels as drawn whole, wherever the
    # part starts.
    tree.rects[mp.node] = [root.content_rect.x, 100, 200, 4]
    2.times { frame }
    surface = root.base_surface
    track_of = lambda do |picture, x, y|
      mp.draw(Mod_Framework::UI::Engine::Canvas.new(mp, Mod_Framework::UI::Engine::Scratch.surface(picture, surface.x + x, surface.y + y, surface.x, surface.y)))
      box = picture.fills.map { |fill| Mod_Framework::Screen::Layer.box(fill[0], fill[1], fill[2], fill[3], $factor) }.max_by { |each| each[2] * each[3] }
      [box[0] + (x * $factor).round, box[1] + (y * $factor).round, box[2], box[3]]
    end
    whole = track_of.call(Bitmap.new(400, 300), 0, 0)
    spots = (1..9).map { |away| track_of.call(Bitmap.new(400, 300), away, away) }.uniq
    check("the MP bar's real track drawn anew from nine places, as drawn whole", spots, [whole])
    $factor = 1.5
    meeting = (100...104).map do |y|
      boxes = real_boxes.call(mp, root.content_rect.x, y, 200, 8)
      fill = boxes.find { |box| box[4] == [192, 64, 64, 255] }
      ring = boxes.select { |box| box[4] == [96, 32, 32, 255] }
      track = boxes.max_by { |box| box[2] * box[3] }
      inner_top = ring.select { |box| box[1] == track[1] }.map { |box| box[1] + box[3] }.max
      inner_bottom = ring.select { |box| box[1] + box[3] == track[1] + track[3] }.map { |box| box[1] }.min
      inner_left = ring.select { |box| box[0] == track[0] && box[3] > box[2] }.map { |box| box[0] + box[2] }.max
      fill[1] <= inner_top && fill[1] + fill[3] >= inner_bottom && fill[0] <= inner_left
    end
    check("the MP bar's fill reaches its border at four places at a factor of 1.5", meeting.uniq, [true])
    [:mf_scale_value, :mf_cover, :mf_outline, :mf_native_fill_rect].each { |name| Bitmap.send(:remove_method, name) }

    # The HP bar's options are worked out once while its live values answer as before, and anew the
    # frame the HP changes.
    find_part = lambda do |item, id|
      return item if item.is_a?(ui::Engine::Layer::Part) && item.node.params[:id] == id

      item.children.each do |child|
        found = find_part.call(child, id)
        return found if found
      end
      nil
    end
    bar = find_part.call(ui::Engine::Layer.tops.last.root, :camp_hp)
    kept = bar.options
    4.times { state.call }
    check("the HP bar's options while its HP stays", bar.options.equal?(kept), true)
    $camp_hp = 120
    state.call
    check("the HP bar after its HP changed [new options, value text]", [bar.options.equal?(kept), hp.value], [false, "120 / 252"])

    # A bar whose value text turns from live to plain as the party rests keeps the plain text once
    # its live value changes afterwards.
    load_mod("Patch/Camp_Rest.rb", <<-RUBY)
      module Camp_Rest
        class Bar < Mod_Framework::UI::Component
          watch { $camp_resting }

          def render
            hud anchor: :bottom_left, id: :camp_rest, fade: false do
              progress value: -> { $camp_sp }, max: 100, value_text: ($camp_resting ? "Resting" : -> { "\#{$camp_sp} SP" }), id: :camp_sp, width: 200
            end
          end
        end
      end
    RUBY
    $camp_sp = 10
    $camp_resting = false
    ui.show(Camp_Rest::Bar)
    sp_text = lambda do
      2.times do
        frame
        Graphics.update
      end
      ui::Engine::Layer.tops.last.root.engine.find(:camp_sp).value
    end
    live = sp_text.call
    $camp_resting = true
    resting = sp_text.call
    $camp_sp = 20
    check("the rest bar's value text live, resting and once its value changed while resting",
          [live, resting, sp_text.call], ["10 SP", "Resting", "Resting"])

    refusal = begin
      ui::Engine::Declarations[:progress].take([{ :value => 40, :framed => true }])
      nil
    rescue ui::Engine::MarkupError => e
      e.message
    end
    check("framed: is refused, naming border:", [refusal.to_s.include?("takes no framed:"), refusal.to_s.include?("border:")], [true, true])
  end
end
