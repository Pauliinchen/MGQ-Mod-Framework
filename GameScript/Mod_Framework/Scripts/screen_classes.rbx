#----------------------------------------------------------------
#  screen_classes.rbx
#
#  Changelog:
#      Paulinchen  2026-12-26: Took work a wipe of the screen does ahead, a piece a frame
#                            - Left contents a window put off while it was made put off until something asks for them, also once it is made
#                            - Kept the direction of a gradient a script fills a Rect with at a scale
#      Paulinchen  2026-12-25: Kept a plane a script hid hidden once its clear picture is drawn on
#      Paulinchen  2026-12-24: Left a sprite out of the painting while its picture is known to be clear, as a plane
#                            - Made the contents of a window still being made once something asks for them
#                            - Fitted a text drawn at a scale to its box by the kept widths of its letters
#                            - Blurred a picture around its middle in the DLL
#                            - Told the letter cache how high a line is
#                            - Marked every bitmap made by a size or cleared whole as clear until something draws on it
#                            - Readied a bitmap before another one copies from it
#                            - Told the box a text draws in
#                            - Spun a picture at a scale into a blur at the game's size, such as the background of a battle
#                            - Measured a text drawn at a scale once, and the height of a font's line once
#                            - Drew from a spot of a bitmap's own pixels as a picture at a scale
#                            - Told where a text's line lies among a bitmap's own pixels
#                            - Laid every piece of a window's skin over the pixels its box covers, so two pieces meet with no gap and no overlap
#                            - Showed a window's back and frame up to the edges of the box they were rounded at, also at the bottom
#                            - Kept the size of Fullscreen++'s window as a script resizes the screen while the canvas follows it
#                            - No longer left a window whose skin could not be painted to the engine
#                            - Left a Plane with the game's empty picture out of the painting
#      Paulinchen  2026-12-23: Rounded a picture made by edges where it stands once told, without spare pixels
#                            - Held art swapped or zoomed still by the layer's one rule of holding still
#                            - Laid a window frame's piece that falls a pixel short of or past a far end as a nine-slice, its two ends whole
#      Paulinchen  2026-12-22: Enlarged faces, CGs, battlers and title pictures smoothly under HD Text, a sprite showing a smooth copy
#                            - Sized a sprite's smooth copy by the zoom it shows at, made once the zoom holds still
#                            - Told where a spot and the lines of a box's outline lie among a bitmap's own pixels
#                            - Drew the sides of a part's boxes on its own sides as far as the part reaches while it draws
#      Paulinchen  2026-12-21: Kept the game's window where it is as the game's scripts resize the screen
#                            - Rounded the edges a spare picture draws where they lie on the picture it is copied into
#                            - Drew the freeze and the transitions above 640x480 over the whole canvas, through a picture too
#                            - Let Fullscreen++'s ratio and its key size the window while the canvas follows it
#                            - Enlarged the parts of the iconset by whole pixels, each copy kept
#                            - Kept the fullscreen and ratio keybinds out of the framework's transitions and fades, held the collection
#                              in its transitions as in the engine's, and froze a black screen where no picture of it could be taken
#                            - Kept the enlarged parts of the iconset by place and size, the least used let go past a byte limit
#                            - Gave a window contents a script made at a higher scale than contents take at the contents' scale
#      Paulinchen  2026-12-14: Kept a text at a scale from starting above where it starts at scale 1
#                            - Told how wide a text draws at the scale
#                            - Drew a text smaller than the framework's normal text at its size times the scale, rounded
#                            - Made a box's picture by its edges, filled to its right and bottom and shown up to the edges of its
#                              box on the canvas
#      Paulinchen  2026-12-10: Told whether a box shows in a viewport's view
#                            - Told the canvas' lines of each of the game's pixels of a bitmap at a scale
#                            - Left a window whose skin could not be painted to the engine
#      Paulinchen  2026-12-03: Let a window be drawn with sprites whatever its factor
#                            - Drew a window with sprites once places are left out of its back
#      Paulinchen  2026-12-02: Ran a scene transition with the engine's collection held until the Collector finds one due
#                            - Stretched a sprite's picture of the world's screen over it while a zoom step runs
#                            - Left a sprite's and a viewport's values on the canvas alone where the game's did not change
#                            - Sent Fullscreen++'s fullscreen to the framework's at 640x480 too
#      Paulinchen  2026-11-19: Copied a box of a bitmap over the pixels a box covers by its edges
#      Paulinchen  2026-11-18: Kept the descenders of a text whose font rounded up to its box's height
#                            - Created
#
#----------------------------------------------------------------

# The engine's drawing classes keep the game's 640x480 sizes and draw at the canvas' size, see
# Mod_Framework::Screen::Layer; loaded by Screen.install_classes only where the screen's sizes work.
module Mod_Framework
  module Screen
    # A Rect that tells its owner of every change, such as a Sprite's src_rect, which callers change
    # in place.
    class LinkedRect < ::Rect
      # The object told of each change, which answers mf_rect_changed.
      attr_accessor :owner

      # Each change of a Rect, which also tells the owner and answers self; each takes its arguments
      # one by one, since a sprite's source box changes every frame and a list of them is an object.
      {
        "set" => "x, y = nil, width = nil, height = nil", "empty" => "", "x=" => "value", "y=" => "value",
        "width=" => "value", "height=" => "value"
      }.each do |name, params|
        passed = name == "set" ? "y.nil? ? super(x) : super(x, y, width, height)" : "super"
        class_eval("def #{name}(#{params}); #{passed}; @owner.mf_rect_changed(self) if @owner; self; end")
      end
    end

    # The space and the game's values of a drawing object, mixed into Sprite, Viewport, Plane and
    # Window.
    module Scaled
      # Defines a reader and a writer of a class' values in the game's pixels once the scale layer
      # took an object over, the engine's own kept as mf_native_. The writer leaves the engine's value
      # alone while the game's stays the same, as the game sets most of them every frame; whatever
      # else changes the engine's value, the factor, the zoom or the bitmap's scale, sets it anew.
      #
      # @param klass [Class] The class.
      # @param scale [String, Symbol] The variable of the scale the engine's value is the game's
      #   times, such as "@mf_factor", or :zoom for a zoom, see Layer.zoomed.
      # @param names [Array<Symbol>] The values.
      def self.values(klass, scale, *names)
        names.each do |name|
          native = "mf_native_#{name}"
          klass.send(:alias_method, native, name) unless klass.method_defined?(native)
          klass.send(:alias_method, "#{native}=", "#{name}=") unless klass.method_defined?("#{native}=")
          kept = scale == :zoom ? 'value' : 'value.to_i'
          engine = scale == :zoom ? "zoomed(value, @mf_factor, @bitmap_scale)" : "real(@logical_#{name}, #{scale})"
          klass.class_eval(<<-CODE)
            def #{name}
              @logical ? @logical_#{name} : #{native}
            end

            def #{name}=(value)
              return self.#{native} = value unless @logical

              kept = #{kept}
              return if kept == @logical_#{name}

              @logical_#{name} = kept
              self.#{native} = Mod_Framework::Screen::Layer.#{engine}
            end
          CODE
        end
      end

      # Tells whether the object is the UI's.
      #
      # @return [Boolean] Whether it is.
      def mf_ui?
        @mf_ui ? true : false
      end

      # Tells the share a game screen's object keeps.
      #
      # @return [Numeric, nil] The share, nil for an object of the game's or the framework's.
      def mf_share
        @mf_share
      end

      # Tells whether the object is the world's.
      #
      # @return [Boolean] Whether it is.
      def mf_world?
        @mf_world ? true : false
      end

      # Takes values from the engine as the game's, the first time the layer sets the object; the
      # engine drew them at 640x480.
      #
      # @param names [Array<Symbol>] The values.
      def mf_take(*names)
        names.each { |name| instance_variable_set("@logical_#{name}", send("mf_native_#{name}")) }
        @logical = true
      end

      # Sets values on the canvas from the game's at a scale.
      #
      # @param scale [Numeric] The scale.
      # @param names [Array<Symbol>] The values.
      def mf_set(scale, *names)
        names.each { |name| send("mf_native_#{name}=", Layer.real(instance_variable_get("@logical_#{name}"), scale)) }
      end

      # Sets the zoom on the canvas for the factor and the bitmap's scale.
      def mf_set_zoom
        self.mf_native_zoom_x = Layer.zoomed(@logical_zoom_x, @mf_factor, @bitmap_scale)
        self.mf_native_zoom_y = Layer.zoomed(@logical_zoom_y, @mf_factor, @bitmap_scale)
      end
    end

    # Leaves a Sprite or a Plane out of the painting while its picture is known to be clear (see
    # Bitmap#mf_clear?), and paints it again, as scripts show it, once it is not.
    #
    # @remarks The engine walks every pixel of a clear picture as of any other: one of 1280x960 took
    #   0.75 ms a frame.
    module Painted
      # Wraps the class' reader and writer of whether it shows, the engine's own kept as mf_native_.
      #
      # @param klass [Class] The class.
      def self.included(klass)
        klass.class_eval do
          unless method_defined?(:mf_native_visible)
            alias_method :mf_native_visible, :visible
            alias_method :mf_native_visible=, :visible=
          end

          # Tells whether scripts show it, also while it is left out of the painting.
          #
          # @return [Boolean] Whether they do.
          def visible
            @mf_unpainted ? @mf_visible : mf_native_visible
          end

          # Shows or hides it; one left out of the painting takes it once it is painted again.
          #
          # @param value [Boolean] Whether it shows.
          def visible=(value)
            @mf_unpainted ? @mf_visible = (value ? true : false) : self.mf_native_visible = value
          end
        end
      end

      # Notes the wrapping in the log, the first time one is left out of the painting.
      def self.note
        return if @noted

        @noted = true
        Screen.log("leaves sprites and planes out of the painting while their picture is clear")
      end

      # Follows the picture it shows now, once it was given one.
      def mf_follow_picture
        picture = mf_native_bitmap
        unless picture.equal?(@mf_followed)
          @mf_followed.mf_show_off(self) if @mf_followed
          @mf_followed = picture && picture.mf_show_on(self) ? picture : nil
        end
        mf_follow_clear
      end

      # Leaves it out of the painting or paints it again as its picture turned clear or was drawn on.
      def mf_follow_clear
        clear = @mf_followed && @mf_followed.mf_clear? ? true : false
        return if clear == (@mf_unpainted ? true : false)

        Painted.note if clear
        @mf_visible = mf_native_visible if clear
        self.mf_native_visible = clear ? false : @mf_visible
        @mf_unpainted = clear
      end

      # Lets go of its picture as it is freed.
      def mf_leave_picture
        @mf_followed.mf_show_off(self) if @mf_followed
        @mf_followed = nil
        @mf_unpainted = false
      end
    end

    # The screen's brightness above 640x480, which the framework draws as a black sprite over the
    # whole canvas, since the engine darkens only 640x480 of its pixels. The engine's own stays at
    # 255 meanwhile; at 640x480 the engine keeps it as always.
    module Brightness
      # The z of the black sprite, above everything the game and the mods draw.
      TOP = 0x7FFFFFFF

      # The brightness while the framework draws it, nil while the engine keeps it.
      @value ||= nil

      # Tells whether the framework draws the brightness: above 640x480.
      #
      # @return [Boolean] Whether it does.
      def self.own?
        Layer.factor != 1
      end

      # Tells the brightness.
      #
      # @return [Integer] 0 for black to 255.
      def self.value
        own? && @value ? @value : ::Graphics.mf_native_brightness
      end

      # Sets the brightness: the black sprite's opacity above 640x480, the engine's else.
      #
      # @param value [Integer] 0 for black to 255.
      def self.value=(value)
        value = [[value.to_i, 0].max, 255].min
        return ::Graphics.mf_native_brightness = value unless own?

        @value = value
        show
      end

      # Hands the brightness over after a change of the factor: to the black sprite above 640x480,
      # back to the engine at 640x480.
      def self.follow_factor
        if own?
          if @value.nil?
            @value = ::Graphics.mf_native_brightness
            ::Graphics.mf_native_brightness = 255
            Screen.log("drew the screen's brightness #{@value} as a black sprite over the canvas") if @value < 255
          end
        elsif @value
          ::Graphics.mf_native_brightness = @value
          @value = nil
        end
        show
      end

      # Puts the brightness back to 255 before a transition, as the engine does with its own, so the
      # next scene shows after a fade-out.
      def self.before_transition
        return unless own? && @value && @value < 255

        Screen.log("a transition put the screen's brightness #{@value} back to 255")
        self.value = 255
      end

      # Fades the brightness to a value over frames, a frame drawn at each step.
      #
      # @param target [Integer] 0 or 255.
      # @param duration [Integer] The frames.
      def self.fade(target, duration)
        start = value
        frames = [duration.to_i, 1].max
        Transition.during do
          1.upto(frames) do |frame|
            self.value = start + (target - start) * frame / frames
            ::Graphics.update
          end
        end
      end

      # Runs a block with the black sprite hidden, such as a picture of the screen, which the
      # engine's own brightness never darkens.
      #
      # @return [Object] What the block answers.
      def self.hidden
        CanvasSprite.hidden(@sprite) { yield }
      end

      # Shows the black sprite at the brightness over the whole canvas, made at first need and anew
      # after F12 freed it.
      def self.show
        dark = own? && @value && @value < 255
        return @sprite.visible = false if !dark && @sprite && !@sprite.disposed?
        return unless dark

        @sprite = CanvasSprite.black(TOP) unless @sprite && !@sprite.disposed?
        @sprite.cover
        @sprite.opacity = 255 - @value
        @sprite.visible = true
      end
    end

    # The screen's transitions above 640x480, which the framework draws over the whole canvas as it
    # draws the brightness, since the engine's Graphics.transition draws only 640x480 of its pixels:
    # freeze keeps a picture of the screen over it, and the transition fades it out, or wipes it
    # away through a picture as the engine does. At 640x480 the engine keeps its own.
    #
    # A mod that draws over the game's frames itself, such as one that lights the screen, reads
    # own? and frozen? so it neither blends nor lights such a transition a second time.
    #
    # Its frames and those of the framework's fades call Graphics.update without the game's
    # Input.update, so a key held then stays pressed in every one of them; the keybinds that change
    # the screen refuse while they run (running?), and a size change waits until they ended, as
    # engines take no input during a scene's transition.
    module Transition
      # The z of the frozen picture, right under the brightness' black sprite.
      Z = Brightness::TOP - 1

      # The softness of a transition through a picture that names none, the engine's.
      VAGUE = 40

      # The frames of a transition that names none, the engine's.
      FRAMES = 10

      # The topic that starts and ends C#'s ScreenWipe.
      WIPE_START_TOPIC = "screen.wipe_start"

      # The topic that draws a frame of C#'s ScreenWipe.
      WIPE_TOPIC = "screen.wipe"

      # The sprite of the frozen picture, nil while no freeze of the framework waits for its
      # transition.
      @sprite ||= nil

      # Whether C# keeps a transition through a picture that runs.
      @wiping ||= false

      # Whether the frozen picture is one black pixel zoomed over the canvas, see hold_black.
      @black ||= false

      # How many runs of frames the framework draws itself are under way, see during.
      @running ||= 0

      # The work the next wipe does ahead, a block a frame, see ahead.
      @ahead ||= []

      # Tells whether the framework freezes the screen and runs its transitions now: above 640x480,
      # as it draws the brightness.
      #
      # @return [Boolean] Whether it does.
      def self.own?
        Brightness.own?
      end

      # Tells whether a freeze of the framework holds the screen's picture, from Graphics.freeze to
      # the end of its transition.
      #
      # @return [Boolean] Whether it does.
      def self.frozen?
        @sprite && !@sprite.disposed? ? true : false
      end

      # Tells whether the framework draws frames of its own now, a transition's or a fade's.
      #
      # @return [Boolean] Whether it does.
      def self.running?
        @running > 0
      end

      # Runs frames the framework draws itself, a transition's or a fade's, see running?; a size
      # change asked for meanwhile shows once the last of them ended, see Screen.show_waiting.
      #
      # @return [Object] What the block answers.
      def self.during
        @running += 1
        yield
      ensure
        @running -= 1
        Screen.show_waiting if @running == 0
      end

      # Tells the frozen picture while frozen? holds, a bitmap of the canvas' pixels that covers
      # the screen until the transition took it away; a mod may draw into it right after the freeze.
      # Where no picture of the screen could be taken it is one black pixel zoomed over the canvas.
      #
      # @return [Bitmap, nil] The picture; nil while nothing is frozen.
      def self.picture
        frozen? ? @sprite.bitmap : nil
      end

      # Has the next transition through a picture do a piece of work after one of its frames, such as
      # load a picture the scene behind it shows, so that work is no stop of its own once the wipe
      # ended. Nothing takes it while the engine runs the transitions; what one does not come to, as a
      # plain one, is let go of.
      #
      # @yield Does the work; a failing block is logged.
      def self.ahead(&block)
        @ahead << block if own?
      end

      # Keeps the screen as it shows now, the brightness with it, in a sprite over the whole canvas,
      # as the engine's freeze keeps it; a second freeze before the transition keeps the first.
      # Where the engine cannot take a picture of the canvas, such as when memory runs low inside
      # the game's error box, keeps a black screen instead.
      def self.freeze
        return if frozen?

        hold(::Graphics.mf_native_snap_to_bitmap)
      rescue StandardError, NoMemoryError => error
        Screen.log("froze a black screen: no picture of the screen could be taken: #{Screen.failure(error)}")
        hold_black
      end

      # Keeps a black screen for a transition that finds no freeze of the framework, such as the
      # first scene's: one black pixel zoomed over the canvas, which a transition fades out.
      def self.hold_black
        @sprite = CanvasSprite.black(Z)
        @black = true
      end

      # Runs a transition from the frozen picture to the screen under it, a frame drawn at each
      # step: a plain one fades the picture out, one through a picture wipes it away by that
      # picture's grey stretched over the canvas, darkest first; then it is gone. Without a freeze
      # of the framework it fades from black and ends the engine's own freeze at once.
      #
      # Collects first once the Collector finds a collection due and holds the collections in its
      # frames as the engine's own transition does, and starts the frame timing anew, as the engine
      # does in its own, so a slow scene start before it skips none of its frames.
      #
      # @param duration [Integer] The frames.
      # @param name [String] The picture it runs through, such as "Graphics/System/BattleStart";
      #   empty for a plain one.
      # @param vague [Integer] The picture's softness, in steps of grey.
      def self.run(duration = FRAMES, name = "", vague = VAGUE)
        during { draw(duration.to_i, name.to_s, vague.to_i) }
      end

      # Draws a transition's frames, see run, and lets go of the frozen picture.
      #
      # @param frames [Integer] The frames.
      # @param name [String] The picture it runs through; empty for a plain one.
      # @param vague [Integer] The picture's softness.
      def self.draw(frames, name, vague)
        UI::Engine::Collector.collect_if_due("a screen transition the framework draws")
        ::Graphics.mf_native_transition(0) unless frozen?
        return if frames <= 0

        hold_black unless frozen?
        ::Graphics.frame_reset
        UI::Engine::Collector.transition { name.empty? || @black ? fade(frames) : wipe(frames, name, vague) }
      ensure
        release
      end

      # Runs a block with the frozen picture hidden, such as a picture of the screen, which the
      # engine takes of the screen under its frozen one.
      #
      # @return [Object] What the block answers.
      def self.hidden
        CanvasSprite.hidden(@sprite) { yield }
      end

      # Fades the frozen picture out.
      #
      # @param frames [Integer] The frames.
      def self.fade(frames)
        1.upto(frames) do |done|
          @sprite.opacity = 255 * (frames - done) / frames
          ::Graphics.update
        end
      end

      # Wipes the frozen picture away through a picture, its alpha set in C# at each frame; fades
      # it out where the DLL finds no pixels.
      #
      # @param frames [Integer] The frames.
      # @param name [String] The picture.
      # @param vague [Integer] Its softness.
      def self.wipe(frames, name, vague)
        frozen = @sprite.bitmap
        shape = ::Bitmap.new(name)
        size = [frozen.mf_native_width, frozen.mf_native_height]
        started = Mod_Framework.bridge.call(WIPE_START_TOPIC, [UI::Pictures.address(shape), shape.mf_native_width, shape.mf_native_height] + size) == true
        shape.dispose
        unless started
          Screen.log("faded the frozen screen out in place of its transition through #{name}: the DLL found no pixels")
          return fade(frames)
        end

        @wiping = true
        request = [UI::Pictures.address(frozen), 0, frames, vague]
        1.upto(frames) do |done|
          request[1] = done
          Mod_Framework.bridge.call(WIPE_TOPIC, request)
          ::Graphics.update
          work_ahead
        end
        @wiping = false
      end

      # Does the next piece of the work a wipe does ahead.
      def self.work_ahead
        block = @ahead.shift
        block.call if block
      rescue StandardError => error
        Screen.log("work ahead of the next scene FAILED, which does it itself: #{Screen.failure(error)}")
      end

      # Shows a picture of the canvas' pixels as the frozen picture.
      #
      # @param bitmap [Bitmap] The picture.
      def self.hold(bitmap)
        @sprite = CanvasSprite.new
        @sprite.bitmap = bitmap
        @sprite.z = Z
      end

      # Lets go of the frozen picture, and of C#'s transition where it was cut short, such as by F12,
      # since its last frame lets go of it in C#.
      def self.release
        sprite = @sprite
        @sprite = nil
        @black = false
        @ahead.clear
        return unless sprite

        if @wiping
          @wiping = false
          Mod_Framework.bridge.call(WIPE_START_TOPIC, nil)
        end
        return if sprite.disposed?

        bitmap = sprite.bitmap
        bitmap.dispose if bitmap && !bitmap.disposed?
        sprite.dispose
      end

      private_class_method :hold_black, :draw, :fade, :wipe, :work_ahead, :hold, :release
    end

    # A sprite in the canvas' own pixels, which the scale layer leaves as it is, for the pictures
    # the framework draws at the canvas' size itself.
    class CanvasSprite < ::Sprite
      # Makes a black sprite over the whole canvas: one black pixel zoomed to it, see cover.
      #
      # @param z [Integer] Its z.
      # @return [CanvasSprite] The sprite.
      def self.black(z)
        sprite = new
        sprite.bitmap = Layer.plain { ::Bitmap.new(1, 1) }
        sprite.bitmap.mf_native_fill_rect(0, 0, 1, 1, ::Color.new(0, 0, 0))
        sprite.z = z
        sprite.cover
        sprite
      end

      # Runs a block with a sprite hidden, if it shows.
      #
      # @param sprite [Sprite, nil] The sprite.
      # @return [Object] What the block answers.
      def self.hidden(sprite)
        shown = sprite && !sprite.disposed? && sprite.visible
        sprite.visible = false if shown
        yield
      ensure
        sprite.visible = true if shown && !sprite.disposed?
      end

      # Keeps the values as they are when the factor changes; their owner sets them anew.
      def mf_scaled
      end

      # Zooms the sprite's picture over the whole canvas, as it is now.
      def cover
        self.zoom_x = Layer.canvas[0] / bitmap.mf_native_width.to_f
        self.zoom_y = Layer.canvas[1] / bitmap.mf_native_height.to_f
      end
    end
  end
