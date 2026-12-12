#----------------------------------------------------------------
#  screen_layer.rbx
#
#  Changelog:
#      Paulinchen  2026-12-12: Told the factor an object draws at
#      Paulinchen  2026-11-18: Told whether the running game screen opened at the canvas and share it would open at now
#                            - Drew only the windows that show anew at a size change
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module Screen
    # The scale layer: the factor between the game's 640x480 and the canvas, and the arithmetic
    # every drawing class uses to turn the game's sizes into the canvas' pixels.
    #
    # A bitmap loaded from a file holds the picture's own pixels (scale 1); one made by size holds
    # factor times as many in each direction and reports the size asked for. A Sprite or Plane
    # shows its bitmap zoomed by the factor over the bitmap's scale.
    #
    # Three spaces share the canvas: the game's, 640x480 at the factor; the UI's, a screen larger by
    # one over the share at the factor times the share; and the world's, the map's, a screen larger
    # by one over the zoom at the factor times the zoom. Every Sprite, Viewport, Plane and Window
    # belongs to the space it was made in, a sprite or plane made into a world's viewport to the
    # world, a picture never. The game's screens run in the UI's space at the share they opened at,
    # which their objects keep; the framework's objects follow the share picked.
    module Layer
      # The most pixels a bitmap made by size holds; a bigger one takes a smaller scale.
      #
      # @remarks The engine makes a bitmap of any size its process has one free block of memory for,
      #   which the game without the 4 GB patch has about 100 MB of on the Field at 1920x1080.
      MOST_PIXELS = 4096 * 4096

      # The classes whose objects take the factor anew when it changes, in that order.
      SCALED_CLASSES = %w[Viewport Sprite Plane Window]

      # The factor between the canvas and 640x480.
      @factor ||= 1

      # The canvas, the engine's screen size.
      @canvas ||= [LOGICAL_WIDTH, LOGICAL_HEIGHT]

      # Whether the layer runs: above 640x480 or while the map is zoomed.
      @on ||= false

      # The size Graphics reports.
      @logical ||= [LOGICAL_WIDTH, LOGICAL_HEIGHT]

      # Above zero while Graphics reports the canvas' real size, see real_sizes.
      @real_sizes ||= 0

      # Above zero while bitmaps made by size keep scale 1, see plain.
      @plain ||= 0

      # The share of the factor the UI draws at, as picked.
      @picked_share ||= 1

      # The share in use: the one picked, 1 while the factor is 1.
      @share ||= 1

      # The space of the code that runs now, see enter: the UI's depth, above zero in the UI's code;
      # the share of the game's screen whose code runs, nil outside one; whether the code is the
      # world's; and what Graphics tells the UI's code instead of its screen, see in_band,
      # in_game_screen and in_told.
      @ui_depth ||= 0
      @scene_share ||= nil
      @world_mode ||= false
      @band ||= nil
      @game_screen ||= nil
      @told ||= nil

      # The share and the canvas the game's screen open now opened at, nil before the first opened.
      @screen_share ||= nil
      @screen_canvas ||= nil

      # The zoom of the world's space, as it shows now.
      @zoom ||= 1

      # The pictures of the world's screen made anew for a zoom since the count was last taken.
      @remade ||= 0

      # The objects of the world's space, which take its factor anew as the zoom changes.
      @world ||= []

      # The objects the world held after it was last cleared of freed ones.
      @world_kept ||= 0

      class << self
        # The factor between the canvas and 640x480.
        attr_reader :factor

        # The canvas, [width, height].
        attr_reader :canvas

        # The size Graphics reports, [width, height].
        attr_reader :logical

        # The share of the factor the UI draws at, 1 while the factor is 1.
        attr_reader :share

        # The zoom of the world's space, as it shows now.
        attr_reader :zoom
      end

      # Tells whether the code that runs now is the UI's.
      #
      # @return [Boolean] Whether it is.
      def self.ui?
        @ui_depth > 0
      end

      # Runs a block in a space: the UI's at the share picked, as the framework's code, or the game's
      # even inside the UI's or the world's.
      #
      # @param ui [Boolean] Whether the block runs in the UI's space.
      # @return [Object] What the block answers.
      def self.in_space(ui)
        enter(ui ? @ui_depth + 1 : 0, false, nil) { yield }
      end

      # Runs a block of the game's screens in the UI's space at a share fixed for the screen, which
      # what it makes keeps, so a screen open while the share changes keeps its layout.
      #
      # @param share [Numeric] The share.
      # @return [Object] What the block answers.
      def self.in_scene(share)
        enter(@ui_depth + 1, false, share) { yield }
      end

      # Runs a block in the world's space, where Graphics tells the world's screen at the zoom now and
      # the sprites made belong to the world.
      #
      # @return [Object] What the block answers.
      def self.in_world
        enter(0, true, nil) { yield }
      end

      # Runs a block in the framework's own space, the UI's at the share picked.
      #
      # @return [Object] What the block answers.
      def self.in_ui
        in_space(true) { yield }
      end

      # Runs a block with the code's space set, Graphics telling that space's whole screen.
      #
      # @remarks The old values stay in locals, since the framework enters a space several times a
      #   frame and an idle frame makes as few objects as it can.
      # @param depth [Integer] The UI's depth, 0 for the game's or the world's code.
      # @param world [Boolean] Whether the code is the world's.
      # @param scene [Numeric, nil] The share of a game screen's code, nil for none.
      # @return [Object] What the block answers.
      def self.enter(depth, world, scene)
        kept_depth = @ui_depth
        kept_world = @world_mode
        kept_scene = @scene_share
        kept_band = @band
        kept_screen = @game_screen
        kept_told = @told
        @ui_depth = depth
        @world_mode = world
        @scene_share = scene
        @band = @game_screen = @told = nil
        yield
      ensure
        @ui_depth = kept_depth
        @world_mode = kept_world
        @scene_share = kept_scene
        @band = kept_band
        @game_screen = kept_screen
        @told = kept_told
      end

      # Runs a game screen's whole life in the UI's space at the share picked now.
      #
      # @param scene [Object] The screen.
      # @return [Object] What the block answers.
      def self.run_scene(scene)
        kept = @screen_share
        @screen_share = @share
        unless @share == @logged_share
          @logged_share = @share
          Screen.log("#{scene.class.name} opened at UI Size #{Screen.ui_size}: the game's screens draw at " \
                     "#{factor_of(true).round(4)} in #{screen(true, @share).join('x')}")
        end
        in_scene(@share) { yield }
      ensure
        @screen_share = kept
        @screen_canvas = kept_canvas
      end

      # Tells the share the game's screen open now opened at.
      #
      # @return [Numeric] The share; the one picked before a screen opened.
      def self.screen_share
        @screen_share || @share
      end

      # Runs a block in the space an object belongs to, at its share.
      #
      # @param object [Sprite, Viewport, Plane, Window] The object.
      # @return [Object] What the block answers.
      def self.in_space_of(object)
        return in_space(false) { yield } unless object.respond_to?(:mf_share)
        return in_scene(object.mf_share) { yield } if object.mf_share

        in_space(object.mf_ui?) { yield }
      end

      # Runs a block in the space an object belongs to unless the code runs in it already.
      #
      # @param object [Sprite, Viewport, Plane, Window] The object.
      # @return [Object] What the block answers.
      def self.in_own_space(object)
        if object.mf_world?
          @world_mode ? yield : in_world { yield }
        elsif object.mf_ui?
          ui? && space_share == share_of(object) ? yield : in_space_of(object) { yield }
        else
          ui? ? in_space(false) { yield } : yield
        end
      end

      # Tells the share of the code that runs now.
      #
      # @return [Numeric] 1 for the game's or the world's code, the screen's share for a game
      #   screen's, the share picked for the framework's.
      def self.space_share
        @ui_depth > 0 ? (@scene_share || @share) : 1
      end

      # Tells the share of the game's screen whose code runs now.
      #
      # @return [Numeric, nil] The share, nil outside a game screen's code.
      def self.scene_share
        @ui_depth > 0 ? @scene_share : nil
      end

      # Tells the share an object's pixels are at.
      #
      # @param object [Object] A Sprite, Viewport, Plane or Window, or anything else, whose places
      #   are the game's.
      # @return [Numeric] 1 for the game's, its screen's for a game screen's, the share picked for
      #   the framework's.
      def self.share_of(object)
        return 1 unless object.respond_to?(:mf_ui?) && object.mf_ui?

        object.mf_share || @share
      end

      # Turns a length from the pixels of one share into those of another.
      #
      # @param value [Numeric] The length.
      # @param from [Numeric] The share it is in.
      # @param to [Numeric] The share it goes to.
      # @return [Numeric] The length, rounded when it changes.
      def self.between(value, from, to)
        from == to || !value.is_a?(Numeric) ? value : (value * from / to.to_f).round
      end

      # Tells the space an object made now belongs to: in a game screen's code an object made into a
      # viewport takes the viewport's, else the code's.
      #
      # @param object [Sprite, Plane] The object.
      # @param viewport [Viewport, nil] Its viewport.
      # @return [Array] Whether it is the UI's, its fixed share or nil, and whether it is the world's.
      def self.space_for(object, viewport)
        if @ui_depth > 0 && @scene_share && viewport.respond_to?(:mf_share)
          return [viewport.mf_ui?, viewport.mf_share, viewport.mf_world? && !on_screen?(object)]
        end
        [ui?, scene_share, world_member?(object, viewport)]
      end

      # Tells whether an object stays on the screen whatever its viewport: a picture, or a sprite of
      # the framework's tilemap, which places itself.
      #
      # @param object [Object] The object.
      # @return [Boolean] Whether it does.
      def self.on_screen?(object)
        object.is_a?(CanvasSprite) || (defined?(::Sprite_Picture) && object.is_a?(::Sprite_Picture)) ? true : false
      end

      # Tells whether an object made now belongs to the world: made in the world's space or into a
      # viewport of it, unless the framework's code makes it or it stays on the screen.
      #
      # @param object [Object] The Sprite, Plane or Tilemap.
      # @param viewport [Viewport, nil] Its viewport.
      # @return [Boolean] Whether it does.
      def self.world_member?(object, viewport)
        return false if (ui? && !@scene_share) || on_screen?(object)
        return true if @world_mode

        viewport.respond_to?(:mf_world?) && viewport.mf_world? ? true : false
      end

      # Runs a block of a window in the message band, the middle LOGICAL_WIDTH of the UI's screen,
      # with Graphics telling the band's width and the window's left in the band's pixels.
      #
      # @param window [Window, nil] The window, nil for a block that only measures.
      # @param made [Boolean] Whether the block makes the window, which has no left before it.
      # @return [Object] What the block answers.
      def self.in_band(window, made = false)
        margin = band_margin
        return yield if margin == 0

        window.x -= margin if window && !made
        @band = true
        begin
          yield
        ensure
          @band = nil
          window.x += margin if window && !window.disposed?
        end
      end

      # Runs a block of the UI's code with Graphics telling the game's screen, for a game screen's
      # code that places the game's art, while what it makes stays in its space.
      #
      # @return [Object] What the block answers.
      def self.in_game_screen
        kept = @game_screen
        @game_screen = true
        yield
      ensure
        @game_screen = kept
      end

      # Runs a block of the UI's code with Graphics telling the game's width, its height or both,
      # for a game screen's code that lays a window out for 640x480.
      #
      # @param width [Boolean] Whether Graphics tells the game's width.
      # @param height [Boolean] Whether Graphics tells the game's height.
      # @return [Object] What the block answers.
      def self.in_told(width, height)
        kept = @told
        @told = [width ? @logical[0] : nil, height ? @logical[1] : nil]
        yield
      ensure
        @told = kept
      end

      # Tells how far the message band lies from the left of the screen of the code that runs now.
      #
      # @return [Integer] The pixels, 0 outside the UI's code, inside a band, or on a screen no wider
      #   than the band.
      def self.band_margin
        return 0 if @band || @ui_depth == 0

        width = screen_side(0)
        width > LOGICAL_WIDTH ? (width - LOGICAL_WIDTH) / 2 : 0
      end

      # Tells whether the code that runs now is the world's.
      #
      # @return [Boolean] Whether it is.
      def self.world?
        @world_mode
      end

      # Tells the world's screen at the zoom now in its own pixels, the game's at 100%.
      #
      # @return [Array<Integer>] Its width and height.
      def self.world_screen
        @zoom == 1 ? @logical : [(@logical[0] / @zoom).round, (@logical[1] / @zoom).round]
      end

      # Tells whether a bitmap made now by size is a picture of the world's screen: made in the
      # world's code at the world's screen size.
      #
      # @param width [Numeric] Its width.
      # @param height [Numeric] Its height.
      # @return [Boolean] Whether it is.
      def self.world_screen_sized?(width, height)
        @world_mode && [width.to_i, height.to_i] == world_screen
      end

      # Tells and resets how many pictures of the world's screen were made anew for a zoom.
      #
      # @return [Integer] How many since the last call.
      def self.take_remade
        remade = @remade
        @remade = 0
        remade
      end

      # Tells the factor of a space.
      #
      # @param ui [Boolean] Whether it is the UI's space.
      # @param world [Boolean] Whether it is the world's, which wins.
      # @param share [Numeric, nil] The UI's share, nil for the one picked.
      # @return [Numeric] The factor, the UI's times the share, the world's times the zoom.
      def self.factor_of(ui, world = false, share = nil)
        return @factor * @zoom if world && @zoom != 1
        return @factor unless ui

        share ||= @share
        share == 1 ? @factor : @factor * share
      end

      # Tells the factor an object draws at on the canvas.
      #
      # @param object [Object] A Sprite, Viewport, Plane or Window, or anything else, which draws at
      #   the game's factor.
      # @return [Numeric] The factor, see factor_of.
      def self.object_factor(object)
        return @factor unless object.respond_to?(:mf_ui?)

        factor_of(object.mf_ui?, object.mf_world?, object.mf_share)
      end

      # Tells the factor of the code that runs now.
      #
      # @return [Numeric] The factor, see factor_of.
      def self.current_factor
        factor_of(ui?, false, scene_share)
      end

      # Tells the UI's factor.
      #
      # @return [Numeric] The factor times the share.
      def self.ui_factor
        factor_of(true)
      end

      # Tells whether the map's tiles take the framework's tilemap: above 640x480, or while the world
      # is zoomed or zooms.
      #
      # @return [Boolean] Whether they do.
      def self.own_tilemap?
        @factor != 1 || MapZoom.away?
      end

      # Keeps an object of the world's, clearing the freed ones once the list doubled.
      #
      # @param object [Sprite, Plane, Viewport] The object.
      def self.adopt(object)
        @world << object
        clear_world if @world.size > 2 * @world_kept + 64
      end

      # Drops the freed objects from the world's list.
      def self.clear_world
        @world.reject! { |object| freed?(object) }
        @world_kept = @world.size
      end

      # Tells whether an object was freed.
      #
      # @remarks A Viewport has no disposed?; a freed one fails with RGSSError as it is read.
      # @param object [Sprite, Plane, Viewport] The object.
      # @return [Boolean] Whether it was.
      def self.freed?(object)
        return object.disposed? if object.respond_to?(:disposed?)

        object.mf_native_ox
        false
      rescue RGSSError
        true
      end

      # Shows the world at a zoom: sets every object of the world's at its factor and makes its
      # sprites' pictures of the world's screen anew; one that fails is logged by its class once.
      #
      # @param zoom [Numeric] The zoom.
      # @return [Integer] How many objects took it.
      def self.rezoom(zoom)
        turn_on unless @on
        @zoom = zoom
        clear_world
        failed = {}
        in_space(false) do
          @world.each do |object|
            begin
              object.mf_scaled
              @remade += 1 if object.is_a?(::Sprite) && object.mf_fit_screen
            rescue StandardError => error
              failed[object.class.name] ||= error
            end
          end
        end
        failed.each { |name, error| Screen.log("could not set a #{name} to the zoom #{zoom.round(4)}: #{Screen.failure(error)}") }
        turn_off if zoom == 1 && @factor == 1
        @world.size - failed.size
      end

      # Runs a block with the world's zoom taken as another, nothing drawn anew.
      #
      # @param zoom [Numeric] The zoom.
      # @return [Object] What the block answers.
      def self.with_zoom(zoom)
        kept = @zoom
        @zoom = zoom
        yield
      ensure
        @zoom = kept
      end

      # Tells the screen of a space, in its own pixels.
      #
      # @param ui [Boolean] Whether it is the UI's space.
      # @param share [Numeric, nil] The UI's share, nil for the share picked.
      # @return [Array<Integer>] Its width and height.
      def self.screen(ui = ui?, share = nil)
        return @logical unless ui

        share ||= @share
        share == 1 ? @logical : [(@logical[0] / share).round, (@logical[1] / share).round]
      end

      # Tells the width or height of the screen the code that runs now sees: the game's to the game's
      # code, the message band's inside it, the game's where in_told tells it, else its space's.
      #
      # @param axis [Integer] 0 for the width, 1 for the height.
      # @return [Integer] The width or height.
      def self.screen_side(axis)
        return @logical[axis] if @ui_depth == 0 || @game_screen
        return @told[axis] if @told && @told[axis]
        return LOGICAL_WIDTH if axis == 0 && @band

        share = @scene_share || @share
        share == 1 ? @logical[axis] : (@logical[axis] / share).round
      end

      # Tells the width or height Graphics reports to the code that runs now: the world's to the
      # world's code while zoomed, else the screen's, see screen_side.
      #
      # @param axis [Integer] 0 for the width, 1 for the height.
      # @return [Integer, nil] The width or height, nil for the engine's own.
      def self.graphics_side(axis)
        return world_screen[axis] if @world_mode && @zoom != 1
        return nil if !@on || @real_sizes > 0

        screen_side(axis)
      end

      # Takes the share picked without drawing anything anew, for the start, whose size change draws.
      #
      # @param picked [Numeric] A value of UI_SIZES.
      def self.pick_share(picked)
        @picked_share = picked
        @share = @factor == 1 ? 1 : picked
      end

      # Changes the share the UI draws at and draws the UI anew at it; a game screen open keeps its
      # share.
      #
      # @param picked [Numeric] A value of UI_SIZES.
      # @return [Boolean] Whether the share in use changed.
      def self.reshare(picked)
        before = [@share, ui_factor, screen(true)]
        pick_share(picked)
        if @share == before[0]
          Screen.log("UI Size #{UI_SIZES.key(picked)} picked; the UI keeps drawing at #{before[1].round(4)} in " \
                     "#{before[2].join('x')}#{@factor == 1 ? ', since 640x480 draws it at Large' : ''}")
          return false
        end

        @failures = 0
        counts = @on ? scale_classes(true) : "nothing, the layer is off"
        Screen.log("UI Size #{Screen.ui_size}: the UI went from #{before[1].round(4)} in #{before[2].join('x')} to " \
                   "#{ui_factor.round(4)} (#{@factor} times #{@share}) in #{screen(true).join('x')}; set " \
                   "#{counts}#{@failures == 0 ? '' : ", #{@failures} objects failed"}")
        Screen.changed
        true
      end

      # Tells whether the layer runs.
      #
      # @return [Boolean] Whether it does.
      def self.on?
        @on
      end

      # Runs a block while Graphics reports the canvas' real size, for Fullscreen++, which sizes the
      # game's window from Graphics.width and height.
      #
      # @return [Object] What the block answers.
      def self.real_sizes
        @real_sizes += 1
        yield
      ensure
        @real_sizes -= 1
      end

      # Runs a block while bitmaps made by size keep scale 1, for scratch bitmaps of the framework.
      #
      # @return [Object] What the block answers.
      def self.plain
        @plain += 1
        yield
      ensure
        @plain -= 1
      end

      # Tells the scale a bitmap made by size takes.
      #
      # @param width [Numeric] Its width.
      # @param height [Numeric] Its height.
      # @param ui [Boolean] Whether it is made in the UI's space.
      # @param share [Numeric, nil] The UI's share, nil for the share picked.
      # @return [Numeric] The space's factor, less for a huge bitmap but never less than 1 or the
      #   factor below 1; 1 while the layer is off.
      def self.bitmap_scale(width, height, ui = ui?, share = scene_share)
        factor = factor_of(ui, false, share)
        return 1 if factor == 1 || @plain > 0 || !@on

        area = width.to_f * height
        return 1 if area <= 0
        return factor if area * factor * factor <= MOST_PIXELS

        [Math.sqrt(MOST_PIXELS / area), [factor, 1].min].max
      end

      # Tells the scale a bitmap tries after the engine could not make it at a scale: the one of half
      # the pixels, 1 at the least, and no larger than the scale itself.
      #
      # @param scale [Numeric] The scale that failed.
      # @return [Numeric] The smaller scale.
      def self.smaller_scale(scale)
        [scale / Math.sqrt(2), [scale, 1].min].max
      end

      # Turns a length of the game's into the canvas' pixels.
      #
      # @param value [Numeric] The length.
      # @param scale [Numeric] The scale.
      # @return [Numeric] The length times the scale, rounded; the value itself at scale 1.
      def self.real(value, scale = @factor)
        scale == 1 ? value : (value * scale).round
      end

      # Turns a zoom of the game's into the engine's for a bitmap's scale.
      #
      # @param value [Numeric] The zoom.
      # @param factor [Numeric] The object's factor.
      # @param scale [Numeric] The bitmap's scale.
      # @return [Numeric] The zoom times the factor over the scale; the value itself where they match.
      def self.zoomed(value, factor, scale)
        scale == factor ? value : value * factor / scale.to_f
      end

      # Turns a box of the game's into the canvas' pixels by its edges, so boxes side by side stay
      # side by side; a box with room keeps a pixel at least, so a line below scale 1 never vanishes.
      #
      # @param x [Numeric] Its left.
      # @param y [Numeric] Its top.
      # @param width [Numeric] Its width.
      # @param height [Numeric] Its height.
      # @param scale [Numeric] The scale.
      # @return [Array<Integer>] x, y, width and height.
      def self.box(x, y, width, height, scale)
        left = (x * scale).round
        top = (y * scale).round
        real_width = ((x + width) * scale).round - left
        real_height = ((y + height) * scale).round - top
        [left, top, real_width < 1 && width > 0 ? 1 : real_width, real_height < 1 && height > 0 ? 1 : real_height]
      end

      # Turns a box into a Rect of the canvas' pixels.
      #
      # @param rect [Rect] The box.
      # @param scale [Numeric] The scale.
      # @return [Rect] The box scaled.
      def self.rect(rect, scale)
        scale == 1 ? rect : ::Rect.new(*box(rect.x, rect.y, rect.width, rect.height, scale))
      end

      # Changes the factor and the canvas and draws every object and the framework's parts anew at
      # them.
      #
      # @param factor [Numeric] The new factor.
      # @param canvas [Array<Integer>] The new canvas.
      def self.resize(factor, canvas)
        @complete = false
        turn_on unless @on
        real_sizes { Graphics.mf_native_resize_screen(*canvas) }
        @factor = factor
        @canvas = canvas
        pick_share(@picked_share)
        @failures = 0
        in_space(false) do
          Screen.log("set #{scale_classes(false)} to factor #{factor}, the UI's to #{ui_factor.round(4)}, switched " \
                     "#{Tilemap.switch_all} tilemaps")
          drawn, kept, hidden = redraw_windows
          Screen.log("drew the contents of #{drawn} windows anew; #{kept} windows keep their picture stretched; " \
                     "#{hidden} hidden windows keep it until they draw again")
        end
        Brightness.follow_factor
        @failures += Screen.changed
        @complete = @failures == 0
        turn_off if factor == 1 && @zoom == 1
      end

      # Tells whether the last change of the factor reached every object.
      #
      # @return [Boolean] Whether it did; true before the first change.
      def self.complete?
        @complete != false
      end

      # Gives every live window whose contents hold another scale contents at the factor, the old
      # picture copied in, and has a window that shows and draws itself whole by refresh draw them
      # anew.
      #
      # @remarks A hidden window is not refreshed, since an idle window's refresh may need data it
      #   lacks or take from a queue, such as the medal window's; its next own drawing is sharp.
      # @return [Array<Integer>] How many windows were drawn anew, how many that show kept their
      #   picture, and how many hidden ones kept it.
      def self.redraw_windows
        drawn = kept = hidden = 0
        ObjectSpace.each_object(::Window) do |window|
          next if window.disposed?

          old = window.contents
          next if old.nil? || old.disposed? ||
                  old.mf_scale_value == bitmap_scale(old.width, old.height, window.mf_ui?, window.mf_share)

          first = copy_of(old, window)
          window.contents = first
          refreshes = window.is_a?(::Window_Base) && window.respond_to?(:refresh) && window.method(:refresh).arity <= 0
          if !shows?(window)
            hidden += 1
          elsif refreshes && in_space_of(window) { redraw_window(window) }
            drawn += 1
          else
            if refreshes && !window.disposed?
              window.contents = copy_of(old, window)
              first.dispose unless first.disposed?
            end
            kept += 1
          end
          old.dispose if old.mf_by_size?
        end
        [drawn, kept, hidden]
      end

      # Tells whether any of a window's contents show: it is visible, open at least a little and its
      # contents not faded out.
      #
      # @param window [Window] The window.
      # @return [Boolean] Whether they show.
      def self.shows?(window)
        window.visible && window.openness > 0 && window.contents_opacity > 0
      end

      # Copies a picture into a new bitmap of its size at its window's scale, its font kept.
      #
      # @remarks Only a bitmap the framework made by size is freed afterwards; others, such as a
      #   picture of the game's Cache, may show elsewhere.
      # @param old [Bitmap] The picture.
      # @param window [Window] Its window, whose space the copy is made in.
      # @return [Bitmap] The copy.
      def self.copy_of(old, window)
        copy = in_space_of(window) { ::Bitmap.new(old.width, old.height) }
        copy.font = old.font
        copy.blt(0, 0, old, old.rect)
        copy
      end

      # Has a window draw itself anew, its cursor, top row and focus kept; one that fails is logged
      # and keeps its old picture.
      #
      # @param window [Window_Base] The window.
      # @return [Boolean] Whether it drew anew.
      def self.redraw_window(window)
        list = window.is_a?(::Window_Selectable)
        index, top = list ? [window.index, window.top_row] : nil
        active = window.active
        window.refresh
        if list
          window.index = index unless window.index == index
          window.top_row = top unless window.top_row == top
        end
        window.active = active
        true
      rescue StandardError => error
        Screen.log("could not draw a #{window.class.name} anew: #{Screen.failure(error)}")
        false
      end

      # Sets every live object of SCALED_CLASSES to the factor now, in the game's space.
      #
      # @param ui_only [Boolean] Whether only the framework's objects take it, as at a change of the
      #   share, which the game's screens' objects keep.
      # @return [String] How many of each class took it, for the log.
      def self.scale_classes(ui_only)
        in_space(false) do
          SCALED_CLASSES.map { |name| "#{scale_all(Object.const_get(name), ui_only)} #{name.downcase}s" }.join(", ")
        end
      end

      # Sets every live object of a class to the factor now; one that fails is logged by its class
      # and counted, and the rest go on.
      #
      # @remarks A freed Viewport fails with RGSSError as it is read, and is skipped.
      # @param klass [Class] The class.
      # @param ui_only [Boolean] Whether only the framework's objects take it.
      # @return [Integer] How many objects took the factor.
      def self.scale_all(klass, ui_only)
        count = 0
        failed = Hash.new { |hash, name| hash[name] = [0, nil] }
        ObjectSpace.each_object(klass) do |each|
          next if each.respond_to?(:disposed?) && each.disposed?
          next if ui_only && (!each.mf_ui? || each.mf_share)

          begin
            each.mf_scaled
            count += 1
          rescue StandardError => error
            next if error.is_a?(RGSSError) && each.is_a?(::Viewport)

            failed[each.class.name][0] += 1
            failed[each.class.name][1] ||= error
          end
        end
        failed.each do |name, (times, error)|
          @failures += times
          Screen.log("could not set #{times} #{name} to factor #{@factor}, the first: #{Screen.failure(error)}")
        end
        count
      end

      # Tells whether the code that runs now is the framework's own, in the UI's space at the share
      # picked, with Graphics telling the UI's whole screen.
      #
      # @return [Boolean] Whether it is.
      def self.framework?
        @ui_depth > 0 && @scene_share.nil? && !@world_mode && @band.nil? && @game_screen.nil? && @told.nil?
      end

      # Runs a block that answers a place of what it places, in that one's space, a character's or a
      # tile's in the game's, and turns the place into the pixels of the code that asks.
      #
      # @param target [Object] What the place is asked for.
      # @return [Hash, Array, nil] The place, see shared.
      def self.placed(target)
        asking = space_share
        own = target.respond_to?(:mf_share)
        place = own ? in_space_of(target) { yield } : in_space(false) { yield }
        shared(place, own ? share_of(target) : 1, asking)
      end

      # Turns a place from the pixels of one share into those of another.
      #
      # @param place [Hash, Array, nil] An anchor (:x, :y and :height), or numbers and lists of them,
      #   such as a spot [x, y] or [[x, y], [width, height]].
      # @param from [Numeric] The share it is in.
      # @param to [Numeric] The share it goes to.
      # @return [Hash, Array, nil] The place.
      def self.shared(place, from, to)
        return place if from == to || place.nil?
        return place.map { |value| value.is_a?(Array) ? shared(value, from, to) : between(value, from, to) } if place.is_a?(Array)
        return place unless place.is_a?(Hash)

        place.merge(:x => between(place[:x], from, to), :y => between(place[:y], from, to), :height => between(place[:height].to_i, from, to))
      end

      # Turns the pointer's place in the UI's pixels at the share picked, as the framework's input
      # takes it, into the pixels of the code that asks.
      #
      # @param position [Array<Integer>, nil] The place.
      # @return [Array<Integer>, nil] The place in the pixels of the code that asks.
      def self.pointer(position)
        asking = space_share
        return position if position.nil? || @share == asking

        [(position[0] * @share / asking.to_f).floor, (position[1] * @share / asking.to_f).floor]
      end

      # Turns the layer on: from here on the objects keep the game's sizes and the canvas gets them
      # scaled; those made before take their sizes from the engine.
      def self.turn_on
        @on = true
        Screen.log("the scale layer runs")
      end

      # Turns the layer off at 640x480 and 100%, where the canvas is the game's screen: the objects
      # made from here on stay the engine's own, those taken over keep the game's sizes at factor 1.
      def self.turn_off
        @on = false
        Screen.log("the scale layer stops: the screen is at 640x480 and the map at 100%")
      end
    end
  end
end
