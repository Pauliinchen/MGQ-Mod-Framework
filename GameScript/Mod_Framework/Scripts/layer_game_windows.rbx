#----------------------------------------------------------------
#  layer_game_windows.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Ran a hook once a call where a window class is hooked before the class it is built on
#                            - Left telling the drawing that a window shows to the hook of its visible in Window_Base
#                            - Kept what the game sets a hidden window's visible to where setting it runs a second hooked visible=
#                            - Drew a frameless window whose opacity is that of its background sprite on a strip
#      Paulinchen  2026-12-26: Gave the windows a scene makes at once their views as they come in sight, the others one a frame
#                            - Let go of the windows made after one whose class and the class it is built on are both replaced
#      Paulinchen  2026-12-25: Answered whether a hidden window shows in the game's own method in place of a wrap
#                            - Told whether a hidden window is out of sight, also for the parts that draw a window in its place
#      Paulinchen  2026-12-24: Left a render that reads a game window out as the window only draws into its contents, which refreshes counts
#                            - Had what a window draws before its view opens wait until then
#                            - Drew the rows of a new list window once, after the patches that give them looks
#                            - Read a drawn window that tells by itself whether it shows through that, such as the gems of Equip Info
#                            - Dressed a patched window in the player's pick for theme: :player
#                            - Told whether the component of a mod draws a window now
#                            - Drew the frame and the background of a game window as see-through as the window's opacity
#      Paulinchen  2026-12-22: Kept the windows a window keeps in its view also where a replacement built on WindowView draws it
#                            - Let a view draw a window's box in a look it gives
#      Paulinchen  2026-12-21: Kept the map name and medal windows below the top left boxes and right of a left dock under Old Look
#                            - Made the windows of a class movable through one adoption per class, also for the framework's own rules
#      Paulinchen  2026-12-12: Read a command's look given as a block, its text and whether it can be picked the same way for the game's
#                              drawing and the screen frame's rows and tabs
#      Paulinchen  2026-12-11: Drew a command's badge in Badge::COLOR unless told
#      Paulinchen  2026-12-02: Kept the params a patch set on a window and its hidden visible without making objects every frame
#                            - Read the width the game gave a window through GameDrawing.game_size
#                            - Sized the view of a help window as a help pane of the screen frame
#                            - Read a hidden window's visible through its hook instead of a second copy of it
#                            - Followed a hidden window's visible through wraps that make no object per call
#                            - Ran the update of a window a patch sets cancel: or amount: on and the visible of the frameless
#                              window through wraps that make no object per call
#      Paulinchen  2026-11-20: Told whether a scene class is the game's too, and had a window disposed have the screen frame look anew
#                            - Forgot the screen's key help line as its scene ends, so a screen without one shows none
#                            - Had the screen frame look at the key help line anew once it changed
#      Paulinchen  2026-11-19: Drew every game window of the map and of a screen laid out as on the game's 640x480 screen through one view,
#                              the windows a window keeps in its view, placed by a patch's id:, box:, zone:, press: and z:
#                            - Let a patch leave a game window to the game's drawing with draw: :game
#                            - Hid the background sprite, the background and the pages' viewport of every drawn window
#                            - Closed the component of a replaced window the game left undisposed as its scene ended
#                            - Kept the background sprite of a frameless game window hidden while the window is
#                            - Took the largest size of a replaced window with size: of UI.replace_window, the game's window drawing where it does not fit
#                            - Hid a replaced window's part while the viewport it lies in hides
#                            - Told whether a window class is replaced already
#                            - Had the pointer work a window a patch sets amount: on as an amount
#                            - Replaced only the windows of a replaced class itself, not those of a class built on it
#                            - Recorded the drawing of a replaced window and of the windows it keeps from their making
#                            - Found a window a replaced window keeps through its handle
#                            - Split the text of a game window that shows the screen's key help into entries at its wide spaces
#      Paulinchen  2026-11-18: Told ahead of a scene whether a patch places a game window or a gated replacement holds
#                            - Left a scene whose declared window is larger than 640x480 to the game where the scale layer cannot run
#                            - Took the largest size of a replaced scene's window with size: of UI.replace_scene
#                            - Made cancel and Numpad 0 do what confirm does on a window a patch sets cancel: :ok on
#                            - Handed the game's visible on to the windows a window holds while a part draws that window
#                            - Hooked a replaced window class under a tag of its own, so the patches on the same class keep theirs
#                            - Logged once per cause why the component of a replaced window did not open
#                            - Stopped trying a failing component of a replaced window again until the game makes the window anew
#                            - Split each entry of the game's key help line a key_help shows into its keys and its text
#                            - Left the screen's key help line to a key_help with game: while one shows
#                            - Laid a game window set with cover: "#id" exactly over that part of the framework
#                            - Drew greyed icons and faces of rows in their window's space
#                            - Left a screen's key help line out while a window set with key_help: false is there
#      Paulinchen  2026-11-16: Put a screen's key help line at the corner of a window set with key_help: and left out the
#                              keys of a hidden window that works keys of its own
#                            - Let the placement find a class by its nested name too
#                            - Drew the name: a row of a command window takes in place of its text, keeping the game's list
#                            - Greyed the commands the game disables only while a patch adds or changes commands of the
#                              window, so a window a patch only places or hides draws them as the game does
#      Paulinchen  2026-11-08: Worked out the looks of a row anew when the game draws it alone
#                            - Gave the rows of a game list window a name color, a name, a grey look and a line above
#                              through rows
#                            - Read a value a game window keeps for read, such as the party edit's actors
#                            - Named a game window by a nested class name, such as a plugin's
#                            - Hooked a window class a patch names once the class exists, also after the game runs
#                            - Took the patches on a window made before its class was hooked at its next update
#      Paulinchen  2026-11-07: Removed the enabled: of a command, which disabled: replaces
#      Paulinchen  2026-11-06: Made the handle of a replaced window a plain object
#                            - Removed a command's remember:, which no mod gave
#                            - Removed the UI Inspector's lookups of a window's selector and of the mod that added a command
#                            - Left a window the player moved where it is as it updates
#                            - Answered is_a? and the other calls every object answers from Facade, so a scene's variables may hold it
#                            - Named the game's windows by their class alone, since the framework names none of its own any more
#      Paulinchen  2026-11-05: Greyed out the commands the game disables in a patched command window instead of see-through
#      Paulinchen  2026-11-04: Told the selector of a game window, its patches and the mod that added a command, for the
#                              UI Inspector
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # UI.patch on the game's own windows, named by their class (Window_MenuCommand): the commands
      # of a command window are parts with their symbols as ids, the rows of a list window take
      # looks through rows, and the window itself takes a few params. The patches run again each
      # time the window makes its command list, and the looks of the rows each time it draws them,
      # so the game's refreshes keep them; a patch registered later reaches the windows open then at
      # their next update.
      module GameWindows
        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "UI"

        # Who hooks the game's windows, for the hooks' log.
        TAG = "Mod Framework game windows"

        # Who follows every game window as it is made while a patch names a class not there yet.
        LATE_TAG = "Mod Framework late game windows"

        # Who hooks the update of a window class a patch sets cancel: on.
        CANCEL_TAG = "Mod Framework cancel as confirm"

        # Who hooks the update of a window class a patch sets amount: on.
        AMOUNT_TAG = "Mod Framework amount"

        # The type a selector names a command by.
        COMMAND = "command"

        # The events a patch wraps: a command's pick, and cancel on the window.
        EVENTS = { :command => [:click], :window => [:cancel] }

        # The params UI.patch sets on a game window, checked as markup is.
        WINDOW = Declarations::Declaration.new(:game_window, :common => false, :params => Builtins::GAME_WINDOW)

        # The params of a game command that set cannot change, with what to use instead.
        FIXED = { :id => "it is the command's symbol", :key => "it tells added commands apart",
                  :on_click => "wrap the pick with t.on \"#symbol\", :click instead" }

        # One part of a type of a selector that can name a game window class, such as PTEdit of
        # Foo::PTEdit::Window_PartyMember; the parts' types, such as window, are no constants.
        CLASS_NAME = /\A[A-Z]\w*\z/

        # The params of a row of a game list window, checked as markup is.
        ROW = Declarations::Declaration.new(:row, :common => false, :params => Builtins::GAME_ROW)

        # The params of a game command that only hide it, which leave the window's drawing the game's.
        HIDING = [:visible, :if]

        # The looks of a row that a command's entry carries; its name is the command's text.
        COMMAND_LOOKS = [:name_color, :grey, :line_above]

        # The params of a command that its row or tab shows beside its text, kept as its look.
        COMMAND_MARKS = [:icon, :badge, :badge_color]

        # What a command's row tells the block of rows besides its name: its text in the game's list.
        GAME_NAME = :game_name

        # Where a command's entry keeps the name its row shows in place of its text.
        SHOWN_NAME = :mf_shown_name

        # One command of a game command window, as a patch's target: the window and the command's
        # entry in the window's list.
        CommandPart = Struct.new(:window, :entry)

        @classes = {}
        @hooked = {}
        @lists = {}
        @for_class = {}
        @missing = {}
        @looked = {}
        @started = false

        # Whether a patch gives the rows of a window class looks, see row_patched?.
        @row_patched = {}

        # The id each class's place is kept under, see place_id.
        @place_ids = {}

        # Starts the patches on the game's windows as the game runs: the classes they name are
        # hooked, and a class a patch names that is not there yet once a window of it is made.
        def self.start
          @started = true
          Hooks.after(::Window_Base, :initialize, LATE_TAG) { |*_args| Mod_Framework::UI::Engine::GameWindows.window_made(self) } if defined?(::Window_Base)
          KeyHelp.start
          patched
        end

        # Follows a new patch: the classes it names are hooked once the game runs, and every window
        # of them takes the patches anew at its next update.
        def self.patched
          @for_class = {}
          @row_patched = {}
          @looked = {}
          return unless @started

          @missing = {}
          Patches.all.each do |patch|
            begin
              patch.paths.each do |steps|
                type = steps[0].type
                @missing[type] = true if type && class_path?(type) && class_named(type).nil?
                classes_of(steps[0]).each { |klass| install(klass) }
              end
            rescue => e
              log_once([:install, patch.seq, e.class], "#{patch.mod}: the game windows of #{patch.selector.inspect} could not be hooked, so the patch skips them: #{Logging.failure(e)}")
            end
          end
        end

        # Notes the window's class for its scene and the window for its default view, has the rows of a
        # window whose patches give them looks wait for the patches (Rows.wait), and looks for the
        # classes the patches name but were not there, once per class of the windows made: a class
        # defined after its patch, such as by a mod loaded as the player enters, is hooked as its first
        # window is made and takes the patches at its first update.
        #
        # @param window [Window_Base] The window just made.
        def self.window_made(window)
          SceneViews.made(window)
          ReplacedWindows.made_any(window)
          Rows.wait(window) if row_patched?(window)
          return if @missing.empty? || @looked[window.class]

          @looked[window.class] = true
          patched if window.class.ancestors.any? { |klass| @missing[klass.name.to_s] }
        rescue => e
          log_once([:late, window.class, e.class], "looking for the patched classes as a #{window.class} was made FAILED: #{Logging.failure(e)}")
        end

        # Tells whether a patch's target is a game window or one of its commands.
        #
        # @param target [Object] The target.
        # @return [Boolean] Whether it is.
        def self.target?(target)
          target.is_a?(CommandPart) || (defined?(::Window_Base) && target.is_a?(::Window_Base)) ? true : false
        end

        # Names a game window or a command for the log.
        #
        # @param target [Window_Base, CommandPart] The window or the command.
        # @return [String] Such as "Window_MenuCommand" or "command #equip of Window_MenuCommand".
        def self.describe(target)
          return "#{COMMAND} ##{target.entry[:symbol]} of #{name_of(target.window)}" if target.is_a?(CommandPart)

          name_of(target)
        end

        # Reads a value a game window keeps and answers by a reader of the same name, such as the
        # party edit's actors; a method that only acts is no value, so it is refused.
        #
        # @param target [Window_Base, CommandPart] The window, or one of its commands.
        # @param name [Symbol] The value.
        # @return [Object] The value.
        # @raise [MarkupError] The window keeps no such value.
        def self.read(target, name)
          window = target.is_a?(CommandPart) ? target.window : target
          unless name.to_s =~ /\A[a-z_]\w*\z/ && window.instance_variable_defined?(:"@#{name}") && window.respond_to?(name)
            raise MarkupError, "#{name_of(window)} keeps no value #{name} it answers; read the game's own values there"
          end

          window.public_send(name)
        end

        # Lists what other mods may name in a game window: its commands by their symbols.
        #
        # @param window [Window_Base] The window.
        # @return [Hash] :ids (each [id, type]), :types and :exposes, as Patches.parts_of answers.
        def self.parts_of(window)
          list = window.instance_variable_get(:@list)
          ids = list.is_a?(Array) ? list.map { |entry| [entry[:symbol].to_s, COMMAND] } : []
          { :ids => ids, :types => ids.empty? ? [] : [COMMAND], :exposes => [] }
        end

        # Takes a game window as it is made: the window takes the patches on it, then draws the rows
        # that waited for them.
        #
        # @param window [Window_Base] The window.
        def self.made(window)
          return if window.instance_variable_get(:@mf_game_made)

          window.instance_variable_set(:@mf_game_made, true)
          Rows.wait(window, false)
          take_patches(window)
          window.refresh if Rows.left_out?(window)
          # A list whose own refresh does nothing while its rows stay the same would stay empty.
          window.draw_all_items if Rows.left_out?(window)
        end

        # Runs the patches on a window just made: a class whose command list was made before it was
        # hooked makes it anew.
        #
        # @param window [Window_Base] The window.
        def self.take_patches(window)
          fresh = hook_list(window.class)
          note_rows(window) unless fresh
          if fresh || window.instance_variable_get(:@mf_patch_version) != Patches.version
            catch_up(window)
          else
            follow_list(window)
          end
        rescue => e
          log_once([:made, window.class, e.class], "the patches of a #{window.class} FAILED as it was made: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
        end
        private_class_method :take_patches

        # Follows a game window after its update: a window made before its class was hooked takes
        # the patches as if made now, any other the patches registered since it last took them, and
        # the params they set on it, which the game's scenes may have changed.
        #
        # @param window [Window_Base] The window.
        def self.updated(window)
          return made(window) unless window.instance_variable_get(:@mf_game_made)

          catch_up(window) if window.instance_variable_get(:@mf_patch_version) != Patches.version
          keep_sets(window)
        rescue => e
          log_once([:updated, window.class, e.class], "the patches of a #{window.class} FAILED in its update: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
        end

        # Runs the patches on a command list the game just made: the commands they add, change, hide
        # and wrap, and the params they set on the window.
        #
        # @param window [Window_Command] The window.
        def self.edit_list(window)
          list = window.instance_variable_get(:@list)
          return unless list.is_a?(Array)

          made = window.instance_variable_get(:@mf_game_made)
          height = made ? game_height(window) : nil
          run_patches(window, list)
          return unless made

          window.instance_variable_get(:@mf_patch_state)[:game_height] = height
          follow_list(window)
        rescue => e
          log_once([:edit, window.class, e.class], "the patches of a #{window.class} FAILED on its commands: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
        end

        # Runs a handler of a game window through the handlers patches wrap around it, the last loaded
        # outermost.
        #
        # @param window [Window_Selectable] The window.
        # @param symbol [Symbol] The handler's symbol: a command's, or :cancel.
        # @param original [Proc] Runs the game's handler.
        # @return [Object] What the outermost handler answered, false when one did not run the handler it wraps.
        def self.call_handler(window, symbol, original)
          state = window.instance_variable_get(:@mf_patch_state)
          return original.call if state.nil?

          wraps = state[:wraps][symbol]
          return original.call if wraps.nil? || wraps.empty?

          call = lambda { |_values| original.call }
          wraps.each { |op, entry| call = wrapper(op, entry, window, symbol, call) }
          call.call([])
        end

        # Draws a row of a game list window in the look the patches' rows give it; a command a patch
        # gave an icon or a badge draws them, and a disabled one greyed out while the patches change
        # the window's commands.
        #
        # @param window [Window_Selectable] The window.
        # @param index [Integer] The row.
        # @param original [Proc] Draws the row as the game does.
        # @return [Object] What the drawing returns.
        def self.draw_item(window, index, original)
          Rows.drawing(window, index) do
            next original.call unless command_window?(window)

            greys?(window) ? Adopt.greying(window) { draw_row(window, index, original) } : draw_row(window, index, original)
          end
        end

        # Tells whether a game command window greys the commands the game disables as the framework
        # greys its disabled parts: while a patch adds or changes its commands, so they look alike
        # whoever added them.
        #
        # @param window [Window_Command] The window.
        # @return [Boolean] Whether it does.
        def self.greys?(window)
          state = window.instance_variable_get(:@mf_patch_state)
          state && state[:greys] ? true : false
        end

        # Tells the params the patches set on a game window itself.
        #
        # @param window [Window_Base] The window.
        # @return [Hash] The params, empty for none.
        def self.sets(window)
          state = window.instance_variable_get(:@mf_patch_state)
          state ? state[:sets] : {}
        end

        # Tells whether a game window lists commands.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it does.
        def self.command_window?(window)
          window.instance_variable_get(:@list).is_a?(Array)
        end

        # Tells the looks the patches' rows give the rows of a list window, worked out once while the
        # window draws all its rows and anew for each row it draws alone; a patch whose block raises
        # is switched off for the window.
        #
        # A row drawn alone follows a change the window did not refresh for, such as two characters
        # the formation swapped.
        #
        # @param window [Window_Selectable] The window.
        # @return [Hash{Integer => Hash}] Each row's look by its index; a row without one is left out.
        def self.row_looks(window)
          looks = window.instance_variable_get(:@mf_row_looks)
          return looks if looks && window.instance_variable_get(:@mf_drawing_rows)

          looks = {}
          state = window.instance_variable_get(:@mf_patch_state)
          ops = state ? state[:row_ops] : []
          unless ops.empty?
            rows = Array.new(window.item_max) { |index| { :index => index } }
            ops.each { |op, entry| guarded(entry, op) { rows = list_rows(window, op, rows) } }
            rows.each { |row| looks[row[:index]] = row if Rows.look?(row) }
          end
          window.instance_variable_set(:@mf_row_looks, looks)
        end

        # Finds a color of a row's look in the window's look; a game text color by its number in
        # the window's own skin, and an animated name notes the row, which draws anew while the
        # window shows.
        #
        # @param window [Window_Selectable] The window.
        # @param index [Integer] The row.
        # @param color [Symbol, String, Array, Integer] The color, as a :color param takes it.
        # @return [Color] The color.
        def self.row_color(window, index, color)
          return (window.respond_to?(:text_color) ? window.text_color(color) : UI.text_color(color)) if color.is_a?(Integer)
          return Colors.color_of(color) || Style::TEXT unless color.is_a?(Symbol)

          palette = Theme.palette_for(window)
          Colors.note_row(window, index) if palette.animated(color)
          palette.now(color) || Style::TEXT
        end

        # Tells the look the patches give a command of a game window as it shows now: the params of
        # COMMAND_MARKS it has, a value given as a block read now.
        #
        # @param window [Window_Base] The window.
        # @param symbol [Symbol] The command's symbol.
        # @return [Hash, nil] The look, nil for none.
        def self.command_look(window, symbol)
          state = window.instance_variable_get(:@mf_patch_state)
          look = state && state[:looks][symbol]
          look && COMMAND_MARKS.each_with_object({}) { |name, now| now[name] = live(look[name]) if look.key?(name) }
        end

        # Tells the text a command shows: the name a patch's rows gave it, else its own.
        #
        # @param entry [Hash] The command's entry in the window's list.
        # @return [String] The text.
        def self.shown_name(entry)
          (entry[SHOWN_NAME] || entry[:name]).to_s
        end

        # Tells whether a command can be picked, as the game's command_enabled? tells it.
        #
        # @param entry [Hash] The command's entry in the window's list.
        # @return [Boolean] Whether it can.
        def self.command_enabled?(entry)
          entry[:enabled] ? true : false
        end

        # Draws a row of a command window, see draw_item.
        #
        # @param window [Window_Command] The window.
        # @param index [Integer] The row.
        # @param original [Proc] Draws the row as the game does.
        # @return [Object] What the drawing returns.
        def self.draw_row(window, index, original)
          entry = (window.instance_variable_get(:@list) || [])[index]
          look = entry && command_look(window, entry[:symbol])
          return original.call unless look && (look[:icon] || look.key?(:badge))

          rect = window.item_rect_for_text(index)
          enabled = command_enabled?(entry)
          left = rect.x
          right = rect.x + rect.width - (look.key?(:badge) ? Badge::ROOM : 0)
          window.send(:change_color, window.send(:normal_color), enabled)
          if look[:icon]
            window.send(:draw_icon, look[:icon], left, rect.y, enabled)
            left += ICON_STEP
          end
          window.send(:draw_text, left, rect.y, right - left, rect.height, shown_name(entry), window.send(:alignment))
          text = look.key?(:badge) ? Badge.text_of(look[:badge]) : nil
          Badge.draw(window, index, rect, text, look[:badge_color] || Badge::COLOR) if text
        end
        private_class_method :draw_row

        # Runs the pick of a command a patch added: its on_click, then the window takes the keys
        # again once every window its handler opened closed, at once when it opened none, and never
        # once the window is gone.
        #
        # @param window [Window_Command] The window.
        # @param symbol [Symbol] The command's symbol.
        def self.pick(window, symbol)
          state = window.instance_variable_get(:@mf_patch_state)
          added = state && state[:added][symbol]
          return Adopted.give_back(window) unless added

          node = added[:node]
          before = Tree.roots
          answer = Layer.invoke(node.owner, node.params[:on_click], [])
          Adopted.give_back_after(window, answer == :off ? :off : nil, before)
        rescue => e
          Errors.report(e, "the command #{symbol} of #{name_of(window)}")
          Adopted.give_back(window)
        end

        # Hooks a game window class, once: its windows take the patches as they are made and after
        # each update, its command list as it is made, its handlers through the wrapping patches,
        # its rows in the looks the patches' rows give and with the icons and badges patches give
        # its commands, its disabled commands greyed out while the patches change its commands.
        #
        # @param klass [Class] The class.
        def self.install(klass)
          return if @classes[klass]

          @classes[klass] = true
          hook(klass, :initialize) { |gate| Hooks.after(klass, :initialize, TAG, nil, :gate => gate) { |*_args| Mod_Framework::UI::Engine::GameWindows.made(self) } }
          hook(klass, :update) { |gate| Hooks.after(klass, :update, TAG, nil, :gate => gate) { Mod_Framework::UI::Engine::GameWindows.updated(self) } }
          hook(klass, :call_handler) { |gate| Hooks.around(klass, :call_handler, TAG, nil, :gate => gate) { |window, args, original| Mod_Framework::UI::Engine::GameWindows.call_handler(window, args[0], original) } }
          Adopt.grey_disabled(klass) if klass.method_defined?(:make_command_list)
          install_rows(klass) if klass.method_defined?(:draw_item)
          Hidden.install(klass)
          install_keys(klass)
          hook_list(klass)
        end

        # Hooks what a game list window class draws its rows with: each row in its look, the looks
        # worked out once as the window draws all its rows, and the colors, texts, icons and faces a
        # row draws, the name inside the methods that draw a character's name.
        #
        # @param klass [Class] The class.
        def self.install_rows(klass)
          hook(klass, :draw_item) { |gate| Hooks.around(klass, :draw_item, TAG, nil, :gate => gate) { |window, args, original| Mod_Framework::UI::Engine::GameWindows.draw_item(window, args[0], original) } }
          hook(klass, :draw_all_items) { |gate| Hooks.around(klass, :draw_all_items, TAG, nil, :gate => gate) { |window, _args, original| Mod_Framework::UI::Engine::GameWindows::Rows.drawing_all(window, original) } }
          [:change_color, :draw_text, :draw_icon, :draw_face].each do |name|
            hook(klass, name) { |gate| Hooks.around(klass, name, TAG, nil, :gate => gate) { |window, args, original| Mod_Framework::UI::Engine::GameWindows::Rows.send(name, window, args, original) } }
          end
          (klass.instance_methods + klass.private_instance_methods).grep(Rows::NAMING).each do |name|
            hook(klass, name) { |gate| Hooks.around(klass, name, TAG, nil, :gate => gate) { |window, _args, original| Mod_Framework::UI::Engine::GameWindows::Rows.naming(window, original) } }
          end
        end
        private_class_method :install_rows

        # Hooks the method a game window class of KeyHelp::KEY_WINDOWS works its own keys in, so a
        # patch that hides a window of it stops them.
        #
        # @param klass [Class] The class.
        def self.install_keys(klass)
          entry = KeyHelp.key_entry(klass)
          return unless entry

          hook(klass, entry[0]) { |gate| Hooks.around(klass, entry[0], TAG, nil, :gate => gate) { |window, _args, original| Mod_Framework::UI::Engine::GameWindows::KeyHelp.keys(window, original) } }
        end
        private_class_method :install_keys

        # Hooks a method of a game window class, once along its ancestors: a class that inherits the
        # method from a hooked class runs that hook, and one of its own would run it twice. The hook of
        # a class that inherits it is therefore turned off once the class above it is hooked.
        #
        # @param klass [Class] The class.
        # @param name [Symbol] The method.
        # @yieldparam gate [String] The gate the hook runs behind.
        def self.hook(klass, name)
          return unless klass.method_defined?(name) || klass.private_method_defined?(name)

          owner = klass.instance_method(name).owner
          return if owner != klass && @hooked[[owner, name]]

          @hooked[[klass, name]] = owner
          yield gate_of(klass, name)
          @hooked.each { |(each, method), from| Hooks.gate(gate_of(each, method), false) if method == name && each < klass && from == owner }
        end
        private_class_method :hook

        # Names the gate a class's hook of a method runs behind.
        #
        # @param klass [Class] The class.
        # @param name [Symbol] The method.
        # @return [String] The gate.
        def self.gate_of(klass, name)
          "#{TAG} #{klass}##{name}"
        end
        private_class_method :gate_of

        # Hooks the method that makes a class's command list, where it is written, once: a class
        # that only inherits it is hooked where it is written.
        #
        # @param klass [Class] The window's class.
        # @return [Boolean] Whether it was hooked now.
        def self.hook_list(klass)
          return false unless klass.method_defined?(:make_command_list)

          owner = klass.instance_method(:make_command_list).owner
          return false if @lists[owner]

          @lists[owner] = true
          Hooks.around(owner, :make_command_list, TAG) do |window, _args, original|
            depth = window.instance_variable_get(:@mf_making).to_i
            window.instance_variable_set(:@mf_making, depth + 1)
            begin
              original.call
            ensure
              window.instance_variable_set(:@mf_making, depth)
            end
            Mod_Framework::UI::Engine::GameWindows.edit_list(window) if depth == 0
          end
          true
        end

        # Tells whether a step of a selector names a game window: its class or one it is built on.
        #
        # @param window [Window_Base] The window.
        # @param step [Selector::Step] The step.
        # @return [Boolean] Whether it does.
        def self.fits_window?(window, step)
          return false unless step.classes.empty?
          return false if step.type && !window.class.ancestors.any? { |klass| klass.is_a?(Class) && klass.name == step.type }

          step.ids.empty?
        end

        # Tells whether a step of a selector names a command: by the type command, its symbol, and
        # for a command a patch added, its mod and classes.
        #
        # @param window [Window_Base] The window.
        # @param entry [Hash] The command's entry in the window's list.
        # @param step [Selector::Step] The step.
        # @param state [Hash] What the patches did to the window so far.
        # @return [Boolean] Whether it does.
        def self.fits_command?(window, entry, step, state)
          return false if step.type && step.type != COMMAND

          added = state[:added][entry[:symbol]]
          ok = step.ids.all? { |owner, name| entry[:symbol].to_s == name && (owner.nil? || added.nil? || plain(owner) == plain(added[:mod])) }
          return false unless ok && (step.type || !step.ids.empty? || !step.classes.empty?)

          classes = added ? Array(added[:node].params[:class]).map { |each| each.to_s } : []
          step.classes.all? { |name| classes.include?(name) }
        end

        # Tells the game window classes a step of a selector names.
        #
        # @param step [Selector::Step] The step.
        # @return [Array<Class>] The classes.
        def self.classes_of(step)
          klass = step.type && class_path?(step.type) ? class_named(step.type) : nil
          klass.is_a?(Class) && defined?(::Window_Base) && klass <= ::Window_Base ? [klass] : []
        end
        private_class_method :classes_of

        # Tells whether a type of a selector is written as a class name, nested ones too.
        #
        # @param type [String] The type, such as "Foo::PTEdit::Window_PartyMember".
        # @return [Boolean] Whether it is.
        def self.class_path?(type)
          type.split("::", -1).all? { |part| part =~ CLASS_NAME }
        end
        private_class_method :class_path?

        # Finds a class or module by its name, part by part, since Ruby 1.9 finds no nested name at
        # once.
        #
        # @param name [String] The name, such as "Foo::PTEdit::Window_PartyMember".
        # @return [Module, nil] What the name names, nil while it names nothing.
        def self.class_named(name)
          name.split("::").inject(Object) do |scope, part|
            return nil unless scope.is_a?(Module) && scope.const_defined?(part, false)

            scope.const_get(part, false)
          end
        end

        # Lists the patches whose selectors start at a window, in the order they apply.
        #
        # @param window [Window_Base] The window.
        # @return [Array<Patches::Patch>] The patches.
        def self.patches_for(window)
          @for_class[window.class] ||= Patches.all.select { |patch| patch.paths.any? { |steps| steps.size <= 2 && fits_window?(window, steps[0]) } }
        end

        # Finds a patch on a game window class whose block, run now, places the window with at:, as
        # it would place one of the scene that starts next; the block runs without its window, so one
        # that reads its window places none here.
        #
        # @param made [Array<Class>, nil] The window classes the scene made before, nil for every class.
        # @return [Patches::Patch, nil] The patch, nil for none.
        def self.placing_patch(made)
          Patches.all.find do |patch|
            step = patch.paths.map { |steps| steps.size == 1 ? steps[0] : nil }.compact.find do |each|
              classes_of(each).any? { |klass| made.nil? || made.any? { |each_made| each_made <= klass } }
            end
            step && !Patches.off?(patch, step.type) && places?(patch)
          end
        end

        # Tells whether a patch's block sets at: on the window, see asks_window?.
        #
        # @param patch [Patches::Patch] The patch.
        # @return [Boolean] Whether it does.
        def self.places?(patch)
          asks_window?(patch, "places its window, so the scene's window is decided as it is made") do |op|
            op.kind == :set && op.values[0].is_a?(Hash) && op.values[0].key?(:at)
          end
        end
        private_class_method :places?

        # Tells whether a window being made is a list the framework hooked whose rows a patch gives
        # looks, worked out once per class. A command window is none: its patches run as it makes its
        # list, before it draws.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it is.
        def self.row_patched?(window)
          klass = window.class
          known = @row_patched[klass]
          return known unless known.nil?
          return false unless klass.ancestors.any? { |each| @classes[each] }

          list = window.respond_to?(:refresh) && !klass.method_defined?(:make_command_list)
          @row_patched[klass] = list && patches_for(window).any? { |patch| asks_window?(patch, "gives rows looks, so they may draw a second time") { |op| op.kind == :rows } }
        end
        private_class_method :row_patched?

        # Runs a patch's block without a window and tells whether it asks for an operation on the
        # window itself.
        #
        # @param patch [Patches::Patch] The patch.
        # @param what [String] What is asked and what follows where the block fails without a window,
        #   for the log.
        # @yieldparam op [Patches::Op] An operation on the window.
        # @yieldreturn [Boolean] Whether it is the one looked for.
        # @return [Boolean] Whether it does; false where the block fails without a window.
        def self.asks_window?(patch, what)
          handle = Patches::Handle.new(patch, nil)
          patch.block.call(handle)
          handle.ops.any? { |op| op.text.nil? && yield(op) }
        rescue StandardError => e
          log_once([:asks, patch.seq, what, e.class], "#{patch.mod}: could not tell ahead whether the patch of #{patch.text} #{what}: #{Logging.failure(e)}")
          false
        end
        private_class_method :asks_window?

        # Runs every patch on a window: its block with each target, then the operations it asked
        # for, hiding last, and keeps what they did on the window.
        #
        # @param window [Window_Base] The window.
        # @param list [Array<Hash>, nil] Its command list, nil for a window without one.
        def self.run_patches(window, list)
          window.instance_variable_set(:@mf_patch_version, Patches.version)
          state = { :added => {}, :wraps => {}, :looks => {}, :sets => {}, :set_by => {}, :hides => [], :row_ops => [], :greys => false }
          root = name_of(window)
          rows = list ? list.size : nil
          patches_for(window).each do |patch|
            next if Patches.off?(patch, root)

            targets_of(patch, window, list, state).each do |target|
              entry = run(patch, target, root)
              next unless entry

              entry.ops.each { |op| guarded(entry, op) { apply(window, list, op, entry, target, state) } }
            end
          end
          state[:hides].each { |symbol| list.reject! { |each| each[:symbol] == symbol } } if list
          state[:rows] = list.size - rows if list
          window.instance_variable_set(:@mf_patch_state, state)
        end
        private_class_method :run_patches

        # Lists a patch's targets in a window: the window, or the commands its selector names.
        #
        # @param patch [Patches::Patch] The patch.
        # @param window [Window_Base] The window.
        # @param list [Array<Hash>, nil] The command list.
        # @param state [Hash] What the patches did so far.
        # @return [Array] The window and the CommandParts.
        def self.targets_of(patch, window, list, state)
          found = []
          patch.paths.each do |steps|
            next unless fits_window?(window, steps[0])

            if steps.size == 1
              found << window unless found.include?(window)
            elsif steps.size == 2 && list
              list.each { |entry| found << CommandPart.new(window, entry) if fits_command?(window, entry, steps[1], state) }
            end
          end
          found
        end
        private_class_method :targets_of

        # Runs a patch's block on a target, switching the patch off for the window where it raises.
        #
        # @param patch [Patches::Patch] The patch.
        # @param target [Window_Base, CommandPart] The target.
        # @param root [String] The window's class name.
        # @return [Patches::Entry, nil] The patch run, nil when it raised.
        def self.run(patch, target, root)
          handle = Patches::Handle.new(patch, target)
          patch.block.call(handle)
          Patches::Entry.new(patch, handle.ops, target, root)
        rescue StandardError => e
          Patches.switch_off(patch, root, nil, e)
          nil
        end
        private_class_method :run

        # Runs an operation, switching its patch off for the window where it raises.
        #
        # @param entry [Patches::Entry] The patch run.
        # @param op [Patches::Op] The operation.
        # @yield The operation.
        def self.guarded(entry, op)
          return if Patches.off?(entry.patch, entry.root)

          yield
        rescue StandardError => e
          Patches.switch_off(entry.patch, entry.root, op, e)
        end
        private_class_method :guarded

        # Applies one operation of a patch run on a window or a command.
        #
        # @param window [Window_Base] The window.
        # @param list [Array<Hash>, nil] Its command list.
        # @param op [Patches::Op] The operation.
        # @param entry [Patches::Entry] The patch run.
        # @param target [Window_Base, CommandPart] The patch's target.
        # @param state [Hash] What the patches did so far.
        def self.apply(window, list, op, entry, target, state)
          raise MarkupError, "replace takes no game window; draw your own in its place with UI.replace_window" if op.kind == :replace

          commands = op.paths ? matched(window, list, op, entry, target, state) : nil
          on_window = op.paths.nil? && target.equal?(window)
          case op.kind
          when :set
            on_window ? set_window(window, op, entry, state) : each_command(commands, target) { |found| set_command(found, op, entry, state) }
          when :hide
            on_window ? state[:sets][:hidden] = true : each_command(commands, target) { |found| state[:hides] << found[:symbol] }
          when :on
            wrap(window, op, entry, on_window ? :window : :command, on_window ? nil : commands || [target.entry], state)
          when :rows
            raise MarkupError, "rows changes the rows of #{describe(window)} itself; t.rows takes no selector there" unless on_window
            raise MarkupError, "#{describe(window)} has no rows" unless window.respond_to?(:draw_item)

            list ? command_rows(list, op, state) : state[:row_ops] << [op, entry]
          else
            add(window, list, op, entry, target, commands, state)
          end
        end
        private_class_method :apply

        # Runs the block of rows on a command list, whose answer becomes the list. Each row tells its
        # shown name and its text in the game's list; a row answered with another name keeps the
        # game's text in the list and shows the name in its place. An answer that changed the commands
        # has the window grey them as the framework does.
        #
        # @param list [Array<Hash>] The command list.
        # @param op [Patches::Op] The operation.
        # @param state [Hash] What the patches did so far.
        # @raise [MarkupError] The block answered no commands, or a look that does not fit.
        def self.command_rows(list, op, state)
          before = list.map { |each| shown_row(each) }
          changed = op.block.call(list.map { |each| shown_row(each) })
          unless changed.is_a?(Array) && changed.all? { |each| each.is_a?(Hash) && each[:symbol] }
            raise MarkupError, "the block of rows answers the commands as an Array of { name:, symbol:, enabled: }, not #{Declarations.show(changed)}"
          end

          changed.each { |row| (COMMAND_LOOKS + [:name]).each { |key| ROW.check(key, row[key]) if row.key?(key) } }
          list.replace(changed.map { |row| entry_of(row) })
          state[:greys] = true if changed != before
        end
        private_class_method :command_rows

        # Tells a command's entry as the block of rows gets it: the name it shows and its text in the
        # game's list.
        #
        # @param entry [Hash] The entry in the window's list.
        # @return [Hash] The row.
        def self.shown_row(entry)
          row = entry.reject { |key, _value| key == SHOWN_NAME }
          row.merge(:name => shown_name(entry), GAME_NAME => entry[:name])
        end
        private_class_method :shown_row

        # Tells the entry of a row the block of rows answered: a row of the game's list keeps its text
        # there and shows another name in its place; a row the block made has its name for its text.
        #
        # @param row [Hash] The row.
        # @return [Hash] The entry.
        def self.entry_of(row)
          return row unless row.key?(GAME_NAME)

          entry = row.reject { |key, _value| key == GAME_NAME }
          return entry if row[:name] == row[GAME_NAME]

          entry.merge(:name => row[GAME_NAME], SHOWN_NAME => row[:name])
        end
        private_class_method :entry_of

        # Runs the block of rows on the rows of a list window, each { index: } and the looks the
        # patches before gave it.
        #
        # @param window [Window_Selectable] The window.
        # @param op [Patches::Op] The operation.
        # @param rows [Array<Hash>] The rows.
        # @return [Array<Hash>] The rows the block answered.
        # @raise [MarkupError] The block answered no rows, or a look that does not fit.
        def self.list_rows(window, op, rows)
          changed = op.block.call(rows.map { |each| each.dup })
          unless changed.is_a?(Array) && changed.all? { |each| each.is_a?(Hash) && each[:index].is_a?(Integer) }
            raise MarkupError, "the block of rows answers the rows of #{describe(window)} as an Array of { index:, name_color:, grey:, ... }, not #{Declarations.show(changed)}"
          end

          changed.each { |row| row.each { |key, value| ROW.check(key, value) unless key == :index } }
          changed
        end
        private_class_method :list_rows

        # Lists the commands an operation's selector names inside its target, and logs once a
        # selector that names none.
        #
        # @param window [Window_Base] The window.
        # @param list [Array<Hash>, nil] Its command list.
        # @param op [Patches::Op] The operation.
        # @param entry [Patches::Entry] The patch run.
        # @param target [Window_Base, CommandPart] The patch's target.
        # @param state [Hash] What the patches did so far.
        # @return [Array<Hash>] The commands' entries.
        def self.matched(window, list, op, entry, target, state)
          found = []
          if target.equal?(window) && list
            list.each { |each| found << each if op.paths.any? { |steps| steps.size == 1 && fits_command?(window, each, steps[0], state) } }
          end
          return found unless found.empty?

          there = list ? list.map { |each| "##{each[:symbol]}" }.first(Patches::MOST_NAMED) : []
          near = op.paths.last.last.ids.empty? ? nil : Declarations.nearest("##{op.paths.last.last.ids.first[1]}", there)
          log_once([:nothing, entry.patch.seq, op.index], "#{entry.patch.mod}#{op.site ? " (#{op.site})" : ''}: #{op.kind} #{op.text.inspect} matches nothing inside " \
                                                          "#{describe(target)}#{near ? "; did you mean #{near}?" : ''}#{there.empty? ? '' : "; there: #{there.join(', ')}"}")
          found
        end
        private_class_method :matched

        # Runs a block on each command an operation names, or on the command the patch targets.
        #
        # @param commands [Array<Hash>, nil] The commands its selector named, nil for none given.
        # @param target [Window_Base, CommandPart] The patch's target.
        # @yieldparam entry [Hash] A command's entry.
        def self.each_command(commands, target)
          (commands || (target.is_a?(CommandPart) ? [target.entry] : [])).each { |found| yield found }
        end
        private_class_method :each_command

        # Sets params on a command: its text, whether it can be picked or shows, its icon and badge;
        # two mods setting the same param are logged once. A param other than one that hides it has
        # the window grey its commands as the framework does.
        #
        # @param found [Hash] The command's entry.
        # @param op [Patches::Op] The operation.
        # @param entry [Patches::Entry] The patch run.
        # @param state [Hash] What the patches did so far.
        def self.set_command(found, op, entry, state)
          params = op.values[0]
          params.each do |name, value|
            raise MarkupError, "set cannot change #{name}: of a command; #{FIXED[name]}" if FIXED.key?(name)

            Declarations[:command].check(name, value)
          end
          symbol = found[:symbol]
          state[:greys] = true unless (params.keys - HIDING).empty?
          params.each do |name, value|
            conflict(symbol, name, entry.patch.mod, state)
            case name
            when :text then found[:name] = live(value).to_s
            when :disabled then found[:enabled] = !live(value)
            when :visible then state[:hides] << symbol unless live(value)
            when :if then state[:hides] << symbol unless gate(value)
            else (state[:looks][symbol] ||= {})[name] = value
            end
          end
        end
        private_class_method :set_command

        # Keeps the params a patch sets on a window itself, after checking them as markup is.
        #
        # @param window [Window_Base] The window.
        # @param op [Patches::Op] The operation.
        # @param entry [Patches::Entry] The patch run.
        # @param state [Hash] What the patches did so far.
        def self.set_window(window, op, entry, state)
          params = op.values[0]
          params.each { |name, value| WINDOW.check(name, value) }
          params.each do |name, value|
            conflict(nil, name, entry.patch.mod, state)
            state[:sets][name] = value
          end
          movable(window.class) if params[:movable]
          hook_cancel(window.class) if params[:cancel]
          hook_amount(window.class) if params[:amount]
        end
        private_class_method :set_window

        # Hooks the update of a window class a patch sets cancel: on, once, under a tag of its own,
        # since a second registration of TAG would take the place of the patches' update hook.
        #
        # @param klass [Class] The class.
        def self.hook_cancel(klass)
          return if (@cancel_classes ||= {})[klass]

          @cancel_classes[klass] = true
          Hooks.around(klass, :update, CANCEL_TAG, nil, :lend => true) { |window, _args, original| Mod_Framework::UI::Engine::GameWindows.cancel_as_ok(window, original) }
        end
        private_class_method :hook_cancel

        # Hooks the update of a window class a patch sets amount: on, once, under a tag of its own,
        # so the pointer on such a window presses the buttons of an amount (GameMouse.amount_update).
        #
        # @param klass [Class] The class.
        def self.hook_amount(klass)
          return if (@amount_classes ||= {})[klass]

          @amount_classes[klass] = true
          Hooks.around(klass, :update, AMOUNT_TAG, nil, :lend => true) { |window, _args, original| Mod_Framework::UI::Engine::GameMouse.amount_update(window, original) }
        end
        private_class_method :hook_amount

        # Runs a window's update with confirm pressed while cancel or Numpad 0 goes down on it, where
        # a patch set cancel: :ok, so a window that reads only confirm, such as a result line, has
        # the cancel way out; logged once per class.
        #
        # @param window [Window_Base] The window.
        # @param original [Hooks::Original] Runs the update.
        # @return [Object] What the update returns.
        def self.cancel_as_ok(window, original)
          state = window.instance_variable_get(:@mf_patch_state)
          return original.call unless state && state[:sets][:cancel] == :ok && window.active && GamePanes.shown?(window) && UI.cancel?

          log_once([:cancel_ok, window.class], "cancel on a #{window.class} does what confirm does, as a patch set")
          Buttons.press(:C)
          begin
            original.call
          ensure
            Buttons.release(:C)
          end
        end

        # Lets the player move the windows of a game window class with Alt, their place kept under
        # the class's place_id: adopts the class once, so a patch's movable on a class the framework
        # made movable already finds that adoption.
        #
        # @param klass [Class] The game window class.
        # @param options [Hash] More options of the adoption, see Adopt.adopt; only the first call
        #   for a class adopts it.
        # @return [Adopted] The class's adoption.
        def self.movable(klass, options = {})
          (@movable ||= {})[klass] ||= Adopt.adopt(klass, options.merge(:movable => true, :id => place_id(klass)))
        end

        # Tells the id the place of the windows of a class the player may move is kept under.
        #
        # @param klass [Class] The game window class.
        # @return [Symbol] The id, such as :game_Window_TitleCommand.
        def self.place_id(klass)
          @place_ids[klass] ||= :"game_#{klass.name}"
        end
        private_class_method :place_id

        # Logs, once, two mods that set the same param of a command or a window.
        #
        # @param symbol [Symbol, nil] The command's symbol, nil for the window.
        # @param name [Symbol] The param.
        # @param mod [String] The mod setting it now.
        # @param state [Hash] What the patches did so far.
        def self.conflict(symbol, name, mod, state)
          first = state[:set_by][[symbol, name]]
          state[:set_by][[symbol, name]] = mod
          return if first.nil? || first == mod

          what = symbol ? "#{COMMAND} ##{symbol}" : "the window"
          log_once([:conflict, symbol, name, first, mod], "#{first} and #{mod} both set #{name}: of #{what}; #{mod} loaded last, so its value is used")
        end
        private_class_method :conflict

        # Adds the commands of an operation's markup before, after or inside what it names; a window
        # that shows one greys its commands as the framework does.
        #
        # @param window [Window_Base] The window.
        # @param list [Array<Hash>, nil] Its command list.
        # @param op [Patches::Op] The operation.
        # @param entry [Patches::Entry] The patch run.
        # @param target [Window_Base, CommandPart] The patch's target.
        # @param commands [Array<Hash>, nil] The commands its selector named.
        # @param state [Hash] What the patches did so far.
        def self.add(window, list, op, entry, target, commands, state)
          raise MarkupError, "#{describe(window)} has no commands, so #{op.kind} adds nothing; set its params or replace it with UI.replace_window" unless list

          inside = [:prepend, :append].include?(op.kind)
          if commands.nil? && target.equal?(window)
            raise MarkupError, "#{op.kind} cannot add commands beside #{describe(window)} itself; add them inside it with prepend or append" unless inside
          elsif inside
            raise MarkupError, "#{op.kind} adds commands inside the window; a command holds none, so add them after it"
          end

          made = Patches.build(op, entry, nil)
          made.each do |node|
            raise MarkupError, "#{op.kind} in #{describe(window)} takes command markup, not #{node.component? ? node.type.name : node.type}" unless node.type == :command
          end
          anchors = commands || (target.is_a?(CommandPart) ? [target.entry] : [])
          place = case op.kind
                  when :prepend then 0
                  when :append then list.size
                  when :before then anchors.empty? ? nil : list.index(anchors.first)
                  else anchors.empty? ? nil : list.index(anchors.last) + 1
                  end
          return if place.nil?

          made.each do |node|
            command = added_command(window, list, node, entry, state)
            next unless command

            list.insert(place, command)
            place += 1
            state[:greys] = true
          end
        end
        private_class_method :add

        # Makes the entry of a command a patch adds, nil while its if: or visible: keeps it off the
        # list or the list holds its symbol already, which is logged once.
        #
        # @param window [Window_Base] The window.
        # @param list [Array<Hash>] The command list.
        # @param node [Node] The command's markup.
        # @param entry [Patches::Entry] The patch run.
        # @param state [Hash] What the patches did so far.
        # @return [Hash, nil] The entry.
        def self.added_command(window, list, node, entry, state)
          params = node.params
          symbol = params[:id].to_sym
          if list.any? { |each| each[:symbol] == symbol }
            log_once([:taken, entry.patch.seq, symbol], "#{entry.patch.mod}#{node.site ? " (#{node.site})" : ''}: #{describe(window)} has a command ##{symbol} already, so the one added is left out")
            return nil
          end
          state[:added][symbol] = { :node => node, :mod => entry.patch.mod }
          look = {}
          look[:icon] = params[:icon] if params[:icon]
          look[:badge] = params[:badge] if params.key?(:badge)
          look[:badge_color] = params[:badge_color] if params[:badge_color]
          state[:looks][symbol] = look unless look.empty?
          return nil if (params.key?(:if) && !gate(params[:if])) || (params.key?(:visible) && !live(params[:visible]))

          disabled = params.key?(:disabled) && live(params[:disabled])
          { :name => live(params[:text]).to_s, :symbol => symbol, :enabled => !disabled, :ext => nil }
        end
        private_class_method :added_command

        # Keeps the handlers a patch wraps around a command's pick or the window's cancel.
        #
        # @param window [Window_Base] The window.
        # @param op [Patches::Op] The operation.
        # @param entry [Patches::Entry] The patch run.
        # @param kind [Symbol] :window or :command.
        # @param commands [Array<Hash>, nil] The commands, nil for the window.
        # @param state [Hash] What the patches did so far.
        def self.wrap(window, op, entry, kind, commands, state)
          event = op.values[0]
          unless EVENTS[kind].include?(event)
            names = EVENTS[kind].map { |name| ":#{name}" }.join(', ')
            near = Declarations.nearest(event, EVENTS[kind])
            raise MarkupError, "#{kind == :window ? describe(window) : 'a game command'} has no event :#{event}#{near ? "; did you mean :#{near}?" : ''}; it has #{names}"
          end
          symbols = kind == :window ? [:cancel] : commands.map { |each| each[:symbol] }
          symbols.each { |symbol| (state[:wraps][symbol] ||= []) << [op, entry] }
        end
        private_class_method :wrap

        # Makes the handler a patch wraps around one of a window's handlers.
        #
        # @param op [Patches::Op] The operation.
        # @param entry [Patches::Entry] The patch run.
        # @param window [Window_Base] The window.
        # @param symbol [Symbol] The handler's symbol.
        # @param below [Proc] Runs the handler it wraps.
        # @return [Proc] The handler, which takes the event's values.
        def self.wrapper(op, entry, window, symbol, below)
          what = symbol == :cancel ? "#{name_of(window)}" : "#{COMMAND} ##{symbol} of #{name_of(window)}"
          lambda do |values|
            original = Patches::Original.new { |args| below.call(args) }
            answer = Patches.wrapper_answer(op, entry, what, original, values)
            window.activate if !original.called? && window.respond_to?(:activate) && !window.disposed?
            answer
          end
        end
        private_class_method :wrapper

        # Gives a window the handlers of the commands patches added that it lacks.
        #
        # @param window [Window_Base] The window.
        # @param state [Hash] What the patches did.
        def self.install_handlers(window, state)
          return unless window.respond_to?(:set_handler) && window.respond_to?(:handle?) && window.instance_variable_get(:@handler)

          state[:added].each_key do |symbol|
            window.set_handler(symbol, lambda { Mod_Framework::UI::Engine::GameWindows.pick(window, symbol) }) unless window.handle?(symbol)
          end
        end
        private_class_method :install_handlers

        # Runs the patches on a window anew: a command window makes its list again, any other runs
        # the patches on itself and draws its rows again where they take looks or took them, unless
        # they still wait to be drawn (made).
        #
        # @param window [Window_Base] The window.
        def self.catch_up(window)
          if command_window?(window) && window.respond_to?(:refresh)
            window.refresh
          else
            looked = window.instance_variable_get(:@mf_row_looks)
            run_patches(window, nil)
            Rows.forget(window)
            redraw = !window.instance_variable_get(:@mf_patch_state)[:row_ops].empty? || (looked && !looked.empty?)
            window.refresh if redraw && !Rows.left_out?(window) && window.respond_to?(:refresh)
          end
          follow_list(window)
        end
        private_class_method :catch_up

        # Follows a command list the patches changed on a window made before: its handlers, its
        # height and its cursor, and the params set on it.
        #
        # @param window [Window_Base] The window.
        def self.follow_list(window)
          state = window.instance_variable_get(:@mf_patch_state)
          return unless state

          install_handlers(window, state)
          Hidden.follow(window, :hide, state[:sets][:hidden])
          follow_height(window, state)
          list = window.instance_variable_get(:@list)
          window.select([list.size - 1, 0].max) if list.is_a?(Array) && window.respond_to?(:index) && window.index >= list.size
          keep_sets(window)
        end
        private_class_method :follow_list

        # Grows or shrinks a command window by the rows the patches added or took away, from the height
        # the game gave it for its own commands, so a window whose row count they left alone keeps the
        # game's height.
        #
        # @param window [Window_Base] The window.
        # @param state [Hash] What the patches did to its list just made.
        def self.follow_height(window, state)
          base = state.delete(:game_height)
          return if base.nil? || state[:sets][:height]

          height = base + state[:rows] * window.item_height
          window.height = height unless height == window.height
          window.instance_variable_set(:@mf_rows, state[:rows] == 0 ? nil : [state[:rows], height])
        end
        private_class_method :follow_height

        # Tells the height a command window has for the game's own commands, before the patches
        # change its list: the game's own height, less the rows the patches added last time while
        # the game kept the height they gave it.
        #
        # @param window [Window_Base] The window.
        # @return [Integer, nil] The height, nil for a window without rows.
        def self.game_height(window)
          return nil unless window.respond_to?(:item_height)
          return window.height if window.respond_to?(:window_height) && window.height == window.window_height

          kept = window.instance_variable_get(:@mf_rows)
          kept && kept[1] == window.height ? window.height - kept[0] * window.item_height : window.height
        end
        private_class_method :game_height

        # Notes the rows the patches added to a command window's list as it was made, which its height
        # holds when the game sized it to its commands.
        #
        # @param window [Window_Base] The window.
        def self.note_rows(window)
          state = window.instance_variable_get(:@mf_patch_state)
          rows = state && state[:rows]
          return if rows.nil? || rows == 0 || !window.respond_to?(:window_height) || window.height != window.window_height

          window.instance_variable_set(:@mf_rows, [rows, window.height])
        end
        private_class_method :note_rows

        # Puts a window where the params a patch set on it say, after the game or its scene moved it,
        # except where the player moved it.
        #
        # @param window [Window_Base] The window.
        def self.keep_sets(window)
          state = window.instance_variable_get(:@mf_patch_state)
          sets = state ? state[:sets] : nil
          return if sets.nil? || sets.empty?

          KeyHelp.note(window, sets)
          window.opacity = sets[:opacity] if sets[:opacity] && window.opacity != sets[:opacity]
          resize(window, sets[:width] || window.width, sets[:height] || window.height) if sets[:width] || sets[:height]
          return lay_over(window, sets[:cover]) if sets[:cover]

          player_placed = sets[:movable] && (Layout.moved?(place_id(window.class)) || Layout.arranging?)
          if sets[:at] && !player_placed
            move(window, sets[:at][0], sets[:at][1])
          elsif sets[:anchor] && !player_placed
            at = Builtins::ZONES.index(sets[:anchor])
            move(window, zone_side(at % 3, Graphics.width - window.width), zone_side(at / 3, Graphics.height - window.height))
          end
          if sets.key?(:theme)
            theme = sets[:theme] == Theme::GAME_WINDOWS ? false : Theme.carried(sets[:theme])
            window.ui_theme = theme unless window.respond_to?(:ui_theme) && window.ui_theme == theme
          end
        end
        private_class_method :keep_sets

        # Lays a window exactly over a part of the framework, such as a pane of a redrawn screen, while
        # the part shows; logged once for each window and part.
        #
        # @param window [Window_Base] The window.
        # @param selector [String] The part, such as "#mf_status_content".
        def self.lay_over(window, selector)
          part = Placement.find(selector)
          rect = part.is_a?(Component) && part.shown? ? part.rect : nil
          return unless rect

          from = Screen::Layer.in_ui { Screen::Layer.space_share }
          to = Screen::Layer.share_of(window)
          resize(window, Screen::Layer.between(rect.width, from, to), Screen::Layer.between(rect.height, from, to))
          move(window, Screen::Layer.between(rect.x, from, to), Screen::Layer.between(rect.y, from, to))
          return if window.instance_variable_get(:@mf_laid_over) == selector

          window.instance_variable_set(:@mf_laid_over, selector)
          log_once([:lay_over, window.class, selector], "#{window.class} lies over #{selector}")
        end
        private_class_method :lay_over

        # Moves a window to a place unless it lies there.
        #
        # @param window [Window_Base] The window.
        # @param x [Integer] Its left.
        # @param y [Integer] Its top.
        def self.move(window, x, y)
          window.x = x unless window.x == x
          window.y = y unless window.y == y
        end
        private_class_method :move

        # Sizes a window and draws its contents anew.
        #
        # @param window [Window_Base] The window.
        # @param width [Integer] The width.
        # @param height [Integer] The height.
        def self.resize(window, width, height)
          return if width == window.width && height == window.height

          window.width = width
          window.height = height
          window.create_contents if window.respond_to?(:create_contents)
          window.refresh if window.respond_to?(:refresh)
        end
        private_class_method :resize

        # Tells where a window starts along one side of a zone of the screen, flush with the screen's
        # edges there.
        #
        # @param step [Integer] The zone's place along that side: 0 at its start, 1 in its middle, 2
        #   at its end.
        # @param room [Integer] The screen's size along that side less the window's.
        # @return [Integer] The pixels from the screen's edge.
        def self.zone_side(step, room)
          step * room / 2
        end
        private_class_method :zone_side

        # Reads a value that may be a lambda without arguments.
        #
        # @param value [Object] The value.
        # @return [Object] The value, the lambda's answer for a lambda.
        def self.live(value)
          value.is_a?(Proc) ? value.call : value
        end
        private_class_method :live

        # Asks a command's if: gate, a failing gate counting as false.
        #
        # @param gate [Proc, Symbol] The gate, or :map_free.
        # @return [Boolean] Whether the command shows.
        def self.gate(gate)
          answer = gate == Root::MAP_FREE ? UI::Game.map_free? : gate.call
          answer == true
        rescue => e
          Errors.report(e, "the if: of a game command")
          false
        end
        private_class_method :gate

        # Names a window by its class.
        #
        # @param window [Window_Base] The window.
        # @return [String] The name.
        def self.name_of(window)
          window.class.name.to_s
        end
        private_class_method :name_of

        # Writes a mod's name as the log does.
        #
        # @param name [String, nil] The name.
        # @return [String] The name with spaces, in lower case.
        def self.plain(name)
          name.to_s.tr("_", " ").downcase
        end
        private_class_method :plain

        # Keeps a game window hidden while a patch hides it or a component draws in its place, and
        # tells the game's own scripts whether the window would show, so they work as before.
        module Hidden
          # The variables a window keeps what it shows beside its frame in, which hide_back hides.
          BACKS = [:@back_sprite, :@background, :@contents_viewport]

          # What a window's visible answers for a hidden window: what the game set, but for a class with a
          # visible of its own, such as Equip Info's gems, which show while one of the four windows they
          # keep does.
          GAME_VISIBLE = "return @mf_game_visible if @mf_hidden && !@mf_hidden.empty? && !::Mod_Framework::UI::Engine::GameWindows::Hidden.teller?(self)"

          # The reasons of a window hidden because a component draws it, so the player sees what it draws.
          DRAWN = [:followed, :replaced]

          # The reasons of a window hidden with every component that draws it, such as by a map shown over
          # the battle.
          COVERED = [:map]

          @classes = {}

          # The game's classes that tell by themselves whether they show, by a visible of their own.
          @tellers = []

          # Hooks a class's visible and visible=, once, unless it inherits them from a class hooked
          # before, and the visible= of the game's frameless type where the class is of that type.
          #
          # @param klass [Class] The class.
          def self.install(klass)
            return if @classes[klass]

            @classes[klass] = true
            install_frameless if defined?(::Window::NoFrame) && klass.include?(::Window::NoFrame)
            owner = klass.instance_method(:visible).owner
            return if owner != klass && @classes[owner]

            @tellers << owner if owner < ::Window_Base
            Hooks.around(klass, :visible=, TAG, nil, :lend => true) { |window, args, original| Mod_Framework::UI::Engine::GameWindows::Hidden.set(window, args[0], original) }
            Hooks.inline(klass, :visible, TAG, :before => GAME_VISIBLE)
          end

          # Hooks the visible= of the game's frameless window type, once.
          #
          # @remarks Its visible= shows its background sprite after the window's own visible=, which a
          #   class hooked before only reaches through super, so the sprite would show past that hook.
          def self.install_frameless
            return if @frameless

            @frameless = true
            Hooks.around(::Window::NoFrame, :visible=, TAG, nil, :lend => true) { |window, args, original| Mod_Framework::UI::Engine::GameWindows::Hidden.set(window, args[0], original) }
          end

          # Hides a window for a reason, or shows it again once no reason is left.
          #
          # @param window [Window_Base] The window.
          # @param reason [Symbol] :hide, :replaced, :covered or :followed.
          # @param on [Boolean, nil] Whether that reason holds.
          def self.follow(window, reason, on)
            reasons = window.instance_variable_get(:@mf_hidden) || []
            return if reasons.include?(reason) == (on ? true : false)

            if on
              window.instance_variable_set(:@mf_game_visible, window.visible) if reasons.empty?
              window.instance_variable_set(:@mf_hidden, reasons + [reason])
            else
              window.instance_variable_set(:@mf_hidden, reasons - [reason])
            end
            window.visible = window.instance_variable_get(:@mf_game_visible)
            GameDrawing.follow_sight(window)
          end

          # Tells whether a window is kept hidden.
          #
          # @param window [Window_Base] The window.
          # @return [Boolean] Whether it is.
          def self.hidden?(window)
            reasons = window.instance_variable_get(:@mf_hidden)
            !reasons.nil? && !reasons.empty?
          end

          # Tells whether a window is kept hidden and no component the player sees draws it either.
          #
          # @param window [Window_Base] The window.
          # @return [Boolean] Whether it is.
          def self.out_of_sight?(window)
            return false unless hidden?(window)

            reasons = window.instance_variable_get(:@mf_hidden)
            !(reasons & COVERED).empty? || (reasons & DRAWN).empty?
          end

          # Sets a window's visible: a hidden window keeps what the game set for later and stays
          # hidden.
          #
          # @remarks A class's visible= may reach a second hooked one through super, such as a
          #   frameless window's, so only the first call holds what the game sets.
          # @param window [Window_Base] The window.
          # @param value [Boolean] What the game sets.
          # @param original [Proc] Sets it.
          # @return [Object] What setting it returns.
          def self.set(window, value, original)
            return original.call(value) if !hidden?(window) || window.instance_variable_get(:@mf_setting_visible)

            window.instance_variable_set(:@mf_game_visible, value)
            window.instance_variable_set(:@mf_setting_visible, true)
            begin
              set_hidden(window, value, original)
            ensure
              window.instance_variable_set(:@mf_setting_visible, false)
            end
          end

          # Sets the visible of a window that is kept hidden, which stays hidden.
          #
          # @remarks A window hidden only because a part draws it gets the game's value and is then
          #   hidden past its own visible=, since a window that hands its visible on to the windows it
          #   holds, such as the game's question box, would else hand them false as the game's value.
          # @param window [Window_Base] The window.
          # @param value [Boolean] What the game sets.
          # @param original [Proc] Sets it.
          # @return [Object] What setting it returns.
          def self.set_hidden(window, value, original)
            reasons = window.instance_variable_get(:@mf_hidden)
            return original.call(false) unless reasons.size == 1 && reasons[0] == :followed && native_visible(window)

            result = original.call(value)
            native_visible(window).call(false)
            hide_back(window)
            result
          end
          private_class_method :set_hidden

          # Hands out the engine's own visible= of a window, bound to it once.
          #
          # @param window [Window_Base] The window.
          # @return [Method, nil] The method, nil where the engine's Window has none.
          def self.native_visible(window)
            bound = window.instance_variable_get(:@mf_native_visible)
            return bound if bound

            @native ||= defined?(::Window) && ::Window.method_defined?(:visible=) ? ::Window.instance_method(:visible=) : false
            @native ? window.instance_variable_set(:@mf_native_visible, @native.bind(window)) : nil
          end

          # Hides what a drawn window shows of the game's beside its frame: its background sprite,
          # such as the dark strip of the message or of the battle's log, its background, such as the
          # darkening behind the poker's rules, and the viewport of its pages, such as the backlog's;
          # the framework's view draws the window's own background.
          #
          # @param window [Window_Base] The window.
          def self.hide_back(window)
            BACKS.each do |name|
              back = window.instance_variable_get(name)
              back.visible = false if back.respond_to?(:visible=) && !UI.freed?(back) && back.visible
            end
          end

          # Tells whether a window is of a class that tells by itself whether it shows.
          #
          # @param window [Window_Base] The window.
          # @return [Boolean] Whether it is.
          def self.teller?(window)
            @tellers.any? { |klass| window.is_a?(klass) }
          end
        end

        # Draws a row of a game list window in its look while the game draws it on its own bitmap:
        # the name in its color and text, the texts, faces and icons greyed, and a line along its top.
        module Rows
          # The methods of the game's windows that draw a character's name, such as draw_actor_name
          # and Paradox's draw_actor_name_ex.
          NAMING = /\Adraw_actor_name/

          # How thick a line above a row is, in pixels.
          LINE = 2

          # A row as it draws in its look: the look, the row's index, the greyed palette of a grey
          # row, whether the row is a command's, and how many methods drawing a name it is inside.
          Drawing = Struct.new(:look, :index, :grey, :command, :naming)

          # Tells whether a row of a list window has a look.
          #
          # @param row [Hash] The row, as the block of rows answered it.
          # @return [Boolean] Whether it has.
          def self.look?(row)
            Builtins::GAME_ROW.keys.any? { |key| row[key] }
          end

          # Draws a row in its look, once: a row drawn inside another, such as by a hooked method a
          # subclass calls with super, draws as the outer one does.
          #
          # @param window [Window_Selectable] The window.
          # @param index [Integer] The row.
          # @yield Draws the row as the game does.
          # @return [Object] What the drawing returns.
          def self.drawing(window, index)
            return yield if window.instance_variable_get(:@mf_row_look)

            look = look_at(window, index)
            return yield unless look

            grey = look[:grey] ? Theme.greyed_for(window) : nil
            window.instance_variable_set(:@mf_row_look, Drawing.new(look, index, grey, GameWindows.command_window?(window), 0))
            begin
              drawn = yield
            ensure
              window.instance_variable_set(:@mf_row_look, nil)
            end
            line(window, index, look[:line_above]) if look[:line_above]
            drawn
          end

          # Lets go of a list window's looks, so they are worked out anew as it draws its rows.
          #
          # @param window [Window_Selectable] The window.
          def self.forget(window)
            window.instance_variable_set(:@mf_row_looks, nil)
          end

          # Has a list window leave out drawing all its rows while it is made, or draw them again.
          #
          # @param window [Window_Selectable] The window.
          # @param on [Boolean] Whether it leaves them out.
          def self.wait(window, on = true)
            window.instance_variable_set(:@mf_rows_wait, on)
          end

          # Tells whether a list window left out drawing its rows and has not drawn them since.
          #
          # @param window [Window_Base] The window.
          # @return [Boolean] Whether it did.
          def self.left_out?(window)
            window.instance_variable_get(:@mf_rows_left_out) ? true : false
          end

          # Draws all rows of a list window, their looks worked out anew once for them all; leaves them
          # out while they wait for the window's patches.
          #
          # @param window [Window_Selectable] The window.
          # @param original [Proc] Draws the rows as the game does.
          # @return [Object] What the drawing returns.
          def self.drawing_all(window, original)
            waits = window.instance_variable_get(:@mf_rows_wait)
            window.instance_variable_set(:@mf_rows_left_out, waits)
            return if waits

            forget(window)
            window.instance_variable_set(:@mf_drawing_rows, true)
            begin
              original.call
            ensure
              window.instance_variable_set(:@mf_drawing_rows, nil)
            end
          end

          # Sets the color of what a row draws: a name in its name color, and in a grey row every
          # color greyed and opaque.
          #
          # @param window [Window_Base] The window.
          # @param args [Array] The color and whether it is enabled.
          # @param original [Proc] Sets it as the game does.
          # @return [Object] What setting it returns.
          def self.change_color(window, args, original)
            row = window.instance_variable_get(:@mf_row_look)
            return original.call if row.nil? || args.empty?

            named = row.look[:name_color] && (row.command || row.naming > 0)
            return original.call unless named || row.grey

            color = named ? GameWindows.row_color(window, row.index, row.look[:name_color]) : args[0]
            row.grey ? original.call(row.grey.drawn_text(color), true) : original.call(color, *args[1..-1])
          end

          # Draws a text of a row: the name a row's look gives in place of the character's, and the
          # name a command's row shows in place of its text.
          #
          # @param window [Window_Base] The window.
          # @param args [Array] A rectangle, the text and its alignment, or x, y, width, height, the
          #   text and its alignment.
          # @param original [Proc] Draws it as the game does.
          # @return [Object] What drawing it returns.
          def self.draw_text(window, args, original)
            row = window.instance_variable_get(:@mf_row_look)
            place = args[0].is_a?(Rect) ? 1 : 4
            name = row && shown_name(row, args[place])
            return original.call unless name

            args = args.dup
            args[place] = name
            original.call(*args)
          end

          # Tells the name a row shows in place of a text it draws: a command's shown name in place
          # of its text, a character's in place of the texts its naming methods draw.
          #
          # @param row [Drawing] The row.
          # @param text [Object] The text drawn.
          # @return [String, nil] The name; nil to draw the text as it is.
          def self.shown_name(row, text)
            if row.command
              shown = row.look[GameWindows::SHOWN_NAME]
              return shown && text.to_s == row.look[:name].to_s ? shown.to_s : nil
            end
            row.naming > 0 && row.look[:name] ? row.look[:name].to_s : nil
          end
          private_class_method :shown_name

          # Draws an icon of a row, in a grey row from its greyed copy.
          #
          # @param window [Window_Base] The window.
          # @param args [Array] The icon, its left and top, and whether it is enabled.
          # @param original [Proc] Draws it as the game does.
          # @return [Object] What drawing it returns.
          def self.draw_icon(window, args, original)
            row = window.instance_variable_get(:@mf_row_look)
            return original.call unless row && row.grey

            source, part = Screen::Layer.in_space_of(window) { row.grey.icon_source(args[0]) }
            window.contents.blt(args[1], args[2], source, part)
          end

          # Draws a face of a row, in a grey row from its greyed copy.
          #
          # @param window [Window_Base] The window.
          # @param args [Array] The face sheet's name, the face's index, its left and top, and
          #   whether it is enabled.
          # @param original [Proc] Draws it as the game does.
          # @return [Object] What drawing it returns.
          def self.draw_face(window, args, original)
            row = window.instance_variable_get(:@mf_row_look)
            return original.call unless row && row.grey

            name, face, x, y = args
            side = Picture::FACE_SIDE
            part = Rect.new(face % Picture::FACES_PER_ROW * side, face / Picture::FACES_PER_ROW * side, side, side)
            source, whole = Screen::Layer.in_space_of(window) { row.grey.face_source(name, part) }
            window.contents.blt(x, y, source, whole)
          end

          # Runs a method that draws a character's name, the texts it draws counting as the name.
          #
          # @param window [Window_Base] The window.
          # @param original [Proc] Runs it as the game does.
          # @return [Object] What it returns.
          def self.naming(window, original)
            row = window.instance_variable_get(:@mf_row_look)
            return original.call unless row

            row.naming += 1
            begin
              original.call
            ensure
              row.naming -= 1
            end
          end

          # Tells the look of a row: a command's from its entry, a list window's from the patches'
          # rows.
          #
          # @param window [Window_Selectable] The window.
          # @param index [Integer] The row.
          # @return [Hash, nil] The look, nil for a row without one.
          def self.look_at(window, index)
            unless GameWindows.command_window?(window)
              looks = GameWindows.row_looks(window)
              return looks.empty? ? nil : looks[index]
            end

            entry = window.instance_variable_get(:@list)[index]
            entry && (GameWindows::COMMAND_LOOKS.any? { |key| entry[key] } || entry[GameWindows::SHOWN_NAME]) ? entry : nil
          end
          private_class_method :look_at

          # Draws the line along the top of a row.
          #
          # @param window [Window_Selectable] The window.
          # @param index [Integer] The row.
          # @param color [Object] Its color, as a :color param takes it.
          def self.line(window, index, color)
            rect = window.item_rect(index)
            window.contents.fill_rect(rect.x, rect.y, rect.width, LINE, GameWindows.row_color(window, index, color))
          end
          private_class_method :line
        end

        # Lays out a screen's key help line, the game's Sprite_ShowKey, by the patches on the screen's
        # windows: at the bottom right corner of a window set with key_help: true, left out while a
        # window is set with key_help: false, and without the entries of a window a patch hides whose
        # keys then do nothing.
        module KeyHelp
          extend Logging

          # What starts this script's lines in the log.
          LOG_TAG = "UI"

          # The game windows that work keys of their own in their update, by class name: the method
          # that works them and the end of the key help entry naming them, after its key, which the
          # keybinds may rename. The Party Formation's sort line sorts its companion list with Y.
          KEY_WINDOWS = {
            "Foo::PTEdit::Window_SortEval" => [:process_eval, /:\s*Sort\z/]
          }

          # The game windows of the screen now that a patch set key_help: or hid, as keep_sets saw
          # them.
          @windows = []

          # Whether each window class has keys of its own, see keys_of?.
          @keyed = {}

          # An entry of the game's key help line: its keys, the colon, half or full width, and what
          # they do, such as "D:Display only favorites".
          GAME_ENTRY = /\A([^:\uFF1A]{1,16}?)([:\uFF1A])(.+)\z/m

          # What parts the entries of a game window's key help text: a wide space, or two spaces or
          # more.
          ENTRY_GAP = /\u3000+|\s{2,}/

          # What the screen's key help line said last while a key_help with game: shows it.
          @game_text = nil

          # Hooks the key help line where the game has one.
          def self.start
            return unless defined?(::Sprite_ShowKey) && ::Sprite_ShowKey.method_defined?(:set_text)

            Hooks.around(::Sprite_ShowKey, :set_text, TAG) { |sprite, args, original| Mod_Framework::UI::Engine::GameWindows::KeyHelp.set_text(sprite, args[0], original) }
          end

          # Finds the entry of KEY_WINDOWS of a window class or one of its ancestors.
          #
          # @param klass [Class] The class.
          # @return [Array, nil] The method and the entry's end, nil for a class without keys of its own.
          def self.key_entry(klass)
            found = klass.ancestors.find { |each| each.is_a?(Class) && KEY_WINDOWS[each.name.to_s] }
            found ? KEY_WINDOWS[found.name.to_s] : nil
          end

          # Tells whether a window class or one of its ancestors has keys of its own, see KEY_WINDOWS,
          # worked out once per class.
          #
          # @param klass [Class] The class.
          # @return [Boolean] Whether it has.
          def self.keys_of?(klass)
            known = @keyed[klass]
            known.nil? ? @keyed[klass] = !key_entry(klass).nil? : known
          end

          # Notes a window whose sets name key_help: or hide it, for the screen's key help line.
          #
          # @param window [Window_Base] The window.
          # @param sets [Hash] The params the patches set on it.
          def self.note(window, sets)
            return unless sets.key?(:key_help) || (sets[:hidden] && keys_of?(window.class))
            return if @windows.any? { |each| each.equal?(window) }

            @windows.reject! { |each| each.disposed? }
            @windows << window
          end

          # Works a window's own keys, nothing while a patch hides it, which is logged once for the
          # window.
          #
          # @param window [Window_Base] The window.
          # @param original [Hooks::Original] Works them.
          # @return [Object] What working them returns; nil while hidden.
          def self.keys(window, original)
            return original.call unless hidden?(window)

            unless window.instance_variable_get(:@mf_keys_off)
              window.instance_variable_set(:@mf_keys_off, true)
              log("the keys of #{window.class.name} do nothing while a patch hides it")
            end
            nil
          end

          # Tells whether a patch hides a window.
          #
          # @param window [Window_Base] The window.
          # @return [Boolean] Whether it does.
          def self.hidden?(window)
            Array(window.instance_variable_get(:@mf_hidden)).include?(:hide)
          end
          private_class_method :hidden?

          # Sets the key help line's text, moved to the corner of the window set with key_help: and
          # without the entries of the hidden windows of KEY_WINDOWS; nothing while a window is set
          # with key_help: false.
          #
          # The line draws nothing while a key_help with game: shows it in a window, whose screen frame
          # looks at the line anew once it changed.
          #
          # @param sprite [Sprite_ShowKey] The line.
          # @param text [String, Array<String>, nil] What the screen's key help names.
          # @param original [Hooks::Original] Sets it.
          # @return [Object] What setting it returns.
          def self.set_text(sprite, text, original)
            if Layer.game_key_help?
              SceneViews.windows_changed unless @game_text == text
              @game_text = text
              return original.call("")
            end

            @windows.reject! { |each| each.disposed? }
            return original.call(text) if @windows.empty?

            off = @windows.find { |each| GameWindows.sets(each)[:key_help] == false }
            return original.call(line_off(sprite, off)) if off

            place(sprite)
            original.call(left_out(sprite, text))
          end

          # Leaves a screen's whole key help line out for a window set with key_help: false, logged
          # once for the line.
          #
          # @param sprite [Sprite_ShowKey] The line.
          # @param window [Window_Base] The window.
          # @return [String] The empty text the line draws nothing for.
          def self.line_off(sprite, window)
            unless sprite.instance_variable_get(:@mf_line_off)
              sprite.instance_variable_set(:@mf_line_off, true)
              log("key help of #{::SceneManager.scene.class} left out: #{window.class.name} is set with key_help: false")
            end
            ""
          end
          private_class_method :line_off

          # Forgets what the screen's key help line said, as its scene ends, so a screen without a line
          # of its own shows none.
          def self.scene_ended
            @game_text = nil
          end

          # Tells the entries of the screen's key help line as a key_help with game: shows them, each
          # the game's own text split at its first colon into its keys and what they do, such as "D"
          # and "Display only favorites"; an entry without a colon is its text alone.
          #
          # @return [Array<Hash>] The entries, each { key:, join:, text: } or { text: }.
          def self.game_entries
            entries_of(@game_text.is_a?(Array) ? @game_text.compact : [@game_text])
          end

          # Tells the entries of the key help a game window shows as its text, such as the line at the
          # Library's foot, split at the game's wide spaces and at runs of spaces into entries as
          # game_entries splits them.
          #
          # @param window [Window_Base, nil] The window.
          # @return [Array<Hash>] The entries, none for no window.
          def self.window_entries(window)
            # A text of another encoding than the pattern's, such as bytes read from a file, splits nowhere.
            texts = (GamePanes.text_of(window).split(ENTRY_GAP) rescue [GamePanes.text_of(window)])
            entries_of(texts)
          end

          # Splits texts of the game's key help into entries.
          #
          # @param texts [Array<String>] The texts, each one entry.
          # @return [Array<Hash>] The entries, each { key:, join:, text: } or { text: }.
          def self.entries_of(texts)
            texts.map { |each| each.to_s.strip }.reject { |each| each.empty? }.map do |each|
              # A text of another encoding than the pattern's, such as bytes read from a file, matches nothing.
              found = (GAME_ENTRY.match(each) rescue nil)
              found ? { :key => found[1], :join => found[2], :text => found[3] } : { :text => each }
            end
          end

          # Puts the line at the bottom right corner of the window set with key_help:, drawing it
          # anew where it moved.
          #
          # @param sprite [Sprite_ShowKey] The line.
          def self.place(sprite)
            window = @windows.find { |each| GameWindows.sets(each)[:key_help] }
            return unless window

            corner = [window.x + window.width, window.y + window.height]
            return if sprite.instance_variable_get(:@pos) == corner

            sprite.instance_variable_set(:@pos, corner)
            sprite.z = window.z + 1
            sprite.instance_variable_set(:@text, nil)
            log("key help of #{::SceneManager.scene.class} at the corner of #{window.class.name}: #{corner.inspect}")
          end
          private_class_method :place

          # Leaves the entries of the hidden windows of KEY_WINDOWS out of a key help, each logged once
          # for the line.
          #
          # @param sprite [Sprite_ShowKey] The line.
          # @param text [String, Array<String>, nil] What the screen's key help names.
          # @return [Object] The text without those entries.
          def self.left_out(sprite, text)
            ends = @windows.select { |each| hidden?(each) }.map { |each| key_entry(each.class) }.compact.map { |entry| entry[1] }
            return text if ends.empty?

            texts = text.is_a?(Array) ? text : [text]
            kept = texts.reject do |each|
              hit = each.is_a?(String) && ends.any? { |ending| each =~ ending }
              note_left_out(sprite, each) if hit
              hit
            end
            text.is_a?(Array) ? kept : kept.first.to_s
          end
          private_class_method :left_out

          # Logs a key help entry left out, once for the line.
          #
          # @param sprite [Sprite_ShowKey] The line.
          # @param entry [String] The entry.
          def self.note_left_out(sprite, entry)
            logged = sprite.instance_variable_get(:@mf_left_out) || sprite.instance_variable_set(:@mf_left_out, {})
            return if logged[entry]

            logged[entry] = true
            log("key help of #{::SceneManager.scene.class} leaves out \"#{entry}\": a patch hides its window")
          end
          private_class_method :note_left_out
        end
      end

      # UI.replace_window: a component of a mod draws in a game window's place, and under New Look the
      # framework's WindowView in the place of every other game window of the map and of a screen
      # laid out as on the game's 640x480 screen. The game still makes, opens and closes the window,
      # which only draws nothing while the component shows.
      module ReplacedWindows
        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "UI"

        # The serial a replaced window's refresh bumps, by the window.
        SERIAL = :windows

        # What the hooks of a replaced class register under: a tag of its own, since a second
        # registration of GameWindows::TAG would take the place of the patches' hooks on the class.
        TAG = "Mod Framework replaced game windows"

        # A replacement: the component, its gate and its params, where a mod asked for it, and the
        # largest size it declared for the window, nil for none.
        Rule = Struct.new(:component, :gate, :params, :mod, :site, :size)

        # What the component of a replaced window gets as game_window:, a handle that offers only its
        # documented methods.
        class Facade
          # Makes the handle of a game window.
          #
          # @param window [Window_Base] The window.
          def initialize(window)
            @window = window
          end

          # Tells whether the game's window, or a window it keeps, would show now: visible, its
          # viewport too, open and its contents not faded out.
          #
          # @param name [Symbol, nil] The variable a kept window is kept in, nil for the game's window.
          # @return [Boolean] Whether it would.
          def shown?(name = nil)
            window = name.nil? ? @window : @window.instance_variable_get(:"@#{name}")
            panes = ::Mod_Framework::UI::Engine::GamePanes
            return false unless panes.live?(window)

            window.visible && panes.viewport_shown?(window) && window.openness > 0 &&
              (!window.respond_to?(:contents_opacity) || window.contents_opacity > 0) ? true : false
          end

          # Tells whether the game's window is open whole.
          #
          # @return [Boolean] Whether it is.
          def open?
            !@window.disposed? && @window.openness >= 255
          end

          # Tells how often the game's window drew its contents anew; a render that reads it renders
          # again after each of them.
          #
          # @return [Integer] The count.
          def refreshes
            id = @window.object_id
            serials = ::Mod_Framework::UI::Engine::Serials
            [SERIAL, ::Mod_Framework::UI::Engine::GamePanes::DRAWINGS].map do |name|
              serials.read(name, id)
              serials.serial(name, id)
            end.inject(:+)
          end

          # Finds the game's window itself, or a window it keeps by the variable it keeps it in, such
          # as the message's :name_window, for a part that follows it (game_window:); a render that
          # reads it renders again once the window changes, not as it draws into its contents, which
          # the part shows by itself and refreshes counts.
          #
          # @param name [Symbol, nil] The variable's name, nil for the game's window itself.
          # @return [Window_Base, nil] The window, nil where the game's window keeps none.
          def window(name = nil)
            found = name.nil? ? @window : @window.instance_variable_get(:"@#{name}")
            panes = ::Mod_Framework::UI::Engine::GamePanes
            unless panes.live?(found)
              ReplacedWindows.log_once([:kept, @window.class, name], "#{@window.class} keeps no window #{name.inspect}, so none draws") unless name.nil?
              return nil
            end
            panes.read(found, false)
            found
          end

          # Tells the game's window, for the framework's placement of a part where the game places its
          # window; a component reads it through window.
          #
          # @return [Window_Base] The window.
          def __window
            @window
          end

          # Lists what the handle offers.
          #
          # @return [String] The methods.
          def inspect
            "#<game window #{@window.class}: shown?, open?, refreshes, window>"
          end
          alias_method :to_s, :inspect

          # Tells whether the handle is of a class, as a component's params are checked by it.
          #
          # @param klass [Module] The class.
          # @return [Boolean] Whether it is.
          def is_a?(klass)
            Facade <= klass ? true : false
          end
          alias_method :kind_of?, :is_a?

          # Tells that the handle is no nil, as a component's params are checked by it.
          #
          # @return [Boolean] False.
          def nil?
            false
          end
        end

        # What names a file a mod's or the framework's code comes from, which the game's Patch folder
        # holds; the game's own scripts and its translation's come from its script list.
        MOD_FILE = %r{(\A|[/\\])Patch[/\\]}i

        # The variables of a scene and of a window whose windows no other window keeps: the help a
        # list hands its text to belongs to the scene.
        SHARED = [:@help_window]

        @rules = {}
        @classes = {}
        @started = false

        # The windows a component draws in place of now, each true.
        @drawn = {}

        # The game's windows made since the last frame that the default rule draws, until the frame
        # notes the windows they keep.
        @fresh = []

        # Those windows until they get their views, in the order they were made.
        @waiting = []

        # Whether each window class is the game's own, by the class.
        @game_classes = {}

        # The scene the default rule was last decided for, and [the box: of its views] while it holds
        # there, nil while it does not.
        @scene = nil
        @scene_box = nil

        # Replaces a game window class's drawing with a component, see UI.replace_window.
        #
        # @param klass [Class] The game window class.
        # @param component [Class] The component's class.
        # @param options [Hash] :if and :params.
        # @param trace [Array<String>] Where the mod called it.
        # @raise [MarkupError] A value does not fit.
        def self.replace(klass, component, options, trace)
          unless klass.is_a?(Class) && defined?(::Window_Base) && klass <= ::Window_Base
            raise MarkupError, "UI.replace_window takes a game window class such as Window_MapName, not #{Declarations.show(klass)}"
          end
          check_options(component, options, "replace_window", true)
          mod = Errors.mod(trace)
          old = @rules[klass]
          log("#{mod} replaces #{klass}, which #{old.mod} replaced before; #{mod} loaded last, so its component draws") if old && old.mod != mod
          @rules[klass] = Rule.new(component, options[:if], options[:params], mod, Errors.site(trace), options[:size])
          log("#{mod}#{@rules[klass].site ? " (#{@rules[klass].site})" : ''} draws #{klass} through #{component.name}")
          hold(options, klass)
          install(klass) if @started
          nil
        end

        # Tells whether a mod replaced a window class already.
        #
        # @param klass [Class] The class.
        # @return [Boolean] Whether one did.
        def self.replaced?(klass)
          @rules.key?(klass)
        end

        # Tells whether the component of a mod's replacement draws a window now, which it does only
        # while its gate holds.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it does.
        def self.drawing?(window)
          @rules.key?(window.class) && window.instance_variable_get(:@mf_replacement) ? true : false
        end

        # Checks the options of replace_window, replace_scene and redraw_scene.
        #
        # @param component [Object] The component's class.
        # @param options [Object] The options.
        # @param call [String] The call, for the message.
        # @param sized [Boolean] Whether the call takes size:, as a scene's does.
        # @raise [MarkupError] A value does not fit.
        def self.check_options(component, options, call, sized = false)
          raise MarkupError, "UI.#{call} takes a class of UI::Component, not #{Declarations.show(component)}" unless component.is_a?(Class) && component < UI::Component
          raise MarkupError, "UI.#{call} takes its options as a Hash, such as if: -> { ... }" unless options.is_a?(Hash)

          known = sized ? [:if, :params, :size] : [:if, :params]
          unknown = options.keys - known
          raise MarkupError, "UI.#{call} takes no #{unknown.first}:; it takes #{known.map { |key| "#{key}:" }.join(', ')}" unless unknown.empty?
          raise MarkupError, "UI.#{call}: if: takes a lambda answering whether it holds" unless options[:if].nil? || options[:if].is_a?(Proc)
          raise MarkupError, "UI.#{call}: params: takes a lambda answering the component's params" unless options[:params].nil? || options[:params].is_a?(Proc)

          size = options[:size]
          return if size.nil? || (size.is_a?(Array) && size.size == 2 && size.all? { |side| side.is_a?(Integer) && side > 0 })

          raise MarkupError, "UI.#{call}: size: takes the window's largest width and height in pixels, such as [640, 532], not #{Declarations.show(size)}"
        end

        # Has the UI's screen hold a scene's window of the size its mod declares whole.
        #
        # @param options [Hash] The call's options, :size among them.
        # @param scene_class [Class] The scene, for the log.
        def self.hold(options, scene_class)
          return unless options[:size]

          Screen::Layer.hold(options[:size])
          log("#{scene_class}'s window takes up to #{options[:size].join('x')}; the UI's screen holds #{Screen::Layer.held.join('x')} whole")
        end

        # Tells whether a scene's window of its declared size shows whole: the scale layer can run,
        # or the size fits the game's 640x480. A scene whose window does not keeps the game's own
        # screen, logged once per scene.
        #
        # @param size [Array<Integer>, nil] The window's largest width and height, nil for none
        #   declared.
        # @param scene_class [Class] The scene.
        # @return [Boolean] Whether it shows whole.
        def self.fits?(size, scene_class)
          return true if size.nil? || Screen.usable? || (size[0] <= Screen::LOGICAL_WIDTH && size[1] <= Screen::LOGICAL_HEIGHT)

          log_once([:unfit, scene_class], "#{scene_class} keeps the game's own screen: its window takes up to #{size.join('x')}, " \
                                          "more than 640x480, and the scale layer does not run here")
          false
        end

        # Hooks the replaced classes as the game runs, the end of every scene and every game window's
        # end.
        def self.start
          @started = true
          @rules.each_key { |klass| install(klass) }
          Hooks.after(::Scene_Base, :terminate, TAG) { Mod_Framework::UI::Engine::ReplacedWindows.scene_ended } if defined?(::Scene_Base)
          Hooks.after(::Window_Base, :dispose, TAG) { Mod_Framework::UI::Engine::ReplacedWindows.disposed(self) } if defined?(::Window_Base)
        end

        # Notes a game window as it is made where the default rule draws the windows of the running
        # scene, and records its drawing from then on; its view comes at the next frame, once the
        # windows made with it are made too. Returns at once anywhere else.
        #
        # @param window [Window_Base] The window, made.
        def self.made_any(window)
          return unless scene_box && game_class?(window.class)

          window.instance_variable_set(:@mf_free, true)
          GameDrawing.followed(window)
          GameDrawing.unmade(window)
          @fresh << window
        rescue => e
          log_once([:made_any, window.class, e.class], "noting a #{window.class} for its view FAILED, so the game draws it: #{Logging.failure(e)}")
        end

        # Gives the windows made before that come in sight their views, those another of them keeps
        # drawn in its view, and keeps the game's backgrounds of every drawn window hidden; called
        # every frame of the UI layer before it renders.
        def self.frame
          unless @fresh.empty?
            fresh = @fresh
            @fresh = []
            fresh.each { |window| mark_kept(window) unless window.disposed? }
            @waiting.concat(fresh)
          end
          give_views unless @waiting.empty?
          @drawn.each_key { |window| GameWindows::Hidden.hide_back(window) unless window.disposed? }
        rescue => e
          log_once([:frame, e.class], "giving the game's windows their views FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
        end

        # Gives every waiting window in sight its view, or while none is, the one that waited longest,
        # each together with the window that keeps it and those it keeps.
        #
        # @remarks A scene such as a battle makes some 25 windows in one step and shows a few of them
        #   at first, and their views all at once took that step several frames.
        def self.give_views
          holder = lambda { |window| window.instance_variable_get(:@mf_kept_by) || window }
          first = @waiting.select { |window| GamePanes.shown?(window) }
          first = [@waiting.first] if first.empty?
          holders = first.map(&holder)
          due, @waiting = @waiting.partition { |window| holders.any? { |each| each.equal?(holder.call(window)) } }
          due.each { |window| start_default(window) }
          due.each { |window| GameDrawing.made(window) }
        end
        private_class_method :give_views

        # Tells whether the default rule draws a window whose view is still to come.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it does.
        def self.waiting?(window)
          (@fresh + @waiting).any? { |each| each.equal?(window) } && GameWindows.sets(window)[:draw] != :game
        end

        # Tells whether no window waits for its view and none is drawn, so a frame has nothing to do.
        #
        # @return [Boolean] Whether none is.
        def self.idle?
          @fresh.empty? && @waiting.empty? && @drawn.empty?
        end

        # Tells the box: of the views of the running scene's windows while the default rule draws them:
        # on the map and in a scene laid out as on the game's 640x480 screen, while Game Screens says
        # New Look, decided once per scene, as Game Screens takes effect from the next screen opened.
        #
        # @return [Array, nil] [the box:, nil for the band], nil while the rule does not hold.
        def self.scene_box
          scene = Game.current_scene
          return @scene_box if scene.equal?(@scene)

          @scene = scene
          @scene_box = if scene.nil? || !UI.new_look? then nil
                       elsif defined?(::Scene_Map) && scene.is_a?(::Scene_Map) then [nil]
                       else Screen::Layer.laid_out(scene)
                       end
        end

        # Takes the component off a window as it is disposed and has the screen frame look at its
        # scene's windows anew.
        #
        # @param window [Window_Base] The window.
        def self.disposed(window)
          stop(window)
          SceneViews.windows_changed
        end

        # Tells whether a window or scene class is the game's own: one of its methods comes from the
        # game's scripts, the translation's among them, and not from a file of the Patch folder; a
        # class without methods of its own is as its parent. Window_Base and Scene_Base themselves,
        # on which plugins draw as on a plain canvas, such as the enemies' HP bars, are left out.
        # Logged once per class.
        #
        # @param klass [Class] The class.
        # @return [Boolean] Whether it is.
        def self.game_class?(klass)
          known = @game_classes[klass]
          return known unless known.nil?

          file = source_of(klass)
          @game_classes[klass] = file && file !~ MOD_FILE ? true : false
          log("#{klass} #{@game_classes[klass] ? "is the game's, so the framework draws it" : 'keeps its own drawing'}: its methods come from #{file || klass.superclass}")
          @game_classes[klass]
        end

        # Finds the file a window or scene class's own methods come from, the game's first where
        # several do.
        #
        # @param klass [Class] The class.
        # @return [String, nil] The file, nil for Window_Base, Scene_Base and above.
        def self.source_of(klass)
          return nil unless klass < ::Window_Base || (defined?(::Scene_Base) && klass < ::Scene_Base)

          files = (klass.instance_methods(false) + klass.private_instance_methods(false)).map { |name| (klass.instance_method(name).source_location || [])[0] }.compact
          return source_of(klass.superclass) if files.empty?

          files.find { |file| file !~ MOD_FILE } || files.first
        end
        private_class_method :source_of

        # Notes the windows a window just made keeps that the default rule draws and its scene does
        # not keep itself, such as the message's name box and choices: they draw in its view, and a
        # view of their own goes. A window that keeps the holder itself stays its own, so two
        # windows that name each other do not both lose their views.
        #
        # @param holder [Window_Base] The window, one the default rule or a replacement built on WindowView draws.
        def self.mark_kept(holder)
          return if own_drawing?(holder.class) || GameWindows.sets(holder)[:draw] == :game

          scene = Game.current_scene
          shared = scene ? scene.instance_variables.map { |name| scene.instance_variable_get(name) }.flatten : []
          holder.instance_variables.each do |name|
            next if SHARED.include?(name)

            value = holder.instance_variable_get(name)
            (value.is_a?(Array) ? value : [value]).each do |kept|
              next unless kept.is_a?(::Window_Base) && !kept.equal?(holder) && kept.instance_variable_get(:@mf_free) && !@rules.key?(kept.class) &&
                          !holder.instance_variable_get(:@mf_kept_by).equal?(kept) && !shared.any? { |each| each.equal?(kept) }

              kept.instance_variable_set(:@mf_kept_by, holder)
              stop(kept)
              log_once([:kept, holder.class, kept.class], "#{kept.class} draws in the view of the #{holder.class} that keeps it as #{name}")
            end
          end
        end
        private_class_method :mark_kept

        # Tells whether a replacement draws a window class through a component that does not draw the
        # windows it keeps, unlike WindowView and the views built on it.
        #
        # @param klass [Class] The window class.
        # @return [Boolean] Whether it does.
        def self.own_drawing?(klass)
          rule = @rules[klass]
          rule && !(rule.component <= WindowView) ? true : false
        end
        private_class_method :own_drawing?

        # Opens the default view of a window just made: unless it is gone, a window keeps it, a mod
        # replaces its class or a patch leaves it to the game (draw: :game).
        #
        # @param window [Window_Base] The window.
        def self.start_default(window)
          return if window.disposed? || window.instance_variable_get(:@mf_replacement) || window.instance_variable_get(:@mf_kept_by) || @rules.key?(window.class)

          if GameWindows.sets(window)[:draw] == :game
            return log_once([:draw_game, window.class], "a patch leaves #{window.class} to the game's drawing")
          end
          GameWindows::Hidden.install(window.class)
          start_component(window, Rule.new(WindowView, nil, lambda { |_window| { :box => scene_box ? scene_box[0] : nil } }, "Mod Framework", nil, nil))
        rescue => e
          log_once([:default, window.class, e.class], "drawing a #{window.class} through its view FAILED, so the game draws it: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
        end
        private_class_method :start_default

        # Closes the component of every replaced window the game left undisposed as its scene ended,
        # such as the novel's backlog, frees the pages it kept and stops watching it; one the next
        # scene updates again gets a component anew.
        #
        # @remarks Left open, the component kept its id, so the next window of the class got it back
        #   still following the window left behind.
        def self.scene_ended
          left = @drawn.keys.reject { |window| window.disposed? }
          @drawn.clear
          @fresh.clear
          @waiting.clear
          left.each do |window|
            stop(window)
            GamePanes.forget(window)
            kept = GameDrawing.drop_pages(window)
            log("#{window.class} was left undisposed as its scene ended, so its component closed#{kept > 0 ? " and its #{kept} kept pages were freed" : ''}")
          end
          Placement.scene_ended
          GameWindows::KeyHelp.scene_ended
        rescue => e
          log_once([:scene_ended, e.class], "closing the components of windows left behind by a scene FAILED: #{Logging.failure(e)}")
        end

        # Hooks a replaced class, once: its windows are recorded while they are made and followed
        # once made, after each update and refresh, and as they are disposed.
        #
        # @param klass [Class] The class.
        def self.install(klass)
          return if @classes[klass]

          @classes[klass] = true
          Hooks.around(klass, :initialize, TAG) { |window, _args, original| Mod_Framework::UI::Engine::ReplacedWindows.make(window, original) }
          Hooks.after(klass, :update, TAG) { Mod_Framework::UI::Engine::ReplacedWindows.follow(self) } if klass.method_defined?(:update)
          Hooks.after(klass, :refresh, TAG) { Mod_Framework::UI::Engine::ReplacedWindows.refreshed(self) } if klass.method_defined?(:refresh)
          Hooks.after(klass, :dispose, TAG) { Mod_Framework::UI::Engine::ReplacedWindows.stop(self) } if klass.method_defined?(:dispose)
          GameWindows::Hidden.install(klass)
        end

        # Makes a window of a replaced class and follows it. Records what it and the windows it makes
        # meanwhile draw while its replacement's gate holds, so a contents part of the component draws
        # what they drew before it showed, such as Luka's HP drawn as his window is made; those no
        # contents part follows are recorded no more once it is made.
        #
        # A window whose class and the class it is built on are both replaced comes here twice.
        #
        # @param window [Window_Base] The window.
        # @param original [Hooks::Original] Makes it.
        def self.make(window, original)
          return original.call if window.instance_variable_get(:@mf_replaced_making)

          recorded = record(window)
          begin
            original.call
          ensure
            if recorded
              window.instance_variable_set(:@mf_replaced_making, nil)
              GameDrawing.making(false)
            end
          end
          follow(window)
          GameDrawing.settle_kept(GamePanes.drawn_windows) if recorded && !GameDrawing.making?
        end

        # Starts recording a window about to be made, while its replacement's gate holds.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it did.
        def self.record(window)
          rule = rule_for(window)
          return false unless rule && holds?(rule, window.class)

          window.instance_variable_set(:@mf_replaced_making, true)
          GameDrawing.making(true)
          true
        rescue => e
          log_once([:making, window.class, e.class], "recording a #{window.class} as it is made FAILED: #{Logging.failure(e)}")
          false
        end
        private_class_method :record

        # Shows the component in a window's place while its gate holds, and the window again while
        # it does not; a window of a class built on a replaced one keeps its default view.
        #
        # @param window [Window_Base] The window.
        def self.follow(window)
          return if window.disposed? || !@rules.key?(window.class)

          rule = rule_for(window)
          shown = window.instance_variable_get(:@mf_replacement)
          wanted = rule && holds?(rule, window.class)
          if wanted && (shown.nil? || !open?(shown)) && !window.instance_variable_get(:@mf_replace_failed)
            start_component(window, rule)
          elsif !wanted && shown
            stop(window)
          end
        rescue => e
          log_once([:follow, window.class, e.class], "drawing a #{window.class} through a component FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
        end

        # Notes a refresh of a replaced window, so a render that read its refreshes renders again.
        #
        # @param window [Window_Base] The window.
        def self.refreshed(window)
          Serials.bump_id(SERIAL, window.object_id)
        end

        # Takes the component off a window and shows the window again.
        #
        # @param window [Window_Base] The window.
        def self.stop(window)
          shown = window.instance_variable_get(:@mf_replacement)
          return unless shown

          window.instance_variable_set(:@mf_replacement, nil)
          @drawn.delete(window)
          GameWindows::Hidden.follow(window, :replaced, false) unless window.disposed?
          return unless open?(shown)

          ShowHandle === shown ? shown.hide : shown.close
        end

        # Tells the replacement of a window: that of its exact class, so a class built on a replaced
        # one, such as the battle's Window_BattleMessage on Window_Message, keeps the game's drawing.
        #
        # @param window [Window_Base] The window.
        # @return [Rule, nil] The replacement.
        def self.rule_for(window)
          @rules[window.class]
        end
        private_class_method :rule_for

        # Asks a replacement's gate, and whether the window of the size it declared shows whole; a
        # failing gate counts as false, so the game's window draws.
        #
        # @param rule [Rule] The replacement.
        # @param klass [Class] The replaced class, for the log.
        # @return [Boolean] Whether it holds.
        def self.holds?(rule, klass)
          (rule.gate.nil? || rule.gate.call == true) && fits?(rule.size, klass)
        rescue => e
          log_once([:gate, rule.mod, e.class], "the if: #{rule.mod} gave UI.replace_window FAILED, so the game's window draws: #{Logging.failure(e)}")
          false
        end
        private_class_method :holds?

        # Finds a replacement with a gate that holds now of a window class the scene that starts next
        # made before; one without a gate replaces its window wherever it shows, which tells
        # nothing about that scene.
        #
        # @param made [Array<Class>] The window classes the scene made before.
        # @return [Class, nil] The replaced class, nil for none.
        def self.gated_now(made)
          @rules.keys.find { |klass| made.include?(klass) && @rules[klass].gate && holds?(@rules[klass], klass) }
        end

        # Opens or shows the component of a replacement for a window and hides the window. A component
        # that fails is not tried again for that window, which the game draws until it makes the
        # window anew.
        #
        # @param window [Window_Base] The window.
        # @param rule [Rule] The replacement.
        def self.start_component(window, rule)
          window.instance_variable_set(:@mf_replace_failed, true)
          params = rule.params ? UI.call_with(rule.params, window) : {}
          raise MarkupError, "the params: of UI.replace_window answer a Hash, not #{Declarations.show(params)}" unless params.is_a?(Hash)

          params = params.merge(:game_window => Facade.new(window)) if rule.component.params.key?(:game_window)
          shown = UI.__send__(:start_component, :any, rule.component, params, nil)
          return Errors.open_failed(rule.component, Layer.refusal, rule.mod, rule.site, "the game's #{window.class} draws until it is made anew") unless shown

          window.instance_variable_set(:@mf_replace_failed, nil)
          other = @drawn.keys.find { |each| !each.equal?(window) && each.instance_variable_get(:@mf_replacement).equal?(shown) }
          return log_once([:same_id, window.class], "a #{window.class} shows while the view of another window has its id, so the game draws it") if other

          window.instance_variable_set(:@mf_replacement, shown)
          @drawn[window] = true
          GameWindows::Hidden.follow(window, :replaced, true)
        end
        private_class_method :start_component

        # Tells whether a component's handle is still open or shown.
        #
        # @param shown [Object] The handle.
        # @return [Boolean] Whether it is.
        def self.open?(shown)
          ShowHandle === shown ? shown.shown? : shown.open?
        end
        private_class_method :open?
      end

      # The framework's view of a game window the default rule draws (ReplacedWindows), and the base
      # of the framework's own views that change a window's layout: the window in a frame where the
      # game places it, in the look the window has, with the windows it keeps beside it in boxes of
      # their own; or alone in a zone of the screen where a patch sets zone:. A patch's id:, box:,
      # press: and z: give the view its id, its box, the buttons a click or the wheel on it presses
      # and its depth.
      class WindowView < UI::Component
        # A framed box: the game's window padding in half units of 4 px, and the frame's width.
        FRAMED = { :padding => 2.5, :border_width => 2 }

        # The room around what a box without a frame draws, the game's window padding in units of 4 px.
        PLAIN_PADDING = 3

        # A box without a frame.
        PLAIN = { :padding => PLAIN_PADDING, :border => false, :background => false }

        # The message's background by the event that shows the dim strip.
        DIM = 1

        # The dim strip, the game's color and the pixels it thins over at its top and bottom.
        DIMMED = { :padding => PLAIN_PADDING, :border => false, :background => { :color => [0, 0, 0, 160], :fade => [:vertical, 12] } }

        # The game's dark strip behind a frameless window with a background sprite, such as the
        # battle's log: black at the opacity of the game's sprite.
        STRIP_COLOR = [0, 0, 0, 64]

        # The room of a strip in a zone, none above and below what it draws.
        ZONE_STRIP_PADDING = [0, 3]

        # The frames a framed box in a zone takes to come and go, as the game opens its windows.
        OPEN_FRAMES = 6

        # The ends of the ids of the boxes of the windows a window keeps, by the variable, where the
        # end is not the variable's name without _window.
        ENDINGS = { :choice_window => :choices, :ex_choice_window => :ex_choices, :item_window => :items, :present_window => :gifts }

        # The game's window.
        param :game_window

        # The box: of the hud, nil for the band in the middle of the framework's screen.
        param :box, nil

        # The view's id, nil for the patch's id: or one from the window's class.
        param :view, nil

        # Its z:, nil for the patch's.
        param :z, nil

        # Its mouse:, :none for a view the pointer passes through.
        param :mouse, :parts

        # Tells the look of a box drawing a window: framed as see-through as the window's opacity while
        # the window draws its frame, the dim strip for a message with that background, a strip for a
        # frameless window with a background sprite, else nothing around what it draws.
        #
        # @remarks The window's back_opacity is not followed: how see-through a back is by itself, the
        #   look says.
        # @param window [Window_Base] The window.
        # @param zone [Boolean] Whether the box lies in a zone, where a strip keeps no room above and
        #   below.
        # @return [Hash] The params of the box.
        def self.look(window, zone = false)
          opacity = frame_opacity(window)
          return FRAMED if opacity >= Component::OPAQUE
          return FRAMED.merge(:plate_opacity => opacity) if opacity > 0
          return DIMMED if window.instance_variable_get(:@background) == DIM

          strip?(window) ? strip(zone ? ZONE_STRIP_PADDING : PLAIN_PADDING) : PLAIN
        end

        # Tells how opaque a window's frame is.
        #
        # @remarks The game's frameless type answers opacity with that of its background sprite.
        # @param window [Window_Base] The window.
        # @return [Integer] 0 to 255.
        def self.frame_opacity(window)
          defined?(::Window::NoFrame) && window.is_a?(::Window::NoFrame) ? 0 : window.opacity
        end

        # Tells the look of a strip without a frame: the look's plate while the game's windows wear
        # the look, else the game's dark strip.
        #
        # @param padding [Numeric, Array<Numeric>] The room around what it holds, in units of 4 px.
        # @return [Hash] The params of the box.
        def self.strip(padding)
          { :padding => padding, :border => false, :background => Theme.game_windows? ? :theme : STRIP_COLOR }
        end

        # Tells whether a window draws on a strip: frameless, with a background sprite, and no message,
        # whose background the event decides.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it does.
        def self.strip?(window)
          frame_opacity(window) == 0 && !window.instance_variable_get(:@background).is_a?(Integer) && window.instance_variable_get(:@back_sprite).is_a?(::Sprite)
        end

        # Tells the width inside the frame of the game's window as the game sized it, which the part
        # keeps, its scrollbar beside its rows taking room from them.
        #
        # @remarks The part narrows the game's window by its scrollbar, so reading the window's width
        #   at each render would narrow it again and again.
        # @param window [Window_Base] The window.
        # @return [Integer, nil] The width, nil for a window not wider than its padding, such as a
        #   choice list before its choices.
        def self.inside_width(window)
          width = GameDrawing.game_size(window)[0] - 2 * window.padding
          width > 0 ? width : nil
        end

        # Registers the framework's own rows of the game's windows, each a patch that sets what the
        # row gives, as a mod's patch does.
        #
        # @param rows [Array] Each [the window's class name, the params its patch sets].
        def self.rows(rows)
          rows.each { |name, params| UI.patch(name) { |window| window.set params } }
        end

        # Tells the id of the view of a window no patch gives one, from its class.
        #
        # @param klass [Class] The window's class.
        # @return [Symbol] Such as :mf_window_battle_status.
        def self.id_of(klass)
          :"mf_#{klass.name.to_s.gsub('::', '_').gsub(/([a-z\d])([A-Z])/, '\1_\2').downcase}"
        end

        # Describes the view.
        def render
          window = game_window.window
          sets = window ? GameWindows.sets(window) : {}
          id = (view || sets[:id] || WindowView.id_of(game_window.__window.class)).to_sym
          return hud(:at => :game_window, :id => id) {} unless window
          return zone_hud(window, id, sets[:zone]) if sets[:zone].is_a?(Hash)

          where = sets[:box] || box
          beside, inner = kept_of(window)
          holder = window.visible && !sets[:hidden]
          hud({ :at => :game_window, :id => id, :z => z || sets[:z] || 0, :mouse => mouse, :theme => :game, :fade => false }.merge(where ? { :box => where } : {})) do
            box_of window, :"#{id}_window", shows?(window), inner
            beside.each { |name, kept| box_of kept, kept_id(id, name, kept), holder && shows?(kept), false }
          end
        end

        private

        # Describes the box of a window in its look, or in the look given.
        #
        # @param window [Window_Base] The window.
        # @param id [Symbol] The box's id.
        # @param visible [Boolean] Whether it shows.
        # @param inner [Boolean] Whether the windows it keeps inside it draw in its contents.
        # @param look [Hash] The params of the box, such as PLAIN inside a box that has a frame.
        def box_of(window, id, visible, inner, look = WindowView.look(window))
          ReplacedWindows.log_once([:look, id, window.class], "##{id} draws #{window.class}") if visible
          paper look.merge(:id => id, :visible => visible) do
            contents WindowView.contents_params(window, inner)
          end
        end

        # Describes a window alone in a zone of the screen, coming and going as the game shows it, the
        # pointer passing through it, moved with Alt under the zone's name.
        #
        # @param window [Window_Base] The window.
        # @param id [Symbol] Its id.
        # @param zone [Hash] { at:, order:, name:, width: }.
        def zone_hud(window, id, zone)
          look = zone_look(window)
          params = { :anchor => zone[:at], :order => zone[:order], :id => id, :place_name => zone[:name], :mouse => :none, :theme => :game,
                     :motion_frames => look[:border] == false ? nil : OPEN_FRAMES, :hide_while => lambda { !zone_shows?(window) } }
          hud(params.reject { |_name, value| value.nil? }.merge(look)) do
            contents WindowView.contents_params(window, false).merge(zone_width(window, zone))
          end
        end

        # Tells the look of a window in a zone.
        #
        # @param window [Window_Base] The window.
        # @return [Hash] The params of the hud.
        def zone_look(window)
          WindowView.look(window, true)
        end

        # Tells the width of what a window in a zone draws.
        #
        # @param window [Window_Base] The window.
        # @param zone [Hash] The zone the patch set, whose width: wins.
        # @return [Hash] The width: of its contents.
        def zone_width(window, zone)
          { :width => zone[:width] || WindowView.inside_width(window) }
        end

        # Tells whether a window in a zone shows.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it does.
        def zone_shows?(window)
          shows?(window)
        end

        # Tells the params of the contents part that draws a window: the press: a patch sets, the
        # windows it keeps inside it, else its width; a strip ends under its lowest drawing, and so
        # does a help, sized as a help pane, see GamePanes.help_size.
        #
        # @param window [Window_Base] The window.
        # @param inner [Boolean] Whether the windows it keeps inside it draw too.
        # @return [Hash] The params.
        def self.contents_params(window, inner)
          params = { :game_window => window }
          press = GameWindows.sets(window)[:press]
          params[:press] = press if press
          width = inner ? nil : WindowView.inside_width(window)
          params[:inner] = true if inner
          params[:width] = width if width
          params[:trim_bottom] = true if WindowView.strip?(window)
          params.update(GamePanes.help_size(window).merge(:trim_bottom => true)) if Object.const_defined?(:Window_Help) && window.is_a?(::Window_Help)
          params
        end

        # Tells whether the game would show a window and it shows something: a help only with a text,
        # a strip only while it draws.
        #
        # @param window [Window_Base] The window.
        # @return [Boolean] Whether it shows.
        def shows?(window)
          return false if GameWindows.sets(window)[:hidden] || !GamePanes.shown?(window)
          return false if Object.const_defined?(:Window_Help) && window.is_a?(::Window_Help) && GamePanes.text_of(window).empty?

          !WindowView.strip?(window) || !GameDrawing.ops(window).empty?
        end

        # Lists the windows a window keeps that draw in its view: beside it in boxes of their own, and
        # whether any lie inside it, drawn in its contents, such as the Yes and No of a question.
        #
        # @param holder [Window_Base] The window.
        # @return [Array] [[variable, window] of those beside it, whether any lie inside].
        def kept_of(holder)
          inside = nil
          beside = []
          inner = false
          holder.instance_variables.each do |name|
            value = holder.instance_variable_get(name)
            if value.is_a?(Array)
              inner ||= value.any? { |each| kept_by?(each, holder) }
            elsif kept_by?(value, holder)
              inside ||= GamePanes.held(holder)
              next beside << [name, value] if GameWindows.sets(value)[:id] || !inside.any? { |each| each.equal?(value) }

              inner = true
            end
          end
          [beside, inner]
        end

        # Tells whether a window draws in the view of a window that keeps it.
        #
        # @param window [Object] The value the holder keeps.
        # @param holder [Window_Base] The holder.
        # @return [Boolean] Whether it does.
        def kept_by?(window, holder)
          window.is_a?(::Window_Base) && !window.disposed? && window.instance_variable_get(:@mf_kept_by).equal?(holder)
        end

        # Tells the id of the box of a window another keeps: its patch's id:, else the keeper's id with
        # the variable's end, such as :mf_message_name for the message's name box.
        #
        # @param id [Symbol] The keeper's id.
        # @param name [Symbol] The variable, such as :@name_window.
        # @param window [Window_Base] The kept window.
        # @return [Symbol] The id.
        def kept_id(id, name, window)
          own = GameWindows.sets(window)[:id]
          return own.to_sym if own

          variable = name.to_s.sub(/\A@/, "").to_sym
          :"#{id}_#{ENDINGS[variable] || variable.to_s.sub(/_window\z/, '')}"
        end
      end

      # The game's windows that open at the top left of the map, its name and the medal just won: while
      # the game draws them itself (Old Look), they keep below the boxes of the top left zone and right
      # of a box docked along the left edge, and go back to where the game put them once none takes
      # room there. New Look draws them in that zone.
      module TopLeftWindows
        # The windows' classes.
        CLASSES = [:Window_MapName, :Window_GainMedal]

        # The UI's pixels between the boxes of the top left zone and the windows below them.
        BELOW = 4

        # What the hooks register under.
        TAG = "Mod Framework top left windows"

        # The room the boxes took, the left of the free room and the screen's share when the shift
        # was last worked out, and the shift, [x, y] in the places of the game's windows.
        @asked = nil
        @shift = [0, 0]

        # Follows each window's update, once the game runs.
        def self.start
          CLASSES.each do |name|
            next unless Object.const_defined?(name)

            Hooks.after(Object.const_get(name), :update, TAG) { Mod_Framework::UI::Engine::TopLeftWindows.place(self) }
          end
        end

        # Puts a window where the game put it, shifted by the room the boxes take, under Old Look.
        #
        # @param window [Window_Base] The game's window.
        def self.place(window)
          return if window.disposed? || UI.new_look?

          home = window.instance_variable_get(:@mf_home) || window.instance_variable_set(:@mf_home, [window.x, window.y])
          shift = self.shift
          window.x = home[0] + shift[0]
          window.y = home[1] + shift[1]
        end

        # Tells how far the windows move from where the game put them, worked out anew only once the
        # room the boxes take or the screen's share, which turns UI pixels into the game's, changed.
        #
        # @return [Array<Integer>] [x, y] in the places of the game's windows.
        def self.shift
          room = Tree.docked_room(:top_left)
          free = Tree.free_rect
          left = free ? free[0] : 0
          asked = [room, left, Screen::Layer.share]
          return @shift if asked == @asked

          @asked = asked
          below = room > 0 ? room + BELOW : 0
          moved = Placement.game_room([left, below, 0, 0])
          @shift = [left > 0 ? moved[0] : 0, below > 0 ? moved[1] : 0]
        end
      end

      Run.on_start("ui game windows") do
        Mod_Framework::UI::Engine::GameWindows.start
        Mod_Framework::UI::Engine::ReplacedWindows.start
        Mod_Framework::UI::Engine::TopLeftWindows.start
      end
    end

    # Draws a component in the place of a game window: the game still makes, opens and closes the
    # window, which draws nothing while the component shows, so game code that calls it keeps
    # working. The component's render describes a hud (UI.show) or a window (UI.open); while the
    # gate answers false, the game's window draws as before.
    #
    # @param window_class [Class] The game window class, such as Window_MapName; a class built on
    #   it keeps the game's drawing.
    # @param component [Class] The component's class. It gets game_window: when it declares it: a
    #   handle that answers shown?, open?, refreshes and window.
    # @param options [Hash] :if (a lambda: the component draws while it answers true), :params (a
    #   lambda of the game window answering the component's params), :size (the component's largest
    #   [width, height], which the UI's screen holds whole, see Screen::Layer.hold; where it is larger
    #   than 640x480 and the scale layer cannot run, the game's window draws).
    # @return [nil] Always.
    # @raise [Engine::MarkupError] A value does not fit.
    def self.replace_window(window_class, component, options = {})
      Engine::ReplacedWindows.replace(window_class, component, options, caller)
    rescue Engine::MarkupError => e
      raise Engine::MarkupError, Engine::Errors.placed(e.message, caller)
    end

    # Opens a component in the place of a game scene: while the gate answers true, a call or a goto
    # of the scene opens the component in a stand-in menu scene over the game's blurred background,
    # and closing it returns where the scene would have returned. One replacement per scene; the
    # last one counts.
    #
    # @param scene_class [Class] The scene, such as Scene_Equip.
    # @param component [Class] The component's class; its render describes a window.
    # @param options [Hash] :if (a lambda, such as one that reads an Options > Mods row), :params (a
    #   lambda of the stand-in scene, whose actor is the character the menu picked, and of what a
    #   caller gave the scene's prepare, such as an event's character and most letters for
    #   Scene_Name, answering the component's params), :size (the window's largest [width, height], which the UI's screen holds
    #   whole, see Screen::Layer.hold; where it is larger than 640x480 and the scale layer cannot
    #   run, the game's own scene runs).
    # @return [nil] Always.
    # @raise [Engine::MarkupError] A value does not fit.
    def self.replace_scene(scene_class, component, options = {})
      Engine::ReplacedWindows.check_options(component, options, "replace_scene", true)
      raise Engine::MarkupError, "UI.replace_scene takes a scene class such as Scene_Equip, not #{Engine::Declarations.show(scene_class)}" unless scene_class.is_a?(Class)

      Engine::Scenes.replace(scene_class, :if => options[:if], :component => component, :params => options[:params], :size => options[:size])
      Engine::ReplacedWindows.hold(options, scene_class)
      nil
    rescue Engine::MarkupError => e
      raise Engine::MarkupError, Engine::Errors.placed(e.message, caller)
    end
  end
end