end

class Bitmap
  unless private_method_defined?(:mf_native_initialize)
    alias_method :mf_native_initialize, :initialize
    alias_method :mf_native_width, :width
    alias_method :mf_native_height, :height
    alias_method :mf_native_rect, :rect
    alias_method :mf_native_clear, :clear
    alias_method :mf_native_clear_rect, :clear_rect
    alias_method :mf_native_get_pixel, :get_pixel
    alias_method :mf_native_object_id, :object_id
    [:blt, :stretch_blt, :fill_rect, :gradient_fill_rect, :set_pixel, :draw_text, :radial_blur].each { |name| alias_method "mf_engine_#{name}", name }
  end

  # The engine's own drawing, which everything drawn on a bitmap runs through and which first takes
  # the mark of a clear one off, see mf_clear?; each takes its arguments one by one where the engine
  # does, since a list of them is an object for each letter copied.
  {
    :blt => "x, y, source, part, opacity = 255", :stretch_blt => "box, source, part, opacity = 255", :fill_rect => "*args",
    :gradient_fill_rect => "*args", :set_pixel => "x, y, color", :draw_text => "*args", :radial_blur => "angle, division"
  }.each do |name, params|
    class_eval("def mf_native_#{name}(#{params}); mf_drawn if @mf_clear; mf_engine_#{name}(#{params.gsub(' = 255', '')}); end")
  end

  # The biggest font size the engine draws.
  MF_LARGEST_FONT = 96

  # The text a font's letters are measured by, see mf_fitting_size.
  MF_SAMPLE = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"

  # The font sizes texts take at a scale, by the font's name, size, weight, slant and the scale.
  MF_FITTING = {}

  # The pixels draw_text needs past a text's width as text_size tells it, or it squeezes the text.
  MF_TEXT_ROOM = 2

  # The fonts whose texts drew smaller to fit their box, by the font (Style.font_traits) and the scale.
  MF_FITTED_TEXTS = {}

  # The heights of the fonts' lines, each by its font and size (Style.font_traits) and whether it has
  # an outline, and the most kept; more empty them all.
  MF_LINE_HEIGHTS = {}
  MF_MOST_LINE_HEIGHTS = 256

  # The picture files that enlarge by whole pixels, see mf_sharp!, by their name without folder and
  # extension, in lower case: the game's iconset.
  MF_SHARP_FILES = ["iconset"]

  # The folders whose picture files are painted art, which enlarges smoothly while HD Text is on:
  # faces, CGs, battlers and the title's pictures, by their name in lower case.
  MF_SMOOTH_FOLDERS = ["faces", "pictures", "battlers", "titles1", "titles2"]

  # The most bytes of enlarged parts a sharp or smooth picture keeps, the least recently drawn let
  # go first: some 900 icons of 24x24 pixels drawn at twice their size.
  MF_SCALED_BYTES = 8 * 1024 * 1024

  alias_method :mf_native_dispose, :dispose unless method_defined?(:mf_native_dispose)

  # Where the bitmap's top left lies on the picture it is copied into, in the game's pixels: x and
  # y for the spare picture of a part drawn anew (see Engine::Scratch), and for a picture made by
  # edges where its sprite stands still on the screen, or a window's skin counted from the window's
  # own top left while it moves, which then keeps no spare pixels (see mf_far_sides); nil for any other.
  #
  # @remarks A box rounds its edges to the canvas' pixels where it lies, so a part drawn anew on a
  #   spare picture rounded from the spare's top left and landed a pixel off the same part drawn
  #   whole.
  attr_accessor :mf_away

  # Whether the bitmap made now is made by edges, see mf_by_edges.
  @mf_making_by_edges = false

  # Makes a bitmap by size for a box that shows on the screen whole, such as a root's picture: it
  # holds the most of the canvas' pixels the box takes by its edges wherever it lies (Layer.reach),
  # and what draws up to its right or bottom fills them, see mf_far_sides and Sprite#mf_fit_edges.
  #
  # @param width [Integer] Its width in the game's pixels.
  # @param height [Integer] Its height.
  # @return [Bitmap] The bitmap.
  def self.mf_by_edges(width, height)
    @mf_making_by_edges = true
    new(width, height)
  ensure
    @mf_making_by_edges = false
  end

  # Tells whether the bitmap made now is made by edges.
  #
  # @return [Boolean] Whether it is.
  def self.mf_making_by_edges?
    @mf_making_by_edges ? true : false
  end

  # Makes a bitmap: one made by size holds the factor's pixels for each pixel asked for, fewer when
  # the engine has no room for them; one loaded from a file holds the file's, and enlarges by whole
  # pixels where it is one of MF_SHARP_FILES, see mf_sharp!, smoothly where it lies in one of
  # MF_SMOOTH_FOLDERS.
  #
  # @param args [Array] A path, or a width and a height.
  def initialize(*args)
    @mf_by_size = args.size == 2
    @mf_sharp = args.size == 1 && MF_SHARP_FILES.include?(File.basename(args[0].to_s, ".*").downcase)
    @mf_smooth = args.size == 1 && !@mf_sharp && args[0].to_s.downcase.split(%r{[\\/]})[0...-1].any? { |folder| MF_SMOOTH_FOLDERS.include?(folder) }
    @mf_world_screen = @mf_by_size && Mod_Framework::Screen::Layer.world_screen_sized?(args[0], args[1])
    scale = @mf_by_size ? Mod_Framework::Screen::Layer.bitmap_scale(args[0], args[1]) : 1
    width = args[0].to_i
    height = args[1].to_i
    by_edges = @mf_by_size && Bitmap.mf_making_by_edges?
    @mf_clear = @mf_by_size
    begin
      return mf_native_initialize(*args) if scale == 1

      layer = Mod_Framework::Screen::Layer
      size = by_edges ? [layer.reach(width, scale), layer.reach(height, scale)] : [(width * scale).round, (height * scale).round]
      mf_native_initialize([size[0], 1].max, [size[1], 1].max)
    rescue RGSSError => error
      smaller = Mod_Framework::Screen::Layer.smaller_scale(scale)
      raise if smaller >= scale

      Mod_Framework::Screen.log(format("could not make a bitmap of %dx%d at scale %.3f (%s), so it takes scale %.3f",
                                       width, height, scale, error.message, smaller))
      scale = smaller
      retry
    end
    @scale = scale
    @mf_by_edges = by_edges
    @logical_width = width
    @logical_height = height
  end

  # Marks a picture to enlarge as pixel art, as an icon sheet does, wherever it is drawn bigger onto
  # a bitmap at a higher scale: by whole pixels at every size, each taking its nearest (the sharp
  # sampling of the framework's pictures).
  #
  # @remarks Each part drawn bigger is copied once and kept, so a marked picture's pixels must not
  #   change after it is first drawn.
  # @return [Bitmap] self
  def mf_sharp!
    @mf_sharp = true
    self
  end

  # Tells whether the picture enlarges as pixel art, see mf_sharp!.
  #
  # @return [Boolean] Whether it does.
  def mf_sharp?
    @mf_sharp ? true : false
  end

  # Tells whether the picture is painted art from a file, which enlarges smoothly while HD Text is
  # on, see MF_SMOOTH_FOLDERS.
  #
  # @return [Boolean] Whether it is.
  def mf_smooth?
    @mf_smooth && Mod_Framework::Screen::Layer.hd? ? true : false
  end

  # Tells a part of a sharp picture, or of a smooth one while HD Text is on, enlarged to a size in
  # the canvas' pixels, made through the framework's picture scaling and kept by its place and size,
  # MF_SCALED_BYTES at the most.
  #
  # @remarks A copy the game's Cache makes of a picture, such as a face in another hue, carries the
  #   picture's kept parts along, so each bitmap keeps only the parts it made itself.
  # @param part [Rect] The part, in the picture's own pixels.
  # @param width [Integer] The width it takes.
  # @param height [Integer] The height it takes.
  # @return [Bitmap, nil] The enlarged part at scale 1; nil where the picture is neither sharp nor
  #   smooth, the part not enlarged, or the DLL plans no scaling.
  def mf_scaled_part(part, width, height)
    sampling = @mf_sharp ? :sharp : (mf_smooth? ? :smooth : nil)
    return nil unless sampling && width >= part.width && height >= part.height && (width > part.width || height > part.height)

    mf_own_parts
    name = [part.x, part.y, part.width, part.height, width, height]
    Mod_Framework::Screen::Layer.plain { @mf_scaled_parts.picture(name, [self, part], [width, height], :fill, sampling) }
  end

  # Takes a smooth copy of the whole picture at a scale for a sprite that shows it, see
  # Sprite#mf_show: one copy per scale, made once and shared by every sprite showing the picture at
  # it, until the last lets go of it (mf_release_copy) or the picture is freed.
  #
  # @param scale [Numeric] The scale.
  # @param make [Boolean] Whether to make the copy where none is kept yet.
  # @return [Bitmap, nil] The copy at that scale; nil where none is kept and none made, or without
  #   the DLL's plan.
  def mf_take_copy(scale, make = true)
    mf_own_copies
    kept = @mf_copies[scale]
    unless kept && !kept[0].disposed?
      copy = make ? mf_smooth_copy(scale) : nil
      return nil unless copy

      kept = @mf_copies[scale] = [copy, 0]
    end
    kept[1] += 1
    kept[0]
  end

  # Lets go of a smooth copy a sprite took (mf_take_copy), freeing it once no sprite shows it.
  #
  # @param copy [Bitmap] The copy.
  def mf_release_copy(copy)
    return unless @mf_copies && @mf_copies_of.equal?(self)

    scale, kept = @mf_copies.find { |_, each| each[0].equal?(copy) }
    return unless kept

    kept[1] -= 1
    return if kept[1] > 0

    @mf_copies.delete(scale)
    copy.dispose unless copy.disposed?
  end

  # Frees the bitmap, the enlarged parts it keeps (mf_scaled_part) and its smooth copies
  # (mf_take_copy), and forgets what shows it.
  def dispose
    @mf_shown_by = nil
    @mf_scaled_parts.dispose if @mf_scaled_parts && @mf_parts_of.equal?(self)
    if @mf_copies && @mf_copies_of.equal?(self)
      @mf_copies.each_value { |copy, _| copy.dispose unless copy.disposed? }
      @mf_copies.clear
    end
    mf_native_dispose
  end

  # Tells whether the bitmap is known to be fully clear: made by a size or cleared whole, and not
  # drawn on since. One from a file, one the engine made, such as a picture of the screen, and one
  # whose address a script knows (object_id) never is.
  #
  # @return [Boolean] Whether it is.
  def mf_clear?
    @mf_clear ? true : false
  end

  # Clears the bitmap, which is known to be clear from then on, see mf_clear?.
  def clear
    mf_native_clear
    return if @mf_clear || @mf_address_told || !@mf_by_size

    @mf_clear = true
    mf_tell_shown
  end

  # Notes that something draws on the bitmap, so one known to be clear no longer is.
  def mf_drawn
    return unless @mf_clear

    @mf_clear = false
    mf_tell_shown
  end

  # Tells the bitmap's id, from which on it is never known to be clear again, see mf_clear?.
  #
  # @remarks A script's own library finds the pixels by this id and may write them at any time; the
  #   framework's scripts ask UI::Pictures.id_of instead.
  # @return [Integer] The id.
  [:object_id, :__id__].each do |name|
    define_method(name) do
      @mf_address_told = true
      mf_drawn
      mf_native_object_id
    end
  end

  # Has the bitmap tell a sprite or a plane that shows it whenever it turns clear or is drawn on.
  #
  # @param shower [Sprite, Plane] The sprite or plane.
  # @return [Boolean] Whether it does; false for a bitmap that is never known to be clear.
  def mf_show_on(shower)
    return false unless @mf_by_size && !@mf_address_told

    (@mf_shown_by ||= Mod_Framework::Screen::IdList.new(Mod_Framework::Screen::Painted)).add(shower)
    true
  end

  # Forgets a sprite or a plane that shows the bitmap no longer.
  #
  # @param shower [Sprite, Plane] The sprite or plane.
  def mf_show_off(shower)
    @mf_shown_by.remove(shower) if @mf_shown_by
  end

  # Tells whether the bitmap was made by edges, see Bitmap.mf_by_edges.
  #
  # @return [Boolean] Whether it was.
  def mf_by_edges?
    @mf_by_edges ? true : false
  end

  # Tells where a spot of the game's pixels lies among the bitmap's own pixels, unrounded, on the
  # grid its boxes round their edges to (mf_edges).
  #
  # @param x [Numeric] The spot's x.
  # @param y [Numeric] Its y.
  # @return [Array<Numeric>] Its x and y among the bitmap's own pixels.
  def mf_real_spot(x, y)
    return [x, y] unless @scale

    layer = Mod_Framework::Screen::Layer
    away_x, away_y = @mf_away || [0, 0]
    [(x + away_x) * @scale - layer.real(away_x, @scale), (y + away_y) * @scale - layer.real(away_y, @scale)]
  end

  # Turns a box a shape fills into the bitmap's own pixels by its edges where it lies on the picture
  # the bitmap is copied into (mf_filled_edges), without the spare pixels past a far side mf_box adds.
  #
  # @param x [Numeric] The box's left.
  # @param y [Numeric] Its top.
  # @param width [Numeric] Its width.
  # @param height [Numeric] Its height.
  # @return [Array<Integer>] x, y, width and height.
  def mf_real_box(x, y, width, height)
    mf_filled_edges(x, y, width, height)
  end

  # Draws through a block with the sides of the boxes a part fills reaching other edges at the
  # bitmap's own pixels (mf_filled_edges), as Canvas#reaching asks while the part draws.
  #
  # @param reach [Array<Numeric>] The box's left, top, right and bottom in the game's pixels of the
  #   picture the bitmap is copied into (mf_away), then the edges they reach at that picture's own
  #   pixels.
  # @yield Draws the part.
  def mf_reaching(reach)
    before = @mf_reach
    @mf_reach = reach
    yield
  ensure
    @mf_reach = before
  end

  # Tells where a spot of the bitmap's own pixels lies in the game's pixels, as mf_real_spot turned
  # back.
  #
  # @param x [Numeric] The spot's x among the bitmap's own pixels.
  # @param y [Numeric] Its y.
  # @return [Array<Numeric>] Its x and y in the game's pixels.
  def mf_game_spot(x, y)
    return [x, y] unless @scale

    layer = Mod_Framework::Screen::Layer
    away_x, away_y = @mf_away || [0, 0]
    [(x + layer.real(away_x, @scale)) / @scale.to_f - away_x, (y + layer.real(away_y, @scale)) / @scale.to_f - away_y]
  end

  # Tells the bitmap's own pixels the outline of a box takes, one of them thick: its left and top
  # line on the box's first column and row, its right and bottom line on its last. Along a far side
  # with spare pixels past it (mf_far_sides) a line runs from the last column or row every place of
  # the bitmap on the canvas shows through the spare ones, so it never drops out of sight.
  #
  # @param x [Numeric] The box's left.
  # @param y [Numeric] Its top.
  # @param width [Numeric] Its width.
  # @param height [Numeric] Its height.
  # @return [Array<Integer>] The left line's column, the top line's row, the right line's first
  #   column and width, and the bottom line's first row and height.
  def mf_outline(x, y, width, height)
    left, top, across, down = mf_box(x, y, width, height)
    right_far, bottom_far = mf_far_sides(x, y, width, height)
    right = right_far ? [(@logical_width * @scale).floor - 1, left].max : left + across - 1
    bottom = bottom_far ? [(@logical_height * @scale).floor - 1, top].max : top + down - 1
    [left, top, right, left + across - right, bottom, top + down - bottom]
  end

  # Turns a box into the canvas' pixels by its edges (Layer.box), up to the bitmap's spare pixels
  # past a far side it reaches, see mf_far_sides.
  #
  # @param x [Numeric] The box's left.
  # @param y [Numeric] Its top.
  # @param width [Numeric] Its width.
  # @param height [Numeric] Its height.
  # @return [Array<Integer>] x, y, width and height.
  def mf_box(x, y, width, height)
    box = mf_filled_edges(x, y, width, height)
    right, bottom = mf_far_sides(x, y, width, height)
    box[2] = mf_native_width - box[0] if right
    box[3] = mf_native_height - box[1] if bottom
    box
  end

  # Tells which far sides of a bitmap made by edges a box reaches where what draws there fills the
  # spare pixels past them (mf_spare_sides): none once the bitmap knows where it stands (mf_away),
  # since its edges then lie where its sprite shows them.
  #
  # @param x [Numeric] The box's left.
  # @param y [Numeric] Its top.
  # @param width [Numeric] Its width.
  # @param height [Numeric] Its height.
  # @return [Array<Boolean>] Whether it reaches the right side, and whether the bottom side.
  def mf_far_sides(x, y, width, height)
    @mf_away ? [false, false] : mf_spare_sides(x, y, width, height)
  end

  # Tells which far sides of a bitmap made by edges a box reaches where the bitmap holds spare
  # pixels past the box's own (Layer.box), which the box shows by its edges at some places.
  #
  # @param x [Numeric] The box's left.
  # @param y [Numeric] Its top.
  # @param width [Numeric] Its width.
  # @param height [Numeric] Its height.
  # @return [Array<Boolean>] Whether it reaches the right side, and whether the bottom side.
  def mf_spare_sides(x, y, width, height)
    return [false, false] unless @mf_by_edges

    box = Mod_Framework::Screen::Layer.box(x, y, width, height, @scale)
    [x + width >= @logical_width && box[0] + box[2] < mf_native_width,
     y + height >= @logical_height && box[1] + box[3] < mf_native_height]
  end

  # Tells how wide a text draws on the bitmap, in the game's pixels, unrounded: in the font draw_text
  # takes at the scale (see mf_in_font), which runs wider or narrower than text_size tells, the
  # engine's at the game's font size.
  #
  # @param text [String] The text.
  # @return [Numeric] The width.
  def mf_drawn_width(text)
    return text_size(text).width unless @scale

    mf_in_font { |shrink| text_size(text).width / (shrink || 1) } / @scale.to_f
  end

  # Tells the bitmap's own pixel the top left of a box lies on, see mf_edges.
  #
  # @param x [Numeric] The box's left in the game's pixels.
  # @param y [Numeric] Its top.
  # @return [Array<Integer>] The pixel's x and y.
  def mf_corner(x, y)
    @scale ? mf_edges(x, y, 0, 0)[0, 2] : [x.round, y.round]
  end

  # Draws through a block from a spot of the bitmap's own pixels as if a picture at a scale started
  # there, such as a text on a shared sheet.
  #
  # @remarks A spot told in the game's pixels would round what is drawn otherwise at every spot.
  # @param x [Integer] The spot's x among the bitmap's own pixels.
  # @param y [Integer] Its y.
  # @param scale [Numeric] The scale.
  # @yieldparam left [Integer] Where the spot lies for what the block draws.
  # @yieldparam top [Integer] Its top.
  # @return [Object] What the block answers.
  def mf_from(x, y, scale)
    kept = [@scale, @mf_spot, @mf_away]
    @scale = scale == 1 ? nil : scale
    @mf_spot = @scale && [x, y]
    @mf_away = nil
    @scale ? yield(0, 0) : yield(x, y)
  ensure
    @scale, @mf_spot, @mf_away = kept
  end

  # Runs a block with the font set to the size a text lined up left draws in, handing it where
  # draw_text puts the text's line among the bitmap's own pixels.
  #
  # @param x [Numeric] The text's box's left.
  # @param y [Numeric] Its top.
  # @param width [Numeric] Its width.
  # @param height [Numeric] Its height.
  # @yieldparam left [Integer] Where the text starts.
  # @yieldparam top [Integer] The top of the box the engine centres the line in.
  # @yieldparam room [Integer] How wide a text draws there in that size.
  # @yieldparam tall [Integer] That box's height.
  # @return [Object, nil] What the block answers; nil for a font bigger than the engine draws.
  def mf_on_line(x, y, width, height)
    return yield(x, y, width, height) unless @scale

    mf_in_font do |shrink, _least, size|
      next nil if shrink

      left, wide = mf_text_sides(x, width, 0)
      top, tall = mf_text_rows(y, height, size)
      yield left, top, wide - MF_TEXT_ROOM, tall
    end
  end

  # Tells the bitmap's scale, the canvas' pixels per pixel of the game's.
  #
  # @return [Numeric] The scale.
  def mf_scale_value
    @scale || 1
  end

  # Tells whether the bitmap was made by size, so no one else, such as the game's Cache, shares it.
  #
  # @return [Boolean] Whether it was.
  def mf_by_size?
    @mf_by_size ? true : false
  end

  # Tells whether the bitmap is a picture of the world's screen, see Layer.world_screen_sized?.
  #
  # @return [Boolean] Whether it is.
  def mf_world_screen?
    @mf_world_screen ? true : false
  end

  # Marks a bitmap the engine made at the canvas' pixels, such as a snapshot, as one at a scale.
  #
  # @param scale [Numeric] The scale.
  # @return [Bitmap] self
  def mf_mark(scale)
    return self if scale == 1

    @scale = scale
    @logical_width = (mf_native_width / scale).round
    @logical_height = (mf_native_height / scale).round
    self
  end

  # Tells the width in the game's pixels.
  #
  # @return [Integer] The width.
  def width
    @logical_width || mf_native_width
  end

  # Tells the height in the game's pixels.
  #
  # @return [Integer] The height.
  def height
    @logical_height || mf_native_height
  end

  # Tells the whole bitmap's box in the game's pixels.
  #
  # @return [Rect] The box.
  def rect
    @scale ? Rect.new(0, 0, @logical_width, @logical_height) : mf_native_rect
  end

  # Readies the bitmap to be copied from: nothing to do for most, while a game window's contents
  # paint what waits on them (GameDrawing.paint).
  def mf_ready
  end

  # Copies part of another bitmap, stretched where the two scales differ.
  #
  # @param x [Integer] Where it goes.
  # @param y [Integer] Where it goes.
  # @param source [Bitmap] The bitmap copied from.
  # @param source_rect [Rect] The part copied.
  # @param opacity [Integer] The opacity, 0 to 255.
  def blt(x, y, source, source_rect, opacity = 255)
    source.mf_ready
    to = @scale || 1
    from = source.mf_scale_value
    return mf_native_blt(x, y, source, source_rect, opacity) if to == 1 && from == 1

    layer = Mod_Framework::Screen::Layer
    from_box = layer.box(source_rect.x, source_rect.y, source_rect.width, source_rect.height, from)
    if to == from
      to_box = mf_edges(x, y, 0, 0)[0, 2] + from_box[2, 2]
      mf_native_blt(to_box[0], to_box[1], source, Rect.new(*from_box), opacity)
    else
      to_box = to == 1 ? [x, y, source_rect.width, source_rect.height] : mf_edges(x, y, source_rect.width, source_rect.height)
      mf_enlarged_blt(to_box, source, Rect.new(*from_box), opacity)
    end
    mf_fill_spare(x, y, source_rect.width, source_rect.height, to_box)
  end

  # Copies a piece of a window's skin into a box as a nine-slice (mf_sliced_blt), over the pixels the
  # box covers by its edges (mf_edges), so pieces side by side meet; a piece of a skin at another
  # scale is copied by blt, which stretches it into the same pixels.
  #
  # @remarks A piece copied at its own rounded size left a line of what lay under it between two
  #   pieces, or lay a pixel over the next one, wherever its box rounded to another size.
  # @param x [Numeric] The box's left.
  # @param y [Numeric] Its top.
  # @param source [Bitmap] The skin copied from.
  # @param source_rect [Rect] The piece copied.
  # @param width [Numeric] The box's width, the piece's by default; another only from a skin at the
  #   bitmap's own scale.
  # @param height [Numeric] Its height.
  def mf_piece_blt(x, y, source, source_rect, width = source_rect.width, height = source_rect.height)
    return blt(x, y, source, source_rect) unless @scale && source.mf_scale_value == @scale

    box = mf_edges(x, y, width, height)
    mf_sliced_blt(box, source, Mod_Framework::Screen::Layer.box(source_rect.x, source_rect.y, source_rect.width, source_rect.height, @scale))
  end

  # Copies another bitmap from its top left over the canvas' pixels a box covers by its edges, the
  # pixels clear_rect and fill_rect take for the box; at another scale it is stretched into them.
  #
  # @param x [Integer] The box's left.
  # @param y [Integer] Its top.
  # @param width [Integer] Its width.
  # @param height [Integer] Its height.
  # @param source [Bitmap] The bitmap copied from, holding a pixel more each way than the box at
  #   the same scale.
  def mf_cover(x, y, width, height, source)
    return blt(x, y, source, Rect.new(0, 0, width, height)) unless @scale && source.mf_scale_value == @scale

    box = mf_edges(x, y, width, height)
    mf_native_blt(box[0], box[1], source, Rect.new(0, 0, box[2], box[3]))
    mf_fill_spare(x, y, width, height, box)
  end

  # Copies part of another bitmap into a box, stretched to fit.
  #
  # @param dest_rect [Rect] The box it goes into.
  # @param source [Bitmap] The bitmap copied from.
  # @param source_rect [Rect] The part copied.
  # @param opacity [Integer] The opacity, 0 to 255.
  def stretch_blt(dest_rect, source, source_rect, opacity = 255)
    source.mf_ready
    return mf_native_stretch_blt(dest_rect, source, Mod_Framework::Screen::Layer.rect(source_rect, source.mf_scale_value), opacity) unless @scale

    box = source.mf_sharp? ? mf_edges(dest_rect.x, dest_rect.y, dest_rect.width, dest_rect.height) : mf_filled_edges(dest_rect.x, dest_rect.y, dest_rect.width, dest_rect.height)
    mf_enlarged_blt(box, source, Mod_Framework::Screen::Layer.rect(source_rect, source.mf_scale_value), opacity)
    mf_fill_spare(dest_rect.x, dest_rect.y, dest_rect.width, dest_rect.height, box)
  end

  # Copies part of another bitmap stretched into a box of this one's pixels, a sharp picture's
  # part enlarged by whole pixels and a smooth one's smoothly, see mf_scaled_part.
  #
  # @param box [Array<Integer>] x, y, width and height in this bitmap's pixels.
  # @param source [Bitmap] The bitmap copied from.
  # @param part [Rect] The part copied, in its pixels.
  # @param opacity [Integer] The opacity, 0 to 255.
  def mf_enlarged_blt(box, source, part, opacity)
    scaled = source.mf_scaled_part(part, box[2], box[3])
    return mf_native_blt(box[0], box[1], scaled, scaled.mf_native_rect, opacity) if scaled

    mf_native_stretch_blt(Rect.new(*box), source, part, opacity)
  end

  # Fills a box with a color.
  #
  # @param args [Array] x, y, width, height and the color, or a Rect and the color.
  def fill_rect(*args)
    @scale ? mf_native_fill_rect(*mf_scaled_box(args)) : mf_native_fill_rect(*args)
  end

  # Fills a box with a gradient.
  #
  # @remarks A Rect stays one: with the box as four numbers the engine takes false for down.
  # @param args [Array] x, y, width, height, two colors and whether it runs downward, or a Rect in
  #   place of the first four.
  def gradient_fill_rect(*args)
    return mf_native_gradient_fill_rect(*args) unless @scale

    x, y, width, height, *rest = mf_scaled_box(args)
    box = args[0].is_a?(Rect) ? [Rect.new(x, y, width, height)] : [x, y, width, height]
    mf_native_gradient_fill_rect(*(box + rest))
  end

  # Clears a box.
  #
  # @param args [Array] x, y, width and height, or a Rect.
  def clear_rect(*args)
    @scale ? mf_native_clear_rect(*mf_scaled_box(args)) : mf_native_clear_rect(*args)
  end

  # Reads a pixel's color from a pixel of the canvas that holds it, whether the picture was filled
  # in boxes or stretched onto the canvas.
  #
  # @remarks The engine stretches a pixel x onto the canvas' pixels past x times the scale up to and
  #   with (x + 1) times the scale, so the middle of its box can hold the pixel before it, such as
  #   the dark corner beside a painted windowskin's first text color at scale 1.5.
  # @param x [Integer] Its x.
  # @param y [Integer] Its y.
  # @return [Color] The color.
  def get_pixel(x, y)
    return mf_native_get_pixel(x, y) unless @scale

    mf_native_get_pixel(mf_holding(x, mf_native_width), mf_holding(y, mf_native_height))
  end

  # Sets a pixel's color, every pixel of it on the canvas.
  #
  # @param x [Integer] Its x.
  # @param y [Integer] Its y.
  # @param color [Color] The color.
  def set_pixel(x, y, color)
    return mf_native_set_pixel(x, y, color) unless @scale

    mf_native_fill_rect(*(mf_edges(x, y, 1, 1) + [color]))
  end

  # Blurs the picture around its middle, one at a scale in the game's pixels, stretched back.
  #
  # @remarks The engine takes 302 ms for the background of a battle at 1280x960.
  # @param angle [Integer] How far it spins, in degrees.
  # @param division [Integer] How many copies it blends.
  def radial_blur(angle, division)
    return mf_spin(angle, division) unless @scale && @scale > 1

    small = Mod_Framework::Screen::Layer.plain { Bitmap.new(width, height) }
    small.mf_native_stretch_blt(small.mf_native_rect, self, mf_native_rect)
    small.mf_spin(angle, division)
    mf_native_clear_rect(mf_native_rect)
    mf_native_stretch_blt(mf_native_rect, small, small.mf_native_rect)
  ensure
    small.dispose if small
  end

  # Blurs the picture's own pixels around its middle in the DLL, by the engine where the DLL finds none.
  #
  # @param angle [Integer] How far it spins, in degrees.
  # @param division [Integer] How many copies it blends.
  def mf_spin(angle, division)
    mf_native_radial_blur(angle, division) unless Mod_Framework::UI::Pictures.radial_blur(self, angle, division)
  end

  # Tells, for each of the game's pixels along a side of a bitmap at a scale, the canvas' line
  # get_pixel reads it from and the lines set_pixel writes it to, as UI::Pictures hands them to the
  # DLL.
  #
  # @param across [Boolean] True for the columns, false for the rows.
  # @return [Array<Integer>] The line read, the first line written and the lines written, of each
  #   pixel one after another.
  def mf_game_pixels(across)
    length, size = across ? [width, mf_native_width] : [height, mf_native_height]
    lines = []
    length.times do |at|
      first, _top, count, _height = Mod_Framework::Screen::Layer.box(at, 0, 1, 1, @scale)
      lines.push(mf_holding(at, size), first, count)
    end
    lines
  end

  # Draws a text in the font times the scale, so it stays sharp.
  #
  # @remarks text_size stays the engine's, at the game's font size, so every layout stays as at
  #   640x480.
  # @param args [Array] x, y, width, height, the text and its alignment, or a Rect in place of the
  #   first four.
  def draw_text(*args)
    return mf_native_draw_text(*args) unless @scale

    x, y, width, height, text, align = mf_unpacked(args)
    align ||= 0
    mf_in_text_box(x, y, width, height, text, align) do |left, top, wide, tall, shrink|
      if shrink
        mf_draw_large_text(left, top, wide, tall, text, align, shrink)
      else
        mf_native_draw_text(left, top, wide, tall, text, align)
      end
    end
  end

  # Tells the box draw_text draws a text in, in the font set now, which reaches past the text's own.
  #
  # @param args [Array] As draw_text takes them.
  # @return [Array<Numeric>] Its left, top, right and bottom in the game's pixels, unrounded.
  def mf_text_box(*args)
    x, y, width, height, text, align = mf_unpacked(args)
    return [x, y, x + width, y + height] unless @scale

    mf_in_text_box(x, y, width, height, text, align || 0) do |left, top, wide, tall, _shrink|
      [left, top, left + wide, top + tall].map { |edge| edge / @scale.to_f }
    end
  end

  # Tells how high a line of the bitmap's font is in a size, kept for the next time.
  #
  # @remarks The engine tells the font's own height for every text but an empty one.
  # @param size [Integer] The size, the font's own by default.
  # @return [Integer] The height.
  def mf_line_height(size = font.size)
    font = self.font
    key = Mod_Framework::UI::Engine::Style.font_traits(font, size) << (font.outline ? true : false)
    found = MF_LINE_HEIGHTS[key]
    return found if found

    MF_LINE_HEIGHTS.clear if MF_LINE_HEIGHTS.size >= MF_MOST_LINE_HEIGHTS
    set = font.size
    font.size = size
    height = MF_LINE_HEIGHTS[key] = text_size("H").height
    font.size = set
    height
  end

  private

  # Runs a block with the font at the size a text draws in, handing it the box the engine draws the
  # text in among the bitmap's own pixels.
  #
  # @param x [Numeric] The text's box's left in the game's pixels.
  # @param y [Numeric] Its top.
  # @param width [Numeric] Its width.
  # @param height [Numeric] Its height.
  # @param text [Object] The text.
  # @param align [Integer] How the text lines up, as draw_text takes it.
  # @yieldparam left [Integer] The box's left.
  # @yieldparam top [Integer] Its top.
  # @yieldparam wide [Integer] Its width.
  # @yieldparam tall [Integer] Its height.
  # @yieldparam shrink [Float, nil] How much smaller than asked the font is, see mf_in_font.
  # @return [Object] What the block answers.
  def mf_in_text_box(x, y, width, height, text, align)
    left, wide = mf_text_sides(x, width, align)
    mf_in_font do |shrink, least, size|
      if shrink
        _left, top, _wide, tall = mf_edges(x, y, width, height)
      else
        mf_fit_text(text.to_s, wide, least)
        top, tall = mf_text_rows(y, height, size)
      end
      yield left, top, wide, tall, shrink
    end
  end

  # Has the sprites and planes that show the bitmap follow whether it is clear.
  def mf_tell_shown
    @mf_shown_by.each { |shower| shower.mf_follow_clear } if @mf_shown_by
  end

  # Tells the columns of the box the engine draws a text in among the bitmap's own pixels: the box's
  # own, a pixel more per scale and MF_TEXT_ROOM toward where the text runs out.
  #
  # @remarks The font's letters round to whole pixels at each size, and the engine squeezes a text
  #   wider than its box.
  # @param x [Numeric] The text's box's left in the game's pixels.
  # @param width [Numeric] Its width.
  # @param align [Integer] How the text lines up, as draw_text takes it.
  # @return [Array<Integer>] The left and the width.
  def mf_text_sides(x, width, align)
    left, _top, wide = mf_edges(x, 0, width, 0)
    room = @scale.ceil + MF_TEXT_ROOM
    [left - (align == 2 ? room : (align == 1 ? room / 2 : 0)), wide + room]
  end

  # Tells the rows of the box the engine draws a text in, in the font set now, among the bitmap's own
  # pixels: its line starts no higher than at scale 1 while it ends inside the bitmap.
  #
  # @remarks A line as high as its box would lose its descenders to it, so such a box grows alike on
  #   both sides.
  # @param y [Numeric] The text's box's top in the game's pixels.
  # @param height [Numeric] Its height.
  # @param size [Integer] The font's size in the game's pixels.
  # @return [Array<Integer>] The top and the height.
  def mf_text_rows(y, height, size)
    _left, top, _wide, tall = mf_edges(0, y, 0, height)
    grow = font.size >= tall ? MF_TEXT_ROOM : 0
    top -= grow
    tall += 2 * grow
    line = mf_line_height
    start = mf_line_top(top, tall, line)
    highest = mf_corner(0, mf_line_top(y, height, mf_line_height(size)))[1]
    [top + [[highest - start, mf_native_height - start - line].min, 0].max, tall]
  end

  # Gives the bitmap a keeper of the enlarged parts it makes itself, see mf_scaled_part.
  def mf_own_parts
    return if @mf_scaled_parts && @mf_parts_of.equal?(self)

    @mf_scaled_parts = Mod_Framework::UI::Engine::Scaled::Copies.new(false, MF_SCALED_BYTES)
    @mf_parts_of = self
  end

  # Gives the bitmap a keeper of the smooth copies it makes itself, see mf_take_copy.
  def mf_own_copies
    return if @mf_copies && @mf_copies_of.equal?(self)

    @mf_copies = {}
    @mf_copies_of = self
  end

  # Makes a smooth copy of the whole picture at a scale.
  #
  # @param scale [Numeric] The scale.
  # @return [Bitmap, nil] The copy; nil without the DLL's plan.
  def mf_smooth_copy(scale)
    Mod_Framework::Screen::Layer.plain do
      room = [(width * scale).round, (height * scale).round]
      plan = Mod_Framework::UI::Engine::Scaled.plan(width, height, room, :fill, :smooth)
      plan ? Mod_Framework::UI::Engine::Scaled.picture(self, rect, plan, :smooth).mf_mark(scale) : nil
    end
  end

  # Tells where the engine's draw_text starts a text's line in a box: centred in it.
  #
  # @param top [Numeric] The box's top.
  # @param height [Numeric] Its height.
  # @param line [Integer] The line's height, see mf_line_height.
  # @return [Numeric] The line's top.
  def mf_line_top(top, height, line)
    top + (height - line) / 2
  end

  # Turns a box into the canvas' pixels by its edges (Layer.box) where they lie on the picture the
  # bitmap is copied into (mf_away), counted from the bitmap's top left or from the spot drawn from
  # (mf_from).
  #
  # @param x [Numeric] The box's left.
  # @param y [Numeric] Its top.
  # @param width [Numeric] Its width.
  # @param height [Numeric] Its height.
  # @return [Array<Integer>] x, y, width and height.
  def mf_edges(x, y, width, height)
    layer = Mod_Framework::Screen::Layer
    if @mf_away
      away_x, away_y = @mf_away
      box = layer.box(x + away_x, y + away_y, width, height, @scale)
      box[0] -= layer.real(away_x, @scale)
      box[1] -= layer.real(away_y, @scale)
    else
      box = layer.box(x, y, width, height, @scale)
    end
    if @mf_spot
      box[0] += @mf_spot[0]
      box[1] += @mf_spot[1]
    end
    box
  end

  # Turns a box drawn to fill it, by a color, a shape or art scaled to it, into the canvas' pixels
  # by its edges (mf_edges), its sides reaching as far as the part drawing asks (mf_reaching).
  #
  # @remarks Whole-pixel art and text keep their size, as a box they fill would not.
  # @param x [Numeric] The box's left.
  # @param y [Numeric] Its top.
  # @param width [Numeric] Its width.
  # @param height [Numeric] Its height.
  # @return [Array<Integer>] x, y, width and height.
  def mf_filled_edges(x, y, width, height)
    box = mf_edges(x, y, width, height)
    @mf_reach ? mf_reached(box, x, y, width, height) : box
  end

  # Moves the edges of a box at the bitmap's own pixels that lie on the sides of the part drawing
  # (mf_reaching) to the edges those sides reach.
  #
  # @param box [Array<Integer>] x, y, width and height at the bitmap's own pixels.
  # @param x [Numeric] The box's left in the game's pixels.
  # @param y [Numeric] Its top.
  # @param width [Numeric] Its width.
  # @param height [Numeric] Its height.
  # @return [Array<Integer>] The box.
  def mf_reached(box, x, y, width, height)
    left, top, right, bottom, real_left, real_top, real_right, real_bottom = @mf_reach
    shift_x = shift_y = 0
    if @mf_away
      away_x, away_y = @mf_away
      layer = Mod_Framework::Screen::Layer
      x += away_x
      y += away_y
      shift_x = layer.real(away_x, @scale)
      shift_y = layer.real(away_y, @scale)
    end
    far_x = box[0] + box[2]
    far_y = box[1] + box[3]
    box[0] = real_left - shift_x if x == left
    box[1] = real_top - shift_y if y == top
    far_x = real_right - shift_x if x + width == right
    far_y = real_bottom - shift_y if y + height == bottom
    box[2] = far_x - box[0]
    box[3] = far_y - box[1]
    box
  end

  # Spreads a Rect that leads the arguments into x, y, width and height.
  #
  # @param args [Array] The arguments.
  # @return [Array] The arguments with the box spread.
  def mf_unpacked(args)
    args[0].is_a?(Rect) ? [args[0].x, args[0].y, args[0].width, args[0].height] + args[1..-1] : args
  end

  # Turns the box that leads the arguments into the canvas' pixels.
  #
  # @param args [Array] A box, as x, y, width and height or a Rect, and what follows it.
  # @return [Array] The box on the canvas and what follows it.
  def mf_scaled_box(args)
    x, y, width, height, *rest = mf_unpacked(args)
    mf_box(x, y, width, height) + rest
  end

  # Repeats the last column and row a copy drew into the spare pixels past them where its box
  # reaches a far side, see mf_far_sides; a copy stretched over them put the skin's pieces a pixel
  # off and cut a window's outer frame line where the spare pixels do not show.
  #
  # @param x [Numeric] The copy's box's left, in the game's pixels.
  # @param y [Numeric] Its top.
  # @param width [Numeric] Its width.
  # @param height [Numeric] Its height.
  # @param drawn [Array<Integer>] The pixels the copy drew on the canvas: x, y, width and height.
  def mf_fill_spare(x, y, width, height, drawn)
    right, bottom = mf_far_sides(x, y, width, height)
    left, top, across, down = drawn
    return if across <= 0 || down <= 0

    if right && mf_repeat_line(Rect.new(left + across, top, mf_native_width - left - across, down), Rect.new(left + across - 1, top, 1, down))
      across = mf_native_width - left
    end
    mf_repeat_line(Rect.new(left, top + down, across, mf_native_height - top - down), Rect.new(left, top + down - 1, across, 1)) if bottom
  end

  # Copies a part of a bitmap of the same scale into a box: at its own size where the box has it, else
  # as a nine-slice lays a side, its near and far halves whole at the box's two ends and its middle
  # column or row stretched or cut between them.
  #
  # @param box [Array<Integer>] The box in the bitmap's own pixels: x, y, width and height.
  # @param source [Bitmap] The bitmap copied from.
  # @param part [Array<Integer>] The part copied, in the source's own pixels.
  def mf_sliced_blt(box, source, part)
    mf_slices(part[0], part[2], box[0], box[2]).each do |from_x, wide, to_x, to_wide|
      mf_slices(part[1], part[3], box[1], box[3]).each do |from_y, high, to_y, to_high|
        piece = Rect.new(from_x, from_y, wide, high)
        if wide == to_wide && high == to_high
          mf_native_blt(to_x, to_y, source, piece)
        else
          mf_native_stretch_blt(Rect.new(to_x, to_y, to_wide, to_high), source, piece)
        end
      end
    end
  end

  # Splits a span copied into a span of another length: its near half and its far half at the two
  # ends, whole where they have room, else cut in the middle, its middle line stretched over the
  # room between.
  #
  # @param from [Integer] The copied span's start.
  # @param length [Integer] Its length.
  # @param to [Integer] Where it goes.
  # @param target [Integer] The length it takes there.
  # @return [Array<Array<Integer>>] The slices, each the copied start and length and where it goes
  #   and its length there.
  def mf_slices(from, length, to, target)
    return [[from, length, to, target]] if target == length

    far = ([length, target].min + 1) / 2
    near = [length, target].min - far
    middle = target - near - far
    slices = [[from, near, to, near], [from + length - far, far, to + target - far, far]]
    slices << [from + near, 1, to + near, middle] if middle > 0
    slices.select { |slice| slice[1] > 0 && slice[3] > 0 }
  end

  # Puts a line of the canvas' pixels over spare pixels beside it, in place of what they held.
  #
  # @param spare [Rect] The spare pixels.
  # @param line [Rect] The line, a column or a row.
  # @return [Boolean] Whether any spare pixels took it.
  def mf_repeat_line(spare, line)
    return false if spare.width <= 0 || spare.height <= 0

    mf_native_clear_rect(spare)
    mf_native_stretch_blt(spare, self, line)
    true
  end

  # Tells the canvas' pixel that holds a pixel both where a box put it and where the engine
  # stretched it, when one does; else the stretched one.
  #
  # @param value [Integer] The pixel's x or y.
  # @param size [Integer] The canvas' width or height.
  # @return [Integer] The canvas' x or y.
  def mf_holding(value, size)
    [[(value * @scale).round, (value * @scale).floor + 1].max, size - 1].min
  end

  # Runs a block with the font at the size whose letters fit its size times the scale, the size put
  # back after; above the engine's largest font, at the largest.
  #
  # @yieldparam shrink [Float, nil] How much smaller than asked the font is, nil when it is not.
  # @yieldparam least [Integer] The smallest size the font may take.
  # @yieldparam size [Integer] The font's size in the game's pixels.
  # @return [Object] What the block answers.
  def mf_in_font
    font = self.font
    size = font.size
    wanted = mf_fitting_size(font, size)
    if wanted > MF_LARGEST_FONT
      font.size = MF_LARGEST_FONT
      shrink = MF_LARGEST_FONT.to_f / wanted
    else
      font.size = wanted
      shrink = nil
    end
    yield shrink, mf_least_size(size), size
  ensure
    font.size = size if font
  end

  # Tells the smallest font size a size takes at the scale: a pixel under the size times the scale.
  #
  # @param size [Integer] The size in the game's pixels.
  # @return [Integer] The size on the canvas.
  def mf_least_size(size)
    [(size * @scale).floor - 1, 1].max
  end

  # Makes the font smaller, down to the least size, while a text runs wider than its box on the
  # canvas, which the fitting size, measured on the letters on average, cannot promise.
  #
  # @param text [String] The text.
  # @param width [Integer] The box's width on the canvas.
  # @param least [Integer] The smallest size the font may take.
  def mf_fit_text(text, width, least)
    font = self.font
    fitting = font.size
    font.size -= 1 while font.size > least && mf_text_width(text) + MF_TEXT_ROOM > width
    return if font.size == fitting

    key = Mod_Framework::UI::Engine::Style.font_traits(font, fitting) << @scale
    return if MF_FITTED_TEXTS[key]

    MF_FITTED_TEXTS[key] = true
    Mod_Framework::Screen.log("a text in #{key[0]} at font size #{fitting}, scale #{@scale.round(4)}, drew at #{font.size} to fit its box")
  end

  # Tells a text's width in the font set now, from the kept widths of its letters where they add up to it.
  #
  # @param text [String] The text.
  # @return [Integer] The width as text_size tells it.
  def mf_text_width(text)
    Mod_Framework::UI::Engine::GlyphCache.width(self, text) || text_size(text).width
  end

  # Tells the font size a text takes at a scale: below the framework's normal text size the size
  # times the scale, rounded; else that or as much smaller, down to the least size, as keeps the
  # font's letters no wider than the game's times the scale; above the engine's largest font, the
  # size times the scale.
  #
  # @remarks The font's letters do not widen in proportion to its size, and draw_text squeezes a
  #   text wider than its box by dropping whole columns of pixels, such as the left stems of M, W
  #   and E.
  # @param font [Font] The font.
  # @param size [Integer] Its size in the game's pixels.
  # @return [Integer] The size on the canvas.
  def mf_fitting_size(font, size)
    key = Mod_Framework::UI::Engine::Style.font_traits(font, size) << @scale
    found = MF_FITTING[key]
    return found if found

    exact = size * @scale
    return exact.round if exact.round > MF_LARGEST_FONT

    least = mf_least_size(size)
    if size < Mod_Framework::UI::Engine::Style::TEXT_SIZE
      fitting = [exact.round, least].max
    else
      measure = Bitmap.mf_measure
      measure.font.name = font.name
      measure.font.bold = font.bold
      measure.font.italic = font.italic
      measure.font.size = size
      room = measure.text_size(MF_SAMPLE).width * @scale
      fitting = exact.round.downto(least).find do |each|
        measure.font.size = each
        measure.text_size(MF_SAMPLE).width <= room
      end
    end
    Mod_Framework::Screen.log("texts in #{key[0]} #{size} draw at font size #{fitting || least} at scale #{@scale.round(4)}" \
                              "#{fitting ? '' : ', the smallest tried, whose letters still run wider than the game\'s'}")
    MF_FITTING[key] = fitting || least
  end

  # Hands out the bitmap of scale 1 that the fitting font sizes are measured on.
  #
  # @return [Bitmap] The bitmap.
  def self.mf_measure
    @mf_measure = nil if @mf_measure && @mf_measure.disposed?
    @mf_measure ||= Mod_Framework::Screen::Layer.plain { new(1, 1) }
  end

  # Draws a text whose font is bigger than the engine draws: at the largest font on a scratch
  # bitmap, then stretched into the box.
  #
  # @remarks The scratch takes a copy of the font: a font given to another bitmap belongs to that
  #   one, so the scratch's dispose left this bitmap's font raising "disposed bitmap".
  # @param x [Integer] The box's left on the canvas.
  # @param y [Integer] Its top.
  # @param width [Integer] Its width.
  # @param height [Integer] Its height.
  # @param text [Object] The text.
  # @param align [Integer] Its alignment.
  # @param shrink [Float] How much smaller the font is than wanted.
  def mf_draw_large_text(x, y, width, height, text, align, shrink)
    small_width = [(width * shrink).ceil, 1].max
    small_height = [(height * shrink).ceil, 1].max
    scratch = Mod_Framework::Screen::Layer.plain { Bitmap.new(small_width, small_height) }
    own = scratch.font
    [:name, :size, :bold, :italic, :outline, :shadow, :color, :out_color].each { |name| own.send("#{name}=", font.send(name)) }
    scratch.mf_native_draw_text(0, 0, small_width, small_height, text, align)
    mf_native_stretch_blt(Rect.new(x, y, width, height), scratch, Rect.new(0, 0, small_width, small_height))
    scratch.dispose
  end
