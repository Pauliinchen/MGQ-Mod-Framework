#----------------------------------------------------------------
#  tree_canvas.rbx
#
#  Changelog:
#      Paulinchen  2026-12-22: Drew a closed shape in the frame every part has, and told the corners of a box with rounded corners and a tail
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
        # The bytes the sheets and the pictures of texts too big for a sheet may take at most.
        BUDGET = 4 * 1024 * 1024

        # A sheet's width and height in pixels.
        SHEET_WIDTH = 1024
        SHEET_HEIGHT = 256

        # The most sheets, each taking four bytes a pixel, within BUDGET.
        MOST_SHEETS = BUDGET / (SHEET_WIDTH * SHEET_HEIGHT * 4)

        # The pixels kept empty right of and below each text's place on a sheet, so ink that reaches
        # past a place never lands on its neighbor.
        GAP = 2

        # The room around a text's box on its picture, where its outline and its letters may reach past
        # the box.
        MARGIN = 4

        # The most widths of texts kept, see width.
        MOST_WIDTHS = 2048

        # A text drawn: the picture it lies on, where its box starts in its place there, whether it
        # was cut, its place on the picture (the whole picture once found) and the sheet it lies on,
        # nil for a picture of its own.
        Label = Struct.new(:bitmap, :left, :top, :cut, :rect, :sheet)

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

        # The widths texts draw at a scale, each by its text, font size and scale, the one measured
        # first first.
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
            label.rect ||= label.bitmap.rect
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
        # @return [Label] The text drawn.
        def self.draw(text, size, color, outline, opacity, width, height, align, mode, italic = false)
          measure = UI.font_bitmap(size)
          measure.font.outline = !outline.equal?(false)
          shown = mode ? cut_to(measure, text, mode == :squeeze ? (width / Canvas::SQUEEZE).floor : width) : text
          natural = mode ? measured(measure, shown) : 0
          narrow = mode == :squeeze && natural + Canvas::OUTLINE_ROOM > width
          room = mode && !narrow && align == 0 ? [width, natural + Canvas::OUTLINE_ROOM].max : width
          top = MARGIN + [(size - height + 1) / 2, 0].max
          wide = [room, 1].max + 2 * MARGIN
          tall = [height, 1].max + 2 * top
          sheet, x, y = @sheets.place(wide + GAP, tall + GAP) || [nil, 0, 0]
          bitmap = sheet ? sheet.bitmap : Bitmap.new(wide, tall)
          Style.use_font(bitmap, size, color, outline)
          bitmap.font.italic = italic ? true : false
          bitmap.font.outline = false if outline.equal?(false)
          fade(bitmap.font, opacity) if opacity
          if narrow
            narrowed(bitmap, measure, x + MARGIN, y + top, width, height, shown, natural)
          else
            GlyphCache.draw(bitmap, x + MARGIN, y + top, room, height, shown, align) || draw_lined_up(bitmap, x + MARGIN, y + top, room, height, shown, align)
          end
          Label.new(bitmap, MARGIN, top, shown != text, Rect.new(x, y, wide, tall), sheet)
        end

        # Draws a text into its box on its picture where it lines up, with room for its outline on
        # both sides where it fits (GlyphCache.draw_whole), else squeezed into the box by draw_text;
        # a text at the right or in the middle lines up by the width it draws at the picture's scale
        # (Bitmap#mf_drawn_width), so it ends at its box's right edge in any font size.
        #
        # @param bitmap [Bitmap] The picture, its font set.
        # @param left [Integer] The box's left on the picture.
        # @param top [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param text [String] The text.
        # @param align [Integer] How it lines up, as Bitmap#draw_text takes it.
        def self.draw_lined_up(bitmap, left, top, width, height, text, align)
          natural = measured(bitmap, text)
          drawn = align == 0 ? natural : drawn_width(bitmap, text, bitmap.font.size)
          return bitmap.draw_text(left, top, width, height, text, align) if [natural, drawn].max > width

          GlyphCache.draw_whole(bitmap, left + lead(align, width, drawn), top, drawn + MARGIN, height, text)
        end
        private_class_method :draw_lined_up

        # Tells how far into its box a text of a width starts, lined up as Bitmap#draw_text lines it up.
        #
        # @param align [Integer] How it lines up, as Bitmap#draw_text takes it.
        # @param width [Integer] The box's width.
        # @param shown [Integer] The text's width.
        # @return [Integer] The pixels.
        def self.lead(align, width, shown)
          align == 1 ? (width - shown) / 2 : (align == 2 ? width - shown : 0)
        end

        # Tells how wide a text in a font size draws on a picture at the picture's scale
        # (Bitmap#mf_drawn_width), kept for the next time; on a picture without a scale, its width.
        #
        # @remarks A font fitted to a scale draws a text wider or narrower than it measures, so a text
        #   at the right or in the middle of its box lines up by this width.
        # @param picture [Bitmap, nil] The picture.
        # @param text [String] The text.
        # @param size [Integer] The font size in pixels.
        # @return [Integer] Its width in pixels.
        def self.drawn_width(picture, text, size)
          scale = picture.respond_to?(:mf_drawn_width) ? picture.mf_scale_value : 1
          return width(text, size) if scale == 1

          found = @drawn[[text, size, scale]]
          return found if found

          @drawn.shift if @drawn.size >= MOST_WIDTHS
          font = picture.font
          kept = [font.size, font.bold]
          begin
            font.size = size
            font.bold = false
            @drawn[[text.dup.freeze, size, scale]] = picture.mf_drawn_width(text)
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
        # sheets and those pictures take more than BUDGET.
        #
        # @param found [Label] The text just found.
        def self.trim(found)
          while @bytes > 0 && @bytes + @sheets.bytes > BUDGET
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

        # Draws a text narrower than it is into its width: each character whole at its size, the
        # characters set closer alike, their outlines first and the letters over them, so no letter
        # loses a column or hides under the outline of the next. The characters are copies where
        # texts are built from them (GlyphCache.draw_placed).
        #
        # @param bitmap [Bitmap] The picture, its font set.
        # @param measure [Bitmap] A picture set to the same font, which measures.
        # @param left [Integer] The box's left on the picture.
        # @param top [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param text [String] The text.
        # @param natural [Integer] The text's width.
        def self.narrowed(bitmap, measure, left, top, width, height, text, natural)
          factor = [width - Canvas::OUTLINE_ROOM / 2, 1].max.to_f / [natural, 1].max
          places = []
          text.each_char.inject("") do |before, char|
            places << [before.empty? ? 0 : (measured(measure, before) * factor).round, char]
            before + char
          end
          return if GlyphCache.draw_placed(bitmap, left, top, height, places)

          font = bitmap.font
          color = Color.new(font.color.red, font.color.green, font.color.blue, font.color.alpha)
          outline = Color.new(font.out_color.red, font.out_color.green, font.out_color.blue, font.out_color.alpha)
          # draw_text sets a text without its outline a pixel lower, so the letters keep the outline
          # on in a see-through color, and the outlines draw in their own color, as
          # GlyphCache.draw_glyph draws both.
          layers = font.outline ? [[outline, outline], [color, Color.new(0, 0, 0, 0)]] : [[color, outline]]
          layers.each do |fill, edge|
            font.color = fill
            font.out_color = edge
            places.each { |place, char| GlyphCache.draw_whole(bitmap, left + place, top, measure.text_size(char).width + MARGIN, height, char) }
          end
          font.color = color
          font.out_color = outline
        end
        private_class_method :narrowed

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
          @width = rect.width
          @height = rect.height
          @colors = component.palette
          @palette = enabled ? @colors : @colors.greyed
          @enabled = enabled
          @game_look = component.game_look?
          @plain_px = @game_look ? UI.game_font_px : nil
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
        #   :opacity (0 to 255, the text and its outline see-through), :italic (true draws it
        #   slanted), :outline (false draws it
        #   without its outline, else see outline_of; the component's :outline by default, else
        #   that of the nearest component around it),
        #   :highlight (a text whose places in it, found ignoring case, draw on the theme's primary
        #   color, the letters in the text's own color and outline, or under contrast in the text
        #   that contrasts with the primary color),
        #   :span ([from, to], the columns of the component it draws in, the rest of it left out; not
        #   for an animated color), :rows ([from, to], the rows of the component it draws in, the rest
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
          align = ALIGNS[options[:align]] || (options[:align].is_a?(Integer) ? options[:align] : 0)
          mode = options[:squeeze] ? :squeeze : (options[:cut] ? :cut : nil)
          outline = outline_of(options[:outline])
          shade = outline.is_a?(Color) ? (outline.red.to_i << 24) | (outline.green.to_i << 16) | (outline.blue.to_i << 8) | outline.alpha.to_i : outline
          italic = options[:italic] ? true : false
          key = [full, size, color.red, color.green, color.blue, color.alpha, shade, options[:opacity], width, height, align, mode, italic]
          label = LabelCache.find(key) { LabelCache.draw(full, size, color, outline, options[:opacity], width, height, align, mode, italic) }
          left = @left + x - label.left
          part = label.rect
          if options[:span]
            from = [@left + options[:span][0] - left, 0].max
            to = [@left + options[:span][1] - left, part.width].min
            return label.cut if to <= from

            part = Rect.new(part.x + from, part.y, to - from, part.height)
            left += from
          end
          top = @top + y - label.top
          if options[:rows]
            from = [@top + options[:rows][0] - top, 0].max
            to = [@top + options[:rows][1] - top, part.height].min
            return label.cut if to <= from

            part = Rect.new(part.x, part.y + from, part.width, to - from)
            top += from
          end
          @bitmap.blt(left, top, label.bitmap, part)
          label.cut
        end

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
        # @return [Array<Array<Integer>>] Each place's first column and the column after it, in the
        #   component.
        def highlight(x, y, width, height, full, options)
          places = TextMatch.places(full, options[:highlight])
          return [] if places.empty?

          size = font_size(options[:size])
          start, shown = text_span(x, width, full, options)
          high = [size, height].min
          top = y + (height - high) / 2
          marks = places.map do |first, length|
            left = start + text_width(full[0, first], size)
            [left, [left + text_width(full[first, length], size), start + shown].min]
          end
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
        # @param marks [Array<Array<Integer>>] The marks' columns, see highlight.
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
        # @return [Array<Integer>] The text's left and its width.
        def text_span(x, width, text, options = {})
          shown = [shown_width(text, options[:size]), width].min
          align = ALIGNS[options[:align]] || (options[:align].is_a?(Integer) ? options[:align] : 0)
          [x + LabelCache.lead(align, width, shown), shown]
        end

        # Measures a text as it draws on the canvas at its scale (LabelCache.drawn_width), where
        # marks around a text at the right or in the middle of its box line up with it.
        #
        # @param text [String] The text.
        # @param size [Symbol, Integer, nil] Its size, see text.
        # @return [Integer] Its width in pixels.
        def shown_width(text, size = nil)
          LabelCache.drawn_width(@bitmap, text.to_s, font_size(size))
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
          inset = Style.frame_width(@palette) - 1
          moving_outline(x + inset, y + inset, width - 2 * inset, height - 2 * inset, moving_edge) if moving_edge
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
          inset = Style.frame_width(@palette) - 1
          moving_outline(x + inset, y + inset, width - 2 * inset, height - 2 * inset, moving) if moving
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
            inner_width = width - 2 * ring
            inner_height = height - 2 * ring
            break if inner_width <= 0 || inner_height <= 0

            if options[:opacity]
              Style.draw_line_box(@bitmap, @left + x + ring, @top + y + ring, inner_width, inner_height, Style.see_through(color(look), options[:opacity]))
            else
              outline(x + ring, y + ring, inner_width, inner_height, look)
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

        # Draws the frame of a rectangle one pixel thick, in the theme's edge color unless told
        # otherwise, without filling it.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param look [Color, Symbol, Integer] The color, see color.
        def outline(x, y, width, height, look = :edge)
          moving = animated(look, x, y, width, height)
          return moving_outline(x, y, width, height, moving) if moving

          Style.draw_line_box(@bitmap, @left + x, @top + y, width, height, color(look))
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

          edge = options[:edge] == :shade ? darker(color(options[:fill])) : options[:edge]
          ring = edge ? options[:thick] || 1 : 0
          pill_rows(x + ring, y + ring, width - 2 * ring, height - 2 * ring, options[:fill], 0) if options[:fill]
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
          pill_rows(x + deep, y + deep, width - 2 * deep, height - 2 * deep, fill, 0) if fill
          pill_rows(x, y, width, height, :rim, 1) if deep > 1
          pill_rows(x + deep - 1, y + deep - 1, width - 2 * (deep - 1), height - 2 * (deep - 1), :edge, 1)
        end

        # Draws a round spot in the frame every part has, as Style.draw_frame draws a box's: the rim its
        # outer pixel where the rim shows and the edge within it, filled inside both.
        #
        # @param x [Integer] Its middle's left in the component.
        # @param y [Integer] Its middle's top.
        # @param radius [Integer] Its radius.
        # @param fill [Color, Symbol, Integer] The fill, see color.
        def framed_disc(x, y, radius, fill)
          deep = Style.frame_width(@palette)
          disc(x, y, radius, :rim) if deep > 1
          disc(x, y, radius - deep + 1, :edge)
          disc(x, y, radius - deep, fill)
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
        # its outer pixel where the rim shows and the edge within it, filled inside both.
        #
        # @param fill [Color, Symbol, Integer] The fill, see color.
        # @yieldparam inset [Integer] The pixels the shape lies inside its outer edge.
        # @yieldreturn [Array<Array<Float>>] Its corners in order at that inset.
        def framed_polygon(fill)
          deep = Style.frame_width(@palette)
          polygon(yield(0), :rim) if deep > 1
          polygon(yield(deep - 1), :edge)
          polygon(yield(deep), fill)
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

        # Fills a round spot, such as the knob of a slider, row by row of the screen's real pixels.
        #
        # @param x [Integer] Its middle's left in the component.
        # @param y [Integer] Its middle's top.
        # @param radius [Integer] Its radius.
        # @param fill [Color, Symbol, Integer] The color, see color.
        def disc(x, y, radius, fill)
          drawn = color(fill)
          scale = real_scale
          unit = scale == 1 ? 1 : 1.0 / scale
          reach = (radius * scale).round
          (-reach...reach).each do |row|
            middle = row + 0.5
            half = Math.sqrt([reach * reach - middle * middle, 0].max).round
            @bitmap.fill_rect(@left + x - half * unit, @top + y + row * unit, 2 * half * unit, unit, drawn) if half > 0
          end
        end

        # Fills a shape given as its rows: each row a list of spans, each [left, width].
        #
        # @param x [Integer] The shape's left in the component.
        # @param y [Integer] Its top.
        # @param rows [Array<Array<Array<Integer>>>] The spans of each row, from its top.
        # @param fill [Color, Symbol, Integer] The color, see color.
        def spans(x, y, rows, fill)
          drawn = color(fill)
          rows.each_with_index do |row, place|
            row.each { |left, width| @bitmap.fill_rect(@left + x + left, @top + y + place, width, 1, drawn) }
          end
        end

        # Draws a ring, such as a dial's, its rows as spans of whole pixels.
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
          (-radius...radius).each do |row|
            middle = row + 0.5
            outer_half = Math.sqrt([radius * radius - middle * middle, 0].max).round
            inner_half = middle.abs < inner ? Math.sqrt(inner * inner - middle * middle).round : 0
            next if outer_half <= inner_half

            if inner_half > 0
              @bitmap.fill_rect(@left + x - outer_half, @top + y + row, outer_half - inner_half, 1, drawn)
              @bitmap.fill_rect(@left + x + inner_half, @top + y + row, outer_half - inner_half, 1, drawn)
            else
              @bitmap.fill_rect(@left + x - outer_half, @top + y + row, 2 * outer_half, 1, drawn)
            end
          end
        end

        # Fills a closed shape given by its corners, such as a thick line, an arrow head or a hexagon,
        # row by row of the screen's real pixels, so its edges stay sharp at every size.
        #
        # @param corners [Array<Array<Float>>] The corners in order, each [x, y] in the component.
        # @param fill [Color, Symbol, Integer] The color, see color.
        def polygon(corners, fill)
          drawn = color(fill)
          scale = real_scale
          unit = scale == 1 ? 1 : 1.0 / scale
          tops = corners.map { |corner| corner[1] * scale }
          (tops.min.floor...tops.max.ceil).each do |row|
            middle = (row + 0.5) * unit
            crossings = []
            corners.each_with_index do |(x1, y1), index|
              x2, y2 = corners[(index + 1) % corners.size]
              next if (y1 <= middle) == (y2 <= middle)

              crossings << x1 + (middle - y1) * (x2 - x1) / (y2 - y1)
            end
            crossings.sort.each_slice(2) do |from, to|
              next unless to

              left = (from * scale).round
              width = (to * scale).round - left
              @bitmap.fill_rect(@left + left * unit, @top + row * unit, width * unit, unit, drawn) if width > 0
            end
          end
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
        # leaves one of its edges and is of a piece with it, such as a speech bubble's.
        #
        # @param box [Array<Numeric>] Its left, top, right and bottom.
        # @param radius [Numeric] The radius of its corners.
        # @param tail [Array, nil] The edge it leaves (:top, :right, :bottom or :left), its length,
        #   half its base and where along the edge it leaves, nil or left out for the middle; nil for
        #   none.
        # @param inset [Numeric] The pixels the shape lies inside the box's edge.
        # @return [Array<Array<Float>>] The corners in order.
        def self.rounded_box(box, radius, tail, inset = 0)
          left, top, right, bottom = box[0] + inset, box[1] + inset, box[2] - inset, box[3] - inset
          radius = [radius - inset, 0].max
          edge, length, half, along = tail
          half = [half.to_i - inset, 0].max
          across = along || (left + right) / 2.0
          down = along || (top + bottom) / 2.0
          corners = []
          corners.concat(tail_corners([across, top], [0, -1], length, half)) if edge == :top
          corners.concat(quarter(right - radius, top + radius, radius, -90))
          corners.concat(tail_corners([right, down], [1, 0], length, half)) if edge == :right
          corners.concat(quarter(right - radius, bottom - radius, radius, 0))
          corners.concat(tail_corners([across, bottom], [0, 1], length, half)) if edge == :bottom
          corners.concat(quarter(left + radius, bottom - radius, radius, 90))
          corners.concat(tail_corners([left, down], [-1, 0], length, half)) if edge == :left
          corners.concat(quarter(left + radius, top + radius, radius, 180))
          corners
        end

        # The steps of a rounded corner's quarter circle.
        QUARTER_STEPS = 4

        # Tells the corners of a quarter circle going round clockwise.
        #
        # @param x [Numeric] Its middle's left.
        # @param y [Numeric] Its middle's top.
        # @param radius [Numeric] Its radius.
        # @param from [Integer] The degrees it starts at, 0 straight right of its middle.
        # @return [Array<Array<Float>>] The corners.
        def self.quarter(x, y, radius, from)
          (0..QUARTER_STEPS).map do |step|
            angle = (from + 90.0 * step / QUARTER_STEPS) * Math::PI / 180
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

        # Draws a line one pixel thick, in the theme's edge color unless told otherwise.
        #
        # @param x [Integer] Its start's left in the component.
        # @param y [Integer] Its start's top.
        # @param length [Integer] Its length.
        # @param options [Hash] :direction (:horizontal or :vertical), :color.
        def line(x, y, length, options = {})
          width, height = options[:direction] == :vertical ? [1, length] : [length, 1]
          moving = animated(options[:color], x, y, width, height)
          return paint(x, y, width, height, moving) if moving

          @bitmap.fill_rect(@left + x, @top + y, width, height, color(options[:color] || :edge))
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
        # edge on their nearest real pixels, so it lines up with the boxes beside it and under it.
        #
        # @remarks A box filled by its edges (Screen::Layer.box) takes a pixel more or less by where
        #   it lies, so two bars 2 px high at a UI factor of 1.82 would draw 3 and 4 real pixels high.
        #   The thickness can reach a real pixel past the box, which a part drawn anew clears with the
        #   margin Roots#paint_spot redraws around it. The inset is rounded down, since the border drawn
        #   over it afterwards is rounded by its edges, so the fill reaches under the border instead of
        #   leaving a line of the well.
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param inset [Integer] The pixels it shrinks by on every side, such as its border's.
        # @param split [Array<Integer>, nil] The bar's place among the bars the box splits into, see bar_span.
        # @return [Array<Numeric>] Its left, top, width and height in the component's pixels, which
        #   land on whole real pixels.
        def bar_box(x, y, width, height, inset = 0, split = nil)
          scale = real_scale
          return [x + inset, y + inset, width - 2 * inset, height - 2 * inset] if scale == 1 && split.nil?

          edge = (inset * scale).floor
          left, wide = bar_span(@left + x, width, width <= height, scale, @away[0], split)
          top, high = bar_span(@top + y, height, height < width, scale, @away[1], split)
          left += edge
          top += edge
          wide -= 2 * edge
          high -= 2 * edge
          [left / scale.to_f - @left, top / scale.to_f - @top, wide / scale.to_f, high / scale.to_f]
        end

        # Tells where a side of a bar's box lies in real pixels: across the bar its own length rounded
        # to the nearest whole real pixel, ending on its far edge's real pixel, along it from edge to
        # edge, each edge rounded where it lies on the picture the drawing ends up on. A box split into
        # bars lays them side by side across it, each as thick as its share rounded, together ending on
        # the far edge, or starting on the near edge where that would leave a pixel free there, so they
        # touch each other and what lies before the box.
        #
        # @remarks A part drawn anew draws on a spare picture copied in at its own rounded place, so
        #   edges rounded on the spare landed a pixel off the same bar drawn whole. Bars rounded each
        #   in its own box left a gap of 0 to 2 real pixels between them by where they lay.
        # @param start [Numeric] The side's start in the picture drawn on.
        # @param length [Numeric] Its length.
        # @param across [Boolean] Whether it is the bar's thickness.
        # @param scale [Numeric] The real pixels per pixel.
        # @param away [Numeric] How far the picture drawn on lies from the one it ends up on.
        # @param split [Array<Integer>, nil] The bar's place among the bars the box splits into and
        #   their count, such as [1, 2], or nil for a box of one bar.
        # @return [Array<Integer>] Its start and its length in real pixels, at least one.
        def bar_span(start, length, across, scale, away, split = nil)
          origin = (away * scale).round
          far = ((away + start + length) * scale).round - origin
          near = ((away + start) * scale).round - origin
          return [near, [far - near, 1].max] unless across

          place, count = split || [0, 1]
          thick = [(length.to_f / count * scale).round, 1].max
          first = count > 1 && count * thick < far - near ? near : far - count * thick
          [first + place * thick, thick]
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
        # outline of the plain text where it lies, cut or squeezed into its box as text says.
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
          shown = options[:cut] || options[:squeeze] ? UI.cut(UI.font_bitmap(size), text, options[:squeeze] ? (width / SQUEEZE).floor : width) : text
          letters = shown.scan(/./m)
          places = (0..letters.size).map { |count| LabelCache.width(letters[0, count].join, size) }
          factor = places.last > width ? width.to_f / places.last : 1.0
          room = width - (places.last * factor).round
          align = ALIGNS[options[:align]] || (options[:align].is_a?(Integer) ? options[:align] : 0)
          left = @left + x + (align == 1 ? room / 2 : (align == 2 ? room : 0))
          share = options[:opacity] ? UI.within(options[:opacity].to_i, 0, Component::OPAQUE) / Component::OPAQUE.to_f : 1.0
          outline = outline_of(options[:outline])
          Style.use_font(@bitmap, size, text_color(nil), outline)
          font = @bitmap.font
          font.outline = false if outline.equal?(false)
          font.out_color = faded(font.out_color, share)
          colors = moving.colors(letters.size)
          letters.each_with_index do |letter, index|
            next if letter.strip.empty?

            font.color = faded(@palette.drawn_text(colors[index]), share)
            step = places[index + 1] - places[index]
            @bitmap.draw_text(left + (places[index] * factor).round, @top + y, (step * factor).ceil + OUTLINE_ROOM, height, letter)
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

          first = [x, 0].max.to_i / Colors::BAND
          last = [x + width - 1, 0].max.to_i / Colors::BAND
          colors = moving.colors(last + 2)
          colors = Theme.focused(colors) if moving.darkened
          colors = colors.map { |each| fill_color(moving.lift > 0 ? mixed(each, WHITE, moving.lift / 100.0) : each, options) }
          values = colors[first..last + 1].map { |each| [each.red.to_i, each.green.to_i, each.blue.to_i, each.alpha.to_i] }
          return @bitmap.fill_rect(@left + x, @top + y, width, height, colors[first]) if values.uniq.size == 1

          (first..last).each do |band|
            start = band * Colors::BAND
            from = [start, x].max
            to = [start + Colors::BAND, x + width].min
            near = mixed(colors[band], colors[band + 1], (from - start).to_f / Colors::BAND)
            far = mixed(colors[band], colors[band + 1], (to - start).to_f / Colors::BAND)
            if @bitmap.respond_to?(:gradient_fill_rect)
              @bitmap.gradient_fill_rect(@left + from, @top + y, to - from, height, near, far)
            else
              @bitmap.fill_rect(@left + from, @top + y, to - from, height, near)
            end
          end
        end

        # Draws the frame of a rectangle one pixel thick in an animated color, see paint.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param moving [Animated] The color.
        def moving_outline(x, y, width, height, moving)
          paint(x, y, width, 1, moving)
          paint(x, y + height - 1, width, 1, moving)
          paint(x, y + 1, 1, height - 2, moving)
          paint(x + width - 1, y + 1, 1, height - 2, moving)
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
          (start...theme_px(thick, side)).each do |deep|
            Style.draw_line_box(@bitmap, @left + x + deep, @top + y + deep, width - 2 * deep, height - 2 * deep, edge)
          end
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
            faded_across(x, y, width, height, drawn, half)
          else
            faded_fill(x, y, width, length - half, drawn, :top, half)
            faded_fill(x, y + length - half, width, half, drawn, :bottom, half)
          end
        end

        # Fills a rectangle in a color that thins from its alpha to nothing over its last pixels toward
        # both sides, a column at a time, the middle solid.
        #
        # @remarks Bitmap#gradient_fill_rect drew a gradient across as one down in the game at a
        #   share below 1 (run of 2026-11-19), so the columns are filled one by one.
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param drawn [Color] The color.
        # @param half [Integer] How many pixels it thins over at each side.
        def faded_across(x, y, width, height, drawn, half)
          @bitmap.fill_rect(@left + x + half, @top + y, width - 2 * half, height, drawn) if width > 2 * half
          half.times do |column|
            shade = Color.new(drawn.red, drawn.green, drawn.blue, drawn.alpha * (column + 1) / (half + 1))
            @bitmap.fill_rect(@left + x + column, @top + y, 1, height, shade)
            @bitmap.fill_rect(@left + x + width - 1 - column, @top + y, 1, height, shade)
          end
        end

        # Fills a rectangle running from one color to another, with Bitmap#gradient_fill_rect where the
        # picture has it, else a line at a time.
        #
        # @param x [Integer] Its left in the component.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param from [Color] The color at its left or top.
        # @param to [Color] The color at its right or bottom.
        # @param vertical [Boolean] Whether it runs from the top to the bottom.
        def gradient(x, y, width, height, from, to, vertical)
          return if width <= 0 || height <= 0
          return @bitmap.gradient_fill_rect(@left + x, @top + y, width, height, from, to, vertical) if @bitmap.respond_to?(:gradient_fill_rect)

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
