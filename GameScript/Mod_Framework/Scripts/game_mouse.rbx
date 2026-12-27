#----------------------------------------------------------------
#  game_mouse.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Framed the row under the pointer, which only a click picks
#                            - Scrolled a list by the wheel without its cursor, which the player's next key brings back into sight
#                            - Took the window of a list of windows clicked at once, no longer a step of its cursor a frame
#                            - Scrolled a list whose columns scroll by a page a notch
#                            - Pressed a click's button in the frame after a root beside the window gave the buttons back
#                            - Picked a row once for a double click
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
      # The mouse on the game's own windows: the pointer frames the row under it where a part of the
      # framework draws it, the wheel scrolls a list, a click picks the row under the pointer and
      # confirms it and a right click cancels, each inside the game's own gates, so whether a row can
      # be picked and which sound plays stay the window's. Neither the pointer nor the wheel moves the
      # game's cursor; after the wheel Up, Down, L or R brings the cursor back into sight and goes on
      # from there, and Left, Right or a button that acts on its row only brings it back.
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

        # The buttons that go on from the cursor of a game list the wheel scrolled away.
        LINE_BUTTONS = [:UP, :DOWN, :L, :R].freeze

        # The buttons that act on the row of a game list's cursor, the sides as they may step its value.
        SIDE_BUTTONS = [:LEFT, :RIGHT].freeze
        ROW_BUTTONS = [:C, :A, :X, :Y, :Z].freeze

        # The buttons of no click, which an update without one gets, so it makes no list.
        NO_BUTTONS = [].freeze

        # The frame each click was last taken in, so one click presses for one window.
        @taken = {}

        # The classes of OFF_LIST the game has.
        @off = []

        # The window whose update presses buttons for a click on it, with those buttons.
        @pressing = nil

        # The row framed under the pointer, as [part, window, row or nil for the whole window], nil for
        # none.
        @light = nil

        # What the pointer was looked up for last, as [window, part, its scroll, whether the pointer is
        # on the screen].
        @looked_up = []

        # The frame a window last took the pointer for its light in.
        @light_frame = 0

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

            buttons << rule.click if rule.click && Mouse.clicked? && take(:left, window)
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

          button = held_press(window, press_for(window))
          return keep_scroll(window) { original.call } unless button

          window.instance_variable_set(:@mf_handling, true)
          Buttons.press(button)
          begin
            original.call
          ensure
            Buttons.release(button)
            window.instance_variable_set(:@mf_handling, false)
          end
        end

        # Runs a game list's process_handling and leaves the list where the wheel scrolled it when the
        # pointer pressed a button for it elsewhere, such as Right for a click on the Library's page.
        #
        # @remarks The game scrolls a list to its cursor each time it makes it active again.
        # @param window [Window_Selectable] The game window.
        # @yield Runs process_handling.
        # @return [Object] What it returns.
        def self.keep_scroll(window)
          return yield unless scrolled_away?(window) && (ROW_BUTTONS + SIDE_BUTTONS).any? { |button| Buttons.marked?(button) }

          row = window.index
          top = window.top_row
          result = yield
          window.top_row = top if !window.disposed? && window.index == row
          result
        end
        private_class_method :keep_scroll

        # Has the click of this frame on a window press its button in the next frame, for the click
        # that took the keys back from a root beside the window.
        #
        # @remarks The buttons a root gave back reach the game only from the next frame on.
        # @param window [Window_Selectable] The game window.
        def self.keep_click(window)
          window.instance_variable_set(:@mf_kept_press, [nil, Key.frame])
        end

        # Tells the button a click presses for a window now: this frame's, unless keep_click keeps it
        # for the next frame, else the one kept in the frame before.
        #
        # @param window [Window_Selectable] The game window.
        # @param button [Symbol, nil] The button of this frame's click.
        # @return [Symbol, nil] The button, nil for none.
        def self.held_press(window, button)
          kept = window.instance_variable_get(:@mf_kept_press)
          return button unless kept

          clicked = kept[1] == Key.frame
          window.instance_variable_set(:@mf_kept_press, clicked && button ? [button, Key.frame] : nil)
          return nil if clicked

          button || (kept[1] == Key.frame - 1 ? kept[0] : nil)
        end
        private_class_method :held_press

        # Follows the pointer on a game list before it moves its cursor, once a frame: the wheel
        # scrolls it and the row under the pointer is framed, the cursor staying where it is.
        #
        # @param window [Window_Selectable] The game window.
        def self.cursor_move(window)
          return if window.instance_variable_get(:@mf_mouse_frame) == Key.frame

          window.instance_variable_set(:@mf_mouse_frame, Key.frame)
          return unless selectable?(window) && window.cursor_movable?

          come_back(window)
          return unless free?

          turn(window) if Mouse.wheel != 0
          light_row(window)
        rescue => e
          log_once([:cursor, window.class, e.class], "the pointer on a #{window.class} FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
        end

        # Scrolls a game list by the wheel turned over it in this frame.
        #
        # @param window [Window_Selectable] The game window.
        def self.turn(window)
          position = Mouse.position
          scroll(window, Mouse.wheel) if position && inside?(window, position) && take(:wheel)
        end
        private_class_method :turn

        # Frames the row under the pointer of a game list, but no row the window greys; it looks for
        # the row again only once the pointer or the list moved.
        #
        # @param window [Window_Selectable] The game window.
        def self.light_row(window)
          @light_frame = Key.frame
          pane = GamePanes.pane_of(window)
          return show_light(nil, window) unless pane.respond_to?(:light)

          scroll = pane.light_scroll(window)
          known = @looked_up
          return if !Mouse.moved? && known[0].equal?(window) && known[1].equal?(pane) && known[2] == scroll && known[3] == Mouse.over?

          @looked_up = [window, pane, scroll, Mouse.over?]
          position = Mouse.position
          index = position && inside?(window, position) ? index_at(window, position[0], position[1]) : nil
          index = nil if index && GamePanes.greyed?(window, index)
          show_light(index && pane, window, index)
        end
        private_class_method :light_row

        # Frames a row on the part that draws it, taking the frame off the row before.
        #
        # @param pane [Component, nil] The part, nil for no frame.
        # @param window [Window_Base] The game window.
        # @param index [Integer, nil] The row, nil for the whole window of a list of windows.
        def self.show_light(pane, window, index = nil)
          lit = @light
          return if pane.nil? && lit.nil?
          return if lit && lit[0].equal?(pane) && lit[1].equal?(window) && lit[2] == index

          lit[0].light(nil) if lit && !lit[0].equal?(pane)
          pane.light(window, index) if pane
          @light = pane && [pane, window, index]
        end
        private_class_method :show_light

        # Takes the frame off the row under the pointer once no window took the pointer for it since
        # the frame before, as its window closed, waits or lies under a root. Called after every
        # Input.update.
        def self.settle_light
          return unless @light && @light_frame < Key.frame - 1

          @looked_up = []
          show_light(nil, nil)
        rescue => e
          @light = nil
          log_once([:light, e.class], "taking the frame off a row FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
        end

        # Brings the cursor of a game list the wheel scrolled away back into sight for the player's
        # next key.
        #
        # @param window [Window_Selectable] The game window.
        def self.come_back(window)
          return unless scrolled_away?(window) && brings_back?(true)

          window.instance_variable_set(:@mf_wheeled, false)
          return window.ensure_cursor_visible unless sideways?(window)

          window.top_col = window.col - window.col % window.page_col_max
        end
        private_class_method :come_back

        # Tells whether a key of the player brings a cursor the wheel scrolled back into sight now; one
        # that acts on its row does nothing else while the cursor is out of sight.
        #
        # @param away [Boolean] Whether the cursor is out of sight.
        # @return [Boolean] Whether one does.
        def self.brings_back?(away)
          acts = pressed_key?(:trigger?, ROW_BUTTONS) || pressed_key?(:repeat?, SIDE_BUTTONS)
          return false unless acts || pressed_key?(:repeat?, LINE_BUTTONS)

          (ROW_BUTTONS + SIDE_BUTTONS).each { |button| Buttons.swallow(button) } if acts && away
          true
        end
        private_class_method :brings_back?

        # Tells whether the player presses one of some buttons, leaving out those the pointer presses,
        # such as Right for a click on the Library's page.
        #
        # @param method [Symbol] :trigger? or :repeat?.
        # @param buttons [Array<Symbol>] The game's buttons.
        # @return [Boolean] Whether the player does.
        def self.pressed_key?(method, buttons)
          buttons.any? { |button| !Buttons.marked?(button) && ::Input.send(method, button) }
        end
        private_class_method :pressed_key?

        # Tells whether the wheel scrolled the cursor of a game list out of sight.
        #
        # @param window [Window_Selectable] The game window.
        # @return [Boolean] Whether it did.
        def self.scrolled_away?(window)
          return false unless window.instance_variable_get(:@mf_wheeled) && window.index >= 0 && !window.cursor_all
          return window.col < window.top_col || window.col > window.bottom_col if sideways?(window)

          window.row < window.top_row || window.row >= window.top_row + GamePanes.rows_shown(window)
        end

        # Tells whether a game list lays its rows out in columns that scroll sideways, such as Scene
        # Recollection's and the Jukebox's.
        #
        # @param window [Window_Selectable] The game window.
        # @return [Boolean] Whether it does.
        def self.sideways?(window)
          window.respond_to?(:page_col_max)
        end
        private_class_method :sideways?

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

        # Works the pointer on a list of windows the scene arranges itself, once a frame, as one of
        # them updates and before the scene reads Input: it frames the window under the pointer, the
        # wheel scrolls the list, a click takes the scene's cursor to the window clicked and presses
        # confirm, and a right click presses cancel. It acts only while the window with the cursor is
        # active, so the keys of a box the scene opened over the list stay its own, and only on a
        # window the cursor can reach.
        #
        # @param window [Window_Base] The window updating.
        def self.list_update(window)
          pane = GamePanes.pane_of(window)
          return unless pane.respond_to?(:window_at_point) && pane.followed_frame != Key.frame

          pane.followed_frame = Key.frame
          windows = pane.windows
          picked = windows.find { |each| GamePanes.cursor_on?(each) }
          return unless picked && picked.active

          list_back
          return unless free?

          position = Mouse.position
          target = nil
          if position && GamePanes.inside?(window, position)
            return Buttons.press(:B) if Mouse.right_clicked? && take(:right)

            scroll_list(Mouse.wheel) if Mouse.wheel != 0 && take(:wheel)
            target = GamePanes.window_at(pane, position)
            target = nil unless target && reachable?(windows.index(target))
          end
          @light_frame = Key.frame
          show_light(target && pane, target)
          take_window(windows, picked, target) if target && Mouse.clicked? && take(:left)
        rescue => e
          log_once([:list, window.class, e.class], "the pointer on a list of #{window.class} FAILED: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
        end

        # Scrolls the list of windows the running scene arranges itself by the wheel's notches,
        # without its cursor.
        #
        # @param notches [Integer] The notches, positive away from the player.
        def self.scroll_list(notches)
          scene = Game.current_scene
          return unless scene.respond_to?(:top_index=, true) && scene.respond_to?(:visible_max, true) && scene.respond_to?(:item_max, true)

          top = UI.within(scene.send(:top_index) - notches * WHEEL_ROWS, 0, [scene.send(:item_max) - scene.send(:visible_max), 0].max)
          return if top == scene.send(:top_index)

          scene.send(:top_index=, top)
          draw_page(scene)
          scene.instance_variable_set(:@mf_wheeled, true)
        end

        # Has a scene draw the windows of its list in sight, as the save files draw only the pages that
        # showed.
        #
        # @param scene [Scene_Base] The scene.
        def self.draw_page(scene)
          scene.send(:draw_page) if scene.respond_to?(:draw_page, true)
        end
        private_class_method :draw_page

        # Brings the cursor of the running scene's list of windows back into sight as come_back does
        # a game list's.
        def self.list_back
          scene = Game.current_scene
          return unless scene.instance_variable_get(:@mf_wheeled)

          index = scene.send(:index)
          return unless brings_back?(index < scene.send(:top_index) || index > scene.send(:bottom_index))

          scene.instance_variable_set(:@mf_wheeled, false)
          scene.send(:ensure_cursor_visible)
        end

        # Takes the running scene's cursor to the window of its list that was clicked, as the scene
        # itself does once its index moved, and presses confirm.
        #
        # @param windows [Array<Window_Base>] The list's windows.
        # @param picked [Window_Base] The window with the cursor.
        # @param target [Window_Base] The window clicked.
        def self.take_window(windows, picked, target)
          unless target.equal?(picked)
            scene = Game.current_scene
            unless scene.respond_to?(:ensure_cursor_visible, true) && target.respond_to?(:selected=)
              return log_once([:take_window, scene.class], "#{scene.class} has no cursor a click on its windows can move, so it takes none")
            end

            scene.instance_variable_set(:@index, windows.index(target))
            scene.send(:ensure_cursor_visible)
            draw_page(scene)
            picked.selected = false
            target.selected = true
          end
          Buttons.press(:C)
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
          return [Array(press[:click]), 1] if press[:click] && Mouse.clicked? && take(:left, part)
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
          Hooks.outermost(::Input.singleton_class, :update, :after, TAG) do
            Mod_Framework::UI::Engine::GameMouse.settle_light
            Mod_Framework::UI::Engine::GameMouse.follow_presses
          end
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
            return step(window, *stepped) if stepped && take(:left, window)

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

        # Takes a click or a notch for one window, once per frame.
        #
        # @param click [Symbol] :left, :right or :wheel.
        # @param taker [Object, nil] What takes a left click again and again, nil for a pick, see
        #   Mouse.click_for?.
        # @return [Boolean] Whether it was still free in this frame.
        def self.take(click, taker = nil)
          return false if @taken[click] == Key.frame || (click == :left && !Mouse.click_for?(taker))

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

        # Scrolls a game list by the wheel's notches without its cursor: a row a notch, or a page of
        # columns in a list that scrolls sideways.
        #
        # @param window [Window_Selectable] The game window.
        # @param notches [Integer] The notches, positive away from the player.
        def self.scroll(window, notches)
          window.instance_variable_set(:@mf_wheeled, true)
          if sideways?(window)
            page = window.page_col_max
            return window.top_col = UI.within(window.top_col - notches * page, 0, (window.col_max - 1) / page * page)
          end

          window.top_row = UI.within(window.top_row - notches * WHEEL_ROWS, 0, [window.row_max - GamePanes.rows_shown(window), 0].max)
        end
        private_class_method :press_for, :step, :without_foreign_presses, :selectable?, :shown?, :inside?, :take, :scroll, :take_window, :scroll_list, :list_back, :reachable?,
                             :amount_buttons, :amount?, :presses, :hold_on, :let_go?, :pressed_window, :active?

        Run.on_start("game mouse", :dll => true) { Mod_Framework::UI::Engine::GameMouse.start }
      end
    end
  end
end