end

class Sprite
  unless private_method_defined?(:mf_native_initialize)
    alias_method :mf_native_initialize, :initialize
    alias_method :mf_native_src_rect, :src_rect
    alias_method :mf_native_src_rect=, :src_rect=
    alias_method :mf_native_bitmap=, :bitmap=
    alias_method :mf_native_bitmap, :bitmap
    alias_method :mf_native_dispose, :dispose
    alias_method :mf_native_update, :update
    alias_method :mf_native_width, :width
    alias_method :mf_native_height, :height
  end

  # The steps per whole the scale painted art shows at is rounded to, so a zoom a hair off keeps
  # the copy it has.
  MF_SCALE_STEPS = 100

  include Mod_Framework::Screen::Scaled
  include Mod_Framework::Screen::Painted
  Mod_Framework::Screen::Scaled.values(self, "@mf_factor", :x, :y, :bush_depth, :wave_amp, :wave_length)
  Mod_Framework::Screen::Scaled.values(self, "@bitmap_scale", :ox, :oy)
  Mod_Framework::Screen::Scaled.values(self, :zoom, :zoom_x, :zoom_y)

  # Makes a sprite, which keeps the game's sizes once the scale layer runs, in the space it is
  # made in, see Layer.space_for.
  #
  # @param args [Array] The viewport, if any.
  def initialize(*args)
    @mf_ui, @mf_share, @mf_world = Mod_Framework::Screen::Layer.space_for(self, args[0])
    mf_native_initialize(*args)
    Mod_Framework::Screen::Layer.adopt(self) if @mf_world
    mf_scaled if Mod_Framework::Screen::Layer.on?
  end

  # Sets every value on the canvas anew from the game's, at the factor now, painted art shown
  # anew at it (mf_show).
  def mf_scaled
    unless @logical
      source = mf_native_src_rect
      @logical_src_rect = Mod_Framework::Screen::LinkedRect.new(source.x, source.y, source.width, source.height)
      @logical_src_rect.owner = self
      mf_take(:x, :y, :ox, :oy, :zoom_x, :zoom_y, :bush_depth, :wave_amp, :wave_length)
    end
    @mf_factor = Mod_Framework::Screen::Layer.factor_of(@mf_ui, @mf_world, @mf_share)
    mf_show(bitmap)
    mf_take_bitmap_scale
    mf_set(@mf_factor, :x, :y, :bush_depth, :wave_amp, :wave_length)
    mf_scale_source
  end

  # Tells the bitmap the sprite shows, the painted art itself where it shows a smooth copy of it.
  #
  # @return [Bitmap, nil] The bitmap.
  def bitmap
    @mf_art_copy ? @mf_art : mf_native_bitmap
  end

  # Puts a bitmap on the canvas: painted art (Bitmap#mf_smooth?) as the smooth copy its picture
  # shares at the scale it shows at (mf_art_scale) where that is not 1; else the bitmap itself. Art
  # that took the place of other art, or whose scale changed, before it held still (Layer.steady?)
  # shows whole pixels until it does, unless its copy is kept already.
  #
  # @remarks Pictures swapped or zoomed every few frames, as in an animation or a Move Picture,
  #   made a copy each frame.
  # @param value [Bitmap, nil] The bitmap.
  def mf_show(value)
    art = value && !value.disposed? && value.mf_smooth? ? value : nil
    scale = art ? mf_art_scale : 1
    @mf_art_wanted = scale
    shown = @mf_art_copy
    return if shown && !shown.disposed? && art.equal?(@mf_art) && shown.mf_scale_value == scale

    steady = art ? mf_steady_art?(art, scale) : true
    copy = scale != 1 ? art.mf_take_copy(scale, steady) : nil
    mf_release_art
    @mf_art = art
    @mf_art_copy = copy
    @mf_art_waiting = scale != 1 && !copy && !@mf_art_steady
    self.mf_native_bitmap = copy || value
    mf_follow_picture
  end

  # Tells the scale painted art shows at on the canvas: the sprite's factor, no larger than the
  # screen's, times its zoom up to whole size, rounded to MF_SCALE_STEPS; 1 while that factor is
  # not above 1, so art keeps its own pixels without the bigger sizes and HD Text.
  #
  # @remarks A copy past whole size took the memory of the whole zoomed picture for no gain the
  #   engine's own enlarging of it lacks.
  # @return [Numeric] The scale.
  def mf_art_scale
    return 1 unless @logical

    factor = @mf_factor
    screen = Mod_Framework::Screen.factor
    factor = screen if screen < factor
    return 1 unless factor > 1

    zoom = @logical_zoom_x
    zoom = @logical_zoom_y if @logical_zoom_y > zoom
    zoom = 1 if zoom > 1
    scale = (factor * zoom * MF_SCALE_STEPS).round / MF_SCALE_STEPS.to_f
    scale > 0 && scale != 1 ? scale : 1
  end

  # Updates the sprite as Sprite#update does, its painted art shown smooth once it stayed long
  # enough or anew at a changed zoom, see mf_show.
  def update
    if @mf_art && !@mf_art.disposed? && (@mf_art_waiting || (mf_art_moved? && mf_art_scale != @mf_art_wanted))
      before = mf_native_bitmap
      mf_show(@mf_art)
      if @logical && !mf_native_bitmap.equal?(before)
        mf_take_bitmap_scale
        mf_scale_source
      end
    end
    mf_native_update
  end

  # Tells whether the zoom or the factor painted art shows at changed since the sprite last looked,
  # noting them.
  #
  # @remarks Working the scale out every frame for every sprite made garbage the game's collector
  #   swept as a stutter.
  # @return [Boolean] Whether they did.
  def mf_art_moved?
    return false if @logical_zoom_x == @mf_seen_zoom_x && @logical_zoom_y == @mf_seen_zoom_y && @mf_factor == @mf_seen_factor

    @mf_seen_zoom_x = @logical_zoom_x
    @mf_seen_zoom_y = @logical_zoom_y
    @mf_seen_factor = @mf_factor
    true
  end

  # Takes the scale of the bitmap the sprite puts on the canvas, which its source box, origin and
  # zoom draw at (mf_scale_source).
  def mf_take_bitmap_scale
    @bitmap_scale = mf_native_bitmap ? mf_native_bitmap.mf_scale_value : 1
  end

  # Tells whether painted art stays on the sprite at one scale long enough to show a smooth copy
  # of it (Layer.steady?), noting when it came or its scale changed: art that took the place of
  # other art before it held still that long, and art whose scale changed at all, as a zoom moves it,
  # waits that long again.
  #
  # @param art [Bitmap] The art.
  # @param scale [Numeric] The scale it shows at, see mf_art_scale.
  # @return [Boolean] Whether it does.
  def mf_steady_art?(art, scale)
    now = Mod_Framework::UI::Engine::Key.frame
    unless art.equal?(@mf_art) && scale == @mf_art_scale
      zoomed = art.equal?(@mf_art) && @mf_art_scale
      @mf_art_swapped = zoomed || !Mod_Framework::Screen::Layer.steady?(@mf_art_since) ? true : false
      @mf_art_since = now
      @mf_art_scale = scale
    end
    @mf_art_steady = !@mf_art_swapped || Mod_Framework::Screen::Layer.steady?(@mf_art_since)
  end

  # Frees the sprite and lets go of its picture and of the smooth copy it shows.
  def dispose
    mf_leave_picture
    mf_release_art
    @mf_art = nil
    mf_native_dispose
  end

  # Lets go of the smooth copy the sprite shows, see Bitmap#mf_take_copy.
  def mf_release_art
    @mf_art.mf_release_copy(@mf_art_copy) if @mf_art_copy && !@mf_art.disposed?
    @mf_art_copy = nil
  end

  # Sets the source box, the origin and the zoom on the canvas for the bitmap's scale.
  def mf_scale_source
    @mf_source = nil
    self.mf_native_ox = Mod_Framework::Screen::Layer.real(@logical_ox, @bitmap_scale)
    self.mf_native_oy = Mod_Framework::Screen::Layer.real(@logical_oy, @bitmap_scale)
    mf_set_zoom
    mf_rect_changed(@logical_src_rect)
  end

  # Sets the source box on the canvas once the game's changed; one set to the box it holds, as the
  # game's characters set theirs every frame, is left alone.
  #
  # @remarks The engine's own source box calls src_rect= back as it is set, so a new Rect goes to
  #   the engine's setter instead.
  # @param rect [Rect] The source box in the game's pixels.
  def mf_rect_changed(rect)
    source = @mf_source
    if source && source[0] == rect.x && source[1] == rect.y && source[2] == rect.width && source[3] == rect.height
      return
    end

    @mf_source = [rect.x, rect.y, rect.width, rect.height]
    self.mf_native_src_rect = Rect.new(*Mod_Framework::Screen::Layer.box(rect.x, rect.y, rect.width, rect.height, @bitmap_scale))
  end

  # Shows a picture made by edges (Bitmap.mf_by_edges) up to the right and the bottom edge of its
  # box on the canvas, each the edge's place scaled and rounded, where the part it shows reaches a
  # far side of the picture (Bitmap#mf_spare_sides); shown as large as the part scaled, the box stopped a pixel short
  # of the screen's edge or of a box beside it at some places. Its owner calls it once it is placed.
  def mf_fit_edges
    picture = bitmap
    return unless @logical && picture && picture.mf_by_edges? && picture.mf_scale_value == @mf_factor

    source = @logical_src_rect
    right_side, bottom_side = picture.mf_spare_sides(source.x, source.y, source.width, source.height)
    return unless right_side || bottom_side

    native = mf_native_src_rect
    width = native.width
    height = native.height
    layer = Mod_Framework::Screen::Layer
    if right_side && @logical_zoom_x == 1
      right = layer.real(@logical_x - @logical_ox + source.width, @mf_factor)
      width = [right - (mf_native_x - mf_native_ox), picture.mf_native_width - native.x].min
    end
    if bottom_side && @logical_zoom_y == 1
      bottom = layer.real(@logical_y - @logical_oy + source.height, @mf_factor)
      height = [bottom - (mf_native_y - mf_native_oy), picture.mf_native_height - native.y].min
    end
    return if width == native.width && height == native.height

    self.mf_native_src_rect = Rect.new(native.x, native.y, [width, 0].max, [height, 0].max)
  end

  # Sets the origin's y without cutting it to the game's whole pixels, for the parts of a drawn
  # window.
  #
  # @param value [Numeric] The origin's y, in the bitmap's pixels.
  def mf_exact_oy=(value)
    @logical_oy = value
    self.mf_native_oy = Mod_Framework::Screen::Layer.real(value, @bitmap_scale)
  end

  # Shows as much of a picture made by edges as its box takes where the picture was rounded
  # (Bitmap#mf_away), for a picture drawn there whole.
  #
  # @remarks Sized by where the sprite stands instead, a window's bottom line dropped out of sight at
  #   some places.
  def mf_fit_rounded
    picture = bitmap
    return unless @logical && picture && @mf_factor != 1 && picture.mf_scale_value == @mf_factor

    width, height = picture.mf_real_box(0, 0, picture.width, picture.height)[2, 2]
    shown = mf_native_src_rect
    self.mf_native_src_rect = Rect.new(0, 0, width, height) unless shown.width == width && shown.height == height
  end

  # Moves the origin so the picture lies as many real rows below the sprite as its box was rounded
  # below the top of the boxes it belongs to, such as a window's bottom below the window.
  #
  # @param top [Integer] The row those boxes were rounded at, in the game's pixels.
  # @param offset [Integer] The box's top from there.
  # @param lead [Numeric] How far below the sprite they start, such as in a window that opens, in the
  #   bitmap's pixels before its zoom.
  def mf_hang(top, offset, lead)
    self.mf_exact_oy = -(offset + lead)
    return unless @bitmap_scale == @mf_factor

    layer = Mod_Framework::Screen::Layer
    self.mf_native_oy = layer.real(top, @mf_factor) - layer.real(top + offset, @mf_factor) - layer.real(lead, @mf_factor)
  end

  # Tells the source box, which callers change in place.
  #
  # @return [Rect] The box, in the bitmap's pixels.
  def src_rect
    @logical ? @logical_src_rect : mf_native_src_rect
  end

  # Sets the source box.
  #
  # @param rect [Rect] The box, in the bitmap's pixels.
  def src_rect=(rect)
    return self.mf_native_src_rect = rect unless @logical

    @logical_src_rect.set(rect.x, rect.y, rect.width, rect.height)
  end

  # Shows a bitmap, its whole box as the source, as Sprite#bitmap= does, painted art as a smooth
  # copy (mf_show).
  #
  # @param value [Bitmap, nil] The bitmap.
  def bitmap=(value)
    mf_show(value)
    return unless @logical

    mf_take_bitmap_scale
    if value
      @logical_src_rect.owner = nil
      @logical_src_rect.set(0, 0, value.width, value.height)
      @logical_src_rect.owner = self
    end
    mf_scale_source
  end

  # Makes the sprite's picture of the world's screen anew at the world's screen now, once a zoom
  # changed its size, the drawn pixels kept in place, and frees the old one.
  #
  # @return [Boolean] Whether it made it anew.
  def mf_fit_screen
    old = bitmap
    return false unless old && !old.disposed? && old.mf_world_screen?

    size = Mod_Framework::Screen::Layer.world_screen
    return false if old.width == size[0] && old.height == size[1]

    fresh = Mod_Framework::Screen::Layer.in_world { ::Bitmap.new(size[0], size[1]) }
    fresh.blt(0, 0, old, old.rect)
    self.bitmap = fresh
    old.dispose
    mf_screen_remade
    true
  end

  # Shows the sprite's picture of the world's screen stretched over the world's screen now, while a
  # zoom step runs, which makes it anew only at its end, see mf_fit_screen.
  def mf_stretch_screen
    old = bitmap
    return unless @logical && old && !old.disposed? && old.mf_world_screen?

    size = Mod_Framework::Screen::Layer.world_screen
    return if old.width == size[0] && old.height == size[1]

    self.mf_native_zoom_x = Mod_Framework::Screen::Layer.zoomed(@logical_zoom_x * size[0] / old.width.to_f, @mf_factor, @bitmap_scale)
    self.mf_native_zoom_y = Mod_Framework::Screen::Layer.zoomed(@logical_zoom_y * size[1] / old.height.to_f, @mf_factor, @bitmap_scale)
  end

  # Called once the sprite's picture of the world's screen was made anew for a zoom; a sprite that
  # draws its picture only when what it shows changes draws it anew here.
  def mf_screen_remade
  end

  # Tells the source box's width.
  #
  # @return [Integer] The width.
  def width
    @logical ? @logical_src_rect.width : mf_native_width
  end

  # Tells the source box's height.
  #
  # @return [Integer] The height.
  def height
    @logical ? @logical_src_rect.height : mf_native_height
  end
