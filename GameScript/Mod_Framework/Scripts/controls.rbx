#----------------------------------------------------------------
#  controls.rbx
#
#  Changelog:
#      Paulinchen  2026-12-10: Added Controls.hold_back_held, which the layout's switch and the start's loading share
#      Paulinchen  2026-11-15: Took the keys of WASD's directions, confirm and cancel from the rows the player binds them on, told C#
#                              and named in the help of Layout
#                            - Left the pick of the layout to the Layout row of the Keybinds page
#                            - Left Reset Hotkeys to the Hotkeys page
#      Paulinchen  2026-11-14: Named the key bound to a game hotkey inside its help places, and added Reset Hotkeys under Controls
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # The layout of the keyboard on the game's buttons, which the player picks in the row Layout
      # of the Keybinds page: Classic, the game's own keys as its key settings (F1) bind them, or WASD,
      # the table of WASD_KEYS with the directions, confirm and cancel on the keys of their rows on the
      # Keybinds page, where F1's keyboard keys count for nothing and its gamepad buttons still do.
      # Every reader of the game's Input follows through Buttons and Capture.
      #
      # A button held while the layout changes counts only once it was let go, so the press that
      # switched never acts again under the new layout. Without the DLL and on JoiPlay the layout is
      # always Classic and the row Layout does not show.
      module Controls
        # The setting that keeps the layout in the framework's settings.
        SETTING = "ui_controls"

        # The layouts as the setting keeps them.
        CLASSIC = "classic"
        WASD = "wasd"

        # The layouts' names in the row Layout and the log.
        NAMES = { CLASSIC => "Classic", WASD => "WASD" }

        # The help of the row Layout, the keys of WASD's up, left, down, right, confirm and cancel going
        # in.
        HELP = "Classic: the game's keys, as its key settings set them. WASD: %s %s %s %s move, %s confirms, " \
               "%s cancels, 1 2 3 are the extra buttons. The arrows work in both."

        # The topic that tells C#'s input model the layout, InputModel.ControlsTopic in C#.
        TOPIC = "input.controls"

        # Windows' codes of the keys of each game button in WASD until the player binds the rows, besides
        # the arrows and the numpad's directions, which the game reads itself in both layouts.
        WASD_KEYS = { :UP => [0x57], :DOWN => [0x53], :LEFT => [0x41], :RIGHT => [0x44], :C => [0x45, 0x20, 0x0D],
                      :B => [0x1B, 0x60, 0x2D], :A => [0x10], :X => [0x31], :Y => [0x32], :Z => [0x33],
                      :L => [0x51, 0x21], :R => [0x52, 0x22] }

        # The game hotkeys whose rows bind the keys of WASD's directions, confirm and cancel, by
        # button, in the order C# takes them (ButtonAssignment.RowButtons).
        ROW_ACTIONS = [[:UP, :game_up], [:DOWN, :game_down], [:LEFT, :game_left], [:RIGHT, :game_right], [:C, :game_confirm], [:B, :game_cancel]]

        # The keys of a button that always work in WASD, whatever its row binds: Space and Enter
        # confirm, the numpad's 0 cancels by either of its codes.
        FIXED_KEYS = { :C => [0x20, 0x0D], :B => [0x60, 0x2D] }

        # The names of the game's buttons in WASD, in key help and the game's own help texts.
        WASD_NAMES = { :C => "E", :B => "Esc", :A => "Shift", :X => "1", :Y => "2", :Z => "3", :L => "Q", :R => "R" }

        # The game's Vocab readers of its buttons' names, by button.
        VOCAB = { :A => :key_a, :B => :key_b, :C => :key_c, :X => :key_x, :Y => :key_y, :Z => :key_z, :L => :key_l, :R => :key_r }

        # The direction buttons with the number dir4 and dir8 answer for each, and the number of each
        # pair of directions dir8 answers.
        DIRECTIONS = { :DOWN => 2, :LEFT => 4, :RIGHT => 6, :UP => 8 }
        DIAGONALS = { [:DOWN, :LEFT] => 1, [:DOWN, :RIGHT] => 3, [:UP, :LEFT] => 7, [:UP, :RIGHT] => 9 }

        # The bit of GetAsyncKeyState's answer while a key is held.
        HELD_BIT = 0x8000

        # Who the hooks are registered by.
        TAG = "Mod Framework controls"

        # The layout in use, nil until read.
        @layout = nil

        # The buttons held while the layout changed, each true until it reads up.
        @stale = {}

        # Whether F1's keyboard keys of each button were held at the last read in WASD.
        @typed = {}

        # The keys read in this read of the buttons, each code with whether it is held.
        @down = {}

        # The keys of each game button in WASD and the keys' serial they were read at, nil until read.
        @wasd_keys = nil
        @wasd_serial = nil

        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "controls"

        # Tells whether the player may pick a layout here: the DLL reads the keys, and the game does
        # not run on JoiPlay, which keeps Classic.
        #
        # @return [Boolean] Whether they may.
        def self.supported?
          Mod_Framework.available? && Mod_Framework.platform != Mod_Framework::JOIPLAY
        end

        # Tells the layout in use, read from the settings the first time; always Classic where the
        # player may not pick one.
        #
        # @return [String] CLASSIC or WASD.
        def self.layout
          @layout ||= supported? ? read_setting : CLASSIC
        end

        # Tells whether WASD is in use.
        #
        # @return [Boolean] Whether it is.
        def self.wasd?
          layout == WASD
        end

        # Names the layout in use, or another one.
        #
        # @param which [String, nil] CLASSIC or WASD, nil for the one in use.
        # @return [String] "Classic" or "WASD".
        def self.name(which = nil)
          NAMES[which || layout]
        end

        # Picks a layout, keeps it in the settings and tells C#; every button held now counts only
        # once it was let go. Logged with where it was picked.
        #
        # @param which [String] CLASSIC or WASD.
        # @param where [String] Where the player picked it, for the log.
        # @return [Boolean] Whether the layout changed.
        def self.switch(which, where)
          return false unless NAMES.key?(which) && which != layout

          unless supported?
            log("#{NAMES[which]} refused: the layout cannot change without the DLL or on JoiPlay")
            return false
          end

          before = layout
          @layout = which
          hold_back_held
          @typed.clear
          kept = Settings.store(SETTING, which)
          log("#{NAMES[before]} -> #{NAMES[which]} (#{where}), #{kept ? 'saved to' : 'NOT saved to'} Mod_Framework.ini")
          tell
          Serials.bump(:keys)
          Hotkeys.log_keys
          true
        end

        # Has every button held now count only once it was let go, such as a key held as the layout
        # changes or as the title's commands open.
        def self.hold_back_held
          Capture.held_buttons.each { |button| @stale[button] = true }
        end

        # Tells the keyboard's keys of one of the game's buttons in the layout in use: F1's in
        # Classic, wasd_keys in WASD.
        #
        # @param button [Symbol] The game's button, such as :B.
        # @return [Array<Integer>] Windows' codes of the keys.
        def self.keys(button)
          wasd? ? wasd_keys[button] || [] : Pad.keys(button)
        end

        # Tells the keys of each game button in WASD: WASD_KEYS, with the directions, confirm and
        # cancel on the keys their rows hold, read anew once the keys' serial changed.
        #
        # @return [Hash{Symbol => Array<Integer>}] Windows' codes of the keys by button.
        def self.wasd_keys
          serial = Serials.serial(:keys)
          return @wasd_keys if @wasd_keys && @wasd_serial == serial

          keys = WASD_KEYS.dup
          row_keys.each { |button, code| keys[button] = ([code] + FIXED_KEYS[button].to_a).uniq }
          @wasd_serial = serial
          @wasd_keys = keys
        end

        # Tells the key each row of WASD's directions, confirm and cancel holds.
        #
        # @return [Array<Array>] Each button with Windows' code of its key, in the order of ROW_ACTIONS.
        def self.row_keys
          ROW_ACTIONS.map do |button, action|
            code = defined?(Mod_Framework::Hotkeys) ? Mod_Framework::Hotkeys.code(action, WASD).to_i : 0
            [button, code > 0 ? code : WASD_KEYS[button].first]
          end
        end

        # Names one of the game's buttons in WASD.
        #
        # @param button [Symbol] The game's button, such as :C.
        # @return [String, nil] Its name, such as "E"; nil in Classic and for a direction.
        def self.button_name(button)
          wasd? ? wasd_name(button) : nil
        end

        # Names one of the game's buttons by its key in WASD: confirm and cancel by the keys their rows
        # hold, the others by WASD_NAMES.
        #
        # @param button [Symbol] The game's button, such as :C.
        # @return [String, nil] Its name, such as "E"; nil for a direction.
        def self.wasd_name(button)
          button = button.to_sym
          return Options::Keys.name(wasd_keys[button].first) if FIXED_KEYS.key?(button)

          WASD_NAMES[button]
        end

        # Tells the help of the row Layout, naming the keys WASD's rows hold.
        #
        # @return [String] The help.
        def self.help
          keys = Hash[row_keys]
          format(HELP, *[:UP, :LEFT, :DOWN, :RIGHT, :C, :B].map { |button| Options::Keys.name(keys[button]) })
        end

        # Takes a change of the keys WASD's rows hold: reads them anew, tells C# and logs them.
        def self.rows_moved
          @wasd_keys = nil
          return unless supported?

          tell
          log("the WASD keys: #{row_keys.map { |button, code| "#{button} #{Options::Keys.name(code)}" }.join(', ')}")
        end

        # Tells whether a game button the layout covers is held now, for Capture's read of the
        # buttons once a frame: in Classic as the device reports it, in WASD by its keys of
        # WASD_KEYS or, but for F1's keyboard keys, as the device reports it, so a gamepad still
        # counts; a button held through a change of the layout reads up until it was let go.
        #
        # @param button [Symbol] The game's button.
        # @param reader [#call] Reads a button as the device reports it.
        # @return [Boolean] Whether it is held.
        def self.held?(button, reader)
          held = wasd? && WASD_KEYS.key?(button) ? wasd_held?(button, reader) : reader.call(button) ? true : false
          return held unless @stale[button]

          @stale.delete(button) unless held
          false
        end

        # Starts a read of the buttons, which reads each key once.
        def self.start_read
          @down.clear unless @down.empty?
        end

        # Tells whether a button held through a change of the layout still reads up, for the game's
        # reads in Classic.
        #
        # @param button [Symbol] The game's button.
        # @return [Boolean] Whether it does.
        def self.stale?(button)
          @stale[button] == true
        end

        # Tells whether any button held through a change of the layout still reads up.
        #
        # @return [Boolean] Whether one does.
        def self.any_stale?
          !@stale.empty?
        end

        # Tells whether the layout answers a button to the game itself instead of the device.
        #
        # @param button [Symbol] The game's button, such as :C.
        # @return [Boolean] Whether it does: in WASD, a button of WASD_KEYS.
        def self.answers?(button)
          wasd? && WASD_KEYS.key?(button)
        end

        # Answers Input.dir4 or dir8 in WASD from the directions held at the frame's read: of two
        # crossing directions dir4 takes the one that went down last, and two opposite ones cancel.
        #
        # @param method [Symbol] :dir4 or :dir8.
        # @return [Integer] The numpad's number of the direction, 0 for none.
        def self.direction(method)
          vertical = axis(:UP, :DOWN)
          horizontal = axis(:LEFT, :RIGHT)
          return DIRECTIONS[vertical || horizontal].to_i if vertical.nil? || horizontal.nil?
          return DIAGONALS[[vertical, horizontal]] if method == :dir8

          Capture.held_frames(horizontal) <= Capture.held_frames(vertical) ? DIRECTIONS[horizontal] : DIRECTIONS[vertical]
        end

        # Has every reader of the game's key names name the WASD keys while WASD is in use, logs the
        # layout at the start and tells C#. Called once the game runs.
        def self.start
          unless supported?
            # Without the DLL no setting is read, so a saved WASD cannot be told from Classic.
            if !Mod_Framework.available?
              log("WASD needs the framework's DLL; Classic is used")
            elsif read_setting == WASD
              log("WASD is not used on JoiPlay; Classic is used")
            end
            @layout = CLASSIC
            return
          end

          tell
          wrap_vocab
          log(name)
          log("F1's keyboard keys are not used in WASD; its pad buttons are") if wasd?
        end

        # Reads the layout the settings keep; a missing value is Classic, and so is one that names
        # no layout, logged.
        #
        # @return [String] CLASSIC or WASD.
        def self.read_setting
          stored = Settings.setting(SETTING).to_s
          return stored if NAMES.key?(stored)

          log("\"#{stored}\" in Mod_Framework.ini is no layout; Classic is used") unless stored.empty?
          CLASSIC
        end
        private_class_method :read_setting

        # Tells C#'s input model the layout in use and the keys WASD's rows hold.
        def self.tell
          Mod_Framework.bridge.call(TOPIC, [layout, row_keys.map { |_button, code| code }])
        rescue => e
          log_once([:tell, e.class], "telling the DLL the layout FAILED: #{Logging.failure(e)}")
        end
        private_class_method :tell

        # Tells whether a button is held in WASD: one of its keys is held, or the device reports it
        # while none of the keyboard keys F1 binds to it is held now or was at the last read, so a key
        # F1 binds, such as A for X, presses nothing even in the frame it is let go.
        #
        # @param button [Symbol] The game's button.
        # @param reader [#call] Reads a button as the device reports it.
        # @return [Boolean] Whether it is held.
        def self.wasd_held?(button, reader)
          own = any_down?(wasd_keys[button])
          return own || (reader.call(button) ? true : false) if DIRECTIONS.key?(button)

          typed = any_down?(Pad.keys(button))
          was = @typed[button]
          @typed[button] = typed
          own || (!typed && !was && reader.call(button) ? true : false)
        end
        private_class_method :wasd_held?

        # Tells whether one of some keys is held now, each key read once per read of the buttons.
        #
        # @param codes [Array<Integer>] Windows' codes of the keys.
        # @return [Boolean] Whether one is.
        def self.any_down?(codes)
          place = 0
          while place < codes.size
            return true if down?(codes[place])

            place += 1
          end
          false
        end
        private_class_method :any_down?

        # Tells whether a key is held now, read from Windows once per read of the buttons.
        #
        # @param code [Integer] Windows' code of the key.
        # @return [Boolean] Whether it is.
        def self.down?(code)
          return @down[code] if @down.key?(code)

          @down[code] = Windows.api("user32", "GetAsyncKeyState", "l", "l").call(code) & HELD_BIT != 0
        end
        private_class_method :down?

        # Tells which direction of an axis is held, nil for none or both.
        #
        # @param one [Symbol] One direction, such as :UP.
        # @param other [Symbol] The opposite one.
        # @return [Symbol, nil] The direction held.
        def self.axis(one, other)
          first = !Capture.held_frames(one).nil?
          second = !Capture.held_frames(other).nil?
          first == second ? nil : first ? one : other
        end
        private_class_method :axis

        # Has the game's key names (Vocab.key_a and the others) name the WASD keys while WASD is in
        # use, whatever the game's Button Explanation option says, and inside a game hotkey's help
        # places the key the player bound to it.
        def self.wrap_vocab
          return unless defined?(::Vocab)

          VOCAB.each do |button, reader|
            next unless ::Vocab.respond_to?(reader)

            Hooks.around(::Vocab.singleton_class, reader, TAG) do |_vocab, _args, original|
              Mod_Framework::GameHotkeys.help_name(button) || Mod_Framework::UI::Engine::Controls.button_name(button) || original.call
            end
          end
        end
        private_class_method :wrap_vocab

        Run.on_start("controls") { Mod_Framework::UI::Engine::Controls.start }
      end
    end
  end
end
