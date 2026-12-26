#----------------------------------------------------------------
#  layer_avatar_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-26: Checked that a face in a square is made at its square's real pixels, whatever scale drew it before
#      Paulinchen  2026-12-23: Checked that a round avatar with an odd side draws its plate on its picture's rows inside its square
#      Paulinchen  2026-11-09: Checked that a face in a square shrinks whole in one stretch
#      Paulinchen  2026-11-07: Created
#
#----------------------------------------------------------------

# Covers the avatar of the UI layer in a booted game against FakeTree, through a mod's HUD box of
# the party's leader: the leader's face in a square, scaled once from its sheet to the square's real
# pixels at every scale, that follows the leader as the party's order changes, and the second
# member's map sprite in a circle, cut row by row to the circle and scaled by whole steps.

require_relative "layer_support"

LEADER_BOX = <<-RUBY
  module Leader_Box
    UI = Mod_Framework::UI

    class Leader < UI::Component
      def render
        hud id: :leader_box, anchor: :top_left do
          avatar character: :party_leader, image: :face, shape: :box, size: :large
          avatar character: :party_member, index: 1, image: :sprite
        end
      end
    end
  end
RUBY

# A character with a face and a map sprite.
Hero = Struct.new(:id, :name, :face_name, :face_index, :character_name, :character_index)

# The party, whose order the player changes in the game's formation.
class LeaderParty
  # @return [Array<Hero>] Its members, the leader first.
  attr_reader :members

  # Makes the party.
  #
  # @param members [Array<Hero>] Its members.
  def initialize(members)
    @members = members
  end

  # @return [Hero] Its leader.
  def leader
    @members.first
  end

  # Swaps two members, as the game's formation does.
  def swap_order(one, other)
    @members[one], @members[other] = @members[other], @members[one]
  end
end

in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  made = []
  fake.answer("ui.picture.scaled_copy") do |request|
    made << request[3, 4] + request[8, 2]
    true
  end
  boot_tree(fake) do
    ui = Mod_Framework::UI
    luka = Hero.new(1, "Luka", "Luka_face", 0, "Luka_walk", 0)
    alice = Hero.new(2, "Alice", "Alice_face", 1, "$Alice_walk", 0)
    $game_party = LeaderParty.new([luka, alice])
    faces = Bitmap.new(384, 384)
    walk = Bitmap.new(96, 128)
    # Only a figure of 12 by 30 pixels in the standing frame is not see-through.
    def walk.get_pixel(x, y); Color.new(0, 0, 0, x >= 42 && x < 54 && y >= 1 && y < 31 ? 255 : 0); end
    Cache.define_singleton_method(:face) { |_name| faces }
    Cache.define_singleton_method(:character) { |_name| walk }
    load_mod("Patch/Leader_Box.rb", LEADER_BOX)
    frame

    ui.show(Leader_Box::Leader)
    frame
    Graphics.update
    leader, member = nodes_of(tree, "picture").map { |node| ui::Engine::Tree.component(node) }
    check("the box shows the leader's face, large and square; the circle the second member's sprite",
          [leader.actor, leader.image, leader.shape, leader.measure, member.actor, member.image, member.shape, member.measure],
          [luka, :face, :box, [96, 96], alice, :sprite, :circle, [48, 48]])
    tree.rects[leader.node] = [8, 8, 96, 96]
    tree.rects[member.node] = [8, 108, 48, 48]
    frame
    Graphics.update
    rows = lambda do |avatar|
      left = avatar.rect.x - avatar.surface.x
      avatar.surface.bitmap.copies.select { |x, _y, source| source.equal?(avatar.actor == alice ? walk : faces) && x >= left && x < left + avatar.rect.width }
    end
    corner = [leader.rect.x - leader.surface.x, leader.rect.y - leader.surface.y]
    whole = leader.surface.bitmap.copies.select { |_x, _y, source| [source.width, source.height] == [96, 96] }.map { |x, y, _source| [x, y] }
    check("the square face is one copy at the square's corner [places, rows drawn from the sheet]", [whole, rows.call(leader).size], [[corner], 0])

    # The sprite stands in the circle at whole steps: 30 pixels high fit once, its rows inside the
    # circle's spans.
    drawn = rows.call(member)
    spans = ui::Engine::Avatar.rows(:circle, 48)
    inside = drawn.all? { |x, y| span = spans[y - (member.rect.y - member.surface.y)]; x - (member.rect.x - member.surface.x) >= span[0] }
    check("the sprite draws its 30 rows once, each inside the circle [rows, inside]", [drawn.size, inside], [30, true])

    # A circle 47 pixels across, as a list cell cut at its edge gives, draws its plate inside its own
    # square on the rows its picture is cut to, its middle half a pixel off the grid.
    tree.rects[member.node] = [8, 108, 47, 47]
    frame
    Graphics.update
    well = member.palette.drawn(member.palette.now(:well)).to_a
    corner_x, corner_y = member.rect.x - member.surface.x, member.rect.y - member.surface.y
    plate = member.surface.bitmap.fills.select { |_x, _y, _width, height, color| height == 1 && color.to_a == well }.last(47)
    check("a circle 47 pixels across draws its plate on its picture's rows inside its square [left, row and width of each plate row]",
          plate.map { |x, y, width| [x - corner_x, y - corner_y, width] }.sort_by { |each| each[1] },
          ui::Engine::Avatar.rows(:circle, 47).each_with_index.map { |(left, width), row| [left, row, width] })

    # A screen at 640x480, one at a UI scale of 1.8045 and the first again draw the same face 48 wide:
    # every copy comes from the face's own sheet, none from the copy another scale made, and lands
    # pixel by pixel in the 86 or 87 real pixels the square's edges round to where it lies.
    tree.rects[leader.node] = [8, 8, 48, 48]
    frame
    Graphics.update
    landed = []
    def faces.mf_scale_value; 1; end
    Bitmap.send(:define_method, :mf_scale_value) { $factor }
    Bitmap.send(:define_method, :mf_box) { |x, y, width, height| Mod_Framework::Screen::Layer.box(x, y, width, height, $factor) }
    Bitmap.send(:define_method, :mf_native_blt) { |x, y, _source, part, _opacity = 255| landed << [x, y, part.width, part.height] }
    made.clear
    [[1, 19], [1.8045, 19], [1.8045, 22], [1, 19]].each do |factor, left|
      $factor = factor
      leader.draw(ui::Engine::Canvas.new(leader, ui::Engine::Scratch.surface(Bitmap.new(200, 200), leader.rect.x - left, leader.rect.y, 0, 0)))
    end
    [:mf_scale_value, :mf_box, :mf_native_blt].each { |name| Bitmap.send(:remove_method, name) }
    check("the face is made from its sheet for each scale and lands pixel by pixel in its square [the copies made after the first, places]",
          [made, landed], [[[0, 0, 96, 96, 87, 87], [0, 0, 96, 96, 48, 48]], [[19, 0, 48, 48], [34, 0, 87, 87], [40, 0, 86, 87], [19, 0, 48, 48]]])

    # The player puts Alice in front: the box follows the new leader.
    $game_party.swap_order(0, 1)
    ui::Engine::Serials.bump(:party)
    frame
    Graphics.update
    leader, member = nodes_of(tree, "picture").map { |node| ui::Engine::Tree.component(node) }
    check("the box follows the new leader, the circle the new second member", [leader.actor, member.actor], [alice, luka])
  end
end
