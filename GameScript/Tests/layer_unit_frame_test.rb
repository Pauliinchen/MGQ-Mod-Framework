#----------------------------------------------------------------
#  layer_unit_frame_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-21: Created
#
#----------------------------------------------------------------

# Covers unit_frame of the UI layer in a booted game against FakeTree, through a mod's hud of the
# party's leader that the player resizes: at its default step the frame shows the leader's face in
# a 60 px square beside a 16 px name, the level and the HP numbers; at step 6 kept Small it shows
# the map sprite in a 72 px square beside a 24 px name, with bars of no text.

require_relative "layer_support"

LEADER_FRAME = <<-RUBY
  module Leader_Frame
    UI = Mod_Framework::UI

    class Frame < UI::Component
      watch { [$frame_width, $frame_look] }

      def render
        hud anchor: :top_left, id: :leader_frame, fade: false, width: UI.unit_frame_width, resizable: :width, sizes: UI.unit_frame_steps do
          unit_frame step_width: $frame_width, look: $frame_look, picture: :party_leader, name: -> { "Luka" }, level: -> { 42 },
                     hp: -> { [189, 252] }, mp: [40, 80], id: :leader_unit
        end
      end
    end
  end
RUBY

# What C#'s UnitFrameSteps answers at step 3 Auto and step 6 kept Small.
UNIT_FRAME_FACTS = {
  [nil, "auto"] => { "step" => 3, "width" => 240, "default" => 240, "large" => true, "name" => 16, "level" => 14, "bar_text" => 14, "bar" => 12,
                     "level_bar" => 4, "level_gap" => 2, "picture_gap" => 6, "row_gap" => 2, "line" => "step 3 (240 px), Large (Auto)",
                     "steps" => [[170, 0, "step 1"], [204, 0, "step 2"], [240, 0, "step 3"], [288, 0, "step 4"], [336, 0, "step 5"], [384, 0, "step 6"]] },
  [384, "small"] => { "step" => 6, "width" => 384, "default" => 170, "large" => false, "name" => 24, "level" => 20, "bar_text" => 20, "bar" => 18,
                      "level_bar" => 7, "level_gap" => 2, "picture_gap" => 10, "row_gap" => 4, "line" => "step 6 (384 px), Small (Small)", "steps" => [] }
}

in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  asked = []
  fake.answer("ui.unit_frame.look") do |request|
    asked << [request["width"], request["look"]]
    UNIT_FRAME_FACTS[[request["width"], request["look"]]]
  end
  boot_tree(fake) do
    ui = Mod_Framework::UI
    load_mod("Patch/Leader_Frame.rb", LEADER_FRAME)
    frame
    ui.show(Leader_Frame::Frame)
    frame
    Graphics.update
    root = ui::Engine::Layer.tops.last.root.engine
    square = lambda { root.find(:leader_unit).children[0].children[0] }
    name = lambda { root.find(:leader_unit).children[0].children[1].children[0].children[0] }
    texts = lambda { root.base_surface.bitmap.texts.map { |text| text[2] } }
    option = lambda { |part, key| part.instance_variable_get(:@options)[key] }

    check("the hud starts at the default width and lists the six steps", [ui.unit_frame_width, ui.unit_frame_steps.map { |step| step[0] }],
          [240, [170, 204, 240, 288, 336, 384]])
    check("at its default step the face fills a 60 px square beside a 16 px name [side, picture, name's font]",
          [option.call(square.call, :width), option.call(square.call, :height), option.call(square.call.children[0], :image), option.call(name.call, :font_size)],
          [60, 60, :face, 16])
    check("its level bars stand a unit of spacing under the picture and the HP and MP bars, as the Leader HUD had them [layout, gap]",
          [option.call(root.find(:leader_unit), :layout), option.call(root.find(:leader_unit), :gap)], [:column, 4])
    check("the name, the level and the HP numbers are written", texts.call & ["Luka", "Lv 42", "189 / 252"], ["Luka", "Lv 42", "189 / 252"])

    $frame_width = 384
    $frame_look = :small
    frame
    Graphics.update
    check("at step 6 kept Small the map sprite fills a 72 px square beside a 24 px name [side, picture, name's font]",
          [option.call(square.call, :width), option.call(square.call.children[0], :image), option.call(name.call, :font_size)], [72, :sprite, 24])
    check("its bars carry no text", texts.call.include?("189 / 252"), false)
    check("C# was asked once for each width and look", asked.uniq.size == asked.size, true)
  end
end
