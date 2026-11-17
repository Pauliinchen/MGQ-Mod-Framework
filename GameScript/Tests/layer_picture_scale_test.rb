#----------------------------------------------------------------
#  layer_picture_scale_test.rb
#
#  Changelog:
#      Paulinchen  2026-11-18: Checked that a character's Library art trimmed to its figure plans the figure's size, its canvas
#                              scanned once for every part that shows it
#      Paulinchen  2026-11-09: Checked that many scaled faces redraw from their copies, each draw loading a new face sheet
#                            - Created
#
#----------------------------------------------------------------

# Covers scale: :auto of the UI layer's image and avatar in a booted game against FakeTree, through a
# mod's grid of a character: the map figure and the face avatar keep their proportions in C#'s tree,
# ask C# to plan their scaling to the room they get, the figure sharp by default and the face as its
# sampling: tells, and draw the picture scaled to the plan's size. A wall of more faces than a shared
# cache would hold redraws from the copies each part keeps, though Paradox loads each face sheet anew.
# A character's Library art, a figure in the middle of a canvas as large as the screen, trimmed to
# its figure, plans the figure's size, and a second part showing it scans the canvas no more.

require_relative "layer_support"

GRID = <<-RUBY
  module Party_Grid
    UI = Mod_Framework::UI

    class GridWindow < UI::Component
      param :hero

      def render
        window "Party", width: 300 do
          grid do
            grid_item(xs: 6) { image figure: hero, scale: :auto }
            grid_item(xs: 6) { avatar character: hero, scale: :auto, sampling: :sharp }
          end
        end
      end
    end

    class WallWindow < UI::Component
      param :members

      def render
        window "Wall" do
          members.each { |member| image face: member, scale: :auto }
        end
      end
    end

    class ArtWindow < UI::Component
      param :hero

      def render
        window "Art", width: 200 do
          image portrait: hero, trim: true, scale: :auto
        end
      end
    end
  end
RUBY

# A character with a face and a map sprite.
Pal = Struct.new(:id, :name, :face_name, :face_index, :character_name, :character_index)

in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  plans = []
  fake.answer("ui.picture.scale") do |request|
    plans << request
    width, height, room_width, room_height = request
    factor = [room_width.to_f / width, room_height.to_f / height].min
    [(width * factor).round, (height * factor).round, ["stretch", []], ["stretch", []]]
  end
  boot_tree(fake) do
    ui = Mod_Framework::UI
    luka = Pal.new(1, "Luka", "Luka_face", 0, "$Luka_walk", 0)
    faces = Bitmap.new(384, 384)
    walk = Bitmap.new(96, 128)
    # Only a figure of 12 by 30 pixels in the standing frame is not see-through.
    def walk.get_pixel(x, y); Color.new(0, 0, 0, x >= 42 && x < 54 && y >= 1 && y < 31 ? 255 : 0); end
    Cache.define_singleton_method(:face) { |_name| faces }
    Cache.define_singleton_method(:character) { |_name| walk }
    load_mod("Patch/Party_Grid.rb", GRID)
    frame

    ui.open(Party_Grid::GridWindow, hero: luka)
    frame
    figure, face = nodes_of(tree, "picture").map { |node| ui::Engine::Tree.component(node) }
    check("the figure and the face keep their proportions in C#'s tree", [figure, face].map { |part| tree.nodes[part.node][:props]["aspect"] }, [true, true])

    # C# gives each the width of its grid item and the height its proportions give.
    tree.rects[figure.node] = [8, 40, 72, 180]
    tree.rects[face.node] = [86, 40, 72, 72]
    frame
    Graphics.update
    check("each asks C# to plan its scaling to its room, the figure sharp by default, the face as its sampling: tells",
          plans.last(2), [[12, 30, 72, 180, "contain", "sharp"], [96, 96, 72, 72, "contain", "sharp"]])
    scaled = lambda do |part|
      part.surface.bitmap.copies.map { |_x, _y, source| source }.select { |source| source.is_a?(Bitmap) && ![walk, faces].include?(source) }.map { |source| [source.width, source.height] }
    end
    check("the figure draws scaled to the plan's size", scaled.call(figure).include?([72, 180]), true)
    check("the face draws scaled to its square", scaled.call(face).include?([72, 72]), true)

    # Paradox frees a face sheet after each draw, so each draw loads it as a new Bitmap.
    Cache.define_singleton_method(:face) { |_name| Bitmap.new(384, 384) }
    members = Array.new(40) { |at| Pal.new(10 + at, "Member #{at}", "Face_#{at}", 0, "", 0) }
    ui.open(Party_Grid::WallWindow, members: members)
    frame
    Graphics.update
    wall = (nodes_of(tree, "picture") - [figure.node, face.node]).map { |node| ui::Engine::Tree.component(node) }
    copies = lambda do
      wall.flat_map { |part| part.surface.bitmap.copies.map { |_x, _y, source| source } }.select { |source| source.is_a?(Bitmap) && [source.width, source.height] == [24, 24] }.uniq
    end
    made = copies.call
    wall.each(&:redraw)
    frame
    Graphics.update
    check("40 scaled faces redraw from the copies their parts made, though each draw loads a new face sheet",
          [made.size, (copies.call - made).size, made.count(&:disposed?)], [40, 0, 0])

    # Luka's Library art: a 640 x 480 canvas, see-through but for a figure of 320 by 400 pixels.
    art = Bitmap.new(640, 480)
    reads = 0
    art.define_singleton_method(:get_pixel) do |x, y|
      reads += 1
      Color.new(0, 0, 0, x >= 160 && x < 480 && y >= 60 && y < 460 ? 255 : 0)
    end
    Object.const_set(:NWConst, Module.new) unless defined?(NWConst)
    NWConst.const_set(:Library, Module.new) unless NWConst.const_defined?(:Library)
    NWConst::Library.const_set(:ACTOR_IMAGE, { 1 => ["Graphics/Pictures/", "luka_st", 0, 0, 0, 1.0] })
    Cache.define_singleton_method(:load_bitmap) { |_folder, _name, _hue = 0| art }
    showing = lambda do
      ui.open(Party_Grid::ArtWindow, hero: luka)
      frame
      part = ui::Engine::Tree.component(nodes_of(tree, "picture").last)
      tree.rects[part.node] = [8, 40, 184, 230]
      frame
      Graphics.update
    end
    showing.call
    check("the art trimmed to its figure plans the figure's size into its room", plans.last, [320, 400, 184, 230, "contain", "smooth"])
    scanned = reads
    showing.call
    check("a second part showing the art plans the same size without scanning the canvas again", [plans.last, reads - scanned], [[320, 400, 184, 230, "contain", "smooth"], 0])
  end
end
