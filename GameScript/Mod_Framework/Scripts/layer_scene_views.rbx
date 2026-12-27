#----------------------------------------------------------------
#  layer_scene_views.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Kept the scroll the wheel gave a game list and told the rows it shows and greys
#                            - Laid a window over the others in the screen frame by its z first, so a list made after a question no longer covers it
#      Paulinchen  2026-12-26: Settled a scene drawn through no component too, so the windows of the scene gone back to are drawn by their parts alone
#                            - Made no contents still put off just to tell whether they changed
#                            - Asked whether a window draws anything without drawing the rows that wait
#                            - Laid a box that middle: names over the middle of the screen frame
#      Paulinchen  2026-12-25: Looked no further at a watched window that still does not show than that it does not
#      Paulinchen  2026-12-24: Counted a change of Game Screens as one of the look, which the game's windows follow
#                            - Drew the part of a window again as the window draws, a letter fades in or the pause sign moves, without rendering its component
#                            - Looked no further at a watched window that does not show than that it does not
#                            - Told the pictures apart by UI::Pictures.id_of
#                            - Had the windows of a scene whose component failed to open paint what waited on them
#                            - Drew a kept window with a frame of its own in a box of its own, such as State Info's text and the Items Consumed box
#                            - Kept recording the windows a drawn window keeps while they are hidden, such as a question's text and its Yes and No
#                            - Drew a scene through the component of the last mod whose gate holds, a gate that does not leaving it to the call before
#                            - Drew a window whose replacement's gate does not hold in the screen frame, as the scene's other windows
#                            - Drew the frame of a window over the others in the screen frame as see-through as the window's opacity
#      Paulinchen  2026-12-23: Drew a window anew on every frame while letters it typed fade in
#      Paulinchen  2026-12-21: Told the box: of the hud whose part follows a window
#      Paulinchen  2026-12-12: Sized a game list by its frame while the windows it holds inside it are hidden, such as the Items Consumed box
#                            - Gave tabs in the screen frame at least the window's width and the width their tabs need, not a fixed width
#                            - Placed a pane in the screen frame as high as the room height: keeps for it, so a box over it stays framed
#                            - Showed a command's badge given as a block in the screen frame, and a command's icon and badge on its tab
#                            - Greyed a command the game takes as disabled, its enabled nil, in the screen frame as the game does
#                            - Gave the screen frame back the height it had while the same windows showed before, as after Equip Info
#                            - Laid a window the game draws above another over the others, also where it is the larger
#                            - Kept a box over the others to the window's room, its window showing the rows that fit
#                            - Laid a box over the middle under the help, in whole rows of its list, where the game put the window
#      Paulinchen  2026-12-11: Started the lines of a help that full_help: names at the top of its room again
#                            - Gave the screen frame steps:, the lists whose rows show their value arrows where their help names
#                              Left and Right, which line their help leaves out while such a list has the cursor
#                            - Kept a box that follows a character on the map behind a redrawn scene its shown_in: names
#                            - Put the lines of a help that full_help: names at the bottom of its room, right above the parts under it
#                            - Told tabs that follow a game window to light their picked tab while the window is active
#                            - Gave a help that full_help: names a room of HELP_LINES lines right on the part under it, a longer text scrolling by itself
#      Paulinchen  2026-12-10: Gave a help that full_help: names the room of every line its game window holds from the start
#      Paulinchen  2026-12-09: Watched the game's windows by their ids, so a window the game drops without freeing it is still collected
#      Paulinchen  2026-12-03: Told in the Game Screens help that New Look wears the theme and Old Look the game's own windows
#      Paulinchen  2026-12-02: Framed a box over the panes at the paper's own padding, as the step 3 boxes
#                            - Drew a menu scene without a row of the call in the screen frame with no options
#                            - Ran the text of a window that sentences: names on over the line breaks inside a sentence
#                            - Drew a window whose patch names its tabs: as tabs in a screen frame
#                            - Measured how windows overlap by the part their viewport shows, so the target list shows alone
#                            - Hid the pane of an empty help, so the screen frame takes the height of what shows
#                            - Kept the room of a window that room: names while it draws nothing
#                            - Took the windows of a screen frame tuned by lambdas as the scene starts
#                            - Kept a screen frame at its tallest height while the same windows show, the windows taking the room
#                              of a key help the game hides, so a box lies where the game puts it
#                            - Put the Game Screens row on the Display tab of Settings
#                            - Kept the game's window of a box hidden as the box comes to lie over the others
#                            - Kept the room of a window that draws nothing beside one that draws, so that one stays where the game puts it
#                            - Drew the windows of a list the scene keeps as that list, also where it keeps each in a variable of its own
#                            - Laid the panes by the sizes the game gave their windows, not those their parts sized them to
#                            - Sized the panes to what they show, a help from two lines up, never shrinking back, and let rows: set a window's rows
#                            - Read a hidden window's visible through its hook instead of a second copy of it
#      Paulinchen  2026-11-20: Drew every menu scene of the game in an automatic screen frame, which UI.redraw_scene without a
#                              component tunes
#                            - Measured a list's windows in sight against the game's 640x480 screen their scene runs on
#      Paulinchen  2026-11-19: Read the cursor and rows of a list a part follows only while it shows, as the game does
#                            - Stopped watching a window the game left undisposed
#                            - Followed a game window's scroll and whether it shows its arrows, such as the rolling text's
#                            - Hid a part while the viewport of the game window it follows hides, and followed the viewport's size
#                            - Counted a replaced window class against a redrawn scene only once the scene ran, as its windows are known then
#                            - Recorded a game window from the moment a contents part follows it
#                            - Told whether no game window is followed, so the layer follows them also once the last root closed
#                            - Followed the pause sign of a window and whether it draws its frame
#                            - Laid the map behind a redrawn scene under its window also where the scene puts it in its own viewport, as Warp does
#                            - Had a part that follows a game window press the game's buttons its press: names for the pointer on it
#      Paulinchen  2026-11-18: Kept the HUDs behind a redrawn scene that shows no map behind it, such as the title
#                            - Took the darkening tone off the map behind a redrawn scene, as Game End sets it
#                            - Drew a window of a list of windows in sight only while its middle lies in sight, and told the
#                              game window a part of a window follows
#                            - Showed no cursor on a list whose game window waits without one, as beside a joined window
#                            - Decided before a scene makes its windows whether a patch places or a gated replacement draws one of them
#                            - Found the part under the pointer in the framework's pixels, which a game screen opened at another UI Size differs from
#                            - Watched the followed windows without making objects while nothing changes, a list's windows out of sight only for
#                              coming into sight
#                            - Left a scene whose declared window is larger than 640x480 to the game where the scale layer cannot run
#                            - Took the largest size of a redrawn scene's window with size:, and told which scenes the framework draws
#                            - Drew a window a game window holds by the part that follows it, not again by the part with inner:
#                            - Left a scene to the game's drawing while a patch places or replaces one of its windows
#                            - Drew each window a game window holds once
#                            - Found a list of windows a scene keeps and the windows a game window holds inside it
#                            - Followed the place and the cursor of a game window
#                            - Showed the plain map and hid the HUDs behind a replaced scene's window under New Look, as behind a redrawn scene
#                            - Showed the map undarkened behind a redrawn scene also where the game keeps its snapshot unblurred
#                            - Hid the HUDs and the windows over the game's while a redrawn scene shows, and from the snapshot of its
#                              background, also those still fading out
#                            - Kept recording only the windows a contents part follows once the scene's component shows
#                            - Recorded the drawings of the windows a redrawn scene makes
#                            - Found a window that a window of the scene holds by its class
#                            - Kept the cursor of a followed game window in sight of its part
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # UI.redraw_scene: a component draws a game scene while the scene itself runs on, makes its
      # windows, reads the keys and does every action; a menu scene of the game, the title too, that
      # no component draws gets the automatic screen frame (ScreenFrame) while Game Screens says New
      # Look, which a call without a component tunes. The component opens as the scene starts,
      # before its fade in, and closes with it; its window lies under the game's windows, takes no key
      # and no cancel, and passes the pointer to the game windows its parts follow (GamePanes). While
      # it shows, the HUDs and the windows on :hud or :over hide, but for a box that follows a
      # character and whose shown_in: names the scene; so they do behind the stand-in of
      # UI.replace_scene under New Look, which shows the same plain map. A scene one of whose windows
      # a patch places (at:) or a gated UI.replace_window replaces keeps the game's drawing, decided
      # before it makes its windows, so the mod's own layout of it holds.
      module SceneViews
        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "UI"

        # Who hooks the game's scenes and its menu background.
        TAG = "Mod Framework scene views"

        # The setting that keeps the Game Screens row, 1 for New Look, 0 for Old Look.
        SETTING = "ui_game_screens"

        # The Options > Mods row's key, name, help and values.
        OPTION = :mf_ui_game_screens
        OPTION_NAME = "Game Screens"
        OPTION_HELP = "New Look: the game's menus as windows over the map, in your theme.\nOld Look: the game's own menus and windows."
        NEW_LOOK = "New Look"
        OLD_LOOK = "Old Look"

        # A redrawn scene: the component, nil for the screen frame, its gate, its params and its
        # window's declared size, and where a mod asked for it.
        Rule = Struct.new(:component, :gate, :params, :size, :mod, :site)

        # What a call without a component takes to tune the screen frame, see UI.redraw_scene.
        FRAME_KEYS = [:title, :id, :size, :keys, :foot, :alone, :instead, :trim, :width, :height, :rows, :room, :middle, :sentences, :full_help, :steps, :over]

        # The keys of FRAME_KEYS that name the scene's windows, each of which may be a lambda that
        # answers its value as the scene starts.
        WINDOW_KEYS = [:alone, :instead, :trim, :width, :height, :rows, :room, :middle, :sentences, :full_help, :steps]

        # The screen frame of a menu scene no call names.
        FRAME = Rule.new(nil, nil, nil, nil, "Mod Framework", nil)

        # The depths of the roots that hide while a redrawn scene shows: the HUD band, the map's
        # within it and :over.
        HIDDEN_DEPTHS = BANDS[:hud].first..BANDS[:over].last

        @rules = {}
        @made = {}
        @decided = nil
        @plain = nil
        @snapping = false
        @new_look = nil
        @view = nil
        @stand_in = nil

        # Draws a game scene class through a component, or tunes its screen frame, see
        # UI.redraw_scene.
        #
        # @param klass [Class] The scene class.
        # @param component [Class, nil] The component's class, nil to tune the screen frame.
        # @param options [Hash] :if, :params and :size; without a component the keys of FRAME_KEYS.
        # @param trace [Array<String>] Where the mod called it.
        # @raise [MarkupError] A value does not fit.
        def self.redraw(klass, component, options, trace)
          unless klass.is_a?(Class) && (!defined?(::Scene_Base) || klass <= ::Scene_Base)
            raise MarkupError, "UI.redraw_scene takes a game scene class such as Scene_Item, not #{Declarations.show(klass)}"
          end
          component ? ReplacedWindows.check_options(component, options, "redraw_scene", true) : check_frame(options)
          mod = Errors.mod(trace)
          before = (@rules[klass] || []).reject { |rule| rule.mod == mod }
          unless before.empty?
            log("#{mod} redraws #{klass}, which #{before.first.mod} redrew before; #{mod} loaded last, so its call counts#{options[:if] ? ' while its if: holds' : ''}")
          end
          params = component ? options[:params] : lambda { |_scene| { :row => Mod_Framework::UI::Engine::SceneViews.answered(options) } }
          rule = Rule.new(component, options[:if], params, options[:size], mod, Errors.site(trace))
          @rules[klass] = [rule] + before
          log("#{mod}#{rule.site ? " (#{rule.site})" : ''} draws #{klass} through #{drawer(rule)}")
          ReplacedWindows.hold(options, klass)
        end

        # Checks the options of a call that tunes the screen frame.
        #
        # @param options [Object] The options.
        # @raise [MarkupError] A value does not fit.
        def self.check_frame(options)
          raise MarkupError, "UI.redraw_scene takes its options as a Hash, such as title: \"Shop\"" unless options.is_a?(Hash)

          unknown = options.keys - FRAME_KEYS
          raise MarkupError, "UI.redraw_scene without a component takes no #{unknown.first}:; it takes #{FRAME_KEYS.map { |key| "#{key}:" }.join(', ')}" unless unknown.empty?

          ReplacedWindows.check_options(ScreenFrame, options.reject { |key, _value| key != :size }, "redraw_scene", true)
        end
        private_class_method :check_frame

        # Answers the options of a call that tunes the screen frame for the scene starting: each
        # value of WINDOW_KEYS given as a lambda by what it answers now.
        #
        # @remarks A plugin that loads after the framework, such as a translation's, may keep a
        #   screen's windows in other variables than the game does.
        # @param options [Hash] The call's options.
        # @return [Hash] The options with every such value answered.
        def self.answered(options)
          answered = options.dup
          WINDOW_KEYS.each { |key| answered[key] = answered[key].call if answered[key].respond_to?(:call) }
          answered
        end

        # Lists the rules of a scene, the last mod's first, and after them the screen frame's for a menu
        # scene of the game, the title too, unless it shows pictures alone, as a CG viewer does, or
        # runs as on the game's 640x480 screen, as Poker does.
        #
        # @param scene [Scene_Base] The scene.
        # @return [Array<Rule>] The rules, empty for none.
        def self.rules_of(scene)
          rules = @rules[scene.class] || []
          return rules if MapClicks.click_scene?(scene) || !ReplacedWindows.game_class?(scene.class) || Screen::Layer.laid_out(scene)

          (defined?(::Scene_MenuBase) && scene.is_a?(::Scene_MenuBase)) || (defined?(::Scene_Title) && scene.is_a?(::Scene_Title)) ? rules + [FRAME] : rules
        end
        private_class_method :rules_of

        # Hooks the start of every scene and the snapshot of the menu's background as the game runs.
        def self.start
          return unless defined?(::Scene_Base)

          Hooks.before(::Scene_Base, :post_start, TAG) { Mod_Framework::UI::Engine::SceneViews.started(self) }
          GameDrawing.start
          return unless defined?(::SceneManager) && ::SceneManager.respond_to?(:snapshot_for_background) && defined?(::Bitmap) && ::Bitmap.method_defined?(:blur)

          Hooks.around(::SceneManager.singleton_class, :snapshot_for_background, TAG) { |_manager, _args, original| Mod_Framework::UI::Engine::SceneViews.snapshot(original) }
          Hooks.around(::Bitmap, :blur, TAG) { |bitmap, _args, original| Mod_Framework::UI::Engine::SceneViews.blur(bitmap, original) }
        end

        # Opens the component of a scene of its exact class as the scene starts, while its gate holds;
        # behind a stand-in of UI.replace_scene it shows the plain map instead.
        #
        # @param scene [Scene_Base] The scene.
        def self.started(scene)
          rule = scene.is_a?(Scenes::StandIn) ? nil : standing_rule(scene)
          return left_to_itself(scene) unless rule
          return stand_aside(scene, rule) if placed_window(scene)

          component = rule.component || ScreenFrame
          params = rule.params ? UI.call_with(rule.params, scene) : {}
          raise MarkupError, "the params: of UI.redraw_scene answer a Hash, not #{Declarations.show(params)}" unless params.is_a?(Hash)

          params = params.merge(:scene => scene) if component.params.key?(:scene)
          top = Layer.start(:any, component, params, nil, true)
          GameDrawing.settle(GamePanes.drawn_windows)
          return log("#{drawer(rule)} did not open for #{scene.class}, so the game draws it: #{Layer.refusal}") unless top

          @view = top
          @view_over_map = over_map?(scene)
          top.handle ||= OpenHandle.new(top)
          plain_background(scene)
        rescue => e
          GameDrawing.settle(GamePanes.drawn_windows)
          log_once([:open, scene.class, e.class], "drawing #{scene.class} through a component FAILED, so the game draws it: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
        end

        # Shows a scene that is drawn through no component as it is, a stand-in of UI.replace_scene over
        # the plain map, and settles it as the scene showing now.
        #
        # @remarks The game hands the same scene out again as the player goes back to it, so one left
        #   settled would have the engine paint every text its hidden windows draw anew.
        # @param scene [Scene_Base] The scene.
        def self.left_to_itself(scene)
          GameDrawing.settle([])
          stand_in(scene) if scene.is_a?(Scenes::StandIn)
        end
        private_class_method :left_to_itself

        # Leaves a scene to the game's drawing while a patch places or replaces one of its windows,
        # logged once per scene class and window class.
        #
        # @param scene [Scene_Base] The scene.
        # @param rule [Rule] The scene's rule.
        def self.stand_aside(scene, rule)
          @decided = [scene, nil]
          GameDrawing.settle([])
          window = placed_window(scene)
          log_once([:aside, scene.class, window.class], "#{scene.class} keeps the game's drawing, not #{drawer(rule)}'s, while a patch places or replaces its #{window.class}")
        end
        private_class_method :stand_aside

        # Finds a window of a scene that a patch places with at: or that UI.replace_window draws.
        #
        # @param scene [Scene_Base] The scene.
        # @return [Window_Base, nil] The window, nil for none.
        def self.placed_window(scene)
          scene.instance_variables.map { |ivar| scene.instance_variable_get(ivar) }.find do |window|
            next false unless GamePanes.live?(window)

            state = window.instance_variable_get(:@mf_patch_state)
            placed = state && state[:sets] && state[:sets][:at]
            placed || window.instance_variable_get(:@mf_replacement) ? true : false
          end
        end
        private_class_method :placed_window

        # Tells whether the scene running now is drawn through a component, while it makes its
        # windows too.
        #
        # @return [Boolean] Whether it is.
        def self.redrawing?
          scene = defined?(::SceneManager) && ::SceneManager.respond_to?(:scene) ? ::SceneManager.scene : nil
          scene ? redrawn?(scene) : false
        end

        # Tells whether a scene is drawn through a component.
        #
        # @param scene [Scene_Base] The scene.
        # @return [Boolean] Whether it is.
        def self.redrawn?(scene)
          standing_rule(scene) ? true : false
        end

        # Tells the rule that draws a scene: the first of its exact class whose gate holds, while its
        # window shows whole, asked once per scene.
        #
        # @param scene [Scene_Base] The scene.
        # @return [Rule, nil] The rule, nil while the game draws the scene.
        def self.standing_rule(scene)
          return @decided[1] if @decided && @decided[0].equal?(scene)

          rule = rules_of(scene).find { |each| holds?(each) }
          @decided = [scene, rule && ReplacedWindows.fits?(rule.size, scene.class) && !placed_ahead?(scene, rule) ? rule : nil]
          @decided[1]
        end
        private_class_method :standing_rule

        # Notes the class of a window for the scene running as it is made, so the windows a scene
        # makes are known the next time it starts, and has the scene's window look at its windows
        # anew.
        #
        # @param window [Window_Base] The window.
        def self.made(window)
          scene = Game.current_scene
          return unless scene

          classes = (@made[scene.class] ||= [])
          classes << window.class unless classes.include?(window.class)
          windows_changed
        end

        # Has the window of the redrawn scene open look at the scene's windows anew, once one was made
        # or disposed.
        def self.windows_changed
          Serials.bump_id(GamePanes::SERIAL, ScreenFrame::WINDOWS) if @view && !@view.closed
        end

        # Names what draws a scene, for the log.
        #
        # @param rule [Rule] The scene's rule.
        # @return [String] The component's name, or the screen frame.
        def self.drawer(rule)
          rule.component ? rule.component.name : "the screen frame"
        end
        private_class_method :drawer

        # Tells, before a scene makes its windows, whether a patch will place one of them with at: or
        # a replacement with a gate will draw one, so it keeps the game's drawing from its start: the
        # game's share, its background snapshot and no recording. A scene that has not run yet counts
        # every patched class, since its windows are not known, but no replaced class: a replaced
        # window it makes leaves it to the game's drawing as it starts (stand_aside).
        #
        # @remarks Counting the replaced classes too would leave every scene to the game's drawing the
        #   first time it opens, the title first of all, since the framework replaces the map's
        #   windows under a gate itself.
        # @param scene [Scene_Base] The scene.
        # @param rule [Rule] Its rule.
        # @return [Boolean] Whether one will.
        def self.placed_ahead?(scene, rule)
          made = @made[scene.class]
          patch = GameWindows.placing_patch(made)
          replaced = patch || made.nil? ? nil : ReplacedWindows.gated_now(made)
          return false unless patch || replaced

          by = patch ? "#{patch.mod}'s patch of #{patch.text}" : "a replacement of #{replaced}"
          log_once([:ahead, scene.class, by], "#{scene.class} keeps the game's drawing, not #{drawer(rule)}'s, while #{by} places or replaces one of its windows")
          true
        end
        private_class_method :placed_ahead?

        # Tells whether the framework draws a scene: a stand-in of UI.replace_scene or a scene drawn
        # through a component, whose windows then lie in the framework's pixels.
        #
        # @param scene [Scene_Base] The scene.
        # @return [Boolean] Whether it does.
        def self.drawn?(scene)
          scene.is_a?(Scenes::StandIn) || redrawn?(scene)
        end

        # Tells whether a root is the window of a redrawn scene.
        #
        # @param root [Component, nil] The root.
        # @return [Boolean] Whether it is.
        def self.view?(root)
          root.respond_to?(:scene_view) && root.scene_view ? true : false
        end

        # Tells whether a root hides behind a redrawn scene: a HUD or a window on :hud or :over while
        # the component of a scene that shows the map behind it is open, or while a stand-in of
        # UI.replace_scene runs over the plain map; a box on the map the scene draws behind its
        # windows (Root#on_map_behind?) stays.
        #
        # @param root [Component] The root.
        # @return [Boolean] Whether it hides.
        def self.hides?(root)
          return false unless HIDDEN_DEPTHS.include?(root.z.to_i)
          return false if root.on_map_behind?(Game.current_scene)

          (@view && !@view.closed && @view_over_map) || (@stand_in && @stand_in.equal?(Game.current_scene)) ? true : false
        end

        # Tells whether a scene shows the map behind it: a menu scene, whose background is the
        # picture of the map; the title shows its own picture and keeps its HUDs.
        #
        # @param scene [Scene_Base] The scene.
        # @return [Boolean] Whether it does.
        def self.over_map?(scene)
          defined?(::Scene_MenuBase) && scene.is_a?(::Scene_MenuBase) ? true : false
        end

        # Shows the map plain behind a stand-in scene of UI.replace_scene and hides the HUDs while it
        # runs, as behind a redrawn scene, while Game Screens says New Look; under Old Look the
        # menu's background stays, as behind the game's own screens.
        #
        # @param scene [Scene_MenuBase] The stand-in scene.
        def self.stand_in(scene)
          return unless new_look?

          @stand_in = scene
          plain_background(scene)
        end

        # Tells whether a scene is a stand-in of UI.replace_scene shown over the plain map.
        #
        # @param scene [Scene_Base] The scene.
        # @return [Boolean] Whether it is.
        def self.plain_stand_in?(scene)
          scene.is_a?(Scenes::StandIn) && new_look?
        end
        private_class_method :plain_stand_in?

        # Tells whether the Game Screens row says New Look.
        #
        # @return [Boolean] Whether it does; true until the player picked Old Look.
        def self.new_look?
          @new_look = Settings.setting(SETTING).to_s != "0" if @new_look.nil?
          @new_look
        end

        # Offers the Game Screens row on the Display tab of Settings.
        def self.add_option
          Options.keep(OPTION, Options::GROUP + OPTION_NAME, OPTION_HELP, lambda { [NEW_LOOK, OLD_LOOK] },
                       lambda { new_look? ? NEW_LOOK : OLD_LOOK }, lambda { |value| pick(value == NEW_LOOK) }, :tab => Options::DISPLAY_TAB)
        end

        # Takes the snapshot of the menu's background, keeping a copy before the game blurs it; the
        # HUDs and the windows over the game's leave the screen first where the scene coming is
        # redrawn or a stand-in over the plain map, so the snapshot holds none of them.
        #
        # @remarks The map's windows close as the map ends, just before the snapshot, so a HUD that
        #   follows one, such as a location banner, is still fading out then.
        # @param original [Hooks::Original] Takes it.
        # @return [Object] What taking it returns.
        def self.snapshot(original)
          @snapping = true
          coming = Game.current_scene
          if @snapping && coming && ((redrawn?(coming) && over_map?(coming)) || plain_stand_in?(coming))
            Tree.roots.each { |root| root.hide_at_once if HIDDEN_DEPTHS.include?(root.z.to_i) && root.open? }
            Tree.fading_roots.each { |root| Tree.end_fade(root) if HIDDEN_DEPTHS.include?(root.z.to_i) }
          end
          original.call
        ensure
          forget_plain if @snapping
          @snapping = false
        end

        # Forgets the plain copy of an earlier snapshot once the game took one without blurring it,
        # as the English translation does, so that snapshot itself is the plain map.
        def self.forget_plain
          @plain.dispose if @plain && !@plain.disposed?
          @plain = nil
        end
        private_class_method :forget_plain

        # Blurs a picture; the snapshot of the menu's background keeps a plain copy first.
        #
        # @param bitmap [Bitmap] The picture.
        # @param original [Hooks::Original] Blurs it.
        # @return [Object] What blurring returns.
        def self.blur(bitmap, original)
          if @snapping
            @snapping = false
            @plain.dispose if @plain && !@plain.disposed?
            @plain = Bitmap.new(bitmap.width, bitmap.height)
            @plain.blt(0, 0, bitmap, bitmap.rect)
          end
          original.call
        end

        # Asks a rule's gate, New Look for the screen frame; a failing gate counts as false.
        #
        # @param rule [Rule] The rule.
        # @return [Boolean] Whether it holds.
        def self.holds?(rule)
          return new_look? if rule.component.nil?

          rule.gate.nil? || rule.gate.call == true
        rescue => e
          log_once([:gate, rule.mod, e.class], "the if: #{rule.mod} gave UI.redraw_scene FAILED, so its component does not draw the scene: #{Logging.failure(e)}")
          false
        end
        private_class_method :holds?

        # Shows the map behind a redrawn scene plain, neither blurred nor darkened nor grey: the copy
        # kept before the game blurred its snapshot, else the snapshot itself, on the screen under the
        # scene's window.
        #
        # @remarks Warp puts the map in the scene's viewport, which lies over the window.
        # @param scene [Scene_Base] The scene.
        def self.plain_background(scene)
          sprite = scene.instance_variable_get(:@background_sprite)
          plain = @plain || ::SceneManager.background_bitmap
          return unless sprite.is_a?(::Sprite) && !sprite.disposed? && plain && !plain.disposed?

          sprite.viewport = nil if sprite.viewport
          sprite.bitmap = plain
          sprite.color.set(0, 0, 0, 0)
          sprite.tone.set(0, 0, 0, 0)
        end
        private_class_method :plain_background

        # Keeps the Game Screens row's value.
        #
        # @param on [Boolean] Whether New Look is picked.
        def self.pick(on)
          @new_look = on
          Theme.changed
          kept = Settings.store(SETTING, on ? 1 : 0)
          log("Game Screens is #{on ? NEW_LOOK : OLD_LOOK} from the next screen opened#{kept ? '' : ', not kept'}")
        end
        private_class_method :pick
      end

      # The parts that follow a game window (game_window: of list, tabs and text): each draws what
      # its window shows while the window draws nothing, and the pointer on it works the window by
      # the game's own mouse rules (GameMouse). A component that reads a window through
      # scene_window or a part's game_window: renders again once the window changes: its rows, its
      # cursor, which window is active, its scroll, whether it shows, its text.
      module GamePanes
        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "UI"

        # The serial a followed window's change bumps, by the window.
        SERIAL = :windows

        # The serial a drawing into a followed window's contents bumps, by the window.
        DRAWINGS = :drawings

        # What is kept of a window while it does not show, or lies out of sight in a list a scene
        # arranges itself.
        AWAY = :away

        # The params of a contents part that take what its window drew into account, so its component
        # renders again once the window draws; any other part is only drawn again.
        DRAWN_PARAMS = [:trim, :trim_left, :trim_bottom, :whole_rows, :steps, :pages, :game_windows]

        # What was read last of a watched window: its state (state), how often it drew into its contents
        # and the step of what of its drawing moves by itself.
        Watched = Struct.new(:state, :drawn, :step)

        # The lines a help pane holds at least where its game window holds more, as the step specs
        # give every description help, and all a help that full_help: names holds.
        HELP_LINES = 2

        # A line of keys, such as the "←/→ Select" under the help of a row of the game's Config; its
        # first group holds the "←/→" of a line that names Left and Right, which step the row's value.
        KEY_LINE = /\A\s*(?:(←\s*\/\s*→)|[←↑→↓])/

        # The step rows measured last, by the class of their window: the window's object id, what it
        # drew and its rows, and the rows that step.
        @step_rows = {}

        # The end of a line that ends a sentence, the text codes and spaces after it left aside.
        SENTENCE_END = /[.!?:](\\[A-Za-z]+(\[\d*\])?|\s)*\z/

        # What of each window read was read last, by the window's object id, which keeps no window
        # alive that the game dropped without freeing it.
        @watched = {}

        # The part that follows each window, by the window.
        @panes = {}

        # The windows of lists a scene arranges itself (game_windows:), by the window.
        @listed = {}

        # The list each frame's look at a watched window is written into.
        @scratch = []

        # Finds a window of the running scene by its variable name, such as :item_window, or by its
        # class or class name; a variable that holds a list of windows, such as :savefile_windows,
        # answers the list.
        #
        # @param name [Symbol, String, Class] The variable's name or the class.
        # @return [Window_Base, Array<Window_Base>, nil] The window or the windows, nil where the
        #   scene has none.
        def self.scene_window(name)
          scene = Game.current_scene
          return nil unless scene && defined?(::Window_Base)

          window = name.is_a?(Symbol) ? scene.instance_variable_get(:"@#{name}") : held_window(scene, name.is_a?(Class) ? name.name : name.to_s)
          window = window.select { |each| live?(each) } if window.is_a?(Array)
          window = nil unless live?(window) || (window.is_a?(Array) && !window.empty?)
          log_once([:missing, scene.class, name], "#{scene.class} has no window #{name.inspect}, so the game draws it") unless window
          Array(window).each { |each| read(each) }
          window
        end

        # Tells the windows a part follows: its game window, with the windows that window holds
        # inside it where the part asks for them with inner:, or the windows of game_windows:.
        #
        # @param params [Hash] The part's params.
        # @return [Array<Window_Base>] The live windows.
        def self.followed(params)
          return Array(params[:game_windows]).select { |each| live?(each) } if params[:game_windows]

          window = params[:game_window]
          return [] unless live?(window)

          params[:inner] ? [window] + held(window) : [window]
        end

        # Tells the windows a window holds that lie inside it without a frame of their own, their
        # opacity 0, such as the question and the Yes and No of the game's question box, and those of
        # a list it keeps, such as the four gems of Equip Info, whose frames its own takes the place
        # of; another with a frame, such as the skill list's Items Consumed box, is a box of its own.
        #
        # @param window [Window_Base] The window.
        # @return [Array<Window_Base>] The windows, in the order the window keeps them.
        def self.held(window)
          left, top = screen_place(window)
          listed = window.instance_variables.map { |ivar| window.instance_variable_get(ivar) }.select { |value| value.is_a?(Array) }.flatten
          kept_by(window).select do |each|
            next false unless each.opacity == 0 || listed.any? { |other| other.equal?(each) }

            x, y = screen_place(each)
            x >= left && y >= top && x < left + window.width && y < top + window.height
          end
        end

        # Tells the windows a window keeps in its variables, wherever they lie.
        #
        # @param window [Window_Base] The window.
        # @return [Array<Window_Base>] The live windows, in the order the window keeps them.
        def self.kept_by(window)
          window.instance_variables.map { |ivar| window.instance_variable_get(ivar) }.flatten.uniq.select { |each| live?(each) && !each.equal?(window) }
        end

        # Tells where a window lies on the game's screen, its viewport's place and scroll counted.
        #
        # @param window [Window_Base] The window.
        # @return [Array<Integer>] Its left and its top.
        def self.screen_place(window)
          viewport = window.viewport
          return [window.x, window.y] if viewport.nil? || UI.freed?(viewport)

          [window.x + viewport.rect.x - viewport.ox, window.y + viewport.rect.y - viewport.oy]
        end

        # Tells where a window's top lies on the game's screen, as screen_place does.
        #
        # @param window [Window_Base] The window.
        # @return [Integer] Its top.
        def self.screen_top(window)
          viewport = window.viewport
          viewport.nil? || UI.freed?(viewport) ? window.y : window.y + viewport.rect.y - viewport.oy
        end

        # Tells where a window's left lies on the game's screen, as screen_place does.
        #
        # @param window [Window_Base] The window.
        # @return [Integer] Its left.
        def self.screen_left(window)
          viewport = window.viewport
          viewport.nil? || UI.freed?(viewport) ? window.x : window.x + viewport.rect.x - viewport.ox
        end

        # Tells whether a window of a list a part follows shows on the game's screen: shown, its top
        # and its middle inside its viewport and the game's 640x480 screen its scene runs on, as the
        # scene scrolls its list; the edge of the window after the last, which the game shows where
        # its rows do not fill the screen whole, does not count.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it does.
        def self.in_sight?(window)
          return false unless shown?(window)

          top = screen_top(window)
          middle = top + window.height / 2
          viewport = window.viewport
          return top >= 0 && middle < Screen::LOGICAL_HEIGHT if viewport.nil? || UI.freed?(viewport)

          top >= viewport.rect.y && middle < [viewport.rect.y + viewport.rect.height, Screen::LOGICAL_HEIGHT].min
        end

        # Tells whether a window's cursor shows, as a scene that arranges its windows itself sets it
        # on the one picked.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it does.
        def self.cursor_on?(window)
          window.cursor_rect.width > 0 && window.cursor_rect.height > 0
        end

        # Tells whether a window draws something or shows its cursor, so a part that draws it shows
        # more than an empty room.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it does.
        def self.draws?(window)
          (window.respond_to?(:cursor_rect) && cursor_on?(window)) || GameDrawing.draws?(window)
        end

        # Watches a window, so a render that read it renders again once it changes.
        #
        # @param window [Window_Base, nil] The window.
        # @param drawing [Boolean] Whether the render also reads what the window drew.
        # @return [Array<Array>] The serials the render reads, empty for no window.
        def self.reads(window, drawing = true)
          return [] unless window.is_a?(::Window_Base) && !window.disposed?

          id = window.object_id
          @watched[id] ||= Watched.new(state(window, []), GameDrawing.drawn_count(window), GameDrawing.moving_step(window))
          drawing ? [[SERIAL, id], [DRAWINGS, id]] : [[SERIAL, id]]
        end

        # Watches a window and notes it as read by the render that runs.
        #
        # @param window [Window_Base] The window.
        # @param drawing [Boolean] Whether the render also reads what the window drew.
        def self.read(window, drawing = true)
          reads(window, drawing).each { |name, id| Serials.read(name, id) }
        end

        # Tells the serials the render of a contents part reads.
        #
        # @param params [Hash] The part's params.
        # @return [Array<Array>] The serials, of each window it follows.
        def self.contents_reads(params)
          drawing = DRAWN_PARAMS.any? { |name| params[name] }
          followed(params).map { |window| reads(window, drawing) }.flatten(1).uniq
        end

        # Stops watching a window the game left undisposed, which no render reads any more.
        #
        # @param window [Window_Base] The window.
        def self.forget(window)
          @watched.delete(window.object_id)
        end

        # Tells whether no window is watched or drawn by a part, so a frame has nothing to follow.
        #
        # @return [Boolean] Whether none is.
        def self.idle?
          @watched.empty? && @panes.empty?
        end

        # Bumps the serials of each watched window that changed or drew since the frame before, and
        # lets go of the windows freed or collected and of those whose part is gone. Called every frame
        # of the UI layer; it makes no object while nothing changes.
        def self.follow
          return if @watched.empty? && @panes.empty?

          @watched.each_key do |id|
            window = UI.living(id, ::Window_Base)
            next @watched.delete(id) if window.nil? || window.disposed?

            kept = @watched[id]
            next if kept.state[0] == AWAY && !shown?(window)

            Serials.bump_id(SERIAL, id) if changed?(window, kept.state)
            follow_drawing(window, kept) unless kept.state[0] == AWAY
          end
          @panes.each_key { |window| release(window) if window.disposed? || @panes[window].gone }
        end

        # Has the contents part that follows a window draw it again once the window drew or what moves
        # by itself in it took a step, and bumps the serial of its drawings once it drew.
        #
        # @remarks A step bumps no serial, which would render the whole component on every frame of a
        #   message being typed.
        # @param window [Window_Base] The window.
        # @param kept [Watched] What was read of it last.
        def self.follow_drawing(window, kept)
          drawn = GameDrawing.drawn_count(window)
          step = GameDrawing.moving_step(window)
          return if drawn == kept.drawn && step == kept.step

          Serials.bump_id(DRAWINGS, window.object_id) unless drawn == kept.drawn
          kept.drawn = drawn
          kept.step = step
          pane = pane_of(window)
          pane.redraw if pane.is_a?(GameContents)
        end
        private_class_method :follow_drawing

        # Has a part follow its game windows: they draw nothing while the part is there.
        #
        # @param part [Layer::Part] The part.
        def self.place(part)
          GameMouse.follow_press(part)
          windows = followed(part.node.params)
          @panes.keys.each { |old| release(old) if @panes[old].equal?(part) && !windows.any? { |each| each.equal?(old) } }
          windows.each do |window|
            next if @panes[window].equal?(part) || drawn_by_other?(window, part)

            @panes[window] = part
            GameDrawing.followed(window) if part.node.type == :contents
            GameWindows::Hidden.install(window.class)
            GameWindows::Hidden.follow(window, :followed, true)
            if part.node.params[:game_windows]
              @listed[window] = true
              GameMouse.follow_list(window.class)
            end
            log_once([:follows, window.class, part.node.type], "a #{part.node.type} draws #{window.class} of #{::SceneManager.scene.class}")
          end
        end

        # Tells whether a part other than this one follows a window by game_window: while this one
        # draws it only among the windows its own window holds (inner:), which loses to it.
        #
        # @remarks A part that follows the window by game_window: too takes it over, as the part made
        #   in another's place, such as a box that comes to lie over the others: the part it replaces
        #   goes only after it is made and would else show the game's window again as it goes.
        # @param window [Window_Base] The window.
        # @param part [Layer::Part] This part.
        # @return [Boolean] Whether one does.
        def self.drawn_by_other?(window, part)
          !@panes[window].equal?(part) && !part.node.params[:game_window].equal?(window) && followed_by_name?(window)
        end

        # Tells whether a part follows a window by game_window:.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether one does.
        def self.followed_by_name?(window)
          part = @panes[window]
          part && !part.gone && part.node.params[:game_window].equal?(window) ? true : false
        end

        # Finds the game window a part of a root follows by game_window:, such as the commands a
        # window joined to that root shares one cursor with.
        #
        # @param root [Component] The root.
        # @return [Window_Base, nil] The window, the first such part's; nil for none.
        def self.window_in(root)
          @panes.each do |window, part|
            next if part.gone || window.disposed? || !part.node.params[:game_window].equal?(window)
            return window if part.engine && part.engine.root.equal?(root)
          end
          nil
        end

        # Tells the box: of the hud whose part follows a window, which decides how the hud moves the
        # window into the framework's screen, see Placement.shift_in_screen.
        #
        # @param window [Window_Base] The window.
        # @return [Symbol, nil] The box:, nil for none or a window no part follows.
        def self.view_box(window)
          part = @panes[window]
          part = part.parent while part && part.parent.is_a?(Layer::Part) && part.parent.node.type != :hud
          hud = part && part.parent
          hud.is_a?(Layer::Part) ? hud.node.params[:box] : nil
        end

        # Tells the engine part that follows a window.
        #
        # @param window [Window_Base] The window.
        # @return [Component, nil] The part, nil for a window no part follows.
        def self.pane_of(window)
          part = @panes[window]
          part && !part.gone ? part.engine : nil
        end

        # Tells whether a part with press: follows a window, which then takes the pointer by the game's
        # mouse rules too, also a window the mouse leaves alone otherwise, such as the message's number.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether one does.
        def self.pressed?(window)
          part = @panes[window]
          part && !part.gone && part.node.params[:press].is_a?(Hash) ? true : false
        end

        # Tells the windows whose drawing the framework draws again: those contents parts follow, and
        # those these keep that no part follows yet.
        #
        # @remarks A part follows a window its own window keeps only once that shows, and the game's
        #   question box draws its question and its Yes and No before it shows them.
        # @return [Array<Window_Base>] The windows.
        def self.drawn_windows
          followed = @panes.keys.select { |window| !@panes[window].gone && @panes[window].node.type == :contents }
          followed | followed.map { |window| window.disposed? ? [] : kept_by(window).reject { |each| @panes.key?(each) } }.flatten
        end

        # Tells whether a point lies on the part that follows a window.
        #
        # @param window [Window_Base] The window.
        # @param position [Array<Integer>] The point, in the pixels of the code that asks.
        # @return [Boolean, nil] Whether it does; nil for a window no part follows.
        def self.inside?(window, position)
          pane = pane_of(window)
          pane ? on_part?(pane, position) : nil
        end

        # Tells whether a point lies on an engine part.
        #
        # @param pane [Component] The part.
        # @param position [Array<Integer>] The point, in the pixels of the code that asks.
        # @return [Boolean] Whether it does.
        def self.on_part?(pane, position)
          rect = pane.rect
          from = Screen::Layer.space_share
          x = Screen::Layer.between(position[0], from, Screen::Layer.share)
          y = Screen::Layer.between(position[1], from, Screen::Layer.share)
          rect && x >= rect.x && y >= rect.y && x < rect.x + rect.width && y < rect.y + rect.height ? true : false
        end

        # Finds the row under a point on the part that follows a window.
        #
        # @param window [Window_Base] The window.
        # @param x [Integer] The point's left, in the pixels of the code that asks.
        # @param y [Integer] Its top.
        # @return [Integer, nil] The row, nil for none.
        def self.index_at(window, x, y)
          pane = pane_of(window)
          x, y = framework_point(x, y)
          return pane.row_at_point(x, y, window) if pane.is_a?(GameContents)

          pane.respond_to?(:row_at_point) ? pane.row_at_point(x, y) : nil
        end

        # Finds the row of a game list whose value's arrows lie under a point on the part that draws
        # the list with steps:, and which way they step its value.
        #
        # @param window [Window_Selectable] The list.
        # @param x [Integer] The point's left, in the pixels of the code that asks.
        # @param y [Integer] Its top.
        # @return [Array<Integer>, nil] The row and -1 or 1, nil for none.
        def self.step_at(window, x, y)
          pane = pane_of(window)
          pane.is_a?(GameContents) ? pane.step_at_point(*framework_point(x, y)) : nil
        end

        # Finds the window of a list of windows under a point on the part that draws it.
        #
        # @param pane [GameContents] The part.
        # @param position [Array<Integer>] The point, in the pixels of the code that asks.
        # @return [Window_Base, nil] The window, nil for none.
        def self.window_at(pane, position)
          pane.window_at_point(*framework_point(position[0], position[1]))
        end

        # Turns a point from the pixels of the code that asks, such as a game screen's, into the
        # framework's, which its parts lie in.
        #
        # @remarks A game screen keeps the share it opened at, so after a change of the UI Size its
        #   pixels differ from the parts' until it closes.
        # @param x [Integer] The point's left.
        # @param y [Integer] Its top.
        # @return [Array<Integer>] The point in the framework's pixels.
        def self.framework_point(x, y)
          from = Screen::Layer.space_share
          to = Screen::Layer.share
          from == to ? [x, y] : [Screen::Layer.between(x, from, to), Screen::Layer.between(y, from, to)]
        end

        # Tells whether a value is a game window that is still there.
        #
        # @param window [Object] The value.
        # @return [Boolean] Whether it is.
        def self.live?(window)
          window.is_a?(::Window_Base) && !window.disposed?
        end

        # Tells whether the game would show a window: visible, its viewport too, open and its contents
        # not faded out.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it would.
        def self.shown?(window)
          !window.disposed? && window.visible && viewport_shown?(window) && window.openness > 0 &&
            (!window.respond_to?(:contents_opacity) || window.contents_opacity > 0) ? true : false
        end

        # Tells whether the viewport a window lies in shows, such as the battle's band, which the game
        # hides while a turn runs; true for a window in none.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it does.
        def self.viewport_shown?(window)
          viewport = window.viewport
          viewport.nil? || UI.freed?(viewport) || viewport.visible ? true : false
        end

        # Gives a list that follows a game window its items: the window's commands, else its items
        # (@data), else one per row; and rows as the game draws them unless the list gives row:.
        #
        # @param params [Hash] The list's params.
        # @return [Hash] The params.
        def self.list_params(params)
          window = params[:game_window]
          return params unless window.is_a?(::Window_Base) && !window.disposed?

          items = Array(params[:items]).empty? ? items_of(window) : params[:items]
          params.merge(:items => items, :row => params[:row] || lambda { |item| row_of(window, item) })
        end

        # Gives the rows of a list that follows a game window the looks UI.patch gives the window's
        # rows.
        #
        # @param window [Window_Base] The window.
        # @param rows [Array] The list's rows.
        # @return [Array] The rows.
        def self.with_looks(window, rows)
          return rows if GameWindows.command_window?(window)

          looks = GameWindows.row_looks(window)
          return rows if looks.empty?

          rows.each_with_index.map do |row, index|
            look = looks[index]
            next row unless look

            row = { :text => row.to_s } unless row.is_a?(Hash)
            row.merge(:text => look[:name] ? look[:name].to_s : row[:text], :color => look[:name_color] || row[:color],
                      :disabled => look[:grey] ? true : row[:disabled], :line_above => look[:line_above])
          end
        end

        # Adds what a part that follows a game window takes from it: hidden while the window would
        # not show or is not there, never taking the keys or the pointer, which go to the window; a
        # list also its cursor, lit while the window is active and none while the window waits
        # without one, and its scroll.
        #
        # @param options [Hash] The part's engine options.
        # @param params [Hash] Its params.
        # @return [Hash] The options.
        def self.pane_options(options, params)
          window = params[:game_window]
          return options.merge(:visible => false) unless window.is_a?(::Window_Base) && !window.disposed?

          options = options.merge(:inert => true)
          options[:visible] = false unless shown?(window)
          return options unless options.key?(:rows) && window.respond_to?(:index)

          index = window.active || cursor_on?(window) ? window.index : -1
          options.merge(:index => index, :lit => window.cursor_all ? :all : (window.active ? true : false), :top_row => top_in_sight(window, params))
        end

        # Tells how many lines of rows the part that draws a game list shows: as many as its
        # rows_shown: says, else the window's.
        #
        # @param window [Window_Selectable] The window.
        # @return [Integer] The lines.
        def self.rows_shown(window)
          part = @panes[window]
          shown = part && !part.gone && part.node.type == :list ? part.node.params[:rows_shown] : nil
          shown.is_a?(Integer) && shown > 0 ? shown : window.page_row_max
        end

        # Tells whether a game list greys a row, as a list that follows the window draws it.
        #
        # @param window [Window_Selectable] The window.
        # @param index [Integer] The row.
        # @return [Boolean] Whether it does.
        def self.greyed?(window, index)
          row_of(window, items_of(window)[index])[:disabled] ? true : false
        end

        # Tells the first row a list that follows a game window shows: the window's, moved so the
        # cursor stays in sight where the list shows fewer rows or columns than the window has, unless
        # the wheel scrolled the cursor out of sight.
        #
        # @param window [Window_Selectable] The window.
        # @param params [Hash] The list's params: :rows_shown and :columns.
        # @return [Integer] The row.
        def self.top_in_sight(window, params)
          top = window.top_row
          shown = params[:rows_shown]
          return top unless shown.is_a?(Integer) && shown > 0 && window.index >= 0
          return top if GameMouse.scrolled_away?(window)

          row = window.index / [params[:columns].to_i, 1].max
          return row if row < top

          row >= top + shown ? row - shown + 1 : top
        end

        # Tells the tabs of a bar that follows a game window: one per command of a command window,
        # with the icon and badge a patch gave it, else one per name its patch's tabs: answers.
        #
        # @param params [Hash] The tabs' params.
        # @return [Array<Array>, nil] Each tab's markup name and values, nil for tabs that follow none.
        def self.tabs_of(params)
          window = params[:game_window]
          return nil unless window.is_a?(::Window_Base) && !window.disposed?
          return named_tabs(window) unless GameWindows.command_window?(window)

          window.instance_variable_get(:@list).each_with_index.map do |entry, index|
            look = GameWindows.command_look(window, entry[:symbol]) || {}
            [:tab, [GameWindows.shown_name(entry), look.merge(:key => index, :disabled => !GameWindows.command_enabled?(entry))]]
          end
        end

        # Tells the tabs of a window that is no command window by the names its patch's tabs:
        # answers.
        #
        # @param window [Window_Base] The window.
        # @return [Array<Array>, nil] Each tab's markup name and values, nil for a window without
        #   tabs:.
        def self.named_tabs(window)
          names = GameWindows.sets(window)[:tabs]
          return nil unless names

          names = names.is_a?(Proc) ? names.call(window) : window.send(names)
          Array(names).each_with_index.map { |name, index| [:tab, [name.to_s, { :key => index }]] }
        end
        private_class_method :named_tabs

        # Adds what tabs that follow a game window take from it: what every part that follows one
        # takes, and their picked tab lit while the window is active.
        #
        # @param options [Hash] The tabs' engine options.
        # @param params [Hash] Their params.
        # @return [Hash] The options.
        def self.tabs_options(options, params)
          window = params[:game_window]
          options = pane_options(options, params)
          options[:lit] = window.is_a?(::Window_Base) && !window.disposed? && window.active ? true : false
          options
        end

        # Picks the tab of the command a followed game window's cursor is on.
        #
        # @param part [Layer::Part] The tabs' part.
        def self.follow_tabs(part)
          window = part.node.params[:game_window]
          return unless window.is_a?(::Window_Base) && !window.disposed? && window.index >= 0

          part.engine.index = window.index unless part.engine.index == window.index
        end

        # Tells the text of a game window that shows one, such as a help window.
        #
        # @param window [Window_Base, nil] The window.
        # @return [String] The text, empty for none.
        def self.text_of(window)
          window.is_a?(::Window_Base) && !window.disposed? ? window.instance_variable_get(:@text).to_s : ""
        end

        # Joins each line of a game window's text that the game broke inside a sentence onto the line
        # before it, so the wrap breaks it where it fits; a break after the end of a sentence, before
        # or after a line of keys and around an empty line stays.
        #
        # @remarks The game's texts break where its own window ends, which is mid-sentence in a wider pane.
        # @param text [String] The text.
        # @return [String] The text, its lines separated by "\n".
        def self.sentences(text)
          lines = text.to_s.split(/\r?\n/, -1)
          joined = [lines.shift.to_s]
          lines.each do |line|
            last = joined.last
            kept = last =~ SENTENCE_END || last =~ KEY_LINE || line =~ KEY_LINE || last.strip.empty? || line.strip.empty?
            kept ? joined << line : joined[-1] = "#{last.rstrip} #{line.lstrip}"
          end
          joined.join("\n")
        end

        # Tells whether a line names Left and Right as the keys that step a value, such as
        # "←/→ Select" under the help of a row of the game's Config.
        #
        # @param line [String] The line.
        # @return [Boolean] Whether it does.
        def self.step_line?(line)
          match = KEY_LINE.match(line.to_s)
          match && match[1] ? true : false
        end

        # Leaves out the lines of a text that name Left and Right as the keys that step a value, as
        # the value's arrows show it.
        #
        # @param text [String] The text, such as a row's help.
        # @return [String] The text, its lines separated as they were where it had such a line.
        def self.without_steps(text)
          text = text.to_s
          lines = text.split(/\r?\n/, -1)
          kept = lines.reject { |line| step_line?(line) }
          kept.size == lines.size ? text : kept.join(text.include?("\r\n") ? "\r\n" : "\n")
        end

        # Tells the text of a help window a text part shows: run on over the game's breaks inside a
        # sentence where asked, then without the lines that name Left and Right as the keys that
        # step a value while a list whose part shows its value arrows (contents steps:) has the
        # cursor, so the help of its rows does not tell those keys again.
        #
        # @remarks The line goes only after the join, since it is a break the join keeps, such as
        #   after the game's "Change settings for loss events" without a period.
        # @param window [Window_Base, nil] The help window.
        # @param lists [Array<Window_Base>, nil] The lists that show their value arrows.
        # @param joined [Boolean] Whether the lines run on over the breaks inside a sentence.
        # @return [String] The text, empty for none.
        def self.help_text(window, lists, joined)
          text = text_of(window)
          text = sentences(text) if joined
          stepping = Array(lists).any? { |list| list.is_a?(::Window_Base) && !list.disposed? && list.active }
          stepping ? without_steps(text) : text
        end

        # Tells the rows of a game list that step their value by Left and Right: those whose help
        # names those keys, such as the value rows of the game's Config, and the rows of values the
        # framework put among them (Options.steps?), found by the key the list answers for a row;
        # read again only once the list drew anew.
        #
        # @param window [Window_Selectable] The list.
        # @return [Hash{Integer => true}] The rows that step.
        def self.step_rows(window)
          seen = [window.object_id, GameDrawing.version(window), window.item_max]
          kept = @step_rows[window.class]
          return kept[1] if kept && kept[0] == seen

          keyed = window.respond_to?(:key)
          rows = {}
          (0...window.item_max).each do |index|
            own = keyed && Options.steps?(window.key(index))
            rows[index] = true if own || row_help(window, index).split(/\r?\n/).any? { |line| step_line?(line) }
          end
          log_once([:step_rows, window.class, rows.size], "#{rows.size} rows of #{window.class} show their value arrows, found by their ←/→ help line or as the framework's rows of values")
          @step_rows[window.class] = [seen, rows]
          rows
        end

        # Stands in for a game list's help window while row_help reads the help of a row.
        class HelpProbe
          # @return [String] The text the list set, empty for none.
          attr_reader :text

          # Makes it without a text.
          def initialize
            @text = ""
          end

          # Keeps a text, as Window_Help#set_text shows it.
          #
          # @param text [String] The text.
          def set_text(text)
            @text = text.to_s
          end

          # Keeps an item's description, as Window_Help#set_item shows it.
          #
          # @param item [RPG::BaseItem, nil] The item.
          def set_item(item)
            set_text(item ? item.description : "")
          end

          # Forgets the text, as Window_Help#clear does.
          def clear
            set_text("")
          end
        end

        # Tells the help a game list shows for a row, as its update_help sets it with the cursor on
        # the row, read into a HelpProbe while the list's own help window and cursor stay as they are.
        #
        # @param window [Window_Selectable] The list.
        # @param index [Integer] The row.
        # @return [String] The help, empty for none or where the list's update_help fails.
        def self.row_help(window, index)
          help = window.instance_variable_get(:@help_window)
          cursor = window.instance_variable_get(:@index)
          probe = HelpProbe.new
          window.instance_variable_set(:@help_window, probe)
          window.instance_variable_set(:@index, index)
          window.send(:update_help)
          probe.text
        rescue => e
          log_once([:row_help, window.class, e.class], "reading the help of a row of #{window.class} FAILED, so its rows show no value arrows: #{Logging.failure(e)}")
          ""
        ensure
          window.instance_variable_set(:@help_window, help)
          window.instance_variable_set(:@index, cursor)
        end
        private_class_method :row_help

        # Tells how many lines a help pane holds at least: those its game window holds, at most
        # HELP_LINES; a text that draws more lines makes the pane taller.
        #
        # @remarks The game makes every menu's and the battle's help 4 lines high for texts of one or
        #   two, so its room alone would leave two empty lines under most texts.
        # @param window [Window_Help] The help window.
        # @return [Integer] The lines, at least one.
        def self.help_lines(window)
          [window_lines(window), HELP_LINES].min
        end

        # Tells how many lines a help window holds.
        #
        # @param window [Window_Help] The help window.
        # @return [Integer] The lines, at least one.
        def self.window_lines(window)
          [(window.height - window.padding * 2) / window.line_height, 1].max
        end

        # Tells the params that size a part drawing a help window: at least its help_lines, and as
        # tall as the most lines it drew since its window opened, so the parts beside it stay put as
        # the help gets shorter again; where full, its help_lines alone, in which a longer text
        # scrolls by itself, so it never changes its size.
        #
        # @param window [Window_Help] The help window.
        # @param full [Boolean] Whether it keeps the room of its help_lines from the start.
        # @return [Hash] The params, :min_size and :steady, where full also :most_lines and :scroll.
        def self.help_size(window, full = false)
          lines = help_lines(window)
          size = { :min_size => [0, lines * window.line_height], :steady => true }
          full ? size.merge(:most_lines => lines, :scroll => :auto) : size
        end

        # Tells what of a window a part follows, so a change shows at the next frame.
        #
        # @param window [Window_Base] The window.
        # @return [Array] The values.
        def self.signature(window)
          state(window, []) << GameDrawing.drawn_count(window)
        end

        # Tells whether what a part follows of a watched window changed since the frame before, and
        # keeps it.
        #
        # @param window [Window_Base] The window.
        # @param kept [Array] What was kept of it, overwritten where it changed.
        # @return [Boolean] Whether it changed.
        def self.changed?(window, kept)
          now = state(window, @scratch)
          return false if same?(now, kept)

          kept.replace(now)
          true
        end
        private_class_method :changed?

        # Tells whether two lists hold equal values, one by one.
        #
        # @remarks Array#== makes an object per call in newer Rubies, which every frame would add up.
        # @param one [Array] A list.
        # @param other [Array] The other.
        # @return [Boolean] Whether they do.
        def self.same?(one, other)
          return false unless one.size == other.size

          one.each_index { |index| return false unless one[index] == other[index] }
          true
        end
        private_class_method :same?

        # Writes what a part follows of a window into a list, in place of what it held: AWAY alone
        # while it does not show, or lies out of sight in a list a scene arranges itself; else its text
        # and rows, its size and place, whether it is active, whether it draws its frame, its scroll
        # and whether it shows its arrows, the size of its viewport, its cursor's box and, for a list,
        # its cursor, scroll and rows.
        #
        # @param window [Window_Base] The window.
        # @param values [Array] The list.
        # @return [Array] The list.
        def self.state(window, values)
          values.clear
          return values << AWAY unless @listed[window] ? in_sight?(window) : shown?(window)

          contents = GameDrawing.contents_off?(window) ? nil : window.contents
          values << window.instance_variable_get(:@text) << window.instance_variable_get(:@list).object_id <<
            window.instance_variable_get(:@data).object_id << (contents ? Pictures.id_of(contents) : nil) << window.width << window.height <<
            screen_left(window) << screen_top(window) << window.active << window.opacity << window.ox << window.oy << window.arrows_visible
          viewport = window.viewport
          values << viewport.rect.width << viewport.rect.height if viewport && !UI.freed?(viewport)
          if window.respond_to?(:cursor_rect)
            cursor = window.cursor_rect
            values << cursor.x << cursor.y << cursor.width << cursor.height
          end
          return values unless window.respond_to?(:index) && window.respond_to?(:top_row)

          values << window.index << window.top_row << window.cursor_all << window.item_max
        end
        private_class_method :state

        # Finds a window of a scene by its class name: one the scene keeps, else one that a window of
        # the scene keeps, such as the Items Consumed box of the skill list.
        #
        # @param scene [Scene_Base] The scene.
        # @param name [String] The class name.
        # @return [Window_Base, nil] The window, nil for none.
        def self.held_window(scene, name)
          found = Placement.game_window(name)
          return found if found

          klass = GameWindows.class_named(name)
          scene.instance_variables.each do |ivar|
            holder = scene.instance_variable_get(ivar)
            next unless holder.is_a?(::Window_Base) && !holder.disposed?

            holder.instance_variables.each do |inner|
              window = holder.instance_variable_get(inner)
              return window if window.is_a?(::Window_Base) && !window.equal?(holder) && (klass ? window.is_a?(klass) : window.class.name == name)
            end
          end
          nil
        end
        private_class_method :held_window

        # Lets a window draw again once no part follows it.
        #
        # @param window [Window_Base] The window.
        def self.release(window)
          @panes.delete(window)
          @listed.delete(window)
          GameWindows::Hidden.follow(window, :followed, false) unless window.disposed?
        end
        private_class_method :release

        # Lists the items of a game window: its commands, its items, else its rows' places.
        #
        # @param window [Window_Base] The window.
        # @return [Array] The items.
        def self.items_of(window)
          list = window.instance_variable_get(:@list)
          return list if list.is_a?(Array)

          data = window.instance_variable_get(:@data)
          data.is_a?(Array) ? data : Array.new(window.respond_to?(:item_max) ? window.item_max : 0) { |index| index }
        end
        private_class_method :items_of

        # Tells the row of an item of a game window as the game draws it: a command's name, greyed
        # while disabled, with the icon, color and badge a patch gave it; an item or a skill greyed
        # where the window does not take it, an item of an item list with how many the bag holds.
        #
        # @param window [Window_Base] The window.
        # @param item [Object] The item.
        # @return [Hash] The row.
        def self.row_of(window, item)
          return { :text => "" } if item.nil? || item.is_a?(Integer)
          unless item.is_a?(Hash) && item.key?(:symbol)
            return { :item => item, :disabled => window.respond_to?(:enable?) && !window.enable?(item) ? true : nil,
                     :count => window.respond_to?(:draw_item_number) ? true : nil }
          end

          look = GameWindows.command_look(window, item[:symbol]) || {}
          row = { :text => GameWindows.shown_name(item), :disabled => !GameWindows.command_enabled?(item) || item[:grey] ? true : nil,
                  :color => item[:name_color], :line_above => item[:line_above], :icon => look[:icon] }
          row.update(:badge => look[:badge], :badge_color => look[:badge_color]) if look.key?(:badge)
          row
        end
        private_class_method :row_of
      end

      # The automatic screen frame of a menu scene of the game (SceneViews): one window with the
      # row's title and the game's key help at its foot, its parts the windows the scene shows, each
      # drawn as the game draws it, a help as high as its lines (GamePanes.help_size), laid out by
      # their places on the game's 640x480 screen (stack game:), a window over the others in a frame
      # above them; the window keeps its tallest height while the same windows show and takes it
      # back as they show again. A call of
      # UI.redraw_scene without a component tunes it: its title, its id, its declared size, the key help over the parts' corner (keys: :over) or from a window, a window
      # at the key help's left (foot:), windows that show alone or in another's place, and a
      # window's trim, width, room or rows.
      class ScreenFrame < UI::Component
        # The pixels two windows may overlap and still lie side by side, as GameCut.Slack in C#.
        SLACK = 24

        # The id under the serial of the game's windows that a window made or disposed in the scene
        # bumps, so the frame looks at the scene's windows anew.
        WINDOWS = :frame

        # One window or list of windows of the scene: its variable's name, the window or the windows,
        # its place on the game's screen [x, y, width, height], whether it lies over the others,
        # whether it draws the windows it keeps inside it and whether the frame leaves it out.
        Pane = Struct.new(:name, :window, :place, :over, :inner, :hidden)

        # The last parts of the class names of the game's command windows that draw their own rows,
        # which a contents part draws as the game does in place of a list or tabs of their names.
        @own_rows = []

        # Whether each window class draws its own rows, by the class.
        @own = {}

        # The game's scene.
        param :scene

        # The call's options that tune the frame.
        param(:row) { {} }

        # Adds game command window classes that draw their own rows, by the last part of their names.
        #
        # @param names [Array<String>] Such as "Window_ShopCommand".
        def self.own_rows(names)
          @own_rows.concat(names)
          @own.clear
        end

        # Tells the part that draws a game window: a help window's text, a horizontal command window's
        # tabs, and those of a window whose patch names its tabs:, a command window's list, else what
        # it draws, also for a command window that draws its own rows.
        #
        # @param window [Window_Base] The window.
        # @return [Symbol] :text, :tabs, :list or :contents.
        def self.part(window)
          return :tabs if GameWindows.sets(window)[:tabs]

          klass = window.class
          @own[klass] = klass.ancestors.any? { |each| @own_rows.include?(each.name.to_s.split("::").last) } if @own[klass].nil?
          return :contents if @own[klass]
          return :text if defined?(::Window_Help) && window.is_a?(::Window_Help)
          return :tabs if defined?(::Window_HorzCommand) && window.is_a?(::Window_HorzCommand)

          defined?(::Window_Command) && window.is_a?(::Window_Command) ? :list : :contents
        end

        # Finds the scene's windows the frame draws, each a pane in its place: a list of windows of
        # one class, such as the save files, also where the scene keeps each of them in a variable of
        # its own too, as the Gem screens' sockets; the other windows the scene keeps; and those a
        # window keeps outside itself, such as the Items Consumed box of the skill list; the over ones
        # last, so they lie above the others.
        #
        # @param scene [Scene_Base] The scene.
        # @param row [Hash] The call's options.
        # @return [Array<Pane>] The panes.
        def self.panes(scene, row)
          seen = {}
          [row[:keys], row[:foot]].each { |name| seen[scene.instance_variable_get(:"@#{name}")] = true if name.is_a?(Symbol) }
          values = scene.instance_variables.map { |ivar| [ivar.to_s.sub(/\A@/, "").to_sym, scene.instance_variable_get(ivar)] }
          lists = []
          values.each do |name, value|
            windows = list_of(value, seen)
            next unless windows

            windows.each { |each| seen[each] = watch(each) }
            lists << Pane.new(name, windows)
          end
          panes = []
          values.each do |name, value|
            next if value.is_a?(Array) || !drawn?(value) || seen[value]

            seen[value] = watch(value)
            panes << Pane.new(name, value)
          end
          panes.dup.each { |pane| kept(pane, panes, seen) }
          panes.concat(lists)
          middle = Array(row[:middle])
          panes.each do |pane|
            place = place_of(pane.window, room_height(row, pane.name))
            pane.place = middle.include?(pane.name) ? in_middle(place) : place
          end
          lay(panes, row)
          panes.reject { |pane| pane.over } + panes.select { |pane| pane.over }
        end

        # Tells the windows of a list a scene keeps that the frame draws as one pane: those of a list
        # of windows of one class it draws and no other pane holds.
        #
        # @param value [Object] The value of a variable of the scene.
        # @param seen [Hash] The windows with panes.
        # @return [Array<Window_Base>, nil] The windows, nil for a value that is no such list.
        def self.list_of(value, seen)
          windows = value.is_a?(Array) ? value.select { |each| drawn?(each) && !seen[each] } : []
          windows.empty? || windows.any? { |each| !each.class.equal?(windows[0].class) } ? nil : windows
        end
        private_class_method :list_of

        # Tells whether the frame draws a window: the game's own, a plain Window_Base too, such as the
        # empty frame the Shop shows under its commands, live, neither drawn by a mod's component now
        # nor left to the game by a patch.
        #
        # @param window [Object] The value.
        # @return [Boolean] Whether it does.
        def self.drawn?(window)
          GamePanes.live?(window) && (window.class.equal?(::Window_Base) || ReplacedWindows.game_class?(window.class)) &&
            !ReplacedWindows.drawing?(window) && GameWindows.sets(window)[:draw] != :game
        end

        # Watches a window, so the frame renders again once it changes.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] True.
        def self.watch(window)
          GamePanes.read(window)
          true
        end

        # Notes the windows a window keeps: those inside it without a frame draw in its pane, the
        # others, which the scene does not keep itself, get panes of their own.
        #
        # @remarks Only a window inside that shows makes the pane inner, which costs it its width, so
        #   the skill list's hidden Items Consumed box does not widen the list.
        # @param pane [Pane] The window's pane.
        # @param panes [Array<Pane>] The panes, added to.
        # @param seen [Hash] The windows with panes, added to.
        def self.kept(pane, panes, seen)
          holder = pane.window
          inside = GamePanes.held(holder)
          pane.inner = inside.any? { |each| !seen[each] && GamePanes.shown?(each) }
          holder.instance_variables.each do |ivar|
            window = holder.instance_variable_get(ivar)
            next if !drawn?(window) || seen[window] || inside.any? { |each| each.equal?(window) }

            seen[window] = watch(window)
            panes << Pane.new(:"#{pane.name}_#{ivar.to_s.sub(/\A@/, '')}", window)
          end
        end
        private_class_method :kept

        # Tells where a window or the windows of a list in sight lie on the game's screen, at the place
        # and the size the game gave them, not the ones their parts sized them to, as high as the
        # room the call keeps for them where that is higher, no further down than the game's screen.
        #
        # @remarks A window sized wider for its part, such as Reinforcement's gear, would else
        #   overlap the window beside it and lie over it at the next render; Warp's places, which the
        #   game shrinks to one row for a world of one place, would else lie under its question.
        # @param window [Window_Base, Array<Window_Base>] The window or the list.
        # @param room [Integer, nil] The height the call keeps for its inside, nil for none.
        # @return [Array<Integer>] [x, y, width, height].
        def self.place_of(window, room)
          windows = Array(window).select { |each| GamePanes.in_sight?(each) }
          windows = Array(window).first(1) if windows.empty?
          places = windows.map { |each| GameDrawing.game_place(each) + GameDrawing.game_size(each) }
          left = places.map { |place| place[0] }.min
          top = places.map { |place| place[1] }.min
          right = places.map { |place| place[0] + place[2] }.max
          bottom = places.map { |place| place[1] + place[3] }.max
          height = room ? [bottom - top, [GameDrawing.outer_height(windows[0], room), Screen::LOGICAL_HEIGHT - top].min].max : bottom - top
          [left, top, right - left, height]
        end
        private_class_method :place_of

        # Tells the place of a box as large as another place in the middle of the game's screen.
        #
        # @param place [Array<Integer>] The place [x, y, width, height].
        # @return [Array<Integer>] [x, y, width, height].
        def self.in_middle(place)
          width, height = place[2], place[3]
          [(Screen::LOGICAL_WIDTH - width) / 2, (Screen::LOGICAL_HEIGHT - height) / 2, width, height]
        end
        private_class_method :in_middle

        # Tells the room the call keeps for the inside of a window, height: of its name.
        #
        # @param row [Hash] The call's options.
        # @param name [Symbol] The name of the scene's variable that keeps the window.
        # @return [Integer, nil] The height, nil for none.
        def self.room_height(row, name)
          (row[:height] || {})[name]
        end

        # Decides which panes show and which lie over the others: a window the game shows that draws
        # something or has a cursor, that keeps its room beside one, or that room: names; while a
        # window instead: names shows, it takes the place of the first window it names and those it
        # names hide; while a window alone: names shows, only it and the windows the game opened over
        # it; a shown window the game opened over another lies over the others.
        #
        # @param panes [Array<Pane>] The panes.
        # @param row [Hash] The call's options.
        def self.lay(panes, row)
          drawing = panes.select { |pane| shows?(pane) }
          shown = panes.select { |pane| drawing.any? { |each| each.equal?(pane) } || room_beside?(pane, drawing) || kept_room?(pane, row) }
          (row[:instead] || {}).each do |taker, given|
            took = shown.find { |pane| pane.name == taker }
            place = took && panes.find { |pane| pane.name == Array(given).first }
            took.place = place.place if place
            shown.reject! { |pane| Array(given).include?(pane.name) } if took
          end
          alone = shown.select { |pane| Array(row[:alone]).include?(pane.name) }
          shown = shown.select { |pane| alone.include?(pane) || alone.any? { |each| opened_over?(panes, pane, each) } } unless alone.empty?
          shown.each { |pane| pane.over = shown.any? { |other| opened_over?(panes, pane, other) } }
          panes.each { |pane| pane.hidden = !shown.any? { |each| each.equal?(pane) } }
        end
        private_class_method :lay

        # Tells whether the game shows a pane's window and it draws something or has a cursor, a help
        # while it has a text; a list of windows while one of them in sight does.
        #
        # @param pane [Pane] The pane.
        # @return [Boolean] Whether it does.
        def self.shows?(pane)
          window = pane.window
          return window.any? { |each| GamePanes.in_sight?(each) && GamePanes.draws?(each) } if window.is_a?(Array)
          return false unless GamePanes.shown?(window)

          case part(window)
          when :contents then pane.inner || GamePanes.draws?(window)
          when :text then !GamePanes.text_of(window).strip.empty?
          else true
          end
        end
        private_class_method :shows?

        # Tells whether a pane whose window the game shows but which draws nothing keeps its room: it
        # lies beside a pane that draws and on none, so that one stays where the game puts it, as the
        # gems of Gem Equip right of the sockets of no gear yet; an empty help hides still.
        #
        # @param pane [Pane] The pane.
        # @param drawing [Array<Pane>] The panes that draw.
        # @return [Boolean] Whether it does.
        def self.room_beside?(pane, drawing)
          return false if pane.window.is_a?(Array) || !GamePanes.shown?(pane.window) || part(pane.window) != :contents

          crossings = drawing.map { |other| crossing(pane, other) }
          crossings.none? { |across, down| across > SLACK && down > SLACK } && crossings.any? { |across, down| across <= SLACK && down > SLACK }
        end
        private_class_method :room_beside?

        # Tells whether a pane keeps its room while its window draws nothing, as the call's room: asks
        # while the game shows the window.
        #
        # @param pane [Pane] The pane.
        # @param row [Hash] The call's options.
        # @return [Boolean] Whether it does.
        def self.kept_room?(pane, row)
          Array(row[:room]).include?(pane.name) && !pane.window.is_a?(Array) && GamePanes.shown?(pane.window)
        end
        private_class_method :kept_room?

        # Tells whether two panes overlap by more than SLACK both ways.
        #
        # @param pane [Pane] The pane.
        # @param other [Pane] The other.
        # @return [Boolean] Whether they do.
        def self.overlap?(pane, other)
          across, down = crossing(pane, other)
          !pane.equal?(other) && across > SLACK && down > SLACK
        end
        private_class_method :overlap?

        # Tells how far the parts of two panes the game shows overlap across and down, less than 0
        # where they lie apart.
        #
        # @param pane [Pane] The pane.
        # @param other [Pane] The other.
        # @return [Array<Integer>] The pixels across and down.
        def self.crossing(pane, other)
          one = sight(pane)
          two = sight(other)
          [[one[0] + one[2], two[0] + two[2]].min - [one[0], two[0]].max, [one[1] + one[3], two[1] + two[3]].min - [one[1], two[1]].max]
        end
        private_class_method :crossing

        # Tells the part of a pane's place the game shows: what of it lies inside its window's
        # viewport.
        #
        # @remarks Item and Skill narrow the viewport of their windows to the room beside the target
        #   list, so those windows lie beside it, not over it.
        # @param pane [Pane] The pane.
        # @return [Array<Integer>] [x, y, width, height], the width and height no less than 0.
        def self.sight(pane)
          place = pane.place
          viewport = pane.window.is_a?(Array) ? nil : pane.window.viewport
          return place if viewport.nil? || UI.freed?(viewport)

          rect = viewport.rect
          left = [place[0], rect.x].max
          top = [place[1], rect.y].max
          [left, top, [[place[0] + place[2], rect.x + rect.width].min - left, 0].max, [[place[1] + place[3], rect.y + rect.height].min - top, 0].max]
        end
        private_class_method :sight

        # Tells whether the game opened a pane over another: they overlap and it lies higher, as a
        # question over a list; or both lie as high and it is the smaller and came later, not a row
        # of commands the game lays over a list's top before it.
        #
        # @remarks A box larger than each window under it, such as "Who will equip this?" over the
        #   Shop's amount and status, else lay among them, without its frame.
        # @param panes [Array<Pane>] The panes, in the order the scene made them.
        # @param pane [Pane] The pane.
        # @param other [Pane] The other.
        # @return [Boolean] Whether it did.
        def self.opened_over?(panes, pane, other)
          return false unless overlap?(pane, other)

          higher?(pane, other) || (!higher?(other, pane) && smaller_later?(panes, pane, other))
        end
        private_class_method :opened_over?

        # Tells whether a pane is the smaller of two and came later.
        #
        # @param panes [Array<Pane>] The panes, in the order the scene made them.
        # @param pane [Pane] The pane.
        # @param other [Pane] The other.
        # @return [Boolean] Whether it is.
        def self.smaller_later?(panes, pane, other)
          pane.place[2] * pane.place[3] < other.place[2] * other.place[3] &&
            panes.index { |each| each.equal?(pane) } > panes.index { |each| each.equal?(other) }
        end
        private_class_method :smaller_later?

        # Tells whether the game draws a pane's window at a higher z than another's.
        #
        # @param pane [Pane] The pane.
        # @param other [Pane] The other.
        # @return [Boolean] Whether it does.
        def self.higher?(pane, other)
          Array(pane.window).first.z > Array(other.window).first.z
        end
        private_class_method :higher?

        # Tells the id of the frame of a scene no call gives one.
        #
        # @param klass [Class] The scene's class.
        # @return [Symbol] Such as :mf_scene_equip.
        def self.id_of(klass)
          WindowView.id_of(klass)
        end

        # Describes the window, which keeps its tallest height while the same windows show and takes
        # it back as they show again.
        def render
          Serials.read(GamePanes::SERIAL, WINDOWS)
          tune = row
          panes = ScreenFrame.panes(scene, tune)
          id = (tune[:id] || ScreenFrame.id_of(scene.class)).to_sym
          base = id.to_s.sub(/_screen\z/, "")
          kept = follow_windows(panes, id)
          options = { :id => id, :steady => true }
          options[:min_size] = [0, kept] if kept
          options.update(:beside => tune[:over], :side => :over) if tune[:over]
          window frame_title(tune), options do
            if tune[:keys] == :over
              stack layered: true, justify: :end, spacing: 0 do
                arrangement(panes, tune)
                key_help game: true, id: :"#{base}_keys", visible: !GameWindows::KeyHelp.game_entries.empty?
              end
            else
              arrangement(panes, tune)
              foot(tune, base)
            end
          end
        end

        private

        # Lets the window take the height of the windows that show once others show than at the
        # render before, such as an ability's details in place of the lists or the target list
        # alone, while a box opening over them or a key help the game hides changes nothing; the
        # height it had while windows showed before comes back with them.
        #
        # @remarks The game's Equip Info and Stat Change hide every window of the screen and show
        #   them again as they close, which shrank the window that had grown for a long help.
        # @param panes [Array<Pane>] The panes.
        # @param id [Symbol] The window's id.
        # @return [Integer, nil] The height the window had while the windows that show now showed
        #   last, nil for windows that show the first time.
        def follow_windows(panes, id)
          shown = panes.reject { |pane| pane.hidden || pane.over }.map { |pane| pane.name }
          @heights ||= {}
          if @shown && @shown != shown
            size = own_size
            @heights[@shown] = size[1] if size
            part(id).reset_steady
          end
          @shown = shown
          @heights[shown]
        end

        # Tells the window's title: the call's, a text or a lambda that answers one.
        #
        # @param tune [Hash] The call's options.
        # @return [String, nil] The title, nil for none.
        def frame_title(tune)
          tune[:title].is_a?(Proc) ? tune[:title].call : tune[:title]
        rescue => e
          SceneViews.log_once([:title, scene.class, e.class], "the title: of #{scene.class} FAILED, so it has none: #{Logging.failure(e)}")
          nil
        end

        # Describes the panes laid out by their places on the game's screen, taking the room the
        # window keeps beyond them, so a box over them lies where the game puts it in all of it.
        #
        # @param panes [Array<Pane>] The panes.
        # @param tune [Hash] The call's options.
        def arrangement(panes, tune)
          ids = {}
          stack game: panes.map { |pane| game_place(pane, tune) }, grow: 1 do
            panes.each do |pane|
              first = Array(pane.window).first
              id = GameWindows.sets(first)[:id] || WindowView.id_of(first.class)
              id = nil if ids[id]
              ids[id] = true
              SceneViews.log_once([:pane, scene.class, first.class], "#{scene.class} draws #{first.class} in its screen frame as #{pane.window.is_a?(Array) ? 'a list of windows' : ScreenFrame.part(first)}")
              pane.over ? over_box(pane, tune, id) : room(pane, tune, id)
            end
          end
        end

        # Tells a pane's place for stack game:, marked over the others, or a help, which a box over
        # the middle never covers, also joined to the part under it where full_help: names it.
        #
        # @param pane [Pane] The pane.
        # @param tune [Hash] The call's options.
        # @return [Array] The place.
        def game_place(pane, tune)
          return pane.place + [true] if pane.over
          return pane.place if pane.window.is_a?(Array) || ScreenFrame.part(pane.window) != :text

          Array(tune[:full_help]).include?(pane.name) ? pane.place + [Container::HELP, Container::JOINED] : pane.place + [Container::HELP]
        end

        # Describes a pane in the room the call keeps for it, height: of its window's name.
        #
        # @param pane [Pane] The pane.
        # @param tune [Hash] The call's options.
        # @param id [Symbol, nil] Its id.
        def room(pane, tune, id)
          height = ScreenFrame.room_height(tune, pane.name)
          return pane_part(pane, tune, id) unless height

          stack height: height, visible: !pane.hidden, key: Array(pane.window).first.object_id do
            pane_part(pane, tune, id)
          end
        end

        # Describes a window over the others, in a frame at the paper's own padding, as see-through as
        # the window's opacity.
        #
        # @remarks The wider padding of a game window over the map pushed a box such as Ability's set
        #   box over the rows above it.
        # @param pane [Pane] The pane.
        # @param tune [Hash] The call's options.
        # @param id [Symbol, nil] Its id.
        def over_box(pane, tune, id)
          first = Array(pane.window).first
          paper :border_width => WindowView::FRAMED[:border_width], :plate_opacity => WindowView.look(first)[:plate_opacity], :key => first.object_id do
            pane_part(pane, tune, id)
          end
        end

        # Describes the part that draws a pane's window: a list of windows, a help's text, tabs, a
        # list, else what the window draws; a list shows the call's rows, else the game's. A help
        # leaves out the line of Left and Right of the rows of the lists whose value arrows show.
        # Tabs take the window's width or the width their tabs need where that is wider, so the
        # frame's window widens just enough for them.
        #
        # @remarks The tabs of Warp's four worlds need more than the game's window of 480 holds, which
        #   cut "Merged World".
        # @param pane [Pane] The pane.
        # @param tune [Hash] The call's options.
        # @param id [Symbol, nil] Its id.
        def pane_part(pane, tune, id)
          window = pane.window
          params = { :visible => !pane.hidden, :key => Array(window).first.object_id }
          params[:id] = id if id
          rows = (tune[:rows] || {})[pane.name]
          return contents(params.merge(:game_windows => window).merge(rows ? { :rows_shown => rows } : {})) if window.is_a?(Array)

          width = (tune[:width] || {})[pane.name] || WindowView.inside_width(window)
          case ScreenFrame.part(window)
          when :text
            full = Array(tune[:full_help]).include?(pane.name)
            steps = Array(tune[:steps]).map { |name| scene.instance_variable_get(:"@#{name}") }.compact
            params[:steps] = steps unless steps.empty?
            text params.merge(GamePanes.help_size(window, full)).merge(:game_window => window, :width => width, :sentences => Array(tune[:sentences]).include?(pane.name))
          when :tabs then tabs params.merge(:game_window => window, :pages => false, :min_size => [width, nil])
          when :list then list params.merge(:game_window => window, :rows_shown => rows || window.page_row_max, :width => width)
          else contents params.merge(contents_params(pane, tune, width, rows))
          end
        end

        # Tells the params of the contents part of a pane: the patch's press:, its active: a window's
        # name in the scene, the windows it keeps inside it, the call's width, trim, rows and steps; a
        # part that ends under its lowest drawing keeps the height of its tallest page; a part over
        # the others grows in whole rows, so it gives way to its frame, which is never larger than
        # its room, and its window shows the rows that fit.
        #
        # @param pane [Pane] The pane.
        # @param tune [Hash] The call's options.
        # @param width [Integer, nil] Its width.
        # @param rows [Integer, nil] The rows it shows, nil for the game's.
        # @return [Hash] The params.
        def contents_params(pane, tune, width, rows)
          params = WindowView.contents_params(pane.window, pane.inner)
          press = params[:press]
          params[:press] = press.merge(:active => scene.instance_variable_get(:"@#{press[:active]}")) if press && press[:active].is_a?(Symbol)
          params[:width] = width if width && !pane.inner
          params[:rows_shown] = rows if rows
          trim = (tune[:trim] || {})[pane.name]
          params[:trim] = true if trim == true || trim == :left
          params[:trim_left] = true if trim == :left
          params.update(:trim_bottom => true, :steady => true) if trim == :bottom
          params[:steps] = true if Array(tune[:steps]).include?(pane.name)
          params.update(:grow => 1, :whole_rows => true) if pane.over
          params
        end

        # Describes the foot: the game's key help, from the window keys: names where it does, with the
        # window foot: names in the middle of the room at its left; the key help takes no room while
        # the game's line names no key.
        #
        # @param tune [Hash] The call's options.
        # @param base [String] What starts the ids of the frame's parts.
        def foot(tune, base)
          source = tune[:keys].is_a?(Symbol) ? scene_window(tune[:keys]) : nil
          help = source ? { :game_window => source, :visible => !GamePanes.text_of(source).empty? } : { :game => true, :visible => !GameWindows::KeyHelp.game_entries.empty? }
          help[:id] = :"#{base}_keys"
          return key_help(help) unless tune[:foot]

          stack row: true do
            stack row: true, justify: :center, grow: 1 do
              contents game_window: scene_window(tune[:foot]), trim: true, trim_left: true, id: :"#{base}_page"
            end
            key_help help
          end
        end
      end

      Run.on_start("ui scene views") { Mod_Framework::UI::Engine::SceneViews.start }
    end

    # Draws a game scene through a component while the scene itself runs on: it makes its windows,
    # reads the keys and does every action, as before. The component opens as a scene of exactly
    # that class starts and closes as it ends; its window lies under the game's windows, takes no
    # key, and the parts in it that follow the scene's windows (game_window:) take the pointer for
    # them. While the gate answers false, the game draws its scene as before. Without a component
    # it tunes the screen frame the framework draws every menu scene of the game in under New Look.
    #
    # @param scene_class [Class] The scene, such as Scene_Item; a scene built on it, such as
    #   Scene_Storehouse, keeps its own drawing.
    # @param component [Class, Hash] The component's class, whose render describes a window and which
    #   gets scene: when it declares it; or the options that tune the screen frame: :title (a text or
    #   a lambda answering one), :id, :size, :keys (:over lays the key help over the parts' bottom
    #   corner, a window's name takes the key help from that window), :foot (a window drawn in the
    #   middle of the room left of the key help), :alone (windows that show alone while they show),
    #   :instead ({ window => windows it takes the place of }), :trim ({ window => true, :left or
    #   :bottom }), :width ({ window => pixels }), :height ({ window => the room kept for it }),
    #   :rows ({ window => how many of its rows show, or list of windows => how many of them show }),
    #   :room (windows that keep their room while the game shows them, also while they draw nothing,
    #   such as a list a page of the UI layer covers), :middle (boxes the frame lays over the middle of
    #   its windows, whatever place the game gives them, such as Difficulty's number box), :sentences (windows whose text runs on over the
    #   line breaks the game put inside a sentence, such as Config's help), :full_help (help windows whose pane keeps a room of two lines from the
    #   start, right on the part under it, a longer text scrolling by itself, so the frame keeps its size as the help changes), :steps (lists
    #   whose rows show their value arrows where their help names Left and Right, see contents steps:, the help leaving that line out
    #   while such a list has the cursor, such as Config's rows) and :over (a game window's class name the frame lies over), each window by the name of the
    #   scene's variable that keeps it, one that another window keeps by that window's name and its
    #   own variable's, such as :param_setting_window_custom_window; each of :alone, :instead, :trim, :width,
    #   :height, :rows, :room, :middle, :sentences, :full_help and :steps may be a lambda that answers it as the scene starts.
    # @param options [Hash] With a component: :if (a lambda: the component draws while it answers
    #   true, asked as the scene starts), :params (a lambda of the scene answering the component's
    #   params), :size (the window's largest [width, height], which the UI's screen holds whole, see
    #   Screen::Layer.hold; where it is larger than 640x480 and the scale layer cannot run, the game
    #   draws its scene).
    # @return [nil] Always.
    # @raise [Engine::MarkupError] A value does not fit.
    def self.redraw_scene(scene_class, component, options = {})
      component, options = nil, component if component.is_a?(Hash)
      Engine::SceneViews.redraw(scene_class, component, options, caller)
      nil
    rescue Engine::MarkupError => e
      raise Engine::MarkupError, Engine::Errors.placed(e.message, caller)
    end

    # Tells whether the Game Screens row of Options > Mods says New Look, the framework's game
    # screens drawn as windows over the map; the gates of UI.redraw_scene read it.
    #
    # @return [Boolean] Whether it does.
    def self.new_look?
      Engine::SceneViews.new_look?
    end
  end
end
