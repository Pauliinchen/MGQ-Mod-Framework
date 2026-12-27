#----------------------------------------------------------------
#  screen_layer.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Let code inside the message band place a window on the UI's screen
#                            - Made pictures at the pixels of the zoomed map for a sprite that lies on it
#      Paulinchen  2026-12-24: Told whether the code runs in an object's own space already
#                            - Added a list of objects by their ids that keeps none of them alive
#      Paulinchen  2026-12-23: Told whether something that changed has held still long enough to draw it at its best
#                            - Noted where a moving box stands, rounded there once it held still
#      Paulinchen  2026-12-22: Showed the sprites' painted art anew as HD Text changes
#      Paulinchen  2026-12-21: Kept the game's window where it is through the engine's resize_screen
#                            - Drew texts, icons and window contents at 640x480's pixels above it while HD Text is off
#                            - Told the scale a window's contents take
#      Paulinchen  2026-12-14: Told the most of the canvas' pixels a length takes by its edges
#      Paulinchen  2026-12-12: Told the factor an object draws at
#                            - Copied a part of a picture file to another scale without the pixels beside it
#      Paulinchen  2026-12-11: Turned the width of an anchor into the pixels of the code that asks too
#      Paulinchen  2026-12-03: Scaled the lift of an anchor between shares as its height
#      Paulinchen  2026-12-02: Told whether the framework's tilemap draws the map now from whether it draws it at a zoom
#                            - Told whether the framework's tilemap draws the map at a zoom
#                            - Made the pictures of the world's screen at the world's factor, anew once a zoom step ended
#      Paulinchen  2026-11-20: Ran the game's menu screens the framework draws as on the game's 640x480 screen, its stand-ins at the framework's share
#      Paulinchen  2026-11-19: Told where the framework's views of the windows of a screen laid out as on the game's 640x480 screen lie
#                            - Ran a game screen the framework names, such as the battle under New Look, as on the game's 640x480 screen
#      Paulinchen  2026-11-18: Told whether the running game screen opened at the canvas and share it would open at now
#                            - Gave the framework's windows contents at the new share as the UI Size changes
#                            - Drew the framework's UI and the screens it draws at the largest share that holds every rebuilt
#                              window whole, also at 640x480
#                            - Drew only the windows that show anew at a size change
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module Screen
    # The sprites, windows, planes and tilemaps something follows, such as those on a viewport, kept
    # by their object ids, so the list keeps nothing alive that the game dropped.
    class IdList
      include Enumerable

      # The size the list reaches before its freed entries go the first time.
      FIRST_PRUNE = 64

      # Makes an empty list.
      #
      # @remarks A new object can get the id of a collected one, so an id alone may name something else.
      # @param kind [Module, nil] The class or module of its objects, nil for any of the four classes.
      def initialize(kind = nil)
        @kind = kind
        @ids = {}
        @prune_at = FIRST_PRUNE
      end

      # Adds an object, once; a list grown to twice what the last prune left drops what was freed or
      # collected.
      #
      # @param object [Sprite, Window, Plane, Tilemap] The object.
      def add(object)
        @ids[object.object_id] = true
        return if @ids.size < @prune_at

        @ids.delete_if { |id, _| living(id).nil? }
        @prune_at = [@ids.size * 2, FIRST_PRUNE].max
      end

      # Takes an object off the list.
      #
      # @param object [Sprite, Window, Plane, Tilemap] The object.
      def remove(object)
        @ids.delete(object.object_id)
      end

      # Hands out each object that was neither freed nor collected.
      #
      # @yieldparam object [Sprite, Window, Plane, Tilemap] The object.
      def each
        @ids.each_key do |id|
          object = living(id)
          yield object if object
        end
      end

      private

      # Finds an object of the list.
      #
      # @param id [Integer] Its object id.
      # @return [Sprite, Window, Plane, Tilemap, nil] The object, nil once it was freed or collected.
      def living(id)
        object = UI.living(id, @kind)
        object && !object.disposed? ? object : nil
      end
    end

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
    # which their objects keep; the framework's objects follow the framework's share.
    #
    # The framework's share is the one picked, made smaller where a window of a screen the framework
    # draws (UI.redraw_scene, UI.replace_scene) would not fit the UI's screen whole: one share for all
    # of the framework's UI at a size and UI Size, its texts drawn at their real pixels. A game screen
    # the framework draws runs at that share too, so its windows lie in the framework's pixels.
    module Layer
      # The most pixels a bitmap made by size holds; a bigger one takes a smaller scale.
      #
      # @remarks The engine makes a bitmap of any size its process has one free block of memory for,
      #   which the game without the 4 GB patch has about 100 MB of on the Field at 1920x1080.
      MOST_PIXELS = 4096 * 4096

      # The frames something that changes, such as painted art swapped or zoomed on a sprite or a
      # box moving, holds still before it draws at its best: a third of a second, faster than any
      # picture a story changes by hand.
      STEADY_FRAMES = 20

      # The keys of an anchor in pixels, which a change of the share or the zoom scales alike, see
      # Game.anchor_of.
      ANCHOR_PIXELS = [:x, :y, :width, :height, :lift]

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

      # Above zero while bitmaps made by size take the world's factor, see in_world_pixels.
      @world_pixels ||= 0

      # Above zero while a window's contents are made, see in_contents.
      @contents ||= 0

      # Whether texts, icons and window contents draw at the canvas' pixels, the HD Text setting;
      # else at the game's, enlarged.
      @hd = true if @hd.nil?

      # The share of the factor the UI draws at, as picked.
      @picked_share ||= 1

      # The share the game's screens open at: the one picked, 1 while the factor is 1.
      @game_share ||= 1

      # The framework's share: the game's screens', or less where the UI's screen would not hold
      # the largest window declared whole.
      @share ||= 1

      # The largest window the screens the framework draws declare, [width, height] in the UI's
      # pixels; nil for none.
      @held ||= nil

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

      # The gates of the game's screens that run as on the game's 640x480 screen while they hold and
      # the box: of the views of their windows, each [gate, box], by the screen's class, see
      # game_layout.
      @game_layouts ||= {}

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

        # The framework's share of the factor, see @share.
        attr_reader :share

        # The share of the factor the game's screens open at, 1 while the factor is 1.
        attr_reader :game_share

        # The largest window declared, [width, height], nil for none.
        attr_reader :held

        # The zoom of the world's space, as it shows now.
        attr_reader :zoom
      end

      # Tells whether the code that runs now is the UI's.
      #
      # @return [Boolean] Whether it is.
      def self.ui?
        @ui_depth > 0
      end

      # Runs a block in a space: the UI's at the framework's share, as the framework's code, or the
      # game's even inside the UI's or the world's.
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

      # Runs a block in the framework's own space, the UI's at the framework's share.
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

      # Has a game screen run as on the game's 640x480 screen while a gate holds, at the share 1, so
      # its windows keep the game's sizes and places, which the framework's views of them lay in the
      # framework's screen, and its art keeps the resolution's size; the gate is asked as the screen
      # opens.
      #
      # @param scene_class [Class] The screen, such as Scene_Battle.
      # @param gate [Proc] Answers whether it runs so.
      # @param box [Symbol, nil] Where the framework's views of its windows lie, see hud box:; nil for
      #   the band in the middle of the framework's screen.
      def self.game_layout(scene_class, gate, box = nil)
        @game_layouts[scene_class] = [gate, box]
      end

      # Tells whether a game screen runs as on the game's 640x480 screen now.
      #
      # @param scene [Object] The screen.
      # @return [Array, nil] [the box: of the views of its windows], nil while it does not.
      def self.laid_out(scene)
        entry = @game_layouts[scene.class]
        entry && entry[0].call == true ? [entry[1]] : nil
      end

      # Tells the share a game screen opens at now: the framework's for a stand-in of UI.replace_scene,
      # 1 for one the framework draws, whose windows its window lays out as on the game's screen, and
      # for one that runs as on the game's screen, the game's screens' for any other.
      #
      # @param scene [Object] The screen.
      # @param drawn [Boolean] Whether the framework draws it.
      # @return [Numeric] The share.
      def self.share_for(scene, drawn)
        return @share if drawn && scene.is_a?(UI::Engine::Scenes::StandIn)

        drawn || laid_out(scene) ? 1 : @game_share
      rescue StandardError => error
        Screen.log("the gate of #{scene.class.name}'s game layout FAILED, so it runs at the UI Size: #{Screen.failure(error)}")
        @game_share
      end

      # Runs a game screen's whole life in the UI's space at the share it opens at, see share_for.
      #
      # @param scene [Object] The screen.
      # @param drawn [Boolean] Whether the framework draws it.
      # @return [Object] What the block answers.
      def self.run_scene(scene, drawn)
        kept = @screen_share
        kept_canvas = @screen_canvas
        share = share_for(scene, drawn)
        @screen_share = share
        @screen_canvas = @canvas
        unless [share, drawn] == @logged_share
          @logged_share = [share, drawn]
          how = if drawn then 'the screens the framework draws'
                elsif share == 1 && @game_share != 1 then "#{scene.class.name}, laid out as on the game's 640x480,"
                else "the game's screens"
                end
          Screen.log("#{scene.class.name} opened at UI Size #{Screen.ui_size}: #{how} draw at #{factor_of(true, false, share).round(4)} in #{screen(true, share).join('x')}")
        end
        in_scene(share) { yield }
      ensure
        @screen_share = kept
        @screen_canvas = kept_canvas
      end

      # Tells the share the game's screen open now opened at.
      #
      # @return [Numeric] The share; the framework's before a screen opened.
      def self.screen_share
        @screen_share || @share
      end

      # Tells whether the game's screen whose code runs opened at the canvas and the share it would
      # open at now, see share_for.
      #
      # @remarks A Plane, such as a map's parallax, draws nothing beyond the engine's drawing area of
      #   the canvas it was made at, so a screen made at a smaller canvas leaves a black edge.
      # @param scene [Object] The screen.
      # @return [Boolean, nil] Whether it did, nil while no screen runs.
      def self.screen_current?(scene)
        return nil unless @screen_share

        @screen_share == share_for(scene, UI::Engine::SceneViews.drawn?(scene)) && @screen_canvas == @canvas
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
        return yield if own_space?(object)

        object.respond_to?(:mf_world?) && object.mf_world? ? in_world { yield } : in_space_of(object) { yield }
      end

      # Tells whether the code runs in the space an object belongs to.
      #
      # @param object [Object] A Sprite, Viewport, Plane or Window, or anything else, such as one of
      #   them on an engine the drawing is left alone on, which belongs to the game.
      # @return [Boolean] Whether it does.
      def self.own_space?(object)
        return !ui? unless object.respond_to?(:mf_world?)
        return @world_mode if object.mf_world?

        object.mf_ui? ? ui? && space_share == share_of(object) : !ui?
      end

      # Tells the share of the code that runs now.
      #
      # @return [Numeric] 1 for the game's or the world's code, the screen's share for a game
      #   screen's, the framework's share for the framework's.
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
      # @return [Numeric] 1 for the game's, its screen's for a game screen's, the framework's share for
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

      # Runs a block that places a window on the UI's screen, also from code that runs in the message
      # band, with Graphics telling that screen's width and the window's left in its pixels.
      #
      # @remarks A hook of a method the band runs lies in the band or around it by which registered
      #   first, so code that reads other windows' places leaves it.
      # @param window [Window] The window.
      # @return [Object] What the block answers.
      def self.out_of_band(window)
        return yield unless @band

        @band = nil
        margin = band_margin
        window.x += margin
        begin
          yield
        ensure
          window.x -= margin unless window.disposed?
          @band = true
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
      # @param share [Numeric, nil] The UI's share, nil for the framework's.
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
        own_tilemap_at?(@zoom) || own_tilemap_at?(MapZoom.target)
      end

      # Tells whether the map's tiles take the framework's tilemap at a zoom once a step to it ended.
      #
      # @param zoom [Numeric] The zoom.
      # @return [Boolean] Whether they do.
      def self.own_tilemap_at?(zoom)
        @factor != 1 || zoom != 1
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
      # sprites' pictures of the world's screen anew at the zoom a step ends at, showing them
      # stretched over the world's screen meanwhile; one that fails is logged by its class once.
      #
      # @param zoom [Numeric] The zoom.
      # @param final [Boolean] Whether the zoom is the one a step ends at.
      # @return [Integer] How many objects took it.
      def self.rezoom(zoom, final = true)
        turn_on unless @on
        @zoom = zoom
        clear_world
        failed = {}
        in_space(false) do
          @world.each do |object|
            begin
              object.mf_scaled
              next unless object.is_a?(::Sprite)

              if final
                @remade += 1 if object.mf_fit_screen
              else
                object.mf_stretch_screen
              end
            rescue StandardError => error
              failed[object.class.name] ||= error
            end
          end
        end
        failed.each { |name, error| Screen.log("could not set a #{name} to the zoom #{zoom.round(4)}: #{Screen.failure(error)}") }
        turn_off if idle?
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
      # @param share [Numeric, nil] The UI's share, nil for the framework's.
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

      # Has the UI's screen hold a window of a size whole, see fit_share; a size declared after the
      # start counts from the next change of the size or the UI Size.
      #
      # @param size [Array<Integer>] The window's width and height in the UI's pixels.
      def self.hold(size)
        @held = @held ? [[@held[0], size[0]].max, [@held[1], size[1]].max] : [size[0], size[1]]
      end

      # Tells the largest share at which the UI's screen holds the largest window declared whole.
      #
      # @return [Numeric] The share, 1 at most.
      def self.fit_share
        return 1 unless @held

        [1, LOGICAL_WIDTH.to_f / @held[0], LOGICAL_HEIGHT.to_f / @held[1]].min
      end

      # Takes the share picked without drawing anything anew, for the start, whose size change draws.
      #
      # @param picked [Numeric] A value of UI_SIZES.
      def self.pick_share(picked)
        @picked_share = picked
        @game_share = @factor == 1 ? 1 : picked
        @share = [@game_share, fit_share].min
      end

      # Changes the share the UI draws at and draws the UI anew at it; a game screen open keeps its
      # share.
      #
      # @param picked [Numeric] A value of UI_SIZES.
      # @return [Boolean] Whether the framework's share changed.
      def self.reshare(picked)
        before = [@share, ui_factor, screen(true)]
        pick_share(picked)
        if @share == before[0]
          why = @factor == 1 ? ', since 640x480 draws it at Large' : (@share < @game_share ? ', which holds the largest window whole' : '')
          Screen.log("UI Size #{UI_SIZES.key(picked)} picked; the UI keeps drawing at #{before[1].round(4)} in #{before[2].join('x')}#{why}")
          return false
        end

        @failures = 0
        counts = @on ? scale_classes(true) : "nothing, the layer is off"
        Screen.log("UI Size #{Screen.ui_size}: the UI went from #{before[1].round(4)} in #{before[2].join('x')} to " \
                   "#{ui_factor.round(4)} (#{@factor} times #{@share}) in #{screen(true).join('x')}; set " \
                   "#{counts}#{@failures == 0 ? '' : ", #{@failures} objects failed"}")
        if @on
          drawn, kept, hidden = in_space(false) { redraw_windows }
          Screen.log("drew the contents of #{drawn} of the UI's windows anew; #{kept} keep their picture stretched; " \
                     "#{hidden} hidden ones keep it until they draw again")
        end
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

      # Has the engine resize the screen to a size of the canvas' pixels, the game's window kept where
      # it is, see Screen.keep_window.
      #
      # @param width [Integer] The width.
      # @param height [Integer] The height.
      def self.engine_resize(width, height)
        Screen.keep_window { real_sizes { Graphics.mf_native_resize_screen(width, height) } }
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

      # Runs a block whose bitmaps made by size hold the canvas' pixels at the map's zoom, for the
      # picture of a sprite of the world that draws it anew once a zoom step ended.
      #
      # @return [Object] What the block answers.
      def self.in_world_pixels
        @world_pixels += 1
        yield
      ensure
        @world_pixels -= 1
      end

      # Runs a block that makes a window's contents, which keep the game's pixels while HD Text is
      # off, see bitmap_scale.
      #
      # @return [Object] What the block answers.
      def self.in_contents
        @contents += 1
        yield
      ensure
        @contents -= 1
      end

      # Tells whether texts, icons and window contents draw at the canvas' pixels, the HD Text
      # setting.
      #
      # @return [Boolean] Whether they do.
      def self.hd?
        @hd
      end

      # Sets whether texts, icons and window contents draw at the canvas' pixels; what is drawn
      # takes it as it draws anew, see redraw_text.
      #
      # @param on [Boolean] Whether they do.
      def self.hd=(on)
        @hd = on ? true : false
      end

      # Draws the windows' contents and the framework's parts anew at the canvas in use, after HD
      # Text changed their bitmaps' scale, and shows the sprites' painted art anew, smooth or not.
      def self.redraw_text
        return unless @on

        in_space(false) do
          redraw_contents
          scale_all(::Sprite, false)
        end
        Screen.changed
      end

      # Tells the scale a bitmap made by size takes.
      #
      # @param width [Numeric] Its width.
      # @param height [Numeric] Its height.
      # @param ui [Boolean] Whether it is made in the UI's space.
      # @param share [Numeric, nil] The UI's share, nil for the framework's.
      # @param world [Boolean] Whether it is a picture of the world's screen or made in
      #   in_world_pixels, which takes the world's factor, see world_screen_sized?.
      # @return [Numeric] The space's factor, less for a huge bitmap but never less than 1 or the
      #   factor below 1; 1 while the layer is off, and at most 1 for the UI's bitmaps and the
      #   windows' contents while HD Text is off.
      def self.bitmap_scale(width, height, ui = ui?, share = scene_share, world = @world_pixels > 0 || world_screen_sized?(width, height))
        factor = factor_of(ui, world, share)
        return 1 if factor == 1 || @plain > 0 || !@on
        return [factor, 1].min if !@hd && !world && (ui || @contents > 0)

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

      # Tells whether something that last changed on a frame has held still STEADY_FRAMES since.
      #
      # @param since [Integer, nil] The frame it last changed on (UI::Engine::Key.frame), nil for
      #   never.
      # @return [Boolean] Whether it has.
      def self.steady?(since)
        since.nil? || Mod_Framework::UI::Engine::Key.frame - since >= STEADY_FRAMES
      end

      # Where a picture drawn at the real pixels stands, noted as it is placed, so it is rounded
      # where it stands once it held still there (Layer.steady?) and by its own top left while it
      # moves, the one rule of every box and window that moves.
      class Standing
        # Starts with no place noted.
        def initialize
          @x = nil
          @y = nil
          @moved = nil
        end

        # Notes a place and tells where to round the picture.
        #
        # @param x [Integer] Where its top left stands, in the game's pixels.
        # @param y [Integer] Its top.
        # @param shown [Boolean] Whether it showed drawn at the place it stood, so leaving it is a
        #   move; a box placed before it ever showed takes its place at once.
        # @return [Array<Integer>, nil] Its place once it held still there, nil while it moves.
        def at(x, y, shown = true)
          unless @x == x && @y == y
            @moved = Mod_Framework::UI::Engine::Key.frame if shown && !@x.nil?
            @x = x
            @y = y
          end
          place
        end

        # Tells where to round the picture, from the place last noted.
        #
        # @return [Array<Integer>, nil] Its place once it held still there, nil while it moves or
        #   before a place was noted.
        def place
          @x && Layer.steady?(@moved) ? [@x, @y] : nil
        end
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

      # Tells the most of the canvas' pixels a length takes by its edges (box), wherever it starts:
      # one more than its length times the scale, rounded, takes at some places.
      #
      # @param length [Numeric] The length.
      # @param scale [Numeric] The scale.
      # @return [Integer] The pixels: the length times the scale, rounded up.
      def self.reach(length, scale)
        (length * scale).ceil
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
        engine_resize(*canvas)
        @factor = factor
        @canvas = canvas
        pick_share(@picked_share)
        @failures = 0
        in_space(false) do
          Screen.log("set #{scale_classes(false)} to factor #{factor}, the UI's to #{ui_factor.round(4)}, switched " \
                     "#{Tilemap.switch_all} tilemaps")
          redraw_contents
        end
        Brightness.follow_factor
        @failures += Screen.changed
        @complete = @failures == 0
        turn_off if idle?
      end

      # Draws the contents of the live windows anew whose scale changed, see redraw_windows, and logs
      # it.
      def self.redraw_contents
        drawn, kept, hidden = redraw_windows
        Screen.log("drew the contents of #{drawn} windows anew; #{kept} windows keep their picture stretched; " \
                   "#{hidden} hidden windows keep it until they draw again")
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
          next if old.nil? || old.disposed? || old.mf_scale_value == contents_scale(old, window)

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

      # Tells the scale a window's contents of a bitmap's size take, as create_contents makes them.
      #
      # @param bitmap [Bitmap] The bitmap.
      # @param window [Window] The window.
      # @return [Numeric] The scale, see bitmap_scale.
      def self.contents_scale(bitmap, window)
        in_contents { bitmap_scale(bitmap.width, bitmap.height, window.mf_ui?, window.mf_share) }
      end

      # Copies a picture into a new bitmap of its size at its window's scale, its font kept.
      #
      # @remarks Only a bitmap the framework made by size is freed afterwards; others, such as a
      #   picture of the game's Cache, may show elsewhere.
      # @param old [Bitmap] The picture.
      # @param window [Window] Its window, whose space the copy is made in.
      # @return [Bitmap] The copy.
      def self.copy_of(old, window)
        copy = in_space_of(window) { in_contents { ::Bitmap.new(old.width, old.height) } }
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

      # Tells whether the code that runs now is the framework's own, in the UI's space at the
      # framework's share, with Graphics telling the UI's whole screen.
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
      # @param place [Hash, Array, nil] An anchor (see ANCHOR_PIXELS), or numbers and lists of them,
      #   such as a spot [x, y] or [[x, y], [width, height]].
      # @param from [Numeric] The share it is in.
      # @param to [Numeric] The share it goes to.
      # @return [Hash, Array, nil] The place.
      def self.shared(place, from, to)
        return place if from == to || place.nil?
        return place.map { |value| value.is_a?(Array) ? shared(value, from, to) : between(value, from, to) } if place.is_a?(Array)
        return place unless place.is_a?(Hash)

        scale_anchor(place) { |value| between(value, from, to) }
      end

      # Scales the pixels of an anchor, see ANCHOR_PIXELS.
      #
      # @param place [Hash] The anchor.
      # @yieldparam value [Numeric] One of its pixels.
      # @yieldreturn [Numeric] The pixel scaled.
      # @return [Hash] A copy of the anchor, scaled.
      def self.scale_anchor(place)
        scaled = place.dup
        ANCHOR_PIXELS.each { |key| scaled[key] = yield(place[key]) if place[key].is_a?(Numeric) }
        scaled
      end

      # Turns the pointer's place in the UI's pixels at the framework's share, as the framework's input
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

      # Tells whether the layer has nothing to scale: the screen at 640x480, the map at 100% and the
      # UI at its full size.
      #
      # @return [Boolean] Whether it has.
      def self.idle?
        @factor == 1 && @zoom == 1 && @share == 1
      end

      # Turns the layer off where it is idle, the canvas the game's screen: the objects made from here
      # on stay the engine's own, those taken over keep the game's sizes at factor 1.
      def self.turn_off
        @on = false
        Screen.log("the scale layer stops: the screen is at 640x480, the map at 100% and the UI at its full size")
      end
    end

    # Copies a part of a picture file into a bitmap at another scale from a copy of the part with its
    # first column and row once more on its left and top, so the stretch reads the part's own edge
    # where it would read its neighbour's: the padding round each part of a texture atlas, as Godot's
    # AtlasTexture filter_clip, Unity's sprite atlas padding and TexturePacker's extrude keep it.
    #
    # @remarks The engine's stretch_blt does not keep to the part: enlarging it, its first column and
    #   row read the pixel before the part, while its last ones stay inside.
    module SheetParts
      # Copies a part of a picture file to a place of a bitmap, stretched where the two scales differ.
      #
      # @param target [Bitmap] Where it draws.
      # @param x [Integer] Where it goes.
      # @param y [Integer] Where it goes.
      # @param sheet [Bitmap] The picture file, at scale 1.
      # @param part [Rect] The part.
      def self.blt(target, x, y, sheet, part)
        alone = cut(sheet, part)
        target.blt(x, y, alone, ::Rect.new(1, 1, part.width, part.height))
      ensure
        alone.dispose if alone
      end

      # Copies a part of a picture file with its first column and row once more on its left and top.
      #
      # @param sheet [Bitmap] The picture file, at scale 1.
      # @param part [Rect] The part.
      # @return [Bitmap] The copy at scale 1, the part at 1, 1; the caller's to free.
      def self.cut(sheet, part)
        width = part.width
        height = part.height
        alone = Layer.plain { ::Bitmap.new(width + 1, height + 1) }
        [[1, 1, width, height], [0, 1, 1, height], [1, 0, width, 1], [0, 0, 1, 1]].each do |left, top, across, down|
          alone.blt(left, top, sheet, ::Rect.new(part.x, part.y, across, down))
        end
        alone
      end

      private_class_method :cut
    end
  end
end
