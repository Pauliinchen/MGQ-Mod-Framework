#----------------------------------------------------------------
#  theme_skin_shapes.rbx
#
#  Changelog:
#      Paulinchen  2026-12-22: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # Draws the parts of a window skin painted above scale 1 (Theme.paint_skin) at the skin's own
      # pixels from the game's Window.png: the signs of every skin, and the back, the frame and the
      # cursor of the game's own look, enlarged smoothly or drawn as shapes with soft edges in the
      # colors and proportions the file shows them in.
      #
      # @remarks Enlarging the file by whole pixels drew the frame's lines unevenly thick at a
      #   fractional scale, and its corners and signs in steps.
      module SkinShapes
        # The share of a line's alpha below which a pixel of the game's skin lies outside a rounded
        # corner, as its corner is read.
        OUTSIDE_SHARE = 0.5

        # The most lines a frame or a cursor is read deep.
        MOST_LINES = 16

        # The far side's corner the frame's lit half ends at, from its top left: the frame's lit half
        # is its top and left, its shaded half its bottom and right, split from its top right corner
        # to its bottom left.
        LIT_SPLIT = 1.0

        # The opacity of the pixels a sign's shape is read from: only whole ones.
        SIGN_ALPHA = 255

        # The most of a sign's pixels that may differ from the triangle read from it, whole where
        # their middle lies inside it, for it to be drawn as that triangle.
        SIGN_MISSES = 2

        # How far each shadow of a sign falls from it, in the skin's pixels, the farthest first.
        SHADOW_STEPS = [2, 1]

        # Draws the back, the frame and the cursor of the game's own look into a skin.
        #
        # @param skin [Bitmap] The skin drawn into.
        # @param base [Bitmap] The game's skin.
        def self.game_look(skin, base)
          [Theme::SKIN_BACK, Theme::SKIN_PATTERN].each { |part| smooth(skin, base, part) }
          frame(skin, base)
          cursor(skin, base)
        end

        # Draws the pause sign's frames and the scroll arrows of the game's skin into a skin as
        # shapes at the skin's pixels.
        #
        # @param skin [Bitmap] The skin drawn into.
        # @param base [Bitmap] The game's skin.
        def self.signs(skin, base)
          Theme.sign_parts.each { |part| sign(skin, base, part) }
        end

        # Copies a part of the game's skin into a skin enlarged smoothly, by whole pixels where the
        # DLL plans no scaling.
        #
        # @param skin [Bitmap] The skin drawn into.
        # @param base [Bitmap] The game's skin.
        # @param part [Array<Integer>] The part's x, y, width and height.
        def self.smooth(skin, base, part)
          left, top, width, height = skin.mf_real_box(*part)
          copy = Screen::Layer.plain do
            plan = Scaled.plan(part[2], part[3], [width, height], :fill, :smooth)
            plan ? Scaled.picture(base, Rect.new(*part), plan, :smooth) : nil
          end
          return Screen::SheetParts.blt(skin, part[0], part[1], base, Rect.new(*part)) unless copy

          skin.mf_native_blt(left, top, copy, copy.mf_native_rect)
          copy.dispose
        end

        # Draws the frame: its lines read from the middle of the file's top and bottom side, each one
        # real pixel thick as every frame line, round its corner as round as the file's in
        # proportion, the top and left in the top's lines and the bottom and right in the bottom's.
        #
        # @param skin [Bitmap] The skin drawn into.
        # @param base [Bitmap] The game's skin.
        def self.frame(skin, base)
          x, y, side = Theme::SKIN_FRAME
          inside = base.get_pixel(x + side / 2, y + side / 2)
          lit = band(base, x + side / 2, y, 1, inside)
          shaded = band(base, x + side / 2, y + side - 1, -1, inside)
          return if lit.empty?

          left, top, real_side = skin.mf_real_box(x, y, side, side)
          scale = real_side / side.to_f
          radius = corner_radius(base, x, y, lit[0]) * scale
          outlines = (0..lit.size).map { |edge| Canvas.rounded_box([left, top, left + real_side, top + real_side], radius, nil, edge, Canvas.arc_steps(radius, 90)) }
          split = left + top + real_side * LIT_SPLIT
          halves = [[lit, 1], [shaded, -1]].map do |colors, way|
            layers = outlines.each_with_index.map { |corners, line| [line < colors.size ? colors[line] : nil, Canvas.clip(corners, way, way, split * way)] }
            layers.select { |_, corners| corners.size > 2 }
          end
          Canvas.fill_stacks(skin, halves)
        end

        # Draws the cursor: its lines read from the middle of the file's cursor's top, each one real
        # pixel thick as every frame line, filled inside in the cursor's middle color, round its
        # corner as round as the file's in proportion.
        #
        # @param skin [Bitmap] The skin drawn into.
        # @param base [Bitmap] The game's skin.
        def self.cursor(skin, base)
          x, y, side = Theme::SKIN_CURSOR
          inside = base.get_pixel(x + side / 2, y + side / 2)
          lines = band(base, x + side / 2, y, 1, inside)
          left, top, real_side = skin.mf_real_box(x, y, side, side)
          scale = real_side / side.to_f
          radius = corner_radius(base, x, y, lines[0] || inside) * scale
          colors = lines + [inside]
          layers = colors.each_with_index.map do |color, line|
            [color, Canvas.rounded_box([left, top, left + real_side, top + real_side], radius, nil, line, Canvas.arc_steps(radius, 90))]
          end
          Canvas.fill_layers(skin, layers)
        end

        # Draws a sign, such as a frame of the pause sign or a scroll arrow, into its part of a skin:
        # one whose whole pixels in the file fill a triangle as that triangle, its colors from its
        # edge to its middle as nested triangles each a line deep, under it its shadow at each step of
        # SHADOW_STEPS in the color the file shows there; any other its own picture enlarged smoothly.
        #
        # @param skin [Bitmap] The skin drawn into.
        # @param base [Bitmap] The game's skin.
        # @param part [Array<Integer>] The sign's x, y, width and height in the file.
        def self.sign(skin, base, part)
          shape = sign_shape(base, part)
          return smooth(skin, base, part) unless shape

          corners, colors, shadows = shape
          left, top, width = skin.mf_real_box(*part)
          scale = width / part[2].to_f
          real = corners.map { |corner_x, corner_y| [left + (corner_x - part[0]) * scale, top + (corner_y - part[1]) * scale] }
          SHADOW_STEPS.zip(shadows).each do |step, shadow|
            Canvas.fill_layers(skin, [[shadow, real.map { |corner_x, corner_y| [corner_x + step * scale, corner_y + step * scale] }]]) if shadow
          end
          layers = colors.each_with_index.map { |color, line| [color, shrunk(real, line * scale)] }
          Canvas.fill_layers(skin, layers.select { |_, each| each })
        end

        # Reads a sign from the file: the triangle its whole pixels fill, its base on the side of their
        # box the most of them line and its tip in the middle of the side across; its colors from the
        # edge to the middle along the line through the box's middle that runs along its base; its
        # shadow's color at each step of SHADOW_STEPS past its far edge on that line.
        #
        # @param base [Bitmap] The game's skin.
        # @param part [Array<Integer>] The sign's x, y, width and height.
        # @return [Array, nil] The triangle's corners in the file's pixels, its colors and its
        #   shadows' colors; nil where it holds no whole pixel or they fill no triangle (triangle?).
        def self.sign_shape(base, part)
          x, y, width, height = part
          whole = []
          height.times { |row| width.times { |column| whole << [x + column, y + row] if base.get_pixel(x + column, y + row).alpha.to_i >= SIGN_ALPHA } }
          return nil if whole.empty?

          lefts, tops = whole.map { |spot| spot[0] }, whole.map { |spot| spot[1] }
          left, top, right, bottom = lefts.min, tops.min, lefts.max + 1, tops.max + 1
          sides = { :top => tops.count(top), :bottom => tops.count(bottom - 1), :left => lefts.count(left), :right => lefts.count(right - 1) }
          middle_x, middle_y = (left + right) / 2.0, (top + bottom) / 2.0
          base_side = sides.max_by { |_, count| count }[0]
          corners = case base_side
                    when :top then [[left, top], [right, top], [middle_x, bottom]]
                    when :bottom then [[middle_x, top], [right, bottom], [left, bottom]]
                    when :left then [[left, top], [right, middle_y], [left, bottom]]
                    else [[right, top], [right, bottom], [left, middle_y]]
                    end
          return nil unless triangle?(whole, corners)

          line = [:top, :bottom].include?(base_side) ? (x...(x + width)).map { |spot| [spot, middle_y.floor] } : (y...(y + height)).map { |spot| [middle_x.floor, spot] }
          inside = line.select { |spot| whole.include?(spot) }
          colors = inside[0, (inside.size + 1) / 2].map { |spot| base.get_pixel(*spot) }
          far = line.index(inside.last)
          shadows = SHADOW_STEPS.map { |step| line[far + step] ? base.get_pixel(*line[far + step]) : nil }
          [corners, colors, shadows]
        end

        # Tells whether the whole pixels of a sign fill a triangle: those whose middle lies inside it,
        # but for SIGN_MISSES at the most.
        #
        # @param whole [Array<Array<Integer>>] The whole pixels, each x and y.
        # @param corners [Array<Array<Float>>] The triangle's corners.
        # @return [Boolean] Whether they do.
        def self.triangle?(whole, corners)
          inside = []
          Canvas.real_rows([corners]) { |left, row, across| across.times { |step| inside << [left + step, row] } }
          ((inside - whole) + (whole - inside)).size <= SIGN_MISSES
        end

        # Tells a triangle moved in from each side by some pixels, toward the middle of the circle
        # inside it.
        #
        # @param corners [Array<Array<Float>>] The triangle's corners.
        # @param pixels [Numeric] The pixels.
        # @return [Array<Array<Float>>, nil] The corners; nil where nothing is left.
        def self.shrunk(corners, pixels)
          return corners if pixels <= 0

          sides = (0..2).map { |index| distance(corners[(index + 1) % 3], corners[(index + 2) % 3]) }
          around = sides.inject(:+)
          middle = [0, 1].map { |axis| (0..2).map { |index| corners[index][axis] * sides[index] }.inject(:+) / around }
          area = ((corners[1][0] - corners[0][0]) * (corners[2][1] - corners[0][1]) - (corners[2][0] - corners[0][0]) * (corners[1][1] - corners[0][1])).abs / 2.0
          inner = 2 * area / around
          return nil if pixels >= inner

          share = (inner - pixels) / inner
          corners.map { |corner_x, corner_y| [middle[0] + (corner_x - middle[0]) * share, middle[1] + (corner_y - middle[1]) * share] }
        end

        # Tells how far apart two spots lie.
        #
        # @param from [Array<Numeric>] One spot.
        # @param to [Array<Numeric>] The other.
        # @return [Float] The distance.
        def self.distance(from, to)
          Math.sqrt((to[0] - from[0])**2 + (to[1] - from[1])**2)
        end

        # Reads the lines of a band from a side's edge inward, each a pixel's color, up to the color
        # inside it.
        #
        # @param base [Bitmap] The game's skin.
        # @param x [Integer] The column read down or up.
        # @param y [Integer] The edge's row.
        # @param way [Integer] 1 to read down from a top edge, -1 up from a bottom one.
        # @param inside [Color] The color inside the band.
        # @return [Array<Color>] The lines' colors from the edge.
        def self.band(base, x, y, way, inside)
          lines = []
          MOST_LINES.times do |line|
            color = base.get_pixel(x, y + line * way)
            break if same?(color, inside)

            lines << color
          end
          lines
        end

        # Tells the radius of a rounded corner at a top left: the least one whose circle leaves outside
        # it the pixels each row leaves outside the corner's first line, read row by row from the top.
        #
        # @param base [Bitmap] The game's skin.
        # @param x [Integer] The corner's left.
        # @param y [Integer] Its top.
        # @param line [Color] The color of its outer line.
        # @return [Integer] The radius in the file's pixels.
        def self.corner_radius(base, x, y, line)
          least = line.alpha.to_f * OUTSIDE_SHARE
          outside = (0...MOST_LINES).map { |row| (0...MOST_LINES).find { |column| base.get_pixel(x + column, y + row).alpha.to_f >= least } || MOST_LINES }
          (0..MOST_LINES).min_by { |radius| [outside.each_with_index.map { |count, row| (count - outside_of(radius, row)).abs }.inject(:+), radius] }
        end

        # Tells how many pixels of a row a rounded corner of a radius leaves outside it, each pixel
        # whose middle lies outside its circle.
        #
        # @param radius [Integer] The radius.
        # @param row [Integer] The row from the corner's top.
        # @return [Integer] The pixels.
        def self.outside_of(radius, row)
          return 0 if row >= radius

          away = radius - row - 0.5
          [(radius - Math.sqrt(radius * radius - away * away) - 0.5).ceil, 0].max
        end

        # Tells whether two colors are the same.
        #
        # @param one [Color] One color.
        # @param other [Color] The other.
        # @return [Boolean] Whether they are.
        def self.same?(one, other)
          [one.red, one.green, one.blue, one.alpha].map { |value| value.to_i } == [other.red, other.green, other.blue, other.alpha].map { |value| value.to_i }
        end
      end
    end
  end
end
