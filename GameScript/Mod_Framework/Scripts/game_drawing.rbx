#----------------------------------------------------------------
#  game_drawing.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Framed the row under the pointer in what a game window draws
#                            - Had no list without rows wait
#                            - Shrank a text no further than the smallest font size the engine takes
#      Paulinchen  2026-12-26: Read no drawings of a window whose contents are still put off
#                            - Had the rows of a list wait while its scene is still being made or nobody sees it
#                            - Measured the rows of a game list on one spare picture that nothing is painted on
#      Paulinchen  2026-12-25: Ran the refresh of the battle's status and log once as they come in sight or are read, not at each call while out of sight
#                            - Counted a window in a hidden viewport, a closed and a faded one as out of sight
#      Paulinchen  2026-12-24: Left the contents a window still being made has put off unmade
#                            - Had the clearing of a box wait with the drawings around it, so a list that clears each row before it draws it goes on waiting
#                            - Told how often a window drew and the step of what moves by itself in it
#                            - Told the pictures apart by UI::Pictures.id_of
#                            - Drew the engine's down arrow by the height a contents part shows where shown_height: gives it one
#                            - Took a text away once a window erases its letters, and cut one erased in part to what is left of it
#                            - Kept what a window nobody sees draws in its recording alone, and painted it once a script or the screen needs it
#                            - Recorded no more on a copy of a recorded picture, which emptied the recording of the picture itself as it was freed
#                            - Started a text that follows a run of another color where the canvas ends that run
#                            - Took the width of a recorded text from the widths the labels share
#                            - Cut the letters fading in where the canvas starts them
#                            - Kept what a window without a refresh drew as a part gives it another size
#                            - Sized a window of a look-only scene for its part with the characters of that scene, not the player's own
#      Paulinchen  2026-12-23: Joined the letters of a text into runs by one rule for every list of drawings, such as the measure of a speech page's text
#                            - Showed the pause sign once the last letter typed is whole, right after where the canvas draws it
#                            - Drew the pause sign right after the window's last letter with pause_at: :text_end, in place of :right
#                            - Faded in each letter a window types over a few frames, whole at once where the game writes on at once
#      Paulinchen  2026-12-22: Drew the pause sign in the corner of a contents part with pause_at: :right
#      Paulinchen  2026-12-21: Kept whether a text draws whole by the scale of the picture it is measured on, which HD Text changes
#      Paulinchen  2026-12-12: Told the height of a window around an inside, which fit and the screen frame share
#                            - Measured a contents part that grows at the height the game gave its window, and told the height it got
#                            - Sized a game window in its own space, so a window that centres itself reads the game's screen
#                            - Told where the game put a window that fit sized, before its refresh moved it
#                            - Told C# the whole rows of a contents part's list, under what its window draws above them
#                            - Shared a window's bottom padding, the one its height is sized by and where a window it holds draws
#      Paulinchen  2026-12-11: Drew a list's value arrows around the value of each row of a game list that steps, for a click on them
#                            - Kept the picked plate on the cursor of a game window that is not active
#                            - Took the room beside a list's rows for its scrollbar from the list
#      Paulinchen  2026-12-03: Measured how a game list window draws its rows, for a list that draws its rows the same
#      Paulinchen  2026-12-02: Made a window of a redrawn scene at the size its part gave its class before, so the game draws it once
#                            - Drew a game text smaller only where the engine's draw_text cuts it, as measured on a picture
#                            - Kept the size of a text drawn in a room as wide as its own box, squeezed as the game squeezes it
#                            - Drew a text too long for its own box in a smaller font, as one before icons, so it is never cut
#                            - Left the windows of a list out that draw nothing and show no cursor
#                            - Told the size the game gave a window that fit sized for its part
#      Paulinchen  2026-11-20: Removed the room a box over the middle had in its window, which the screen frame lays above the panes now
#      Paulinchen  2026-11-19: Left the scrollbar's room out for a window while it hides, whose rows the game may not have ready
#                            - Drew the engine's down arrow in the window's bottom padding, only while the window is open whole
#                            - Rolled a window's contents over the height roll: gives, in the game's time
#                            - Drew the cursor plate of a held window that draws nothing else under the drawing of the window holding it
#                            - Kept what a window drew as a page of another window, and drew a window's pages one under another
#                            - Drew the engine's down arrow of a window without rows whose contents reach below its inside
#                            - Recorded a replaced window and the windows it keeps from their making, outside a redrawn scene
#                            - Recorded a window from the moment a contents part follows it
#                            - Left out the fills of a window a part with fills: false draws, which brings its own background
#                            - Drew the pause sign of a window that waits for a key
#                            - Updated a window's help after sizing it, such as Scene Recollection's page line
#                            - Drew the cursor where a list sets it without a row, such as around the Shop's amount
#                            - Kept a window that sizes itself as it draws at the size its part asks
#                            - Started a part with trim_left: at the window's leftmost drawing
#                            - Cut a picture copied scaled at the edges of its part, such as the Library's art, instead of leaving it out
#                            - Told the height a game window drawn by a part may take to stay inside its window
#                            - Ended a text the game draws right before icons before the first icon's ink, such as a
#                              catalyst's name before its sockets
#                            - Drew a name ended before icons in a smaller font where draw_text would cut it
#      Paulinchen  2026-11-18: Drew only the first windows of a list in sight that :most counts
#                            - Drew a text that starts a pixel or two left of its part whole
#                            - Scrolled a list sized to its part by whole rows of its new height
#                            - Left a window the game window holds to the part that follows it by game_window:
#                            - Named the place of a held window apart from a part's offset, whose clash failed the drawing of a window
#                              over a rebuilt screen
#                            - Kept room for a list's scrollbar beside its rows, and ended a part under a window's lowest drawing by trim_bottom:,
#                              the windows it holds counted with inner:
#                            - Sized a list by height: with its standard bottom padding, so it settles where its rows leave room
#                            - Cut a text running past an edge of its part there, such as one the game starts left of its contents, as the window's contents cut it, instead of leaving it out
#                            - Drew only the windows a game window holds that show, each once
#                            - Gave a hidden window the size the game gave it back, and sized it to its part again once it shows
#                            - Drew the windows a game window holds inside it, and a list of windows a scene arranges itself
#                            - Gave a window sized for its part contents of its new size where its refresh kept the old ones
#                            - Narrowed a window with trim: to what all its rows draw, also those out of sight
#                            - Cut a picture copied at the edges of its part, such as a face of a party row drawn shorter
#                            - Kept recording a window whose contents another picture replaces, such as at a size change
#                            - Freed the copies of pictures with the contents they were drawn on
#                            - Recorded only the windows a contents part follows
#                            - Narrowed a window to what it draws for a contents part with trim:
#                            - Sized a window to the height: of its contents part, and left one alone that pages by the rows asked already
#                            - Looked for the row under the pointer among the rows in sight only
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # Records what the windows of a redrawn game scene draw on their contents, so a part of the
      # framework draws the same in its own place (GameContents): each text with its font's color,
      # its size and its width, each picture copied, such as an icon or a face, and each fill and
      # gradient. The windows a scene makes while UI.redraw_scene draws it are recorded until its
      # component shows; from then on only those a contents part follows. So are a window that
      # UI.replace_window draws and the windows made with it, such as the message's choices. While
      # nobody sees a window, since the framework or the game hides it or its scene is still being
      # made, its recording alone holds what it draws, and paint draws that on its picture once
      # someone needs the picture. The refresh of a window that only draws waits as a whole while the
      # window is out of sight, and a list's rows wait while nobody sees it; either runs once as the
      # window comes in sight or someone needs what it drew.
      module GameDrawing
        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "UI"

        # Who hooks the game's windows.
        TAG = "Mod Framework game drawing"

        # The game's windows whose refresh only draws, so it may wait: the battle's status and its log.
        # A window does not tell that itself, and others make their rows or their picture anew there.
        DRAWN_ONLY = [:Window_BattleStatus, :Window_BattleLog]

        # The longest text taken for one letter of a text the game draws letter by letter, such as
        # with draw_text_ex, whose letters are joined into one text again.
        LETTER = 2

        # Room a window narrowed to what it draws keeps past its last text, for the text's outline.
        TRIM_ROOM = Canvas::OUTLINE_ROOM

        # How far left of its part a text may start and still draw whole, such as the game's
        # companions at x -1, whose window cuts only their outline; cut at the part's edge, at a
        # scale below 1 the cut took the first stroke of a letter.
        EDGE_ROOM = 2

        # The smallest font size the engine takes.
        SMALLEST_FONT = 6

        # The most answers of drawn_whole? kept; past that they are forgotten.
        WHOLE_KEPT = 256

        # Room a part keeps beside the rows of a list for its scrollbar, so the game's values at the
        # rows' right end, such as an ability's AP cost, stay clear of it.
        BAR_ROOM = List::BAR_ROOM

        # The frames of a window's pause sign in its windowskin, their side and the frames each shows,
        # as the engine draws it.
        PAUSE_FRAMES = [[96, 64], [112, 64], [96, 80], [112, 80]]
        PAUSE_SIZE = 16
        PAUSE_STEP = 16

        # The room between the end of a window's text and its pause sign with pause_at: :text_end.
        PAUSE_GAP = 2

        # The frames a typed letter takes to fade in, from its first frame to whole.
        FADE_FRAMES = 6

        # Where a recorded text keeps the run it goes on from, see join.
        FOLLOWED = 14

        # Where a text's call that waits keeps the box it draws in, once a box over it is cleared, see reach.
        REACH = 3

        # The most calls that wait on one picture, some 200 bytes each, before they are painted; the
        # copies of pictures that wait hold no more pixels than the picture itself.
        MOST_WAITING = 1000

        # The values of a font that waits with a text, beside its two colors, and what sets each.
        FONT_VALUES = [:name, :size, :bold, :italic, :shadow, :outline]
        FONT_SETTERS = FONT_VALUES.map { |name| :"#{name}=" }

        # How far a side may lie off a whole pixel and still count as whole.
        PIXEL_SLACK = 0.001

        # The calls of a picture that read or change its pixels and record nothing.
        PIXEL_CALLS = [:get_pixel, :set_pixel, :blur, :radial_blur, :hue_change, :mf_native_blt, :mf_native_stretch_blt, :mf_native_fill_rect]

        # The fills a part with fills: false leaves out.
        FILLS = [:fill, :gradient]

        # The rows row_layout draws to find a list's columns, since a row may draw no value.
        LAYOUT_ROWS = 4

        # Records what is drawn on a contents picture, mixed into each picture recorded; a picture no
        # longer recorded keeps it and records nothing.
        module Recorder
          # Records a text and draws it, unless it waits.
          def draw_text(*args)
            super unless mf_recording && GameDrawing.text(self, args)
          end

          # Records a picture copied and copies it, unless it waits.
          def blt(*args)
            super unless mf_recording && GameDrawing.copy(self, args)
          end

          # Records a picture copied scaled and copies it, unless it waits.
          def stretch_blt(*args)
            super unless mf_recording && GameDrawing.stretch(self, args)
          end

          # Records a box filled and fills it, unless it waits.
          def fill_rect(*args)
            super unless mf_recording && GameDrawing.fill(self, args, :fill)
          end

          # Records a box filled with a gradient and fills it, unless it waits.
          def gradient_fill_rect(*args)
            super unless mf_recording && GameDrawing.fill(self, args, :gradient)
          end

          # Clears the picture and what it recorded, a refresh that waits too.
          def clear
            GameDrawing.forget(self, nil) if @mf_ops
            GameDrawing.refreshed(self) if @mf_refresh == :waits
            super
          end

          # Clears a box and what was recorded in it.
          def clear_rect(*args)
            GameDrawing.erase(self, GameDrawing.box(args)) if mf_recording
            super
          end

          # Paints what waits before each call that reads or changes the pixels themselves.
          #
          # @remarks Only the calls the pictures have, since the framework asks a picture for some,
          #   such as mf_native_blt, which JoiPlay's lack.
          def self.guard_pixels
            PIXEL_CALLS.each do |name|
              next unless ::Bitmap.method_defined?(name)

              define_method(name) do |*args|
                mf_ready
                super(*args)
              end
            end
          end

          # Paints what waits before the picture is copied from, see Bitmap#mf_ready.
          def mf_ready
            GameDrawing.paint(self) if mf_recording
          end

          # Hands out what the picture recorded, once the refresh that waits on it ran.
          #
          # @return [Array<Array>, nil] The drawings, see GameDrawing.ops; nil while it records nothing.
          def mf_recording
            GameDrawing.catch_up(self) if @mf_refresh
            @mf_ops
          end

          # Tells the font, once the rows that wait drew, which leave theirs in it.
          #
          # @return [Font] The font.
          def font
            mf_draw_rows
            super
          end

          # Measures a text in the font the rows that wait leave.
          def text_size(*args)
            mf_draw_rows
            super
          end

          # Draws the rows that wait, see GameDrawing.rows_wait?.
          def mf_draw_rows
            GameDrawing.catch_up(self) if @mf_refresh == :waits && @mf_put_off == :draw_page
          end

          # Copies the picture itself, with what waits painted; the copy is not recorded.
          #
          # @return [Bitmap] The copy.
          def clone
            mf_ready
            GameDrawing.unrecorded(super)
          end

          # Copies the picture itself as clone does.
          #
          # @return [Bitmap] The copy.
          def dup
            mf_ready
            GameDrawing.unrecorded(super)
          end

          # Frees the picture and the copies its drawings kept.
          def dispose
            GameDrawing.forget(self, nil) if @mf_ops && !disposed?
            super
          end
        end

        # Keeps the box and the font a picture's draw_text hands the engine instead of drawing the
        # text, mixed into a picture; on a picture of a scale the canvas's scaled drawing picks them.
        #
        # @remarks Mixed in, since the engine's Bitmap.new makes a Bitmap for a class derived from it.
        module Handing
          # @return [Array<Integer>, nil] The box's width and the font size, nil before a text was
          #   handed over.
          attr_reader :handed

          # Keeps what draw_text hands the engine instead of drawing it.
          #
          # @param args [Array] x, y, width, height, the text and its alignment.
          def mf_native_draw_text(*args)
            @handed = [args[2], font.size]
          end
        end

        # The object ids of the pictures calls wait on. Ids, so the list keeps no picture alive that
        # the game let go of without disposing it.
        @waiting = {}

        # The windows recorded since the scene's start, until its component shows.
        @made = []

        # The windows recorded while a window UI.replace_window draws was made, until it is made.
        @kept = []

        # How many windows UI.replace_window draws are being made, one inside another.
        @making = 0

        # The first column of ink of each icon of the iconset found so far, by the icon's place on it.
        @inks = {}

        # Whether the engine draws a text whole, by the text, its font size, its room and the scale.
        @whole = {}

        # The size fit last gave a window, by its class and the size the game gave it.
        @fitted = {}

        # The window classes whose making ends in made_whole.
        @whole_made = {}

        # The windows presize sized since the scene's start, until its component shows.
        @presized = []

        # The scene whose component showed last, after which its windows keep the game's size.
        @settled = nil

        # The spare picture a list's rows are drawn on to measure them, nil while none are.
        @probe = nil

        # Hooks the setting of the game windows' contents, their making, whether they show, and what
        # puts a picture on the screen.
        def self.start
          return unless defined?(::Window_Base) && ::Window_Base.method_defined?(:contents=)

          Recorder.guard_pixels
          Hooks.around(::Window_Base, :contents=, TAG) { |window, _args, original| Mod_Framework::UI::Engine::GameDrawing.replaced(window, original) }
          Hooks.after(::Window_Base, :initialize, TAG) { |*_args| Mod_Framework::UI::Engine::GameDrawing.presize(self) }
          Hooks.after(::Window_Base, :visible=, TAG) { |visible| Mod_Framework::UI::Engine::GameDrawing.turned(self, visible) }
          Screen::DrawnWindow::SHOWING.each do |name|
            next unless defined?(::Graphics) && ::Graphics.respond_to?(name)

            Hooks.before(::Graphics.singleton_class, name, TAG) { |*_args| Mod_Framework::UI::Engine::GameDrawing.paint_shown }
          end
          hold_refreshes
          hold_rows
          ready_sources unless ::Bitmap.method_defined?(:mf_ready)
        end

        # Hooks the refresh of the windows of DRAWN_ONLY the game has.
        def self.hold_refreshes
          waits = lambda { |window| Mod_Framework::UI::Engine::GameDrawing.refresh_waits?(window) }
          DRAWN_ONLY.each do |name|
            klass = Object.const_defined?(name) ? Object.const_get(name) : nil
            next unless klass && klass.method_defined?(:refresh)

            Hooks.around(klass, :refresh, TAG, nil, :guard => waits) { |window, _args, _original| Mod_Framework::UI::Engine::GameDrawing.put_off(window) }
          end
        end
        private_class_method :hold_refreshes

        # Hooks the drawing of the rows of the game's lists, long ones too (GameMenus::LongLists), where
        # the game draws only those in sight.
        def self.hold_rows
          return unless defined?(::Window_Selectable) && ::Window_Selectable.method_defined?(:draw_page)

          waits = lambda { |window| Mod_Framework::UI::Engine::GameDrawing.rows_wait?(window) }
          [::Window_Selectable, GameMenus::LongLists::Rows].each do |owner|
            Hooks.around(owner, :draw_page, TAG, nil, :guard => waits) { |window, _args, _original| Mod_Framework::UI::Engine::GameDrawing.put_off(window, :draw_page) }
          end
        end
        private_class_method :hold_rows

        # Has the engine's pictures ready the picture they copy from, where the changed screen classes,
        # which do so, are not loaded, as on JoiPlay.
        def self.ready_sources
          ::Bitmap.class_eval do
            alias_method :mf_unready_blt, :blt
            alias_method :mf_unready_stretch_blt, :stretch_blt

            # Readies the picture to be copied from: nothing to do for one that is not recorded.
            def mf_ready
            end

            # Copies a part of a picture once it is ready.
            def blt(x, y, source, part, opacity = 255)
              source.mf_ready
              mf_unready_blt(x, y, source, part, opacity)
            end

            # Copies a part of a picture scaled once it is ready.
            def stretch_blt(box, source, part, opacity = 255)
              source.mf_ready
              mf_unready_stretch_blt(box, source, part, opacity)
            end
          end
        end
        private_class_method :ready_sources

        # Gives a window made in a redrawn scene's start the size fit gave a window of its class at the
        # same size before, so the game draws it once at the size of its part; made_whole gives the
        # game its size back once the window is made.
        #
        # @param window [Window_Base] The window, made up to the game's base window.
        def self.presize(window)
          return if @fitted.empty?

          size = [window.width, window.height]
          fitted = @fitted[[window.class] + size]
          return unless fitted && fitted != size && SceneViews.redrawing? && !@settled.equal?(Game.current_scene)

          window.instance_variable_set(:@mf_presized, size + [contents_id(window)])
          window.width, window.height = fitted
          @presized << window
        end

        # Gives a window presize sized the size the game gave it back once its class made it, and
        # notes what it drew at the size of its part, which fit then keeps instead of drawing anew.
        #
        # @remarks The game places other windows by the size of one it made, so a window keeps its
        #   size until fit sizes it, as before.
        # @param window [Window_Base] The window.
        # @param klass [Class] The class whose making ended.
        def self.made_whole(window, klass)
          presized = window.instance_variable_get(:@mf_presized)
          return unless presized && window.class.equal?(klass)

          fitted = [window.width, window.height]
          window.width, window.height = presized[0, 2]
          window.instance_variable_set(:@mf_presized, nil)
          window.instance_variable_set(:@mf_drawn_fitted, fitted + [drawn_state(window)]) unless contents_id(window) == presized[2]
        end

        # Tells what stands for the contents a window has now, without making those it has put off.
        #
        # @param window [Window_Base] The window.
        # @return [Object] Their mark while the window is still being made (Window#mf_contents_mark),
        #   else their picture's id.
        def self.contents_id(window)
          (window.respond_to?(:mf_contents_mark) && window.mf_contents_mark) || Pictures.id_of(window.contents)
        end
        private_class_method :contents_id

        # Tells whether a window has its contents put off.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it has; never without the changed screen classes, as on JoiPlay.
        def self.contents_off?(window)
          window.respond_to?(:mf_contents_off?) && window.mf_contents_off?
        end

        # Tells whether a window still being made has its contents put off.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it has.
        def self.contents_awaited?(window)
          contents_off?(window) && window.mf_contents_mark ? true : false
        end
        private_class_method :contents_awaited?

        # Draws a window presize sized anew at its own size, since its part did not take what it drew
        # at the size of the part.
        #
        # @param window [Window_Base] The window.
        def self.unpresize(window)
          presized = window.instance_variable_get(:@mf_presized)
          drawn = window.instance_variable_get(:@mf_drawn_fitted)
          return unless presized || drawn

          window.width, window.height = presized[0, 2] if presized
          window.instance_variable_set(:@mf_presized, nil)
          window.instance_variable_set(:@mf_drawn_fitted, nil)
          now = drawn_state(window)
          return unless presized || (now && drawn[2][0] == now[0])

          window.send(:create_contents) if window.respond_to?(:create_contents, true)
          window.refresh if window.respond_to?(:refresh)
        end
        private_class_method :unpresize

        # Notes the size fit gave a window for the size the game gave it, for presize, and has its
        # class tell made_whole once it made a window.
        #
        # @param window [Window_Base] The window.
        # @param game [Array<Integer>] The size the game gave it.
        # @param fitted [Array<Integer>] The size fit gave it.
        def self.note_fitted(window, game, fitted)
          klass = window.class
          @fitted[[klass] + game] = fitted
          return if @whole_made[klass]

          @whole_made[klass] = true
          Hooks.after(klass, :initialize, "#{TAG} #{klass}") { |*_args| Mod_Framework::UI::Engine::GameDrawing.made_whole(self, klass) }
        end
        private_class_method :note_fitted

        # Sets a window's contents and records the new picture: of every window while a window
        # UI.replace_window draws is made, of a window a contents part follows (followed), and while
        # the window's scene is redrawn, as the window is made and each time another picture
        # replaces its contents, such as at a size change, unless it was left out as the scene's
        # component showed (settle). What it draws waits while its scene or the window is still being
        # made, and while nobody sees it (follow_sight).
        #
        # @param window [Window_Base] The window.
        # @param original [Hooks::Original] Sets the contents.
        # @return [Object] What setting them returns.
        def self.replaced(window, original)
          catch_up(window.contents) unless contents_off?(window)
          result = original.call
          if @making > 0
            window.instance_variable_set(:@mf_recorded, true)
            if watch(window)
              @kept << window
              unmade(window)
            end
          elsif window.instance_variable_get(:@mf_recorded)
            watch(window)
          elsif !window.instance_variable_get(:@mf_unrecorded) && SceneViews.redrawing? && watch(window)
            @made << window
            unmade(window) unless @settled.equal?(Game.current_scene)
          end
          follow_sight(window)
          result
        end

        # Notes a window whose scene or view the framework is still making, so what it draws waits
        # until made.
        #
        # @param window [Window_Base] The window.
        def self.unmade(window)
          window.instance_variable_set(:@mf_unmade, true)
        end

        # Has a window draw on its picture again once its scene or view is made, unless it is hidden.
        #
        # @param window [Window_Base] The window.
        def self.made(window)
          return if window.disposed?

          window.instance_variable_set(:@mf_unmade, nil)
          follow_sight(window)
        end

        # Notes whether the engine shows a window as its visible is set.
        #
        # @remarks Kept beside the window's visible, which a class may answer in its own way, such as
        #   Equip Info's gems by the windows they keep.
        # @param window [Window_Base] The window.
        # @param visible [Boolean] What it was set to.
        def self.turned(window, visible)
          window.instance_variable_set(:@mf_off, visible ? nil : true)
          follow_sight(window)
        end

        # Has what a window draws wait once it is hidden, and paints what waits once it is not, as it
        # hides or shows or gets other contents; a refresh that waits runs once it is in sight. For
        # contents put off as they are made.
        #
        # @param window [Window_Base] The window.
        def self.follow_sight(window)
          return if contents_off?(window)

          catch_up_in_sight(window)
          return watch(window, true) if hidden?(window)

          bitmap = window.contents
          return if bitmap.nil? || bitmap.disposed? || bitmap.instance_variable_get(:@mf_ops).nil?

          bitmap.instance_variable_set(:@mf_window, window)
          paint(bitmap) unless unseen?(bitmap)
        end

        # Tells whether the framework or the game hides a window.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether one does.
        def self.hidden?(window)
          window.instance_variable_get(:@mf_off) || GameWindows::Hidden.hidden?(window) ? true : false
        end
        private_class_method :hidden?

        # Tells whether the player sees nothing of a window, not through a part that draws it either.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether the game would not show it (GamePanes.shown?), or the framework hides
        #   it without drawing it.
        def self.out_of_sight?(window)
          GameWindows::Hidden.out_of_sight?(window) || !GamePanes.shown?(window)
        end
        private_class_method :out_of_sight?

        # Tells whether a refresh of a window waits: the window is out of sight, and the refresh is the
        # game's own, which only draws, see DRAWN_ONLY.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it does; false while the refresh that waited runs.
        def self.refresh_waits?(window)
          return false if window.disposed? || contents_awaited?(window) || !out_of_sight?(window)

          bitmap = window.contents
          return false if bitmap.nil? || bitmap.disposed? || bitmap.instance_variable_get(:@mf_refresh) == :runs

          owner = window.method(:refresh).owner
          DRAWN_ONLY.any? { |name| owner.name == name.to_s } && (Hooks.changers(owner, :refresh) - [TAG, ReplacedWindows::TAG]).empty?
        end

        # Tells whether the rows a list draws wait: it has some, and nobody sees the list, as it is out
        # of sight or its scene is still being made.
        #
        # @remarks A list without rows may still be missing its data, which later need not be fit to
        #   count, such as the battle's Window_States_Select, whose nil becomes 0.
        # @param window [Window_Selectable] The list.
        # @return [Boolean] Whether they do; false while what waited runs.
        def self.rows_wait?(window)
          return false if window.disposed? || window.is_a?(Frame)

          bitmap = window.contents
          return false if bitmap.nil? || bitmap.disposed? || bitmap.instance_variable_get(:@mf_refresh) == :runs

          (window.instance_variable_get(:@mf_unmade) || out_of_sight?(window)) && window.item_max > 0
        end

        # Notes a refresh of a window, or the drawing of a list's rows, for later on the picture it draws
        # on, so it goes with the picture, which records from now on, so whoever reads or draws on it has
        # it run first, and whoever asks for its font has the rows drawn first; a refresh draws the rows too.
        #
        # @param window [Window_Base] The window.
        # @param drawing [Symbol] The method that waits.
        def self.put_off(window, drawing = :refresh)
          watch(window, true)
          bitmap = window.contents
          waits = bitmap.instance_variable_get(:@mf_refresh) == :waits
          bitmap.instance_variable_set(:@mf_put_off, drawing) unless waits && drawing == :draw_page
          bitmap.instance_variable_set(:@mf_refresh, :waits)
          @waiting[Pictures.id_of(bitmap)] = true
          nil
        end

        # Runs the refresh that waits on a window once the window is made and in sight.
        #
        # @param window [Window_Base] The window.
        def self.catch_up_in_sight(window)
          return if window.instance_variable_get(:@mf_unmade)

          bitmap = window.contents
          catch_up(bitmap) if bitmap && bitmap.instance_variable_get(:@mf_refresh) == :waits && !out_of_sight?(window)
        end
        private_class_method :catch_up_in_sight

        # Runs the refresh or draws the rows that wait on a window's picture in the window's own space,
        # once however often it was called; a refresh leaves the font as it was, since a script may have set
        # it to draw next, and rows leave theirs. The looks of the rows are worked out once for them all.
        # One that fails is logged.
        #
        # @param bitmap [Bitmap, nil] The picture.
        def self.catch_up(bitmap)
          return if bitmap.nil? || bitmap.instance_variable_get(:@mf_refresh) != :waits || bitmap.disposed?

          window = bitmap.instance_variable_get(:@mf_window)
          return if window.disposed?

          drawing = bitmap.instance_variable_get(:@mf_put_off)
          before = drawing == :refresh ? font_state(bitmap) : nil
          begin
            bitmap.instance_variable_set(:@mf_refresh, :runs)
            draw = lambda { Screen::Layer.in_space_of(window) { window.send(drawing) } }
            drawing == :draw_page ? GameWindows::Rows.drawing_all(window, draw) : draw.call
          rescue => e
            log_once([:refresh, window.class, e.class], "the refresh that waited on a #{window.class} FAILED: #{Logging.failure(e)}")
          ensure
            refreshed(bitmap)
            use_state(bitmap.font, before) if before && !bitmap.disposed?
          end
        end

        # Notes that no refresh waits on a picture any more, as it ran or the picture was cleared.
        #
        # @param bitmap [Bitmap] The picture.
        def self.refreshed(bitmap)
          bitmap.instance_variable_set(:@mf_refresh, nil)
          @waiting.delete(Pictures.id_of(bitmap)) unless bitmap.instance_variable_get(:@mf_waiting)
        end

        # Tells whether nobody sees the window a picture belongs to: it is hidden or still being made;
        # nobody sees the spare picture of rows_apart.
        #
        # @param bitmap [Bitmap] The picture.
        # @return [Boolean] Whether nobody does; false for a picture of no window.
        def self.unseen?(bitmap)
          return true if bitmap.equal?(@probe)

          window = bitmap.instance_variable_get(:@mf_window)
          return false if window.nil? || window.disposed?

          window.instance_variable_get(:@mf_unmade) || hidden?(window) ? true : false
        end
        private_class_method :unseen?

        # Counts a window UI.replace_window draws as it starts or ends being made.
        #
        # @param starts [Boolean] Whether it starts.
        def self.making(starts)
          @making = starts ? @making + 1 : [@making - 1, 0].max
        end

        # Tells whether a window UI.replace_window draws is being made.
        #
        # @return [Boolean] Whether one is.
        def self.making?
          @making > 0
        end

        # Records a window from now on, once a contents part follows it, such as the message's after
        # Game Screens turned to New Look while the map ran; contents put off are recorded as they are
        # made (replaced).
        #
        # @param window [Window_Base] The window.
        def self.followed(window)
          return if window.instance_variable_get(:@mf_recorded)

          window.instance_variable_set(:@mf_recorded, true)
          window.instance_variable_set(:@mf_unrecorded, nil)
          watch(window) unless contents_off?(window)
        end

        # Stops recording the windows made with a window UI.replace_window draws that no contents
        # part follows, as its component shows, and frees what they recorded.
        #
        # @param followed [Array<Window_Base>] The windows contents parts follow.
        def self.settle_kept(followed)
          kept, @kept = @kept, []
          settle_each(kept, followed, :@mf_recorded, nil)
        end

        # Settles the windows just made: one no contents part follows is read no more and keeps only
        # what waits on it while it is hidden.
        #
        # @param windows [Array<Window_Base>] The windows.
        # @param followed [Array<Window_Base>] The windows contents parts follow.
        # @param note [Symbol] The variable that notes it on a window no part follows.
        # @param value [Boolean, nil] Its value.
        def self.settle_each(windows, followed, note, value)
          windows.uniq.each do |window|
            next if window.disposed?

            unless followed.any? { |each| each.equal?(window) }
              window.instance_variable_set(note, value)
              unread(window.contents) unless contents_off?(window)
            end
            made(window)
          end
        end
        private_class_method :settle_each

        # Notes that no part reads what a picture records, and frees the drawings once all are painted.
        #
        # @param bitmap [Bitmap, nil] The picture.
        def self.unread(bitmap)
          return if bitmap.nil? || bitmap.disposed? || bitmap.instance_variable_get(:@mf_ops).nil?

          bitmap.instance_variable_set(:@mf_unread, true)
          forget(bitmap, nil) unless bitmap.instance_variable_get(:@mf_waiting)
        end
        private_class_method :unread

        # Records what is drawn on a window's contents from now on; never on those of a framework
        # Window, which draw the framework's own parts.
        #
        # @param window [Window_Base] The window.
        # @param unread [Boolean] Whether no part reads the recording, which then only holds what waits
        #   to be painted; one a part reads already stays read.
        # @return [Boolean] Whether it started recording them.
        def self.watch(window, unread = false)
          bitmap = window.contents
          return false if bitmap.nil? || bitmap.disposed? || window.is_a?(Frame)

          bitmap.instance_variable_set(:@mf_window, window)
          bitmap.instance_variable_set(:@mf_unread, nil) unless unread
          return false if bitmap.instance_variable_get(:@mf_ops)

          bitmap.extend(Recorder) unless bitmap.is_a?(Recorder)
          bitmap.instance_variable_set(:@mf_ops, [])
          bitmap.instance_variable_set(:@mf_unread, unread ? true : nil)
          changed(bitmap)
          true
        end

        # Stops recording the windows made since the scene's start that no contents part follows, as
        # the scene's component shows, and frees what they recorded; a window presize sized that fit
        # did not take is drawn anew at its own size.
        #
        # @param followed [Array<Window_Base>] The windows contents parts follow.
        def self.settle(followed)
          @presized.each { |window| unpresize(window) unless window.disposed? }
          @presized = []
          @settled = Game.current_scene
          made, @made = @made, []
          settle_each(made, followed, :@mf_unrecorded, true)
        end

        # Tells how wide what a window drew reaches: its rightmost text, by the text's own width
        # where it lines up left, picture or fill.
        #
        # @param window [Window_Base] The window.
        # @return [Integer] The width, 0 for nothing drawn.
        def self.drawn_width(window)
          ops(window).map do |op|
            next far_corner(op)[0] unless op[0] == :text

            op[6] == 0 ? op[1] + [op[10], op[3]].min + TRIM_ROOM : op[1] + op[3]
          end.max.to_i
        end

        # Tells how low what a window drew reaches: its lowest text, picture or fill.
        #
        # @param window [Window_Base] The window.
        # @return [Integer] The height, 0 for nothing drawn.
        def self.drawn_height(window)
          ops(window).map { |op| far_corner(op)[1] }.max.to_i
        end

        # Tells where what a window drew starts on its left: its leftmost text's box, picture or fill.
        #
        # @param window [Window_Base] The window.
        # @return [Integer] The left, 0 for nothing drawn.
        def self.drawn_left(window)
          [ops(window).map { |op| origin(op)[0] }.min.to_i, 0].max
        end

        # Tells how low what a window drew reaches, and with inner the windows it holds that show,
        # where they lie, but those a part of their own follows.
        #
        # @param window [Window_Base] The window.
        # @param inner [Boolean] Whether the windows it holds count.
        # @return [Integer] The height in the window's inside, 0 for nothing drawn.
        def self.drawn_bottom(window, inner)
          own = drawn_height(window)
          return own unless inner

          top = GamePanes.screen_place(window)[1] + window.padding
          held = GamePanes.held(window).select { |each| GamePanes.shown?(each) && !GamePanes.followed_by_name?(each) }
          ([own] + held.map { |each| GamePanes.screen_place(each)[1] + each.padding - each.oy - top + drawn_height(each) }).max
        end

        # Tells the room a part that follows a window keeps beside its rows for the scrollbar: for a
        # list the part sizes by rows_shown:, or that has more rows than show.
        #
        # @param window [Window_Base, nil] The window.
        # @param params [Hash] The part's params.
        # @return [Integer] The room, 0 for none.
        def self.bar_room(window, params)
          return 0 if params[:game_windows] || !window.respond_to?(:page_row_max) || !window.respond_to?(:row_max) || window.disposed? || !arrows?(window) || !GamePanes.shown?(window)

          params[:rows_shown] || scrolls?(window) ? BAR_ROOM : 0
        end

        # Tells whether a window has more rows than show, so a part shows its scrollbar; a window
        # that hides its scroll arrows, such as a party of the game's Party Formation of several
        # parties folded to its heading, shows none.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it does.
        def self.scrolls?(window)
          window.respond_to?(:page_row_max) && arrows?(window) && window.row_max > window.page_row_max
        end

        # Tells whether a window shows its scroll arrows, as the game shows them by default.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it does.
        def self.arrows?(window)
          !window.respond_to?(:arrows_visible) || window.arrows_visible ? true : false
        end
        private_class_method :arrows?

        # Tells what was drawn on a window's contents, oldest first.
        #
        # @param window [Window_Base] The window.
        # @return [Array<Array>] The drawings, each its kind first: [:text, x, y, width, height, text,
        #   align, color, size, advance, natural, typed, lefts, parts, followed], natural the text's own
        #   width, typed the frame each letter was typed in while one fades in (see typed), else nil,
        #   lefts where its letters start while they fade (letter_left), parts what is left of a text
        #   erased in part (parts_left), nil for a whole one, and followed the run it goes on from
        #   (FOLLOWED), nil for a text on its own, [:blt, x, y, picture,
        #   part, opacity, copied], [:stretch, box, picture, part, opacity, copied], [:fill, x, y,
        #   width, height, color] or [:gradient, x, y, width, height, color, color, vertical]; copied
        #   tells whether the picture is a copy the drawing keeps. None for a window no part reads.
        def self.ops(window)
          return [] if contents_off?(window)

          bitmap = window.contents
          catch_up(bitmap)
          return [] if bitmap.nil? || bitmap.disposed? || bitmap.instance_variable_get(:@mf_unread)

          bitmap.instance_variable_get(:@mf_ops) || []
        end

        # Tells whether a window drew something or will as the rows that wait are drawn, asked of the rows
        # in sight one by one until one draws.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it does.
        def self.draws?(window)
          return !ops(window).empty? unless !contents_off?(window) && rows_put_off?(window.contents)

          first = window.top_row * window.col_max
          rows_apart(window, first...[first + window.page_item_max + 1, window.item_max].min) { |ops| return true unless ops.empty? }
          false
        end

        # Tells what a window's contents show now, which changes with each drawing on them.
        #
        # @param window [Window_Base] The window.
        # @return [Array] Its contents and their count of changes.
        def self.version(window)
          bitmap = window.contents
          catch_up(bitmap)
          bitmap ? [Pictures.id_of(bitmap), drawn_count(window)] : nil
        end

        # Tells whether the rows of a list wait to be drawn on a picture.
        #
        # @param bitmap [Bitmap, nil] The picture.
        # @return [Boolean] Whether they do.
        def self.rows_put_off?(bitmap)
          return false unless bitmap && bitmap.instance_variable_get(:@mf_refresh) == :waits

          bitmap.instance_variable_get(:@mf_put_off) == :draw_page
        end
        private_class_method :rows_put_off?

        # Tells what a window's contents show now as version does, without drawing what waits.
        #
        # @param window [Window_Base] The window.
        # @return [Array] Its contents and :waits, else what version tells.
        def self.drawn_state(window)
          bitmap = window.contents
          rows_put_off?(bitmap) ? [Pictures.id_of(bitmap), :waits] : version(window)
        end
        private_class_method :drawn_state

        # Tells how often a window drew into its contents; a refresh that waits runs first where the window
        # came in sight, such as by its viewport, which tells nobody, and counts once it ran otherwise.
        #
        # @param window [Window_Base] The window.
        # @return [Integer, nil] The count, nil for a window without contents or before its first drawing.
        def self.drawn_count(window)
          return nil if contents_off?(window)

          catch_up_in_sight(window)
          bitmap = window.contents
          bitmap ? bitmap.instance_variable_get(:@mf_drawn) : nil
        end

        # Records a text, joined to the text before it when the game draws a text letter by letter.
        #
        # @param bitmap [Bitmap] The picture.
        # @param args [Array] The arguments of draw_text: a Rect or x, y, width and height, then the
        #   text and its alignment.
        # @return [Boolean] Whether it waits, see hold.
        def self.text(bitmap, args)
          x, y, width, height = box(args)
          shown, align = args[0].is_a?(::Rect) ? [args[1], args[2]] : [args[4], args[5]]
          shown = shown.to_s
          return false if shown.empty?

          join(bitmap.instance_variable_get(:@mf_ops), bitmap, [x, y, width, height], shown, align.to_i)
          changed(bitmap)
          hold(bitmap, :draw_text, args)
        end

        # Adds a text drawn on a picture to a list of drawings, joined to the text before it where
        # the game draws a text letter by letter: the same row, color and size, each letter where the
        # one before it ends, so it draws as one run, as the canvas draws it (written_end); a text in
        # another color or size that starts where the run before it on its row ends keeps that run,
        # see text_start.
        #
        # @param ops [Array] The drawings, see ops.
        # @param bitmap [Bitmap] The picture, its font as the text draws.
        # @param box [Array<Integer>] The text's x, y, width and height.
        # @param shown [String] The text.
        # @param align [Integer] How it lines up, as Bitmap#draw_text takes it.
        def self.join(ops, bitmap, box, shown, align)
          x, y, width, height = box
          font = bitmap.font
          color = font.color
          color = [color.red.to_i, color.green.to_i, color.blue.to_i, color.alpha.to_i]
          natural = LabelCache.measured(bitmap, shown)
          advance = shown.size <= LETTER ? natural : nil
          last = ops.last
          if advance && align == 0 && last && last[0] == :text && last[9] && !last[13] && last[6] == 0 && last[2] == y && last[4] == height &&
             last[7] == color && last[8] == font.size && last[1] + last[9] == x
            last[5] += shown
            last[3] = x + width - last[1]
            last[9] += advance
            last[10] += advance
          else
            op = [:text, x, y, width, height, shown, align, color, font.size, advance, natural]
            op[FOLLOWED] = last if align == 0 && last && last[0] == :text && last[9] && last[2] == y && last[1] + last[9] == x
            ops << op
          end
        end

        # Tells where a recorded text starts: where the window drew it, but a text that goes on from a
        # run (join) where the canvas ends that run.
        #
        # @remarks The game moves on by its own letter widths, while the canvas draws a run narrower or
        #   wider, so a colored word stood too far from its neighbours or over them.
        # @param op [Array] The drawing, a :text.
        # @param shift [Integer] How far right the window's drawing moves.
        # @yieldparam run [Array] The run the text goes on from.
        # @yieldreturn [Numeric] Where the canvas ends that run, moved by the shift.
        # @return [Numeric] The left, unrounded after a run.
        def self.text_start(op, shift = 0)
          op[FOLLOWED] ? yield(op[FOLLOWED]) : op[1] + shift
        end

        # Notes the letter a window drew last, the last of its last text, as typed in a frame, so it
        # fades in from then over FADE_FRAMES as the window's drawing is drawn (text_cut).
        #
        # @param window [Window_Base] The window.
        # @param frame [Integer] The frame, Key.frame.
        def self.typed(window, frame)
          op = ops(window).last
          return unless op && op[0] == :text

          stamps = op[11] ||= []
          return if stamps.size >= op[5].size

          stamps << nil while stamps.size < op[5].size - 1
          stamps << frame
          window.contents.instance_variable_set(:@mf_fade_end, frame + FADE_FRAMES - 1)
        end

        # Shows every letter a window typed whole at once, such as when the game writes the rest of
        # its page at once.
        #
        # @param window [Window_Base] The window.
        def self.shown_whole(window)
          bitmap = window.contents
          return unless bitmap && !bitmap.disposed? && bitmap.instance_variable_get(:@mf_fade_end)

          ops(window).each { |op| op[11] = op[12] = nil if op[0] == :text }
          bitmap.instance_variable_set(:@mf_fade_end, nil)
          changed(bitmap)
        end

        # Tells the frame while a letter a window typed still fades in, which changes on every frame
        # until the last one is whole, so the parts that follow the window draw it anew.
        #
        # @param window [Window_Base] The window.
        # @return [Integer, nil] The frame, nil while none fades.
        def self.fade_step(window)
          bitmap = window.contents
          ends = bitmap && !bitmap.disposed? ? bitmap.instance_variable_get(:@mf_fade_end) : nil
          ends && Key.frame < ends ? Key.frame : nil
        end

        # Records a picture copied.
        #
        # @param bitmap [Bitmap] The picture drawn on.
        # @param args [Array] The arguments of blt: x, y, the picture, its part and the opacity.
        # @return [Boolean] Whether it waits, see hold.
        def self.copy(bitmap, args)
          source, part = kept(args[2], args[3])
          bitmap.instance_variable_get(:@mf_ops) << [:blt, args[0].to_i, args[1].to_i, source, part, args[4] || 255, !source.equal?(args[2])]
          changed(bitmap)
          hold(bitmap, :blt, args[0, 2] + [source, part] + args[4..-1], draws_same?(bitmap, args[2], source, part, false))
        end

        # Records a picture copied scaled.
        #
        # @param bitmap [Bitmap] The picture drawn on.
        # @param args [Array] The arguments of stretch_blt: the box, the picture, its part and the
        #   opacity.
        # @return [Boolean] Whether it waits, see hold.
        def self.stretch(bitmap, args)
          to = args[0]
          source, part = kept(args[1], args[2])
          bitmap.instance_variable_get(:@mf_ops) << [:stretch, ::Rect.new(to.x, to.y, to.width, to.height), source, part, args[3] || 255, !source.equal?(args[1])]
          changed(bitmap)
          hold(bitmap, :stretch_blt, [to, source, part] + args[3..-1], draws_same?(bitmap, args[1], source, part, true))
        end

        # Keeps the part of a picture a drawing copies: the game's iconset as it is, any other picture
        # as a copy of the part, since the game frees or redraws some right after, such as a face it
        # loads for one drawing.
        #
        # @param source [Bitmap] The picture.
        # @param part [Rect] Its part copied.
        # @return [Array] The picture kept and its part.
        def self.kept(source, part)
          @iconset = ::Cache.system("Iconset") if (@iconset.nil? || @iconset.disposed?) && defined?(::Cache) && ::Cache.respond_to?(:system)
          return [source, ::Rect.new(part.x, part.y, part.width, part.height)] if source.equal?(@iconset) || part.width <= 0 || part.height <= 0

          copy = ::Bitmap.new(part.width, part.height)
          copy.blt(0, 0, source, part)
          [copy, copy.rect]
        end
        private_class_method :kept

        # Tells whether what a drawing keeps of a picture draws the very pixels the picture itself
        # would: the iconset, or a copy as large in whole pixels at the scale it is drawn at.
        #
        # @remarks A copy taken at a scale is enlarged already, so stretching it samples the picture
        #   twice, and a side of no whole pixels rounds elsewhere than where the picture lands.
        # @param bitmap [Bitmap] The picture drawn on.
        # @param source [Bitmap] The picture copied.
        # @param copy [Bitmap] What the drawing keeps.
        # @param part [Rect] Its part copied.
        # @param stretched [Boolean] Whether it is copied scaled.
        # @return [Boolean] Whether it does.
        def self.draws_same?(bitmap, source, copy, part, stretched)
          return source.equal?(@iconset) if source.equal?(copy)
          return true unless bitmap.respond_to?(:mf_scale_value)

          scale = bitmap.mf_scale_value
          return false unless copy.mf_scale_value == scale && whole?(part.width * scale) && whole?(part.height * scale)

          !stretched || (source.mf_scale_value == scale && !source.mf_sharp? && !source.mf_smooth?)
        end
        private_class_method :draws_same?

        # Tells whether a length is whole pixels.
        #
        # @param length [Numeric] The length.
        # @return [Boolean] Whether it is.
        def self.whole?(length)
          (length - length.round).abs < PIXEL_SLACK
        end
        private_class_method :whole?

        # Records a fill or a gradient; a fill without color clears its box.
        #
        # @param bitmap [Bitmap] The picture.
        # @param args [Array] The arguments: a Rect or x, y, width and height, then the colors and for
        #   a gradient whether it runs down.
        # @param kind [Symbol] :fill or :gradient.
        # @return [Boolean] Whether it waits, see hold.
        def self.fill(bitmap, args, kind)
          x, y, width, height = box(args)
          rest = args[0].is_a?(::Rect) ? args[1..-1] : args[4..-1]
          if kind == :fill && rest[0].alpha.to_i == 0
            erase(bitmap, [x, y, width, height], [:fill_rect, args.map { |each| own_value(each) }])
            return false
          end

          bitmap.instance_variable_get(:@mf_ops) << ([kind, x, y, width, height] + rest.map { |each| each.is_a?(::Color) ? each.dup : each })
          changed(bitmap)
          hold(bitmap, kind == :fill ? :fill_rect : :gradient_fill_rect, args)
        end

        # Has the call of the drawing recorded last wait while nobody sees the picture; else paints
        # what waits, so the call draws after it.
        #
        # @param bitmap [Bitmap] The picture.
        # @param name [Symbol] The method called.
        # @param args [Array] Its arguments, a picture as the drawing keeps it.
        # @param same [Boolean] Whether it draws the same later, see draws_same?.
        # @return [Boolean] Whether it waits.
        def self.hold(bitmap, name, args, same = true)
          calls, pixels = bitmap.instance_variable_get(:@mf_waiting) || [[], 0]
          pixels += waiting_pixels(name, args)
          unless same && unseen?(bitmap) && calls.size < MOST_WAITING && pixels <= bitmap.width * bitmap.height
            paint(bitmap)
            return false
          end

          calls << [name, args.map { |each| own_value(each) }, name == :draw_text ? font_state(bitmap) : nil]
          bitmap.instance_variable_set(:@mf_waiting, [calls, pixels])
          @waiting[Pictures.id_of(bitmap)] = true
          true
        end
        private_class_method :hold

        # Copies a value handed to a call that waits, which the game may change before it is painted.
        #
        # @param value [Object] The value.
        # @return [Object] A copy of a box, a color or a text, else the value itself.
        def self.own_value(value)
          case value
          when ::Rect, ::Color, ::String then value.dup
          else value
          end
        end
        private_class_method :own_value

        # Tells the pixels of the picture a call that waits keeps a copy of; the iconset is no copy.
        #
        # @param name [Symbol] The method called.
        # @param args [Array] Its arguments.
        # @return [Integer] The pixels.
        def self.waiting_pixels(name, args)
          picture = name == :blt ? args[2] : (name == :stretch_blt ? args[1] : nil)
          picture.nil? || picture.equal?(@iconset) ? 0 : picture.width * picture.height
        end
        private_class_method :waiting_pixels

        # Tells a picture's font now, the same list again while it stays the same.
        #
        # @param bitmap [Bitmap] The picture.
        # @return [Array] FONT_VALUES, then red, green, blue and alpha of its color and of its outline's.
        def self.font_state(bitmap)
          font = bitmap.font
          color = font.color
          edge = font.out_color
          state = FONT_VALUES.map { |name| font.send(name) }
          state.push(color.red, color.green, color.blue, color.alpha, edge.red, edge.green, edge.blue, edge.alpha)
          kept = bitmap.instance_variable_get(:@mf_font_state)
          kept == state ? kept : bitmap.instance_variable_set(:@mf_font_state, state)
        end
        private_class_method :font_state

        # Sets a font to a state font_state told.
        #
        # @param font [Font] The font.
        # @param state [Array] The state.
        def self.use_state(font, state)
          FONT_SETTERS.each_with_index { |name, index| font.send(name, state[index]) }
          first = FONT_SETTERS.size
          font.color = ::Color.new(*state[first, 4])
          font.out_color = ::Color.new(*state[first + 4, 4])
        end
        private_class_method :use_state

        # Paints what waits on a picture, in the order and in the fonts it was drawn in, and forgets the
        # drawings no part reads.
        #
        # @param bitmap [Bitmap] The picture.
        def self.paint(bitmap)
          ops = bitmap.instance_variable_get(:@mf_ops)
          return unless ops

          paint_calls(bitmap, ops) if bitmap.instance_variable_get(:@mf_waiting)
          return unless bitmap.instance_variable_get(:@mf_unread)

          forget(bitmap, nil)
          bitmap.instance_variable_set(:@mf_ops, nil) unless unseen?(bitmap)
        end

        # Paints the calls that wait on a picture, its font as it was after them.
        #
        # @param bitmap [Bitmap] The picture.
        # @param ops [Array<Array>] Its drawings, which record nothing meanwhile.
        def self.paint_calls(bitmap, ops)
          bitmap.instance_variable_set(:@mf_ops, nil)
          calls, _pixels = bitmap.instance_variable_get(:@mf_waiting)
          none_waits(bitmap)
          before = used = font_state(bitmap)
          calls.each do |name, args, state|
            use_state(bitmap.font, used = state) if state && !state.equal?(used)
            paint_call(bitmap, name, args)
          end
        ensure
          bitmap.instance_variable_set(:@mf_ops, ops)
          use_state(bitmap.font, before) unless used.equal?(before)
        end
        private_class_method :paint_calls

        # Paints one call that waited; one that fails is logged and the others go on.
        #
        # @param bitmap [Bitmap] The picture.
        # @param name [Symbol] The method.
        # @param args [Array] Its arguments.
        def self.paint_call(bitmap, name, args)
          bitmap.__send__(name, *args)
        rescue => e
          log_once([:paint, name, e.class], "painting a #{name} that waited on a #{bitmap.instance_variable_get(:@mf_window).class} FAILED: #{Logging.failure(e)}")
        end
        private_class_method :paint_call

        # Notes that nothing waits on a picture any more.
        #
        # @param bitmap [Bitmap] The picture.
        def self.none_waits(bitmap)
          return unless bitmap.instance_variable_get(:@mf_waiting)

          bitmap.instance_variable_set(:@mf_waiting, nil)
          @waiting.delete(Pictures.id_of(bitmap))
        end
        private_class_method :none_waits

        # Paints what still waits on a window that shows, right before the game puts a picture on the
        # screen, and logs it once per class of window: whatever showed the window should have had it
        # painted, unless its scene is still being made or a refresh waited, whose window its viewport or
        # its opening shows without telling. One out of sight goes on waiting.
        def self.paint_shown
          return if @waiting.empty?

          @waiting.each_key do |id|
            bitmap = UI.living(id, ::Bitmap)
            window = bitmap && !bitmap.disposed? ? bitmap.instance_variable_get(:@mf_window) : nil
            next @waiting.delete(id) if window.nil?
            refresh = bitmap.instance_variable_get(:@mf_refresh) == :waits
            next if window.disposed? || hidden?(window) || window.openness <= 0 || !window.contents.equal?(bitmap) || (refresh && out_of_sight?(window))

            early = window.instance_variable_get(:@mf_unmade)
            made(window)
            next if refresh

            if early
              log_once([:early, window.class], "painted what waited on a #{window.class} before its scene was made, since a picture came on the screen")
            else
              log_once([:shown, window.class], "painted what waited on a #{window.class} only as it came on the screen: nothing asked for it before")
            end
          end
        end

        # Has a copy of a recorded picture record nothing, since it shares the picture's recording.
        #
        # @param copy [Bitmap] The copy.
        # @return [Bitmap] The copy.
        def self.unrecorded(copy)
          copy.instance_variable_set(:@mf_ops, nil)
          copy
        end

        # Erases a box from what a picture recorded, before the picture itself is cleared there, see
        # drop_waiting.
        #
        # @param bitmap [Bitmap] The picture.
        # @param rect [Array<Integer>] The box's x, y, width and height.
        # @param call [Array] What clears it on the picture: the method and its arguments.
        def self.erase(bitmap, rect, call = [:clear_rect, rect])
          drop_waiting(bitmap, rect, call) if bitmap.instance_variable_get(:@mf_waiting)
          forget(bitmap, rect) if bitmap.instance_variable_get(:@mf_ops)
        end

        # Drops the calls that wait wholly inside a box and has the clearing of the box wait behind the
        # others; where it cuts through a picture copied, whose copy forget frees, all are painted first.
        #
        # @remarks A list clears each row before it draws it, a pixel into the texts of the row above.
        # @param bitmap [Bitmap] The picture.
        # @param rect [Array<Integer>] The box's x, y, width and height.
        # @param clearing [Array] What clears it on the picture, see erase.
        def self.drop_waiting(bitmap, rect, clearing)
          hole = [rect[0], rect[1], rect[0] + rect[2], rect[1] + rect[3]]
          before = font_state(bitmap)
          calls, _pixels = bitmap.instance_variable_get(:@mf_waiting)
          held = calls.map { |call| covered(bitmap, call, hole) }
          use_state(bitmap.font, before)
          return paint(bitmap) if held.include?(:cut)

          left = calls.zip(held).reject { |_call, how| how == :whole }.map { |call, _how| call }
          return none_waits(bitmap) if left.empty?

          left << clearing
          bitmap.instance_variable_set(:@mf_waiting, [left, left.inject(0) { |sum, call| sum + waiting_pixels(call[0], call[1]) }])
        end
        private_class_method :drop_waiting

        # Tells how much of what a call that waits draws a cleared box covers.
        #
        # @param bitmap [Bitmap] The picture.
        # @param call [Array] The call: its method, its arguments and a text's font.
        # @param hole [Array<Integer>] The box: its left, top, right and bottom.
        # @return [Symbol] :whole, also of an empty box, :cut for a picture covered in part, else :left.
        def self.covered(bitmap, call, hole)
          name, args = call
          x, y, width, height = name == :blt ? args[0, 2] + [args[3].width, args[3].height] : box(args)
          drawn = inside(bitmap, [x, y, x + width, y + height])
          if empty?(drawn) || within?(drawn, hole)
            return :whole unless name == :draw_text && bitmap.respond_to?(:mf_text_box)

            reached = call[REACH] ||= reach(bitmap, call)
            return empty?(reached) || within?(reached, hole) ? :whole : :left
          end
          touches = hole[0] < drawn[2] && hole[1] < drawn[3] && hole[2] > drawn[0] && hole[3] > drawn[1]
          touches && (name == :blt || name == :stretch_blt) ? :cut : :left
        end
        private_class_method :covered

        # Tells whether a box holds no pixel.
        #
        # @param box [Array<Integer>] The box: its left, top, right and bottom.
        # @return [Boolean] Whether it holds none.
        def self.empty?(box)
          box[0] >= box[2] || box[1] >= box[3]
        end
        private_class_method :empty?

        # Tells whether a box lies whole in another one.
        #
        # @param box [Array<Integer>] The box: its left, top, right and bottom.
        # @param hole [Array<Integer>] The other.
        # @return [Boolean] Whether it does.
        def self.within?(box, hole)
          hole[0] <= box[0] && hole[1] <= box[1] && hole[2] >= box[2] && hole[3] >= box[3]
        end
        private_class_method :within?

        # Tells the part of a box inside a picture.
        #
        # @param bitmap [Bitmap] The picture.
        # @param box [Array<Numeric>] The box: its left, top, right and bottom.
        # @return [Array<Integer>] The part's.
        def self.inside(bitmap, box)
          left, top, right, bottom = box
          [[left.floor, 0].max, [top.floor, 0].max, [right.ceil, bitmap.width].min, [bottom.ceil, bitmap.height].min]
        end
        private_class_method :inside

        # Tells the box of its picture a text that waits draws in, which reaches past the text's own.
        #
        # @param bitmap [Bitmap] The picture, whose font is set to the text's.
        # @param call [Array] The call: its method, its arguments and its font.
        # @return [Array<Integer>] Its left, top, right and bottom, inside the picture.
        def self.reach(bitmap, call)
          use_state(bitmap.font, call[2])
          inside(bitmap, bitmap.mf_text_box(*call[1]))
        end
        private_class_method :reach

        # Forgets what a box erases, or everything: a text by where its letters stand (parts_left),
        # any other drawing once it starts inside the box.
        #
        # @param bitmap [Bitmap] The picture.
        # @param rect [Array<Integer>, nil] The box's x, y, width and height, nil for all.
        def self.forget(bitmap, rect)
          ops = bitmap.instance_variable_get(:@mf_ops)
          none_waits(bitmap) if rect.nil?
          gone = if rect.nil?
                   ops.slice!(0, ops.size)
                 else
                   x, y, width, height = rect
                   inside = ops.select do |op|
                     next erase_text(bitmap, op, [x, y, x + width, y + height]) if op[0] == :text

                     left, top = origin(op)
                     left >= x && top >= y && left < x + width && top < y + height
                   end
                   ops.reject! { |op| inside.any? { |each| each.equal?(op) } }
                   inside
                 end
          gone.each { |op| free(op) }
          changed(bitmap)
        end

        # Erases a box from a recorded text and tells whether nothing of its letters is left; a text
        # erased in part keeps what is left of it and shows it whole at once.
        #
        # @param bitmap [Bitmap] The picture it was drawn on.
        # @param op [Array] The drawing, a :text.
        # @param hole [Array<Integer>] The box erased: its left, top, right and bottom.
        # @return [Boolean] Whether the text is gone.
        def self.erase_text(bitmap, op, hole)
          letters = letters_box(bitmap, op)
          return true if letters[0] >= letters[2] || letters[1] >= letters[3]
          return false if hole[0] >= letters[2] || hole[1] >= letters[3] || hole[2] <= letters[0] || hole[3] <= letters[1]

          left = parts_left(op, letters, hole)
          return true if left.empty?

          op[13] = left
          op[11] = op[12] = nil
          false
        end
        private_class_method :erase_text

        # Tells where the letters of a recorded text can stand on its picture: its own width as it
        # lines up in its box, squeezed into a narrower one, by a line of its font in the middle of
        # the box's height.
        #
        # @param bitmap [Bitmap] The picture.
        # @param op [Array] The drawing, a :text.
        # @return [Array<Integer>] The left, top, right and bottom.
        def self.letters_box(bitmap, op)
          width = [op[10], op[3]].min
          height = [op[8], op[4]].min
          left = op[1] + LabelCache.lead(op[6], op[3], width)
          top = op[2] + (op[4] - height) / 2
          [[left, 0].max, [top, 0].max, [left + width, bitmap.width].min, [top + height, bitmap.height].min]
        end
        private_class_method :letters_box

        # Tells what is left of a recorded text once a box is erased from it. A box that reaches an
        # edge of the letters erases all beyond that edge too, where only their outline stands.
        #
        # @param op [Array] The drawing, a :text.
        # @param letters [Array<Integer>] Where its letters stand, see letters_box.
        # @param hole [Array<Integer>] The box erased: its left, top, right and bottom.
        # @return [Array<Array<Integer>>] The left, top, right and bottom of each part left.
        def self.parts_left(op, letters, hole)
          room = op[4]
          whole = [op[1] - room, op[2] - room, op[1] + op[3] + room, op[2] + op[4] + room]
          x, y = (0..1).map { |side| hole[side] <= letters[side] ? whole[side] : hole[side] }
          right, bottom = (2..3).map { |side| hole[side] >= letters[side] ? whole[side] : hole[side] }
          (op[13] || [whole]).flat_map do |part|
            from, to = [part[1], y].max, [part[3], bottom].min
            next [part] if from >= to || x >= part[2] || right <= part[0]

            [[part[0], part[1], part[2], from], [part[0], from, x, to], [right, from, part[2], to], [part[0], to, part[2], part[3]]].select { |each| each[0] < each[2] && each[1] < each[3] }
          end
        end
        private_class_method :parts_left

        # Frees the copy a drawing kept of a picture.
        #
        # @param op [Array] The drawing.
        def self.free(op)
          picture, copied = case op[0]
                            when :blt then [op[3], op[6]]
                            when :stretch then [op[2], op[5]]
                            end
          picture.dispose if copied && !picture.disposed?
        end
        private_class_method :free

        # Tells the box of a drawing's arguments.
        #
        # @param args [Array] A Rect, or x, y, width and height first.
        # @return [Array<Integer>] x, y, width and height.
        def self.box(args)
          first = args[0]
          return [first.x.to_i, first.y.to_i, first.width.to_i, first.height.to_i] if first.is_a?(::Rect)

          args[0, 4].map { |each| each.to_i }
        end

        # Draws what a window drew on its contents onto a canvas, moved by an offset; a fill or a
        # scaled picture beyond the canvas is left out, a text whose box runs past one of its edges is
        # cut there and a picture copied is cut at every edge, as the window's
        # contents cut them.
        #
        # @param canvas [Canvas] Where it draws.
        # @param window [Window_Base] The window.
        # @param dx [Integer] How far right it moves.
        # @param dy [Integer] How far down.
        # @param floor [Integer, nil] Where the window's drawing ends on the canvas, such as at the
        #   bottom of one window of several drawn one under another; the canvas's bottom by default.
        # @param fills [Boolean] Whether its fills and gradients draw, false for a part with a
        #   background of its own in their place.
        def self.draw(canvas, window, dx, dy, floor = nil, fills = true)
          draw_ops(canvas, ops(window), dx, dy, floor, fills)
        end

        # Draws recorded drawings onto a canvas as draw does, such as a page a window keeps.
        #
        # @param canvas [Canvas] Where it draws.
        # @param drawn [Array<Array>] The drawings, see ops.
        # @param dx [Integer] How far right they move.
        # @param dy [Integer] How far down.
        # @param floor [Integer, nil] Where the drawing ends on the canvas; the canvas's bottom by default.
        # @param fills [Boolean] Whether fills and gradients draw.
        def self.draw_ops(canvas, drawn, dx, dy, floor = nil, fills = true)
          floor ||= canvas.height
          pictures = drawn.select { |op| op[0] == :blt }
          drawn.each do |op|
            next if !fills && FILLS.include?(op[0])
            next copy_cut(canvas, op, dx, dy, floor) if op[0] == :blt
            next text_cut(canvas, op, dx, dy, floor, pictures) if op[0] == :text
            next stretch_cut(canvas, op, dx, dy, floor) if op[0] == :stretch

            left, top = origin(op)
            right, bottom = far_corner(op)
            next if left + dx < 0 || top + dy < 0 || right + dx > canvas.width || bottom + dy > floor

            replay(canvas, op, dx, dy)
          end
        end

        # Tells where a recorded text's box ends: a text lined up left ends before the first ink of the
        # pictures copied inside its box right of its start on its row, squeezed where it needs to.
        #
        # @remarks The game's narrow font alone keeps some names clear of the icons it draws inside
        #   their box, such as the sockets after a catalyst's name of Reinforcement.
        # @param op [Array] The drawing, a :text.
        # @param pictures [Array<Array>] The window's pictures copied, each a :blt.
        # @return [Integer] The box's right on the window's contents.
        def self.text_end(op, pictures)
          right = op[1] + op[3]
          return right unless op[6] == 0

          pictures.each do |picture|
            left = picture[1]
            next unless left > op[1] && left < right && picture[2] < op[2] + op[4] && picture[2] + picture[4].height > op[2]

            ink = first_ink(picture[3], picture[4])
            right = [right, left + ink].min if ink
          end
          right
        end

        # Tells the font size a recorded text draws in within the room it gets: its own wherever the
        # engine's draw_text draws it whole there, squeezed as the game squeezes it, such as Job
        # Change's "Intermediate Jobs"; else the largest it draws whole in, so it is never cut, such
        # as a name text_end shortens or Status's "Attribute Accessory Info".
        #
        # @param op [Array] The drawing, a :text.
        # @param room [Integer] The text's width on the canvas, its box shortened by text_end and cut
        #   at the canvas's right edge.
        # @return [Integer] The font size.
        def self.fitting_size(op, room)
          size = op[8]
          size -= 1 while size > SMALLEST_FONT && !drawn_whole?(op[5], size, room)
          size
        end

        # Tells whether the canvas draws a text whole in a room: unsqueezed where it fits, else as the
        # engine squeezes it into the box draw_text hands it, see engine_whole?.
        #
        # @param text [String] The text.
        # @param size [Integer] The font size.
        # @param room [Integer] The room's width.
        # @return [Boolean] Whether it draws whole.
        def self.drawn_whole?(text, size, room)
          return true if LabelCache.width(text, size) <= room || text.strip.empty?

          key = [text, size, room, Screen::Layer.bitmap_scale(1, 1)]
          return @whole[key] if @whole.key?(key)

          @whole.clear if @whole.size >= WHOLE_KEPT
          @whole[key] = engine_whole?(text, *handed(text, size, room))
        end
        private_class_method :drawn_whole?

        # Tells the box and the font draw_text hands the engine for a text on a picture of the canvas's
        # scale, where the scaled drawing picks them, else the room and the size themselves.
        #
        # @param text [String] The text.
        # @param size [Integer] The font size.
        # @param room [Integer] The room's width.
        # @return [Array<Integer>] The box's width and the font size.
        def self.handed(text, size, room)
          picture = ::Bitmap.new(1, 1).extend(Handing)
          Style.use_font(picture, size, Style::TEXT)
          picture.draw_text(0, 0, room, size, text)
          picture.handed || [room, size]
        ensure
          picture.dispose if picture
        end
        private_class_method :handed

        # Tells whether the engine's draw_text draws a text's letters whole into a box, measured on a
        # picture: lined up right in a box wider by a pixel and the outline's room, a text whose
        # letters it squeezes into the box starts right of where it starts lined up left in the box,
        # while one it cuts starts at the box's left either way.
        #
        # @remarks Measured, since how narrow the engine squeezes the letters before it cuts a text
        #   changes with the font size and with the screen's size: at size 38 to 9 pixels a letter at
        #   640x480 and to 10 at 1280x960.
        # @param text [String] The text.
        # @param box [Integer] The box's width.
        # @param font [Integer] The font size.
        # @return [Boolean] Whether it draws whole.
        def self.engine_whole?(text, box, font)
          wider = box + 1 + (defined?(::Bitmap::MF_TEXT_ROOM) ? ::Bitmap::MF_TEXT_ROOM : 0)
          picture = Screen::Layer.plain { ::Bitmap.new(wider, font) }
          Style.use_font(picture, font, Style::TEXT)
          ink_start(picture, text, box, 0) < ink_start(picture, text, wider, 2)
        ensure
          picture.dispose if picture
        end
        private_class_method :engine_whole?

        # Draws a text into a box at the left of a cleared picture and tells its first column with ink.
        #
        # @param picture [Bitmap] The picture, its font set.
        # @param text [String] The text.
        # @param box [Integer] The box's width.
        # @param align [Integer] How it lines up, as Bitmap#draw_text takes it.
        # @return [Integer] The column, the picture's width without ink.
        def self.ink_start(picture, text, box, align)
          picture.clear
          picture.draw_text(0, 0, box, picture.height, text, align)
          (0...picture.width).find { |x| (0...picture.height).any? { |y| picture.get_pixel(x, y).alpha > 0 } } || picture.width
        end
        private_class_method :ink_start

        # Tells the first column of a copied picture's part that holds ink, kept for the iconset's
        # icons.
        #
        # @param picture [Bitmap] The picture.
        # @param part [Rect] Its part copied.
        # @return [Integer, nil] The column from the part's left, 0 where the picture's pixels cannot
        #   be read, nil for a part without ink.
        def self.first_ink(picture, part)
          return nil if picture.disposed?
          return 0 unless picture.respond_to?(:get_pixel)

          place = [part.x, part.y, part.width, part.height]
          icon = picture.equal?(@iconset)
          return @inks[place] if icon && @inks.key?(place)

          ink = (0...part.width).find { |x| (0...part.height).any? { |y| picture.get_pixel(part.x + x, part.y + y).alpha > 0 } }
          @inks[place] = ink if icon
          ink
        end
        private_class_method :first_ink

        # Draws a recorded text onto a canvas in its fitting_size, cut at its right edge, at its left
        # edge where it starts further left than EDGE_ROOM, and at the window's floor, its letters
        # still fading in see-through (fading_cut) and a text erased in part drawn part by part
        # (erased_cut); a text wholly outside is left out.
        #
        # @param canvas [Canvas] Where it draws.
        # @param op [Array] The drawing, a :text.
        # @param dx [Integer] How far right it moves.
        # @param dy [Integer] How far down.
        # @param floor [Integer] Where the window's drawing ends on the canvas.
        # @param pictures [Array<Array>] The window's pictures copied, see text_end.
        def self.text_cut(canvas, op, dx, dy, floor, pictures)
          left, width, size = text_room(canvas, op, dx, pictures)
          top = op[2] + dy
          return if width <= 0 || top >= floor || top + op[4] <= 0

          look = { :color => ::Color.new(*op[7]), :size => size, :align => op[6], :rows => [0, floor], :span => left < -EDGE_ROOM ? [0, left + width] : nil }
          return erased_cut(canvas, op, left, top, width, look, dy) if op[13]

          first = fading_from(op)
          return canvas.text(left, top, width, op[4], op[5], look) unless first

          fading_cut(canvas, op, left, top, width, look, first)
        end
        private_class_method :text_cut

        # Draws what is left of a recorded text erased in part, each part in its own columns and rows of
        # the one text, so no letter moves.
        #
        # @param canvas [Canvas] Where it draws.
        # @param op [Array] The drawing, a :text with parts left (see parts_left).
        # @param left [Integer] The text's box's left on the canvas.
        # @param top [Integer] Its top.
        # @param width [Integer] Its width.
        # @param look [Hash] The options of Canvas#text it draws with, whose :span and :rows cut it.
        # @param dy [Integer] How far down it moves.
        def self.erased_cut(canvas, op, left, top, width, look, dy)
          dx = left - op[1]
          columns = look[:span]
          first, floor = look[:rows]
          op[13].each do |part|
            from, to = part[0] + dx, part[2] + dx
            from, to = [from, columns[0]].max, [to, columns[1]].min if columns
            rows = [[part[1] + dy, first].max, [part[3] + dy, floor].min]
            canvas.text(left, top, width, op[4], op[5], look.merge(:span => [from, to], :rows => rows)) if from < to && rows[0] < rows[1]
          end
        end
        private_class_method :erased_cut

        # Draws a recorded text whose last letters fade in: the text up to the first of them whole,
        # then each of them as opaque as its age makes it (letter_opacity), each in its own columns of
        # the one text, so a letter never moves as it turns whole.
        #
        # @remarks One picture of the text, copied part by part at each opacity, so typing draws no
        #   picture per letter and opacity.
        # @param canvas [Canvas] Where it draws.
        # @param op [Array] The drawing, a :text with letters typed (see typed).
        # @param left [Integer] The text's box's left on the canvas.
        # @param top [Integer] Its top.
        # @param width [Integer] Its width.
        # @param look [Hash] The options of Canvas#text it draws with, whose :span and :alpha it sets.
        # @param first [Integer] The first letter that fades, see fading_from.
        def self.fading_cut(canvas, op, left, top, width, look, first)
          # Past the box by a line's height on either side, where no outline of a letter reaches.
          bounds = look[:span] || [left - op[4], left + width + op[4]]
          size = look[:size]
          now = Key.frame
          count = op[5].size
          start = first == 0 ? bounds[0] : left + letter_left(canvas, op, first, size)
          span = look[:span] = [bounds[0], start]
          canvas.text(left, top, width, op[4], op[5], look) if first > 0
          (first...count).each do |place|
            stop = place == count - 1 ? bounds[1] : left + letter_left(canvas, op, place + 1, size)
            span[0] = start
            span[1] = stop
            look[:alpha] = letter_opacity(op[11][place], now)
            canvas.text(left, top, width, op[4], op[5], look)
            start = stop
          end
        end
        private_class_method :fading_cut

        # Tells the first letter of a recorded text that still fades in; a text whose letters are all
        # whole forgets the frames they were typed in.
        #
        # @param op [Array] The drawing, a :text.
        # @return [Integer, nil] The letter's place in the text, nil while none fades.
        def self.fading_from(op)
          stamps = op[11]
          return nil unless stamps

          now = Key.frame
          index = stamps.size
          index -= 1 while index > 0 && stamps[index - 1] && now - stamps[index - 1] < FADE_FRAMES - 1
          return index if index < stamps.size

          op[11] = op[12] = nil
        end
        private_class_method :fading_from

        # Tells how opaque a typed letter draws: from a share of FADE_FRAMES on the frame it was typed
        # in to whole FADE_FRAMES - 1 frames later.
        #
        # @param stamp [Integer, nil] The frame it was typed in, nil for a letter shown at once.
        # @param now [Integer] The frame now.
        # @return [Integer] The opacity, 0 to 255.
        def self.letter_opacity(stamp, now)
          return Motion::OPAQUE unless stamp

          [(now - stamp + 1) * Motion::OPAQUE / FADE_FRAMES, Motion::OPAQUE].min
        end
        private_class_method :letter_opacity

        # Tells where a letter of a recorded text starts from the text's left, as the canvas draws the
        # text at its scale, kept with the text while its letters fade.
        #
        # @param canvas [Canvas] Where it draws.
        # @param op [Array] The drawing, a :text.
        # @param index [Integer] The letter's place in the text.
        # @param size [Integer] The font size it draws in.
        # @return [Numeric] The pixels, unrounded.
        def self.letter_left(canvas, op, index, size)
          lefts = op[12]
          lefts = op[12] = [size] unless lefts && lefts[0] == size
          lefts[index + 1] ||= canvas.letter_left(op[5][0, index], size)
        end
        private_class_method :letter_left

        # Tells the box a recorded text draws into on a canvas and the font size it draws in there,
        # as text_cut draws it; the box of a text that goes on from a run moves with the text's start
        # (text_start), while pictures inside it keep their place.
        #
        # @param canvas [Canvas] Where it draws.
        # @param op [Array] The drawing, a :text.
        # @param dx [Integer] How far right it moves.
        # @param pictures [Array<Array>] The window's pictures copied, see text_end.
        # @return [Array<Numeric>] The box's left, its width in whole pixels, not above 0 for a text
        #   left out, and the font size, see fitting_size.
        def self.text_room(canvas, op, dx, pictures)
          left = text_start(op, dx) { |run| shown_span(canvas, run, dx, pictures)[0, 2].inject(:+) }
          ends = text_end(op, pictures)
          ends += left - dx - op[1] if ends == op[1] + op[3]
          right = [ends + dx, canvas.width].min
          return [left, 0, op[8]] if right <= 0 || left >= right

          width = (right - left).round
          [left, width, fitting_size(op, width)]
        end

        # Tells where a recorded text shows on a canvas: in the box and font size text_room tells,
        # lined up as the canvas lines it up (Canvas#text_span).
        #
        # @param canvas [Canvas] Where it draws.
        # @param op [Array] The drawing, a :text.
        # @param dx [Integer] How far right it moves.
        # @param pictures [Array<Array>] The window's pictures copied, see text_end.
        # @return [Array<Numeric>] Its left and its width, unrounded, and its font size, nil for a text
        #   left out.
        def self.shown_span(canvas, op, dx, pictures)
          left, width, size = text_room(canvas, op, dx, pictures)
          width > 0 ? canvas.text_span(left, width, op[5], :size => size, :align => op[6]) + [size] : [left, 0, nil]
        end
        private_class_method :shown_span

        # Tells where a recorded text, such as a value of a game list's row, draws on a canvas
        # (shown_span), to the whole pixels around it.
        #
        # @param canvas [Canvas] Where it draws.
        # @param window [Window_Base] The window that drew it.
        # @param op [Array] The drawing, a :text, such as one value_of tells.
        # @param dx [Integer] How far right the window's drawing moves.
        # @return [Array<Integer>, nil] The value's left, its width and its font size; nil for a value
        #   left out.
        def self.value_span(canvas, window, op, dx)
          start, shown, size = shown_span(canvas, op, dx, ops(window).select { |each| each[0] == :blt })
          size && [start.floor, (start + shown).ceil - start.floor, size]
        end

        # Copies a recorded picture onto a canvas, cut at the canvas's edges, such as the face or the
        # state icons of a party row the window draws shorter than they are.
        #
        # @param canvas [Canvas] Where it draws.
        # @param op [Array] The drawing, a :blt.
        # @param dx [Integer] How far right it moves.
        # @param dy [Integer] How far down.
        # @param floor [Integer] Where the window's drawing ends on the canvas.
        def self.copy_cut(canvas, op, dx, dy, floor)
          x = op[1] + dx
          y = op[2] + dy
          part = op[4]
          skip_x = [-x, 0].max
          skip_y = [-y, 0].max
          width = [part.width, canvas.width - x].min - skip_x
          height = [part.height, floor - y].min - skip_y
          return if width <= 0 || height <= 0
          return replay(canvas, op, dx, dy) if skip_x == 0 && skip_y == 0 && width == part.width && height == part.height

          canvas.blt(x + skip_x, y + skip_y, op[3], ::Rect.new(part.x + skip_x, part.y + skip_y, width, height), op[5]) unless op[3].disposed?
        end
        private_class_method :copy_cut

        # Copies a recorded picture scaled onto a canvas, cut at the canvas's edges and at the
        # window's floor as the window's contents cut it, such as a monster's art on the Library's
        # page that stands past the page's edges.
        #
        # @param canvas [Canvas] Where it draws.
        # @param op [Array] The drawing, a :stretch.
        # @param dx [Integer] How far right it moves.
        # @param dy [Integer] How far down.
        # @param floor [Integer] Where the window's drawing ends on the canvas.
        def self.stretch_cut(canvas, op, dx, dy, floor)
          box = op[1]
          part = op[3]
          return if op[2].disposed? || box.width <= 0 || box.height <= 0

          left = [box.x + dx, 0].max
          top = [box.y + dy, 0].max
          right = [box.x + dx + box.width, canvas.width].min
          bottom = [box.y + dy + box.height, floor].min
          return if right <= left || bottom <= top

          across = part.width.to_f / box.width
          down = part.height.to_f / box.height
          cut = ::Rect.new(part.x + ((left - box.x - dx) * across).round, part.y + ((top - box.y - dy) * down).round,
                           ((right - left) * across).round, ((bottom - top) * down).round)
          canvas.picture(op[2], left, top, right - left, bottom - top, cut, op[4])
        end
        private_class_method :stretch_cut

        # Draws one recorded drawing onto a canvas.
        #
        # @param canvas [Canvas] Where it draws.
        # @param op [Array] The drawing, see ops.
        # @param dx [Integer] How far right it moves.
        # @param dy [Integer] How far down.
        def self.replay(canvas, op, dx, dy)
          case op[0]
          when :text
            canvas.text(op[1] + dx, op[2] + dy, op[3], op[4], op[5], :color => ::Color.new(*op[7]), :size => op[8], :align => op[6])
          when :blt
            canvas.blt(op[1] + dx, op[2] + dy, op[3], op[4], op[5]) unless op[3].disposed?
          when :stretch
            canvas.picture(op[2], op[1].x + dx, op[1].y + dy, op[1].width, op[1].height, op[3], op[4]) unless op[2].disposed?
          when :fill
            canvas.fill(op[1] + dx, op[2] + dy, op[3], op[4], op[5])
          when :gradient
            canvas.gradient_box(op[1] + dx, op[2] + dy, op[3], op[4], op[5], op[6], op[7])
          end
        end

        # Tells where a drawing starts.
        #
        # @param op [Array] The drawing.
        # @return [Array<Integer>] Its left and its top.
        def self.origin(op)
          op[0] == :stretch ? [op[1].x, op[1].y] : [op[1], op[2]]
        end
        private_class_method :origin

        # Tells where a drawing ends: its right and its bottom.
        #
        # @param op [Array] The drawing.
        # @return [Array<Integer>] Its right and its bottom.
        def self.far_corner(op)
          case op[0]
          when :blt then [op[1] + op[4].width, op[2] + op[4].height]
          when :stretch then [op[1].x + op[1].width, op[1].y + op[1].height]
          else [op[1] + op[3], op[2] + op[4]]
          end
        end
        private_class_method :far_corner

        # Tells the step of what of a window's drawing moves by itself: the frame while a letter fades
        # in, else the frame of its pause sign.
        #
        # @param window [Window_Base] The window.
        # @return [Integer, nil] The step, nil while nothing moves.
        def self.moving_step(window)
          fade_step(window) || pause_step(window)
        end

        # Tells the frame of a window's pause sign that shows now, which steps on every PAUSE_STEP
        # frames while the window waits once the last letter it typed is whole (fade_step).
        #
        # @param window [Window_Base] The window.
        # @return [Integer, nil] The frame's place in PAUSE_FRAMES, nil while it does not wait or a
        #   letter still fades in.
        def self.pause_step(window)
          return nil unless window.respond_to?(:pause) && window.pause && !fade_step(window)

          (Key.frame.to_i / PAUSE_STEP) % PAUSE_FRAMES.size
        end

        # Tells where the text a window wrote ends on a canvas: right of its last text as the canvas
        # draws it (value_span), or of its last icon, and the row it stands on.
        #
        # @remarks The game moves on by the engine's widths at its font size, which run wider or
        #   narrower than the canvas draws the text at its scale.
        # @param canvas [Canvas] Where it draws.
        # @param window [Window_Base] The window.
        # @param dx [Integer] How far right the window's drawing moves.
        # @return [Array<Integer>, nil] [x on the canvas, the row's top on the window's contents, its
        #   height], nil for a window that wrote nothing or whose last text is left out.
        def self.written_end(canvas, window, dx)
          ops(window).reverse_each do |op|
            if op[0] == :text
              span = value_span(canvas, window, op, dx)
              return span && [span[0] + span[1], op[2], op[4]]
            end
            return [op[1] + dx + op[4].width, op[2], op[4].height] if op[0] == :blt
          end
          nil
        end

        # Tells whether a window without rows shows the engine's down arrow: it is open whole, shows
        # its arrows and its contents reach below its inside, as the casino's result line keeps them
        # a pixel taller for the arrow that says it waits.
        #
        # @param window [Window_Base] The window.
        # @param shown [Integer, nil] The height of the part that draws it, nil for the window's inside.
        # @return [Boolean] Whether it does.
        def self.more_below?(window, shown = nil)
          contents = window.contents
          return false if window.respond_to?(:page_row_max) || !arrows?(window) || window.openness < 255 || contents.nil? || contents.disposed?

          contents.height - window.oy > (shown || window.height - window.padding - bottom_padding(window))
        end

        # Keeps what a window drew as a page of another window, such as each page of the novel's
        # message in its backlog, its copied pictures copied again, so the page stays after the
        # window draws its next one.
        #
        # @param holder [Window_Base] The window that keeps the pages.
        # @param window [Window_Base] The window whose drawing is kept.
        def self.keep_page(holder, window)
          contents = window.contents
          drawn = ops(window)
          last = window.instance_variable_get(:@mf_last_page)
          page, height = drawn.empty? && last ? last : [drawn, contents && !contents.disposed? ? contents.height : 0]
          pages_of(holder) << [page.map { |op| own_copy(op) }, height]
        end

        # Keeps what a window shows before the game makes its contents anew for the next text, such
        # as the message before each of its texts, so keep_page takes that page once the window's
        # contents are blank.
        #
        # @param window [Window_Base] The window.
        def self.keep_last(window)
          drawn = ops(window)
          return if drawn.empty?

          drop_last(window)
          window.instance_variable_set(:@mf_last_page, [drawn.map { |op| own_copy(op) }, window.contents.height])
        end

        # Lets go of the page keep_last kept of a window.
        #
        # @param window [Window_Base] The window.
        def self.drop_last(window)
          last = window.instance_variable_get(:@mf_last_page)
          return unless last

          last[0].each { |op| free(op) }
          window.instance_variable_set(:@mf_last_page, nil)
        end

        # Lets go of the oldest page a window keeps, as the game drops it.
        #
        # @param holder [Window_Base] The window that keeps the pages.
        def self.drop_page(holder)
          page = pages_of(holder).shift
          page[0].each { |op| free(op) } if page
        end

        # Lets go of every page a window keeps, as it is disposed.
        #
        # @param holder [Window_Base] The window that keeps the pages.
        # @return [Integer] How many it kept.
        def self.drop_pages(holder)
          pages = pages_of(holder)
          count = pages.size
          pages.each { |page| page[0].each { |op| free(op) } }
          pages.clear
          count
        end

        # Tells the pages a window keeps, oldest first.
        #
        # @param holder [Window_Base] The window that keeps the pages.
        # @return [Array<Array>] Each [its drawings, see ops, the page's height].
        def self.pages_of(holder)
          holder.instance_variable_get(:@mf_pages) || holder.instance_variable_set(:@mf_pages, [])
        end

        # Copies a drawing for a page: a picture it copied is copied again, which the page frees.
        #
        # @param op [Array] The drawing, see ops.
        # @return [Array] The copy.
        def self.own_copy(op)
          case op[0]
          when :blt then op[6] ? [:blt, op[1], op[2]] + kept(op[3], op[4]) + [op[5], true] : op.dup
          when :stretch then op[5] ? [:stretch, op[1]] + kept(op[2], op[3]) + [op[4], true] : op.dup
          else op.dup
          end
        end
        private_class_method :own_copy

        # Counts a change of a picture's drawings, which has the parts that follow its window draw anew;
        # not of one no part reads.
        #
        # @param bitmap [Bitmap] The picture.
        def self.changed(bitmap)
          return if bitmap.instance_variable_get(:@mf_unread)

          bitmap.instance_variable_set(:@mf_drawn, bitmap.instance_variable_get(:@mf_drawn).to_i + 1)
        end
        private_class_method :changed

        # Sizes a game window to the part that follows it, as the part's width:, height:, trim: and
        # rows_shown: ask, and draws it anew: its rows, pages, scroll and help then match what the
        # part shows; a width: asked leaves the room for the scrollbar beside the window.
        #
        # @remarks rows_shown: leaves a window alone that already pages by that many rows, since a
        #   window whose rows grow with its height, such as the game's party list, would else never
        #   settle.
        # @param window [Window_Base] The window.
        # @param width [Integer, nil] The part's width, nil to keep the window's.
        # @param height [Integer, nil] The part's height, nil to keep the window's or size it by rows.
        # @param rows [Integer, nil] The rows the part shows, nil to keep the window's height.
        # @param trim [Boolean] Whether the window narrows to what it draws, once it drew.
        # @param room [Integer] The room the part keeps beside the window for its scrollbar.
        def self.fit(window, width, height, rows, trim, room = 0)
          return unless window.is_a?(::Window_Base) && !window.disposed?
          return give_back(window) unless GamePanes.shown?(window)

          # The game's code reads Graphics in the UI's space as the UI's screen, so a window that
          # centres itself as it draws, such as the Shop's "Who will equip this?", moved off the middle.
          Screen::Layer.in_space_of(window) { LookOnly.as_scene { resize(window, width, height, rows, trim, room) } }
        end

        # Sizes a window for fit, in its own space, and notes how far its refresh moved it.
        #
        # @param window [Window_Base] The window, shown.
        # @param width [Integer, nil] The part's width, nil to keep the window's.
        # @param height [Integer, nil] The part's height, nil to keep the window's or size it by rows.
        # @param rows [Integer, nil] The rows the part shows, nil to keep the window's height.
        # @param trim [Boolean] Whether the window narrows to what it draws, once it drew.
        # @param room [Integer] The room the part keeps beside the window for its scrollbar.
        def self.resize(window, width, height, rows, trim, room)
          draw_rows_out_of_sight(window) if trim
          drawn = trim ? drawn_width(window) : 0
          width -= room if width && drawn == 0
          width = drawn if drawn > 0
          wanted_width = width ? width + 2 * window.padding : window.width
          bottom = bottom_padding(window)
          wanted_height = if height
                            outer_height(window, height)
                          elsif rows && window.respond_to?(:page_row_max) && window.page_row_max != rows
                            outer_height(window, rows * window.item_height)
                          else
                            window.height
                          end
          drawn_fitted = drawn_at?(window, wanted_width, wanted_height)
          return if [window.width, window.height] == [wanted_width, wanted_height]

          log("#{window.class} sized to #{wanted_width}x#{wanted_height} for the part that draws it, from #{window.width}x#{window.height}" \
              "#{drawn_fitted ? ', as the game drew it at that size' : ''}")
          size = [window.width, window.height]
          fitted = window.instance_variable_get(:@mf_fitted) == size
          shift = fitted && window.instance_variable_get(:@mf_fit_shift) || [0, 0]
          before = GamePanes.screen_place(window)
          window.instance_variable_set(:@mf_game_size, size) unless fitted
          note_fitted(window, window.instance_variable_get(:@mf_game_size), [wanted_width, wanted_height]) unless trim
          inside = [window.width - 2 * window.padding, window.height - window.padding - bottom]
          window.width = wanted_width
          window.height = wanted_height
          window.instance_variable_set(:@mf_fitted, [wanted_width, wanted_height])
          window.refresh if window.respond_to?(:refresh) && !drawn_fitted
          # A window that sizes itself as it draws, such as Scene Recollection's box at half the
          # screen's width, would else never settle at the part's size.
          window.width = wanted_width if width && window.width != wanted_width
          window.height = wanted_height if wanted_height != size[1] && window.height != wanted_height
          renew_contents(window, inside, bottom) unless trim
          # A list whose rows grow with its height kept its scroll in rows of the old height, which
          # would show a strip of the row above its first.
          window.top_row = window.top_row if window.respond_to?(:top_row=) && window.respond_to?(:top_row)
          window.update_cursor if window.respond_to?(:update_cursor)
          # A help that tells the window's pages, such as Scene Recollection's page line, would else
          # count the rows of the old height until the cursor moves.
          window.call_update_help if window.respond_to?(:call_update_help)
          after = GamePanes.screen_place(window)
          window.instance_variable_set(:@mf_fit_shift, [shift[0] + after[0] - before[0], shift[1] + after[1] - before[1]])
        end
        private_class_method :resize

        # Tells whether the game drew a window presize sized at a size as it was made and has drawn
        # nothing on it since; else draws a window presize sized anew at its own size.
        #
        # @param window [Window_Base] The window.
        # @param width [Integer] The width fit gives it.
        # @param height [Integer] The height fit gives it.
        # @return [Boolean] Whether it drew it so.
        def self.drawn_at?(window, width, height)
          drawn = window.instance_variable_get(:@mf_drawn_fitted)
          return false unless drawn || window.instance_variable_get(:@mf_presized)

          if drawn && drawn[0] == width && drawn[1] == height && drawn[2] == drawn_state(window)
            window.instance_variable_set(:@mf_drawn_fitted, nil)
            return true
          end

          unpresize(window)
          false
        end
        private_class_method :drawn_at?

        # Gives a hidden window the size the game gave it back, and its place where fit's refresh
        # moved it, unless the game sized it since, and sizes it to its part again once it shows.
        #
        # @remarks The game may reckon with a hidden window's size, as the Gem screen moves its sockets
        #   by the height of its list of gems before it shows the list; at a bigger screen the list
        #   sized to its part would make it move them by less than two sockets.
        # @param window [Window_Base] The window.
        def self.give_back(window)
          size = window.instance_variable_get(:@mf_game_size)
          return unless size && window.instance_variable_get(:@mf_fitted) == [window.width, window.height] && size != [window.width, window.height]

          shift = window.instance_variable_get(:@mf_fit_shift)
          window.width, window.height = size
          window.move(window.x - shift[0], window.y - shift[1], *size) if shift && shift != [0, 0]
          window.instance_variable_set(:@mf_fitted, nil)
          log("#{window.class} hidden, so it has the game's size #{size[0]}x#{size[1]} again")
        end
        private_class_method :give_back

        # Tells the size the game gave a window: the one before fit sized it for its part, unless the
        # game sized it since.
        #
        # @param window [Window_Base] The window.
        # @return [Array<Integer>] Its width and height.
        def self.game_size(window)
          size = [window.width, window.height]
          window.instance_variable_get(:@mf_fitted) == size && window.instance_variable_get(:@mf_game_size) || size
        end

        # Tells where the game put a window on its screen: where it lies, less how far its refresh
        # moved it as fit sized it for its part, unless the game sized it since.
        #
        # @remarks A window that centres itself for its height, such as the Shop's "Who will equip
        #   this?", lay off the middle at the size the game gave it, and so lay off the middle of
        #   the screen frame.
        # @param window [Window_Base] The window.
        # @return [Array<Integer>] Its left and its top.
        def self.game_place(window)
          place = GamePanes.screen_place(window)
          shift = window.instance_variable_get(:@mf_fitted) == [window.width, window.height] && window.instance_variable_get(:@mf_fit_shift)
          shift ? [place[0] - shift[0], place[1] - shift[1]] : place
        end

        # Tells the bottom padding a window's height is sized by: a list's top padding, as a list
        # works its bottom padding out of its height and sizing by that would chase it; else its own.
        #
        # @param window [Window_Base] The window.
        # @return [Integer] The padding.
        def self.settled_bottom(window)
          window.respond_to?(:update_padding_bottom, true) ? window.padding : bottom_padding(window)
        end

        # Tells the height of a window whose inside has a height: that, its top padding and the
        # bottom padding its height is sized by.
        #
        # @param window [Window_Base] The window.
        # @param inside [Integer] The height of its inside.
        # @return [Integer] The window's height.
        def self.outer_height(window, inside)
          inside + window.padding + settled_bottom(window)
        end

        # Tells a window's bottom padding: a list's own, else its padding.
        #
        # @param window [Window_Base] The window.
        # @return [Integer] The padding.
        def self.bottom_padding(window)
          window.respond_to?(:padding_bottom) ? window.padding_bottom : window.padding
        end

        # Tells how far a window another window holds draws from the other's inside, its scroll
        # counted.
        #
        # @param main [Window_Base] The window that holds it.
        # @param window [Window_Base] The window it holds.
        # @return [Array<Integer>] How far right and down its contents start.
        def self.held_offset(main, window)
          left, top = GamePanes.screen_place(main)
          x, y = GamePanes.screen_place(window)
          [x + window.padding - window.ox - left - main.padding, y + window.padding - window.oy - top - main.padding]
        end

        # Tells where a window's list shows its rows: how far below the window's inside they start,
        # as under the title of a box, and the height of a row; the window itself where it is a list,
        # else the list it holds.
        #
        # @param window [Window_Base] The window.
        # @return [Array<Integer>, nil] [the pixels above the rows, a row's height], nil for a window
        #   without a list.
        def self.rows_of(window)
          list = window.is_a?(::Window_Selectable) ? window : GamePanes.held(window).find { |each| each.is_a?(::Window_Selectable) }
          return nil unless list

          [held_offset(window, list)[1] + list.oy, list.item_height]
        end

        # Measures how a game list window draws its rows, for a list that draws its rows the same
        # (List's :game_rows): its row height, its cursor box, the left of its rows' names and of
        # their values, the names' font size and the width of its rows, from its first rows drawn on a
        # spare picture.
        #
        # @remarks A window may clear its rows for a while, such as the translation's Config rows
        #   under a tab of the framework, so the last layout measured of its class stays.
        # @param window [Window_Selectable] The window.
        # @return [Hash, nil] {:height, :box => [x, width], :text, :value, :font, :width}; the last of its
        #   class while it has no rows; nil before any was measured.
        def self.row_layout(window)
          @row_layouts ||= {}
          klass = window.class
          return @row_layouts[klass] unless window.respond_to?(:draw_item) && window.item_max > 0

          lefts = drawn_lefts(window).reject { |each| each.empty? }
          return @row_layouts[klass] if lefts.empty?

          box = window.item_rect(0)
          names = lefts.map { |each| each[0] }
          values = lefts.map { |each| each[1..-1].map { |text| text[0] } }.flatten
          @row_layouts[klass] = { :height => box.height, :box => [box.x, box.width], :text => names.map { |each| each[0] }.min,
                                  :value => values.min || box.x + box.width, :font => names[0][1], :width => window.contents.width }
        end

        # Finds the drawing of a row's value of a game list: the first text right of its name.
        #
        # @param window [Window_Selectable] The list.
        # @param index [Integer] The row.
        # @return [Array, nil] The drawing, a :text, see ops; nil for a row that drew no value.
        def self.value_of(window, index)
          rect = window.item_rect(index)
          texts = ops(window).select { |op| op[0] == :text && op[2] >= rect.y && op[2] < rect.y + rect.height }
          texts.sort_by { |each| each[1] }[1]
        end

        # Has a game list draw its first rows on a spare picture and tells where their texts start.
        #
        # @param window [Window_Selectable] The list.
        # @return [Array<Array<Array<Integer>>>] Of each row its texts' left and font size, leftmost first.
        def self.drawn_lefts(window)
          rows_apart(window, 0...[window.item_max, LAYOUT_ROWS].min) do |ops|
            ops.select { |op| op[0] == :text }.map { |op| [op[1], op[8]] }.sort
          end
        end
        private_class_method :drawn_lefts

        # Has a game list draw rows on a spare picture nothing is painted on, a line high.
        #
        # @remarks The window's own contents stay untouched, since a part that follows the window
        #   replays what they record.
        # @param window [Window_Selectable] The list.
        # @param rows [Enumerable<Integer>] The rows.
        # @yieldparam ops [Array<Array>] What a row drew, see ops.
        # @return [Array] What the block answers for each row, none for a window without contents.
        def self.rows_apart(window, rows)
          shown = window.contents
          return [] unless shown && !shown.disposed?

          # Recorder's font would have the rows that wait drawn.
          font = ::Bitmap.instance_method(:font).bind(shown).call
          @probe = probe = ::Bitmap.new([shown.width, 1].max, [window.item_height, 1].max)
          probe.extend(Recorder)
          probe.instance_variable_set(:@mf_ops, [])
          window.define_singleton_method(:contents) { probe }
          rows.map do |index|
            probe.font.size = font.size
            window.send(:draw_item, index)
            told = yield(probe.instance_variable_get(:@mf_ops))
            forget(probe, nil)
            told
          end
        ensure
          window.singleton_class.send(:remove_method, :contents) if window.singleton_methods.include?(:contents)
          @probe = nil
          probe.dispose if probe && !probe.disposed?
        end
        private_class_method :rows_apart

        # Gives a window new contents of its new size and draws it again where its refresh kept the
        # contents of its old inside, such as a window that only clears and draws in refresh; one without
        # a refresh, such as State Info's text, keeps them, as nothing would draw it again.
        #
        # @remarks A window drawing at its contents' right or bottom, such as a page number in its
        #   corner, would else draw outside the part, as far right as the game's screen is wide.
        # @param window [Window_Base] The window, sized anew.
        # @param inside [Array<Integer>] Its inside's width and height before.
        # @param bottom [Integer] Its padding at the bottom.
        def self.renew_contents(window, inside, bottom)
          contents = window.contents
          return unless contents && !contents.disposed? && window.respond_to?(:create_contents, true) && window.respond_to?(:refresh)

          now = [window.width - 2 * window.padding, window.height - window.padding - bottom]
          stale = [contents.width, contents.height].each_with_index.any? { |size, axis| size == inside[axis] && size != now[axis] }
          return unless stale

          window.send(:create_contents)
          window.refresh
        end
        private_class_method :renew_contents

        # Draws the rows of a list the game has not drawn yet, so what the list draws reaches as far
        # as it ever will.
        #
        # @remarks Paradox draws a list's rows only as they scroll into sight, marking them in @draw,
        #   so a window narrowed to the rows drawn so far grew as the player scrolled down.
        # @param window [Window_Base] The window.
        def self.draw_rows_out_of_sight(window)
          drawn = window.instance_variable_get(:@draw)
          return unless drawn.is_a?(Array) && window.respond_to?(:item_max)

          (0...window.item_max).each do |index|
            next if drawn[index]

            drawn[index] = true
            window.send(:draw_item, index)
          end
        end
        private_class_method :draw_rows_out_of_sight
      end

      # What a game window draws, drawn by the framework in its own place: see GameDrawing. It shows
      # the window's inside, scrolled as the window is, the cursor's plate under the window's cursor,
      # lit while the window is active, every row lit while it lights them all, and a scrollbar beside
      # the rows while it has more rows than show. With :steps, the rows GamePanes.step_rows found,
      # their values show between a list's value arrows (List.draw_arrows). With :inner it draws the windows the window holds
      # inside it too while they show, where they lie; with :windows, in place of one window, the
      # windows a scene arranges itself that it shows, one under another with a line between.
      class GameContents < Component
        # The room between two windows of a list drawn one under another, its line in the middle.
        GAP = 4

        # The engine's down arrow in a windowskin.
        MORE_ARROW = ::Rect.new(88, 40, 16, 8)

        # A row of a game list whose value steps both ways, as List.draw_arrows reads a row.
        BOTH_WAYS = {}.freeze

        # The frame the pointer on a list was last followed in.
        attr_accessor :followed_frame

        # Tells the defaults of the options: no window, no room for a scrollbar, its bottom the
        # window's.
        #
        # @return [Hash] The defaults.
        def self.defaults
          super.merge(:window => nil, :windows => nil, :inner => false, :pages => false, :scroll => 0, :roll => nil, :drawn => nil, :area => nil, :sight => nil, :most => nil, :bar => 0, :bottom => nil, :left => 0,
                      :fills => true, :steps => nil, :whole_rows => nil)
        end

        # Tells which properties of C#'s tree each option sets: another size measures anew, so do
        # other windows of a list in sight.
        #
        # @return [Hash{Symbol => Array<String>}] The properties by option.
        def self.node_keys
          super.merge(:area => ["measured"], :sight => ["measured"], :pages => ["measured"], :scroll => ["measured"], :roll => ["measured"], :bar => ["measured"], :bottom => ["measured"], :left => ["measured"],
                      :whole_rows => ["whole_rows", "rows_top", "row_height"])
        end

        options :window, :windows, :inner, :pages, :scroll, :roll, :drawn, :area, :sight, :most, :bar, :bottom, :left, :fills, :steps, :whole_rows, :pause_at

        # Tells the properties C#'s tree lays it out by: where it shows its window's list in whole
        # rows only, the room above them and a row's height (GameDrawing.rows_of).
        #
        # @return [Hash{String => Object}] The properties.
        def node_props
          props = super
          rows = @options[:whole_rows]
          props["whole_rows"] = rows ? true : false
          props.update("rows_top" => rows[0], "row_height" => rows[1]) if rows
          props
        end

        # Tells its size: the inside of the game window, at the height the game gave it where the part
        # grows, and the room for its scrollbar, ending under its lowest drawing where it asks, as
        # high as :roll where it rolls; for a list of windows those the game shows, one under another.
        #
        # @return [Array<Integer>] Its width and height.
        def measure
          return list_size if @options[:windows]

          window = live_window
          return [0, 0] unless window

          width, height = grows? ? inside(window, GameDrawing.game_size(window)[1], GameDrawing.settled_bottom(window)) : inside(window)
          height = [height, @options[:bottom]].min if @options[:bottom]
          height = @options[:roll] if @options[:roll]
          [width - @options[:left] + @options[:bar], height]
        end

        # Tells the height C# gave a part that grows, which its window's inside takes, so the window
        # shows the rows that fit there and scrolls the rest, as a box the screen frame keeps inside
        # its window.
        #
        # @return [Integer, nil] The height, nil before it has a place or where it does not grow.
        def given_height
          @rect.height if @rect && grows? && live_window
        end

        # Tells whether it takes the room its stack gives it, grow: above 0.
        #
        # @return [Boolean] Whether it does.
        def grows?
          @options[:grow].to_i > 0
        end

        # Takes the place C# gave it; where it grows and its height changed, the part that draws it
        # follows the window again, which then takes that height (given_height).
        #
        # @param rect [Array<Integer>] Its left, top, width and height on the screen.
        def placed(rect)
          before = @rect
          super
          window = live_window
          Serials.bump_id(GamePanes::SERIAL, window.object_id) if window && grows? && !(before && before.height == @rect.height)
        end

        # Draws it again on the next frame, with the engine's down arrow under it while it shows or
        # showed there; the margin of the part drawn anew covers the rest of the arrow.
        #
        # @remarks A part drawn anew lies on a grid of its own at a scale, so one reaching into the
        #   frame under the part drew the frame's line a pixel off.
        # @return [GameContents] Itself.
        def redraw
          surface = self.surface
          window = live_window
          return super unless @rect && window && (@more_shown || GameDrawing.more_below?(window, @options[:height])) && surface.respond_to?(:invalidate)

          reach = [arrow_below(window) + MORE_ARROW.height - Spots::MARGIN, 0].max
          surface.invalidate(::Rect.new(@rect.x, @rect.y, @rect.width, @rect.height + reach))
          self
        end

        # Draws the cursor's plate, then what the window drew with the value arrows of its rows of
        # :steps, the windows it holds where it asks for them but those another part follows, then
        # the scrollbar and the pause sign; or each window of a list the game shows.
        #
        # @param canvas [Canvas] Where it draws.
        def draw(canvas)
          return draw_list(canvas) if @options[:windows]

          window = live_window
          return unless window
          return draw_pages(canvas, window) if @options[:pages]

          held = @options[:inner] ? GamePanes.held(window).select { |each| GamePanes.shown?(each) && ((draws = GamePanes.pane_of(each)).nil? || draws.equal?(self)) } : []
          # A held window that draws nothing but its cursor, such as a lit row of the slot's prizes,
          # has its plate under the window's drawing, which it lights.
          marks, drawers = held.partition { |each| GameDrawing.ops(each).empty? }
          marks.each { |each| draw_plates(canvas, each, *(GameDrawing.held_offset(window, each) + [canvas.height])) }
          dx = -window.ox - @options[:left]
          dy = @options[:roll] ? rolled_top(window, canvas.height) : -window.oy
          draw_window(canvas, window, dx, dy)
          draw_steps(canvas, window, dx, dy)
          drawers.each { |each| draw_window(canvas, each, *GameDrawing.held_offset(window, each)) }
          draw_pause(canvas, window, dx, dy) if GameDrawing.pause_step(window)
          @more_shown = GameDrawing.more_below?(window, @options[:height])
          draw_more(canvas, window) if @more_shown
          return unless GameDrawing.scrolls?(window)

          canvas.scrollbar(canvas.width - Style::SCROLLBAR_WIDTH, 0, canvas.height, window.top_row, window.page_row_max, window.row_max)
        end

        # Frames the row under the pointer of the window it follows, or of one that window holds, or a
        # whole window of a list; none on the cursor's plate.
        #
        # @param window [Window_Base, nil] The window, nil for no frame.
        # @param index [Integer, nil] The row, nil for the whole window.
        def light(window, index = nil)
          @lit = window && [window, index]
          redraw
        end

        # Tells how far a window it draws is scrolled, which moves its rows under a resting pointer.
        #
        # @remarks The first row is asked, as a long item list keeps its oy while its rows move on.
        # @param window [Window_Selectable] The window.
        # @return [Integer] A number that changes with each scroll.
        def light_scroll(window)
          window.ox + window.top_row
        end

        # Tells the row of a window under a point of the screen, among the rows in sight: of the
        # window it follows, or of one that window holds.
        #
        # @param x [Integer] The point's left on the screen.
        # @param y [Integer] Its top.
        # @param window [Window_Base, nil] The window, the one it follows by default.
        # @return [Integer, nil] The row, nil for none.
        def row_at_point(x, y, window = nil)
          main = live_window
          window ||= main
          inner = content_rect
          return nil unless main && inner && window.respond_to?(:item_rect) && window.respond_to?(:top_row)

          dx, dy = window.equal?(main) ? [-window.ox - @options[:left], -window.oy] : GameDrawing.held_offset(main, window)
          left = x - inner.x - dx
          top = y - inner.y - dy
          first, last = GameMouse.shown_rows(window)
          (first...last).find do |index|
            rect = window.item_rect(index)
            left >= rect.x && top >= rect.y && left < rect.x + rect.width && top < rect.y + rect.height
          end
        end

        # Tells the row whose value's arrows lie under a point of the screen, as they were drawn last,
        # and which way a click there steps the value, see List.value_step.
        #
        # @param x [Integer] The point's left on the screen.
        # @param y [Integer] Its top.
        # @return [Array<Integer>, nil] The row and -1 or 1, nil for none.
        def step_at_point(x, y)
          inner = content_rect
          index = row_at_point(x, y)
          return nil unless inner && index && @step_spots

          step = List.value_step(@step_spots[index], x - inner.x)
          step ? [index, step] : nil
        end

        # Lists the windows of a list.
        #
        # @return [Array<Window_Base>] The windows, empty for a part that follows one window.
        def windows
          Array(@options[:windows]).select { |window| !window.disposed? }
        end

        # Lists the windows of a list the game shows that draw something or show the cursor, in its
        # order, the first :most of them where it counts them.
        #
        # @return [Array<Window_Base>] The windows.
        def windows_in_sight
          shown = windows.select { |window| GamePanes.in_sight?(window) && GamePanes.draws?(window) }
          @options[:most] ? shown.first(@options[:most]) : shown
        end

        # Tells the window of a list under a point of the screen.
        #
        # @param x [Integer] The point's left on the screen.
        # @param y [Integer] Its top.
        # @return [Window_Base, nil] The window, nil for none.
        def window_at_point(x, y)
          inner = content_rect
          return nil unless inner && x >= inner.x && x < inner.x + inner.width

          top = inner.y
          windows_in_sight.find do |window|
            height = inside(window)[1]
            hit = y >= top && y < top + height
            top += height + GAP
            hit
          end
        end

        private

        # Tells the window while it is there.
        #
        # @return [Window_Base, nil] The window, nil when gone.
        def live_window
          window = @options[:window]
          window.is_a?(::Window_Base) && !window.disposed? ? window : nil
        end

        # Tells the inside of a window, inside its padding.
        #
        # @param window [Window_Base] The window.
        # @param height [Integer] Its height, its own by default.
        # @param bottom [Integer] Its bottom padding, its own by default.
        # @return [Array<Integer>] The width and the height.
        def inside(window, height = window.height, bottom = GameDrawing.bottom_padding(window))
          [[window.width - 2 * window.padding, 0].max, [height - window.padding - bottom, 0].max]
        end

        # Draws a window's cursor plate and what it drew, moved by an offset.
        #
        # @param canvas [Canvas] Where it draws.
        # @param window [Window_Base] The window.
        # @param dx [Integer] How far right it moves.
        # @param dy [Integer] How far down.
        # @param floor [Integer, nil] Where its drawing ends, the canvas's bottom by default.
        def draw_window(canvas, window, dx, dy, floor = nil)
          floor ||= canvas.height
          draw_plates(canvas, window, dx, dy, floor)
          GameDrawing.draw(canvas, window, dx, dy, floor, @options[:fills] != false)
        end

        # Draws the arrows that step a value around the value of each row of :steps in sight, as a
        # list draws them, where and as large as the value draws (GameDrawing.value_span), and keeps
        # where they lie for a click on them.
        #
        # @param canvas [Canvas] Where it draws.
        # @param window [Window_Selectable] The window.
        # @param dx [Integer] How far right its drawing moves.
        # @param dy [Integer] How far down.
        def draw_steps(canvas, window, dx, dy)
          @step_spots = {}
          steps = @options[:steps]
          return if steps.nil? || steps.empty?

          first, last = GameMouse.shown_rows(window)
          (first...last).each do |index|
            op = steps[index] && GameDrawing.value_of(window, index)
            value = op && GameDrawing.value_span(canvas, window, op, dx)
            next unless value

            left, width, size = value
            @step_spots[index] = List.draw_arrows(canvas, left, width, op[2] + dy, op[4], BOTH_WAYS, size)
          end
        end

        # Draws a window's cursor plates, moved by an offset, picked whether the window is active or
        # not, as a list's selected row keeps its plate without the focus, and the frame of the row
        # under the pointer.
        #
        # @param canvas [Canvas] Where it draws.
        # @param window [Window_Base] The window.
        # @param dx [Integer] How far right they move.
        # @param dy [Integer] How far down.
        # @param floor [Integer] Where its drawing ends.
        def draw_plates(canvas, window, dx, dy, floor)
          cursor_boxes(window).each do |rect|
            canvas.fill(rect.x + dx, rect.y + dy, rect.width, rect.height, :picked) if rect.y + dy >= 0 && rect.y + dy + rect.height <= floor
          end
          return unless @lit && @lit[1] && @lit[0].equal?(window) && @lit[1] != window.index && !window.cursor_all

          rect = window.item_rect(@lit[1])
          return if rect.y + dy < 0 || rect.y + dy + rect.height > floor

          canvas.frame(rect.x + dx, rect.y + dy, rect.width, rect.height)
        end

        # Draws the pause sign of a window that waits for a key, from its windowskin, at the middle
        # of the part's foot, or with :pause_at => :text_end right after the window's text in the
        # middle of its row (GameDrawing.written_end), kept inside the part; stepping through its
        # frames as the engine does.
        #
        # @param canvas [Canvas] Where it draws.
        # @param window [Window_Base] The window.
        # @param dx [Integer] How far right the window's drawing moves.
        # @param dy [Integer] How far down.
        def draw_pause(canvas, window, dx, dy)
          skin = window.windowskin
          return if skin.nil? || skin.disposed?

          left, top = GameDrawing::PAUSE_FRAMES[GameDrawing.pause_step(window)]
          side = GameDrawing::PAUSE_SIZE
          spot = @options[:pause_at] == :text_end ? GameDrawing.written_end(canvas, window, dx) : nil
          x = spot ? [spot[0] + GameDrawing::PAUSE_GAP, canvas.width - side].min : (canvas.width - side) / 2
          y = spot ? spot[1] + dy + (spot[2] - side) / 2 : canvas.height - side
          canvas.blt(x, y, skin, ::Rect.new(left, top, side, side))
        end

        # Draws the engine's down arrow of a window whose contents reach below its inside, from its
        # windowskin, in the middle under the part, where the engine draws it in the window's bottom
        # padding.
        #
        # @param canvas [Canvas] Where it draws.
        # @param window [Window_Base] The window.
        def draw_more(canvas, window)
          skin = window.windowskin
          return if skin.nil? || skin.disposed?

          canvas.blt((canvas.width - MORE_ARROW.width) / 2, canvas.height + arrow_below(window), skin, MORE_ARROW)
        end

        # Tells how far under the part the engine's down arrow starts: as far under the window's
        # inside as the engine draws it, ARROW_MARGIN above the window's foot.
        #
        # @param window [Window_Base] The window.
        # @return [Integer] The pixels.
        def arrow_below(window)
          bottom = GameDrawing.bottom_padding(window)
          [bottom - Screen::DrawnWindow::ARROW_MARGIN - MORE_ARROW.height, 0].max
        end

        # Tells where the top of a rolling window's contents lies in the part, as high as :roll: the
        # game rolls them from under its inside, its oy at minus its height, until their foot leaves
        # its top, its oy at their height; the part rolls them from as far under its own inside to
        # its top in the same time.
        #
        # @param window [Window_Base] The window.
        # @param height [Integer] The part's height.
        # @return [Integer] The top.
        def rolled_top(window, height)
          contents = window.contents
          return -window.oy if contents.nil? || contents.disposed?

          start = window.height + height - inside(window)[1]
          rolled = (window.oy + window.height) / (window.height + contents.height).to_f
          (start - rolled * (start + contents.height)).round
        end

        # Draws the pages a window keeps one under another, each as the game drew it, scrolled by
        # :scroll, those in sight only.
        #
        # @param canvas [Canvas] Where it draws.
        # @param window [Window_Base] The window that keeps the pages.
        def draw_pages(canvas, window)
          top = -@options[:scroll].to_i
          GameDrawing.pages_of(window).each do |drawn, height|
            GameDrawing.draw_ops(canvas, drawn, 0, top) if top + height > 0 && top < canvas.height
            top += height
          end
        end

        # Draws the windows of a list the game shows, one under another with a line between, the one
        # under the pointer framed unless it has the cursor.
        #
        # @param canvas [Canvas] Where it draws.
        def draw_list(canvas)
          top = 0
          windows_in_sight.each_with_index do |window, place|
            canvas.line(0, top - GAP / 2, canvas.width) if place > 0
            height = inside(window)[1]
            draw_window(canvas, window, -window.ox, top - window.oy, [top + height, canvas.height].min)
            canvas.frame(0, top, canvas.width, height) if @lit && @lit[0].equal?(window) && !GamePanes.cursor_on?(window)
            top += height + GAP
          end
        end

        # Tells the size of a list's windows the game shows, one under another.
        #
        # @return [Array<Integer>] Its width and height.
        def list_size
          sizes = windows_in_sight.map { |window| inside(window) }
          return [0, 0] if sizes.empty?

          [sizes.map { |size| size[0] }.max, sizes.inject(0) { |sum, size| sum + size[1] } + GAP * (sizes.size - 1)]
        end

        # Tells where a window's cursor lies: on its row, on every row while it lights them all, or
        # where a window sets it without a row, such as on a save slot the scene picked or around the
        # Shop's amount.
        #
        # @remarks Only a window's own rows count: the game's question box hands index and item_rect
        #   on to the Yes and No it holds, which lie elsewhere.
        # @param window [Window_Base] The window.
        # @return [Array<Rect>] The boxes, in the window's contents.
        def cursor_boxes(window)
          unless window.class.method_defined?(:index) && window.class.method_defined?(:item_rect)
            return window.class.method_defined?(:cursor_rect) && GamePanes.cursor_on?(window) ? [window.cursor_rect] : []
          end
          return (0...window.item_max).map { |index| window.item_rect(index) } if window.cursor_all
          return [window.item_rect(window.index)] if window.index >= 0

          GamePanes.cursor_on?(window) ? [window.cursor_rect] : []
        end
      end
    end
  end
end