end

class Viewport
  unless private_method_defined?(:mf_native_initialize)
    alias_method :mf_native_initialize, :initialize
    alias_method :mf_native_rect, :rect
    alias_method :mf_native_rect=, :rect=
  end

  include Mod_Framework::Screen::Scaled
  Mod_Framework::Screen::Scaled.values(self, "@mf_factor", :ox, :oy)

  # The game's pixels a box may lie beyond the view and still count as shown, since the canvas
  # rounds the box's place and the view's apart.
  MF_VIEW_MARGIN = 1

  # Makes a viewport, the whole screen of its space when no box is given, which keeps the game's
  # sizes once the scale layer runs, in the space it is made in.
  #
  # @param args [Array] x, y, width and height, a Rect, or nothing.
  def initialize(*args)
    layer = Mod_Framework::Screen::Layer
    @mf_ui = layer.ui?
    @mf_share = layer.scene_share
    @mf_world = layer.world?
    @mf_world_full = @mf_world && args.empty?
    if layer.on?
      whole = [0, 0] + (@mf_world ? layer.world_screen : layer.screen(@mf_ui, @mf_share || layer.share))
      box = args.empty? ? whole : (args.size == 1 ? [args[0].x, args[0].y, args[0].width, args[0].height] : args)
      @mf_screen = box if args.empty? && !@mf_world
      @logical_rect = Mod_Framework::Screen::LinkedRect.new(*box)
      @mf_factor = layer.factor_of(@mf_ui, @mf_world, @mf_share)
      mf_native_initialize(*layer.box(@logical_rect.x, @logical_rect.y, @logical_rect.width, @logical_rect.height, @mf_factor))
      @logical_rect.owner = self
      @logical_ox = 0
      @logical_oy = 0
      @logical = true
    else
      mf_native_initialize(*args)
    end
    layer.adopt(self) if @mf_world
    Mod_Framework::Screen::Layouts.made(self)
  end

  # Tells whether the viewport is the world's and covers its whole screen, which grows and shrinks
  # with the zoom.
  #
  # @return [Boolean] Whether it does.
  def mf_world_full?
    @mf_world_full ? true : false
  end

  # Makes the viewport the world's, such as the map's of the characters, and the world's whole
  # screen when it covers the game's.
  def mf_world!
    return if @mf_world

    @mf_world = true
    box = rect
    @mf_world_full = box.x == 0 && box.y == 0 && [box.width, box.height] == Mod_Framework::Screen::Layer.screen(false)
    @mf_screen = nil
    Mod_Framework::Screen::Layer.adopt(self)
    mf_scaled if @logical
  end

  # Sets the box and the offset on the canvas anew, at the factor now. One made as the whole screen
  # and still covering it takes the screen of its space now, one of the world's whole screen that
  # of the zoom now.
  def mf_scaled
    unless @logical
      box = mf_native_rect
      @logical_rect = Mod_Framework::Screen::LinkedRect.new(box.x, box.y, box.width, box.height)
      @logical_rect.owner = self
      mf_take(:ox, :oy)
    end
    @mf_factor = Mod_Framework::Screen::Layer.factor_of(@mf_ui, @mf_world, @mf_share)
    if @mf_world_full
      mf_quietly_set(0, 0, *Mod_Framework::Screen::Layer.world_screen)
    elsif @mf_screen
      mf_follow_screen
    end
    mf_rect_changed(@logical_rect)
    mf_set(@mf_factor, :ox, :oy)
  end

  # Sets the box on the canvas once the game's changed.
  #
  # @remarks The engine's own box calls rect= back as it is set, so a new Rect goes to the
  #   engine's setter instead.
  # @param rect [Rect] The box in the game's pixels.
  def mf_rect_changed(rect)
    self.mf_native_rect = Rect.new(*Mod_Framework::Screen::Layer.box(rect.x, rect.y, rect.width, rect.height, @mf_factor))
  end

  # Sets the box to its space's screen now while it still covers the screen it was made as; one
  # given another box since keeps it.
  def mf_follow_screen
    unless [@logical_rect.x, @logical_rect.y, @logical_rect.width, @logical_rect.height] == @mf_screen
      @mf_screen = nil
      return
    end

    @mf_screen = [0, 0] + Mod_Framework::Screen::Layer.screen(@mf_ui, @mf_share || Mod_Framework::Screen::Layer.share)
    mf_quietly_set(*@mf_screen)
  end

  # Sets the game's box without telling the engine, which mf_scaled tells after.
  #
  # @param box [Array<Integer>] x, y, width and height.
  def mf_quietly_set(*box)
    @logical_rect.owner = nil
    @logical_rect.set(*box)
    @logical_rect.owner = self
  end

  # Tells the box, which callers change in place.
  #
  # @return [Rect] The box.
  def rect
    @logical ? @logical_rect : mf_native_rect
  end

  # Sets the box.
  #
  # @param value [Rect] The box.
  def rect=(value)
    return self.mf_native_rect = value unless @logical

    @logical_rect.set(value.x, value.y, value.width, value.height)
  end

  # Tells whether a box of an object in the viewport shows in its view, counting a box of another
  # space as shown, since its pixels are not the viewport's.
  #
  # @param ui [Boolean] Whether the object is the UI's.
  # @param share [Numeric, nil] The share of the object's game screen, nil for none.
  # @param x [Integer] The box's left, in the viewport's pixels before its offset.
  # @param y [Integer] The box's top.
  # @param width [Integer] The box's width.
  # @param height [Integer] The box's height.
  # @return [Boolean] Whether it shows.
  def mf_shows?(ui, share, x, y, width, height)
    return false if Mod_Framework::Screen::Layer.freed?(self) || !visible
    return true unless @logical && !@mf_world && !@mf_ui == !ui && @mf_share == share

    margin = MF_VIEW_MARGIN
    x < @logical_ox + @logical_rect.width + margin && x + width + margin > @logical_ox &&
      y < @logical_oy + @logical_rect.height + margin && y + height + margin > @logical_oy
  end
