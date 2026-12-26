#----------------------------------------------------------------
#  tree_canvas.rbx
#
#  Changelog:
#      Paulinchen  2026-12-26: Drew the feet of the letters whole at scale 1 also in a box lower than the font's line
#                            - Copied a picture into a box at the real pixels, pixel by pixel, greyed at its own pixels too
#                            - Thinned a color toward the left or right across in place of down
#      Paulinchen  2026-12-24: Kept a text on its sheet in the room its letters need instead of its whole box
#                            - Asked UI::Pictures for the address of a picture the DLL works on
#                            - Copied a text to the canvas' real pixels, rounded once at its start
#                            - Told where a letter of a text starts on the canvas
#                            - Set the letters of an animated color where the plain text has them
#                            - Lined a text at the right or in the middle, and the plates of a highlight, up by the unrounded width it draws
#                            - Drew a narrowed text without copies of its characters in one
#      Paulinchen  2026-12-23: Bit a corner of a rounded box out round its corner point, and led a teardrop's sides from given degrees of its circle
#                            - Copied a picture at the screen's real pixels, its middle on a spot
#                            - Told the corners of a teardrop, a circle with a point of a piece with it, such as a map pin's
#                            - Cut a hole into a closed shape drawn in the frame every part has, keeping what lies under it
#                            - Drew a text see-through as one picture copied at :alpha, for letters fading in
#                            - Drew a round spot and a ring at scale 1 from one set of circle rows, a spot with an odd side inside its own square
#                            - Filled a split bar box from edge to edge, the last bar taking the pixel an even split leaves over
#                            - Took a bar's edges from the bitmap's own box at the real pixels, so bars reach the border lines too
#                            - Reached a border line only on sides with no padding past it, by one rule the roots share
#      Paulinchen  2026-12-22: Filled shapes nested from the outside in, and stacks of them side by side, in one pass, so none leaves a seam
#                            - Cut a closed shape to one side of a straight line
#                            - Moved a box's edges onto whole real pixels, for the straight sides of a closed shape
#                            - Drew a part's sides that lie on the inside of the part around it up to that part's border lines,
#                              a real pixel each, so no strip of the border's room shows between them
#                            - Drew a closed shape in the frame every part has, and told the corners of a box with rounded corners and a tail
#                            - Filled round spots, rings, pills and closed shapes above scale 1 at the real pixels with soft edges, through the DLL,
#                              in plain and in animated colors
#                            - Drew frames, borders, outlines and lines one real pixel per line above scale 1
#                            - Drew a text slanted with :italic
#                            - Drew a hexagon in the frame through the closed shape's drawing
#      Paulinchen  2026-12-21: Rounded a bar's thickness to the nearest whole real pixel
#                            - Laid the bars a box splits into side by side, equally thick and touching
#                            - Laid a gauge's box onto the real pixels once and filled it inside, so bars of one size draw equally thick inside their boxes and
#                              line up with the boxes beside them, drawn whole or anew in part, and filled one from the bottom
#                            - Read where a spare picture lies on the picture it is copied into from the spare picture itself
#      Paulinchen  2026-12-14: Lined a text at the right or in the middle of its box up by the width it draws at the picture's scale,
#                              in its place and in the place told for marks around it, and squeezed a text that draws wider than its box
#      Paulinchen  2026-12-12: Read a text color of the window skin where the theme says the skin keeps it
#      Paulinchen  2026-12-11: Told where a text lined up in its box starts, for the arrows around a game list's value
#                            - Drew a pill, a round spot and a border of the theme in the one border every part has, the rim
#                              showing at one pixel too
#                            - Drew the box of a check box and of a list row's check in one place, its mark in the on color
#                            - Left out the rim of a border of the theme on a part too thin to keep room inside it
#                            - Drew a hexagon in the one border every part has, beside the pill and the round spot
#                            - Drew a box's frame in the component's own colors while it is greyed out
#                            - Drew the focus line, the mark of a field, a box or a row that holds the keys
#                            - Darkened an animated fill as a filled part that holds the keys
#      Paulinchen  2026-12-03: Took every color name from the theme's palette, which holds the roles that follow another
#      Paulinchen  2026-12-02: Ringed a pill in a darker shade of its fill with :edge => :shade, as a border draws it
#                            - Let go of the width asked for least recently past the most widths kept instead of every width
#                            - Filled a shape given by its corners row by row of the screen's real pixels, so it stays sharp at
#                              every size
#                            - Filled a round spot row by row of the screen's real pixels
#                            - Told the corners of a shape of equal sides round a middle, such as a hexagon
#      Paulinchen  2026-11-20: Filled a rectangle in a color dimmed on another where told
#                            - Drew rings and filled shapes given by their corners, such as a dial's ring and needle
#      Paulinchen  2026-11-19: Thinned a background toward both sides across or both ends down
#      Paulinchen  2026-11-18: Cut a text to the rows of the component it draws in, by :rows
#                            - Filled a box with a gradient between two colors
#      Paulinchen  2026-11-15: Drew the letters of a narrowed text drawn whole on the line of their outlines
#      Paulinchen  2026-11-10: Drew a color given as [r, g, b] or "#RRGGBB" wherever a color name is taken
#      Paulinchen  2026-11-09: Drew a gauge's outer edge in a color of its own, or in a shade of its fill, with :border
#                            - Drew a part's border in a color, a shade or the theme's frame at any width, along a box or a pill
#                            - Filled a part's background in a color or the theme's back, thinning to nothing toward a side with a fade
#                            - Drew a gauge's border and well by the part's border and background
#                            - Drew a box's frame alone, its edge in a color of its own where told
#      Paulinchen  2026-11-07: Drew the letters of a highlight and the outline of every text by contrast only under contrast
#                            - Drew the letters of a highlight in the text's own color with its outline
#                            - Drew a highlight on the primary color, its letters in the text that contrasts with it
#                            - Outlined a text in the outline its part asks for, black by default
#                            - Kept the plate of a highlight as high as the font in the middle of the text's box
#                            - Drew a text only within the columns :span gives
#                            - Outlined the letters of an animated color as the plain text where they lie
#                            - Drew a text's places that hold a part on the picked color behind it, with :highlight
#                            - Filled shapes given as rows of spans on a canvas
#                            - Filled round spots on a canvas
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # Each text a canvas drew, drawn once into a place of its own on a few shared sheets and copied
      # from there whenever the same text draws again in the same size, color and box, since drawing
      # a text costs the game far more than copying a picture, and a picture of its own for each text
      # costs a new picture and its GDI handles the first time. A text too big for a sheet gets a
      # picture of its own. Once the sheets are full, the least recently drawn sheet is cleared, the
      # pictures of their own go least recently drawn first once all take more than BUDGET bytes, and
      # all go when the game goes back to the title or F12 starts it again.
      module LabelCache
        # The bytes the sheets and the pictures of texts too big for a sheet may take at most at scale 1.
        BUDGET = 4 * 1024 * 1024

        # A sheet's width and height in the game's pixels.
        SHEET_WIDTH = 1024
        SHEET_HEIGHT = 256

        # The most sheets, each taking four bytes a pixel, within BUDGET.
        MOST_SHEETS = BUDGET / (SHEET_WIDTH * SHEET_HEIGHT * 4)

        # The pixels kept empty right of and below each text's place on a sheet, so ink that reaches
        # past a place never lands on its neighbor.
        GAP = 2

        # The room around a text's box on its picture, where its outline and its letters may reach past
        # the box, in the game's pixels.
        MARGIN = 4

        # The rows the engine puts round the line of an outlined text, one over it and one under it.
        OUTLINE_ROWS = 2

        # The most widths of texts kept, see width.
        MOST_WIDTHS = 2048

        # A text drawn, told in its picture's own pixels, which are the canvas': the picture it lies on,
        # where its text starts in its place there and its box's top, whether it was cut, its place on the picture, the
        # sheet it lies on, nil for a picture of its own, the scale it was drawn at, and how far into its
        # box the text starts, in the game's pixels, unrounded.
        Label = Struct.new(:bitmap, :left, :top, :cut, :rect, :sheet, :scale, :lead)

        # The texts drawn by their keys, the least recently drawn first.
        @labels = {}

        # The bytes the pictures of their own take.
        @bytes = 0

        # The sheets the texts lie on, each find a use of them; a sheet's entries are the keys of
        # its texts.
        @sheets = Sheets.new(SHEET_WIDTH, SHEET_HEIGHT, MOST_SHEETS) { |sheet| forget(sheet) }

        # The texts measured, each [[text, font size], width] by its text and font size, the one asked
        # for least recently first.
        @widths = {}

        # The widths texts draw at a scale, unrounded, each by its text, font size and scale, the one
        # measured first first.
        @drawn = {}

        # Hands out the text drawn of a key, drawing it with the block the first time.
        #
        # @param key [Array] What the text looks like, see Canvas#text; its first entry is the text.
        # @yield Draws the text.
        # @yieldreturn [Label] The text drawn.
        # @return [Label] The text drawn.
        def self.find(key)
          @sheets.use
          label = @labels.delete(key)
          if label && label.bitmap.disposed?
            @sheets.drop(label.sheet) if label.sheet
            label = nil
          end
          unless label
            key = key.dup
            key[0] = key[0].dup.freeze
            label = yield
            if label.sheet
              label.sheet.entries << key
            else
              @bytes += bytes(label)
            end
          end
          @sheets.mark(label.sheet) if label.sheet
          @labels[key] = label
          trim(label)
          label
        end

        # Draws a text into a place on a sheet, or onto a picture of its own where it is too big for a
        # sheet, cut or squeezed into its box as Canvas#text says.
        #
        # @param text [String] The text.
        # @param size [Integer] The font size in pixels.
        # @param color [Color] The color.
        # @param outline [Color, Symbol, Boolean, nil] The outline, see Canvas#outline_of.
        # @param opacity [Integer, nil] The opacity, see Canvas#text.
        # @param width [Integer] The box's width.
        # @param height [Integer] Its height.
        # @param align [Integer] How it lines up, as Bitmap#draw_text takes it.
        # @param mode [Symbol, nil] :cut, :squeeze or nil to draw it whole.
        # @param italic [Boolean] Whether it draws slanted.
        # @param scale [Numeric] The scale of the canvas it is copied to.
        # @return [Label] The text drawn.
        def self.draw(text, size, color, outline, opacity, width, height, align, mode, italic = false, scale = 1)
          shown = shown(text, size, width, mode)
          natural = mode ? width(shown, size) : 0
          narrow = mode == :squeeze && natural + Canvas::OUTLINE_ROOM > width
          room = mode && !narrow && align == 0 ? [width, natural + Canvas::OUTLINE_ROOM].max : width
          left = (MARGIN * scale).ceil
          height = line_box(size, height, outline, scale)
          top = ((MARGIN + [(size - height + 1) / 2, 0].max) * scale).ceil
          skipped, wide = narrow || italic ? [0, whole_width(room, scale)] : letters_place(shown, size, room, align, scale)
          wide += 2 * left
          tall = ([height, 1].max * scale).ceil + 2 * top
          sheet, x, y = @sheets.place(wide + GAP, tall + GAP, scale) || [nil, 0, 0]
          bitmap = sheet ? sheet.bitmap : Screen::Layer.plain { Bitmap.new(wide, tall) }
          Style.use_font(bitmap, size, color, outline)
          bitmap.font.italic = italic ? true : false
          bitmap.font.outline = false if outline.equal?(false)
          fade(bitmap.font, opacity) if opacity
          lead = from(bitmap, x + left - skipped, y + top, scale) do |box_left, box_top|
            if narrow
              narrow_width = [width - Canvas::OUTLINE_ROOM / 2, 1].max
              GlyphCache.draw_narrowed(bitmap, box_left, box_top, narrow_width, height, shown) || bitmap.draw_text(box_left, box_top, width, height, shown)
              0
            else
              draw_lined_up(bitmap, box_left, box_top, room, height, shown, align)
            end
          end
          Label.new(bitmap, left - skipped + Screen::Layer.real(lead, scale), top, shown != text, Rect.new(x, y, wide, tall), sheet, scale, lead)
        end

        # Tells which part of its box a text needs on its picture, so a short text in a wide box takes
        # little of a sheet: from where its letters start as far as they run; the whole box for a text
        # squeezed into it.
        #
        # @param text [String] The text shown.
        # @param size [Integer] The font size in pixels.
        # @param width [Integer] The box's width.
        # @param align [Integer] How it lines up, as Bitmap#draw_text takes it.
        # @param scale [Numeric] The scale it is drawn at.
        # @return [Array<Integer>] The picture's own pixels left out of the box before the text, and
        #   those the text takes.
        def self.letters_place(text, size, width, align, scale)
          measure = UI.font_bitmap(size)
          drawn = [width(text, size), from(measure, 0, 0, scale) { exact_width(measure, text, size) }]
          across = align == 0 ? drawn[0] : drawn[1]
          return [0, whole_width(width, scale)] if across > width

          skipped = Screen::Layer.real(lead(align, width, across), scale)
          [skipped, [whole_width(drawn.max + Canvas::OUTLINE_ROOM, scale), whole_width(width, scale) - skipped].min]
        end
        private_class_method :letters_place

        # Tells the whole pixels a width takes at a scale, at least one of the game's.
        #
        # @param width [Numeric] The width in the game's pixels.
        # @param scale [Numeric] The scale.
        # @return [Integer] The picture's own pixels.
        def self.whole_width(width, scale)
          ([width, 1].max * scale).ceil
        end
        private_class_method :whole_width

        # Tells the height of the box a text draws in for a box asked for: at scale 1 no lower than the
        # font's line with its outline.
        #
        # @remarks draw_text starts a line higher than its box at the box's top and leaves out its rows
        #   past the box, the feet of g and p; at any other scale Bitmap#mf_text_rows places the line.
        # @param size [Integer] The font size in pixels.
        # @param height [Integer] The height asked for.
        # @param outline [Object] The text's outline, false for none.
        # @param scale [Numeric] The scale it draws at.
        # @return [Integer] The height.
        def self.line_box(size, height, outline, scale)
          return height unless scale == 1 && Bitmap.method_defined?(:mf_line_height)

          [height, UI.font_bitmap(size).mf_line_height + (outline.equal?(false) ? 0 : OUTLINE_ROWS)].max
        end

        # Tells the text a box shows of one: cut with "..." where it is too wide for the box, with
        # :squeeze for the box widened by Canvas::SQUEEZE.
        #
        # @param text [String] The text.
        # @param size [Integer] The font size in pixels.
        # @param width [Integer] The box's width.
        # @param mode [Symbol, nil] :cut, :squeeze or nil for the whole text.
        # @return [String] The text shown.
        def self.shown(text, size, width, mode)
          mode ? cut_to(UI.font_bitmap(size), text, mode == :squeeze ? (width / Canvas::SQUEEZE).floor : width) : text
        end

        # Draws through a block from a spot of a picture's own pixels at a scale, see Bitmap#mf_from.
        #
        # @param bitmap [Bitmap] The picture.
        # @param x [Integer] The spot's x.
        # @param y [Integer] Its y.
        # @param scale [Numeric] The scale.
        # @yieldparam left [Integer] Where the spot lies for what the block draws.
        # @yieldparam top [Integer] Its top.
        def self.from(bitmap, x, y, scale)
          return yield(x, y) unless bitmap.respond_to?(:mf_from)

          bitmap.mf_from(x, y, scale) { |left, top| yield left, top }
        end

        # Draws a text into its box on its picture where it lines up, with room for its outline on
        # both sides where it fits, built from copies of its characters (GlyphCache.draw) or drawn
        # whole (GlyphCache.draw_whole) from the same start, else squeezed into the box by draw_text;
        # a text at the right or in the middle lines up by the width it draws at the picture's scale
        # (exact_width), so it ends at its box's right edge in any font size.
        #
        # @param bitmap [Bitmap] The picture, its font set.
        # @param left [Integer] The box's left on the picture.
        # @param top [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param text [String] The text.
        # @param align [Integer] How it lines up, as Bitmap#draw_text takes it.
        # @return [Numeric] How far into its box the text starts, unrounded; 0 for one squeezed into it.
        def self.draw_lined_up(bitmap, left, top, width, height, text, align)
          drawn = align == 0 ? measured(bitmap, text) : exact_width(bitmap, text, bitmap.font.size)
          if drawn > width
            bitmap.draw_text(left, top, width, height, text, align)
            return 0
          end

          before = lead(align, width, drawn)
          room = [width - before, drawn + MARGIN].max
          GlyphCache.draw(bitmap, left + before, top, room, height, text) || GlyphCache.draw_whole(bitmap, left + before, top, room, height, text)
          before
        end
        private_class_method :draw_lined_up

        # Tells how far into its box a text of a width starts, lined up as Bitmap#draw_text lines it up.
        #
        # @param align [Integer] How it lines up, as Bitmap#draw_text takes it.
        # @param width [Integer] The box's width.
        # @param shown [Numeric] The text's width.
        # @return [Numeric] The pixels, unrounded for an unrounded width.
        def self.lead(align, width, shown)
          align == 1 ? (width - shown) / 2 : (align == 2 ? width - shown : 0)
        end

        # Tells how wide a text in a font size draws on a picture at the picture's scale, in whole
        # pixels, see exact_width.
        #
        # @remarks A font fitted to a scale draws a text wider or narrower than it measures, so a text
        #   at the right or in the middle of its box lines up by this width.
        # @param picture [Bitmap, nil] The picture.
        # @param text [String] The text.
        # @param size [Integer] The font size in pixels.
        # @return [Integer] Its width in pixels.
        def self.drawn_width(picture, text, size)
          exact_width(picture, text, size).ceil
        end

        # Tells how wide a text in a font size draws on a picture at the picture's scale, unrounded
        # (run); on a picture without a scale, its width.
        #
        # @param picture [Bitmap, nil] The picture.
        # @param text [String] The text.
        # @param size [Integer] The font size in pixels.
        # @return [Numeric] Its width in the game's pixels.
        def self.exact_width(picture, text, size)
          scaled?(picture) ? run(picture, text, size) : width(text, size)
        end

        # Tells whether a picture draws its texts at a scale.
        #
        # @param picture [Bitmap, nil] The picture.
        # @return [Boolean] Whether it does.
        def self.scaled?(picture)
          picture.respond_to?(:mf_drawn_width) && picture.mf_scale_value != 1
        end
        private_class_method :scaled?

        # Tells how far a text in a font size runs from its start on a picture, where a letter behind it
        # stands, unrounded and kept for the next time: as its characters are placed (GlyphCache.run),
        # else as the engine measures it at the picture's scale (Bitmap#mf_drawn_width).
        #
        # @param picture [Bitmap] The picture.
        # @param text [String] The text.
        # @param size [Integer] The font size in pixels.
        # @return [Numeric] The game's pixels.
        def self.run(picture, text, size)
          scale = scaled?(picture) ? picture.mf_scale_value : 1
          found = @drawn[[text, size, scale]]
          return found if found

          @drawn.shift if @drawn.size >= MOST_WIDTHS
          font = picture.font
          kept = [font.size, font.bold]
          begin
            font.size = size
            font.bold = false
            @drawn[[text.dup.freeze, size, scale]] = GlyphCache.run(picture, text) || (scale == 1 ? width(text, size) : picture.mf_drawn_width(text))
          ensure
            font.size, font.bold = kept
          end
        end

        # Measures a text in a font size, kept for the next time; past MOST_WIDTHS the text asked for
        # least recently is let go.
        #
        # @param text [String] The text.
        # @param size [Integer] The font size in pixels.
        # @return [Integer] Its width in pixels.
        def self.width(text, size)
          kept = @widths.delete([text, size])
          unless kept
            @widths.shift if @widths.size >= MOST_WIDTHS
            kept = [[text.dup.freeze, size], measured(UI.font_bitmap(size), text)]
          end
          @widths[kept[0]] = kept
          kept[1]
        end

        # Measures a text in a picture's font: from the widths of its characters where texts are
        # built from them, else as the game measures it.
        #
        # @param measure [Bitmap] A picture set to the font.
        # @param text [String] The text.
        # @return [Integer] Its width in pixels.
        def self.measured(measure, text)
          GlyphCache.width(measure, text) || measure.text_size(text).width
        end

        # Frees every picture, the sheets and the characters' too, and forgets every width.
        def self.clear
          @labels.each_value { |label| label.bitmap.dispose unless label.sheet || label.bitmap.disposed? }
          @labels = {}
          @bytes = 0
          @sheets.clear
          @widths = {}
          @drawn = {}
          GlyphCache.clear
        end

        # Tells how many texts are kept, the bytes their sheets and pictures take and the sheets.
        #
        # @return [Array<Integer>] The texts, the bytes and the sheets.
        def self.size
          [@labels.size, @bytes + @sheets.bytes, @sheets.count]
        end

        # Frees the least recently drawn pictures of their own, but the text just found, while the
        # sheets and those pictures take more than BUDGET at the scale of the text just found.
        #
        # @param found [Label] The text just found.
        def self.trim(found)
          most = BUDGET * found.scale**2
          while @bytes > 0 && @bytes + @sheets.bytes > most
            key, label = @labels.find { |_key, each| each.sheet.nil? }
            break if label.nil? || label.equal?(found)

            @labels.delete(key)
            @bytes -= bytes(label)
            label.bitmap.dispose unless label.bitmap.disposed?
          end
        end
        private_class_method :trim

        # Forgets the texts on a sheet about to be cleared or dropped.
        #
        # @param sheet [Sheets::Sheet] The sheet.
        def self.forget(sheet)
          sheet.entries.each { |key| @labels.delete(key) if @labels[key] && @labels[key].sheet.equal?(sheet) }
        end
        private_class_method :forget

        # Tells the bytes the picture of a text takes.
        #
        # @param label [Label] The text.
        # @return [Integer] The bytes.
        def self.bytes(label)
          label.bitmap.width * label.bitmap.height * 4
        end
        private_class_method :bytes

        # Cuts a text to a width with "...", measured in its font.
        #
        # The cut C# answers comes from the widths of the characters it knows, which may differ from
        # those the game draws, so the game's measure has the last word.
        #
        # @param measure [Bitmap] A picture set to the text's font.
        # @param text [String] The text.
        # @param width [Integer] The width.
        # @return [String] The text, cut when it is too wide.
        def self.cut_to(measure, text, width)
          shown = UI.cut(measure, text, width)
          measured(measure, shown) > width ? UI.cut_measured(measure, text, width) : shown
        end
        private_class_method :cut_to

        # Makes a font's color and outline see-through.
        #
        # @param font [Font] The font.
        # @param opacity [Integer] From 0 to 255.
        def self.fade(font, opacity)
          share = UI.within(opacity.to_i, 0, Component::OPAQUE) / Component::OPAQUE.to_f
          font.color = Color.new(font.color.red, font.color.green, font.color.blue, (font.color.alpha * share).round)
          font.out_color = Color.new(font.out_color.red, font.out_color.green, font.out_color.blue, (font.out_color.alpha * share).round)
        end
        private_class_method :fade
      end

      # What a component draws with: its place on the picture it lies on, given as its own rect from
      # its top left corner, and the colors of its theme. A modder's own component gets one in draw.
      #
      # Every color it takes may be an animated color name, such as :rainbow: a text in it draws
      # letter by letter, an area in bands of Colors::BAND pixels from the component's left, and the
      # component draws there anew every Colors::REDRAW frames while it shows.
      class Canvas
        # The color a lit fill in an animated color lightens toward.
        WHITE = Color.new(255, 255, 255)

        # The font sizes a text takes by name.
        SIZES = { :tiny => Style::TINY_SIZE, :small => Style::SMALL_SIZE, :normal => Style::TEXT_SIZE, :large => Style::TITLE_SIZE }

        # The game's text color its windows draw their labels in, Window_Base#system_color.
        GAME_SYSTEM_COLOR = 16

        # How a text lines up, as Bitmap#draw_text takes it, by name.
        ALIGNS = { :left => 0, :start => 0, :center => 1, :right => 2, :end => 2 }

        # How each side of a part reaches the part around it (reached_edges): its place among the
        # sides of a padding (top, right, bottom, left), its place among the edges of a box (left,
        # top, right, bottom), and the way into the part, +1 or -1.
        REACH_SIDES = [[3, 0, 1], [0, 1, 1], [1, 2, -1], [2, 3, -1]].map(&:freeze).freeze

        # The least share of its width a squeezed text is drawn at, which still reads easily; a text
        # wider than that is cut instead.
        SQUEEZE = 0.85

        # Room past a text's measured width that Bitmap#draw_text needs for its outline; in a box
        # narrower than that it draws the text in a smaller font, a step at a time.
        OUTLINE_ROOM = 4

        # The color of a part's on state without a color of its own: a check's mark, a radio's dot, a
        # switch's track, an on toggle of a list row and the selected tab's text and bar, as
        # Material 3 gives on states.
        ON_COLOR = :primary

        # The color of the line that marks a field, a box or a row holding the keys, as MudBlazor
        # marks a focused field in the primary color.
        FOCUS_COLOR = :primary

        # How many parts of a check box's side lie between its edge and its mark.
        CHECK_INSET_SHARE = 4

        # The fewest pixels a border of the theme leaves inside a part; a part too thin for that with
        # the rim, such as a bar 4 pixels high, draws its border without the rim.
        INSIDE_LEAST = 2

        # Fills shapes with soft edges, ShapeFill.Topic.
        SHAPE_TOPIC = "ui.shape.fill"

        # The parts of a real pixel the corners of a shape cross to the DLL in, since the bridge
        # takes whole numbers.
        SHAPE_PARTS = 256

        # The most a straight piece of a round edge strays from its circle, in real pixels.
        ROUND_ERROR = 0.1

        # @return [Bitmap] The picture drawn on.
        attr_reader :bitmap

        # @return [Integer] The component's width.
        attr_reader :width

        # @return [Integer] The component's height.
        attr_reader :height

        # @return [Palette] The colors of the component's theme, greyed out while it takes no input.
        attr_reader :palette

        # @return [Component] The component drawn.
        attr_reader :component

        # Makes the canvas of a component on the picture it lies on.
        #
        # @param component [Component] The component, laid out.
        # @param surface [#bitmap, #x, #y] The picture and where its top left lies on the screen.
        # @param enabled [Boolean] Whether it draws as taking input, else greyed out; as the
        #   component draws by default.
        def initialize(component, surface, enabled = component.draws_enabled?)
          rect = component.rect
          @component = component
          @bitmap = surface.bitmap
          @left = rect.x - surface.x
          @top = rect.y - surface.y
          @away = @bitmap.mf_away || [0, 0]
          @home_x = surface.x - @away[0]
          @home_y = surface.y - @away[1]
          @width = rect.width
          @height = rect.height
          @colors = component.palette
          @palette = enabled ? @colors : @colors.greyed
          @enabled = enabled
          @game_look = component.game_look?
          @plain_px = @game_look ? UI.game_font_px : nil
        end

        # Draws the component through a block, the boxes it fills reaching as far as real_reach tells.
        #
        # @yield Draws the component.
        def reaching
          reach = real_scale > 1 && @bitmap.respond_to?(:mf_reaching) ? real_reach : nil
          reach ? @bitmap.mf_reaching(reach) { yield } : yield
        end

        # Tells where the component's box ends at the picture's own pixels while it fills it: its own
        # edges, except that a side lying on the inside of the part around it, where that part keeps
        # no padding past its border, starts where that part's border lines end, each a real pixel, as
        # far as that part itself reaches; nil where no side moves. Kept on the component until it
        # lies anew.
        #
        # @remarks The layout keeps a border's room in whole game pixels; above scale 1 its one real
        #   pixel of line left the rest of that room as a strip between the line and what the part
        #   holds.
        # @return [Array<Numeric>, nil] Its left, top, right and bottom in the game's pixels of the
        #   picture the canvas' picture is copied into (Bitmap#mf_away), then the same edges at that
        #   picture's own pixels.
        def real_reach
          return nil unless @component.respond_to?(:inside_room) && @component.rect

          reached(@component)[1]
        end

        # Tells the edges a component reaches at the picture's own pixels and its reach, see
        # real_reach, kept on the component (Component#real_reach_kept) for the scale and the place
        # of the picture they were worked out on, the one the canvas' picture is copied into.
        #
        # @param component [Component] The component.
        # @return [Array] Its left, top, right and bottom, and its reach or nil.
        def reached(component)
          scale = real_scale
          kept = component.real_reach_kept
          return kept[3] if kept && kept[0] == scale && kept[1] == @home_x && kept[2] == @home_y

          edges = reached_edges(component)
          rect = component.rect
          left = rect.x - @home_x
          top = rect.y - @home_y
          reach = edges == real_edges_of(component) ? nil : [left, top, left + rect.width, top + rect.height] + edges
          component.real_reach_kept = [scale, @home_x, @home_y, [edges, reach]]
          [edges, reach]
        end

        # Tells the sides a part reaches out to the border lines of the part holding it: those it lies
        # on the inside's edge at, where the holder keeps no padding past its border.
        #
        # @param holder [Component] The part holding it.
        # @param place [Rect] The part's place.
        # @param inner [Rect] The holder's inside the part lies in.
        # @return [Array<Boolean>] Whether it reaches out at its top, right, bottom and left.
        def self.reached_sides(holder, place, inner)
          border, room = holder.inside_room
          [place.y == inner.y, place.x + place.width == inner.x + inner.width, place.y + place.height == inner.y + inner.height,
           place.x == inner.x].each_with_index.map { |flush, side| flush && room[side] == border[side] }
        end

        # Works out the edges a component reaches at the picture's own pixels, see real_reach.
        #
        # @param component [Component] The component.
        # @return [Array<Integer>] Its left, top, right and bottom.
        def reached_edges(component)
          edges = real_edges_of(component)
          parent = component.parent
          return edges unless parent && parent.respond_to?(:inside_room) && parent.rect && parent.surface.equal?(component.surface)

          around = reached(parent)[0]
          border = parent.inside_room[0]
          sides = Canvas.reached_sides(parent, component.rect, parent.content_rect)
          REACH_SIDES.each do |side, place, way|
            next unless sides[side]

            edges[place] = around[place] + way * border[side]
          end
          edges
        end

        # Tells a component's own edges at the own pixels of the picture the canvas' picture is copied
        # into, as its boxes round to them (Layer.box).
        #
        # @param component [Component] The component.
        # @return [Array<Integer>] Its left, top, right and bottom.
        def real_edges_of(component)
          rect = component.rect
          left, top, across, down = Screen::Layer.box(rect.x - @home_x, rect.y - @home_y, rect.width, rect.height, real_scale)
          [left, top, left + across, top + down]
        end

        # Tells whether the component takes input, so it draws greyed out when it does not.
        #
        # @return [Boolean] Whether it draws as taking input.
        def enabled?
          @enabled
        end

        # Draws a text in the component.
        #
        # @param x [Integer] The text box's left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param text [String] The text.
        # @param options [Hash] :color (see text_color; the plain text color by default), :size (:tiny, :small, :normal, :large or pixels; :normal by default), :align (:left,
        #   :center or :right), :cut (true cuts the text with "..." to the width), :squeeze (true
        #   draws a text too wide narrower, down to SQUEEZE of its width, and cuts it only past that),
        #   :opacity (0 to 255, the text and its outline see-through), :alpha (0 to 255, the text
        #   drawn whole and copied that see-through, so a text fading keeps one picture), :italic
        #   (true draws it slanted), :outline (false draws it
        #   without its outline, else see outline_of; the component's :outline by default, else
        #   that of the nearest component around it),
        #   :highlight (a text whose places in it, found ignoring case, draw on the theme's primary
        #   color, the letters in the text's own color and outline, or under contrast in the text
        #   that contrasts with the primary color),
        #   :span ([from, to], the columns of the component it draws in, whole or not, the rest of it
        #   left out; not for an animated color), :rows ([from, to], the rows of the component it draws in, the rest
        #   of it left out, such as a text a game window's contents cut at their bottom; not for an
        #   animated color).
        # @return [Boolean] Whether the text was cut.
        def text(x, y, width, height, text, options = {})
          full = text.to_s
          return false if full.empty?

          marks = options[:highlight].to_s.empty? ? [] : highlight(x, y, width, height, full, options)
          moving = animated(options[:color], x, y, width, height)
          return moving_text(x, y, width, height, full, options, moving) if moving
          return marked_text(x, y, width, height, full, options, marks) unless marks.empty? || !contrast?

          color = text_color(options[:color])
          size = font_size(options[:size])
          align = align_of(options)
          mode = mode_of(options)
          outline = outline_of(options[:outline])
          shade = outline.is_a?(Color) ? (outline.red.to_i << 24) | (outline.green.to_i << 16) | (outline.blue.to_i << 8) | outline.alpha.to_i : outline
          italic = options[:italic] ? true : false
          key = [full, size, color.red, color.green, color.blue, color.alpha, shade, options[:opacity], width, height, align, mode, italic, real_scale]
          label = LabelCache.find(key) { LabelCache.draw(full, size, color, outline, options[:opacity], width, height, align, mode, italic, real_scale) }
          copy_label(label, x, y, options)
          label.cut
        end

        # Tells how a text lines up in its box, as Bitmap#draw_text takes it.
        #
        # @param options [Hash] :align, see text.
        # @return [Integer] 0 for left, 1 for centered, 2 for right.
        def align_of(options)
          ALIGNS[options[:align]] || (options[:align].is_a?(Integer) ? options[:align] : 0)
        end
        private :align_of

        # Tells how a text too wide for its box draws, see LabelCache.shown.
        #
        # @param options [Hash] :cut and :squeeze, see text.
        # @return [Symbol, nil] :cut, :squeeze or nil for whole.
        def mode_of(options)
          options[:squeeze] ? :squeeze : (options[:cut] ? :cut : nil)
        end
        private :mode_of

        # Copies a text drawn onto the canvas' real pixels, the start of the text where the canvas
        # rounds it to, as its highlight and a text in an animated color start; the :span and the :rows it shows in cut it on real pixels too, so parts side by
        # side meet.
        #
        # @param label [LabelCache::Label] The text drawn.
        # @param x [Integer] Its box's left in the component.
        # @param y [Integer] Its top.
        # @param options [Hash] :span, :rows and :alpha, see text.
        def copy_label(label, x, y, options)
          left, top = real_corner(x + label.lead, y)
          left -= label.left
          top -= label.top
          part = label.rect
          from_x = from_y = 0
          to_x = part.width
          to_y = part.height
          if options[:span]
            near, far = options[:span]
            from_x = [real_corner(near, 0)[0] - left, 0].max
            to_x = [real_corner(far, 0)[0] - left, to_x].min
          end
          if options[:rows]
            near, far = options[:rows]
            from_y = [real_corner(0, near)[1] - top, 0].max
            to_y = [real_corner(0, far)[1] - top, to_y].min
          end
          return if to_x <= from_x || to_y <= from_y

          part = Rect.new(part.x + from_x, part.y + from_y, to_x - from_x, to_y - from_y)
          copy = @bitmap.respond_to?(:mf_native_blt) ? :mf_native_blt : :blt
          @bitmap.send(copy, left + from_x, top + from_y, label.bitmap, part, options[:alpha] || Motion::OPAQUE)
        end
        private :copy_label

        # Tells the canvas' real pixel a spot of the component lies on.
        #
        # @param x [Numeric] The spot's x in the component.
        # @param y [Numeric] Its y.
        # @return [Array<Integer>] The pixel's x and y on the picture.
        def real_corner(x, y)
          @bitmap.respond_to?(:mf_corner) ? @bitmap.mf_corner(@left + x, @top + y) : [(@left + x).round, (@top + y).round]
        end
        private :real_corner

        # Moves a column of the component onto the real pixel the canvas rounds it to.
        #
        # @remarks What follows a text by whole real pixels then rounds as the text's start did, also
        #   where that lies half way between two.
        # @param x [Numeric] The column.
        # @return [Numeric] The column of that pixel's left edge.
        def on_pixel(x)
          (real_corner(x, 0)[0] + Screen::Layer.real(@away[0], real_scale)) / real_scale.to_f - @away[0] - @left
        end
        private :on_pixel

        # Fills the places of a text that hold its :highlight on the theme's primary color, behind
        # where text draws them, as far as its box reaches, each as high as the font in the middle of
        # the box, where the line stands.
        #
        # @param x [Integer] The text box's left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param full [String] The text.
        # @param options [Hash] The options of text.
        # @return [Array<Array<Numeric>>] Each place's first column and the column after it, in the
        #   component, unrounded.
        def highlight(x, y, width, height, full, options)
          places = TextMatch.places(full, options[:highlight])
          return [] if places.empty?

          size = font_size(options[:size])
          start, room = text_span(x, width, LabelCache.shown(full, size, width, mode_of(options)), options)
          start = on_pixel(start)
          ends = lambda { |letters| start + [LabelCache.run(@bitmap, full[0, letters], size), room].min }
          high = [size, height].min
          top = y + (height - high) / 2
          marks = places.map { |first, length| [ends.call(first), ends.call(first + length)] }
          marks = marks.select { |left, right| right > left }
          marks.each { |left, right| fill(left, top, right - left, high, :primary) }
        end
        private :highlight

        # Draws a text whose highlight is filled: its marks in the text on the primary color, the
        # rest in its own color, each only within its columns.
        #
        # @param x [Integer] The text box's left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param full [String] The text.
        # @param options [Hash] The options of text.
        # @param marks [Array<Array<Numeric>>] The marks' columns, see highlight.
        # @return [Boolean] Whether the text was cut.
        def marked_text(x, y, width, height, full, options, marks)
          plain = options.merge(:highlight => nil)
          on_mark = plain.merge(:color => @component.text_on(:primary))
          edges = [0] + marks.flatten + [self.width]
          cut = false
          edges.each_slice(2).each_with_index do |(from, to), index|
            cut = text(x, y, width, height, full, plain.merge(:span => [from, to])) || cut
            mark = marks[index]
            text(x, y, width, height, full, on_mark.merge(:span => mark)) if mark
          end
          cut
        end
        private :marked_text

        # Measures a text as text draws it.
        #
        # @param text [String] The text.
        # @param size [Symbol, Integer, nil] Its size, see text.
        # @return [Integer] Its width in pixels.
        def text_width(text, size = nil)
          LabelCache.width(text.to_s, font_size(size))
        end

        # Tells where a text drawn whole into a box starts and how wide it shows at the canvas' scale,
        # lined up as text lines it up by :align; a text wider than its box fills it.
        #
        # @param x [Integer] The box's left in the component.
        # @param width [Integer] Its width.
        # @param text [String] The text.
        # @param options [Hash] :size and :align, as text takes them.
        # @return [Array<Numeric>] The text's left and its width, unrounded.
        def text_span(x, width, text, options = {})
          shown = [LabelCache.exact_width(@bitmap, text.to_s, font_size(options[:size])), width].min
          [x + LabelCache.lead(align_of(options), width, shown), shown]
        end

        # Tells where the next letter of a text starts behind a part of it as the text draws on the
        # canvas, unrounded.
        #
        # @remarks The engine draws an outlined text's letters a real pixel right of their places.
        # @param before [String] The part of the text before the letter.
        # @param size [Symbol, Integer, nil] The text's size, see text.
        # @return [Numeric] The pixels from the text's start.
        def letter_left(before, size = nil)
          LabelCache.run(@bitmap, before, font_size(size)) + line_px
        end

        # Draws an icon of the game's iconset, or a picture file scaled to an icon, greyed out while
        # disabled.
        #
        # @param icon [Integer, Symbol, Hash, nil] The icon's index, a name UI.icon gave one, a
        #   picture file as { :file => path }, nil for none.
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param options [Hash] :side (its side, the iconset's by default), :opacity.
        def icon(icon, x, y, options = {})
          icon = Looks.icon_of(icon) if icon.is_a?(Symbol) && defined?(Looks)
          opacity = options[:opacity] || Motion::OPAQUE
          side = options[:side] || ICON_SIZE
          return UI.draw_icon(@bitmap, icon, @left + x, @top + y, side, opacity, @palette) unless icon.is_a?(Hash)

          picture = UI.picture(icon[:file])
          picture(picture, x, y, side, side, picture.rect, opacity) if picture
        end

        # Draws a flat box in the theme's look: its background inside its frame.
        #
        # @param x [Integer] Its left in the component, 0 by default.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width, the component's by default.
        # @param height [Integer] Its height, the component's by default.
        # @param options [Hash] :fill (a color, see color, instead of the background), :edge (a color
        #   for the frame's edge), :opacity (how opaque a background and frame not animated draw,
        #   whole by default).
        def box(x = 0, y = 0, width = @width, height = @height, options = {})
          moving_fill = animated(options[:fill], x, y, width, height)
          moving_edge = animated(options[:edge], x, y, width, height)
          edge = options[:edge] && !moving_edge ? color(options[:edge]) : nil
          opacity = options[:opacity]
          if options[:fill]
            moving_fill ? paint(x, y, width, height, moving_fill) : @bitmap.fill_rect(@left + x, @top + y, width, height, Style.see_through(color(options[:fill]), opacity))
            Style.draw_frame(@bitmap, @left + x, @top + y, width, height, edge, @palette, opacity)
          else
            Style.draw_box(@bitmap, @left + x, @top + y, width, height, @palette, opacity)
            Style.draw_frame(@bitmap, @left + x, @top + y, width, height, edge, @palette, opacity) if edge
          end
          moving_outline(x, y, width, height, moving_edge, Style.frame_width(@palette) - 1) if moving_edge
        end

        # Draws a box's frame in the theme's look without filling it, its edge in a color of its own
        # where told, as box frames a fill.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param edge [Color, Symbol, Integer, nil] The edge's color, see color; nil for the theme's.
        def frame(x, y, width, height, edge = nil)
          moving = animated(edge, x, y, width, height)
          Style.draw_frame(@bitmap, @left + x, @top + y, width, height, edge && !moving ? color(edge) : nil, @palette)
          moving_outline(x, y, width, height, moving, Style.frame_width(@palette) - 1) if moving
        end

        # Draws a box's frame in the component's own colors, not greyed while it takes no input, as a
        # button that takes no input keeps the one border.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        def live_frame(x, y, width, height)
          Style.draw_frame(@bitmap, @left + x, @top + y, width, height, nil, @colors)
        end

        # Draws the mark of a field, a box or a row that holds the keys: the inner line of its frame
        # in FOCUS_COLOR.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        def focus_line(x, y, width, height)
          frame(x, y, width, height, FOCUS_COLOR)
        end

        # Fills a background: a color, :theme for the look's own back, or a Hash with its :color and a
        # :fade, [side, pixels], over whose last pixels toward that side it thins from its alpha to
        # nothing, drawn as Bitmap#gradient_fill_rect draws it.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param look [Color, Symbol, Integer, Hash, Boolean, nil] The background, nil or false for none.
        # @param opacity [Integer, nil] How opaque it draws, nil for whole.
        def background(x, y, width, height, look, opacity = nil)
          fade = look.is_a?(Hash) ? look[:fade] : nil
          look = look[:color] if look.is_a?(Hash)
          return if look.nil? || look == false || width <= 0 || height <= 0

          moving = look == :theme || fade ? nil : animated(look, x, y, width, height)
          return paint(x, y, width, height, moving) if moving

          drawn = Style.see_through(look == :theme ? Style.colors(@palette).back : color(look), opacity)
          return @bitmap.fill_rect(@left + x, @top + y, width, height, drawn) unless fade

          faded_fill(x, y, width, height, drawn, fade[0], fade[1].to_i)
        end

        # Draws a border along the inside of a rectangle, or of a pill with :shape => :pill: thick rings
        # of a color; with :theme the theme's frame, its rim the outer pixel where the rim shows and
        # its edge the rest, at least one pixel of each; with :shade a darker shade of the color :of
        # names.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param look [Color, Symbol, Integer, Boolean, nil] The border, nil or false for none.
        # @param thick [Integer] Its pixels.
        # @param options [Hash] :shape (:box or :pill), :of (the color :shade darkens), :opacity (how
        #   opaque it draws, nil for whole).
        def border(x, y, width, height, look, thick = 1, options = {})
          return if look.nil? || look == false || thick <= 0 || width <= 0 || height <= 0

          look = darker(color(options[:of] || :primary)) if look == :shade
          return pill(x, y, width, height, :edge => look, :thick => thick) if options[:shape] == :pill
          return theme_border(x, y, width, height, thick, options[:opacity]) if look == :theme

          thick.times do |ring|
            if options[:opacity]
              Style.draw_line_box(@bitmap, @left + x, @top + y, width, height, Style.see_through(color(look), options[:opacity]), ring)
            else
              outline(x, y, width, height, look, ring)
            end
          end
        end

        # Tells where a part of the component lies on the picture, for what draws on the picture
        # itself, such as TextBox.
        #
        # @param x [Integer] The part's left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @return [Rect] The part on the picture.
        def area(x, y, width, height)
          Rect.new(@left + x, @top + y, width, height)
        end

        # Draws the frame of a rectangle one line thick, in the theme's edge color unless told
        # otherwise, without filling it; a line is a pixel of the picture, a real pixel above scale 1.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param look [Color, Symbol, Integer] The color, see color.
        # @param inset [Integer] The lines it lies inside the rectangle's edge.
        def outline(x, y, width, height, look = :edge, inset = 0)
          moving = animated(look, x, y, width, height)
          return moving_outline(x, y, width, height, moving, inset) if moving

          Style.draw_line_box(@bitmap, @left + x, @top + y, width, height, color(look), inset)
        end

        # Draws a pill, a box whose ends are half circles, as MudBlazor draws a chip: filled, ringed
        # along its inside, or both.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param options [Hash] :fill (a color, see color), :edge (a color for the ring, :shade a darker
        #   shade of the fill as border draws it, :theme the frame every part has, see themed_pill),
        #   :thick (the ring's pixels, 1 by default).
        def pill(x, y, width, height, options = {})
          return themed_pill(x, y, width, height, options[:fill]) if options[:edge] == :theme

          fill = options[:fill]
          edge = options[:edge] == :shade ? darker(color(fill)) : options[:edge]
          ring = edge ? options[:thick] || 1 : 0
          unless real_scale == 1
            layers = edge ? [[edge, 0], [fill, ring]] : [[fill, 0]]
            return real_layers(x, y, width, height, layers.map { |look, inset| [look, pill_corners(x, y, width, height, inset)] })
          end

          pill_rows(x + ring, y + ring, width - 2 * ring, height - 2 * ring, fill, 0) if fill
          pill_rows(x, y, width, height, edge, ring) if edge
        end

        # Fills a rectangle.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param fill [Color, Symbol, Integer] The color, see color.
        # @param options [Hash] :under (a color, see color, the fill shows on, as dimmed) and
        #   :opacity (how strongly the fill shows on it, from 0 to 255).
        def fill(x, y, width, height, fill, options = {})
          moving = animated(fill, x, y, width, height)
          return paint(x, y, width, height, moving, options) if moving

          @bitmap.fill_rect(@left + x, @top + y, width, height, fill_color(plain_color(fill), options))
        end

        # Fills a box with a gradient from one color to another, as Bitmap#gradient_fill_rect does.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param from [Color, Symbol, Integer] The first color, see color.
        # @param to [Color, Symbol, Integer] The last color.
        # @param vertical [Boolean] Whether it runs down instead of right.
        def gradient_box(x, y, width, height, from, to, vertical = false)
          fill_gauge(x, y, width, height, [color(from), color(to)], vertical)
        end

        # Draws a pill in the frame every part has, as Style.draw_frame draws a box's: the rim its outer
        # pixel where the rim shows and the edge within it, filled inside both where told.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param fill [Color, Symbol, Integer, nil] The fill, see color; nil for none.
        def themed_pill(x, y, width, height, fill)
          deep = Style.frame_width(@palette)
          unless real_scale == 1
            layers = framed_looks(fill).map { |look, inset| [look, pill_corners(x, y, width, height, inset)] }
            return real_layers(x, y, width, height, layers)
          end

          pill_rows(x + deep, y + deep, width - 2 * deep, height - 2 * deep, fill, 0) if fill
          pill_rows(x, y, width, height, :rim, 1) if deep > 1
          pill_rows(x + deep - 1, y + deep - 1, width - 2 * deep + 2, height - 2 * deep + 2, :edge, 1)
        end

        # Tells the looks of a shape in the frame every part has from the outside in, each with the
        # lines it lies inside the shape's outer edge: the rim where it shows, the edge, the fill.
        #
        # @param fill [Color, Symbol, Integer, nil] The fill, see color; nil for none, a hole.
        # @return [Array<Array>] Each look and its lines.
        def framed_looks(fill)
          deep = Style.frame_width(@palette)
          looks = deep > 1 ? [[:rim, 0]] : []
          looks + [[:edge, deep - 1], [fill, deep]]
        end

        # Draws a round spot in the frame every part has, as Style.draw_frame draws a box's: the rim its
        # outer pixel where the rim shows and the edge within it, filled inside both.
        #
        # @param x [Integer] Its middle's left in the component.
        # @param y [Integer] Its middle's top.
        # @param radius [Integer] Its radius.
        # @param fill [Color, Symbol, Integer] The fill, see color.
        def framed_disc(x, y, radius, fill)
          scale = real_scale
          if scale == 1
            framed_looks(fill).each { |look, inset| disc(x, y, radius - inset, look) if look }
            return
          end

          middle = @bitmap.mf_real_spot(@left + x, @top + y)
          layers = framed_looks(fill).map { |look, inset| [look, Canvas.circle(middle[0], middle[1], radius * scale - inset)] }
          real_layers(x - radius, y - radius, 2 * radius, 2 * radius, layers)
        end

        # Draws a hexagon with flat sides at its top and bottom in the frame every part has, as
        # Style.draw_frame draws a box's: the rim its outer pixel where the rim shows and the edge
        # within it, filled inside both.
        #
        # @param x [Float] Its middle's left in the component.
        # @param y [Float] Its middle's top.
        # @param side [Float] Its middle to a corner.
        # @param fill [Color, Symbol, Integer] The fill, see color.
        def framed_hexagon(x, y, side, fill)
          framed_polygon(fill) { |inset| Canvas.round_corners(x, y, side - Canvas.hexagon_inset(inset), 6) }
        end

        # Draws a closed shape in the frame every part has, as Style.draw_frame draws a box's: the rim
        # its outer pixel where the rim shows and the edge within it, filled inside both, in one pass;
        # a hole inside it keeps what lies under it, such as a picture drawn before.
        #
        # @param fill [Color, Symbol, Integer] The fill, see color.
        # @param hole [Array<Array<Float>>, nil] The hole's corners in order in the component, inside
        #   the fill; nil for none.
        # @yieldparam inset [Numeric] The pixels of the component the shape lies inside its outer
        #   edge, a line a real pixel above scale 1.
        # @yieldreturn [Array<Array<Float>>] Its corners in order at that inset.
        def framed_polygon(fill, hole = nil)
          line = line_px
          if real_scale == 1
            layers = framed_looks(fill).map { |look, inset| [look, yield(inset)] }
            layers << [nil, hole] if hole
            return Canvas.hard_layers(layers) { |look, left, row, width| @bitmap.fill_rect(@left + left, @top + row, width, 1, color(look)) }
          end

          layers = framed_looks(fill).map { |look, inset| [look, real_corners(yield(inset * line))] }
          layers << [nil, real_corners(hole)] if hole
          real_layers(0, 0, @width, @height, layers)
        end

        # Draws a check box: a square in the field's color in the frame every part has, its middle
        # filled in the mark's color while on and a bar across it while neither.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param side [Integer] Its side.
        # @param state [Boolean, nil] true while on, false while off, nil for neither.
        # @param mark [Symbol, Color, nil] The mark's color, nil for ON_COLOR.
        def check(x, y, side, state, mark = nil)
          box(x, y, side, side, :fill => :field)
          return if state == false

          inset = side / CHECK_INSET_SHARE
          return fill(x + inset, y + inset, side - 2 * inset, side - 2 * inset, mark || ON_COLOR) if state

          fill(x + inset, y + side / 2 - 1, side - 2 * inset, 2, mark || ON_COLOR)
        end

        # Fills a round spot, such as the knob of a slider: row by row at scale 1 (Canvas.circle_rows),
        # its square on whole pixels, the radius rounded where its middle is a whole pixel and its
        # side would not be; above scale 1 at the real pixels with soft edges (Canvas.fill_layers).
        #
        # @param x [Numeric] Its middle's left in the component.
        # @param y [Numeric] Its middle's top.
        # @param radius [Numeric] Its radius.
        # @param fill [Color, Symbol, Integer] The color, see color.
        def disc(x, y, radius, fill)
          drawn = color(fill)
          scale = real_scale
          unless scale == 1
            middle = @bitmap.mf_real_spot(@left + x, @top + y)
            return real_layers(x - radius, y - radius, 2 * radius, 2 * radius, [[fill, Canvas.circle(middle[0], middle[1], radius * scale)]])
          end

          radius = radius.round unless [x - radius, y - radius, 2 * radius].all? { |value| value % 1 == 0 }
          left = (x - radius).floor
          top = (y - radius).floor
          Canvas.circle_rows((2 * radius).round).each_with_index do |(from, width), row|
            @bitmap.fill_rect(@left + left + from, @top + top + row, width, 1, drawn) if width > 0
          end
        end

        # Fills a shape given as its rows: each row a list of spans, each [left, width]; above scale
        # 1 its outline instead, at the real pixels with soft edges (Canvas.fill_layers).
        #
        # @param x [Integer] The shape's left in the component.
        # @param y [Integer] Its top.
        # @param rows [Array<Array<Array<Integer>>>] The spans of each row, from its top.
        # @param fill [Color, Symbol, Integer] The color, see color.
        # @param corners [Array<Array<Float>>, nil] Its outline's corners in order from its left and
        #   top; nil to fill the rows at every scale.
        def spans(x, y, rows, fill, corners = nil)
          drawn = color(fill)
          return polygon(corners.map { |left, top| [x + left, y + top] }, fill) if corners && real_scale != 1

          rows.each_with_index do |row, place|
            row.each { |left, width| @bitmap.fill_rect(@left + x + left, @top + y + place, width, 1, drawn) }
          end
        end

        # Draws a ring, such as a dial's: its rows as spans of whole pixels at scale 1, the outer and
        # the inner circle's rows (Canvas.circle_rows), above it at the real pixels with soft edges
        # (Canvas.fill_layers).
        #
        # @param x [Integer] Its middle's left in the component.
        # @param y [Integer] Its middle's top.
        # @param radius [Integer] Its outer radius.
        # @param thick [Integer] Its width inward from that radius.
        # @param fill [Color, Symbol, Integer] The color, see color.
        # @param options [Hash] :under and :opacity, see fill.
        def ring(x, y, radius, thick, fill, options = {})
          drawn = fill_color(plain_color(fill), options)
          inner = radius - thick
          scale = real_scale
          unless scale == 1
            middle_x, middle_y = @bitmap.mf_real_spot(@left + x, @top + y)
            layers = [[drawn, Canvas.circle(middle_x, middle_y, radius * scale)]]
            layers << [nil, Canvas.circle(middle_x, middle_y, inner * scale)] if inner > 0
            return Canvas.fill_layers(@bitmap, layers)
          end

          holes = inner > 0 ? Canvas.circle_rows(2 * inner) : []
          left = @left + x - radius
          top = @top + y - radius
          Canvas.circle_rows(2 * radius).each_with_index do |(from, width), row|
            hole = row >= thick ? holes[row - thick] : nil
            if hole && hole[1] > 0
              hole_from = thick + hole[0]
              next if hole_from <= from

              @bitmap.fill_rect(left + from, top + row, hole_from - from, 1, drawn)
              @bitmap.fill_rect(left + hole_from + hole[1], top + row, hole_from - from, 1, drawn)
            elsif width > 0
              @bitmap.fill_rect(left + from, top + row, width, 1, drawn)
            end
          end
        end

        # Fills a closed shape given by its corners, such as a thick line, an arrow head or a hexagon:
        # row by row at scale 1, above it at the real pixels with soft edges (Canvas.fill_layers).
        #
        # @param corners [Array<Array<Float>>] The corners in order, each [x, y] in the component.
        # @param fill [Color, Symbol, Integer] The color, see color.
        def polygon(corners, fill)
          return real_layers(0, 0, @width, @height, [[fill, real_corners(corners)]]) unless real_scale == 1

          drawn = color(fill)
          Canvas.real_rows([corners]) { |left, row, width| @bitmap.fill_rect(@left + left, @top + row, width, 1, drawn) }
        end

        # Fills shapes nested from the outside in at the real pixels with soft edges, see
        # Canvas.fill_layers, one in an animated color in its bands (real_stops); where the DLL cannot
        # fill them, in whole real pixels, an animated one's rows painted in its bands.
        #
        # @param x [Integer] The left of the box they lie in, in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param layers [Array<Array>] Each shape's look (see color; nil for a hole) and its outline's
        #   corners in the picture's own pixels, nil where it is empty; the outermost first.
        def real_layers(x, y, width, height, layers)
          looks = layers.select { |_, corners| corners }.map do |look, corners|
            [look && (animated(look, x, y, width, height) || color(look)), corners]
          end
          return if looks.empty?

          soft = looks.map { |look, corners| [look.nil? || look.is_a?(Color) ? look : real_stops(look, x, width), corners] }
          return if Canvas.soft_filled?(@bitmap, [soft])

          Canvas.hard_layers(looks) do |look, left, row, across|
            look.is_a?(Color) ? @bitmap.mf_native_fill_rect(left, row, across, 1, look) : paint_real(left, row, across, 1, look)
          end
        end

        # Tells corners in the component at the picture's own pixels.
        #
        # @param corners [Array<Array<Float>>] The corners, each [x, y] in the component.
        # @return [Array<Array<Float>>] The same corners in the picture's own pixels.
        def real_corners(corners)
          corners.map { |left, top| @bitmap.mf_real_spot(@left + left, @top + top) }
        end

        # Moves a box's edges onto the whole real pixels a drawn box's edges take (mf_real_box), so the
        # straight sides of a closed shape in it, and the lines along them, lie on whole pixels.
        #
        # @param box [Array<Numeric>] Its left, top, right and bottom in the component.
        # @return [Array<Numeric>] The same box, its edges on whole real pixels above scale 1.
        def real_edges(box)
          return box if real_scale == 1

          left, top, right, bottom = box
          x, y, across, down = @bitmap.mf_real_box(@left + left, @top + top, right - left, bottom - top)
          first = @bitmap.mf_game_spot(x, y)
          last = @bitmap.mf_game_spot(x + across, y + down)
          [first[0] - @left, first[1] - @top, last[0] - @left, last[1] - @top]
        end

        # Tells the outline of a pill some lines inside a box at the picture's own pixels.
        #
        # @param x [Integer] The box's left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param inset [Integer] The lines, each a real pixel, the pill lies inside the box.
        # @return [Array<Array<Float>>, nil] The corners in order, nil where nothing is left inside.
        def pill_corners(x, y, width, height, inset)
          left, top, across, down = @bitmap.mf_real_box(@left + x, @top + y, width, height)
          return nil if across <= 2 * inset || down <= 2 * inset

          Canvas.pill_outline(left + inset, top + inset, across - 2 * inset, down - 2 * inset)
        end

        # Fills shapes nested from the outside in on a bitmap at its own pixels, each over the ones
        # before as a painter lays them, a shape of no color cutting a hole down to what lay under them
        # all: in one pass with soft edges through the DLL (ShapeFill), each pixel taking each color by
        # the share of it the shape covers, else in whole pixels (hard_layers), as where the DLL cannot
        # reach the game's pixels.
        #
        # @remarks Filling the shapes one after another left a hairline of what lay under them where two
        #   met, as each soft edge let it through by half.
        # @param bitmap [Bitmap] The bitmap.
        # @param layers [Array<Array>] Each shape's color (nil for a hole) and its outline's corners in
        #   order in the bitmap's own pixels; the outermost first.
        def self.fill_layers(bitmap, layers)
          fill_stacks(bitmap, [layers])
        end

        # Fills stacks of shapes side by side on a bitmap at its own pixels, each stack nested from
        # the outside in as fill_layers fills it, in one pass so stacks that meet leave no seam either,
        # such as the lit and the shaded half of a bevelled frame.
        #
        # @param bitmap [Bitmap] The bitmap.
        # @param stacks [Array<Array<Array>>] The stacks, each its shapes as fill_layers takes them;
        #   no two stacks overlap.
        def self.fill_stacks(bitmap, stacks)
          stacks = stacks.reject { |layers| layers.empty? }
          return if stacks.empty? || soft_filled?(bitmap, stacks)

          stacks.each { |layers| hard_layers(layers) { |color, left, row, width| bitmap.mf_native_fill_rect(left, row, width, 1, color) } }
        end

        # Has the DLL fill stacks of shapes on a bitmap's own pixels with soft edges.
        #
        # @param bitmap [Bitmap] The bitmap.
        # @param stacks [Array<Array<Array>>] The stacks, see fill_stacks; a shape's look may also be
        #   colors along x, each [x, color] in the bitmap's own pixels from the left (real_stops).
        # @return [Boolean] Whether the DLL filled them.
        def self.soft_filled?(bitmap, stacks)
          return false unless Mod_Framework.available?

          channels = lambda { |color| [color.red.to_i, color.green.to_i, color.blue.to_i, color.alpha.to_i] }
          request = stacks.map do |layers|
            layers.map do |look, corners|
              sent = look.is_a?(Array) ? look.map { |x, color| [(x * SHAPE_PARTS).round] + channels.call(color) } : look && channels.call(look)
              [sent, [corners.flat_map { |x, y| [(x * SHAPE_PARTS).round, (y * SHAPE_PARTS).round] }]]
            end
          end
          Mod_Framework.bridge.call(SHAPE_TOPIC, [Pictures.address(bitmap), bitmap.mf_native_width, bitmap.mf_native_height, SHAPE_PARTS, request]) == true
        end

        # Tells the whole pixels of shapes nested from the outside in, painted in their order: each
        # shape with a color its rows (real_rows), less the first hole inside it.
        #
        # @param layers [Array<Array>] Each shape's look (nil for a hole) and its outline's corners in
        #   order; the outermost first.
        # @yieldparam look [Object] A shape's look.
        # @yieldparam left [Integer] A span's left.
        # @yieldparam row [Integer] Its row.
        # @yieldparam width [Integer] Its width.
        def self.hard_layers(layers)
          layers.each_with_index do |(look, corners), index|
            next unless look

            hole = layers[index + 1..-1].find { |each, _| each.nil? }
            real_rows(hole ? [corners, hole[1]] : [corners]) { |left, row, width| yield look, left, row, width }
          end
        end

        # Tells the spans of whole pixels shapes fill row by row, each pixel whose middle lies inside
        # an odd count of their outlines.
        #
        # @param outlines [Array<Array<Array<Float>>>] Each outline's corners in order.
        # @yieldparam left [Integer] A span's left.
        # @yieldparam row [Integer] Its row.
        # @yieldparam width [Integer] Its width.
        def self.real_rows(outlines)
          tops = outlines.flatten(1).map { |corner| corner[1] }
          (tops.min.floor...tops.max.ceil).each do |row|
            middle = row + 0.5
            crossings = []
            outlines.each do |corners|
              corners.each_with_index do |(x1, y1), index|
                x2, y2 = corners[(index + 1) % corners.size]
                next if (y1 <= middle) == (y2 <= middle)

                crossings << x1 + (middle - y1) * (x2 - x1) / (y2 - y1)
              end
            end
            crossings.sort.each_slice(2) do |from, to|
              next unless to

              left = from.round
              width = to.round - left
              yield left, row, width if width > 0
            end
          end
        end

        # Tells the rows of a circle filling a square, in whole pixels, each as near its edge as a
        # pixel can lie.
        #
        # @param side [Integer] The square's side.
        # @return [Array<Array<Integer>>] Each row's left in the square and its width.
        def self.circle_rows(side)
          radius = side / 2.0
          Array.new(side) do |row|
            middle = row + 0.5 - radius
            left = (radius - Math.sqrt([radius * radius - middle * middle, 0].max)).round
            [left, side - 2 * left]
          end
        end

        # Tells the corners of a circle in order, as many as keep its edge round at its size.
        #
        # @param x [Numeric] Its middle's left.
        # @param y [Numeric] Its middle's top.
        # @param radius [Numeric] Its radius.
        # @return [Array<Array<Float>>] The corners.
        def self.circle(x, y, radius)
          round_corners(x, y, radius, [arc_steps(radius, 360), 3].max)
        end

        # Tells how many straight pieces an arc takes so none strays more than ROUND_ERROR from it.
        #
        # @param radius [Numeric] Its radius.
        # @param degrees [Numeric] The degrees it spans.
        # @return [Integer] The pieces, at least 1.
        def self.arc_steps(radius, degrees)
          return 1 if radius <= 0

          piece = 2 * Math.acos([1 - ROUND_ERROR / radius.to_f, -1.0].max)
          [(degrees * Math::PI / 180 / piece).ceil, 1].max
        end

        # Tells the corners of a pill filling a box, its ends half circles as high as it, or as wide
        # where it is narrower than high.
        #
        # @param left [Numeric] The box's left.
        # @param top [Numeric] Its top.
        # @param width [Numeric] Its width.
        # @param height [Numeric] Its height.
        # @return [Array<Array<Float>>] The corners in order.
        def self.pill_outline(left, top, width, height)
          radius = [width, height].min / 2.0
          rounded_box([left, top, left + width, top + height], radius, nil, 0, arc_steps(radius, 90))
        end

        # Fills a pill on a bitmap: row by row at scale 1, above it at the real pixels with soft
        # edges, the shape a pill of Canvas draws.
        #
        # @param bitmap [Bitmap] The bitmap.
        # @param x [Integer] Its left.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param color [Color] Its color.
        def self.fill_pill(bitmap, x, y, width, height, color)
          unless (bitmap.respond_to?(:mf_scale_value) ? bitmap.mf_scale_value : 1) == 1
            return fill_layers(bitmap, [[color, pill_outline(*bitmap.mf_real_box(x, y, width, height))]])
          end

          pill_insets(width, height).each_with_index { |inset, row| bitmap.fill_rect(x + inset, y + row, width - 2 * inset, 1, color) }
        end

        # Cuts a closed shape to the side of a straight line it keeps: the spots where a * x + b * y
        # is at most c.
        #
        # @param corners [Array<Array<Float>>] The shape's corners in order; it has no dent.
        # @param a [Numeric] The line's factor of x.
        # @param b [Numeric] Its factor of y.
        # @param c [Numeric] Its bound.
        # @return [Array<Array<Float>>] The corners of what is kept, in the same order; none where
        #   nothing is.
        def self.clip(corners, a, b, c)
          kept = []
          corners.each_with_index do |corner, index|
            following = corners[(index + 1) % corners.size]
            here = a * corner[0] + b * corner[1] - c
            there = a * following[0] + b * following[1] - c
            kept << corner if here <= 0
            next unless (here <= 0) != (there <= 0)

            share = here / (here - there)
            kept << [corner[0] + (following[0] - corner[0]) * share, corner[1] + (following[1] - corner[1]) * share]
          end
          kept
        end

        # Tells the corners of a shape of equal sides round a middle, the first straight right of it,
        # such as a hexagon with flat sides at its top and bottom, or a ring of many corners drawn as a
        # circle.
        #
        # @param x [Float] The middle's left.
        # @param y [Float] The middle's top.
        # @param radius [Numeric] The middle to a corner.
        # @param count [Integer] The corners.
        # @return [Array<Array<Float>>] The corners in order.
        def self.round_corners(x, y, radius, count)
          (0...count).map { |corner| [x + radius * Math.cos(corner * 2 * Math::PI / count), y + radius * Math.sin(corner * 2 * Math::PI / count)] }
        end

        # Tells the corners of a box with rounded corners going round it clockwise, and of a tail that
        # leaves one of its edges and is of a piece with it, such as a speech bubble's; one corner
        # may instead be bitten out round a spot near it, such as round a map pin's head.
        #
        # @param box [Array<Numeric>] Its left, top, right and bottom.
        # @param radius [Numeric] The radius of its corners.
        # @param tail [Array, nil] The edge it leaves (:top, :right, :bottom or :left), its length,
        #   half its base and where along the edge it leaves, nil or left out for the middle; nil for
        #   none.
        # @param inset [Numeric] The pixels the shape lies inside the box's edge.
        # @param steps [Integer] The straight pieces of each corner, see quarter_steps.
        # @param bite [Array, nil] The corner bitten out (one of BITES), the bite's radius and its
        #   middle's left and top; nil for none.
        # @return [Array<Array<Float>>] The corners in order.
        def self.rounded_box(box, radius, tail, inset = 0, steps = QUARTER_STEPS, bite = nil)
          left, top, right, bottom = box[0] + inset, box[1] + inset, box[2] - inset, box[3] - inset
          radius = [radius - inset, 0].max
          edge, length, half, along = tail
          half = [half.to_i - inset, 0].max
          across = along || (left + right) / 2.0
          down = along || (top + bottom) / 2.0
          bitten, bite_radius, bite_x, bite_y = bite
          bite_radius = bite_radius.to_f + inset if bite
          corners = []
          corners.concat(tail_corners([across, top], [0, -1], length, half)) if edge == :top
          corners.concat(bitten == :top_right ? bite_arc(bite_x, bite_y, bite_radius, :top_right, right, top, steps) : quarter(right - radius, top + radius, radius, -90, steps))
          corners.concat(tail_corners([right, down], [1, 0], length, half)) if edge == :right
          corners.concat(bitten == :bottom_right ? bite_arc(bite_x, bite_y, bite_radius, :bottom_right, right, bottom, steps) : quarter(right - radius, bottom - radius, radius, 0, steps))
          corners.concat(tail_corners([across, bottom], [0, 1], length, half)) if edge == :bottom
          corners.concat(bitten == :bottom_left ? bite_arc(bite_x, bite_y, bite_radius, :bottom_left, left, bottom, steps) : quarter(left + radius, bottom - radius, radius, 90, steps))
          corners.concat(tail_corners([left, down], [-1, 0], length, half)) if edge == :left
          corners.concat(bitten == :top_left ? bite_arc(bite_x, bite_y, bite_radius, :top_left, left, top, steps) : quarter(left + radius, top + radius, radius, 180, steps))
          corners
        end

        # The corners of a box a bite may take out, see rounded_box.
        BITES = [:top_left, :top_right, :bottom_right, :bottom_left].freeze

        # Tells the corners of the arc a bite out of a box's corner leaves, going round the box
        # clockwise from where the bite meets the edge before the corner to where it meets the edge
        # after it.
        #
        # @param x [Numeric] The bite's middle's left.
        # @param y [Numeric] Its middle's top.
        # @param radius [Numeric] Its radius.
        # @param corner [Symbol] The corner, one of BITES.
        # @param across [Numeric] The left or right edge at the corner.
        # @param down [Numeric] The top or bottom edge at the corner.
        # @param steps [Integer] The arc's straight pieces.
        # @return [Array<Array<Float>>] The corners.
        def self.bite_arc(x, y, radius, corner, across, down, steps)
          side = Math.acos(UI.within((across - x) / radius, -1.0, 1.0))
          edge = Math.asin(UI.within((down - y) / radius, -1.0, 1.0))
          first, last = case corner
                        when :top_left then [side, edge]
                        when :top_right then [Math::PI - edge, side]
                        when :bottom_right then [2 * Math::PI - side, Math::PI - edge]
                        else [2 * Math::PI + edge, 2 * Math::PI - side]
                        end
          (0..steps).map do |step|
            angle = first + (last - first) * step / steps
            [x + radius * Math.cos(angle), y + radius * Math.sin(angle)]
          end
        end

        # The steps of a rounded corner's quarter circle at scale 1.
        QUARTER_STEPS = 4

        # Tells the corners of a quarter circle going round clockwise.
        #
        # @param x [Numeric] Its middle's left.
        # @param y [Numeric] Its middle's top.
        # @param radius [Numeric] Its radius.
        # @param from [Integer] The degrees it starts at, 0 straight right of its middle.
        # @param steps [Integer] Its straight pieces.
        # @return [Array<Array<Float>>] The corners.
        def self.quarter(x, y, radius, from, steps = QUARTER_STEPS)
          (0..steps).map do |step|
            angle = (from + 90.0 * step / steps) * Math::PI / 180
            [x + radius * Math.cos(angle), y + radius * Math.sin(angle)]
          end
        end

        # Tells the corners of a tail that leaves an edge at a spot, going round clockwise.
        #
        # @param spot [Array<Float>] Where its base's middle lies on the edge.
        # @param way [Array<Integer>] Which way it points, out of the shape.
        # @param length [Numeric] Its length.
        # @param half [Numeric] Half its base.
        # @return [Array<Array<Float>>] Its corners.
        def self.tail_corners(spot, way, length, half)
          along = [-way[1], way[0]]
          [[spot[0] - along[0] * half, spot[1] - along[1] * half], [spot[0] + way[0] * length, spot[1] + way[1] * length],
           [spot[0] + along[0] * half, spot[1] + along[1] * half]]
        end

        # Tells the corners of a teardrop going round it clockwise: a circle and a point of a piece with
        # it, such as a map pin's, its sides running straight from the circle, where they leave it some
        # degrees to either side of the point's way, to the tip; inside its outer edge the same shape
        # with its circle shrunk and its sides moved in square to themselves.
        #
        # @param x [Numeric] The circle's middle's left.
        # @param y [Numeric] Its middle's top.
        # @param radius [Numeric] Its radius.
        # @param way [Array<Numeric>] Which way the point points, such as [1, 0] for right.
        # @param length [Numeric] The middle to the tip, more than the radius.
        # @param spread [Numeric] The radians to either side of the way where the sides leave the circle.
        # @param inset [Numeric] The pixels the shape lies inside its outer edge.
        # @param steps [Integer] The straight pieces of a quarter circle, see quarter_steps.
        # @return [Array<Array<Float>>] The corners in order, none for a shape inset to nothing.
        def self.teardrop(x, y, radius, way, length, spread, inset = 0, steps = QUARTER_STEPS)
          shrunk = radius - inset
          return [] if shrunk <= 0

          angle = Math.atan2(way[1], way[0])
          along = [radius * Math.cos(spread) - length, radius * Math.sin(spread)]
          size = Math.hypot(along[0], along[1])
          along = [along[0] / size, along[1] / size]
          reach = [length - inset / along[1], shrunk].max
          meet = along[0] * reach
          ahead = meet * meet - (reach * reach - shrunk * shrunk)
          leave = ahead > 0 ? -meet - Math.sqrt(ahead) : 0
          start = Math.atan2(along[1] * leave, reach + along[0] * leave)
          sweep = 2 * Math::PI - 2 * start
          pieces = [(steps * 2 * sweep / Math::PI).ceil, 1].max
          [[x + Math.cos(angle) * reach, y + Math.sin(angle) * reach]] +
            (0..pieces).map { |piece| [x + shrunk * Math.cos(angle + start + sweep * piece / pieces), y + shrunk * Math.sin(angle + start + sweep * piece / pieces)] }
        end

        # Tells how much a hexagon's middle to a corner shrinks for its sides to move in by some
        # pixels.
        #
        # @param pixels [Numeric] The pixels.
        # @return [Float] The middle to a corner's pixels.
        def self.hexagon_inset(pixels)
          pixels * 2 / Math.sqrt(3)
        end

        # Tells how far each row of a pill starts in from its sides: its ends are half circles as
        # high as it, or as wide where it is narrower than high.
        #
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @return [Array<Integer>] The pixels by row from its top; none for a pill of no size.
        def self.pill_insets(width, height)
          return [] if width <= 0 || height <= 0

          radius = [width, height].min / 2.0
          straight = height / 2.0 - radius
          Array.new(height) do |row|
            rise = [(row + 0.5 - height / 2.0).abs - straight, 0].max
            (radius - Math.sqrt([radius * radius - rise * rise, 0].max)).round
          end
        end

        # Tells the screen's real pixels in one pixel of the component, more than 1 above 640x480.
        #
        # @return [Numeric] The pixels.
        def real_scale
          @bitmap.respond_to?(:mf_scale_value) ? @bitmap.mf_scale_value : 1
        end

        # Tells the component's pixels a line takes, one real pixel: 1 at scale 1, less above it.
        #
        # @return [Numeric] The pixels.
        def line_px
          scale = real_scale
          scale == 1 ? 1 : 1.0 / scale
        end

        # Tells the straight pieces a rounded corner of a radius takes at the picture's scale: few at
        # scale 1, as many as keep it round at the real pixels above it.
        #
        # @param radius [Numeric] The corner's radius in the component's pixels.
        # @return [Integer] The pieces.
        def quarter_steps(radius)
          scale = real_scale
          scale == 1 ? QUARTER_STEPS : Canvas.arc_steps(radius * scale, 90)
        end

        # Draws a line, one line thick unless told otherwise, in the theme's edge color unless told
        # otherwise; a line is a pixel of the picture, a real pixel above scale 1, on the first real
        # pixels of its box.
        #
        # @param x [Integer] Its start's left in the component.
        # @param y [Integer] Its start's top.
        # @param length [Integer] Its length.
        # @param options [Hash] :direction (:horizontal or :vertical), :color, :thick (its lines, 1
        #   by default).
        def line(x, y, length, options = {})
          thick = options[:thick] || 1
          vertical = options[:direction] == :vertical
          width, height = vertical ? [thick, length] : [length, thick]
          moving = animated(options[:color], x, y, width, height)
          drawn = moving ? nil : color(options[:color] || :edge)
          return paint(x, y, width, height, moving) if moving && real_scale == 1
          return @bitmap.fill_rect(@left + x, @top + y, width, height, drawn) if real_scale == 1

          left, top, real_width, real_height = @bitmap.mf_box(@left + x, @top + y, width, height)
          vertical ? real_width = thick : real_height = thick
          return paint_real(left, top, real_width, real_height, moving) if moving

          @bitmap.mf_native_fill_rect(left, top, real_width, real_height, drawn)
        end

        # Draws a gauge: its well, the part a rate fills inside its border and its border.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param rate [Numeric] How full it is, from 0 to 1.
        # @param options [Hash] :colors (one color, the theme's primary by default, or two the fill
        #   runs between from the left to the right; with :vertical two or three from the top to the
        #   bottom; see color), :trail (a rate above the fill drawn in a darker shade of it), :border
        #   (see border, :shade a darker shade of its first color; the theme's edge by default, false
        #   for none), :border_width (its pixels, 1 by default), :well (its well as background takes
        #   it, false for none; the theme's well by default), :fill_from (:left, by default, or
        #   :bottom, where its fill starts), :split (see bar_span).
        def gauge(x, y, width, height, rate, options = {})
          given = Array(options[:colors] || [:primary])
          colors = given.map { |each| color(each) }
          look = options.key?(:border) ? options[:border] : :theme
          thick = look.nil? || look == false ? 0 : (options[:border_width] || 1)
          track, inside = gauge_boxes(x, y, width, height, look, thick, options[:split])
          from = options[:fill_from]
          filled = gauge_fill(inside, rate, from)
          moving = given.size == 1 ? animated(given[0], *filled) : nil
          options[:well].nil? ? @bitmap.fill_rect(@left + track[0], @top + track[1], track[2], track[3], @palette.well) : background(*(track + [options[:well]]))
          draw_trail(gauge_fill(inside, options[:trail], from), filled, from, darker(colors.last)) if options[:trail]
          moving ? paint(*(filled + [moving])) : fill_gauge(*(filled + [colors, options[:vertical]]))
          border(*(track + [look, thick, { :of => given.first }]))
        end

        # Tells a gauge's track, laid onto the real pixels by bar_box, and the inside its fill takes
        # within its border, the border as deep as it draws on that track.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param look [Object] Its border, see border.
        # @param thick [Integer] The border's pixels.
        # @param split [Array<Integer>, nil] The bar's place among the bars its box splits into, see bar_span.
        # @return [Array<Array<Numeric>>] The track and the inside, each left, top, width and height.
        def gauge_boxes(x, y, width, height, look, thick, split = nil)
          track = bar_box(x, y, width, height, 0, split)
          [track, bar_box(x, y, width, height, border_depth(look, thick, [track[2], track[3]].min), split)]
        end

        # Lays a bar's box onto the screen's real pixels once: its thickness (the shorter side) its own
        # length rounded to the nearest whole real pixel, so bars of one size draw equally thick
        # wherever they lie, ending on the real pixel of the box's far edge, and its length from edge to
        # edge on their nearest real pixels, so it lines up with the boxes beside it and under it; the
        # bars a box splits into fill it from edge to edge instead (bar_span).
        #
        # @remarks A box filled by its edges (Screen::Layer.box) takes a pixel more or less by where
        #   it lies, so two bars 2 px high at a UI factor of 1.82 would draw 3 and 4 real pixels high.
        #   The thickness can reach a real pixel past the box, which a part drawn anew clears with the
        #   margin Roots#paint_spot redraws around it.
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param inset [Integer] The lines it shrinks by on every side, such as its border's, each a
        #   real pixel above scale 1.
        # @param split [Array<Integer>, nil] The bar's place among the bars the box splits into, see bar_span.
        # @return [Array<Numeric>] Its left, top, width and height in the component's pixels, which
        #   land on whole real pixels.
        def bar_box(x, y, width, height, inset = 0, split = nil)
          scale = real_scale
          return [x + inset, y + inset, width - 2 * inset, height - 2 * inset] if scale == 1 && split.nil?

          box = scale == 1 ? [@left + x, @top + y, width, height] : @bitmap.mf_real_box(@left + x, @top + y, width, height)
          left, wide = bar_span(box[0], box[2], width, width <= height, scale, split)
          top, high = bar_span(box[1], box[3], height, height < width, scale, split)
          left += inset
          top += inset
          wide -= 2 * inset
          high -= 2 * inset
          [left / scale.to_f - @left, top / scale.to_f - @top, wide / scale.to_f, high / scale.to_f]
        end

        # Tells where a side of a bar's box lies in real pixels, from the side's span among the
        # bitmap's own pixels (Bitmap#mf_real_box): along the bar the span itself, across it the bar's
        # own length rounded to the nearest whole real pixel, ending on the span's far edge. A box split
        # into bars lays them side by side across the whole span, equally thick but for the last, which
        # takes the pixels an even split leaves over, so they touch each other and both sides of the box.
        #
        # @remarks Bars rounded each in its own box left a gap of 0 to 2 real pixels between them by
        #   where they lay.
        # @param near [Integer] The span's start in real pixels.
        # @param span [Integer] Its length in real pixels.
        # @param length [Numeric] The side's length in the game's pixels.
        # @param across [Boolean] Whether it is the bar's thickness.
        # @param scale [Numeric] The real pixels per pixel.
        # @param split [Array<Integer>, nil] The bar's place among the bars the box splits into and
        #   their count, such as [1, 2], or nil for a box of one bar.
        # @return [Array<Integer>] Its start and its length in real pixels, at least one.
        def bar_span(near, span, length, across, scale, split = nil)
          return [near, [span, 1].max] unless across

          place, count = split || [0, 1]
          return split_span(near, span, place, count) if count > 1

          thick = [(length * scale).round, 1].max
          [near + span - thick, thick]
        end

        # Tells where one of the bars a span splits into lies across it: equally thick, the last
        # taking the pixels left over, together filling the span from edge to edge.
        #
        # @param near [Integer] The span's start in real pixels.
        # @param span [Integer] Its length in real pixels.
        # @param place [Integer] The bar's place among the bars, from 0.
        # @param count [Integer] How many bars it splits into.
        # @return [Array<Integer>] Its start and its length in real pixels, at least one.
        def split_span(near, span, place, count)
          thick = [span / count, 1].max
          [near + place * thick, place == count - 1 ? [span - place * thick, 1].max : thick]
        end

        # Tells the part of a bar's inside a rate fills, whole real pixels long, never past the inside.
        #
        # @param inside [Array<Numeric>] The inside, see gauge_boxes.
        # @param rate [Numeric] How full it is, from 0 to 1.
        # @param from [Symbol, nil] :bottom fills it upward, anything else rightward.
        # @return [Array<Numeric>] The part's left, top, width and height.
        def gauge_fill(inside, rate, from)
          x, y, width, height = inside
          share = UI.within(rate.to_f, 0.0, 1.0)
          scale = real_scale
          whole = lambda { |length| scale == 1 ? (length * share).round : (length * scale * share).round / scale.to_f }
          return [x, y, whole.call(width), height] unless from == :bottom

          filled = whole.call(height)
          [x, y + height - filled, width, filled]
        end

        # Tells how many pixels deep a border draws: thick, a border of the theme as deep as
        # theme_border draws it.
        #
        # @param look [Object] The border, see border.
        # @param thick [Integer] Its pixels.
        # @param side [Integer, nil] The part's shorter side, nil for one of any size.
        # @return [Integer] The pixels.
        def border_depth(look, thick, side = nil)
          look == :theme && thick > 0 ? theme_px(thick, side) : thick
        end

        # Tells how many pixels deep a border of the theme thick pixels wide draws: the rim takes one
        # of them where it is drawn, and it is never thinner than Style.draw_frame's frame.
        #
        # @param thick [Integer] Its pixels.
        # @param side [Integer, nil] The part's shorter side, nil for one of any size.
        # @return [Integer] The pixels.
        def theme_px(thick, side = nil)
          Canvas.theme_depth(thick, @palette, side)
        end

        # Tells whether a border of the theme draws the rim, see Canvas.rim_drawn?.
        #
        # @param thick [Integer] Its pixels.
        # @param side [Integer, nil] The part's shorter side, nil for one of any size.
        # @return [Boolean] Whether it does.
        def rim_drawn?(thick, side)
          Canvas.rim_drawn?(thick, @palette, side)
        end

        # Tells how many pixels deep a border of the theme thick pixels wide draws in a palette's
        # colors, also the room a component keeps for it: the rim takes one of them where it is
        # drawn, and it is never thinner than Style.draw_frame's frame.
        #
        # @param thick [Integer] Its pixels.
        # @param palette [Palette, nil] The colors, nil for the player's preset.
        # @param side [Integer, nil] The part's shorter side, nil for one of any size.
        # @return [Integer] The pixels.
        def self.theme_depth(thick, palette, side = nil)
          frame = rim_drawn?(thick, palette, side) ? 2 : 1
          [thick + frame - 2, frame].max
        end

        # Tells whether a border of the theme draws the rim: where the palette's rim shows and the
        # part keeps INSIDE_LEAST pixels inside it.
        #
        # @param thick [Integer] Its pixels.
        # @param palette [Palette, nil] The colors, nil for the player's preset.
        # @param side [Integer, nil] The part's shorter side, nil for one of any size.
        # @return [Boolean] Whether it does.
        def self.rim_drawn?(thick, palette, side)
          Style.frame_width(palette) > 1 && (side.nil? || side - 2 * [thick, 2].max >= INSIDE_LEAST)
        end

        # Copies a picture into the component, greyed out while disabled.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param source [Bitmap] The picture.
        # @param rect [Rect] The part copied, the whole picture by default.
        # @param opacity [Integer] How opaque.
        def blt(x, y, source, rect = source.rect, opacity = Motion::OPAQUE)
          source, rect = @palette.picture_source(source, rect)
          @bitmap.blt(@left + x, @top + y, source, rect, opacity)
        end

        # Draws a picture scaled into a rectangle of the component, greyed out while disabled.
        #
        # @param source [Bitmap] The picture.
        # @param x [Integer] The rectangle's left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param part [Rect] The part of the picture drawn, all of it by default.
        # @param opacity [Integer, nil] How opaque it draws, nil for whole.
        def picture(source, x, y, width, height, part = source.rect, opacity = nil)
          source, part = @palette.picture_source(source, part)
          @bitmap.stretch_blt(Rect.new(@left + x, @top + y, width, height), source, part, opacity || Motion::OPAQUE)
        end

        # Copies a picture at the screen's real pixels, its middle on a spot of the component, so each
        # of its own pixels takes one real pixel; greyed out while disabled.
        #
        # @param source [Bitmap] The picture.
        # @param x [Numeric] The spot's x in the component.
        # @param y [Numeric] Its y.
        # @param part [Rect] The part copied, the whole picture by default.
        def real_picture(source, x, y, part = source.rect)
          source, own = Screen::Layer.plain { @palette.picture_source(source, part) }
          spot = @bitmap.respond_to?(:mf_real_spot) ? @bitmap.mf_real_spot(@left + x, @top + y) : [@left + x, @top + y]
          copy_real((spot[0] - own.width / 2.0).round, (spot[1] - own.height / 2.0).round, source, own)
        end

        # Tells the real pixels a picture takes to fill a box of the component wherever the box lies:
        # the most its edges round to (Layer.reach).
        #
        # @param x [Numeric] The box's left in the component.
        # @param y [Numeric] Its top.
        # @param width [Numeric] Its width.
        # @param height [Numeric] Its height.
        # @return [Array<Integer>] The width and height, the size of a picture for boxed_picture.
        def real_room(x, y, width, height)
          scale = real_scale
          box = real_box(x, y, width, height)
          [[box[2], Screen::Layer.reach(width, scale)].max, [box[3], Screen::Layer.reach(height, scale)].max]
        end

        # Copies a picture of the real pixels real_room tells into a box of the component, each of its
        # own pixels onto one real pixel, in the middle and cut where the box takes fewer; greyed out
        # while disabled.
        #
        # @param source [Bitmap] The picture, its own pixels the screen's.
        # @param x [Numeric] The box's left in the component.
        # @param y [Numeric] Its top.
        # @param width [Numeric] Its width.
        # @param height [Numeric] Its height.
        def boxed_picture(source, x, y, width, height)
          source, own = Screen::Layer.plain { @palette.picture_source(source, source.rect) }
          left, top, across, down = real_box(x, y, width, height)
          wide = [own.width, across].min
          high = [own.height, down].min
          part = Rect.new(own.x + (own.width - wide) / 2, own.y + (own.height - high) / 2, wide, high)
          copy_real(left + (across - wide) / 2, top + (down - high) / 2, source, part)
        end

        # Tells a box of the component at the picture's own pixels, as a box drawn there fills it
        # (Bitmap#mf_box).
        #
        # @param x [Numeric] The box's left in the component.
        # @param y [Numeric] Its top.
        # @param width [Numeric] Its width.
        # @param height [Numeric] Its height.
        # @return [Array<Integer>] x, y, width and height.
        def real_box(x, y, width, height)
          real_scale == 1 ? [@left + x, @top + y, width, height] : @bitmap.mf_box(@left + x, @top + y, width, height)
        end
        private :real_box

        # Copies a part of a picture onto the canvas' real pixels, each of its own onto one.
        #
        # @param left [Integer] The left it goes to on the picture, in real pixels.
        # @param top [Integer] The top.
        # @param source [Bitmap] The picture.
        # @param part [Rect] The part, in the picture's own pixels.
        def copy_real(left, top, source, part)
          copy = @bitmap.respond_to?(:mf_native_blt) ? :mf_native_blt : :blt
          @bitmap.send(copy, left, top, source, part)
        end
        private :copy_real

        # Copies a picture whole as it is, at the opacity it was drawn in, such as a part drawn once on
        # a picture of its own.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param source [Bitmap] The picture.
        def copy(x, y, source)
          @bitmap.blt(@left + x, @top + y, source, source.rect)
        end

        # Draws a scrollbar in the theme's look, see Style.draw_scrollbar.
        #
        # @param x [Integer] The bar's left in the component.
        # @param y [Integer] Its top.
        # @param height [Integer] Its height.
        # @param first [Integer] The first line or pixel in sight.
        # @param shown [Integer] How many show at once.
        # @param total [Integer] How many there are.
        def scrollbar(x, y, height, first, shown, total)
          Style.draw_scrollbar(@bitmap, @left + x, @top + y, height, first, shown, total, @palette)
        end

        # Finds a color: a Color as it is, [r, g, b(, a)] or "#RRGGBB" as that color, a game text
        # color by its index, or a color name of the theme the component draws in (Palette#named): a
        # text color (:text, :dim, :success, :warning, :error, :gold, :own, and the old :good, :warn
        # and :bad), a box color (:back, :heading, :edge, :picked and the others of Palette::ROLES),
        # a palette role such as :primary (:system for :heading without the DLL) or a color name a
        # mod added; of an animated color name its color at the component's left now. While the
        # component takes no input, the color greyed out (GreyedPalette).
        #
        # @param value [Color, Array, Integer, Symbol, String, nil] The color, nil for the plain text color.
        # @return [Color] The color.
        def color(value)
          @palette.drawn(plain_color(value))
        end

        # Tells whether it drew anything in an animated color, which draws anew every few frames.
        #
        # @return [Boolean] Whether it did.
        def animated?
          @animated ? true : false
        end

        # Finds the color a text draws in: as color finds it, and while the component takes no input
        # greyed out and kept readable on the window (GreyedPalette#drawn_text).
        #
        # @param value [Color, Array, Integer, Symbol, String, nil] The color, nil for the plain text color.
        # @return [Color] The color.
        def text_color(value)
          @palette.drawn_text(plain_color(value || :text))
        end

        # Finds a font size: the normal one is the game's own in the look the game's own windows wear.
        #
        # @param size [Symbol, Integer, nil] The size, see text.
        # @return [Integer] The size in pixels.
        def font_size(size)
          return size if size.is_a?(Integer)
          return @plain_px if @plain_px && (size.nil? || size == :normal)

          UI.font_px(size)
        end

        private

        # Tells whether its component draws its texts on a fill by contrast, see Component#contrast?.
        #
        # @return [Boolean] Whether it does.
        def contrast?
          @component.is_a?(Component) && @component.contrast?
        end

        # Finds the outline of a text: unless the text names one, the :outline of its component or of
        # the nearest component around it that has one; else Style::CONTRAST_OUTLINE for the one
        # that contrasts with the text where its component has contrast, nil for the black one
        # (Style::OUTLINE); false for none, a color found as plain_color finds it.
        #
        # @param value [Color, Integer, Symbol, Boolean, nil] The text's :outline.
        # @return [Color, Symbol, Boolean, nil] The outline as Style.use_font takes it.
        def outline_of(value)
          part = @component
          while value.nil? && part.is_a?(Component)
            value = part.outline
            part = part.parent
          end
          value = Style::CONTRAST_OUTLINE if value.nil? && contrast?
          return value if value.nil? || value.equal?(false) || value.equal?(Style::CONTRAST_OUTLINE)

          plain_color(value)
        end

        # Finds a color as color does, in the theme's own colors; :system in the look of the game's
        # own windows is the color they draw their labels in.
        #
        # @param value [Color, Array, String, Integer, Symbol, Lifted, nil] The color, a color given by
        #   its values (Colors.given), nil for the plain text color.
        # @return [Color] The color.
        def plain_color(value)
          given = Colors.given(value)
          return given if given
          return plain_color(value.name) if value.is_a?(Lifted)
          return UI.text_color(value) if value.is_a?(Integer)
          return Style::TEXT if value.to_s.empty?

          name = value.is_a?(Symbol) ? value : value.to_s.to_sym
          return UI.text_color(GAME_SYSTEM_COLOR) if @game_look && name == :system

          found = @colors.named(name)
          return found if found

          moving = animated(name, 0, 0, @width, @height)
          return moving.colors(1)[0] if moving

          Colors.unknown(@component, name)
          Style::TEXT
        end

        # Finds an animated color name of the component's theme and notes the place drawn in it, which
        # draws anew every few frames while the component shows.
        #
        # @param value [Object] The color.
        # @param x [Integer] The place's left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @return [Animated, nil] The animated color, nil for any other color.
        def animated(value, x, y, width, height)
          lift = value.is_a?(Lifted) ? value.lift : 0
          darkened = value.is_a?(Lifted) && value.darkened ? true : false
          value = value.name if value.is_a?(Lifted)
          return nil unless value.is_a?(Symbol) || value.is_a?(String)

          moving = @colors.animated(value.is_a?(Symbol) ? value : value.to_sym, lift, darkened)
          return nil unless moving

          @animated = true
          rect = @component.rect
          Colors.note(@component, Rect.new(rect.x + x, rect.y + y, width, height)) if rect
          moving
        end

        # Draws a text in an animated color letter by letter, each letter in its own color with the
        # outline of the plain text where it lies, cut or squeezed into its box as text says, and each
        # where the plain text has it, on real pixels from the text's one start.
        #
        # A letter outlined by its own color took the light outline whenever its color ran dark,
        # which stood as a white box on the plate.
        #
        # @param x [Integer] The box's left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param text [String] The text.
        # @param options [Hash] See text.
        # @param moving [Animated] The color.
        # @return [Boolean] Whether the text was cut.
        def moving_text(x, y, width, height, text, options, moving)
          size = font_size(options[:size])
          shown = LabelCache.shown(text, size, width, mode_of(options))
          letters = shown.scan(/./m)
          places = (0..letters.size).map { |count| LabelCache.run(@bitmap, letters[0, count].join, size) }
          factor = places.last > width ? width.to_f / places.last : 1.0
          left, top = real_corner(text_span(x, width, shown, options)[0], y)
          share = options[:opacity] ? UI.within(options[:opacity].to_i, 0, Component::OPAQUE) / Component::OPAQUE.to_f : 1.0
          outline = outline_of(options[:outline])
          Style.use_font(@bitmap, size, text_color(nil), outline)
          font = @bitmap.font
          font.outline = false if outline.equal?(false)
          font.out_color = faded(font.out_color, share)
          height = LabelCache.line_box(size, height, outline, real_scale)
          colors = moving.colors(letters.size)
          letters.each_with_index do |letter, index|
            next if letter.strip.empty?

            font.color = faded(@palette.drawn_text(colors[index]), share)
            room = ((places[index + 1] - places[index]) * factor).ceil + OUTLINE_ROOM
            LabelCache.from(@bitmap, left + (places[index] * factor * real_scale).round, top, real_scale) do |letter_left, letter_top|
              GlyphCache.draw_whole(@bitmap, letter_left, letter_top, room, height, letter)
            end
          end
          shown != text
        end

        # Fills an area in an animated color, in bands Colors::BAND pixels wide counted from the
        # component's left, each running from its color to the next band's; in one fill where every
        # band has the same color, as in a pulse. Each band lightens toward white by the color's lift,
        # or darkens as a filled part that holds the keys (Theme.focused).
        #
        # @param x [Integer] The area's left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param moving [Animated] The color.
        # @param options [Hash] :under and :opacity, see fill.
        def paint(x, y, width, height, moving, options = {})
          return if width <= 0 || height <= 0

          first, last = bands(x, width)
          colors = band_colors(moving, last, options)
          values = colors[first..last + 1].map { |each| [each.red.to_i, each.green.to_i, each.blue.to_i, each.alpha.to_i] }
          return @bitmap.fill_rect(@left + x, @top + y, width, height, colors[first]) if values.uniq.size == 1

          (first..last).each do |band|
            start = band * Colors::BAND
            from = band == first ? x : start
            to = [start + Colors::BAND, x + width].min
            near = mixed(colors[band], colors[band + 1], [from - start, 0].max.to_f / Colors::BAND)
            far = mixed(colors[band], colors[band + 1], [to - start, 0].max.to_f / Colors::BAND)
            if @bitmap.respond_to?(:gradient_fill_rect)
              @bitmap.gradient_fill_rect(@left + from, @top + y, to - from, height, near, far)
            else
              @bitmap.fill_rect(@left + from, @top + y, to - from, height, near)
            end
          end
        end

        # Tells the first and the last band of an animated color an area across lies in, see paint.
        #
        # @param x [Numeric] The area's left in the component.
        # @param width [Numeric] Its width.
        # @return [Array<Integer>] The first band and the last.
        def bands(x, width)
          [[x, 0].max.to_i / Colors::BAND, [x + width - 1, 0].max.to_i / Colors::BAND]
        end

        # Tells the colors of an animated color's bands from the component's left up to the one after
        # a band, as paint fills them.
        #
        # @param moving [Animated] The color.
        # @param last [Integer] The last band.
        # @param options [Hash] :under and :opacity, see fill.
        # @return [Array<Color>] The colors.
        def band_colors(moving, last, options)
          colors = moving.colors(last + 2)
          colors = Theme.focused(colors) if moving.darkened
          colors.map { |each| fill_color(moving.lift > 0 ? mixed(each, WHITE, moving.lift / 100.0) : each, options) }
        end

        # Tells an animated color across an area as the colors along x a shape's fill runs between
        # (Canvas.soft_filled?): each band's color at its left, at the picture's own pixels.
        #
        # @param moving [Animated] The color.
        # @param x [Numeric] The area's left in the component.
        # @param width [Numeric] Its width.
        # @return [Array<Array>] Each [x, color], from the left.
        def real_stops(moving, x, width)
          first, last = bands(x, width)
          colors = band_colors(moving, last, {})
          (first..last + 1).map { |band| [@bitmap.mf_real_spot(@left + band * Colors::BAND, @top)[0], colors[band]] }
        end

        # Draws the frame of a rectangle one line thick in an animated color, on the pixels a frame in
        # a plain color takes (Style.line_boxes), see paint.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param moving [Animated] The color.
        # @param inset [Integer] The lines it lies inside the rectangle's edge.
        def moving_outline(x, y, width, height, moving, inset = 0)
          Style.line_boxes(@bitmap, @left + x, @top + y, width, height, inset).each do |left, top, across, down|
            paint_real(left, top, across, down, moving)
          end
        end

        # Paints a box of the picture's own pixels in an animated color, see paint.
        #
        # @param left [Integer] The box's left in the picture's own pixels.
        # @param top [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param moving [Animated] The color.
        def paint_real(left, top, width, height, moving)
          x, y = real_scale == 1 ? [left, top] : @bitmap.mf_game_spot(left, top)
          line = line_px
          paint(x - @left, y - @top, width * line, height * line, moving)
        end

        # Paints a pill row by row in a color, leaving out the pill a ring's pixels inside it.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param look [Color, Symbol, Integer] The color, see color.
        # @param ring [Integer] The ring's pixels, 0 for the whole pill.
        def pill_rows(x, y, width, height, look, ring)
          return if width <= 0 || height <= 0

          moving = animated(look, x, y, width, height)
          plain = moving ? nil : color(look)
          outer = Canvas.pill_insets(width, height)
          inner = ring > 0 ? Canvas.pill_insets(width - 2 * ring, height - 2 * ring) : []
          height.times do |row|
            inset = outer[row]
            hole = row >= ring ? inner[row - ring] : nil
            if hole
              side = [ring + hole - inset, 1].max
              pill_span(x + inset, y + row, side, moving, plain)
              pill_span(x + width - inset - side, y + row, side, moving, plain)
            else
              pill_span(x + inset, y + row, width - 2 * inset, moving, plain)
            end
          end
        end

        # Paints one row of a pill.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param moving [Animated, nil] The color when it is animated.
        # @param plain [Color, nil] The color when it is not.
        def pill_span(x, y, width, moving, plain)
          return if width <= 0

          moving ? paint(x, y, width, 1, moving) : @bitmap.fill_rect(@left + x, @top + y, width, 1, plain)
        end

        # Tells the color a share of the way from one color to another.
        #
        # @param from [Color] The one color.
        # @param to [Color] The other.
        # @param share [Float] How far, from 0 to 1.
        # @return [Color] The color between.
        def mixed(from, to, share)
          Color.new(from.red + (to.red - from.red) * share, from.green + (to.green - from.green) * share,
                    from.blue + (to.blue - from.blue) * share, from.alpha + (to.alpha - from.alpha) * share)
        end

        # Tells the color a fill draws in: the color as color finds it, or with :under that color
        # showing on another as strongly as :opacity tells.
        #
        # @param plain [Color] The fill's color, not greyed.
        # @param options [Hash] :under and :opacity, see fill.
        # @return [Color] The color.
        def fill_color(plain, options)
          return @palette.drawn(plain) unless options[:under]

          @palette.drawn(mixed(plain_color(options[:under]), plain, UI.within(options[:opacity].to_i, 0, Motion::OPAQUE).to_f / Motion::OPAQUE))
        end

        # Tells a color made see-through to a share of its alpha.
        #
        # @param color [Color] The color.
        # @param share [Float] The share, 1 for as it is.
        # @return [Color] The color.
        def faded(color, share)
          share < 1 ? Color.new(color.red, color.green, color.blue, color.alpha * share) : color
        end

        # Fills the part of a gauge a rate fills: one color, two from the left to the right, or with
        # vertical two or three from the top to the bottom.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param colors [Array<Color>] The colors.
        # @param vertical [Boolean] Whether they run from the top to the bottom.
        def fill_gauge(x, y, width, height, colors, vertical)
          return if width <= 0 || height <= 0
          return @bitmap.fill_rect(@left + x, @top + y, width, height, colors[0]) if colors.size < 2 || !@bitmap.respond_to?(:gradient_fill_rect)
          return @bitmap.gradient_fill_rect(@left + x, @top + y, width, height, colors[0], colors[1]) unless vertical

          if colors.size < 3
            @bitmap.gradient_fill_rect(@left + x, @top + y, width, height, colors[0], colors[1], true)
          else
            half = height / 2
            @bitmap.gradient_fill_rect(@left + x, @top + y, width, half, colors[0], colors[1], true)
            @bitmap.gradient_fill_rect(@left + x, @top + y + half, width, height - half, colors[1], colors[2], true)
          end
        end

        # Fills what a trail holds above a gauge's fill, in a darker shade of the fill.
        #
        # @param trail [Array<Numeric>] The part the trail's rate fills, see gauge_fill.
        # @param filled [Array<Numeric>] The part the fill takes.
        # @param from [Symbol, nil] Where the fill starts, see gauge_fill.
        # @param shade [Color] The shade.
        def draw_trail(trail, filled, from, shade)
          if from == :bottom
            @bitmap.fill_rect(@left + trail[0], @top + trail[1], trail[2], filled[1] - trail[1], shade) if trail[1] < filled[1]
          elsif trail[2] > filled[2]
            @bitmap.fill_rect(@left + filled[0] + filled[2], @top + trail[1], trail[2] - filled[2], trail[3], shade)
          end
        end

        # Draws the theme's frame along the inside of a rectangle, as Style.draw_frame draws a box's,
        # and the edge deeper in for a frame thicker than that: the rim takes the outer of thick
        # pixels where rim_drawn? says so, the edge the rest, at least one pixel each.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param thick [Integer] Its pixels.
        # @param opacity [Integer, nil] How opaque it draws, nil for whole.
        def theme_border(x, y, width, height, thick, opacity)
          side = [width, height].min
          start = 0
          if rim_drawn?(thick, side)
            Style.draw_frame(@bitmap, @left + x, @top + y, width, height, nil, @palette, opacity)
            start = Style.frame_width(@palette)
          end
          edge = Style.see_through(Style.colors(@palette).edge, opacity)
          (start...theme_px(thick, side)).each { |deep| Style.draw_line_box(@bitmap, @left + x, @top + y, width, height, edge, deep) }
        end

        # Fills a rectangle in a color that thins from its alpha to nothing over its last pixels toward
        # a side, or toward both sides across or both ends down, the rest of it solid.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param drawn [Color] The color.
        # @param side [Symbol] :left, :right, :top, :bottom, :horizontal or :vertical.
        # @param pixels [Integer] How many pixels it thins over at each side.
        def faded_fill(x, y, width, height, drawn, side, pixels)
          return faded_both(x, y, width, height, drawn, side, pixels) if side == :horizontal || side == :vertical

          clear = Color.new(drawn.red, drawn.green, drawn.blue, 0)
          across = side == :left || side == :right
          pixels = UI.within(pixels, 0, across ? width : height)
          solid = (across ? width : height) - pixels
          case side
          when :left
            gradient(x, y, pixels, height, clear, drawn, false)
            @bitmap.fill_rect(@left + x + pixels, @top + y, solid, height, drawn) if solid > 0
          when :right
            @bitmap.fill_rect(@left + x, @top + y, solid, height, drawn) if solid > 0
            gradient(x + solid, y, pixels, height, drawn, clear, false)
          when :top
            gradient(x, y, width, pixels, clear, drawn, true)
            @bitmap.fill_rect(@left + x, @top + y + pixels, width, solid, drawn) if solid > 0
          else
            @bitmap.fill_rect(@left + x, @top + y, width, solid, drawn) if solid > 0
            gradient(x, y + solid, width, pixels, drawn, clear, true)
          end
        end

        # Fills a rectangle in a color that thins from its alpha to nothing over its last pixels toward
        # both sides across or both ends down, the middle solid; each side takes at most half of it.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param drawn [Color] The color.
        # @param side [Symbol] :horizontal or :vertical.
        # @param pixels [Integer] How many pixels it thins over at each side.
        def faded_both(x, y, width, height, drawn, side, pixels)
          across = side == :horizontal
          length = across ? width : height
          half = UI.within(pixels, 0, length / 2)
          if across
            faded_fill(x, y, width - half, height, drawn, :left, half)
            faded_fill(x + width - half, y, half, height, drawn, :right, half)
          else
            faded_fill(x, y, width, length - half, drawn, :top, half)
            faded_fill(x, y + length - half, width, half, drawn, :bottom, half)
          end
        end

        # Fills a rectangle running from one color to another, with Bitmap#gradient_fill_rect where the
        # picture has it, else a line at a time.
        #
        # @remarks With the box as four numbers the engine draws down once it is told a direction, false
        #   too.
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param from [Color] The color at its left or top.
        # @param to [Color] The color at its right or bottom.
        # @param vertical [Boolean] Whether it runs from the top to the bottom.
        def gradient(x, y, width, height, from, to, vertical)
          return if width <= 0 || height <= 0
          if @bitmap.respond_to?(:gradient_fill_rect)
            down = vertical ? [true] : []
            return @bitmap.gradient_fill_rect(@left + x, @top + y, width, height, from, to, *down)
          end

          lines = vertical ? height : width
          lines.times do |line|
            shade = mixed(from, to, lines > 1 ? line.to_f / (lines - 1) : 0.0)
            vertical ? @bitmap.fill_rect(@left + x, @top + y + line, width, 1, shade) : @bitmap.fill_rect(@left + x + line, @top + y, 1, height, shade)
          end
        end

        # Tells a darker shade of a color, for what a gauge's rate lost and its :shade border.
        #
        # @param color [Color] The color.
        # @return [Color] Its shade at half its light.
        def darker(color)
          Color.new(color.red / 2, color.green / 2, color.blue / 2, color.alpha)
        end
      end
    end

    # Finds a text color of the game's window skin by its index, as the game's \C[n] code does; an
    # index past the skin's 32 colors from the game's own Window_Base#text_color, where mods add
    # theirs.
    #
    # @param index [Integer] The color's index.
    # @return [Color] The color; the plain text color when neither holds one there.
    def self.text_color(index)
      return game_text_color(index) unless index.between?(0, Engine::Theme::SKIN_COLOR_COUNT - 1)

      color = Cache.system(Engine::Theme::GAME_SKIN).get_pixel(*Engine::Theme.skin_color_spot(index))
      color || Engine::Style::TEXT
    end

    # Asks the game's Window_Base#text_color for a color past the window skin's.
    #
    # @param index [Integer] The color's index.
    # @return [Color] The color; the plain text color before the game's data loaded or where the
    #   game holds none.
    def self.game_text_color(index)
      window = Engine::Escapes.converter
      color = window && window.send(:text_color, index)
      color.is_a?(Color) ? color : Engine::Style::TEXT
    rescue StandardError
      Engine::Style::TEXT
    end
  end
end
