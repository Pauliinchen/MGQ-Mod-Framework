#----------------------------------------------------------------
#  screen.rbx
#
#  Changelog:
#      Paulinchen  2026-12-21: Kept a size change waiting while the framework draws a transition, and the fullscreen keybinds out of it
#      Paulinchen  2026-12-20: Read the game's screens through UI.scene_stack
#      Paulinchen  2026-12-03: Showed Borderless at the largest 4:3 size of its monitor and picked Display Mode from a list only
#      Paulinchen  2026-12-02: Added the Display Mode row, Window or Borderless, and put the rows on the Display tab of Settings
#                            - Counted the Resolution row reads by the framework frames, which also run on the title screen
#                            - Took the window's borders from the tick as they come
#                            - Kept the engine's drawing areas at the canvas in use, also at 640x480 and after a failed change
#                            - Showed fullscreen at 640x480 in the framework's fullscreen, switched by the engine's fullscreen keybind too
#      Paulinchen  2026-11-18: Opened the title or the map anew at a new size or UI Size once the window it was picked in closed
#                            - Shortened the UI Size row's help so it fits the game's help window
#                            - Ran the scale layer at 640x480 too where the UI draws below its full size
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The screen's size: draws the game at a 4:3 size above 640x480, such as 960x720 or 1280x960,
  # with today's view and layout, every part bigger by the factor of the size's height to 480: text
  # with bigger fonts, pictures, faces and window frames scaled up. The game, the framework and
  # every mod keep thinking in 640x480: the engine's screen is the canvas, 640x480 times the factor,
  # and the drawing classes translate between the two, see Layer. UI Size draws every window, the
  # game's and the framework's, at a share of the factor, in a screen as much larger, see Layouts;
  # the framework's share is smaller where a rebuilt screen's largest window would not fit, see Layer.
  #
  # Above 640x480 and in fullscreen, at every size, the DLL sizes the game's window itself, its
  # inside the canvas in the monitor's real pixels, after lifting the engine's 640x480 limit in
  # memory; the 640x480 window the game's Fullscreen++ sizes as always, kept on the window's monitor.
  module Screen
    # The sizes the Resolution row offers, each 4:3 like the game; a size's height over 480 is its
    # factor. The last is the largest a window shows; Borderless shows the largest 4:3 canvas of its
    # monitor, see apply.
    #
    # @remarks The engine draws every frame's pixels itself, so frames slow with the canvas: a town
    #   took 16.7 ms a frame, 60 a second, at 1280x960, but 19.9 ms at 1440x1080 and 26.9 ms at
    #   1920x1440.
    SIZES = ["640x480", "800x600", "960x720", "1024x768", "1280x960"]

    # The width the game is made for, which everyone but the drawing classes keeps seeing.
    LOGICAL_WIDTH = 640

    # The height the game is made for.
    LOGICAL_HEIGHT = 480

    # The size used while no setting names one.
    DEFAULT_SIZE = "640x480"

    # The setting that keeps the size picked.
    SETTING = "screen_size"

    # The setting that holds the size a start applies until the game ran SAFE_FRAMES frames at it;
    # a start that finds it still set stays at 640x480.
    STARTING = "screen_starting"

    # The frames a start runs at its size before the size counts as safe.
    SAFE_FRAMES = 600

    # What the player reads when a start stays at 640x480; %s is the size of the last start.
    SAFE_START_TEXT = "The last start at %s did not get far, so this start uses 640x480."

    # How long the player sees that text.
    SAFE_START_SECONDS = 8

    # The UI sizes the UI Size row offers, by the name the row shows, each the share of the factor
    # every window draws at.
    UI_SIZES = { "Small" => 0.5, "Medium" => 0.75, "Large" => 1 }

    # The UI size used while no setting names one, and the only one at 640x480.
    DEFAULT_UI_SIZE = "Large"

    # The setting that keeps the UI size picked.
    UI_SETTING = "screen_ui_size"

    # The Display Mode row's key, name, values and help: a window of the Resolution's size, or the
    # framework's fullscreen, which covers the window's monitor.
    MODE_OPTION = :mf_display_mode
    MODE_OPTION_NAME = "Display Mode"
    WINDOW_MODE = "Window"
    BORDERLESS_MODE = "Borderless"
    MODE_OPTION_HELP = "Window: the game in a window. Borderless: the game fills your monitor. " \
                       "Alt+Enter and F5 switch between them."

    # The Resolution row's key, name and help.
    OPTION = :mf_screen_size
    OPTION_NAME = "Resolution"
    OPTION_HELP = "The size of the game's window. Larger sizes draw text sharper and the rest bigger. " \
                  "Confirm lists the sizes that fit this monitor."

    # The Resolution row's help while the engine is one the framework cannot change.
    UNKNOWN_ENGINE_HELP = "The size of the game's window. Only 640x480 is offered: this game's engine file " \
                          "(RGSS301.dll) is a version the framework cannot change."

    # The UI Size row's key, name and help.
    UI_OPTION = :mf_ui_size
    UI_OPTION_NAME = "UI Size"
    UI_OPTION_HELP = "The size of all windows and texts: Small 50%, Medium 75%, Large 100% of the resolution's " \
                     "(Large only at 640x480). Menus shrink where the largest would not fit. An open menu keeps its size."

    # The topics of C#'s ScreenTopics.
    ENGINE_TOPIC = "screen.engine"
    CANVAS_TOPIC = "screen.canvas"
    FITTING_TOPIC = "screen.fitting"
    FULL_CANVAS_TOPIC = "screen.full_canvas"
    SHOW_TOPIC = "screen.show"
    RELEASE_TOPIC = "screen.release"
    TICK_TOPIC = "screen.tick"
    PLUS_PLACE_TOPIC = "screen.plus_place"
    PLUS_MEASURE_TOPIC = "screen.plus_measure"
    FULL_REMEMBERED_TOPIC = "screen.full_remembered"
    ENGINE_FULL_TOPIC = "screen.engine_full"
    TAKE_FULLSCREEN_TOPIC = "screen.take_fullscreen"
    ENGINE_SWITCH_TOPIC = "screen.engine_switch"

    # The frames between two looks of the DLL at the game's window.
    CHECK_FRAMES = 10

    # The frames the Resolution row keeps the sizes it offers after their last read, two reads of an
    # Options list that shows them.
    OFFERED_FRAMES = 20

    # Who registers the framework's hooks of the game for the screen's size.
    TAG = "Mod Framework screen"

    # The blocks that follow a change of the screen's size or the UI Size, each [tag, block, log].
    @changes = []

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "screen"

    # Runs a block whenever the screen's size or the UI Size changed, once every part drew anew at
    # it, such as for pictures a mod keeps made at the old size.
    #
    # @param tag [String] Who registers, such as the mod's name; a second registration of the same
    #   tag replaces the first.
    # @param logger [#log, nil] Where a failing block is logged, such as the mod's module; nil for
    #   the framework's log.
    # @yield Runs after the change.
    def self.on_change(tag, logger = nil, &block)
      @changes.reject! { |entry| entry[0] == tag }
      @changes << [tag, block, logger]
    end

    # Tells the size the game's window shows outside fullscreen.
    #
    # @return [String] One of SIZES, such as "960x720".
    def self.size
      @windowed || DEFAULT_SIZE
    end

    # Tells the UI size in use, which is Large at 640x480 whatever was picked.
    #
    # @return [String] A key of UI_SIZES.
    def self.ui_size
      UI_SIZES.key(Layer.game_share) || DEFAULT_UI_SIZE
    end

    # Tells how much bigger than 640x480 the game draws, such as 1.5 at 960x720.
    #
    # @return [Numeric] The factor.
    def self.factor
      Layer.factor
    end

    # Tells how much bigger than 640x480 the windows draw, the factor times the UI size's share.
    #
    # @return [Numeric] The factor.
    def self.ui_factor
      Layer.ui_factor
    end

    # Writes a failure as the log shows it.
    #
    # @param error [Exception] The failure.
    # @return [String] Its class, message and first place.
    def self.failure(error)
      "#{error.class}: #{error.message} at #{Array(error.backtrace).first}"
    end

    # Runs the blocks of on_change, the framework's own parts first; a failing one is logged and
    # the others run.
    #
    # @return [Integer] How many failed.
    def self.changed
      own = [["Mod Framework", lambda { Screen.redraw_framework }, nil], ["Mod Framework screens", lambda { Screen.follow_screen }, nil]]
      (own + @changes).count do |tag, block, logger|
        begin
          block.call
          false
        rescue => e
          message = "#{tag} failed after the screen's size changed: #{Logging.failure(e)}"
          logger.respond_to?(:log) ? logger.log(message) : log(message)
          true
        end
      end
    end

    # Has the framework draw its parts anew at the new scale on the next frame, as it does at the
    # title: frees its drawn texts, pictures, skins and greyed copies and those of its wheels and roots.
    #
    # @remarks A framework window made anew opens again, over a few frames.
    def self.redraw_framework
      engine = UI::Engine
      engine::LabelCache.clear
      engine::GlyphCache.clear
      engine::Scratch.clear
      engine::Theme.forget_skins
      ObjectSpace.each_object(engine::GreyedPalette) { |palette| palette.dispose }
      wheels = engine::Wheel.redraw_all
      covering = Layer.in_ui do
        engine::Tree.roots.count do |root|
          root.release_surfaces
          root.follow_covered
        end
      end
      log("the framework draws its parts anew: #{engine::Tree.roots.size} roots, #{wheels} wheels; #{covering} roots took their game window's place anew")
    end

    # Has the game's screen nothing lies under on the scene stack, such as the title or the map, open
    # anew at the canvas and the share it would open at now, as every screen opened later does, once
    # a change of the size or the UI Size left it at others; it waits for the framework's window
    # that held the keys at the change, such as Settings, to close.
    #
    # @remarks A screen called from another, such as the game's Options under the menu, keeps its
    #   share, since opening it anew would lose where the player is in it; it closes back to screens
    #   that open anew.
    def self.follow_screen
      scene = ::SceneManager.scene
      return unless scene && UI.scene_stack.empty? && Layer.screen_current?(scene) == false

      focused = UI::Engine::Tree.focused
      @reopening = [scene, focused && focused.root]
      return if @reopen_hooked

      @reopen_hooked = true
      Hooks.after(::Scene_Base, :update, TAG) { Mod_Framework::Screen.reopen(self) }
    end

    # Opens the screen follow_screen marked anew once the window that held the keys closed; one that
    # ended meanwhile is forgotten. Called after every Scene_Base#update.
    #
    # @param scene [Scene_Base] The screen whose frame ran.
    def self.reopen(scene)
      return unless @reopening

      waiting, root = @reopening
      return @reopening = nil unless waiting.equal?(scene) && ::SceneManager.scene.equal?(scene)
      return if root && root.open?

      @reopening = nil
      log("#{scene.class.name} opens anew at #{Layer.canvas.join('x')} and UI Size #{ui_size}, which it did not open at")
      ::SceneManager.goto(scene.class)
    end

    # Tells whether the engine has every drawing class the scale layer changes, as RGSS3 has them.
    #
    # @return [Boolean] Whether it has.
    def self.engine_classes?
      [:Bitmap, :Sprite, :Viewport, :Plane, :Window, :Table, :Tilemap, :Rect, :Color].all? { |name| Object.const_defined?(name) } &&
        ::Sprite.method_defined?(:wave_amp) && ::Bitmap.method_defined?(:gradient_fill_rect) && ::Window.method_defined?(:padding_bottom) &&
        ::Graphics.respond_to?(:resize_screen) && ::Graphics.respond_to?(:brightness) && ::Graphics.respond_to?(:snap_to_bitmap)
    end

    # Tells whether the loaded engine is one whose 640x480 limit the DLL can lift; logs once why not.
    #
    # @return [Boolean] Whether it is.
    def self.known?
      return @known unless @known.nil?

      why = if Mod_Framework.platform == Mod_Framework::JOIPLAY then "the game runs on JoiPlay"
            elsif !Mod_Framework.available? then "the framework's DLL does not work"
            elsif !engine_classes? then "the engine lacks drawing classes of RGSS3"
            elsif Mod_Framework.bridge.call(ENGINE_TOPIC) != true then "the DLL does not know the engine file, see its lines"
            end
      log("the screen stays at 640x480 and the wheel does not zoom the map: #{why}") if why
      @known = why.nil?
    end

    # Loads the drawing classes' changes, screen_classes.rbx, where the screen's sizes work, so the
    # engine's classes stay untouched elsewhere. Called once the DLL started.
    def self.install_classes
      return unless known?

      Mod_Framework.load_script("screen_classes")
      @classes = true
      log("changed the drawing classes for the screen's sizes and the map zoom")
    rescue Exception => e
      log("the screen stays at 640x480 and the wheel does not zoom the map: the drawing classes did not load: #{failure(e)}")
    end

    # Tells whether the screen's sizes and the map zoom work: the drawing classes loaded.
    #
    # @return [Boolean] Whether they do.
    def self.usable?
      @classes == true
    end

    # Tells a size's canvas.
    #
    # @param name [String] One of SIZES.
    # @return [Array<Integer>] Its width and height.
    def self.canvas_of(name)
      name.split("x").map { |side| side.to_i }
    end

    # Tells a canvas' factor.
    #
    # @param canvas [Array<Integer>] Its width and height.
    # @return [Numeric] Its height over 480, an Integer where it is whole.
    def self.factor_of(canvas)
      factor = canvas[1].to_f / LOGICAL_HEIGHT
      factor == factor.to_i ? factor.to_i : factor
    end

    # Tells a size the settings keep.
    #
    # @param setting [String] The setting.
    # @param sizes [Array<String>] The sizes it may hold.
    # @param fallback [String] The size while it holds none of them.
    # @return [String] The size.
    def self.kept_size(setting, sizes, fallback)
      value = Settings.setting(setting)
      sizes.include?(value) ? value : fallback
    end

    # Lists the sizes the Resolution row offers: 640x480, those whose window fits the window's
    # monitor and the size in use; 640x480 alone on an engine the DLL cannot change.
    #
    # @return [Array<String>] Sizes of SIZES, smallest first.
    def self.offered
      return [DEFAULT_SIZE] unless usable?

      fitting = Array(Mod_Framework.bridge.call(FITTING_TOPIC, (SIZES - [DEFAULT_SIZE]).map { |name| canvas_of(name) }))
      SIZES.select { |name| name == DEFAULT_SIZE || name == size || fitting.include?(canvas_of(name)) }
    end

    # Tells the size a start shows: the one picked, else the largest offered below it, as the window
    # may be on a smaller monitor than the one it was picked on.
    #
    # @param name [String] One of SIZES.
    # @return [String] One of SIZES.
    def self.fitted(name)
      sizes = offered
      return name if sizes.include?(name)

      smaller = sizes.select { |each| canvas_of(each)[1] < canvas_of(name)[1] }.last || DEFAULT_SIZE
      log("started at #{smaller}: the window of #{name} does not fit its monitor")
      smaller
    end

    # Tells the sizes offered as the Resolution row reads them every few frames while its Options
    # list shows: asked once per showing and kept while the reads follow each other.
    #
    # @return [Array<String>] Sizes of SIZES, see offered.
    def self.offered_now
      now = UI::Engine::Key.frame
      @offered = nil unless @offered_at && now - @offered_at <= OFFERED_FRAMES
      @offered_at = now
      @offered ||= offered
    end

    # Applies a size: the window shows it, or with full the window's monitor in fullscreen at its
    # largest 4:3 canvas, at every size; the size stays the one the window shows outside fullscreen.
    #
    # @param name [String] One of SIZES.
    # @param full [Boolean] Whether the window shows fullscreen.
    # @return [Boolean] Whether the window shows it now.
    def self.apply(name, full = false)
      return false unless SIZES.include?(name)

      canvas = full ? Mod_Framework.bridge.call(FULL_CANVAS_TOPIC) : canvas_of(name)
      unless canvas
        log("refused fullscreen: found no monitor of the game's window, or one too small for a fullscreen above 640x480")
        return false
      end
      if factor_of(canvas) != 1 && Mod_Framework.bridge.call(ENGINE_FULL_TOPIC) == true
        log("refused #{canvas.join('x')}#{full ? ' in fullscreen' : ''}: the engine's own fullscreen is on")
        return false
      end
      return false unless show(canvas, full)

      @windowed = name
      @offered = nil
      true
    end

    # Turns fullscreen on or off.
    #
    # @param on [Boolean] Whether fullscreen goes on.
    # @return [Boolean] Whether the window shows it now.
    def self.fullscreen(on)
      return true if on == full?

      apply(size, on)
    end

    # Turns fullscreen on or off for a key, such as Fullscreen++'s fullscreen key.
    #
    # @param key [String] The key for the log, such as "the fullscreen key".
    # @return [Boolean] Whether the window shows it now.
    def self.toggle(key)
      return log("refused #{key}: the framework draws a screen transition") if usable? && Transition.running?

      on = !full?
      log("#{key} turned fullscreen #{on ? 'on' : 'off'}")
      fullscreen(on)
    end

    # Shows a canvas, see show_canvas. While the framework draws a transition the canvas waits until
    # it ended, see show_waiting, since the transition's pictures cover the canvas it started at.
    #
    # @param canvas [Array<Integer>] The canvas' width and height.
    # @param full [Boolean] Whether the window covers its monitor.
    # @return [Boolean] Whether a canvas it was asked for is in use now, or waits.
    def self.show(canvas, full)
      if usable? && Transition.running?
        @waiting = [canvas, full]
        log("#{canvas.join('x')} waits for the screen transition the framework draws")
        return true
      end

      show_canvas(canvas, full)
    end

    # Shows the canvas a show asked for during a transition the framework drew, once it ended.
    def self.show_waiting
      waiting = @waiting
      @waiting = nil
      show(*waiting) if waiting
    end

    # Shows a canvas: sets the engine's drawing areas to it, lifting the engine's limit above
    # 640x480, or hands the window back to Fullscreen++ at 640x480, redraws everything at the new
    # factor, then has the DLL size the window above 640x480. A failure leaves the drawing areas at
    # the canvas still in use.
    #
    # @param canvas [Array<Integer>] The canvas' width and height.
    # @param full [Boolean] Whether the window covers its monitor.
    # @return [Boolean] Whether the canvas is in use now.
    def self.show_canvas(canvas, full)
      factor = factor_of(canvas)
      if factor == 1
        release_window
        Mod_Framework.bridge.call(CANVAS_TOPIC, canvas)
      elsif Mod_Framework.bridge.call(CANVAS_TOPIC, canvas) != true
        return false
      else
        install
      end
      @sizing = factor != 1
      unless factor == Layer.factor && canvas == Layer.canvas && Layer.complete?
        before = Layer.canvas
        Layer.resize(factor, canvas)
        log("#{canvas.join('x')}#{full ? ' in fullscreen' : ''}: the screen went from #{before.join('x')}, factor " \
            "#{factor.is_a?(Float) ? factor.round(4) : factor}, the UI's #{Layer.ui_factor.round(4)} in #{Layer.screen(true).join('x')}" \
            "#{Layer.complete? ? '' : ', with some objects left at the old factor'}")
      end
      show_window(canvas, full) unless factor == 1
      true
    rescue => e
      log("#{canvas.join('x')} failed: #{failure(e)}")
      Mod_Framework.bridge.call(CANVAS_TOPIC, Layer.canvas) unless Layer.canvas == canvas
      false
    ensure
      @sizing = false
    end

    # Applies the sizes picked, fullscreen as Game.ini keeps it, and adds the rows; stays in the
    # 640x480 window when the last start above 640x480, fullscreen included, did not run SAFE_FRAMES
    # frames.
    def self.start
      return if Mod_Framework.platform == Mod_Framework::JOIPLAY

      add_options
      return unless usable?

      take_fullscreen
      Layer.pick_share(UI_SIZES[kept_size(UI_SETTING, UI_SIZES.keys, DEFAULT_UI_SIZE)])
      fit_ui
      failed = Settings.setting(STARTING)
      if failed
        Settings.forget(STARTING)
        Settings.flush(true)
        log("stayed at #{DEFAULT_SIZE}: the last start at #{failed} did not run #{SAFE_FRAMES} frames")
        Mod_Framework.toast(format(SAFE_START_TEXT, failed), :severity => :warning, :seconds => SAFE_START_SECONDS)
        return leave_plus_fullscreen
      end

      name = kept_size(SETTING, SIZES, DEFAULT_SIZE)
      full = Mod_Framework.bridge.call(FULL_REMEMBERED_TOPIC) == true
      return if name == DEFAULT_SIZE && !full

      name = fitted(name)
      shown = full ? "#{name} in fullscreen" : name
      if (full || name != DEFAULT_SIZE) && Settings.store(STARTING, shown)
        Settings.flush(true)
        @safe_frames = SAFE_FRAMES
      end
      log("started in fullscreen, as Game.ini keeps it") if full
      return if apply(name, full)

      end_safe_start("#{shown} did not take")
      leave_plus_fullscreen
    end

    # Has the engine's fullscreen keybind, Alt+Enter or the key it is moved to, switch the
    # framework's fullscreen from now on, the engine's own held back by the DLL, see C#'s
    # ScreenWindow.SwitchForEngine.
    def self.take_fullscreen
      unless @switch_heard
        @switch_heard = true
        Mod_Framework.bridge.on(ENGINE_SWITCH_TOPIC) { Mod_Framework::Screen.toggle("the engine's fullscreen keybind") }
      end
      return if Mod_Framework.bridge.call(TAKE_FULLSCREEN_TOPIC) == true

      log("the engine's fullscreen keybind keeps the engine's own fullscreen: the DLL did not take it")
    end

    # Shows Fullscreen++'s window where it started in its own fullscreen and the framework's did not
    # take, so the 640x480 picture never shows stretched over the monitor.
    def self.leave_plus_fullscreen
      return unless plus_full?

      ::Graphics.mf_native_windowed_mode
      log("left Fullscreen++'s own fullscreen for its window at 640x480")
    end

    # Hooks the game for sizes above 640x480 the first time one shows, so a game that stays at
    # 640x480 runs without them: the frame's count and the window's look, and the UI's space.
    def self.install
      return if @installed

      @installed = true
      watch
      install_ui
    end

    # Hooks the game for the UI's space, once: contents made in their window's space and the game's
    # screens at the UI Size.
    def self.install_ui
      return if @ui_installed

      @ui_installed = true
      Hooks.around(::Window_Base, :create_contents, TAG) do |window, _args, original|
        Mod_Framework::Screen::Layer.in_space_of(window) { original.call }
      end
      Layouts.install
    end

    # Runs the scale layer at 640x480 too where the framework's share is below 1, so the largest
    # window of a screen the framework draws fits whole; the game's own screens keep 640x480's.
    def self.fit_ui
      return if Layer.share == 1 || Layer.on?

      install_ui
      Layer.turn_on
      log("the UI draws at #{Layer.share.round(4)} in #{Layer.screen(true).join('x')}, which holds a window of #{Layer.held.join('x')} whole")
    end

    # Counts the frames from now on, see frame, once the DLL has the game's window to look after:
    # above 640x480 and in fullscreen, and after them, since the window keeps the monitor's real
    # pixels.
    def self.watch
      return if @watching

      @watching = true
      Hooks.after(::Graphics.singleton_class, :update, TAG) { Mod_Framework::Screen.frame }
    end

    # Counts a frame for the safe start and has the DLL look at the game's window every
    # CHECK_FRAMES frames. Called after every Graphics.update.
    def self.frame
      if @safe_frames
        @safe_frames -= 1
        end_safe_start("the game ran #{SAFE_FRAMES} frames at #{size}") if @safe_frames <= 0
      end
      @frames = @frames.to_i + 1
      tick if @frames % CHECK_FRAMES == 0
    end

    # Forgets the size the start applies, so the next start applies the size picked again.
    #
    # @param why [String] What ended the start, for the log.
    def self.end_safe_start(why)
      return unless @safe_frames

      @safe_frames = nil
      Settings.forget(STARTING)
      log("forgot the start's size: #{why}")
    end

    # Carries out what the DLL's look at the game's window asks, see C#'s ScreenWindow.Tick: takes
    # the window's borders for Fullscreen++.
    def self.tick
      answer = Mod_Framework.bridge.call(TICK_TOPIC)
      return unless answer.is_a?(Array) && fullscreen_plus?

      ::Graphics.instance_variable_set(:@borders_size, ::Rect.new(0, 0, answer[0], answer[1]))
    end

    # Tells whether the DLL sizes the game's window, above 640x480 and in fullscreen.
    #
    # @return [Boolean] Whether it does.
    def self.own_window?
      @own ? true : false
    end

    # Tells whether the screen changes to a canvas above 640x480 now, before the DLL sizes the window,
    # so Fullscreen++ neither sizes the window at the canvas nor keeps its ratio in Game.ini.
    #
    # @return [Boolean] Whether it does.
    def self.sizing?
      @sizing ? true : false
    end

    # Tells whether the game's window covers its monitor in the framework's fullscreen.
    #
    # @return [Boolean] Whether it does.
    def self.full?
      @full ? true : false
    end

    # Has the DLL take the window over from Fullscreen++ and size it for a canvas, and keeps whether
    # it shows fullscreen in Fullscreen++'s state too.
    #
    # @param canvas [Array<Integer>] The canvas' width and height.
    # @param full [Boolean] Whether the window covers its monitor.
    def self.show_window(canvas, full)
      back = fullscreen_plus? ? ::Graphics.singleton_class.const_get(:BackHWND) : 0
      unless Mod_Framework.bridge.call(SHOW_TOPIC, [canvas[0], canvas[1], full, back]) == true
        return log("the window keeps its place: the DLL could not size it for #{canvas.join('x')}")
      end

      @own = true
      @full = full
      ::Graphics.instance_variable_set(:@fullscreen, full) if fullscreen_plus?
    end

    # Hands the game's window back to Fullscreen++ as its window at 640x480, which it sizes by its
    # window ratio as the canvas changes, see Layer.resize.
    def self.release_window
      return unless @own

      @own = false
      @full = false
      ::Graphics.instance_variable_set(:@fullscreen, false) if fullscreen_plus?
      Mod_Framework.bridge.call(RELEASE_TOPIC)
    end

    # Tells whether Fullscreen++ runs.
    #
    # @return [Boolean] Whether it does.
    def self.fullscreen_plus?
      ::Graphics.respond_to?(:mf_native_windowed_mode) && ::Graphics.singleton_class.const_defined?(:BackHWND)
    end

    # Tells whether Fullscreen++ shows the game in its fullscreen, by its own state.
    #
    # @return [Boolean] Whether it does.
    def self.plus_full?
      fullscreen_plus? && ::Graphics.instance_variable_get(:@fullscreen) && !::Graphics.vx_fullscreen? ? true : false
    end

    # Has Fullscreen++ measure on the monitor the game's window is on, see C#'s
    # ScreenWindow.PlusMeasure.
    def self.measure_for_fullscreen_plus
      return unless fullscreen_plus?

      found = Mod_Framework.bridge.call(PLUS_MEASURE_TOPIC)
      return unless found.is_a?(Array)

      ::Graphics.instance_variable_set(:@fullscreen_rect, ::Rect.new(0, 0, found[0], found[1]))
      ::Graphics.instance_variable_set(:@workarea_rect, ::Rect.new(*found[2, 4]))
      ::Graphics.instance_variable_set(:@borders_size, ::Rect.new(0, 0, *found[6])) if found[6]
    end

    # Has the DLL size the window as Fullscreen++ asks at 640x480, centered on the window's own
    # monitor and without making it the active window.
    #
    # @param width [Integer] The inside's width.
    # @param height [Integer] Its height.
    # @param borders [Rect] Fullscreen++'s window borders.
    # @return [Boolean] Whether the DLL placed it; else Fullscreen++ sizes it itself.
    def self.size_for_fullscreen_plus(width, height, borders)
      Mod_Framework.bridge.call(PLUS_PLACE_TOPIC, [width, height, [borders.width, borders.height]]) == true
    end

    # Adds the Display Mode, Resolution and UI Size rows to the Display tab of Settings, once.
    def self.add_options
      return if @added

      @added = true
      help = usable? ? OPTION_HELP : UNKNOWN_ENGINE_HELP
      Options.keep(MODE_OPTION, Options::GROUP + MODE_OPTION_NAME, MODE_OPTION_HELP, lambda { [WINDOW_MODE, BORDERLESS_MODE] },
                   lambda { full? ? BORDERLESS_MODE : WINDOW_MODE }, lambda { |value| pick_mode(value) }, :list => true, :tab => Options::DISPLAY_TAB)
      Options.keep(OPTION, Options::GROUP + OPTION_NAME, help, lambda { offered_now }, lambda { size },
                   lambda { |value| pick(value) }, :list => true, :tab => Options::DISPLAY_TAB)
      Options.keep(UI_OPTION, Options::GROUP + UI_OPTION_NAME, UI_OPTION_HELP,
                   lambda { Layer.factor == 1 ? [DEFAULT_UI_SIZE] : UI_SIZES.keys }, lambda { ui_size }, lambda { |value| pick_ui(value) }, :tab => Options::DISPLAY_TAB)
    end

    # Switches between the window and the framework's fullscreen as picked in the Display Mode row.
    #
    # @param value [String] WINDOW_MODE or BORDERLESS_MODE.
    def self.pick_mode(value)
      shown = fullscreen(value == BORDERLESS_MODE)
      log(shown ? "picked the display mode #{value}" : "did not show the display mode #{value}: the window stays as it was")
    end

    # Applies the size picked in the Resolution row and keeps it once the screen has it.
    #
    # @param value [String] One of SIZES.
    def self.pick(value)
      return log("did not keep #{value}: the screen stays at #{size}") unless apply(value)

      kept = Settings.store(SETTING, value)
      log("picked #{value}#{kept ? '' : ', which the settings could not keep'}")
    end

    # Applies the UI size picked in the UI Size row and keeps it: the framework's windows draw at its
    # share from the next frame, the game's from the next screen that opens, see follow_screen.
    #
    # @param value [String] A key of UI_SIZES.
    def self.pick_ui(value)
      Layer.reshare(UI_SIZES[value])
      kept = Settings.store(UI_SETTING, value)
      log("picked the UI size #{value}#{kept ? '' : ', which the settings could not keep'}")
    end

    Run.on_start("screen", :dll => true) { Mod_Framework::Screen.start }
  end
end