end

class Plane
  unless private_method_defined?(:mf_native_initialize)
    alias_method :mf_native_initialize, :initialize
    alias_method :mf_native_bitmap=, :bitmap=
    alias_method :mf_native_bitmap, :bitmap
    alias_method :mf_native_dispose, :dispose
    alias_method :mf_engine_visible=, :visible=
  end

  # Tells whether the plane shows.
  #
  # @remarks The engine's own reader answers true for a hidden plane too.
  # @return [Boolean] Whether it does.
  def mf_native_visible
    @mf_shown != false
  end

  # Shows or hides the plane.
  #
  # @param value [Boolean] Whether it shows.
  def mf_native_visible=(value)
    @mf_shown = value ? true : false
    self.mf_engine_visible = value
  end

  include Mod_Framework::Screen::Scaled
  include Mod_Framework::Screen::Painted
  Mod_Framework::Screen::Scaled.values(self, "@mf_factor", :ox, :oy)
  Mod_Framework::Screen::Scaled.values(self, :zoom, :zoom_x, :zoom_y)

  # Makes a plane, which keeps the game's sizes once the scale layer runs, in the space it is made
  # in, see Layer.space_for.
  #
  # @param args [Array] The viewport, if any.
  def initialize(*args)
    @mf_ui, @mf_share, @mf_world = Mod_Framework::Screen::Layer.space_for(self, args[0])
    mf_native_initialize(*args)
    Mod_Framework::Screen::Layer.adopt(self) if @mf_world
    mf_scaled if Mod_Framework::Screen::Layer.on?
  end

  # Sets the offset and the zoom on the canvas anew, at the factor now.
  def mf_scaled
    mf_take(:ox, :oy, :zoom_x, :zoom_y) unless @logical
    @bitmap_scale = bitmap ? bitmap.mf_scale_value : 1
    @mf_factor = Mod_Framework::Screen::Layer.factor_of(@mf_ui, @mf_world, @mf_share)
    mf_set(@mf_factor, :ox, :oy)
    mf_set_zoom
  end

  # Shows a bitmap, tiled at its scale.
  #
  # @param value [Bitmap, nil] The bitmap.
  def bitmap=(value)
    self.mf_native_bitmap = value
    mf_scaled if @logical
    mf_follow_picture
  end

  # Frees the plane and lets go of its picture.
  def dispose
    mf_leave_picture
    mf_native_dispose
  end
