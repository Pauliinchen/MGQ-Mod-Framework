#----------------------------------------------------------------
#  layer_text_fit_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Checked that a cut name squeezed without copies of its characters goes to draw_text in one
#                            - Covered the tooltip's text, drawn whole in a box even around it
#      Paulinchen  2026-11-09: Covered a name narrowed with fit: :narrow, which gives up its room and is cut with its whole text as its tooltip
#                            - Created
#
#----------------------------------------------------------------

# Covers a text's fit: in a booted game against FakeTree, through a mod's box of a speaker's name
# too long for its line, as Battle Dialogue draws it: with fit: :squeeze the whole name goes to the
# game's draw_text in the line's width, which draws it narrower; with fit: :narrow the name gives up
# its room in a row and is cut past 85% of its width, its whole text its tooltip; without either the
# name is cut with "...". The cut name's tooltip shows it whole, in a box even around it, at scale 1
# and where the font draws narrower than it measures.

require_relative "layer_support"

NAME_BOX = <<-RUBY
  module Name_Box
    UI = Mod_Framework::UI

    class Box < UI::Component
      def render
        hud at: [8, 88], frame: false do
          text "Alma Elma, Queen Succubus", fit: :squeeze, id: :squeezed
          text "Alma Elma, Queen Succubus", id: :cut
          text "Alma Elma, Queen Succubus", fit: :narrow, id: :narrowed
        end
      end
    end
  end
RUBY

# The texts drawn with draw_text and the width and height of the box each was drawn into.
module DrawnWidths
  def draw_text(x, y, width, height, text, align = 0)
    ($drawn_widths ||= []) << [text, width, height]
    super
  end
end
Bitmap.prepend(DrawnWidths)

# The scale a picture draws at, and its texts there a seventh narrower than they measure, as the
# game's font at size 16 draws them at most scales; its frame's lines lie as at scale 1.
module DrawnNarrower
  # Tells the picture's scale.
  #
  # @return [Integer] The scale.
  def mf_scale_value
    2
  end

  # Tells how wide a text draws, a seventh narrower than it measures.
  #
  # @param text [String] The text.
  # @return [Integer] The width.
  def mf_drawn_width(text)
    text_size(text).width * 6 / 7
  end

  # Tells where the four lines of a rectangle's outline lie.
  #
  # @param left [Integer] The rectangle's left.
  # @param top [Integer] Its top.
  # @param width [Integer] Its width.
  # @param height [Integer] Its height.
  # @return [Array<Integer>] The left, the top, the right and its width, the bottom and its height.
  def mf_outline(left, top, width, height)
    [left, top, left + width - 1, 1, top + height - 1, 1]
  end

  # Notes a fill at the picture's own pixels as any other.
  def mf_native_fill_rect(*args)
    fill_rect(*args)
  end
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree)) do
    ui = Mod_Framework::UI
    load_mod("Patch/Name_Box.rb", NAME_BOX)
    frame

    ui.show(Name_Box::Box)
    root = ui::Engine::Layer.tops.last.root.engine
    tree.rects[root.node] = [8, 88, 100, 90]
    tree.rects[root.find(:squeezed).node] = [8, 88, 100, 30]
    tree.rects[root.find(:cut).node] = [8, 118, 100, 30]
    tree.rects[root.find(:narrowed).node] = [8, 148, 40, 30]
    $drawn_widths = []
    frame

    whole = $drawn_widths.select { |text, _width| text == "Alma Elma, Queen Succubus" }
    cut = $drawn_widths.map { |text, _width| text }.grep(/\.\.\.\z/)
    check("the squeezed name goes whole to draw_text in its line's width, the other two each cut and in one [whole, cut]",
          [whole.map { |_text, width| width }, cut.size == 2 && cut.all? { |text| "Alma Elma, Queen Succubus".start_with?(text.strip.chomp("...")) }], [[100], true])
    narrowed = root.find(:narrowed)
    check("the narrowed name gives up its room, is cut past its narrowest and keeps its whole text as its tooltip [shrinks, tooltip]",
          [tree.nodes[narrowed.node][:props]["shrink"], narrowed.tooltip], [true, "Alma Elma, Queen Succubus"])

    # The engine squeezes a text into a box less than two pixels wider than the text, and cuts its
    # feet in one as high as the font alone.
    name = "Alma Elma, Queen Succubus"
    tooltip = lambda do
      $drawn_widths = []
      ui::Engine::Tooltip.show(narrowed, 100, 100)
      picture = ui::Engine::Tooltip.instance_variable_get(:@sprite).bitmap
      text, room, height = $drawn_widths.last
      [text.strip, room >= picture.text_size(text).width + 2 && height == ui::SMALL_LINE_HEIGHT, picture.texts.last[0], picture.width]
    end
    measured = ui::Engine::LabelCache.width(name, ui::Engine::Style::SMALL_SIZE)
    whole = tooltip.call
    Bitmap.send(:include, DrawnNarrower)
    narrower = tooltip.call
    check("the cut name's tooltip draws it whole with the same room at both sides, also where it draws narrower than it measures " \
          "[text, room to draw it unsqueezed and uncut, left, box width]",
          [whole, narrower.values_at(0, 2, 3)], [[name, true, 6, measured + 12], [name, 6, measured * 6 / 7 + 12]])
  end
end
