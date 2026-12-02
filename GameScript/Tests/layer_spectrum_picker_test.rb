#----------------------------------------------------------------
#  layer_spectrum_picker_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-02: Checked that a dark color leaves the color field at full value
#                            - Created
#
#----------------------------------------------------------------

# Covers color_picker spectrum: true of the UI layer in a booted game against FakeTree, through a
# mod's banner color box, as a player uses the picker of Windows 11: a press in the color field
# picks its hue and saturation, the brightness bar its value, the field staying at full value, the
# "#RRGGBB" field takes six digits and buzzes at anything else, the mode select switches the number fields to HSV, and a number
# typed there picks its color; every part shows the color picked.

require_relative "layer_support"

BANNER_COLOR = <<-RUBY
  module Banner_Color
    UI = Mod_Framework::UI

    class BannerColorWindow < UI::Component
      state :banner, "#FFFFFF"

      def render
        window "Banner color" do
          color_picker "Banner color", bind: :banner, swatches: false, spectrum: true
        end
      end
    end
  end
RUBY

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree)) do
    ui = Mod_Framework::UI
    engine = ui::Engine
    load_mod("Patch/Banner_Color.rb", BANNER_COLOR)
    frame
    ui.open(Banner_Color::BannerColorWindow)
    frame
    Graphics.update
    box = engine::Layer.tops.last.mount.component
    planes = nodes_of(tree, "plane").reject { |node| engine::Tree.component(node).is_a?(engine::Hive) }
    field, bar = planes.map { |node| engine::Tree.component(node) }
    spectrum = field.parent.parent
    hex, numbers = engine::Tree.component(nodes_of(tree, "text_field").first), nodes_of(tree, "numeric_field").map { |node| engine::Tree.component(node) }
    check("the picker as it opens [field and bar shapes, white's spot on the field, the bar's, the text, red green blue]",
          [tree.nodes[planes[0]][:props]["plane"], tree.nodes[planes[1]][:props]["plane"], field.spot, bar.spot, hex.text, numbers.map { |number| number.value }],
          [["grid", 361, 101, 5], ["grid", 1, 101, 5], 100 * 361, 0, "#FFFFFF", [255, 255, 255]])

    # A press at hue 240, saturation 100 picks blue at once.
    tell(tree, [[planes[0], "pick", 240]])
    check("after a press on blue [state, text, red green blue]", [box.banner, hex.text, numbers.map { |number| number.value }], ["#0000FF", "#0000FF", [0, 0, 255]])

    # Down on the bar steps the value from 100 to 95: the hue and saturation stay.
    tell(tree, [[planes[1], "spot", 5]])
    check("after Down on the brightness bar [state, the field's spot]", [box.banner, field.spot], ["#0000F2", 240])

    # Six digits typed take their color; anything else buzzes and keeps it.
    hex.emit(:submit, "8F002D")
    frame
    check("after #8F002D typed [state]", box.banner, "#8F002D")

    # The dark color leaves the field at full value, as the Windows 11 picker draws it: the
    # brightness bar alone darkens the color.
    painted = []
    colors = engine::Colors.singleton_class
    colors.send(:alias_method, :probe_hsv, :hsv)
    colors.send(:define_method, :hsv) { |hue, saturation, value| painted << value; probe_hsv(hue, saturation, value) }
    field.instance_variable_set(:@sheet, nil)
    field.send(:sheet, Struct.new(:width, :height, :real_scale).new(4, 4, 1))
    colors.send(:alias_method, :hsv, :probe_hsv)
    check("a dark color leaves the color field at full value, the brightness bar alone darker [the values the field paints, the bar's spot]",
          [painted.uniq, bar.spot], [[100], 44])
    $sounds = []
    hex.emit(:submit, "8F00")
    frame
    check("after 8F00 typed [state, the text put back]", [box.banner, hex.text], ["#8F002D", "#8F002D"])

    # HSV: the numbers show hue, saturation and value; a value typed picks its color.
    engine::Tree.component(nodes_of(tree, "button").find { |node| engine::Tree.component(node).is_a?(engine::Dropdown) }).emit(:change, ["HSV"])
    frame
    check("in HSV [names, numbers]", [numbers.map { |number| number.parent.children.last.text }, numbers.map { |number| number.value }],
          [["Hue", "Saturation", "Value"], [341, 100, 56]])
    numbers[2].value = 100
    numbers[2].emit(:change, 100)
    frame
    check("after Value 100 typed [state, the bar's spot]", [box.banner, bar.spot], ["#FF0051", 0])
    check("the spectrum keeps its hue for black [hue after black]", (spectrum.value = "#000000") && spectrum.hsv[0], 341)
  end
end