end

class Window
  # The values a drawn window keeps itself, each read and set through its accessors.
  MF_VALUES = [:x, :y, :width, :height, :z, :ox, :oy, :padding, :padding_bottom, :opacity, :back_opacity,
               :contents_opacity, :openness, :active, :visible, :arrows_visible, :pause, :windowskin,
               :contents, :viewport, :cursor_rect, :tone]

  unless private_method_defined?(:mf_native_initialize)
    alias_method :mf_native_initialize, :initialize
    alias_method :mf_native_dispose, :dispose
    alias_method :mf_native_update, :update
    alias_method :mf_native_move, :move
    alias_method :mf_native_open?, :open?
    alias_method :mf_native_close?, :close?
    MF_VALUES.each do |name|
      alias_method "mf_native_#{name}", name
      alias_method "mf_native_#{name}=", "#{name}="
    end
  end

  include Mod_Framework::Screen::Scaled

  # The height a layout fix has the window tell the game's code, see
  # Mod_Framework::Screen::Layouts.rows; nil while it tells its own.
  attr_accessor :mf_told_height

  # Defines each value's reader and writer: a drawn window's, else the engine's.
  MF_VALUES.each do |name|
    native = "mf_native_#{name}".to_sym
    native_set = "mf_native_#{name}=".to_sym
    set = "#{name}=".to_sym
    define_method(name) { @mf_drawn ? @mf_drawn.send(name) : send(native) }
    define_method(set) { |value| @mf_drawn ? @mf_drawn.send(set, value) : send(native_set, value) }
  end

  # Makes a window, in the space it is made in; while its space's factor is not 1 it is drawn with
  # sprites, else, should they fail, by the engine.
  #
  # @param args [Array] x, y, width and height, or nothing.
  def initialize(*args)
    @mf_ui = Mod_Framework::Screen::Layer.ui?
    @mf_share = Mod_Framework::Screen::Layer.scene_share
    @mf_unfinished = true
    mf_native_initialize(*args)
    begin
      mf_scaled if mf_factor != 1
    rescue StandardError => error
      Mod_Framework::Screen.log("left a #{self.class.name} to the engine: #{Mod_Framework::Screen.failure(error)}")
    end
    Mod_Framework::Screen::Layouts.made(self)
  end

  # Puts contents the game makes for the window while it is still being made off until something asks
  # for them.
  #
  # @remarks Most of the game's windows make their contents again as they first draw, and Paradox
  #   makes large ones through a file: a battle's log list starts with 616x23976 pixels nobody sees.
  #   The save list makes 99 windows and draws the three in sight.
  # @return [Boolean] Whether it put them off.
  def mf_put_off_contents
    return false unless @mf_unfinished

    @mf_contents_off = [contents_width, contents_height]
    @mf_contents_mark = Object.new
    true
  end

  # @return [Object, nil] What stands for the contents put off last while the window is still being
  #   made, made since or not; nil once a script set others, and after its making.
  attr_reader :mf_contents_mark

  # Tells whether the window's contents are put off, see mf_put_off_contents.
  #
  # @return [Boolean] Whether they are.
  def mf_contents_off?
    @mf_contents_off ? true : false
  end

  # Makes the contents that were put off, as large as they were asked for.
  #
  # @remarks The window is not asked for its size again: its class may have gone on to a state its
  #   contents_height fails in, as the skill screen's status window does.
  def mf_make_contents
    width, height = @mf_contents_off
    @mf_contents_off = nil
    return if width.nil? || disposed?

    mark = @mf_contents_mark
    layer = Mod_Framework::Screen::Layer
    layer.in_space_of(self) do
      layer.in_contents do
        contents.dispose
        self.contents = width > 0 && height > 0 ? Bitmap.new(width, height) : Bitmap.new(1, 1)
      end
    end
    @mf_contents_mark = mark
  end

  # Ends the window's making: contents it makes from now on are made at once.
  def mf_made
    @mf_unfinished = false
    @mf_contents_mark = nil
  end

  # Drops contents still put off as the window is disposed, so the game does not have them made to free.
  def mf_drop_contents
    @mf_contents_off = nil
  end

  # Tells the contents, made now where they were put off.
  #
  # @return [Bitmap, nil] The contents.
  def contents
    mf_make_contents if @mf_contents_off
    @mf_drawn ? @mf_drawn.contents : mf_native_contents
  end

  # Sets the contents; a bitmap a script made by size at a higher scale than the window's contents
  # take, as while HD Text is off, is copied into one at the contents' scale first, see
  # Layer.contents_scale, as create_contents would make it, and freed.
  #
  # @remarks Scripts such as a translation's class change window make their contents with
  #   Bitmap.new outside create_contents; one that kept the bitmap it set would find it freed, so
  #   a script draws through contents.
  # @param value [Bitmap, nil] The contents.
  def contents=(value)
    @mf_contents_off = nil
    @mf_contents_mark = nil
    value = mf_at_contents_scale(value)
    @mf_drawn ? @mf_drawn.contents = value : self.mf_native_contents = value
  end

  # Tells a bitmap for the contents at their scale: a copy of one made by size at a higher scale,
  # which is freed, logged once per class of window, else the bitmap itself.
  #
  # @param value [Bitmap, nil] The bitmap.
  # @return [Bitmap, nil] The bitmap the window shows.
  def mf_at_contents_scale(value)
    return value unless value.is_a?(Bitmap) && !value.disposed? && value.mf_scale_value > 1 && value.mf_by_size? && !value.mf_world_screen?

    layer = Mod_Framework::Screen::Layer
    scale = layer.contents_scale(value, self)
    return value unless value.mf_scale_value > scale

    Mod_Framework::Screen.log_once([:contents_scale, self.class.name], "gave a #{self.class.name} its contents at scale #{scale.round(4)}: a script made them at #{value.mf_scale_value.round(4)}")
    copy = layer.copy_of(value, self)
    value.dispose
    copy
  end

  # Tells the height: the one a layout fix has the window tell the game's code, else its own.
  #
  # @return [Integer] The height.
  def height
    return @mf_told_height if @mf_told_height

    @mf_drawn ? @mf_drawn.height : mf_native_height
  end

  # Draws the window at the factor now: a window the engine draws is drawn with sprites from now
  # on, one drawn so already draws its parts anew.
  def mf_scaled
    if @mf_drawn
      @mf_drawn.redraw
    elsif mf_factor != 1
      @mf_drawn = Mod_Framework::Screen::DrawnWindow.new(self)
    end
  end

  # Leaves places out of the window's back, where a part of its contents draws a back of its own;
  # the window is drawn with sprites from the first place on, as the engine's back keeps none out.
  #
  # @param places [Array<Array<Integer>>] Each [x, y, width, height] in the window's pixels.
  def mf_back_holes=(places)
    return if @mf_drawn.nil? && (places.empty? || @mf_holes_failed)

    mf_draw_with_sprites.holes = places
  rescue StandardError => error
    @mf_holes_failed = true
    Mod_Framework::Screen.log("left the back of a #{self.class.name} whole: #{Mod_Framework::Screen.failure(error)}")
  end

  # Draws the window with sprites from now on, whatever its factor, such as a game window that
  # lies among the framework's pictures.
  #
  # @return [Mod_Framework::Screen::DrawnWindow] Its drawing.
  def mf_draw_with_sprites
    @mf_drawn ||= Mod_Framework::Screen::DrawnWindow.new(self)
  end

  # Tells the factor of the window's space, which draws it with sprites wherever it is not 1, such
  # as a window of a screen the framework draws at 640x480 below the UI's full size.
  #
  # @return [Numeric] The factor.
  def mf_factor
    Mod_Framework::Screen::Layer.factor_of(@mf_ui, false, @mf_share)
  end

  # Frees the window.
  def dispose
    @mf_drawn.dispose if @mf_drawn
    mf_native_dispose
  end

  # Moves the cursor's blink and the pause sign on by a frame.
  def update
    @mf_drawn ? @mf_drawn.update : mf_native_update
  end

  # Moves and sizes the window at once.
  #
  # @param x [Integer] Its left.
  # @param y [Integer] Its top.
  # @param width [Integer] Its width.
  # @param height [Integer] Its height.
  def move(x, y, width, height)
    @mf_drawn ? @mf_drawn.move(x, y, width, height) : mf_native_move(x, y, width, height)
  end

  # Tells whether the window is open whole.
  #
  # @return [Boolean] Whether it is.
  def open?
    @mf_drawn ? @mf_drawn.openness == 255 : mf_native_open?
  end

  # Tells whether the window is closed whole.
  #
  # @return [Boolean] Whether it is.
  def close?
    @mf_drawn ? @mf_drawn.openness == 0 : mf_native_close?
  end
