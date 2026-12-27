#----------------------------------------------------------------
#  roots_surfaces.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Gave the views of the game's windows a viewport for each depth the game gives them
#                            - Passed over a mod's own wrap of the method that used something freed, as the crash guard does
#      Paulinchen  2026-12-26: Kept a viewport alive as long as anything lies on it
#                            - Skipped a tileset picture set for a tilemap freed before, logged with the script line and its mod
#      Paulinchen  2026-12-25: Left a picture on a viewport alone too while it and the viewport stay where they are
#      Paulinchen  2026-12-24: Left a picture alone that is placed where it lies already
#                            - Rounded a box that shows nothing yet at its new place at once
#                            - Kept what lies on a viewport in a Screen::IdList
#                            - Put what is made or put on a viewport freed before onto the hidden one, logged with the script line and its mod
#      Paulinchen  2026-12-23: Rounded a box's picture where it stands on the screen once it held still, drawn anew once there
#                            - Left a box's picture shown cut at its left or top rounded by its own top left
#      Paulinchen  2026-12-22: Added the elbow line from a box to a map character, edged dark on both sides
#                            - Gave a window the game's own skin painted at its scale where it wears the game's look
#      Paulinchen  2026-12-21: Told a spare picture where the picture it is copied into stands
#                            - Told the spare picture itself where it lies on that picture, which every box drawn on it rounds by
#      Paulinchen  2026-12-14: Made and showed a box's picture by the edges of its box on the canvas
#      Paulinchen  2026-12-12: Placed a sprite over a scrolled viewport in its own pixels
#      Paulinchen  2026-12-09: Found what lies on a viewport by its id through UI.living
#      Paulinchen  2026-12-03: Left the places of the cutouts a window holds out of its back
#      Paulinchen  2026-11-18: Freed a viewport's sprites in the UI's space
#      Paulinchen  2026-11-15: Drew a box's shadow on strips of its own beside it, down and right by its depth
#                            - Told the viewport a surface lies on
#                            - Made a shadow's strips anew where the game freed them, as an F12 reset does
#      Paulinchen  2026-11-09: Freed a tilemap left on a viewport the game frees where RGSS cannot move it onto another
#                            - Noted the tilemaps on a viewport too, which move onto the hidden one as the game frees it
#                            - Made no objects on a frame of a window whose look and padding stay the same
#                            - Kept the game's window color off a window's own skin on every frame
#                            - Dressed a framed window that has a border or a background of its own in a skin painted with them
#                            - Kept the game window's padding within the least room the window keeps on any side
#      Paulinchen  2026-11-07: Kept a second spare picture, for a component drawn only inside a box
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # What a picture the components draw on shares: it draws anew either whole or only in the parts
      # of it where components changed.
      module Spots
        # The most parts kept apart; past that the whole picture draws anew.
        MOST = 8

        # Room added around each part, where a component's outline may reach past its place.
        MARGIN = 4

        # @return [Boolean] Whether all of it draws anew on the next frame.
        attr_reader :dirty

        # Has all of it draw anew on the next frame, or none of it.
        #
        # @param on [Boolean] Whether it does.
        def dirty=(on)
          @dirty = on
          @spots = nil
        end

        # Has a part of the screen it covers draw anew on the next frame; parts that overlap draw as
        # one.
        #
        # @param rect [Rect] The part on the screen.
        def invalidate(rect)
          return if @dirty

          spot = Rect.new(rect.x - x - MARGIN, rect.y - y - MARGIN, rect.width + 2 * MARGIN, rect.height + 2 * MARGIN)
          spots = (@spots ||= [])
          while (met = spots.index { |each| touch?(each, spot) })
            spot = joined(spots.delete_at(met), spot)
          end
          spots << spot
          @dirty = true if spots.size > MOST
        end

        # Tells whether any of it draws anew on the next frame.
        #
        # @return [Boolean] Whether it does.
        def needs_paint?
          @dirty || !(@spots.nil? || @spots.empty?)
        end

        # Hands out the parts to draw anew, or nil when all of it draws anew, as when the parts cover
        # more than half of it.
        #
        # @return [Array<Rect>, nil] The parts on its picture.
        def spots
          return nil if @dirty || @spots.nil?

          picture = bitmap
          area = @spots.inject(0) { |sum, spot| sum + spot.width * spot.height }
          area * 2 > picture.width * picture.height ? nil : @spots
        end

        private

        # Tells whether two parts overlap or touch.
        #
        # @param one [Rect] One part.
        # @param other [Rect] The other.
        # @return [Boolean] Whether they do.
        def touch?(one, other)
          one.x <= other.x + other.width && other.x <= one.x + one.width && one.y <= other.y + other.height && other.y <= one.y + one.height
        end

        # Tells the smallest part holding two parts.
        #
        # @param one [Rect] One part.
        # @param other [Rect] The other.
        # @return [Rect] The part holding both.
        def joined(one, other)
          left = [one.x, other.x].min
          top = [one.y, other.y].min
          Rect.new(left, top, [one.x + one.width, other.x + other.width].max - left, [one.y + one.height, other.y + other.height].max - top)
        end
      end

      # A spare picture each part of a picture that draws anew is drawn on first, which cuts what the
      # components draw past the part, kept for the next part and grown as a larger one needs it.
      module Scratch
        # The spare picture of a part of a picture that draws anew.
        SPOT = 0

        # The spare picture of a component drawn only inside a box, which may draw onto the first.
        CLIP = 1

        # The spare pictures by their use, none before the first part.
        @bitmaps = []

        # Hands out a spare picture, its top left as large as asked cleared.
        #
        # @param width [Integer] The width needed.
        # @param height [Integer] The height needed.
        # @param use [Integer] Which picture: SPOT or CLIP.
        # @return [Bitmap] The picture.
        def self.bitmap(width, height, use = SPOT)
          picture = @bitmaps[use]
          if picture.nil? || picture.disposed? || picture.width < width || picture.height < height
            wide = [width, picture && !picture.disposed? ? picture.width : 0].max
            high = [height, picture && !picture.disposed? ? picture.height : 0].max
            picture.dispose if picture && !picture.disposed?
            return @bitmaps[use] = Bitmap.new(wide, high)
          end

          picture.mf_away = nil
          picture.clear_rect(0, 0, width, height)
          picture
        end

        # Tells where a part drawn anew draws: a spare picture standing at the part's place on the
        # screen, told where it lies on the picture it is copied into, so what it draws rounds its
        # edges as drawn there.
        #
        # @param picture [Bitmap] The spare picture.
        # @param x [Integer] The part's left on the screen.
        # @param y [Integer] Its top.
        # @param home_x [Integer] The left of the picture it is copied into, on the screen.
        # @param home_y [Integer] Its top.
        # @return [ClipSurface] Where the part draws.
        def self.surface(picture, x, y, home_x, home_y)
          picture.mf_away = [x - home_x, y - home_y]
          ClipSurface.new(picture, x, y)
        end

        # Frees the spare pictures.
        def self.clear
          @bitmaps.each { |picture| picture.dispose if picture && !picture.disposed? }
          @bitmaps = []
        end
      end
    end

    # Where a part of a picture that draws anew draws: the spare picture, standing at the part's
    # place on the screen (see Engine::Scratch.surface).
    ClipSurface = Struct.new(:bitmap, :x, :y)

    module Engine
      # The framework's sprites that lie on a viewport of the game, which move onto the screen just
      # before the game frees that viewport, and the sprites, windows, planes and tilemaps of the
      # game and of every mod that are still on it then, which move onto a hidden viewport of their
      # own, or are freed with it where they cannot move, as RGSS3's tilemap cannot. What a script
      # puts on a viewport freed before goes onto the hidden one too.
      #
      # RGSS ends the game without a word when it draws a sprite whose viewport was freed, when the
      # garbage collector frees a sprite, a window or a tilemap that was still on a viewport as it
      # was freed (in RGSS301.dll at 0x111a1c), when a sprite made on a freed viewport first moves (at
      # 0x110f86), or when the collector takes a viewport together with what lies on it (at 0x10ac8e),
      # so a viewport stays alive as long as anything lies on it. It does so too when a script sets a picture
      # in the list of a tilemap that was freed or collected (at 0x20e93 and near it), so the list keeps
      # its tilemap alive and takes nothing once it was freed.
      module ViewportSprites
        # Who the hook on the freeing of a viewport is registered by.
        TAG = "Mod Framework viewport sprites"

        # The instance variable of a viewport that lists what of the game lies on it, a
        # Screen::IdList.
        ON_IT = :@mod_framework_on_it

        # The instance variable of the game's Viewport class that marks the hooks noting what is put
        # on a viewport as made.
        NOTED = :@mod_framework_viewports_noted

        # What lies on each viewport, by the viewport: each answers leave_viewport.
        @held = {}.compare_by_identity

        # Where a viewport lay as a frame was drawn last: its offset, its corner and its factor, the frame
        # drawn and the count that names this place.
        ViewportPlace = Struct.new(:ox, :oy, :x, :y, :factor, :drawing, :count)

        # Where each viewport with framework sprites on it lies, by the viewport.
        @viewport_places = {}.compare_by_identity

        # The count of the frames drawn, and of the places viewports lay at.
        @drawing = 0
        @places = 0

        # The instance variable of a tilemap's list of pictures that holds the tilemap.
        TILEMAP = :@mod_framework_tilemap

        # What the log says of the later objects a place put on freed viewports, and of the later
        # pictures one set for freed tilemaps.
        MORE_PUT, MORE_SET = "put %d more onto the hidden viewport", "skipped %d more pictures of freed tilemaps"

        # The hidden viewport of what the game left or put on a freed viewport, nil before the first.
        @shelter = nil

        # The viewports something lies on, kept from the collector, by the viewport.
        @in_use = {}.compare_by_identity

        # How often each place in the scripts used something freed after its first time, by what the log
        # says of it, MORE_PUT or MORE_SET, and the place as place_of names it.
        @again = {}

        # Notes something that lies on a viewport.
        #
        # @param viewport [Viewport, nil] The viewport, nil for the screen.
        # @param holder [#leave_viewport] What lies on it.
        def self.add(viewport, holder)
          (@held[viewport] ||= []) << holder if viewport
        end

        # Forgets something that no longer lies on a viewport.
        #
        # @param viewport [Viewport, nil] The viewport.
        # @param holder [Object] What lay on it.
        def self.remove(viewport, holder)
          held = viewport && @held[viewport]
          return unless held

          held.delete_if { |each| each.equal?(holder) }
          forget(viewport) if held.empty?
        end

        # Forgets a viewport nothing lies on any more.
        #
        # @param viewport [Viewport] The viewport.
        # @return [Array, nil] What lay on it, nil for nothing.
        def self.forget(viewport)
          @viewport_places.delete(viewport)
          @held.delete(viewport)
        end
        private_class_method :forget

        # Has each viewport looked at anew, as the roots are about to be drawn for a frame.
        def self.next_drawing
          @drawing += 1
        end

        # Tells a number that changes once a viewport lies, scrolls or draws at a factor other than as
        # the last frame was drawn, looked at once a frame for all that lies on it.
        #
        # @param viewport [Viewport, nil] The viewport, nil for the screen, which never moves.
        # @return [Integer] The number.
        def self.place_count(viewport)
          return 0 unless viewport

          kept = @viewport_places[viewport] ||= ViewportPlace.new
          return kept.count if kept.drawing == @drawing

          kept.drawing = @drawing
          box = viewport.rect
          factor = Screen::Layer.object_factor(viewport)
          unless kept.ox == viewport.ox && kept.oy == viewport.oy && kept.x == box.x && kept.y == box.y && kept.factor == factor
            kept.ox, kept.oy, kept.x, kept.y, kept.factor = viewport.ox, viewport.oy, box.x, box.y, factor
            kept.count = (@places += 1)
          end
          kept.count
        end

        # Puts a sprite's top left corner at a place on the screen through the viewport it lies on.
        #
        # @remarks A viewport's place and scroll are in its own pixels, which a UI sprite's differ from
        #   at every UI size but the game's, and a world viewport's at every map zoom.
        # @param sprite [Sprite] The sprite.
        # @param left [Integer] Where its left lies on the screen, in its own pixels.
        # @param top [Integer] Where its top lies on the screen, in its own pixels.
        def self.place(sprite, left, top)
          viewport = sprite.viewport
          if viewport
            from = Screen::Layer.object_factor(viewport)
            to = Screen::Layer.object_factor(sprite)
            left += Screen::Layer.between(viewport.ox - viewport.rect.x, from, to)
            top += Screen::Layer.between(viewport.oy - viewport.rect.y, from, to)
          end
          sprite.x = left
          sprite.y = top
        end

        # Has everything on a viewport leave it, as the game is about to free it.
        #
        # @param viewport [Viewport] The viewport.
        def self.freeing(viewport)
          return Screen::Layer.in_ui { freeing(viewport) } unless Screen::Layer.framework?

          WindowViewports.leave(viewport)
          held = forget(viewport)
          held.each { |holder| holder.leave_viewport } if held
          shelter_left(viewport)
        end

        # Tells how many viewports hold framework sprites, for the tests.
        #
        # @return [Integer] The viewports.
        def self.viewports
          @held.size
        end

        # Runs the engine's method that puts an object on a viewport, the hidden one in place of a
        # viewport freed before.
        #
        # @remarks Afterwards is too late: RGSS may end the game too as such an object is given another
        #   viewport.
        # @param object [Sprite, Window, Plane, Tilemap] What is put on it.
        # @param args [Array] The method's arguments, the viewport first, if any.
        # @param original [Hooks::Original] The engine's method.
        # @return [Object] What the engine's method returns.
        def self.put(object, args, original)
          if args[0] && UI.freed?(args[0])
            log_freed(MORE_PUT, "put a #{object.class.name} onto a hidden viewport, since the one it was given was freed before and moving it there would close the game", caller)
            args[0] = shelter
          end
          original.call
        end

        # Sets a picture in a tilemap's list, or skips it where the tilemap was freed before.
        #
        # @param list [Tilemap::BitmapArray] The list.
        # @param original [Hooks::Original] The engine's method.
        # @return [Object, nil] What the engine's method returns, nil for a picture skipped.
        def self.set_picture(list, original)
          tilemap = list.instance_variable_get(TILEMAP)
          return original.call unless tilemap && tilemap.disposed?

          log_freed(MORE_SET, "skipped a picture set for a tilemap that was freed before, since setting it would close the game", caller)
          nil
        end

        # Logs the use of something freed before, once for each place in the scripts, and counts the
        # later ones.
        #
        # @param more [String] What the log says of the later ones, MORE_PUT or MORE_SET.
        # @param text [String] What the log says of the first.
        # @param trace [Array<String>] The backtrace of the call that used it.
        def self.log_freed(more, text, trace)
          place = place_of(trace)
          return @again[[more, place]] += 1 if @again[[more, place]]

          @again[[more, place]] = 0
          Mod_Framework.log("#{text}: #{place}")
        rescue StandardError => e
          Mod_Framework.log("naming the script that used something freed failed: #{Logging.failure(e)}") if Logging.first_time?(self, e.class)
        end
        private_class_method :log_freed

        # Names the script line a backtrace comes from and the mod nearest to it, as the crash guard
        # finds one, with the mod's own line where it only called the first.
        #
        # @param trace [Array<String>] The backtrace.
        # @return [String] Such as "Camp_Notes.rb:20 (the mod Camp_Notes)".
        def self.place_of(trace)
          outside = trace.find { |frame| !Logging.own_frame?(frame) }
          line = if outside.nil? then "the framework's own scripts"
                 elsif CrashGuard.game_script(outside) then CrashGuard.section_named(outside)
                 else Logging.site([outside])
                 end
          nearest = Mods.frame_in(trace)
          return "#{line} (no mod)" unless nearest

          called = Logging.site([nearest])
          "#{line} (#{"called by #{called} of " unless called == line}the mod #{Mods.mod_in([nearest])})"
        end
        private_class_method :place_of

        # Logs how often the places named before used something freed again, as the game closes.
        def self.log_again
          @again.each { |(more, place), count| Mod_Framework.log("#{format(more, count)}: #{place}") if count > 0 }
        end

        # Notes a sprite, window, plane or tilemap of the game or of a mod on the viewport it was put
        # on.
        #
        # The list lives on the viewport, so a viewport dropped without being freed takes it along.
        #
        # @param object [Sprite, Window, Plane, Tilemap] What was put on it.
        # @param viewport [Viewport, nil] The viewport, nil for the screen.
        def self.note(object, viewport)
          return if viewport.nil? || viewport.equal?(@shelter)

          on_it = viewport.instance_variable_get(ON_IT) || viewport.instance_variable_set(ON_IT, Screen::IdList.new)
          on_it.add(object)
          keep_in_use(viewport)
        end

        # Keeps a viewport from the collector as long as something lies on it, and lets go of those
        # nothing lies on any more.
        #
        # @remarks A viewport dropped with a color or a tone tints the screen until the next one is put
        #   to use, such as at the next scene.
        # @param viewport [Viewport] The viewport something was put on.
        def self.keep_in_use(viewport)
          return if @in_use[viewport]

          @in_use[viewport] = true
          @in_use.delete_if { |each, _| !in_use?(each) }
        end
        private_class_method :keep_in_use

        # Tells whether anything lies on a viewport.
        #
        # @param viewport [Viewport] The viewport.
        # @return [Boolean] Whether something does that was neither freed nor collected.
        def self.in_use?(viewport)
          on_it = viewport.instance_variable_get(ON_IT)
          on_it ? on_it.any? { |each| each.viewport.equal?(viewport) } : false
        end
        private_class_method :in_use?

        # Moves what the game left on a viewport it frees onto the hidden shelter, where it stays
        # usable and the collector may free it, frees what cannot move, and logs both.
        #
        # Freeing what cannot move is safe: drawing it on the freed viewport would close the game
        # anyway.
        #
        # @param viewport [Viewport] The viewport.
        def self.shelter_left(viewport)
          @in_use.delete(viewport)
          on_it = viewport.instance_variable_get(ON_IT)
          return unless on_it

          viewport.instance_variable_set(ON_IT, nil)
          left = on_it.select { |each| each.viewport.equal?(viewport) }
          movable, stuck = left.partition { |each| each.respond_to?(:viewport=) }
          unless movable.empty?
            refuge = shelter
            movable.each { |each| each.viewport = refuge }
            Mod_Framework.log("moved #{movable.size} picture(s) of the game left on a viewport it freed onto a hidden one, so freeing them later cannot close the game: #{class_names(movable)}")
          end
          return if stuck.empty?

          stuck.each(&:dispose)
          Mod_Framework.log("freed #{stuck.size} picture(s) of the game left on a viewport it freed, which cannot move onto another, so the collector cannot close the game with them: #{class_names(stuck)}")
        end
        private_class_method :shelter_left

        # Tells the class names of pictures, each once.
        #
        # @param pictures [Array<Object>] The pictures.
        # @return [String] The names, sorted and joined by commas.
        def self.class_names(pictures)
          pictures.map { |each| each.class.name }.uniq.sort.join(", ")
        end
        private_class_method :class_names

        # Tells the hidden viewport of what was left or put on a freed one, made at first need.
        #
        # @remarks It is the game's whatever code needs it first, since a sprite made on it in a game's
        #   screen takes its space.
        # @return [Viewport] The viewport.
        def self.shelter
          @shelter = nil if @shelter && UI.freed?(@shelter)
          @shelter ||= Screen::Layer.in_space(false) { ::Viewport.new.tap { |viewport| viewport.visible = false } }
        end
        private_class_method :shelter

        # Follows the freeing of every viewport, the sprites, windows, planes and tilemaps put on one,
        # and the pictures set for tilemaps, once the game runs.
        def self.install
          return unless defined?(::Viewport) && ::Viewport.method_defined?(:dispose)

          Hooks.before(::Viewport, :dispose, TAG) { Mod_Framework::UI::Engine::ViewportSprites.freeing(self) }
          keep_off_freed(Screen::Tilemap, :initialize)
          return if ::Viewport.instance_variable_get(NOTED)

          # Marked on the game's class, which outlives a second load of the framework's scripts,
          # whose new hooks would wrap the wrapped methods again.
          ::Viewport.instance_variable_set(NOTED, true)
          %w[Sprite Plane Tilemap].each do |name|
            next unless Object.const_defined?(name)

            Hooks.after(Object.const_get(name), :initialize, TAG) { |*args| Mod_Framework::UI::Engine::ViewportSprites.note(self, args[0]) }
            keep_off_freed(Object.const_get(name), :initialize)
          end
          %w[Sprite Window Plane Tilemap].each do |name|
            klass = Object.const_defined?(name) ? Object.const_get(name) : nil
            next unless klass && klass.method_defined?(:viewport=)

            Hooks.after(klass, :viewport=, TAG) { |viewport| Mod_Framework::UI::Engine::ViewportSprites.note(self, viewport) }
            keep_off_freed(klass, :viewport=)
          end
          keep_tilemaps if defined?(::Tilemap::BitmapArray)
        end

        # Has the list of a tilemap's pictures keep the tilemap, and take no picture once it was freed.
        def self.keep_tilemaps
          Hooks.around(::Tilemap, :bitmaps, TAG) { |tilemap, _args, original| original.call.tap { |list| list.instance_variable_set(TILEMAP, tilemap) } }
          Hooks.around(::Tilemap::BitmapArray, :[]=, TAG) { |list, _args, original| Mod_Framework::UI::Engine::ViewportSprites.set_picture(list, original) }
        end
        private_class_method :keep_tilemaps

        # Has a method that puts an object on a viewport take the hidden one for a freed one, see put.
        #
        # @remarks It wraps the hook that notes the object, which then hears of the viewport the engine
        #   got.
        # @param klass [Class] The object's class.
        # @param name [Symbol] The method.
        def self.keep_off_freed(klass, name)
          Hooks.around(klass, name, TAG, nil, :lend => true) { |object, args, original| Mod_Framework::UI::Engine::ViewportSprites.put(object, args, original) }
        end
        private_class_method :keep_off_freed
      end

      # The viewports the views of the game's windows lie on, over the scene's top viewport: one for each
      # depth the game gives their windows, so the views lie among the game's pictures where the
      # windows do and above the fade of the screen, which is the color of the top viewport.
      #
      # @remarks Of two viewports of one depth the engine draws the later one on top, so they are made
      #   anew with every top viewport. On the screen itself the many views of one depth would reach
      #   the game's next one.
      module WindowViewports
        # The viewports by their depth.
        @viewports = {}

        # The top viewport they were made over, nil while there are none.
        @under = nil

        # Finds the viewport of a depth, made at first need; a depth of the layer :over or above it
        # counts as the one right under the layer.
        #
        # @param depth [Integer, nil] The depth, nil for the top viewport's own.
        # @return [Viewport, nil] The viewport, nil in a scene without a top viewport.
        def self.at(depth)
          top = Game.top_viewport
          free unless top.equal?(@under)
          return nil unless top

          @under = top
          depth = [depth || top.z, BANDS[:over].first - 1].min
          kept = @viewports[depth]
          kept && !UI.freed?(kept) ? kept : @viewports[depth] = make(depth)
        end

        # Frees them as the top viewport they were made over is freed.
        #
        # @param viewport [Viewport] The viewport about to be freed.
        def self.leave(viewport)
          free if viewport.equal?(@under)
        end

        # Frees every one of them.
        def self.free
          made = @viewports.values
          @viewports = {}
          @under = nil
          made.each { |viewport| viewport.dispose unless UI.freed?(viewport) }
        end

        # Makes the viewport of a depth, of the size of the game's own.
        #
        # @param depth [Integer] The depth.
        # @return [Viewport] The viewport.
        def self.make(depth)
          Screen::Layer.in_space(false) { ::Viewport.new.tap { |viewport| viewport.z = depth } }
        end
        private_class_method :make
      end

      # A picture the components of a root draw on, on a sprite of its own: a floating box's, or the
      # part a box scrolls, cut to what shows of it.
      class SpriteSurface
        include Spots

        # @return [Integer] Its left on the screen, where its picture starts.
        attr_reader :x

        # @return [Integer] Its top on the screen.
        attr_reader :y

        # @return [Component, nil] The component whose scrolled part it is, nil for a root's own.
        attr_reader :owner

        # Makes a hidden surface.
        #
        # @param owner [Component, nil] The component whose scrolled part it is, nil for a root's own.
        # @param viewport [Viewport, nil] The viewport its sprite lies on, nil for the screen.
        def initialize(owner = nil, viewport = nil)
          @owner = owner
          @sprite = Sprite.new(viewport)
          @sprite.visible = false
          @left_viewport = false
          @dirty = true
          @x = @y = 0
          ViewportSprites.add(viewport, self)
        end

        # Tells its picture.
        #
        # @return [Bitmap, nil] The picture, nil before it was placed.
        def bitmap
          @sprite.bitmap
        end

        # Tells the viewport its sprite lies on.
        #
        # @return [Viewport, nil] The viewport, nil for the screen.
        def viewport
          @sprite.viewport
        end

        # Puts it at a place, with a new picture when its size changed, made and shown by the edges of
        # its box on the canvas, drawn shifted from there and showing only what lies inside a clip.
        #
        # @param x [Integer] Its left on the screen, where its components are laid out.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param z [Integer] Its depth.
        # @param clip [Rect, nil] What may show of it on the screen, nil for all of it.
        # @param shift [Array<Integer>, nil] How far it is drawn from its place, nil for not at all.
        # @param opacity [Integer, nil] How opaque it is drawn, nil for whole.
        def place(x, y, width, height, z, clip, shift = nil, opacity = nil)
          move_to_screen if UI.freed?(@sprite.viewport)
          width = 1 if width < 1
          height = 1 if height < 1
          picture = @sprite.bitmap
          unless picture && !picture.disposed? && picture.width == width && picture.height == height
            picture.dispose if picture && !picture.disposed?
            @sprite.bitmap = Bitmap.respond_to?(:mf_by_edges) ? Bitmap.mf_by_edges(width, height) : Bitmap.new(width, height)
            @dirty = true
            @rest = nil
          end
          @x = x
          @y = y
          left = shift ? x + shift[0] : x
          top = shift ? y + shift[1] : y
          opacity ||= Component::OPAQUE
          return if rests?(left, top, z, clip, opacity)

          show_part(left, top, width, height, clip)
          @sprite.z = z
          @sprite.opacity = opacity
          @rest = settled? ? [left, top, z, opacity, Screen::Layer.object_factor(@sprite), ViewportSprites.place_count(@sprite.viewport),
                              clip && clip.x, clip && clip.y, clip && clip.width, clip && clip.height] : nil
        end

        # Tells whether it lies as it was placed last, so placing it there again changes nothing.
        #
        # @param left [Integer] Where its top left corner lies on the screen.
        # @param top [Integer] Its top.
        # @param z [Integer] Its depth.
        # @param clip [Rect, nil] What may show of it on the screen, nil for all of it.
        # @param opacity [Integer] How opaque it is drawn.
        # @return [Boolean] Whether it does.
        def rests?(left, top, z, clip, opacity)
          rest = @rest
          return false unless rest && rest[0] == left && rest[1] == top && rest[2] == z && rest[3] == opacity &&
                              rest[4] == Screen::Layer.object_factor(@sprite) && rest[5] == ViewportSprites.place_count(@sprite.viewport)
          return rest[6].nil? unless clip

          rest[6] == clip.x && rest[7] == clip.y && rest[8] == clip.width && rest[9] == clip.height
        end
        private :rests?

        # Tells whether nothing but a new place of its own or of its viewport moves its picture on the
        # screen: it is rounded where it stands (round_to_place).
        #
        # @return [Boolean] Whether it is so.
        def settled?
          picture = @sprite.bitmap
          !picture.respond_to?(:mf_by_edges?) || !picture.mf_by_edges? || !picture.mf_away.nil?
        end
        private :settled?

        # Shows the part of its picture that lies inside a clip, with the picture's top left corner at
        # a place on the screen, setting only what changed, since this runs every frame.
        #
        # @param left [Integer] Where its top left corner lies on the screen.
        # @param top [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param clip [Rect, nil] What may show of it on the screen, nil for all of it.
        def show_part(left, top, width, height, clip)
          shown_left = left
          shown_top = top
          right = left + width
          bottom = top + height
          if clip
            shown_left = clip.x if clip.x > shown_left
            shown_top = clip.y if clip.y > shown_top
            right = clip.x + clip.width if clip.x + clip.width < right
            bottom = clip.y + clip.height if clip.y + clip.height < bottom
          end
          shown_width = right > shown_left ? right - shown_left : 0
          shown_height = bottom > shown_top ? bottom - shown_top : 0
          source = @sprite.src_rect
          unless source.x == shown_left - left && source.y == shown_top - top && source.width == shown_width && source.height == shown_height
            source.set(shown_left - left, shown_top - top, shown_width, shown_height)
          end
          ViewportSprites.place(@sprite, shown_left, shown_top)
          round_to_place(@sprite.x - source.x, @sprite.y - source.y, source.x == 0 && source.y == 0)
          @sprite.mf_fit_edges if @sprite.respond_to?(:mf_fit_edges)
        end
        private :show_part

        # Has its picture round its boxes where its top left stands once it held still there
        # (Screen::Layer::Standing), and by its own top left with the spare pixels past its far sides
        # while it moves or shows cut at its left or top (Bitmap#mf_away); it draws anew whole each
        # time that changes.
        #
        # @remarks A picture rounded by its own top left showed its far lines two real pixels thick
        #   wherever its sprite showed the spare pixels; one cut at its left or top lands a real pixel
        #   off its rounded place, where only the spare pixels keep its far lines in sight.
        # @param x [Integer] Where its top left stands, in its sprite's pixels.
        # @param y [Integer] Its top.
        # @param whole [Boolean] Whether it shows from its top left.
        def round_to_place(x, y, whole)
          picture = @sprite.bitmap
          return unless picture.respond_to?(:mf_by_edges?) && picture.mf_by_edges?

          @standing ||= Screen::Layer::Standing.new
          placed = @standing.at(x, y, @sprite.visible && !picture.mf_clear?)
          placed = nil unless whole
          return if picture.mf_away == placed

          picture.mf_away = placed
          self.dirty = true
        end
        private :round_to_place

        # Draws it at an opacity where it is, as a root fading out does.
        #
        # @param opacity [Integer] How opaque, 0 to 255.
        def fade(opacity)
          @rest = nil
          @sprite.opacity = opacity
        end

        # Tells what of the screen it covers, which the parts it holds are cut to, in one rectangle
        # it keeps for every frame.
        #
        # @return [Rect] The rectangle.
        def clip
          (@clip ||= Rect.new(0, 0, 0, 0)).set(@x, @y, bitmap ? bitmap.width : 0, bitmap ? bitmap.height : 0)
          @clip
        end

        # Shows or hides it.
        #
        # @param on [Boolean] Whether it shows.
        def show(on)
          @sprite.visible = on
        end

        # Moves it on by a frame: a sprite has nothing to move.
        def update
          nil
        end

        # Tells whether what it holds may show: a sprite shows at once.
        #
        # @return [Boolean] Always true.
        def ready?
          true
        end

        # Tells the tone without a tint, made once.
        #
        # @return [Tone] The tone.
        def self.untoned
          @untoned ||= Tone.new(0, 0, 0, 0)
        end

        # Tells whether its sprite was freed, by itself or by the game.
        #
        # @return [Boolean] Whether it was.
        def disposed?
          @sprite.disposed?
        end

        # Frees its sprite and picture.
        def dispose
          ViewportSprites.remove(@sprite.viewport, self) unless @sprite.disposed?
          @sprite.bitmap.dispose if @sprite.bitmap && !@sprite.bitmap.disposed?
          @sprite.dispose unless @sprite.disposed?
        end

        # Tells whether the viewport its sprite lay on was freed, as a scene that ends frees its
        # spriteset's.
        #
        # @return [Boolean] Whether it was.
        def viewport_freed?
          @left_viewport || UI.freed?(@sprite.viewport)
        end

        # Moves its picture onto the screen while the viewport it lies on is about to be freed.
        def leave_viewport
          @left_viewport = true
          move_to_screen unless @sprite.disposed?
        end

        private

        # Moves its picture onto a sprite of its own on the screen, since RGSS refuses to place a
        # sprite whose viewport was freed.
        def move_to_screen
          lost = @sprite
          ViewportSprites.remove(lost.viewport, self)
          @rest = nil
          @sprite = Sprite.new
          @sprite.bitmap = lost.bitmap
          @sprite.visible = lost.visible
          lost.dispose unless lost.disposed?
        end
      end

      # The shadow of a box: black where the box moved by its depth would lie outside the box, down
      # and right of it, on strips of their own beside the box, so a see-through box shows what lies
      # under it as before and a large window costs a few small pictures, not one of its size.
      class ShadowSprite
        # How opaque a shadow draws, about a third.
        ALPHA = 80

        # How far a shadow lies from its box, right and down, in depths.
        SHIFT = [1, 1]

        # How far a shadow reaches past its box on every side, in depths.
        SPREAD = 0

        # The least depth whose outermost row and column draw at half the alpha, softening its edge.
        SOFT_FROM = 2

        # Makes a shadow that shows nothing until placed.
        #
        # @param viewport [Viewport, nil] The viewport its strips lie on, nil for the screen.
        def initialize(viewport)
          @viewport = viewport
          @strips = []
          @surfaces = []
        end

        # Tells the strips of a shadow, each [left, top, width, height] from the box's top left: the
        # box moved and grown by SHIFT and SPREAD, less the box.
        #
        # @param width [Integer] The box's width.
        # @param height [Integer] The box's height.
        # @param depth [Integer] The shadow's depth in pixels.
        # @return [Array<Array<Integer>>] The strips.
        def self.strips(width, height, depth)
          left, top, right, bottom = bounds(width, height, depth)
          strips = []
          strips << [left, top, right - left, -top] if top < 0
          strips << [left, height, right - left, bottom - height] if bottom > height
          upper = [top, 0].max
          lower = [bottom, height].min
          strips << [left, upper, -left, lower - upper] if left < 0
          strips << [width, upper, right - width, lower - upper] if right > width
          strips.select { |strip| strip[2] > 0 && strip[3] > 0 }
        end

        # Tells the edges of a whole shadow from its box's top left.
        #
        # @param width [Integer] The box's width.
        # @param height [Integer] The box's height.
        # @param depth [Integer] The shadow's depth in pixels.
        # @return [Array<Integer>] Its left, top, right and bottom.
        def self.bounds(width, height, depth)
          spread = SPREAD * depth
          left = SHIFT[0] * depth - spread
          top = SHIFT[1] * depth - spread
          [left, top, left + width + 2 * spread, top + height + 2 * spread]
        end

        # Places it beside a box, with new strips when the box's size or the depth changed, setting
        # only what changed, since this runs every frame.
        #
        # @param x [Integer] The box's left on the screen.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param depth [Integer] The shadow's depth in pixels, above 0.
        # @param z [Integer] Its depth among the pictures, right under the box's.
        # @param shift [Array<Integer>, nil] How far the box is drawn from its place, nil for not at all.
        # @param opacity [Integer] How opaque the box draws, 0 to 255.
        # @param shown [Boolean] Whether it shows.
        def place(x, y, width, height, depth, z, shift, opacity, shown)
          forget_freed
          lay_out(width, height, depth) unless width == @width && height == @height && depth == @depth
          @surfaces.each_with_index do |surface, index|
            strip = @strips[index]
            surface.place(x + strip[0], y + strip[1], strip[2], strip[3], z, nil, shift, opacity)
            paint(surface, strip) if surface.dirty
            surface.show(shown)
          end
        end

        # Shows or hides it.
        #
        # @param on [Boolean] Whether it shows.
        def show(on)
          @surfaces.each { |surface| surface.show(on) unless surface.disposed? }
        end

        # Frees its sprites and pictures.
        def dispose
          @surfaces.each(&:dispose)
          @surfaces.clear
        end

        private

        # Drops its strips once one of them was freed outside it, as at an F12 reset, so the next
        # placing makes them anew.
        def forget_freed
          return unless @surfaces.any? { |surface| surface.disposed? }

          dispose
          @width = nil
        end

        # Makes its strips for a box's size and a depth, one sprite each, every one drawn anew.
        #
        # @param width [Integer] The box's width.
        # @param height [Integer] Its height.
        # @param depth [Integer] The shadow's depth in pixels.
        def lay_out(width, height, depth)
          @width = width
          @height = height
          @depth = depth
          @strips = ShadowSprite.strips(width, height, depth)
          @edges = ShadowSprite.bounds(width, height, depth)
          @surfaces << SpriteSurface.new(nil, @viewport) while @surfaces.size < @strips.size
          @surfaces.pop.dispose while @surfaces.size > @strips.size
          @surfaces.each { |surface| surface.dirty = true }
        end

        # Draws a strip: black at ALPHA, and from SOFT_FROM on at half of it where the strip holds the
        # shadow's outermost column or row outside the box.
        #
        # @param surface [SpriteSurface] The strip's picture.
        # @param strip [Array<Integer>] The strip, see strips.
        def paint(surface, strip)
          picture = surface.bitmap
          picture.fill_rect(0, 0, picture.width, picture.height, Color.new(0, 0, 0, ALPHA))
          soften(picture, strip) if @depth >= SOFT_FROM
          surface.dirty = false
        end

        # Draws the shadow's outermost columns and rows outside the box at half the alpha, where they
        # cross a strip.
        #
        # @param picture [Bitmap] The strip's picture.
        # @param strip [Array<Integer>] The strip, see strips.
        def soften(picture, strip)
          half = Color.new(0, 0, 0, ALPHA / 2)
          left, top, right, bottom = @edges
          x, y, width, height = strip
          picture.fill_rect(right - 1 - x, 0, 1, height, half) if right > @width && right - 1 >= x && right - 1 < x + width
          picture.fill_rect(left - x, 0, 1, height, half) if left < 0 && left >= x && left < x + width
          picture.fill_rect(0, bottom - 1 - y, width, 1, half) if bottom > @height && bottom - 1 >= y && bottom - 1 < y + height
          picture.fill_rect(0, top - y, width, 1, half) if top < 0 && top >= y && top < y + height
        end
      end

      # A thin elbow line from a box to a map character, such as from a plate to the leader who
      # speaks for a companion not on the map: up or down from the box's edge to the character's
      # feet, then across to the character's side; across alone where the feet lie beside the box.
      # A dark edge runs along both its sides, so it reads on any ground.
      class LinkSprite
        # How far the line keeps from the box's corners, how thick it is, and how thick its dark edge
        # is at each side, in pixels.
        INSET = 24
        THICK = 2
        EDGE = 1

        # Makes a line that shows nothing until placed.
        #
        # @param viewport [Viewport, nil] The viewport its strips lie on, nil for the screen.
        def initialize(viewport)
          @viewport = viewport
          @strips = []
          @surfaces = []
          @color = nil
          @edge = nil
          @from = []
          @built = 0
        end

        # Tells how many times it laid its strips out, which it does only as the box, the character
        # or the color changed.
        #
        # @return [Integer] The count.
        attr_reader :built

        # Tells the strips of the line, each [left, top, width, height] on the screen.
        #
        # @param box [Array<Integer>] The box's left, top, width and height.
        # @param anchor [Hash] Where the character shows, see Game.anchor_of.
        # @return [Array<Array<Integer>>] The strips, none where the character stands on the box.
        def self.strips(box, anchor)
          x, y, width, height = box
          feet_x = anchor[:x].to_i
          feet_y = anchor[:y].to_i
          half = anchor[:width].to_i / 2
          beside = feet_x > x + width ? x + width : feet_x < x ? feet_x + half : nil
          if feet_y >= y && feet_y <= y + height
            return [] unless beside

            from = feet_x > x + width ? x + width : feet_x + half
            to = feet_x > x + width ? feet_x - half : x
            return to > from ? [[from, feet_y - THICK / 2, to - from, THICK]] : []
          end

          across = UI.within(feet_x, x + INSET, [x + width - INSET - THICK, x + INSET].max)
          edge = feet_y < y ? y : y + height
          straight = (feet_x - across).abs <= half
          reach = straight && feet_y > edge ? feet_y - anchor[:height].to_i : feet_y
          strips = [[across, [edge, reach].min, THICK, (reach - edge).abs]]
          return strips if straight

          side = feet_x > across ? feet_x - half : feet_x + half
          strips << [[across, side].min, feet_y - THICK / 2, (side - across).abs + THICK, THICK]
          strips.select { |strip| strip[2] > 0 && strip[3] > 0 }
        end

        # Places it from a box to a character, with new strips only when either moved or the color
        # changed, setting only what changed, since this runs every frame.
        #
        # @param x [Integer] The box's left on the screen.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param anchor [Hash, nil] Where the character shows, nil while it does not.
        # @param z [Integer] Its depth among the pictures, right under the box's.
        # @param color [Color] Its color.
        # @param edge [Color] The color of its dark edge.
        # @param opacity [Integer] How opaque the box draws, 0 to 255.
        # @param shown [Boolean] Whether it shows.
        def place(x, y, width, height, anchor, z, color, edge, opacity, shown)
          forget_freed
          return show(false) unless anchor

          lay_out(x, y, width, height, anchor, color, edge) unless same?(x, y, width, height, anchor, color) && edge.equal?(@edge)
          count = @strips.size
          @surfaces.each_with_index do |surface, index|
            edged = index < count
            strip = @strips[edged ? index : index - count]
            grow = edged ? EDGE : 0
            surface.place(strip[0] - grow, strip[1] - grow, strip[2] + 2 * grow, strip[3] + 2 * grow, z, nil, nil, opacity)
            paint(surface, edged ? @edge : @color) if surface.dirty
            surface.show(shown)
          end
        end

        # Shows or hides it.
        #
        # @param on [Boolean] Whether it shows.
        def show(on)
          @surfaces.each { |surface| surface.show(on) unless surface.disposed? }
        end

        # Frees its sprites and pictures.
        def dispose
          @surfaces.each(&:dispose)
          @surfaces.clear
          @strips = []
          @from.clear
        end

        private

        # Drops its strips once one of them was freed outside it, as at an F12 reset, so the next
        # placing makes them anew.
        def forget_freed
          dispose if @surfaces.any? { |surface| surface.disposed? }
        end

        # Tells whether the box, the character and the color are those its strips were laid out for.
        #
        # @param x [Integer] The box's left.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param anchor [Hash] Where the character shows.
        # @param color [Color] The color.
        # @return [Boolean] Whether they are.
        def same?(x, y, width, height, anchor, color)
          from = @from
          from.size == 8 && from[0] == x && from[1] == y && from[2] == width && from[3] == height && from[4] == anchor[:x] &&
            from[5] == anchor[:y] && from[6] == anchor[:width] && from[7] == anchor[:height] && color.equal?(@color)
        end

        # Lays its strips out for a box and a character in a color, two sprites each, every one drawn
        # anew: first the dark edges of all strips, then their lines, made again in that order once
        # the count of strips changed, since sprites of one depth stack in the order they were made.
        #
        # @param x [Integer] The box's left.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param anchor [Hash] Where the character shows.
        # @param color [Color] The color.
        # @param edge [Color] The color of the dark edge.
        def lay_out(x, y, width, height, anchor, color, edge)
          @from.replace([x, y, width, height, anchor[:x], anchor[:y], anchor[:width], anchor[:height]])
          @built += 1
          strips = LinkSprite.strips([x, y, width, height], anchor)
          @strips = strips
          @color = color
          @edge = edge
          unless @surfaces.size == 2 * strips.size
            @surfaces.each(&:dispose)
            @surfaces = Array.new(2 * strips.size) { SpriteSurface.new(nil, @viewport) }
          end
          @surfaces.each { |surface| surface.dirty = true }
        end

        # Fills a strip's picture in a color.
        #
        # @param surface [SpriteSurface] The strip's picture.
        # @param color [Color] The color.
        def paint(surface, color)
          picture = surface.bitmap
          picture.fill_rect(0, 0, picture.width, picture.height, color)
          surface.dirty = false
        end
      end

      # Where a Canvas draws into a window skin: the skin, and where the screen's top left lies on it
      # for the Window's place, so a part of the skin lies where the canvas is told.
      SkinSurface = Struct.new(:bitmap, :x, :y)

      # The game window a framework Window is underneath, so the game's skin, the theme's dress and the
      # opening work on it as on any game window. Its theme is the Window's; a Window with a border or
      # a background of its own wears a skin painted with them over its theme's (wear_own_look).
      if defined?(::Window_Base)
        class Frame < ::Window_Base
          # Makes the window, closed and hidden until its Window has a place.
          #
          # @param component [Window] The framework Window it is.
          def initialize(component)
            @component = component
            @own_skin = nil
            @own_key = nil
            super(0, 0, 32, 32)
            self.back_opacity = back_opacity
            self.openness = 0
            self.visible = false
          end

          # Sets how opaque its background is: the Window's :back_opacity when it has one, else the
          # alpha of its own background, which the theme's dress does not overwrite.
          #
          # @param value [Integer] The opacity the game or the theme asks for.
          def back_opacity=(value)
            @asked_opacity = value
            own = @component.back_opacity
            own = @component.skin_back_opacity if own.nil?
            super(own.nil? ? value : UI.within(own.to_i, 0, Component::OPAQUE))
          end

          # Wears a skin painted in the Window's own border and background, over the skin of its
          # theme, while it has either and a place; else the skin of its theme again. Its own skin
          # wears no tone, which the game's update puts back on every frame. Called after every dress
          # of the theme, so it makes no objects while nothing it wears changed: its look, the preset
          # Theme.wear_skin put on it (@mf_worn), the colors and whether it draws enabled.
          def wear_own_look
            look = @component.rect ? @component.skin_look : nil
            return if look.nil? && @own_key.nil?

            enabled = @component.draws_enabled?
            unless look.equal?(@own_look) && @mf_worn.equal?(@own_worn) && Theme.serial == @own_serial && enabled == @own_enabled
              @own_look = look
              @own_worn = @mf_worn
              @own_serial = Theme.serial
              @own_enabled = enabled
              renew_own_skin(look, enabled)
            end
            self.tone.set(SpriteSurface.untoned) if @own_skin
          end

          # Frees its own skin with the window.
          def dispose
            super
            @own_skin.dispose if @own_skin && !@own_skin.disposed?
            @own_skin = nil
          end

          private

          # Paints its own skin anew, or gives it the skin of its theme again, when what it wears
          # differs from what it last wore.
          #
          # @param look [Array, nil] The look, as Window#skin_look tells; nil for the theme's skin.
          # @param enabled [Boolean] Whether its Window draws enabled.
          def renew_own_skin(look, enabled)
            base = theme_skin
            key = look ? [Pictures.id_of(base), Theme.serial, enabled] + look.map { |each| plain_value(each) } : nil
            return if key == @own_key

            @own_key = key
            painted = key ? paint_own_skin(base, look) : nil
            self.windowskin = painted || base
            @own_skin.dispose if @own_skin && !@own_skin.disposed?
            @own_skin = painted
            self.back_opacity = @asked_opacity || back_opacity
          end

          # Tells the skin the theme gives it: its preset's, else the game's own.
          #
          # @return [Bitmap] The skin.
          def theme_skin
            preset = Theme.worn(ui_theme)
            Theme.skin_for(Theme.palette(preset ? ui_theme : false))
          end

          # Paints a skin from the theme's: the background's square in the background's color, opaque,
          # since back_opacity carries its alpha, without the pattern; the frame's borders in the
          # border, at most the skin's border band deep. :theme keeps the theme's part, false leaves it
          # empty.
          #
          # @param base [Bitmap] The theme's skin.
          # @param look [Array] The background, the border and its width, as Window#skin_look tells.
          # @return [Bitmap] The skin.
          def paint_own_skin(base, look)
            background, border, width = look
            skin = Bitmap.new(Theme::SKIN_SIDE, Theme::SKIN_SIDE)
            skin.blt(0, 0, base, base.rect)
            rect = @component.rect
            canvas = Canvas.new(@component, SkinSurface.new(skin, rect.x, rect.y))
            unless background.nil? || background == :theme
              skin.clear_rect(*Theme::SKIN_BACK)
              skin.clear_rect(*Theme::SKIN_PATTERN)
              unless background == false
                color = canvas.color(background)
                skin.fill_rect(*(Theme::SKIN_BACK + [Color.new(color.red, color.green, color.blue, Component::OPAQUE)]))
              end
            end
            paint_own_frame(skin, canvas, border, width) unless border.nil? || border == :theme
            skin
          end

          # Clears the borders of a skin's frame square, keeping the scroll arrows in its middle, and
          # draws a border along them.
          #
          # @param skin [Bitmap] The skin.
          # @param canvas [Canvas] A canvas on the skin.
          # @param border [Object] The border: a color, :shade or false.
          # @param width [Integer] Its pixels.
          def paint_own_frame(skin, canvas, border, width)
            x, y, side = Theme::SKIN_FRAME[0], Theme::SKIN_FRAME[1], Theme::SKIN_FRAME[2]
            band = Theme::SKIN_BORDER
            skin.clear_rect(x, y, side, band)
            skin.clear_rect(x, y + side - band, side, band)
            skin.clear_rect(x, y + band, band, side - 2 * band)
            skin.clear_rect(x + side - band, y + band, band, side - 2 * band)
            canvas.border(x, y, side, side, border, [width, band].min, :of => :edge)
          end

          # Turns a color or a look into a value that compares by what it holds.
          #
          # @param value [Object] The value.
          # @return [Object] The value, a Color as its red, green, blue and alpha.
          def plain_value(value)
            value.is_a?(Color) ? [value.red, value.green, value.blue, value.alpha] : value
          end

          public

          # Tells the window's theme, which the theme's dress reads: the Window's.
          #
          # @return [Boolean, String, Theme::Preset] The theme, see Component#theme_value.
          def ui_theme
            @component.theme_value
          end
        end
      end

      # A picture the components of a Window draw on: the contents of its game window, whose frame and
      # background the game draws in the theme's skin.
      class WindowSurface
        include Spots

        # @return [Frame] The game window.
        attr_reader :frame

        # Makes the game window of a Window, closed and hidden.
        #
        # @param component [Window] The Window.
        def initialize(component)
          @component = component
          @frame = Frame.new(component)
          @dirty = true
          @shown = false
          @inset = MARGIN
        end

        # Tells its picture.
        #
        # @return [Bitmap] The window's contents.
        def bitmap
          @frame.contents
        end

        # Tells the viewport its window lies on: none, a framework window lies on the screen.
        #
        # @return [nil] Always nil.
        def viewport
          nil
        end

        # Tells where its picture starts where its components are laid out: inside the window's
        # padding, before the window is drawn shifted.
        #
        # @return [Integer] Its left.
        def x
          @frame.x + @frame.padding - (@shift ? @shift[0] : 0)
        end

        # Tells where its picture starts where its components are laid out.
        #
        # @return [Integer] Its top.
        def y
          @frame.y + @frame.padding - (@shift ? @shift[1] : 0)
        end

        # Puts the window at a place, with new contents when its size changed, its back leaving out
        # the places of the cutouts it holds where the engine's classes allow it.
        #
        # Its padding stays MARGIN short of the least room the Window keeps on any side, since the game
        # cuts the contents at the padding and would cut the outline of a text at the edge of what the
        # Window holds.
        #
        # @param x [Integer] Its left on the screen.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width, its frame included.
        # @param height [Integer] Its height.
        # @param z [Integer] Its depth.
        # @param _clip [Rect, nil] Unused, a window shows whole.
        # @param shift [Array<Integer>, nil] How far the window is drawn from its place, nil for not at all.
        # @param opacity [Integer, nil] How opaque it is drawn, nil for whole.
        def place(x, y, width, height, z, _clip, shift = nil, opacity = nil)
          fade(opacity || Component::OPAQUE)
          @shift = shift
          x += shift[0] if shift
          y += shift[1] if shift
          @frame.move(x, y, width, height) unless @frame.x == x && @frame.y == y && @frame.width == width && @frame.height == height
          room = @component.frame_room
          padding = room > MARGIN ? room - MARGIN : 0
          @inset = room - padding
          @frame.padding = padding unless @frame.padding == padding
          inner_width = width - 2 * padding > 1 ? width - 2 * padding : 1
          inner_height = height - 2 * padding > 1 ? height - 2 * padding : 1
          contents = @frame.contents
          unless contents && !contents.disposed? && contents.width == inner_width && contents.height == inner_height
            contents.dispose if contents && !contents.disposed?
            @frame.contents = Bitmap.new(inner_width, inner_height)
            @dirty = true
          end
          @frame.z = z
          @frame.mf_back_holes = @component.back_holes if @frame.respond_to?(:mf_back_holes=)
        end

        # Tells what of the screen lies inside the room the Window keeps, which the parts it holds are
        # cut to, in one rectangle it keeps for every frame.
        #
        # @return [Rect] The rectangle.
        def clip
          width = bitmap.width - 2 * @inset
          height = bitmap.height - 2 * @inset
          (@clip ||= Rect.new(0, 0, 0, 0)).set(x + @inset, y + @inset, width > 0 ? width : 0, height > 0 ? height : 0)
          @clip
        end

        # Draws the window and its contents at an opacity, as a root fading in or out does.
        #
        # @param opacity [Integer] How opaque, 0 to 255.
        def fade(opacity)
          return if opacity == (@opacity || Component::OPAQUE)

          @opacity = opacity
          @frame.opacity = opacity
          @frame.contents_opacity = opacity
        end

        # Shows the window, opening it the first time, or hides it.
        #
        # @param on [Boolean] Whether it shows.
        def show(on)
          @frame.visible = on
          @frame.open if on && !@shown
          @shown = on
        end

        # Moves the window on by a frame: its opening, its tone and the theme's dress.
        def update
          @frame.update
        end

        # Tells whether the window is open whole, so the parts it holds on sprites may show.
        #
        # @return [Boolean] Whether it is.
        def ready?
          @frame.openness >= 255
        end

        # Frees the window and its contents.
        def dispose
          @frame.dispose unless @frame.disposed?
        end

        # Tells whether the viewport its window lies on was freed: a framework window lies on none.
        #
        # @return [Boolean] Whether it was.
        def viewport_freed?
          UI.freed?(@frame.viewport)
        end
      end
    end

    # Once the game runs, the framework's sprites leave a viewport before the game frees it.
    Run.on_start("viewport sprites") { Mod_Framework::UI::Engine::ViewportSprites.install }
    Run.on_close("viewport sprites") { Mod_Framework::UI::Engine::ViewportSprites.log_again }
  end
end
