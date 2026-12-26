#----------------------------------------------------------------
#  glyph_cache.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Drew a see-through text whole, whose whole outlines under see-through letters looked drawn twice
#      Paulinchen  2026-12-26: Kept the size of a whole text a game's window measures, which its title asks for many times in a row
#                            - Drew the characters ahead in the height their labels draw them in
#      Paulinchen  2026-12-24: Measured the texts of the game's windows from the kept widths
#                            - Built texts at the picture's own pixels in the font size drawn there
#                            - Handed out the places on a sheet in its own pixels
#                            - Built a narrowed text by the same way as any other
#                            - Measured a character by the way it takes inside a text
#                            - Started a text drawn whole on the pixel its copies start on, also where that is half a pixel in
#      Paulinchen  2026-12-14: Took where a text starts in its box from the one rule the labels keep
#      Paulinchen  2026-12-10: Looked for the characters a look still lacks without listing them all each frame
#      Paulinchen  2026-12-02: Worked out the look of a text once per draw, from the key its font was measured by
#      Paulinchen  2026-11-18: Warmed the characters in the UI's space
#      Paulinchen  2026-11-06: Removed the timing of both ways to draw a text, which only the probe's tuning used
#      Paulinchen  2026-11-05: Drew at most a few characters anew each frame, a text needing more drawn whole meanwhile, and
#                              drew the common characters of the common looks ahead while the title or the map shows, on up to
#                              eight sheets
#      Paulinchen  2026-11-04: Put the characters on a few shared sheets instead of two pictures each
#                            - Moved the engine's classes and modules under UI::Engine
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # A few shared pictures that many small pictures lie on, so a cache holds a few pictures instead
      # of one each, since every picture holds Windows GDI handles: each small picture takes room on
      # a shelf of its height, and once the most sheets are full the least recently used one is
      # cleared and what lay on it forgotten. A place lies on a sheet's own pixels and is told in them,
      # so a picture lies the same at every place.
      class Sheets
        # A shared picture: the picture, its shelves (each [top, height, the left of its free room]),
        # the top of its free room below them, what lies on it and the use that used it last.
        Sheet = Struct.new(:bitmap, :shelves, :bottom, :entries, :used)

        # Makes the sheets, none drawn yet.
        #
        # @param width [Integer] A sheet's width in the game's pixels, which a sheet holds at the scale
        #   it is made for.
        # @param height [Integer] Its height.
        # @param most [Integer] The most sheets.
        # @yieldparam sheet [Sheet] A sheet about to be cleared or dropped; the block forgets the
        #   entries on it.
        def initialize(width, height, most, &forget)
          @width = width
          @height = height
          @most = most
          @forget = forget
          @sheets = []
          @stamp = 0
        end

        # Starts a use, such as a draw, whose sheets making room never clears once marked.
        def use
          @stamp += 1
        end

        # Marks a sheet used by the use going on.
        #
        # @param sheet [Sheet] The sheet.
        def mark(sheet)
          sheet.used = @stamp
        end

        # Finds room on a sheet: on a sheet with room, else on a new sheet while fewer than the most
        # exist, else on the least recently used sheet, cleared, unless the use going on marked it.
        #
        # @param width [Integer] The room's width in the sheet's own pixels.
        # @param height [Integer] Its height.
        # @param scale [Numeric] The scale of what goes there.
        # @return [Array, nil] The sheet and the room's left and top; nil where none is found.
        def place(width, height, scale)
          size = [(@width * scale).ceil, (@height * scale).ceil]
          return nil if width > size[0] || height > size[1]

          @sheets.each do |sheet|
            spot = spot_on(sheet, width, height)
            return [sheet] + spot if spot
          end
          sheet = spare_sheet(size)
          sheet && [sheet] + spot_on(sheet, width, height)
        end

        # Drops a sheet something else freed, forgetting what lay on it.
        #
        # @param sheet [Sheet] The sheet.
        def drop(sheet)
          forget(sheet)
          @sheets.delete(sheet)
        end

        # Frees every sheet without forgetting what lay on them, which the cache forgets itself.
        def clear
          @sheets.each { |sheet| sheet.bitmap.dispose unless sheet.bitmap.disposed? }
          @sheets = []
        end

        # Tells how many sheets there are.
        #
        # @return [Integer] The sheets.
        def count
          @sheets.size
        end

        # Tells the bytes the sheets take.
        #
        # @return [Integer] The bytes.
        def bytes
          @sheets.inject(0) { |sum, sheet| sum + sheet.bitmap.width * sheet.bitmap.height * 4 }
        end

        private

        # Takes room on a sheet from a shelf of the same height, or from a new shelf below the others.
        #
        # @param sheet [Sheet] The sheet.
        # @param width [Integer] The room's width.
        # @param height [Integer] Its height.
        # @return [Array<Integer>, nil] The room's left and top, nil where the sheet has none.
        def spot_on(sheet, width, height)
          shelf = sheet.shelves.find { |_top, tall, free| tall == height && free + width <= sheet.bitmap.width }
          unless shelf
            return nil if width > sheet.bitmap.width || sheet.bottom + height > sheet.bitmap.height

            shelf = [sheet.bottom, height, 0]
            sheet.shelves << shelf
            sheet.bottom += height
          end
          left = shelf[2]
          shelf[2] += width
          [left, shelf[0]]
        end

        # Hands out an empty sheet of a size at least: a new one while fewer than the most exist, else
        # the least recently used one cleared, or made anew where it is smaller.
        #
        # @param size [Array<Integer>] The width and the height in the sheet's own pixels.
        # @return [Sheet, nil] The sheet, nil where the use going on marked every sheet or the engine
        #   has no room for its picture.
        def spare_sheet(size)
          if @sheets.size < @most
            made = picture(size)
            return nil unless made

            sheet = Sheet.new(made, [], 0, [], 0)
            @sheets << sheet
            return sheet
          end
          sheet = @sheets.min_by { |one| one.used }
          return nil if sheet.used == @stamp

          if sheet.bitmap.width < size[0] || sheet.bitmap.height < size[1]
            made = picture(size)
            return nil unless made
          end
          forget(sheet)
          if made
            sheet.bitmap.dispose
            sheet.bitmap = made
          else
            sheet.bitmap.clear
          end
          sheet.shelves = []
          sheet.bottom = 0
          sheet
        end

        # Makes a sheet's picture, whose pixels are the canvas'.
        #
        # @param size [Array<Integer>] Its width and height.
        # @return [Bitmap, nil] The picture, nil where the engine has no room for it.
        def picture(size)
          Screen::Layer.plain { Bitmap.new(*size) }
        rescue RGSSError => error
          Screen.log_once([:sheet, size], "could not make a sheet of #{size.join('x')} for texts (#{error.message})")
          nil
        end

        # Has the cache forget what lies on a sheet.
        #
        # @param sheet [Sheet] The sheet.
        def forget(sheet)
          @forget.call(sheet)
          sheet.entries = []
        end
      end

      # Each character drawn once per font, size, color, outline and line height, and a text put
      # together from copies of its characters, since Bitmap#draw_text costs the game far more than
      # copying a small picture. Characters are drawn as a text first needs them, so a text of the
      # untranslated game in Japanese works as one in English.
      #
      # A text is put together on its picture's own pixels in the font size draw_text takes at the
      # picture's scale (Bitmap#mf_on_line): each character stands where the widths of that font put
      # it from the text's start, and is copied there without rounding.
      #
      # The characters lie on at most MOST_SHEETS shared sheets, so the cache holds at most nine
      # pictures (the sheets and the one that measures), since every picture holds Windows GDI
      # handles and a picture per character ran the game out of them.
      #
      # A text is put together only where the result matches draw_text: the font measures a text as
      # the sum of its characters (checked once per font and size on texts a font may kern), each
      # character stands on its own (no combining marks, no joined scripts such as Arabic or Thai,
      # nothing past U+FFFF), the text and its outline are opaque, since see-through copies show
      # denser where they overlap, and the text fits its box, which draw_text would squeeze. Anything
      # else draws with draw_text, as does every text while the glyphs are off.
      module GlyphCache
        # The bytes the sheets may take at most at scale 1.
        BUDGET = 4 * 1024 * 1024

        # The most texts whose size is kept with the picture they were measured on.
        MOST_SIZES = 16

        # What the game does within a text beside its letters: a line, a page or a code, so the text is
        # measured anew each time.
        LAID_OUT = /[\n\f\e]/

        # A sheet's width and height in the game's pixels.
        SHEET_WIDTH = 512
        SHEET_HEIGHT = 256

        # The most sheets, each taking four bytes a pixel, within BUDGET.
        MOST_SHEETS = BUDGET / (SHEET_WIDTH * SHEET_HEIGHT * 4)

        # The room beside a character in its cell, where its outline and its strokes may reach past
        # its width, in the game's pixels.
        PAD = 4

        # How far right of its place a text drawn whole behind its space starts, in the game's pixels: a
        # start on half a pixel left of the picture rounds away from it, one inside the picture into it.
        HALF_NUDGE = 1 / 1024.0

        # The pixels kept empty right of and below each character's place on a sheet, so ink that
        # reaches past a cell never lands on its neighbor.
        GAP = 2

        # The most fonts and sizes whose widths are kept; more empty them all.
        MOST_FONTS = 64

        # The most characters measured kept per font and size; more empty that font's.
        MOST_WIDTHS = 4096

        # Texts a font may kern, each set closer than its characters, which the check per font measures.
        KERNED = ["AV", "To", "Wa", "LT", "y,", "r.", "fi"]

        # The text the check per font draws both ways and compares where the game can read pixels.
        SAMPLE = "AVTo Wa.y,fi 17"

        # The share of a sample's pixels that may differ between draw_text and the copies, and how far
        # a color value may differ before a pixel counts.
        PIXEL_SHARE = 0.02
        PIXEL_STEP = 64

        # The characters a text built from copies cannot hold, as ranges of code points: control
        # characters, combining marks, scripts whose letters join or reorder, zero-width and
        # direction marks, variation selectors and the specials.
        UNPLACEABLE = [[0x00, 0x1F], [0x7F, 0x9F], [0x0300, 0x036F], [0x0483, 0x0489], [0x0591, 0x08FF], [0x0900, 0x0DFF], [0x0E00, 0x0FFF],
                       [0x1000, 0x109F], [0x1100, 0x11FF], [0x1780, 0x17FF], [0x1AB0, 0x1AFF], [0x1DC0, 0x1DFF], [0x200B, 0x200F],
                       [0x202A, 0x202E], [0x2060, 0x206F], [0x20D0, 0x20FF], [0x3099, 0x309A], [0xFE00, 0xFE0F], [0xFE20, 0xFE2F],
                       [0xFFF9, 0xFFFF]]

        # The last code point a text built from copies holds.
        LAST_PLACEABLE = 0xFFFF

        # The characters that draw nothing, only take room.
        BLANKS = [0x20, 0x3000]

        # The character each other one is measured behind.
        #
        # @remarks The engine widens a text by what its first character reaches left of its start, so a
        #   character alone may measure wider than the way it takes inside a text.
        BEFORE = "H"

        # The characters drawn anew in one frame at most, the first text of a frame excepted; a text
        # that needs more draws whole with draw_text, which costs a screen's first opening far less
        # than drawing each of its characters twice, and leaves them to a later frame.
        FRAME_GLYPHS = 8

        # What the first check of a font's pixels counts against FRAME_GLYPHS.
        CHECK_GLYPHS = 8

        # The characters drawn ahead in one frame while the title shows, which waits on nothing; the
        # map draws FRAME_GLYPHS a frame.
        WARM_GLYPHS = 36

        # The characters drawn ahead while the title shows, in the looks of WARM_LOOKS.
        WARM_TEXT = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.,:;+-%/()'!?"

        # The code points of WARM_TEXT.
        WARM_CODES = WARM_TEXT.unpack("U*").freeze

        # The looks most texts take, each [font size, color name, line height's size name], drawn
        # ahead in that order.
        WARM_LOOKS = [[Style::TEXT_SIZE, :text, nil], [Style::SMALL_SIZE, :text, :small], [Style::TEXT_SIZE, :system, nil],
                      [Style::SMALL_SIZE, :system, :small], [Style::TITLE_SIZE, :text, nil], [Style::TINY_SIZE, :text, :tiny]]

        # A character drawn: the sheet it lies on (its entries each [look, code point], see
        # face_key), its outline's place there (nil for a font without outline) and its letter's
        # place.
        Glyph = Struct.new(:sheet, :stroke, :fill)

        # A font at a size on pictures of a scale: a copy of the font that measures, PAD at the scale,
        # the width of BEFORE, the widths its characters take in a text and what each takes past that
        # as a text's first, both by code point, whether texts measure as the sum of their characters,
        # whether they may be built from copies, both nil before their check, and the key it was
        # measured by, see metric_key.
        Metric = Struct.new(:font, :scale, :pad, :before, :widths, :firsts, :summed, :faithful, :key)

        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "glyph cache"

        # Whether texts are built from copies; off, every text draws with draw_text.
        @on = true

        # The fonts measured, by their key, see metric_key.
        @metrics = {}

        # The characters drawn by the look they were drawn in (see face_key), each by its code point.
        @faces = {}

        # The frame whose characters were counted against FRAME_GLYPHS, and how many.
        @spent_frame = nil
        @spent = 0

        # The place in WARM_LOOKS of the look whose characters are drawn ahead next.
        @warm_place = 0

        # The sheets the characters lie on, each draw a use of them.
        @sheets = Sheets.new(SHEET_WIDTH, SHEET_HEIGHT, MOST_SHEETS) { |sheet| forget(sheet) }

        # The picture every font measures on, and the font measured it is set to.
        @measure = nil
        @measured = nil

        # Tells whether texts are built from copies.
        #
        # @return [Boolean] Whether they are.
        def self.on?
          @on
        end

        # Turns building texts from copies on or off, such as to measure draw_text against it.
        #
        # @param on [Boolean] Whether texts are built from copies.
        def self.on=(on)
          @on = on ? true : false
        end

        # Draws a text from copies of its characters from where it starts, as draw_whole would.
        #
        # @param bitmap [Bitmap] The picture, its font set.
        # @param x [Integer] Where the text starts.
        # @param y [Integer] Its box's top.
        # @param width [Integer] Its box's width from x.
        # @param height [Integer] Its box's height.
        # @param text [String] The text.
        # @return [Boolean] Whether it drew the text; false leaves the text to draw_text.
        def self.draw(bitmap, x, y, width, height, text)
          return false if see_through?(bitmap.font)

          build(bitmap, x, y, width, height, placeable(text)) do |metric, codes, look, room, tall|
            next nil unless affordable?(metric, look, codes) && faithful?(metric, bitmap.font, tall) && total(metric, codes) <= room

            1
          end
        end

        # Tells whether a font draws a text or its outline see-through.
        #
        # @param font [Font] The font, its colors as the text draws.
        # @return [Boolean] Whether it does.
        def self.see_through?(font)
          font.color.alpha < Motion::OPAQUE || (font.outline && font.out_color.alpha < Motion::OPAQUE) ? true : false
        end
        private_class_method :see_through?

        # Draws a text narrower than it is from copies of its characters: each character whole at its
        # size, the characters set closer alike.
        #
        # @remarks It takes every character, also those placeable refuses, since draw_text would squeeze
        #   the text by dropping columns of its letters.
        # @param bitmap [Bitmap] The picture, its font set.
        # @param x [Integer] Where the text starts.
        # @param y [Integer] Its box's top.
        # @param width [Integer] How wide it draws.
        # @param height [Integer] Its box's height.
        # @param text [String] The text.
        # @return [Boolean] Whether it drew the text; false leaves the text to draw_text.
        def self.draw_narrowed(bitmap, x, y, width, height, text)
          build(bitmap, x, y, width, height, codes_of(text)) do |metric, codes, _look, _room, _tall|
            [width * metric.scale / [total(metric, codes), 1].max.to_f, 1].min
          end
        end

        # Builds a text from copies of its characters at the picture's own pixels.
        #
        # @param bitmap [Bitmap] The picture, its font set.
        # @param x [Integer] Where the text starts.
        # @param y [Integer] Its box's top.
        # @param width [Integer] Its box's width from x.
        # @param height [Integer] Its box's height.
        # @param codes [Array<Integer>, nil] The text's code points, nil for a text that draws whole.
        # @yieldparam metric [Metric] The font measured.
        # @yieldparam codes [Array<Integer>] The text's code points.
        # @yieldparam look [Array] The look the text draws in, see face_key.
        # @yieldparam room [Integer] How wide the text may draw, in the picture's own pixels.
        # @yieldparam tall [Integer] The line's height there.
        # @yieldreturn [Numeric, nil] The share of their widths the characters take, nil to build nothing.
        # @return [Boolean] Whether it drew the text.
        def self.build(bitmap, x, y, width, height, codes)
          return false unless @on && codes

          drawn = on_line(bitmap, x, y, width, height) do |left, top, room, tall|
            font = bitmap.font
            metric = metric(font, scale_of(bitmap))
            look = face_key(metric, font, tall)
            share = yield(metric, codes, look, room, tall)
            glyphs = share && glyphs_for(metric, font, codes, tall, look)
            paste(bitmap, glyphs, metric, codes, left, top, font.outline, share) if glyphs
            glyphs
          end
          drawn ? true : false
        rescue => e
          log_once([:draw, e.class], "building a text from its characters FAILED, texts draw whole: #{Logging.failure(e)}")
          @on = false
          false
        end
        private_class_method :build

        # Runs a block with a picture's font set to the size a text draws in there, see
        # Bitmap#mf_on_line; on a picture without a scale its font and the text's box as they are.
        #
        # @param bitmap [Bitmap] The picture, its font set.
        # @param x [Integer] The text's box's left.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @yieldparam left [Integer] Where the text starts, among the picture's own pixels.
        # @yieldparam top [Integer] The top of the box its line lies in.
        # @yieldparam room [Integer] How wide the text may draw.
        # @yieldparam tall [Integer] That box's height.
        # @return [Object, nil] What the block answers, nil for a font too big to draw at the scale.
        def self.on_line(bitmap, x, y, width, height)
          return yield(x, y, width, height) unless bitmap.respond_to?(:mf_on_line)

          bitmap.mf_on_line(x, y, width, height) { |left, top, room, tall| yield left, top, room, tall }
        end
        private_class_method :on_line

        # Tells the scale a picture draws its texts at.
        #
        # @param bitmap [Bitmap] The picture.
        # @return [Numeric] The scale.
        def self.scale_of(bitmap)
          bitmap.respond_to?(:mf_on_line) ? bitmap.mf_scale_value : 1
        end
        private_class_method :scale_of

        # Measures a text in a picture's font as Bitmap#text_size would, from the widths of its
        # characters.
        #
        # @param bitmap [Bitmap] A picture, its font set.
        # @param text [String] The text.
        # @return [Integer, nil] Its width, nil where the font or the text is not built from copies.
        def self.width(bitmap, text)
          return nil unless @on

          codes = placeable(text)
          metric = codes && metric(bitmap.font)
          return nil unless metric && summed?(metric)

          measured(metric, codes)
        end

        # Measures a text in a picture's font as Bitmap#text_size would, its height too.
        #
        # @param bitmap [Bitmap, Object, nil] A window's contents, its font set; a window that only
        #   measures holds no picture there.
        # @param text [String] The text.
        # @return [Rect, nil] Its size, nil for no picture and where the font or the text is not built
        #   from copies.
        def self.size_of(bitmap, text)
          return nil if !text.is_a?(String) || text.empty? || !bitmap.is_a?(Bitmap) || bitmap.disposed?

          wide = width(bitmap, text)
          wide && Rect.new(0, 0, wide, bitmap.mf_line_height)
        end

        # Tells how far a text's characters run from its start as draw places them, in the font the
        # text draws in on a picture.
        #
        # @remarks A text measured whole may be wider by what its first character reaches left of the
        #   text's start.
        # @param bitmap [Bitmap] The picture, its font set.
        # @param text [String] The text.
        # @return [Float, nil] The game's pixels, unrounded; nil where the font or the text is not built
        #   from copies.
        def self.run(bitmap, text)
          return nil unless @on

          codes = placeable(text)
          codes && on_line(bitmap, 0, 0, 0, bitmap.font.size) do
            metric = metric(bitmap.font, scale_of(bitmap))
            summed?(metric) ? total(metric, codes) / metric.scale.to_f : nil
          end
        end

        # Draws the characters of WARM_TEXT ahead, within a frame's budget, in the next look of
        # WARM_LOOKS that is not drawn yet. Called every frame while the title or the map shows.
        #
        # @param budget [Integer] The characters the frame may draw.
        def self.warm_frame(budget)
          return unless @on && @warm_place < WARM_LOOKS.size

          size, color, line = WARM_LOOKS[@warm_place]
          height = UI.line_height_of(line)
          bitmap = Scratch.bitmap(Graphics.width, height)
          Style.use_font(bitmap, size, Palette.live.named(color) || Style::TEXT)
          height = LabelCache.line_box(size, height, nil, scale_of(bitmap))
          chunk = nil
          on_line(bitmap, 0, 0, Graphics.width, height) do |_left, _top, _room, tall|
            font = bitmap.font
            metric = metric(font, scale_of(bitmap))
            look = face_key(metric, font, tall)
            chunk = warm_chunk(@faces[look], metric.faithful.nil? ? 1 : budget)
            glyphs_for(metric, font, chunk, tall, look) if chunk && affordable?(metric, look, chunk, budget) && faithful?(metric, font, tall)
          end
          @warm_place += 1 unless chunk
        rescue => e
          log_once([:warm, e.class], "drawing the characters ahead FAILED: #{Logging.failure(e)}")
          @warm_place = WARM_LOOKS.size
        end

        # Tells the next characters of WARM_TEXT a look has not drawn yet.
        #
        # @remarks It stops at the limit, as the map asks every frame while a look waits for its
        #   frame's budget.
        # @param glyphs [Hash, nil] The look's characters drawn, by code point; nil for none.
        # @param limit [Integer] The most characters.
        # @return [Array<Integer>, nil] Their code points, nil once the look has them all.
        def self.warm_chunk(glyphs, limit)
          chunk = nil
          WARM_CODES.each do |code|
            next if glyphs && glyphs[code]

            (chunk ||= []) << code
            break if chunk.size >= limit
          end
          chunk
        end
        private_class_method :warm_chunk

        # Draws the characters ahead while the title shows, WARM_GLYPHS a frame, and while the map
        # shows, FRAME_GLYPHS a frame, and measures the texts of the game's windows from the kept
        # widths, once the game runs.
        #
        # @remarks The game lays a text with escape codes out letter by letter and measures each
        #   letter anew, thousands as a battle starts.
        def self.install
          if defined?(::Scene_Base) && ::Scene_Base.method_defined?(:update)
            Hooks.after(::Scene_Base, :update, "Mod Framework glyphs ahead") { Mod_Framework::UI::Engine::GlyphCache.warm_scene(self) }
          end
          return unless defined?(::Window_Base) && ::Window_Base.method_defined?(:text_size) && Bitmap.method_defined?(:mf_line_height)

          Hooks.around(::Window_Base, :text_size, "Mod Framework text widths", nil, :lend => true) do |window, args, original|
            Mod_Framework::UI::Engine::GlyphCache.size_of(window.contents, args[0]) || original.call
          end
          return unless ::Window_Base.method_defined?(:text_size_ex)

          Hooks.around(::Window_Base, :text_size_ex, "Mod Framework text sizes", nil, :lend => true) do |window, args, original|
            Mod_Framework::UI::Engine::GlyphCache.kept_size(window, args[0], original)
          end
        end

        # Measures a text with codes for a window as the game's text_size_ex does, letter by letter only
        # the first time it asks on its contents in a font.
        #
        # @param window [Window_Base] The window, whose font is reset as the game's own measuring does.
        # @param text [Object] The text.
        # @param original [Hooks::Original] Measures it.
        # @return [Rect] Its size.
        def self.kept_size(window, text, original)
          contents = window.contents
          return original.call unless contents.is_a?(Bitmap) && !contents.disposed?

          window.reset_font_settings
          plain = window.convert_escape_characters(text)
          return original.call if plain =~ LAID_OUT

          sizes = contents.instance_variable_get(:@mf_text_sizes) || contents.instance_variable_set(:@mf_text_sizes, {})
          key = [plain, contents.font.name, contents.font.size]
          return Rect.new(0, 0, *sizes[key]) if sizes[key]

          size = original.call
          sizes.clear if sizes.size >= MOST_SIZES
          sizes[key] = [size.width, size.height]
          size
        end

        # Draws characters ahead in a frame of a scene, see install.
        #
        # @param scene [Scene_Base] The scene.
        def self.warm_scene(scene)
          return Screen::Layer.in_ui { warm_scene(scene) } unless Screen::Layer.framework?

          return if @warm_place >= WARM_LOOKS.size

          if defined?(::Scene_Title) && scene.is_a?(::Scene_Title)
            warm_frame(WARM_GLYPHS)
          elsif defined?(::Scene_Map) && scene.is_a?(::Scene_Map)
            warm_frame(FRAME_GLYPHS)
          end
        end

        # Tells whether what a text still needs may be drawn in this frame: its characters not drawn
        # yet and the first check of its font's pixels, counted against FRAME_GLYPHS when they may.
        #
        # @param metric [Metric] The font measured.
        # @param look [Array] The look the text draws in, see face_key.
        # @param codes [Array<Integer>] The text's code points.
        # @param budget [Integer] The characters a frame may draw.
        # @return [Boolean] Whether they may.
        def self.affordable?(metric, look, codes, budget = FRAME_GLYPHS)
          glyphs = @faces[look]
          needed = glyphs ? codes.count { |code| !glyphs[code] && !BLANKS.include?(code) } : codes.size
          needed += CHECK_GLYPHS if metric.faithful.nil?
          needed == 0 || spend(needed, budget)
        end
        private_class_method :affordable?

        # Counts characters to draw against this frame's FRAME_GLYPHS: those of the first text of a
        # frame always, later ones only while they fit.
        #
        # @param count [Integer] The characters.
        # @param budget [Integer] The characters a frame may draw.
        # @return [Boolean] Whether they may be drawn.
        def self.spend(count, budget = FRAME_GLYPHS)
          frame = Key.frame
          unless frame == @spent_frame
            @spent_frame = frame
            @spent = 0
          end
          return false if @spent > 0 && @spent + count > budget

          @spent += count
          true
        end
        private_class_method :spend

        # Draws a text whole with Bitmap#draw_text aligned left, starting at x, behind a space in a
        # box that starts a space further left, the space as wide as it draws at the picture's scale.
        #
        # draw_text cuts what reaches left of where its text starts, such as the outline of a letter
        # reaching left of its place, and starts a centered or right aligned text a pixel left of
        # where its measure puts it.
        #
        # @param bitmap [Bitmap] The picture, its font set.
        # @param x [Integer] Where the text starts.
        # @param y [Integer] Its box's top.
        # @param width [Integer] Its box's width from x.
        # @param height [Integer] Its box's height.
        # @param text [String] The text.
        def self.draw_whole(bitmap, x, y, width, height, text)
          scale = scale_of(bitmap)
          real = on_line(bitmap, x, y, width, height) { width_of(metric(bitmap.font, scale), BLANKS.first) } unless scale == 1
          lead = real ? real / scale.to_f - HALF_NUDGE : width_of(metric(bitmap.font), BLANKS.first)
          bitmap.draw_text(x - lead, y, width + lead, height, " " + text)
        end

        # Frees every sheet and forgets every character drawn and every font measured.
        def self.clear
          @sheets.clear
          @faces = {}
          @metrics = {}
          @measure.dispose if @measure && !@measure.disposed?
          @measure = nil
          @measured = nil
        end

        # Tells how many characters are kept and the bytes their sheets take.
        #
        # @return [Array<Integer>] The characters and the bytes.
        def self.size
          [@faces.values.inject(0) { |sum, glyphs| sum + glyphs.size }, @sheets.bytes]
        end

        # Tells a text's code points where each can be built from a copy.
        #
        # @param text [String] The text.
        # @return [Array<Integer>, nil] The code points, nil for a text that draws whole.
        def self.placeable(text)
          codes = codes_of(text)
          codes && codes.all? { |code| placeable_code?(code) } ? codes : nil
        end

        # Tells a text's code points.
        #
        # @param text [String] The text.
        # @return [Array<Integer>, nil] The code points, nil for a text that is none in UTF-8.
        def self.codes_of(text)
          text.unpack("U*")
        rescue ArgumentError
          nil
        end
        private_class_method :codes_of

        # Tells whether a character can be built from a copy, see UNPLACEABLE.
        #
        # @param code [Integer] Its code point.
        # @return [Boolean] Whether it can.
        def self.placeable_code?(code)
          return true if (code > 0x1F && code < 0x7F) || (code > 0x9F && code < 0x0300)
          return false if code > LAST_PLACEABLE

          UNPLACEABLE.none? { |first, last| code >= first && code <= last }
        end

        # Hands out a font measured at its size, kept from its first use.
        #
        # @param font [Font] The font.
        # @param scale [Numeric] The scale of the pictures texts in it are built on; 1 for the font the
        #   game measures with, which layouts go by.
        # @return [Metric] The font measured.
        def self.metric(font, scale = 1)
          key = metric_key(font, scale)
          found = @metrics[key]
          return found if found

          clear_metrics if @metrics.size >= MOST_FONTS
          copy = Font.new
          copy_font(copy, font)
          metric = Metric.new(copy, scale, (PAD * scale).ceil, nil, {}, {}, nil, nil, key)
          metric.before = measure(metric).text_size(BEFORE).width
          @metrics[key] = metric
        end
        private_class_method :metric

        # Hands out the picture every font measures on, set to a font measured.
        #
        # @param metric [Metric] The font measured.
        # @return [Bitmap] The picture.
        def self.measure(metric)
          if @measure.nil? || @measure.disposed?
            @measure = Bitmap.new(1, 1)
            @measured = nil
          end
          unless @measured.equal?(metric)
            copy_font(@measure.font, metric.font)
            @measured = metric
          end
          @measure
        end
        private_class_method :measure

        # Tells whether texts in a font may be built from copies, checked the first time: each text a
        # font may kern measures as the sum of its characters, and where the game reads pixels, the
        # sample drawn from copies looks as draw_text draws it.
        #
        # @param metric [Metric] The font measured.
        # @param font [Font] The font, its colors as the text draws.
        # @param height [Integer] The line's height.
        # @return [Boolean] Whether they may.
        def self.faithful?(metric, font, height)
          return metric.faithful unless metric.faithful.nil?
          return metric.faithful = false unless summed?(metric)

          differing = differing_share(metric, font, height)
          metric.faithful = differing.nil? || differing <= PIXEL_SHARE
          why = differing ? format("%.1f%% of the sample's pixels differ", differing * 100) : "the pixels were not compared"
          log("#{describe(metric)}: texts #{metric.faithful ? 'are built from their characters' : 'draw whole'}, #{why}")
          metric.faithful
        end
        private_class_method :faithful?

        # Tells whether a font measures a text as the sum of its characters, checked the first time on
        # texts a font may kern.
        #
        # @param metric [Metric] The font measured.
        # @return [Boolean] Whether it does.
        def self.summed?(metric)
          return metric.summed unless metric.summed.nil?

          kerned = KERNED.find { |pair| measure(metric).text_size(pair).width != measured(metric, pair.unpack("U*")) }
          log("#{describe(metric)}: texts draw whole and are measured whole, it sets \"#{kerned}\" closer than its letters") if kerned
          metric.summed = kerned.nil?
        end
        private_class_method :summed?

        # Draws the sample both ways and tells the share of its pixels that differ, where the game
        # reads pixels: as many columns as at scale 1, spread over the sample.
        #
        # @param metric [Metric] The font measured.
        # @param font [Font] The font.
        # @param height [Integer] The line's height.
        # @return [Float, nil] The share, nil where pixels cannot be read.
        def self.differing_share(metric, font, height)
          return nil unless Bitmap.method_defined?(:get_pixel)

          codes = SAMPLE.unpack("U*")
          glyphs = glyphs_for(metric, font, codes, height, face_key(metric, font, height))
          return nil unless glyphs

          width = total(metric, codes) + 2 * metric.pad
          whole, built = Screen::Layer.plain { [Bitmap.new(width, height), Bitmap.new(width, height)] }
          copy_font(whole.font, font)
          draw_whole(whole, metric.pad, 0, width - metric.pad, height, SAMPLE)
          paste(built, glyphs, metric, codes, metric.pad, 0, font.outline)
          columns = (0...width).step(metric.scale.ceil).to_a
          differing = columns.inject(0) do |sum, x|
            sum + (0...height).count { |y| far_apart?(whole.get_pixel(x, y), built.get_pixel(x, y)) }
          end
          differing.to_f / (columns.size * height)
        ensure
          whole.dispose if whole && !whole.disposed?
          built.dispose if built && !built.disposed?
        end
        private_class_method :differing_share

        # Tells whether two pixels differ visibly.
        #
        # @param one [Color] A pixel.
        # @param other [Color] Another.
        # @return [Boolean] Whether a color value differs by PIXEL_STEP or more.
        def self.far_apart?(one, other)
          (one.alpha - other.alpha).abs >= PIXEL_STEP || (one.alpha > 0 && other.alpha > 0 &&
            ((one.red - other.red).abs >= PIXEL_STEP || (one.green - other.green).abs >= PIXEL_STEP || (one.blue - other.blue).abs >= PIXEL_STEP))
        end
        private_class_method :far_apart?

        # Copies the characters of a text onto a picture's own pixels, all outlines first and the
        # letters over them, as draw_text draws them.
        #
        # @param bitmap [Bitmap] The picture.
        # @param glyphs [Array<Glyph, nil>] The text's characters drawn, nil for a blank.
        # @param metric [Metric] The font measured.
        # @param codes [Array<Integer>] The text's code points.
        # @param left [Integer] Where the text starts.
        # @param top [Integer] Its line's box's top.
        # @param outline [Boolean] Whether the font has an outline.
        # @param share [Numeric] The share of their widths the characters take.
        def self.paste(bitmap, glyphs, metric, codes, left, top, outline, share = 1)
          copy = bitmap.respond_to?(:mf_native_blt) ? :mf_native_blt : :blt
          layers = outline ? [:stroke, :fill] : [:fill]
          layers.each do |layer|
            before = 0
            codes.each_with_index do |code, index|
              glyph = glyphs[index]
              bitmap.send(copy, left + (before * share).round - metric.pad, top, glyph.sheet.bitmap, glyph[layer]) if glyph
              before += width_of(metric, code)
            end
          end
        end
        private_class_method :paste

        # Hands out a text's characters drawn in its look, drawing each the first time, and marks
        # their sheets used by this draw so making room never clears them.
        #
        # @param metric [Metric] The font measured.
        # @param font [Font] The font, its colors as the text draws.
        # @param codes [Array<Integer>] The text's code points.
        # @param height [Integer] The line's height.
        # @param key [Array] The look it draws in, see face_key.
        # @return [Array<Glyph, nil>, nil] The characters, nil for a blank; nil when a character
        #   finds no room on the sheets.
        def self.glyphs_for(metric, font, codes, height, key)
          @sheets.use
          glyphs = (@faces[key] ||= {})
          codes.map do |code|
            next nil if BLANKS.include?(code)

            glyph = glyphs[code]
            if glyph && glyph.sheet.bitmap.disposed?
              @sheets.drop(glyph.sheet)
              glyph = nil
            end
            unless glyph
              glyph = draw_glyph(metric, font, code, height, key)
              return nil unless glyph

              # Making room may have cleared the last character of this look and forgotten it.
              glyphs = (@faces[key] ||= {})
              glyphs[code] = glyph
            end
            @sheets.mark(glyph.sheet)
            glyph
          end
        end
        private_class_method :glyphs_for

        # Draws one character straight onto a sheet: its outline in the outline's color, as see-through
        # as the text, and its letter with an outline that does not show, each a pad into a cell where
        # draw_text puts them, so its outline and a letter reaching left of its place keep their room
        # in the cell.
        #
        # @remarks draw_text sets a text without its outline a pixel lower, so the letter keeps the
        #   outline on.
        # @param metric [Metric] The font measured.
        # @param font [Font] The font.
        # @param code [Integer] The character's code point.
        # @param height [Integer] The line's height.
        # @param key [Array] The look it is drawn in, see face_key.
        # @return [Glyph, nil] The character drawn, nil when no sheet has room.
        def self.draw_glyph(metric, font, code, height, key)
          char = [code].pack("U")
          pad = metric.pad
          width = width_of(metric, code) + 2 * pad
          room = (font.outline ? 2 : 1) * (width + GAP)
          placed = @sheets.place(room, height + GAP, metric.scale)
          return nil unless placed

          sheet, left, top = placed
          picture = sheet.bitmap
          picture.clear_rect(left, top, room, height + GAP)
          stroke = nil
          if font.outline
            copy_font(picture.font, font)
            picture.font.color = Color.new(font.out_color.red, font.out_color.green, font.out_color.blue, font.color.alpha)
            draw_whole(picture, left + pad, top, width - pad, height, char)
            stroke = Rect.new(left, top, width, height)
            left += width + GAP
          end
          copy_font(picture.font, font)
          picture.font.out_color = Color.new(0, 0, 0, 0) if font.outline
          draw_whole(picture, left + pad, top, width - pad, height, char)
          sheet.entries << [key, code]
          Glyph.new(sheet, stroke, Rect.new(left, top, width, height))
        end
        private_class_method :draw_glyph

        # Tells the width a character takes in a text, measured the first time, see BEFORE.
        #
        # @param metric [Metric] The font measured.
        # @param code [Integer] The character's code point.
        # @return [Integer] The width.
        def self.width_of(metric, code)
          widths = metric.widths
          found = widths[code]
          return found if found

          widths.clear if widths.size >= MOST_WIDTHS
          widths[code] = measure(metric).text_size(BEFORE + [code].pack("U")).width - metric.before
        end
        private_class_method :width_of

        # Tells how wide a text's characters set one after another are.
        #
        # @param metric [Metric] The font measured.
        # @param codes [Array<Integer>] The text's code points.
        # @return [Integer] The width.
        def self.total(metric, codes)
          codes.inject(0) { |sum, code| sum + width_of(metric, code) }
        end
        private_class_method :total

        # Tells a text's width as Bitmap#text_size tells it: its characters one after another, with
        # what the first takes more at a text's start, measured the first time.
        #
        # @param metric [Metric] The font measured.
        # @param codes [Array<Integer>] The text's code points.
        # @return [Integer] The width.
        def self.measured(metric, codes)
          first = codes.first
          return 0 unless first

          firsts = metric.firsts
          unless firsts[first]
            firsts.clear if firsts.size >= MOST_WIDTHS
            firsts[first] = measure(metric).text_size([first].pack("U")).width - width_of(metric, first)
          end
          firsts[first] + total(metric, codes)
        end
        private_class_method :measured

        # Forgets the characters on a sheet about to be cleared or dropped, and each look left without
        # characters.
        #
        # @param sheet [Sheets::Sheet] The sheet.
        def self.forget(sheet)
          sheet.entries.each do |key, code|
            glyphs = @faces[key]
            next unless glyphs && glyphs[code] && glyphs[code].sheet.equal?(sheet)

            glyphs.delete(code)
            @faces.delete(key) if glyphs.empty?
          end
        end
        private_class_method :forget

        # Forgets every font measured.
        def self.clear_metrics
          @metrics = {}
          @measured = nil
        end
        private_class_method :clear_metrics

        # Sets a font as another is set: its name, size, weight, slant, outline and colors.
        #
        # @param font [Font] The font to set.
        # @param from [Font] The font it copies.
        def self.copy_font(font, from)
          font.name = from.name
          font.size = from.size
          font.bold = from.bold
          font.italic = from.italic
          font.outline = from.outline
          font.color = Color.new(from.color.red, from.color.green, from.color.blue, from.color.alpha)
          font.out_color = Color.new(from.out_color.red, from.out_color.green, from.out_color.blue, from.out_color.alpha) if from.out_color
          font.shadow = false if font.respond_to?(:shadow=)
        end
        private_class_method :copy_font

        # Tells what a font measured is kept by: the font and size (Style.font_traits), its outline and
        # the scale.
        #
        # @param font [Font] The font.
        # @param scale [Numeric] The scale.
        # @return [Array] The key.
        def self.metric_key(font, scale)
          Style.font_traits(font) << (font.outline ? true : false) << scale
        end
        private_class_method :metric_key

        # Tells what a character is drawn by: its font, its colors and its line's height.
        #
        # @param metric [Metric] The font measured, whose key names the font.
        # @param font [Font] The font, its colors as the text draws.
        # @param height [Integer] The line's height.
        # @return [Array] The key.
        def self.face_key(metric, font, height)
          out = font.out_color
          color = font.color
          metric.key + [color.red, color.green, color.blue, color.alpha, out && out.red, out && out.green, out && out.blue, out && out.alpha, height]
        end
        private_class_method :face_key

        # Names a font measured for the log.
        #
        # @param metric [Metric] The font measured.
        # @return [String] Its name, size and scale.
        def self.describe(metric)
          font = metric.font
          "#{Array(font.name).first} #{font.size}#{font.bold ? ' bold' : ''}#{font.italic ? ' italic' : ''}#{font.outline ? ' outlined' : ''} at scale #{metric.scale.round(4)}"
        end
        private_class_method :describe
      end
    end

    # Once the game runs, the title draws the common characters ahead.
    Run.on_start("glyphs ahead") { Mod_Framework::UI::Engine::GlyphCache.install }
  end
end