end

class << Window
  alias_method :mf_native_new, :new unless method_defined?(:mf_native_new)

  # Makes a window and ends its making, see Window#mf_made.
  #
  # @param args [Array] What its class takes.
  # @return [Window] The window.
  def new(*args, &block)
    window = mf_native_new(*args, &block)
    window.mf_made
    window
  end
end

class << Graphics
  unless method_defined?(:mf_native_resize_screen)
    alias_method :mf_native_width, :width
    alias_method :mf_native_height, :height
    alias_method :mf_native_resize_screen, :resize_screen
    alias_method :mf_native_snap_to_bitmap, :snap_to_bitmap
  end

  # Tells the screen's width: the game's, the UI's to the UI's code, the world's to the world's,
  # the canvas' only to Fullscreen++.
  #
  # @return [Integer] The width.
  def width
    Mod_Framework::Screen::Layer.graphics_side(0) || mf_native_width
  end

  # Tells the screen's height, as width tells the width.
  #
  # @return [Integer] The height.
  def height
    Mod_Framework::Screen::Layer.graphics_side(1) || mf_native_height
  end

  # Resizes the screen in the game's pixels; the canvas becomes the size times the factor.
  #
  # @param width [Integer] The width.
  # @param height [Integer] The height.
  def resize_screen(width, height)
    layer = Mod_Framework::Screen::Layer
    return Mod_Framework::Screen.keep_window { mf_native_resize_screen(width, height) } unless layer.on?

    layer.logical.replace([width, height])
    Mod_Framework::Screen.resize_by_script { layer.engine_resize(layer.real(width), layer.real(height)) }
  end

  # Takes a picture of the screen, a bitmap at the scale of the space that asks, without the
  # screen's brightness and a frozen picture, as the engine takes it.
  #
  # @return [Bitmap] The picture.
  def snap_to_bitmap
    snap = Mod_Framework::Screen::Brightness.hidden { Mod_Framework::Screen::Transition.hidden { mf_native_snap_to_bitmap } }
    Mod_Framework::Screen::Layer.on? ? snap.mf_mark(Mod_Framework::Screen::Layer.current_factor) : snap
  end

  unless method_defined?(:mf_native_brightness)
    alias_method :mf_native_brightness, :brightness
    alias_method :mf_native_brightness=, :brightness=
    alias_method :mf_native_fadeout, :fadeout
    alias_method :mf_native_fadein, :fadein
  end
  alias_method :mf_native_transition, :transition unless method_defined?(:mf_native_transition)
  alias_method :mf_native_freeze, :freeze unless method_defined?(:mf_native_freeze)

  # Tells the screen's brightness, see Mod_Framework::Screen::Brightness.
  #
  # @return [Integer] 0 for black to 255.
  def brightness
    Mod_Framework::Screen::Brightness.value
  end

  # Sets the screen's brightness, drawn by the framework over the whole canvas above 640x480.
  #
  # @param value [Integer] 0 for black to 255.
  def brightness=(value)
    Mod_Framework::Screen::Brightness.value = value
  end

  # Fades the screen out over frames: the engine's at 640x480, the framework's black sprite above.
  #
  # @param duration [Integer] The frames.
  def fadeout(duration)
    Mod_Framework::Screen::Brightness.own? ? Mod_Framework::Screen::Brightness.fade(0, duration) : mf_native_fadeout(duration)
  end

  # Fades the screen in over frames: the engine's at 640x480, the framework's black sprite above.
  #
  # @param duration [Integer] The frames.
  def fadein(duration)
    Mod_Framework::Screen::Brightness.own? ? Mod_Framework::Screen::Brightness.fade(255, duration) : mf_native_fadein(duration)
  end

  # Keeps the screen as it shows now for a transition: the engine's at 640x480, the framework's
  # frozen picture above, see Mod_Framework::Screen::Transition.
  def freeze
    Mod_Framework::Screen::Transition.own? ? Mod_Framework::Screen::Transition.freeze : mf_native_freeze
  end

  # Shows the screen from the frozen one, the brightness back at 255 first, as the engine's own:
  # the framework's transition from its frozen picture, else the engine's, whose collection inside
  # it runs only once the Collector finds one due.
  #
  # @param args [Array] The frames, the picture that shapes it and its softness.
  def transition(*args)
    Mod_Framework::Screen::Brightness.before_transition
    transition = Mod_Framework::Screen::Transition
    return transition.run(*args) if transition.frozen? || transition.own?

    Mod_Framework::UI::Engine::Collector.transition { mf_native_transition(*args) }
  end

  if method_defined?(:ratio=) && method_defined?(:toggle_fullscreen) && method_defined?(:toggle_ratio)
    unless method_defined?(:mf_native_windowed_mode)
      alias_method :mf_native_ratio=, :ratio= unless method_defined?(:mf_native_ratio=)
      alias_method :mf_native_toggle_ratio, :toggle_ratio
      alias_method :mf_native_windowed_mode, :windowed_mode
    end

    # Sizes the game's window as Fullscreen++ does in its window at 640x480, from the canvas' real
    # size, measured on the window's monitor, or from 640x480 while the canvas follows the window,
    # then shows the canvas that follows it, see Screen.follow; while the framework sizes the window otherwise, above 640x480 and in
    # fullscreen, does nothing, so the ratios in Game.ini stay as they are.
    #
    # @param value [Integer] The ratio.
    def ratio=(value)
      screen = Mod_Framework::Screen
      if screen.sizing? || (screen.own_window? && !screen.follows?)
        return screen.log("left Fullscreen++'s sizing to ratio #{value} out: the framework sizes the window")
      end

      screen.measure_for_fullscreen_plus
      if screen.own_window?
        screen::Layer.in_space(false) { self.mf_native_ratio = value }
      else
        screen::Layer.real_sizes { self.mf_native_ratio = value }
      end
      screen.show_followed
    end

    # Turns the framework's fullscreen on or off, at every size.
    def toggle_fullscreen
      Mod_Framework::Screen.toggle("the fullscreen key")
    end

    # Shows the game in the framework's fullscreen, at every size.
    def fullscreen_mode
      Mod_Framework::Screen.fullscreen(true)
    end

    # Shows the game in a window, at the size picked.
    def windowed_mode
      Mod_Framework::Screen.fullscreen(false)
    end

    # Steps Fullscreen++'s ratio of its window at 640x480, also while the canvas follows it; while
    # the framework sizes the window otherwise, or draws frames of its own (Transition.running?),
    # the window keeps its size.
    def toggle_ratio
      screen = Mod_Framework::Screen
      return screen.log("refused the ratio key: the framework draws a screen transition") if screen::Transition.running?
      return mf_native_toggle_ratio unless screen.own_window? && !screen.follows?

      screen.log("refused the ratio key: fullscreen and the sizes above 640x480 keep their size")
    end

    # Tells whether the game shows in the framework's fullscreen.
    #
    # @return [Boolean] Whether it does.
    def fullscreen?
      Mod_Framework::Screen.full?
    end
  end

  if private_method_defined?(:resize_window) && const_defined?(:BackHWND)
    alias_method :mf_native_resize_window, :resize_window unless private_method_defined?(:mf_native_resize_window)

    private

    # Sizes the game's window as Fullscreen++ asks, see Screen.size_for_fullscreen_plus; where the
    # DLL does not place it, Fullscreen++ sizes it itself, see Screen.plus_place.
    #
    # @param width [Integer] The screen's width.
    # @param height [Integer] Its height.
    def resize_window(width, height)
      Mod_Framework::Screen.size_for_fullscreen_plus(width, height, @borders_size)
    end

    public
  end
end

class Table
  alias_method :mf_native_set, :[]= unless method_defined?(:mf_native_set)

  # Sets a value and tells the chunks of the framework's tilemap that draw from the table, which
  # draw the tiles written anew.
  #
  # @param args [Array] The place and the value.
  def []=(*args)
    mf_native_set(*args)
    watchers = Mod_Framework::Screen::Tilemap.watchers
    tilemap = watchers.empty? ? nil : watchers[self]
    tilemap.mf_table_written(self, args) if tilemap
  end
end

class << Tilemap
  alias_method :mf_native_new, :new unless method_defined?(:mf_native_new)

  # Makes the engine's tilemap at 640x480 and 100% and the framework's else, which draws the tiles
  # at the factor and the zoom.
  #
  # @param args [Array] The viewport, if any.
  # @return [Tilemap, Mod_Framework::Screen::Tilemap] The tilemap.
  def new(*args)
    Mod_Framework::Screen::Layer.own_tilemap? ? Mod_Framework::Screen::Tilemap.new(*args) : mf_native_new(*args)
  end
end
