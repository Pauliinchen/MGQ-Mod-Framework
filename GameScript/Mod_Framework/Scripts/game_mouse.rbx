#----------------------------------------------------------------
#  game_mouse.rbx
#
#  Changelog:
#      Paulinchen  2026-12-24: Left the windows that hold no input alone before a call reaches the mouse
#      Paulinchen  2026-12-11: Stepped a row's value of a game list by the list's own step for a click on its value arrows
#      Paulinchen  2026-12-08: Left the tab of a row of tabs to a click and the keys, so pointing at a tab no longer switches to it
#      Paulinchen  2026-12-02: Read the pointer on a game list only once it moved, turned the wheel or clicked
#                            - Made no list of buttons for an update without a click
#                            - Made no list of buttons for an amount without a click
#                            - Followed process_handling and process_cursor_move through wraps that make no object per call
#      Paulinchen  2026-11-19: Pressed the button a part's press: names for a right click on it, and pressed always with active: true
#                            - Let the pointer work a window of the off list that a part with press: draws, such as the message's number
#                            - Let go of the buttons a notch of the wheel holds once its part is gone, the scene changes or ends or
#                              its window loses the cursor
#                            - Worked a window a patch sets amount: on as an amount: the wheel presses Right or Left once, a click
#                              confirms, a right click cancels
#                            - Pressed the game's buttons a part's press: names for a click or a notch of the wheel on it, a notch's for the
#                              frames it names
#                            - Scrolled one list by a notch of the wheel, which a part's press: takes first
#                            - Told the row of a window that waits without the cursor under a click, for a screen that picks it itself
#      Paulinchen  2026-11-18: Removed the Mouse on Game Windows row, so the mouse always works the game's windows
#                            - Pressed Up or Down once for a notch of the wheel over a list of windows a scene arranges itself,
#                              stopping at its first and last window
#                            - Aimed the pointer on a list of windows only at those its cursor reaches, letting go once the pointer
#                              leaves the list or a press left the cursor where it was
#                            - Moved the cursor of a list of windows a scene arranges itself to the window under the pointer, a click confirming there
#                            - Shortened the help of the Options row to fit the two lines of the title's help line
#                            - Confirmed a list lit for all its rows on a click anywhere on it
#                            - Passed the pointer on the window of a redrawn game scene to the game windows, each on the part that follows it
#                            - Told the rows of a game list in sight to the parts that draw it
#      Paulinchen  2026-11-16: Said in the help of the Options row that a click confirms only in a window or message
#      Paulinchen  2026-11-14: Named the clicks on the map and on messages in the help of the Options row
#      Paulinchen  2026-11-07: Named Options > Mods in the log texts
#      Paulinchen  2026-11-06: Called the engine's classes by their names under UI::Engine
#                            - Wrote the help of the Options row as one text, which the help window breaks to its width
#      Paulinchen  2026-11-04: Moved the engine's classes and modules under UI::Engine
#      Paulinchen  2026-10-30: Logged a missing row of the Mod Config without naming Mod Config Remake
#      Paulinchen  2026-10-29: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # The mouse on the game's own windows: the pointer picks the row under it, the wheel scrolls a
      # list, a click confirms the row under the pointer and a right click cancels, each inside the
      # game's own gates, so whether a row can be picked and which sound plays stay the window's.
      #
      # The hooks go onto every class that defines process_handling or process_cursor_move itself,
      # since many game windows define them again without calling the one of Window_Selectable. They
      # act only while the pointer is on none of the framework's roots but the window of a redrawn
      # game scene, no root holds the buttons and the player does not arrange the boxes with Alt. A
      # window a part of the framework follows (GamePanes) takes the pointer on that part, its rows
      # where the part draws them.
      #
      # It must never interrupt the game, so every entry point rescues.
      module GameMouse
        # Who the hooks are registered by.
        TAG = "Mod Framework game mouse"

        # The game's windows the mouse leaves alone, whose rows are no list to pick from: the name
        # input, the number input and the shop's number.
        OFF_LIST = %w[Window_NameInput Window_NumberInput Window_ShopNumber]

        # The most rows a click looks through one by one; a longer list is searched only where it
        # shows.
        SCAN_ALL = 256

        # Rows a notch of the wheel scrolls a game list.
        WHEEL_ROWS = 1

        # The buttons of no click, which an update without one gets, so it makes no list.
        NO_BUTTONS = [].freeze

        # The frame each click was last taken in, so one click presses for one window.
        @taken = {}

        # The classes of OFF_LIST the game has.
        @off = []

        # The window whose update presses buttons for a click on it, with those buttons.
        @pressing = nil

        # The classes of windows drawn as a list the scene arranges itself, hooked once each.
        @lists = {}

        # The parts with press:, whose pointer presses the game's buttons.
        @pressers = []

        # The frame of Key.frame whose presses were followed, nil before the first.
        @pressed_frame = nil

        # The buttons a notch of the wheel holds for more frames, each [buttons, frames left, the part,
        # the scene].
        @holding = []

        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "game mouse"

        # Tells whether the mouse may work a game window now: the game is in front, the pointer is on
        # no root of the framework but the window of a redrawn game scene, which lies under the
        # game's windows, no root holds the buttons and the player does not arrange the boxes.
        #
        # @return [Boolean] Whether it may.
        def self.free?
          Tick.in_front? && (Tree.over.nil? || SceneViews.view?(Tree.over)) && !Capture.on? && !Mouse.arranging?
        end

        # Tells the buttons a click on an adopted window that reads Input itself presses for its
        # update, as its :click and :right_click say; each click presses for one window.
        #
        # @param window [Window_Base] The game window.
        # @param rules [Array<Adopted>] The adoptions that apply to it.
        # @return [Array<Symbol>] The game's buttons, empty for none.
        def self.clicks_on(window, rules)
          position = Mouse.position
          return NO_BUTTONS unless position && free? && shown?(window) && inside?(window, position)

          buttons = []
          rules.each do |rule|
            next unless rule.window.equal?(window) && rule.mouse != false

            buttons << rule.click if rule.click && Mouse.clicked? && take(:left)
            buttons << rule.right_click if rule.right_click && Mouse.right_clicked? && take(:right)
          end
          buttons.empty? ? NO_BUTTONS : buttons.uniq
        rescue => e
          log_once([:clicks, window.class, e.class], "a click on a #{window.class} FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
          NO_BUTTONS
        end

        # Runs a game window's update with buttons pressed for a click on it; the windows it updates
        # in turn, such as a message's choices, do not see them.
        #
        # @param window [Window_Base] The game window.
        # @param buttons [Array<Symbol>] The game's buttons.
        # @yield Runs the update.
        # @return [Object] What the update returns.
        def self.pressing(window, buttons)
          outer = @pressing
          @pressing = [window, buttons]
          buttons.each { |button| Buttons.press(button) }
          yield
        ensure
          buttons.each { |button| Buttons.release(button) }
          @pressing = outer
        end

        # Runs a game window's process_handling with confirm pressed for a click on one of its rows,
        # or cancel for a right click, while it is open and active; the window's own gates decide what
        # the press does.
        #
        # @param window [Window_Selectable] The game window.
        # @param original [Proc] Runs process_handling.
        # @return [Object] What it returns.
        def self.handling(window, original)
          return original.call if window.instance_variable_get(:@mf_handling)
          return without_foreign_presses(window) { original.call } if @pressing && !@pressing[0].equal?(window)

          button = press_for(window)
          return original.call unless button

          window.instance_variable_set(:@mf_handling, true)
          Buttons.press(button)
          begin
            original.call
          ensure
            Buttons.release(button)
            window.instance_variable_set(:@mf_handling, false)
          end
        end

        # Follows the pointer on a game list before it moves its cursor, once a frame: the wheel
        # scrolls it with the cursor kept in sight, and a pointer that moved onto a row picks it
        # without a sound, except on a row of tabs, where only a click or the keys pick a tab.
        #
        # @param window [Window_Selectable] The game window.
        def self.cursor_move(window)
          return unless free? && selectable?(window) && window.cursor_movable?
          return if window.instance_variable_get(:@mf_mouse_frame) == Key.frame

          window.instance_variable_set(:@mf_mouse_frame, Key.frame)
          return unless Mouse.moved? || Mouse.wheel != 0

          position = Mouse.position
          return unless position && inside?(window, position)

          scroll(window, Mouse.wheel) if Mouse.wheel != 0 && take(:wheel)
          return unless Mouse.moved? && !tabs?(window)

          index = index_at(window, position[0], position[1])
          window.select(index) if index && index != window.index
        rescue => e
          log_once([:cursor, window.class, e.class], "the pointer on a #{window.class} FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
        end

        # Tells whether a game window is a row of tabs, as the screen frame draws it.
        #
        # @remarks A tab shows its page as it is picked, so a pointer passing over the row would
        #   switch pages under it.
        # @param window [Window_Selectable] The game window.
        # @return [Boolean] Whether it is.
        def self.tabs?(window)
          ScreenFrame.part(window) == :tabs
        end

        # Finds the row of a game list under a point of the screen, among the rows inside its
        # contents.
        #
        # @param window [Window_Selectable] The game window.
        # @param x [Integer] The point's left on the screen.
        # @param y [Integer] Its top.
        # @return [Integer, nil] The row, nil for none.
        def self.index_at(window, x, y)
          return GamePanes.index_at(window, x, y) if GamePanes.pane_of(window)

          left, top = UI.window_origin(window)
          left += window.padding
          top += window.padding
          count = window.item_max
          first, last = count <= SCAN_ALL ? [0, count] : shown_rows(window)
          (first...last).each do |index|
            rect = window.item_rect(index)
            rx = left + rect.x - window.ox
            ry = top + rect.y - window.oy
            return index if x >= rx && x < rx + rect.width && y >= ry && y < ry + rect.height
          end
          nil
        end

        # Has the pointer work the windows of a class that a part of the framework draws as a list
        # the scene arranges itself (contents game_windows:), once per class.
        #
        # @param klass [Class] The windows' class.
        def self.follow_list(klass)
          return if @lists[klass]

          @lists[klass] = true
          Hooks.after(klass, :update, TAG) { Mod_Framework::UI::Engine::GameMouse.list_update(self) }
        end

        # Presses the game's buttons for the pointer on a list of windows the scene arranges itself,
        # once a frame, as one of them updates and before the scene reads Input: Up or Down until the
        # scene's cursor reaches the window the pointer moved onto or clicked, confirm for a click
        # once it is there, cancel for a right click, Up or Down once for the wheel turned away from
        # the player or toward, short of the first and last window. It acts only while the window with
        # the cursor is active, so the keys of a box the scene opened over the list stay its own; it aims only
        # at a window the cursor can reach and gives up once the pointer leaves the list or a press
        # left the cursor where it was.
        #
        # @param window [Window_Base] The window updating.
        def self.list_update(window)
          pane = GamePanes.pane_of(window)
          return unless pane.respond_to?(:window_at_point) && pane.followed_frame != Key.frame && free?

          pane.followed_frame = Key.frame
          windows = pane.windows
          picked = windows.find { |each| GamePanes.cursor_on?(each) }
          return pane.aim = nil unless picked && picked.active

          pane.aim = nil if pane.aim && pane.aim[2].equal?(picked)
          position = Mouse.position
          if position && GamePanes.inside?(window, position)
            return Buttons.press(:B) if Mouse.right_clicked? && take(:right)
            return wheel_step(pane, windows, picked) if Mouse.wheel != 0

            target = GamePanes.window_at(pane, position)
            target = nil unless target && reachable?(windows.index(target))
            pane.aim = [target, Mouse.clicked? && take(:left), nil] if target && (Mouse.moved? || Mouse.clicked?)
          else
            pane.aim = nil
          end
          return unless pane.aim

          aim_at(pane, windows, picked)
        rescue => e
          log_once([:list, window.class, e.class], "the pointer on a list of #{window.class} FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
        end

        # Presses Up or Down once for the wheel turned over a list of windows, Up for a turn away
        # from the player, and lets go of the window the pointer aimed at.
        #
        # @remarks Nothing is pressed at the first or last window the cursor reaches, since the
        #   scene's own keys wrap around and the wheel would jump to the other end.
        # @param pane [GameContents] The part that draws the list.
        # @param windows [Array<Window_Base>] The list's windows.
        # @param picked [Window_Base] The window with the cursor.
        def self.wheel_step(pane, windows, picked)
          pane.aim = nil
          step = Mouse.wheel > 0 ? -1 : 1
          place = windows.index(picked) + step
          return if place < 0 || place >= windows.size || !reachable?(place)

          Buttons.press(step < 0 ? :UP : :DOWN)
        end

        # Presses Up or Down toward the window a list aims at, noting the window the cursor left
        # from, or confirm once the cursor is there for a click.
        #
        # @param pane [GameContents] The part that draws the list.
        # @param windows [Array<Window_Base>] The list's windows.
        # @param picked [Window_Base] The window with the cursor.
        def self.aim_at(pane, windows, picked)
          target, confirm = pane.aim
          step = windows.index(target).to_i <=> windows.index(picked).to_i
          if step == 0
            pane.aim = nil
            Buttons.press(:C) if confirm
          else
            pane.aim[2] = picked
            Buttons.press(step > 0 ? :DOWN : :UP)
          end
        end

        # Tells whether the scene's cursor can reach a window of a list: one of the rows the scene
        # counts (item_max), not one of the blank windows that fill the rest of its page, such as
        # the empty places under a piece of gear's sockets on the Gem screen.
        #
        # @param place [Integer, nil] The window's place in the list.
        # @return [Boolean] Whether it can.
        def self.reachable?(place)
          scene = Game.current_scene
          return false unless place
          return true unless scene && scene.respond_to?(:item_max, true)

          place < scene.send(:item_max).to_i
        end

        # Runs the update of a window a patch sets amount: on, such as the shop's number, with the
        # buttons the pointer on it presses: a click confirms, a right click cancels, and a notch of
        # the wheel away from the player presses Right, toward the player Left, once a frame.
        #
        # @param window [Window_Base] The game window.
        # @param original [Hooks::Original] Runs the update.
        # @return [Object] What the update returns.
        def self.amount_update(window, original)
          buttons = amount_buttons(window)
          return original.call if buttons.empty?

          log_once([:amount, window.class], "the pointer works a #{window.class} as an amount: the wheel steps it, a click confirms, a right click cancels")
          pressing(window, buttons) { original.call }
        rescue => e
          log_once([:amount_failed, window.class, e.class], "the pointer on the amount of a #{window.class} FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
          original.call
        end

        # Takes a left click of this frame on a game window that waits without the cursor, such as a
        # bar of tabs beside the list that has it, and tells the row under the pointer, for a screen
        # that picks that row itself; the game's own mouse rule leaves such a click alone.
        #
        # @param window [Window_Selectable] The game window.
        # @return [Integer, nil] The row, nil for no click on a row of it.
        def self.waiting_click(window)
          return nil if window.active || !free? || !shown?(window) || !Mouse.clicked?

          position = Mouse.position
          return nil unless position && inside?(window, position)

          index = index_at(window, position[0], position[1])
          index && take(:left) ? index : nil
        rescue => e
          log_once([:waiting, window.class, e.class], "a click on a waiting #{window.class} FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
          nil
        end

        # Has the pointer on a part press the game's buttons its press: names, or lets go of a part
        # without press:.
        #
        # @param part [Layer::Part] A part that follows a game window.
        def self.follow_press(part)
          @pressers.reject! { |each| each.equal?(part) || each.gone }
          @pressers << part if part.node.params[:press].is_a?(Hash)
        end

        # Presses the game's buttons for the pointer on the parts with press:, once a frame after the
        # game read Input and before its windows read it: a left click on such a part presses its
        # click: button, a notch of the wheel over it the buttons of its wheel:, those of the first
        # entry for a turn away from the player, for as many frames as its wheel_frames: says. Called
        # after every Input.update.
        def self.follow_presses
          return if @pressers.empty? && @holding.empty?
          return Screen::Layer.in_space(false) { follow_presses } if Screen::Layer.ui?
          return if @pressed_frame == Key.frame

          @pressed_frame = Key.frame
          hold_on
          @pressers.reject! { |part| part.gone }
          return unless (Mouse.clicked? || Mouse.right_clicked? || Mouse.wheel != 0) && free?

          position = Mouse.position
          return unless position

          @pressers.each do |part|
            buttons, frames = presses(part, position)
            next if buttons.empty?

            buttons.each { |button| Buttons.press(button) }
            @holding << [buttons, frames - 1, part, ::SceneManager.scene] if frames > 1
            log_once([:pressed, part.node.params[:id], buttons], "the pointer on #{part.node.params[:id] || part.node.type} of #{::SceneManager.scene.class} presses #{buttons.join(' and ')}")
            return
          end
        rescue => e
          log_once([:presses, e.class], "a press of a part's press: FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
        end

        # Presses again the buttons a notch of the wheel holds for more frames, as a key held down
        # reads pressed in each frame, while its part shows in the same scene and its window keeps
        # the cursor.
        #
        # @remarks Else the rest of a notch would reach the window or scene that takes over, such as
        #   the box the Combat Replayer opens or the map after a screen closes.
        def self.hold_on
          @holding.reject! { |held| let_go?(held) }
          @holding.each do |held|
            held[0].each { |button| Buttons.press(button) }
            held[1] -= 1
          end
          @holding.reject! { |held| held[1] <= 0 }
        end

        # Tells the game's buttons the pointer presses on a part with press: in this frame and for
        # how many frames: none unless the part shows under the pointer and the window its active:
        # names, the one it follows by default, has the cursor, or active: is true.
        #
        # @param part [Layer::Part] The part.
        # @param position [Array<Integer>] The pointer.
        # @return [Array] The buttons, empty for none, and the frames they are pressed.
        def self.presses(part, position)
          press = part.node.params[:press]
          return [[], 0] unless active?(pressed_window(part))
          return [[], 0] unless part.engine.shown? && part.engine.rect && GamePanes.on_part?(part.engine, position)
          return [Array(press[:click]), 1] if press[:click] && Mouse.clicked? && take(:left)
          return [Array(press[:right_click]), 1] if press[:right_click] && Mouse.right_clicked? && take(:right)
          return [[], 0] if Mouse.wheel == 0 || press[:wheel].nil? || !take(:wheel)

          [Array(Array(press[:wheel])[Mouse.wheel > 0 ? 0 : 1]), [press[:wheel_frames].to_i, 1].max]
        end

        # Tells whether a notch of the wheel stops holding its buttons, as its part is gone, the scene
        # changed or its window lost the cursor, and logs it then.
        #
        # @param held [Array] The hold: its buttons, frames left, part and scene.
        # @return [Boolean] Whether it stops.
        def self.let_go?(held)
          buttons, _frames, part, scene = held
          return false unless part.gone || !::SceneManager.scene.equal?(scene) || !active?(pressed_window(part))

          log("the wheel on #{part.node.params[:id] || part.node.type} stopped holding #{buttons.join(' and ')}, as the part, the scene or the cursor changed")
          true
        end

        # Tells the window that must have the cursor for the pointer on a part with press: to press:
        # the one its active: names, the one it follows by default.
        #
        # @param part [Layer::Part] The part.
        # @return [Object] The window.
        def self.pressed_window(part)
          press = part.node.params[:press]
          press.key?(:active) ? press[:active] : part.node.params[:game_window]
        end

        # Tells whether a game window shows the cursor; true stands for any window.
        #
        # @param window [Object] The window, or true.
        # @return [Boolean] Whether it is true, or a window that is not disposed and has the cursor.
        def self.active?(window)
          return true if window == true

          window.is_a?(::Window_Base) && !window.disposed? && window.active ? true : false
        end

        # Lets go of the buttons the wheel holds as a scene ends.
        def self.scene_ends
          @holding.each { |buttons, _frames, part| log("the wheel on #{part.node.params[:id] || part.node.type} stopped holding #{buttons.join(' and ')}, as the scene ends") }
          @holding.clear
        end

        # Tells the buttons the pointer on an amount presses in this frame: confirm for a click on
        # it, cancel for a right click, Right or Left for the wheel.
        #
        # @param window [Window_Base] The game window.
        # @return [Array<Symbol>] The buttons, empty for none.
        def self.amount_buttons(window)
          return NO_BUTTONS unless window.active && amount?(window) && free? && shown?(window)

          position = Mouse.position
          return NO_BUTTONS unless position && inside?(window, position)
          return [:C] if Mouse.clicked? && take(:left)
          return [:B] if Mouse.right_clicked? && take(:right)
          return NO_BUTTONS if Mouse.wheel == 0 || !take(:wheel)

          [Mouse.wheel > 0 ? :RIGHT : :LEFT]
        end

        # Tells whether a patch sets amount: on a window.
        #
        # @param window [Window_Base] The game window.
        # @return [Boolean] Whether it does.
        def self.amount?(window)
          state = window.instance_variable_get(:@mf_patch_state)
          state && state[:sets][:amount] ? true : false
        end

        # Hooks every class that defines process_handling or process_cursor_move itself, once the
        # game runs with the DLL.
        def self.start
          @off = OFF_LIST.select { |name| Object.const_defined?(name) }.map { |name| Object.const_get(name) }
          handlers = owners(:process_handling)
          movers = owners(:process_cursor_move)
          handlers.each do |owner|
            Hooks.around(owner, :process_handling, TAG, nil, :lend => true, :guard => "active || ::Mod_Framework::UI::Engine::GameMouse.pressing?") { |window, _args, original| Mod_Framework::UI::Engine::GameMouse.handling(window, original) }
          end
          movers.each do |owner|
            Hooks.around(owner, :process_cursor_move, TAG, nil, :lend => true, :guard => "active") do |window, _args, original|
              Mod_Framework::UI::Engine::GameMouse.cursor_move(window)
              original.call
            end
          end
          Hooks.outermost(::Input.singleton_class, :update, :after, TAG) { Mod_Framework::UI::Engine::GameMouse.follow_presses }
          Hooks.before(::Scene_Base, :terminate, TAG) { Mod_Framework::UI::Engine::GameMouse.scene_ends } if defined?(::Scene_Base)
          log("the mouse works the game's windows: #{handlers.size} classes handle input, #{movers.size} move cursors, #{@off.size} are left alone")
        end

        # Lists the owners of a method among Window_Selectable and its subclasses.
        #
        # @param name [Symbol] The method.
        # @return [Array<Module>] The classes or modules that define it.
        def self.owners(name)
          classes = [::Window_Selectable]
          ObjectSpace.each_object(Class) { |klass| classes << klass if klass < ::Window_Selectable }
          classes.map { |klass| klass.instance_method(name).owner }.uniq
        rescue => e
          log("looking for the game's windows FAILED, so only Window_Selectable follows the mouse: #{Logging.failure(e)}")
          [::Window_Selectable]
        end

        # Tells the button a click presses in a game list's process_handling: confirm for a left
        # click on a row, which it picks first, or anywhere on a list lit for all its rows, such as
        # the targets of an item used on the whole party; cancel for a right click anywhere. A left
        # click on a value's arrows steps that row's value instead and presses nothing.
        #
        # @param window [Window_Selectable] The game window.
        # @return [Symbol, nil] :C, :B or nil.
        def self.press_for(window)
          return nil unless free? && selectable?(window, true)

          position = Mouse.clicked? ? Mouse.position : nil
          if position && inside?(window, position)
            return :C if window.cursor_all && take(:left)

            stepped = GamePanes.step_at(window, position[0], position[1])
            return step(window, *stepped) if stepped && take(:left)

            index = index_at(window, position[0], position[1])
            if index && take(:left)
              window.select(index) if index != window.index
              return :C
            end
          end
          Mouse.right_clicked? && take(:right) ? :B : nil
        rescue => e
          log_once([:press, window.class, e.class], "a click on a #{window.class} FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
          nil
        end

        # Steps a row's value of a game list by the list's own step, which Left and Right call, the
        # row picked first.
        #
        # @param window [Window_Selectable] The game window.
        # @param index [Integer] The row.
        # @param step [Integer] -1 back or 1 on.
        # @return [nil] Always, as the click presses no button.
        def self.step(window, index, step)
          window.select(index) if index != window.index
          step < 0 ? window.cursor_left(false) : window.cursor_right(false)
          log("a click on the value arrows of row #{index} of #{window.class} stepped its value #{step < 0 ? 'back' : 'on'}")
          nil
        end

        # Tells whether a click presses a button for a window now.
        #
        # @return [Boolean] Whether one does.
        def self.pressing?
          @pressing ? true : false
        end

        # Runs a block with the buttons another window's click pressed taken off, so a click on one
        # window never presses for another.
        #
        # @param _window [Window_Selectable] The game window the block runs for.
        # @yield Runs process_handling.
        # @return [Object] What it returns.
        def self.without_foreign_presses(_window)
          held = @pressing[1].select { |button| Buttons.marked?(button) }
          held.each { |button| Buttons.release(button) }
          yield
        ensure
          held.each { |button| Buttons.press(button) } if held
        end

        # Tells whether a game list takes the mouse: shown whole, active, not left alone by the off
        # list unless a part with press: draws it, nor by its adoption, no amount, its cursor neither fixed nor, unless asked for a click, on
        # every row.
        #
        # @param window [Window_Selectable] The game window.
        # @param all [Boolean] Whether a list lit for all its rows takes it, as it takes a click.
        # @return [Boolean] Whether it does.
        def self.selectable?(window, all = false)
          return false unless shown?(window) && window.active
          return false if window.instance_variable_get(:@mf_mouse_off) || amount?(window)
          return false if window.cursor_fix || (window.cursor_all && !all)

          GamePanes.pressed?(window) || !@off.any? { |klass| window.is_a?(klass) }
        end

        # Tells whether a game window shows whole.
        #
        # @param window [Window_Base] The game window.
        # @return [Boolean] Whether it does.
        def self.shown?(window)
          !window.disposed? && window.visible && window.openness >= 255
        end

        # Tells whether a point of the screen lies on a game window.
        #
        # @param window [Window_Base] The game window.
        # @param position [Array<Integer>] The point.
        # @return [Boolean] Whether it does.
        def self.inside?(window, position)
          pane = GamePanes.inside?(window, position)
          return pane unless pane.nil?

          left, top = UI.window_origin(window)
          position[0] >= left && position[1] >= top && position[0] < left + window.width && position[1] < top + window.height
        end

        # Takes a click for one window, once per frame.
        #
        # @param click [Symbol] :left or :right.
        # @return [Boolean] Whether it was still free in this frame.
        def self.take(click)
          return false if @taken[click] == Key.frame

          @taken[click] = Key.frame
          true
        end

        # Tells the rows of a game list that show, as the first and the one after the last.
        #
        # @param window [Window_Selectable] The game window.
        # @return [Array<Integer>] The rows.
        def self.shown_rows(window)
          columns = window.col_max
          first = window.top_row * columns
          [first, [first + (window.page_row_max + 1) * columns, window.item_max].min]
        end

        # Scrolls a game list by the wheel's notches, its cursor kept among the rows that show.
        #
        # @param window [Window_Selectable] The game window.
        # @param notches [Integer] The notches, positive away from the player.
        def self.scroll(window, notches)
          last_top = [window.row_max - window.page_row_max, 0].max
          window.top_row = [[window.top_row - notches * WHEEL_ROWS, 0].max, last_top].min
          columns = window.col_max
          first = window.top_row * columns
          last = [(window.top_row + window.page_row_max) * columns - 1, window.item_max - 1].min
          window.select(first) if window.index < first
          window.select(last) if window.index > last
        end
        private_class_method :press_for, :step, :tabs?, :without_foreign_presses, :selectable?, :shown?, :inside?, :take, :scroll, :aim_at, :wheel_step, :reachable?,
                             :amount_buttons, :amount?, :presses, :hold_on, :let_go?, :pressed_window, :active?

        Run.on_start("game mouse", :dll => true) { Mod_Framework::UI::Engine::GameMouse.start }
      end
    end
  end
end
