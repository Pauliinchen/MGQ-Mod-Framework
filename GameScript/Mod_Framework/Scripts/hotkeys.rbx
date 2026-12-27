#----------------------------------------------------------------
#  hotkeys.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Let a mod forget a remembered hotkey it no longer defines before all of it loads
#      Paulinchen  2026-12-24: Took a hotkey defined without a key, by :key => :none, which the player binds
#                            - Kept every hotkey quiet while an open menu or a select's list holds the game's buttons
#                            - Kept a hotkey quiet while a window of another mod holds the game's buttons, logged with the window
#                            - Let a hotkey defined with over_windows: work over the windows of other mods
#                            - Told a group named Hotkeys as Keybinds where the player reads it
#      Paulinchen  2026-12-20: Let a part that reads a hotkey itself, such as a bar holding a window's button, claim its presses
#                            - Let a hotkey buzz at a press the opener of its component class refuses, by buzz:, and logged why in the log
#                              of the hotkey's mod too
#                            - Gave every claimed hotkey back on F12
#      Paulinchen  2026-12-02: Wrote the help of the jump keybind in plain words without a semicolon
#                            - Said in the help of the jump keybind that it moves between the areas of a window
#                            - Kept the keys of the hotkeys worked out until the keys' serial or the settings change
#                            - Escaped the remembered texts through Settings
#      Paulinchen  2026-11-15: Let a mod's keybind keep 1, 2 or 3 as its WASD key, the game's button winning where a screen reads it
#                            - Kept the WASD rows on their keys, shown in WASD alone, and told Controls of their keys
#                            - Let a game hotkey have a WASD key of its own, which it holds as a default and loses to a key the
#                              player takes for another until Save, Reset or that key puts it back, and drew a game hotkey's key
#                              dim on its row while it follows its input
#                            - Named Reset Keybinds and called hotkeys keybinds in its help and its places
#                            - Gave a hotkey no key once a key saved on another hotkey took its key, and named a hotkey's default
#                            - Moved Reset Hotkeys to the Hotkeys page, which drops its unsaved keys on Reset
#                            - Let a tab hotkey's opener decide what its press does
#                            - Named a hotkey's key for a key help, a game hotkey that follows its buttons as the game's key help does
#                            - Kept the game hotkeys on their buttons and without rows where the player picks no layout, as on JoiPlay
#      Paulinchen  2026-11-14: Took a hotkey's own chord, Alt+Enter of the engine's fullscreen, to put it back on its default
#                            - Logged the hotkeys with the layout in use, and judged a clash with the game's extra buttons by its keys
#                            - Kept a key per layout for every hotkey, with a WASD default of its own, and told whether a
#                              hotkey's key is held
#                            - Took the game's own uses as hotkeys that follow their input until bound, which game hotkeys of
#                              two menu screens may share, put a hotkey back on its default by its own key, and reset the keys
#                              bound in the layout in use
#      Paulinchen  2026-11-08: Forgot the remembered hotkeys a mod that loaded no longer defines
#      Paulinchen  2026-11-07: Listed the rows of Options > Mods with the remembered hotkeys of the mods that are on
#                            - Read typing from UI.typing?
#                            - Judged the framework's own keys anew once F1 binds other keys
#      Paulinchen  2026-11-06: Left a hotkey unbound whose kept key or default another hotkey holds
#                            - Refused a hotkey on one of the framework's own keys, by default or as kept
#                            - Called the engine's classes by their names under UI::Engine
#                            - Let the accept and decline hotkeys answer the question box of the UI layer
#      Paulinchen  2026-11-05: Made the key rows of every hotkey of the mods that are on, as a Hotkeys tab lists them
#                            - Looked for the hotkeys pressed without making a list every frame
#                            - Read a hotkey's key without making objects
#                            - Made the move hotkeys the framework's Move Up and Move Down of its mod list
#                            - Dropped keeping the framework's own hotkeys rowless beside an older MGQ Online
#                            - Kept every hotkey quiet while a part waits for the key the player presses, and told a hotkey's
#                              name without its group and the keys the other hotkeys have
#      Paulinchen  2026-11-04: Let a hotkey on a key of the game's extra buttons act wherever no screen uses that button, the
#                              clash logged once where one does
#                            - Defined the framework's hotkey held with an arrow to jump out of a list
#                            - Bumped the keys' serial once a key is bound, and noted it read where a hotkey's key is named
#                            - Took a key's name as a hotkey's key, told C#'s tree every hotkey with its key and whether it
#                              is off its scenes, and logged a part's hotkey the tree kept quiet
#      Paulinchen  2026-11-01: Defined the framework's hotkeys that move the mod under the cursor of the Mods screen's list
#      Paulinchen  2026-10-31: Told the key of a hotkey that fired just now, so a text field it opens leaves out its character
#                            - Opened and closed a root of the components by its hotkey, refusals logged
#      Paulinchen  2026-10-30: Remembered the hotkeys of the mods, so their keys can be bound while the mods are not loaded
#                            - Gave every hotkey a key row of the framework's Mod Config and dropped the plain rows
#                            - Kept the hotkeys quiet while a key row waits for its key
#                            - Kept its frame hooks outside those of every mod
#      Paulinchen  2026-10-29: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The hotkeys of every mod: keys the player binds on the Keybinds page, each kept in the
  # framework's settings, whose block runs when the key goes down on one of its scenes.
  #
  # A hotkey stays quiet while a question box is open, while a key row waits for its key, while a
  # text field types, when an open window of the framework took its key, such as Tab moving the
  # focus, while a menu or a select's list holds the game's buttons, and while a window of another
  # mod does, unless it is defined with :over_windows (see held_back). On a key of one of the game's
  # extra buttons in the layout in use (Shift, A, S and D as F1 binds them in Classic, Shift, 1, 2
  # and 3 in WASD) it works wherever no screen uses that button; where one does, the button wins and
  # the clash is logged once. Without the DLL no key is read, so no hotkey fires and none gets a row.
  # Where the player picks no layout (UI::Engine::Controls.supported?), as on JoiPlay, the game
  # hotkeys follow their buttons and get no rows, while the mods' hotkeys keep theirs.
  #
  # Each hotkey has a key per layout of the row Layout: Classic reads the key bound in Classic,
  # else :key; WASD reads the key bound in WASD, else :wasd_key or :key, unless WASD takes that key
  # for itself, where the hotkey has no key in WASD until the player binds one. A binding made in one
  # layout never counts in the other.
  #
  # The hotkeys of the mods in Patch are remembered in the framework's settings as they are defined,
  # so the title, where a Regular mod is not loaded, lists them and binds their keys; a key bound
  # that way applies when the mod defines the hotkey again. Once a mod loaded, those it no longer
  # defines are forgotten.
  module Hotkeys
    # The first words of the rows of the framework's own hotkeys.
    GROUP = "[Mod Framework Hotkeys] "

    # The word a group's name ends with in the code, as in "[MGQ Online Hotkeys] Chat", and the word
    # the player reads in its place.
    GROUP_WORD = /\A(\s*\[?[^\[\]]*) Hotkeys(?=\]|\z)/
    SHOWN_WORD = "\\1 Keybinds"

    # What the settings that remember a hotkey start with, the hotkey's action after it.
    REMEMBERED = "hotkey."

    # What the settings that keep a key bound while its hotkey was not defined start with, the
    # hotkey's action after it: in Classic, and in WASD.
    BOUND_LATER = "hotkey_bound."
    BOUND_LATER_WASD = "hotkey_bound_wasd."

    # What a hotkey's setting in WASD adds to its setting in Classic.
    WASD_SUFFIX = "_wasd"

    # What the log says WASD does with a key of one of the game's buttons, by the button.
    WASD_USES = { :UP => "moves up", :DOWN => "moves down", :LEFT => "moves left", :RIGHT => "moves right", :C => "confirms", :B => "cancels",
                  :L => "pages left", :R => "pages right", :X => "is the game's X button", :Y => "is the game's Y button", :Z => "is the game's Z button" }

    # Why a hotkey stays quiet while the game's own screen uses one of its extra buttons, the
    # button after it; the same words as C#'s tree.
    GAME_SCREEN_CLASH = "the game's screen uses the game's %s button"

    # The highest key code Windows has.
    MAX_CODE = 0xFE

    # Windows' codes of I and K, the keys that move the mod under the cursor of the framework's mod
    # list up and down until the player binds others; no key a list, the game or a known mod reads.
    MOVE_UP_KEY = 0x49
    MOVE_DOWN_KEY = 0x4B

    # Windows' code of Ctrl, held with an arrow to jump out of a list until the player binds another
    # key; C#'s tree reads it held, so it presses nothing by itself.
    LIST_JUMP_KEY = 0x11

    # The characters of a key's code as the store keeps it, for String#count.
    DIGITS = "0-9"

    # What Options::Keys.judge answers for the framework's own keys, which no hotkey sits on: the
    # keys it reads itself, such as Tab, the cancel keys, such as Esc and Numpad 0, and in WASD the
    # keys WASD gives a game button that Classic does not.
    FRAMEWORK_VERDICTS = [:framework, :keep, :wasd]

    # What code answers for a hotkey that stays unbound: no key, so nothing presses it.
    UNBOUND = 0

    # The name of the key that ends the wait of the WASD row Cancel, whose own default is Esc.
    NUMPAD_ZERO_NAME = "Numpad 0"

    # What a hotkey's store keeps for no key, once a key saved on another hotkey took its key.
    NONE = "none"

    # How strongly a hotkey holds the key it wants, the lowest first: a key its store kept, a default
    # while its store keeps none, a default in place of a kept key that was refused.
    SAVED = 0
    DEFAULT = 1
    FALLBACK = 2

    # A hotkey a mod defined.
    #
    # @!attribute action [Symbol] What it does, its name in the calls.
    # @!attribute default [Integer] Windows' code of its key in Classic until the player binds another.
    # @!attribute name [String] Its row's name in Options > Mods, its group first.
    # @!attribute help [String] Its row's help.
    # @!attribute scenes [Array<Class>, nil] The scenes it fires on, nil for every scene.
    # @!attribute store [#setting, #store] Where its key is kept.
    # @!attribute setting [String] Its key's name in the store in Classic; WASD adds WASD_SUFFIX.
    # @!attribute block [Proc, nil] What it does when its key goes down.
    # @!attribute logger [#log, nil] Where its failures are logged, nil for the framework's log.
    # @!attribute mod [String] The file of the mod that defined it.
    # @!attribute row [Symbol, nil] The key of its row in Options > Mods, nil while it has none.
    # @!attribute wasd_default [Integer] Windows' code of its key in WASD until the player binds
    #   another, UNBOUND for none.
    # @!attribute game [GameHotkeys::Use, nil] The game's use it moves, nil for a mod's hotkey.
    # @!attribute buzz [Boolean] Whether a press the opener of its component class refuses buzzes.
    # @!attribute over_windows [Boolean] Whether it works over the windows of other mods, though not over a menu, see held_back.
    Hotkey = Struct.new(:action, :default, :name, :help, :scenes, :store, :setting, :block, :logger, :mod, :row, :wasd_default, :game, :buzz, :over_windows)

    # The Keybinds page's row that forgets the keys bound in the layout in use.
    RESET_ROW = :mf_reset_hotkeys

    # Its name, help and question, the layout in use and the other going in.
    RESET_NAME = "Reset Keybinds"
    RESET_HELP = "Forgets the keys you bound in %s; each keybind takes its %s key again. Your %s keys stay."
    RESET_QUESTION = "Forget every key you bound for %s? Your %s keys stay."
    RESET_YES = "Reset"
    RESET_NO = "Cancel"

    # The hotkeys by action, in the order they were defined.
    @hotkeys = {}

    # The frame of UI::Engine::Key.frame whose keys were looked at, nil before the first.
    @fired = nil

    # The key of the last hotkey that fired and the frame of UI::Engine::Key.frame it fired in, nil for none.
    @recent = nil

    # Frames after a hotkey fired in which a text field it opened leaves out its character.
    RECENT_FRAMES = 1

    # The codes of the keys a hotkey's :key may name that are neither a letter, a digit nor an F key.
    KEY_CODES = { "TAB" => 0x09, "ENTER" => 0x0D, "SPACE" => 0x20, "PAGE UP" => 0x21, "PAGE DOWN" => 0x22, "END" => 0x23, "HOME" => 0x24,
                  "INSERT" => 0x2D, "DELETE" => 0x2E, "CTRL" => 0x11 }

    # The roots each hotkey opens and closes, by action.
    @roots = {}

    # Who reads each claimed hotkey's presses itself, see claim, by action.
    @claims = {}

    # Whether a key is one of the framework's own, by its code, as the DLL judged it.
    @framework_keys = {}

    # The keys' serial @framework_keys was judged at, nil before the first.
    @framework_serial = nil

    # What for_tree answered last, the scene and the keys' serial it answered for, nil until a hotkey
    # or a key changes.
    @for_tree = nil
    @for_tree_scene = nil
    @for_tree_serial = nil

    # The keys code and wanted worked out, by :code or :wanted, then by layout and action, and the
    # keys' serial and the settings' serial they were worked out at.
    @known = {}
    @known_serial = nil
    @known_settings = nil

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "hotkeys"

    # Defines a hotkey. Its key row comes into Options > Mods as the game runs.
    #
    # @param action [Symbol] What it does, unique among every mod's hotkeys, so it starts with the
    #   mod's name, such as :sample_windows_open.
    # @param options [Hash] :key (its key in Classic until the player binds another: a name such as
    #   "G" or "F5", Windows' code of the key, or :none for none until then), :wasd_key (its key in
    #   WASD, the same way; :key without; a game hotkey's own key in WASD, which it reads as bound while the player bound
    #   none there), :name
    #   (its row's name, its group first, such as "[Sample] Open the Sample Windows"), :help (its
    #   row's help), :scenes (the scene classes it fires on, every scene without), :store (an object
    #   with setting and store that keeps its key instead of the framework's settings), :setting (its
    #   key's name in the store, "key_<action>" without; WASD keeps it under the name with "_wasd"
    #   added), :log (where its failures and refused presses are logged, such as the mod's module),
    #   :buzz (true: a press the component its class opens refuses, such as by its window's if:,
    #   plays the buzzer), :over_windows (true: its block, pressed? and held? work over an open window
    #   of another mod too, but not over an open menu, such as for a bug report or a screenshot; false
    #   without).
    # @yield Runs when its key goes down on one of its scenes and it is not quiet.
    # @return [Boolean] Whether it was defined; a second definition of an action is refused, and so
    #   are a :key that is one of the framework's own keys in Classic and a :setting another hotkey
    #   keeps in the same store. A WASD key that WASD takes for itself leaves the hotkey without a
    #   key in WASD, logged, and the definition stands.
    def self.define(action, options = {}, &block)
      mod = UI::Engine::Root.mod_file(caller)
      return refuse(mod, "#{action.inspect} is no Symbol") unless action.is_a?(Symbol)
      return refuse(mod, "#{action} is defined already by #{@hotkeys[action].mod}") if @hotkeys.key?(action)

      key = options[:game] ? UNBOUND : key_code(options[:key])
      return refuse(mod, "#{action} has no key: #{options[:key].inspect}") unless options[:game] || key == UNBOUND || code?(key)
      if key != UNBOUND && framework_key?(key, action, UI::Engine::Controls::CLASSIC)
        return refuse(mod, "#{action} (#{options[:name] || action}) has #{Options::Keys.name(key)}, one of the framework's own keys, and stays unbound")
      end

      store = options[:store] || Settings
      setting = (options[:setting] || "key_#{action}").to_s
      taken = @hotkeys.values.find { |other| other.store.equal?(store) && other.setting == setting }
      return refuse(mod, "#{setting} is kept already by #{taken.action} of #{taken.mod}") if taken

      hotkey = Hotkey.new(action, key, (options[:name] || action).to_s, options[:help].to_s,
                          options[:scenes] ? Array(options[:scenes]) : nil, store, setting, block, options[:log], mod, nil, UNBOUND, options[:game],
                          options[:buzz] == true, options[:over_windows] == true)
      hotkey.wasd_default = hotkey.game ? game_wasd_default(options[:wasd_key]) : wasd_default(hotkey, options[:wasd_key])
      @hotkeys[action] = hotkey
      forget_known
      @for_tree = nil
      bind_waiting(hotkey)
      remember(hotkey)
      watch(hotkey)
      add_row(hotkey) if Run.started? && Mod_Framework.available?
      true
    rescue => e
      log("defining the hotkey #{action.inspect} FAILED: #{Logging.failure(e)}")
      false
    end

    # Reads the key of a hotkey: the one the player bound in a layout, else its default there, also
    # in place of a kept key that is no key or one of the framework's own keys. A hotkey never shares
    # its key with another, by the rule of holder.
    #
    # @param action [Symbol] The hotkey.
    # @param which [String, Symbol, nil] The layout, :classic or :wasd; the layout in use without.
    # @return [Integer, nil] Windows' code of its key, UNBOUND while another hotkey holds it or it has
    #   no key in that layout, and for a game hotkey where the player picks no layout; nil for a
    #   hotkey nobody defined.
    def self.code(action, which = nil)
      layout = layout_of(which)
      keys = known(:code, layout)
      return keys[action] if keys.key?(action)

      keys[action] = code_in(action, layout)
    end

    # Works out the key of a hotkey in a layout, see code.
    #
    # @param action [Symbol] The hotkey.
    # @param layout [String] The layout.
    # @return [Integer, nil] Windows' code of its key, see code.
    def self.code_in(action, layout)
      hotkey = @hotkeys[action]
      return nil unless hotkey
      return UNBOUND if hotkey.game && !UI::Engine::Controls.supported?

      saved = saved(hotkey, layout)
      return saved.is_a?(Integer) && saved > UNBOUND ? saved : default_of(hotkey, layout) if wasd_row?(hotkey)

      key = saved.is_a?(Integer) ? saved : default_of(hotkey, layout)
      return UNBOUND if key == UNBOUND

      holder = holder(hotkey, key, rank(saved), layout)
      return key unless holder || saved.is_a?(String)

      log_once([:key, action, layout, saved, holder && holder.action], key_note(hotkey, saved, key, holder, layout))
      holder ? UNBOUND : key
    rescue => e
      log_once([:code, action, e.class], "reading the key of #{action} FAILED, it keeps its default: #{Logging.failure(e)}")
      default_of(hotkey, layout)
    end
    private_class_method :code_in

    # Binds a key to a hotkey in a layout, kept in its store; the hotkey's own default there forgets
    # the binding instead, so the hotkey reads its default again.
    #
    # @param action [Symbol] The hotkey.
    # @param code [Integer] Windows' code of the key, or one of the hotkey's own keys, such as the
    #   chord Alt+Enter of the engine's fullscreen.
    # @param which [String, Symbol, nil] The layout, :classic or :wasd; the layout in use without.
    # @return [Boolean] Whether the key is kept.
    def self.bind(action, code, which = nil)
      hotkey = @hotkeys[action]
      layout = layout_of(which)
      back = hotkey ? own_keys(action, layout).include?(code) : false
      return false unless hotkey && (back || code?(code))

      kept = hotkey.store.store(setting_of(hotkey, layout), back ? "" : code) ? true : false
      forget_known
      UI::Engine::Controls.rows_moved if wasd_row?(hotkey)
      @for_tree = nil
      remember(hotkey)
      UI::Engine::Key.watch(code) if code?(code)
      UI::Engine::Serials.bump(:keys)
      named = UI::Engine::Controls.name(layout)
      unkept = kept ? "" : ", which its store did not keep"
      log(back ? "put #{hotkey.name} back on its default (#{label(action, layout)}) in #{named}#{unkept}" :
                 "bound #{hotkey.name} to #{label(action, layout)} in #{named} (key code #{code})#{unkept}")
      kept
    rescue => e
      log("binding #{action} to #{code} FAILED: #{Logging.failure(e)}")
      false
    end

    # Takes a hotkey's key away in a layout, as a key the player saved on another hotkey takes it: a
    # mod's or the framework's hotkey has no key there until the player binds one, a game hotkey
    # follows its buttons again, also one with a default key of its own there until Reset or that
    # key puts it back, and a remembered hotkey not defined now has no key once its mod defines it
    # again.
    #
    # @param action [Symbol, String] The hotkey.
    # @param which [String, Symbol, nil] The layout; the layout in use without.
    # @param taker [String, nil] The name of the hotkey that took the key, for the log.
    # @return [Boolean] Whether the store kept it.
    def self.unbind(action, which = nil, taker = nil)
      action = action.to_sym
      layout = layout_of(which)
      hotkey = @hotkeys[action]
      return unbind_later(action, layout, taker) unless hotkey
      if wasd_row?(hotkey)
        log("#{hotkey.name} keeps #{label(action, layout)}: a WASD row never loses its key")
        return false
      end

      before = label(action, layout)
      follows = hotkey.game && !code?(default_of(hotkey, layout))
      kept = hotkey.store.store(setting_of(hotkey, layout), follows ? "" : NONE) ? true : false
      forget_known
      @for_tree = nil
      remember(hotkey)
      UI::Engine::Serials.bump(:keys)
      log(lost_line(hotkey.name, before, taker, layout, hotkey.game ? "follows its buttons again" : nil, kept))
      kept
    rescue => e
      log("taking the key of #{action} FAILED: #{Logging.failure(e)}")
      false
    end

    # Tells the key a hotkey has in a layout while the player bound none there.
    #
    # @param action [Symbol] The hotkey.
    # @param which [String, Symbol, nil] The layout; the layout in use without.
    # @return [String] The key's name, such as "Q", a game hotkey's buttons, such as "S or D", or
    #   "None"; "" for a hotkey nobody defined.
    def self.default_label(action, which = nil)
      hotkey = @hotkeys[action]
      return "" unless hotkey

      layout = layout_of(which)
      default = default_of(hotkey, layout)
      return GameHotkeys.input_name(hotkey.game, layout) if hotkey.game && !code?(default)

      Options::Keys.name(default)
    end

    # Tells the key a hotkey has in a layout while the player bound none there.
    #
    # @param action [Symbol] The hotkey.
    # @param which [String, Symbol, nil] The layout; the layout in use without.
    # @return [Integer] Windows' code of the key, UNBOUND for none and for a game hotkey that follows
    #   its input there.
    def self.default_code(action, which = nil)
      hotkey = @hotkeys[action]
      hotkey ? default_of(hotkey, layout_of(which)) : UNBOUND
    end

    # Tells whether the key of a hotkey is held now in the layout in use, for a mod that mirrors a
    # held hotkey; quiet whenever pressed? is. A game hotkey answers as the game's own read at its
    # place would.
    #
    # @param action [Symbol] The hotkey.
    # @return [Boolean] Whether it is held.
    def self.held?(action)
      hotkey = @hotkeys[action]
      return false unless hotkey && Mod_Framework.available?
      return GameHotkeys.held?(hotkey.game) if hotkey.game

      code = code(action)
      return false unless code?(code) && UI::Engine::Key.down?(code)

      quiet_reason(hotkey, code).nil?
    end

    # Lists the keys that put a hotkey back on its default in a layout, which its row takes though
    # they may be another's: its default there, or for a game hotkey without one any key of its
    # input; Shift and Ctrl by either side.
    #
    # @param action [Symbol] The hotkey.
    # @param which [String, Symbol, nil] The layout; the layout in use without.
    # @return [Array<Integer>] Windows' codes, none for a hotkey without a default there.
    def self.own_keys(action, which = nil)
      hotkey = @hotkeys[action]
      return [] unless hotkey

      layout = layout_of(which)
      default = default_of(hotkey, layout)
      return GameHotkeys.input_keys(hotkey.game, layout) if hotkey.game && !code?(default)

      code?(default) ? GameHotkeys.with_sides([default]) : []
    end

    # Forgets every key bound in a layout: of every hotkey defined, every hotkey remembered and every
    # key bound for later, so each reads its default there again; the other layout's keys stay.
    #
    # @param which [String, Symbol, nil] The layout; the layout in use without.
    # @param where [String] Where the player asked, for the log.
    # @return [Integer] How many hotkeys changed.
    def self.reset(which = nil, where = "Options > Keybinds")
      layout = layout_of(which)
      changed = []
      @hotkeys.each_value do |hotkey|
        setting = setting_of(hotkey, layout)
        next if hotkey.store.setting(setting).to_s.empty?

        before = label(hotkey.action, layout)
        hotkey.store.store(setting, "")
        forget_known
        changed << "#{hotkey.name} #{before} -> #{label(hotkey.action, layout)}"
      end
      changed.concat(reset_remembered(layout))
      UI::Engine::Controls.rows_moved if layout == UI::Engine::Controls::WASD
      @for_tree = nil
      UI::Engine::Serials.bump(:keys)
      @hotkeys.each_value { |hotkey| remember(hotkey) }
      log("reset #{changed.size} hotkeys in #{UI::Engine::Controls.name(layout)} (#{where})#{changed.empty? ? '' : ": #{changed.join(', ')}"}")
      changed.size
    rescue => e
      log("resetting the hotkeys FAILED: #{Logging.failure(e)}")
      0
    end

    # Asks the player whether to forget the keys bound in the layout in use, and forgets them on
    # Reset.
    #
    # @param where [String] Where the player asked, for the log.
    # @yield Runs once the keys are forgotten.
    # @return [Boolean] Whether the question shows.
    def self.ask_reset(where = "Options > Keybinds", &after)
      layout = UI::Engine::Controls.layout
      other = other_layout(layout)
      question = format(RESET_QUESTION, UI::Engine::Controls.name(layout), UI::Engine::Controls.name(other))
      asked = UI.confirm(question, :yes => RESET_YES, :no => RESET_NO) do |yes|
        next Mod_Framework::Hotkeys.log("#{RESET_NAME} answered Cancel; nothing changed") unless yes

        Mod_Framework::Hotkeys.reset(layout, where)
        after.call if after
      end
      asked ? true : false
    end

    # Makes the Keybinds page's Reset Keybinds, a button row that asks before it forgets the keys bound
    # in the layout in use.
    #
    # @param where [String] Where the page shows, for the log.
    # @yield Runs once the keys are forgotten.
    # @return [Hash] The row.
    def self.reset_row(where, &after)
      { :key => RESET_ROW, :name => RESET_NAME, :sub => false, :help => lambda { Mod_Framework::Hotkeys.reset_help },
        :press => lambda { Mod_Framework::Hotkeys.ask_reset(where, &after) } }
    end

    # Tells Reset Keybinds' help by the layout in use.
    #
    # @return [String] The help.
    def self.reset_help
      layout = UI::Engine::Controls.layout
      named = UI::Engine::Controls.name(layout)
      format(RESET_HELP, named, named, UI::Engine::Controls.name(other_layout(layout)))
    end

    # Lists the hotkeys of the mods remembered as they were last defined, also of mods not loaded
    # now.
    #
    # @return [Array<Hash>] Each {:action, :mod (the mod's name), :code and :default (the key bound
    #   last, or bound since while it was not defined, and the default, in the layout in use),
    #   :classic_code, :classic_default, :wasd_code, :wasd_default (the same per layout), :name,
    #   :help}, in the order of the settings.
    def self.remembered
      Settings.keys_under(REMEMBERED).map { |action| remembered_entry(action) }.compact
    end

    # Binds a key to a remembered hotkey in the layout in use: at once while it is defined, else
    # when its mod defines it again.
    #
    # @param action [Symbol, String] The hotkey.
    # @param code [Integer] Windows' code of the key.
    # @return [Boolean] Whether the key is kept.
    def self.bind_later(action, code)
      action = action.to_sym
      return bind(action, code) if @hotkeys.key?(action)

      entry = remembered_entry(action)
      return false unless entry && code?(code)

      layout = UI::Engine::Controls.layout
      wasd = layout == UI::Engine::Controls::WASD
      text = remembered_text(entry[:mod], wasd ? entry[:classic_code] : code, entry[:classic_default], entry[:name], entry[:help],
                             wasd ? code : entry[:wasd_code], entry[:wasd_default])
      kept = Settings.change(REMEMBERED + action.to_s => text, bound_later_key(action, layout) => code.to_s)
      log("bound #{entry[:name]} to key code #{code} in #{UI::Engine::Controls.name(layout)} for when #{entry[:mod]} loads#{kept ? '' : ', which the settings did not keep'}")
      kept
    end

    # Takes the key of a remembered hotkey not defined now in a layout: it has none until its mod
    # defines it again, and none after.
    #
    # @param action [Symbol] The hotkey.
    # @param layout [String] The layout.
    # @param taker [String, nil] The name of the hotkey that took the key, for the log.
    # @return [Boolean] Whether the settings kept it.
    def self.unbind_later(action, layout, taker)
      entry = remembered_entry(action)
      return false unless entry

      wasd = layout == UI::Engine::Controls::WASD
      before = Options::Keys.name(wasd ? entry[:wasd_code] : entry[:classic_code])
      text = remembered_text(entry[:mod], wasd ? entry[:classic_code] : UNBOUND, entry[:classic_default], entry[:name], entry[:help],
                             wasd ? UNBOUND : entry[:wasd_code], entry[:wasd_default])
      kept = Settings.change(REMEMBERED + action.to_s => text, bound_later_key(action, layout) => NONE) ? true : false
      log(lost_line(entry[:name], before, taker, layout, "has no key there once #{entry[:mod]} loads", kept))
      kept
    end
    private_class_method :unbind_later

    # Words the log line of a hotkey whose key another took.
    #
    # @param name [String] The hotkey's name.
    # @param before [String] Its key before.
    # @param taker [String, nil] The name of the hotkey that took it.
    # @param layout [String] The layout.
    # @param after [String, nil] What it does now, nil for having no key in the layout.
    # @param kept [Boolean] Whether its store kept the change.
    # @return [String] The line.
    def self.lost_line(name, before, taker, layout, after, kept)
      named = UI::Engine::Controls.name(layout)
      "#{name} lost #{before}#{taker ? " to #{taker}" : ''} in #{named} and #{after || "has no key in #{named}"}#{kept ? '' : ', which its store did not keep'}"
    end
    private_class_method :lost_line

    # Forgets the remembered hotkeys of mods that loaded in this game session but did not define
    # them, with the keys bound to them for later.
    #
    # @param mods [Array<String>] The names of the mods that loaded.
    def self.forget_undefined(mods)
      return if mods.empty? || !Mod_Framework.available?

      names = mods.map { |name| name.to_s.downcase }
      remembered.each do |entry|
        forget(entry[:action]) if !@hotkeys.key?(entry[:action]) && names.include?(entry[:mod].downcase)
      end
    rescue => e
      log("forgetting the hotkeys the mods no longer define FAILED: #{Logging.failure(e)}")
    end

    # Forgets a remembered hotkey its mod no longer defines, with the keys bound to it for later.
    #
    # A mod in parts calls it as its title part loads, since forget_undefined waits for all of the mod.
    #
    # @param action [Symbol, String] The hotkey.
    # @return [Boolean] Whether it was remembered and is forgotten; false for a hotkey defined now.
    def self.forget(action)
      entry = remembered_entry(action)
      return false unless entry

      if @hotkeys.key?(entry[:action])
        log("did not forget #{entry[:name]} (#{action}), which is defined")
        return false
      end
      kept = Settings.change(REMEMBERED + action.to_s => nil, BOUND_LATER + action.to_s => nil, BOUND_LATER_WASD + action.to_s => nil) ? true : false
      log("forgot #{entry[:name]} (#{action}) of #{entry[:mod]}, which the mod no longer defines#{kept ? '' : ', which the settings did not keep'}")
      kept
    end

    # Makes key rows of the remembered hotkeys not defined now, as the rows of Options > Mods, whose
    # key binds through bind_later.
    #
    # @yield [mod] Tells whether the hotkeys of a mod get rows, such as only those of mods that are
    #   on; every remembered hotkey gets one without a block.
    # @return [Array<Hash>] The rows.
    def self.remembered_rows
      remembered.reject { |entry| @hotkeys.key?(entry[:action]) }.select { |entry| !block_given? || yield(entry[:mod]) }.map do |entry|
        action = entry[:action]
        { :key => :"mf_key_#{action}", :name => entry[:name], :keybind => true, :help => entry[:help], :mod => entry[:mod], :remembered => action,
          :value => lambda { (Mod_Framework::Hotkeys.remembered_entry(action) || {})[:code] },
          :default_label => lambda { Options::Keys.name((Mod_Framework::Hotkeys.remembered_entry(action) || {})[:default]) },
          :on_change => lambda { |code| Mod_Framework::Hotkeys.bind_later(action, code) } }
      end
    end

    # Lists the rows of Options > Mods, then the key rows of the hotkeys remembered for the mods that
    # are on and not loaded now, as the Keybinds tab of Settings lists the Regular mods' hotkeys at the title.
    #
    # @return [Array<Hash>] The rows, as those of Options > Mods.
    def self.rows_with_remembered
      on = Mods.on_names.map { |name| name.downcase }
      Options.rows + remembered_rows { |mod| on.include?(mod.to_s.downcase) }
    end

    # Reads a remembered hotkey. A line of five fields, written before the layouts, has no key
    # bound in WASD and the WASD default its default gives, as define gives it.
    #
    # @param action [Symbol, String] The hotkey.
    # @return [Hash, nil] See remembered; nil for one not remembered or unreadable.
    def self.remembered_entry(action)
      text = Settings.setting(REMEMBERED + action.to_s)
      return nil unless text

      mod, code, default, name, help, wasd_code, wasd_default = text.split("\t", 7)
      return nil unless code.to_s =~ /\A\d+\z/ && default.to_s =~ /\A\d+\z/ && name

      if wasd_code.to_s =~ /\A\d+\z/ && wasd_default.to_s =~ /\A\d+\z/
        wasd_default = wasd_default.to_i
        wasd_code = wasd_code.to_i
      else
        wasd_default = wasd_takes?(default.to_i, action.to_sym) ? default.to_i : UNBOUND
        wasd_code = wasd_default
      end
      wasd = UI::Engine::Controls.wasd?
      { :action => action.to_sym, :mod => Settings.unescaped(mod), :code => wasd ? wasd_code : code.to_i, :default => wasd ? wasd_default : default.to_i,
        :classic_code => code.to_i, :classic_default => default.to_i, :wasd_code => wasd_code, :wasd_default => wasd_default,
        :name => Settings.unescaped(name), :help => Settings.unescaped(help.to_s) }
    end

    # Tells whether the key of a hotkey went down since the last ask, for a mod that asks every frame
    # instead of giving a block. A press while the hotkey is quiet or off its scenes is dropped.
    #
    # @param action [Symbol] The hotkey.
    # @return [Boolean] Whether it went down.
    def self.pressed?(action)
      hotkey = @hotkeys[action]
      return false unless hotkey && Mod_Framework.available?
      return GameHotkeys.pressed?(hotkey.game) if hotkey.game
      return false unless down?(wanted(hotkey, UI::Engine::Controls.layout))

      code = code(action)
      return false unless code?(code) && UI::Engine::Key.pressed?(code)

      quiet = quiet_reason(hotkey, code)
      return refused(hotkey, quiet) if quiet

      log("hotkey #{label(action)} pressed: #{hotkey.name}")
      note_fired(code)
      true
    end

    # Notes the key of a hotkey that fired, a button's too, so a text field it opens leaves out its
    # character.
    #
    # @param code [Integer] Windows' code of the key.
    def self.note_fired(code)
      @recent = [code, UI::Engine::Key.frame]
    end

    # Tells the key of a hotkey that fired in this frame or the one before.
    #
    # @return [Integer, nil] Windows' code of the key, nil for none.
    def self.recent_key
      @recent && UI::Engine::Key.frame - @recent[1] <= RECENT_FRAMES ? @recent[0] : nil
    end

    # Has a hotkey open and close a root of the components: it opens the root on its scenes while
    # the root's :if allows and no other root holds the game's buttons, and closes it while it is
    # open; a later root of the same hotkey takes its place.
    #
    # @param action [Symbol] The hotkey.
    # @param root [Object] The root, such as a Box or a Wheel.
    # @return [Boolean] true.
    def self.attach(action, root)
      @roots[action.to_sym] = root
      true
    end

    # Hands the presses of a hotkey to a part that reads them itself with pressed?, such as a bar
    # that holds the button of the window the hotkey opens: while it holds them, the hotkey's block
    # and its root do nothing, and the window of the component whose class declares the hotkey leaves
    # it to the holder, which reads it over an open window too. The last claim wins.
    #
    # @param action [Symbol] The hotkey.
    # @param holder [String] Who holds it, for the log, such as "the Camp Bar".
    def self.claim(action, holder)
      action = action.to_sym
      return if @claims[action] == holder

      @claims[action] = holder
      log("hotkey #{action} goes to #{holder}")
    end

    # Gives the presses of a hotkey back, unless another holder claimed them since.
    #
    # @param action [Symbol] The hotkey.
    # @param holder [String] Who held it, as claim was told.
    def self.release(action, holder)
      action = action.to_sym
      return unless @claims[action] == holder

      @claims.delete(action)
      log("hotkey #{action} back from #{holder}")
    end

    # Gives every claimed hotkey back as F12 starts the scenes again, which forgets the parts that
    # claimed them without telling them.
    def self.forget_claims
      return if @claims.empty?

      log("hotkeys given back on F12: #{@claims.keys.join(', ')}")
      @claims.clear
    end

    # Tells who holds the presses of a hotkey, see claim.
    #
    # @param action [Symbol] The hotkey.
    # @return [String, nil] The holder, nil while none does.
    def self.claimed_by(action)
      @claims[action.to_sym]
    end

    # Names the key of a hotkey, for the texts that tell the player which key to press.
    #
    # @param action [Symbol] The hotkey.
    # @param which [String, Symbol, nil] The layout, :classic or :wasd; the layout in use without.
    # @return [String] The key's name, such as "Y", "None" for no key, a game hotkey's input while it
    #   follows it, such as "S or D"; "" for a hotkey nobody defined.
    def self.label(action, which = nil)
      UI::Engine::Serials.read(:keys)
      key = code(action, which)
      return "" unless key

      hotkey = @hotkeys[action]
      return GameHotkeys.input_name(hotkey.game, layout_of(which)) if hotkey.game && key == UNBOUND

      Options::Keys.name(key)
    rescue
      plain_name(key)
    end

    # Names the key of a hotkey as a key help shows it: as label does, but a game hotkey that
    # follows its buttons names them as the game's own key help does, while its row in Options >
    # Mods keeps the keyboard's names.
    #
    # @param action [Symbol] The hotkey.
    # @return [String] The key's name, such as "8" or, in Classic with the game's Button
    #   Explanation on Gamepad, the gamepad's number of the button.
    def self.help_label(action)
      hotkey = @hotkeys[action]
      return label(action) unless hotkey && hotkey.game && code(action) == UNBOUND

      UI::Engine::Serials.read(:keys)
      GameHotkeys.key_help_name(hotkey.game)
    end

    # Names a key without the DLL, which names the others: letters, digits, F keys and Tab by their
    # own name, other keys by their code.
    #
    # @param code [Integer] Windows' code of the key.
    # @return [String] The name, such as "K", "F11" or "key 186".
    def self.plain_name(code)
      case code
      when 0x30..0x39, 0x41..0x5A then code.chr
      when 0x70..0x87 then "F#{code - 0x6F}"
      when 0x09 then "Tab"
      when 0x11 then "Ctrl"
      else "key #{code}"
      end
    end

    # Tells a hotkey's name without the group before it, such as "Open" for "[Camp Notes] Open".
    #
    # @param action [Symbol] The hotkey.
    # @return [String] The name; "" for a hotkey nobody defined.
    def self.title(action)
      hotkey = @hotkeys[action]
      hotkey ? hotkey.name.to_s.sub(/\A\s*\[[^\]]+\]\s*/, "").strip : ""
    end

    # Tells a hotkey's name or its group's name as the player reads it: a group named "... Hotkeys"
    # reads "... Keybinds".
    #
    # @param name [String] The name, such as "[Mod Framework Hotkeys] Move Up", or a group's alone.
    # @return [String] The name shown, such as "[Mod Framework Keybinds] Move Up".
    def self.shown_name(name)
      name.sub(GROUP_WORD, SHOWN_WORD)
    end

    # Tells a group's name as a title reads it, without the word its name ends with.
    #
    # @param group [String] The group's name, such as "MGQ Online Hotkeys".
    # @return [String] The title, such as "MGQ Online".
    def self.group_title(group)
      group.sub(GROUP_WORD, "\\1")
    end

    # Tells the keys the other hotkeys have, which a hotkey being bound may not take.
    #
    # @param action [Symbol] The hotkey being bound.
    # @return [Hash{Integer => String}] Each key with the name of the hotkey that has it.
    def self.taken_keys(action)
      taken = {}
      own = @hotkeys[action]
      @hotkeys.each_value do |hotkey|
        next if hotkey.action == action || (own && GameHotkeys.share?(own.game, hotkey.game))

        key = code(hotkey.action)
        taken[key] ||= hotkey.name.to_s.strip if code?(key)
      end
      taken
    end

    # Tells the names of the hotkeys defined, for a did-you-mean.
    #
    # @return [Array<Symbol>] The names.
    def self.names
      @hotkeys.keys
    end

    # Tells C#'s tree every hotkey with its key and why it is off its scenes, so the tree presses the
    # parts that declare one by the quiet rules of the UI layer; worked out anew only once a hotkey,
    # a key or the scene changed.
    #
    # @return [Hash{String => Array}] Each hotkey's name with [its key's code, why it is off its
    #   scenes or nil].
    def self.for_tree
      scene = defined?(SceneManager) ? SceneManager.scene : nil
      serial = UI::Engine::Serials.serial(:keys)
      return @for_tree if @for_tree && @for_tree_scene.equal?(scene) && @for_tree_serial == serial

      @for_tree_scene = scene
      @for_tree_serial = serial
      @for_tree = {}
      @hotkeys.each_value do |hotkey|
        key = code(hotkey.action)
        @for_tree[hotkey.action.to_s] = [key, off_scene(hotkey, scene)] if code?(key)
      end
      @for_tree
    end

    # Logs a hotkey of a part that C#'s tree kept quiet, with why; a clash with one of the game's
    # buttons only once.
    #
    # @param action [String] The hotkey's name.
    # @param why [String] Why.
    # @param clash [Boolean] Whether a screen used its key as one of the game's buttons.
    def self.quiet_in_tree(action, why, clash = false)
      hotkey = @hotkeys[action.to_sym]
      return unless hotkey
      return log_clash(hotkey, why) if clash

      log("hotkey #{label(hotkey.action)} (#{hotkey.name}) ignored: #{why}")
    end

    # Runs the block of every hotkey whose key went down in the frame, once a frame, right after the
    # frame's tick, so a window it opens is placed and drawn in the same frame.
    def self.fire
      return if @fired == UI::Engine::Key.frame

      @fired = UI::Engine::Key.frame
      pressed = nil
      @hotkeys.each_value do |hotkey|
        next unless (hotkey.block || @roots[hotkey.action]) && triggered?(wanted(hotkey, UI::Engine::Controls.layout))

        (pressed ||= []) << hotkey if triggered?(code(hotkey.action)) && !@claims[hotkey.action]
      end
      return unless pressed

      pressed.each do |hotkey|
        code = code(hotkey.action)
        quiet = quiet_reason(hotkey, code)
        next refused(hotkey, quiet) if quiet

        log("hotkey #{label(hotkey.action)} pressed: #{hotkey.name}")
        note_fired(code)
        run(hotkey) if hotkey.block
        toggle(hotkey) if @roots[hotkey.action]
      end
    end

    # Opens the root of a hotkey, or closes it while it is open; a refusal is logged with why. A
    # root that presses itself (the opener of a component class) decides what the press does.
    #
    # @param hotkey [Hotkey] The hotkey.
    def self.toggle(hotkey)
      root = @roots[hotkey.action]
      return press_root(hotkey, root) if root.respond_to?(:press)
      return root.close(:hotkey) if root.open?

      why = root.refusal
      return log("hotkey #{label(hotkey.action)} did not open #{root.describe}: #{why}") if why

      root.open
    rescue => e
      log("the hotkey #{hotkey.action} could not open or close its root: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
    end
    private_class_method :toggle

    # Presses a root that presses itself, the opener of a component class, and logs why it refused
    # a press, in the log of the hotkey's mod too, buzzing for a hotkey defined with buzz:.
    #
    # @param hotkey [Hotkey] The hotkey.
    # @param root [Object] Its root.
    def self.press_root(hotkey, root)
      why = root.press
      return unless why

      UI.buzz if hotkey.buzz
      line = "hotkey #{label(hotkey.action)} did not reach #{root.describe}: #{why}"
      log(line)
      hotkey.logger.log(line) if hotkey.logger.respond_to?(:log)
    rescue => e
      log("the hotkey #{hotkey.action} could not press its root: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
    end
    private_class_method :press_root

    # Adds the rows of every hotkey defined so far and fires the hotkeys from now on, once the game
    # runs with the DLL.
    def self.start
      Hooks.outermost(::Input.singleton_class, :update, :after, "Mod Framework hotkeys") { Mod_Framework::Hotkeys.fire }
      @hotkeys.each_value { |hotkey| add_row(hotkey) }
      log_keys
    end

    # Logs every hotkey with its key in the layout in use, at the start and at each change of the
    # layout, and watches their keys there, so the first press after a change counts.
    def self.log_keys
      @hotkeys.each_value { |hotkey| watch(hotkey) }
      named = UI::Engine::Controls.name
      log("the hotkeys and their keys (#{named}): #{summary}") unless @hotkeys.empty?
      games = @hotkeys.values.select { |hotkey| hotkey.game }
      return if games.empty?

      bound = games.select { |hotkey| code(hotkey.action).to_i > 0 }
      listed = bound.empty? ? "none" : bound.map { |hotkey| "#{hotkey.name} #{label(hotkey.action)}" }.join(", ")
      log("game hotkeys bound (#{named}): #{listed}; #{games.size - bound.size} follow their buttons or keys")
    end

    # Lists every hotkey of the mods and the framework with its key, for the log; the game hotkeys
    # go into a line of their own.
    #
    # @return [String] Each hotkey's name and key.
    def self.summary
      @hotkeys.values.reject { |hotkey| hotkey.game }.map { |hotkey| "#{hotkey.name} #{label(hotkey.action)}" }.join(", ")
    end

    # Remembers a hotkey of a mod in Patch with its key now, once the settings hold something else.
    #
    # @param hotkey [Hotkey] The hotkey.
    def self.remember(hotkey)
      mod = Mods.name_of(hotkey.mod)
      return unless mod && Mod_Framework.available?

      key = REMEMBERED + hotkey.action.to_s
      text = remembered_text(mod, code(hotkey.action, UI::Engine::Controls::CLASSIC), hotkey.default, hotkey.name, hotkey.help,
                             code(hotkey.action, UI::Engine::Controls::WASD), hotkey.wasd_default)
      Settings.store(key, text) unless Settings.setting(key) == text
    end
    private_class_method :remember

    # Binds the keys bound to a hotkey while it was not defined, each in its layout, once its mod
    # defines it again.
    #
    # @param hotkey [Hotkey] The hotkey.
    def self.bind_waiting(hotkey)
      return unless Mod_Framework.available?

      [UI::Engine::Controls::CLASSIC, UI::Engine::Controls::WASD].each do |layout|
        key = bound_later_key(hotkey.action, layout)
        bound = Settings.setting(key)
        next unless bound

        Settings.forget(key)
        unbind(hotkey.action, layout) if bound == NONE
        bind(hotkey.action, bound.to_i, layout) if bound =~ /\A\d+\z/
      end
    end
    private_class_method :bind_waiting

    # Writes a remembered hotkey as one line of the settings.
    #
    # @param mod [String] The mod's folder name.
    # @param code [Integer] Its key in Classic.
    # @param default [Integer] Its key in Classic until the player binds another.
    # @param name [String] Its row's name.
    # @param help [String] Its row's help.
    # @param wasd_code [Integer] Its key in WASD.
    # @param wasd_default [Integer] Its key in WASD until the player binds another, UNBOUND for none.
    # @return [String] The line.
    def self.remembered_text(mod, code, default, name, help, wasd_code, wasd_default)
      [Settings.escaped(mod), code.to_i, default.to_i, Settings.escaped(name), Settings.escaped(help), wasd_code.to_i, wasd_default.to_i].join("\t")
    end
    private_class_method :remembered_text

    # Adds a hotkey's key row to the rows of Options > Mods, which the Keybinds page lists; a game
    # hotkey gets none where the player picks no layout, as on JoiPlay, and its row draws its key dim
    # while it follows its input; a WASD row shows in WASD alone and keeps its key from the others.
    #
    # @param hotkey [Hotkey] The hotkey.
    def self.add_row(hotkey)
      return if hotkey.row || (hotkey.game && !UI::Engine::Controls.supported?)

      key = :"mf_key_#{hotkey.action}"
      action = hotkey.action
      use = hotkey.game
      added = Options.insert(:key => key, :name => hotkey.name, :keybind => true, :action => action, :mod => Mods.name_of(hotkey.mod),
                             :help => use ? lambda { Mod_Framework::GameHotkeys.row_help(use) } : hotkey.help,
                             :value => lambda { Mod_Framework::Hotkeys.code(action) },
                             :label => lambda { Mod_Framework::Hotkeys.label(action) },
                             :default_label => lambda { Mod_Framework::Hotkeys.default_label(action) },
                             :own_keys => lambda { Mod_Framework::Hotkeys.own_keys(action) },
                             :fixed => use ? lambda { Mod_Framework::GameHotkeys.fixed(use) } : nil,
                             :dim => use ? lambda { Mod_Framework::Hotkeys.code(action) == UNBOUND } : nil,
                             :input_label => use ? lambda { Mod_Framework::GameHotkeys.input_name(use, UI::Engine::Controls.layout) } : nil,
                             :if => use && use.row_button ? lambda { UI::Engine::Controls.wasd? } : nil,
                             :wasd_key_row => use && use.row_button ? true : nil,
                             :keep_key => use && use.row_button == :B ? NUMPAD_ZERO_NAME : nil,
                             :on_change => lambda { |code| Mod_Framework::Hotkeys.bind(action, code) })
      hotkey.row = key if added
    end
    private_class_method :add_row

    # Tells why a hotkey stays quiet now.
    #
    # @param hotkey [Hotkey] The hotkey.
    # @param code [Integer] Windows' code of its key.
    # @return [String, Symbol, nil] Why, :typing while a text field types, :clash while a screen uses
    #   its key as one of the game's buttons, nil when it is not quiet.
    def self.quiet_reason(hotkey, code)
      return :typing if UI.typing?
      return "a question box is open" if UI::Engine::Confirm.open? && ![:accept, :decline].include?(hotkey.action)
      return "a field waits for the key the player presses" if UI::Engine::KeyCapture.waiting?
      return "an open window took the key" if UI::Engine::Tree.taken?(code)

      held_back(hotkey) || off_scene(hotkey, SceneManager.scene) || clash(hotkey, code)
    end
    private_class_method :quiet_reason

    # Tells which open window keeps a hotkey from what lies under it: the topmost root that holds the
    # game's buttons. A popup, such as a menu or a select's list, keeps every hotkey. Over a window the
    # mod that opened it and the one that defined its component keep their hotkeys, and so does a
    # hotkey defined with :over_windows. The answers of a question box are never held back; a hotkey
    # claimed by a part, or with a root and no block, is refused by its holder or its root instead,
    # which close and switch their windows by it.
    #
    # A popup lies above every window and dialog, so what a hotkey opened there would lie under it
    # without the keys.
    #
    # @param hotkey [Hotkey] The hotkey.
    # @return [String, nil] Why it stays quiet, nil when no window keeps it.
    def self.held_back(hotkey)
      return nil if @claims[hotkey.action] || (@roots[hotkey.action] && !hotkey.block) || UI::Engine::Confirm.open?

      holder = UI::Engine::Tree.top_holder
      return nil unless holder

      return "an open menu holds the game's buttons (#{holder.describe})" if UI::BANDS[:popups].include?(holder.z.to_i)
      return nil if hotkey.over_windows

      window = holder.stands_for
      top = UI::Engine::Layer.tops.find { |each| each.root && each.root.engine.equal?(window) }
      return nil if top && [mod_of_file(top.file), UI::Engine::Scopes.mod_of(top.mount.component.class)].include?(mod_of_file(hotkey.mod))

      "the open window #{top ? top.id : window.describe} holds the game's buttons"
    end
    private_class_method :held_back

    # Names the mod a file belongs to, as the UI layer names the mod of a component class.
    #
    # @param file [String] The file, see Root.mod_file.
    # @return [String] The mod's name.
    def self.mod_of_file(file)
      UI::Engine::Errors.mod(["#{file}:1"])
    end
    private_class_method :mod_of_file

    # Tells whether a screen uses the key of a hotkey as one of the game's extra buttons: what C#'s
    # tree told for the windows of the framework, else whether the game itself asked about the
    # button before the tick, as a menu of the game that filters by D; the clash is logged once.
    #
    # @param hotkey [Hotkey] The hotkey.
    # @param code [Integer] Windows' code of its key.
    # @return [Symbol, nil] :clash, nil while no screen uses the button.
    def self.clash(hotkey, code)
      why = UI::Engine::Tree.clash(hotkey.action)
      button = why ? nil : UI::Engine::Tick::EXTRA_BUTTONS.find { |each| UI::Engine::Buttons.asked?(each) && UI::Engine::Controls.keys(each).include?(code) }
      why ||= format(GAME_SCREEN_CLASH, button) if button
      return nil unless why

      log_clash(hotkey, why)
      :clash
    end
    private_class_method :clash

    # Logs a hotkey whose key a screen uses as one of the game's buttons, once per hotkey and reason.
    #
    # @param hotkey [Hotkey] The hotkey.
    # @param why [String] Why.
    def self.log_clash(hotkey, why)
      log_once([:clash, hotkey.action, why], "hotkey #{label(hotkey.action)} (#{hotkey.name}) ignored: #{why}, which wins over the hotkey")
    end
    private_class_method :log_clash

    # Tells why a hotkey is off its scenes.
    #
    # @param hotkey [Hotkey] The hotkey.
    # @param scene [Scene_Base, nil] The scene now.
    # @return [String, nil] Why, nil while it is on its scenes or has none.
    def self.off_scene(hotkey, scene)
      return nil unless hotkey.scenes

      hotkey.scenes.any? { |klass| scene.is_a?(klass) } ? nil : "it works only on #{hotkey.scenes.map { |klass| klass.name }.join(', ')}"
    end
    private_class_method :off_scene

    # Reads a hotkey's key as its definition gives it: a key's name, such as "G" or "F5", a code, or
    # :none.
    #
    # @param key [String, Integer, Symbol, nil] The key.
    # @return [Integer, Object] Windows' code of a named key, UNBOUND for :none, else the key as given.
    def self.key_code(key)
      return UNBOUND if key == :none
      return key unless key.is_a?(String)

      name = key.strip.upcase
      return name.ord if name =~ /\A[A-Z0-9]\z/
      return 0x6F + name[1..-1].to_i if name =~ /\AF([1-9]|1[0-9]|2[0-4])\z/

      KEY_CODES[name] || key
    end
    private_class_method :key_code

    # Logs why a hotkey pressed did nothing; nothing while the player types, whose letters would
    # otherwise land in the log, and nothing for a clash, logged once already.
    #
    # @param hotkey [Hotkey] The hotkey.
    # @param reason [String, Symbol] Why.
    # @return [Boolean] false.
    def self.refused(hotkey, reason)
      log("hotkey #{label(hotkey.action)} (#{hotkey.name}) ignored: #{reason}") unless reason == :typing || reason == :clash
      false
    end
    private_class_method :refused

    # Runs a hotkey's block, logging its failure in the log of the mod that defined it.
    #
    # @param hotkey [Hotkey] The hotkey.
    def self.run(hotkey)
      hotkey.block.call
    rescue => e
      message = "the block of the hotkey #{hotkey.action} at #{Array(hotkey.block.source_location).join(':')} failed: #{Logging.failure(e)} at #{Array(e.backtrace).first}"
      hotkey.logger.respond_to?(:log) ? hotkey.logger.log(message) : log(message)
    end
    private_class_method :run

    # Reads the key a hotkey's store keeps for it in a layout.
    #
    # @param hotkey [Hotkey] The hotkey.
    # @param layout [String] The layout, Controls::CLASSIC or Controls::WASD.
    # @return [Integer, String, nil] The key's code, UNBOUND for NONE; nil while the store keeps none;
    #   the text kept when it is no key or one of the framework's own keys there.
    def self.saved(hotkey, layout)
      stored = hotkey.store.setting(setting_of(hotkey, layout))
      return nil if stored.nil?

      stored = stored.to_s
      return nil if stored.empty?
      return UNBOUND if stored == NONE
      return stored unless stored.count(DIGITS) == stored.size && code?(stored.to_i)
      return stored.to_i if wasd_row?(hotkey)

      framework_key?(stored.to_i, hotkey.action, layout) ? stored : stored.to_i
    end
    private_class_method :saved

    # Tells the key a hotkey wants in a layout before any other hotkey is asked: the one its store
    # keeps, else its default there.
    #
    # @param hotkey [Hotkey] The hotkey.
    # @param layout [String] The layout.
    # @return [Integer] Windows' code of the key, UNBOUND for none.
    def self.wanted(hotkey, layout)
      keys = known(:wanted, layout)
      key = keys[hotkey.action]
      return key if key

      saved = saved(hotkey, layout)
      keys[hotkey.action] = saved.is_a?(Integer) ? saved : default_of(hotkey, layout)
    end
    private_class_method :wanted

    # Hands out the keys of a kind worked out in a layout, forgotten once the keys' serial or the
    # settings changed, so a frame that asks for a key again reads no store.
    #
    # @param kind [Symbol] :code or :wanted.
    # @param layout [String] The layout.
    # @return [Hash{Symbol => Integer, nil}] The keys by action.
    def self.known(kind, layout)
      serial = UI::Engine::Serials.serial(:keys)
      settings = Settings.serial
      unless @known_serial == serial && @known_settings == settings
        @known_serial = serial
        @known_settings = settings
        @known = {}
      end
      by_layout = @known[kind] ||= {}
      by_layout[layout] ||= {}
    end
    private_class_method :known

    # Forgets the keys worked out, once a hotkey is defined or a store keeps another key.
    def self.forget_known
      @known_serial = nil
    end
    private_class_method :forget_known

    # Tells whether a hotkey is a WASD row, which binds the key of one of WASD's directions, confirm
    # or cancel: the framework's own keys never refuse its key, no other hotkey holds it from it and
    # it never loses it.
    #
    # @param hotkey [Hotkey] The hotkey.
    # @return [Boolean] Whether it is.
    def self.wasd_row?(hotkey)
      hotkey.game && hotkey.game.row_button ? true : false
    end
    private_class_method :wasd_row?

    # Tells how strongly a hotkey holds the key it wants.
    #
    # @param saved [Integer, String, nil] What saved read for it.
    # @return [Integer] SAVED, DEFAULT or FALLBACK.
    def self.rank(saved)
      return SAVED if saved.is_a?(Integer)

      saved ? FALLBACK : DEFAULT
    end
    private_class_method :rank

    # Finds another hotkey that holds the key a hotkey wants in a layout, as a key row refuses a key
    # another hotkey has: one that holds it more strongly, or as strongly and was defined earlier.
    #
    # Two defaults share a key, as their mods chose them for screens of their own, such as Move Down
    # and a hotkey of the map.
    #
    # @param hotkey [Hotkey] The hotkey.
    # @param key [Integer] The key it wants.
    # @param rank [Integer] How strongly it wants the key, see rank.
    # @param layout [String] The layout.
    # @return [Hotkey, nil] The hotkey that holds the key, nil for none.
    def self.holder(hotkey, key, rank, layout)
      earlier = true
      @hotkeys.each_value do |other|
        next earlier = false if other.equal?(hotkey)

        next if GameHotkeys.share?(hotkey.game, other.game)

        saved = saved(other, layout)
        next unless (saved.is_a?(Integer) ? saved : default_of(other, layout)) == key

        held = rank(saved)
        return other if held < rank || (held == rank && earlier && rank != DEFAULT)
      end
      nil
    end
    private_class_method :holder

    # Words the log line of a hotkey whose kept key was refused or whose key another hotkey holds.
    #
    # @param hotkey [Hotkey] The hotkey.
    # @param saved [Integer, String, nil] What saved read for it.
    # @param key [Integer] The key it wanted.
    # @param holder [Hotkey, nil] The hotkey that holds that key.
    # @param layout [String] The layout.
    # @return [String] The line.
    def self.key_note(hotkey, saved, key, holder, layout)
      kept = "#{setting_of(hotkey, layout)}=#{saved}"
      if saved.is_a?(String)
        kept += saved =~ /\A\d+\z/ && code?(saved.to_i) ? " is one of the framework's own keys" : " is no key"
        return "#{kept}, #{hotkey.action} keeps #{plain_name(key)}" unless holder

        return "#{kept} and #{plain_name(key)}, its default, is the key of #{holder.name}, so #{hotkey.action} stays unbound"
      end

      "#{plain_name(key)}#{saved ? " (#{kept})" : ', its default,'} is the key of #{holder.name}, so #{hotkey.action} stays unbound"
    end
    private_class_method :key_note

    # Tells whether a key is one of the framework's own in a layout, which no hotkey sits on: a key
    # it reads itself, a cancel key or the key of its jump hotkey, by the layout's keys, so the
    # answers are asked anew once the keys' serial changed.
    #
    # @param code [Integer] Windows' code of the key.
    # @param action [Symbol] The hotkey that would have it.
    # @param layout [String] The layout.
    # @return [Boolean] Whether it is; false without the DLL, which judges the keys.
    def self.framework_key?(code, action, layout)
      return false unless Mod_Framework.available?
      return true if action != :list_jump && @hotkeys.key?(:list_jump) && code == wanted(@hotkeys[:list_jump], layout)

      serial = UI::Engine::Serials.serial(:keys)
      @framework_keys = {} unless @framework_serial == serial
      @framework_serial = serial
      known = [code, layout]
      @framework_keys[known] = FRAMEWORK_VERDICTS.include?(Options::Keys.judge(code, layout)) unless @framework_keys.key?(known)
      @framework_keys[known]
    end
    private_class_method :framework_key?

    # Tells whether WASD takes a key as a hotkey's default there: no framework key of WASD. The
    # number row's 1, 2 and 3 are taken as Shift is: where a game screen reads their extra button,
    # the button wins.
    #
    # @param code [Integer] Windows' code of the key.
    # @param action [Symbol] The hotkey.
    # @return [Boolean] Whether it does.
    def self.wasd_takes?(code, action)
      code?(code) && !framework_key?(code, action, UI::Engine::Controls::WASD)
    end
    private_class_method :wasd_takes?

    # Reads a game hotkey's own key in WASD.
    #
    # @param given [String, Integer, nil] Its :wasd_key.
    # @return [Integer] Windows' code of the key, UNBOUND for none.
    def self.game_wasd_default(given)
      key = key_code(given)
      code?(key) ? key : UNBOUND
    end
    private_class_method :game_wasd_default

    # Works out a hotkey's default in WASD: its :wasd_key, else its Classic default, unless WASD
    # takes that key for itself, which leaves it no key in WASD, logged once.
    #
    # @param hotkey [Hotkey] The hotkey, its Classic default set.
    # @param given [String, Integer, Symbol, nil] Its :wasd_key.
    # @return [Integer] Windows' code of the key, UNBOUND for none.
    def self.wasd_default(hotkey, given)
      key = given.nil? ? hotkey.default : key_code(given)
      return key if key == UNBOUND || !Mod_Framework.available? || wasd_takes?(key, hotkey.action)

      mod = Mods.name_of(hotkey.mod) || hotkey.mod
      name = code?(key) ? Options::Keys.name(key) : given.inspect
      if given.nil?
        log_once([:no_wasd, hotkey.action], "#{hotkey.name} of #{mod} has no key in WASD: #{name} #{wasd_use(key)} there and it gives no :wasd_key")
      else
        log_once([:wasd_key, hotkey.action], ":wasd_key #{name} of #{hotkey.action} (#{mod}) is one of the WASD keys; it has no key in WASD until one is bound")
      end
      UNBOUND
    end
    private_class_method :wasd_default

    # Tells what WASD does with a key, for the log.
    #
    # @param code [Integer] Windows' code of the key.
    # @return [String] Such as "confirms".
    def self.wasd_use(code)
      keys = UI::Engine::Controls.wasd_keys
      button = keys.keys.find { |each| keys[each].include?(code) }
      WASD_USES[button] || "is one of the framework's own keys"
    end
    private_class_method :wasd_use

    # Reads a layout as asked for.
    #
    # @param which [String, Symbol, nil] :classic or :wasd, nil for the layout in use.
    # @return [String] Controls::CLASSIC or Controls::WASD.
    def self.layout_of(which)
      return UI::Engine::Controls.layout if which.nil?
      # A Symbol's to_s makes a String at every call.
      return UI::Engine::Controls::WASD if which == :wasd || which == UI::Engine::Controls::WASD

      UI::Engine::Controls::CLASSIC
    end
    private_class_method :layout_of

    # Tells the name a hotkey's store keeps its key under in a layout.
    #
    # @param hotkey [Hotkey] The hotkey.
    # @param layout [String] The layout.
    # @return [String] Its :setting, with WASD_SUFFIX in WASD.
    def self.setting_of(hotkey, layout)
      layout == UI::Engine::Controls::WASD ? hotkey.setting + WASD_SUFFIX : hotkey.setting
    end
    private_class_method :setting_of

    # Tells a hotkey's default in a layout.
    #
    # @param hotkey [Hotkey] The hotkey.
    # @param layout [String] The layout.
    # @return [Integer] Windows' code of the key, UNBOUND for none.
    def self.default_of(hotkey, layout)
      layout == UI::Engine::Controls::WASD ? hotkey.wasd_default : hotkey.default
    end
    private_class_method :default_of

    # Tells the setting that keeps a key bound to a hotkey in a layout while it is not defined.
    #
    # @param action [Symbol] The hotkey.
    # @param layout [String] The layout.
    # @return [String] The setting.
    def self.bound_later_key(action, layout)
      (layout == UI::Engine::Controls::WASD ? BOUND_LATER_WASD : BOUND_LATER) + action.to_s
    end
    private_class_method :bound_later_key

    # Forgets the keys bound in a layout to the remembered hotkeys not defined now, and the keys
    # bound for later there.
    #
    # @param layout [String] The layout.
    # @return [Array<String>] Each changed hotkey's name with its old and new key, for the log.
    def self.reset_remembered(layout)
      wasd = layout == UI::Engine::Controls::WASD
      remembered.reject { |entry| @hotkeys.key?(entry[:action]) }.map do |entry|
        code, default = wasd ? [entry[:wasd_code], entry[:wasd_default]] : [entry[:classic_code], entry[:classic_default]]
        later = Settings.setting(bound_later_key(entry[:action], layout))
        next nil if code == default && later.nil?

        text = remembered_text(entry[:mod], wasd ? entry[:classic_code] : default, entry[:classic_default], entry[:name], entry[:help],
                               wasd ? default : entry[:wasd_code], entry[:wasd_default])
        Settings.change(REMEMBERED + entry[:action].to_s => text, bound_later_key(entry[:action], layout) => nil)
        "#{entry[:name]} #{Options::Keys.name(later ? later.to_i : code)} -> #{Options::Keys.name(default)}"
      end.compact
    end
    private_class_method :reset_remembered

    # Tells the other layout.
    #
    # @param layout [String] A layout.
    # @return [String] The other.
    def self.other_layout(layout)
      layout == UI::Engine::Controls::WASD ? UI::Engine::Controls::CLASSIC : UI::Engine::Controls::WASD
    end
    private_class_method :other_layout

    # Has the DLL read a hotkey's keys of both layouts, so each counts from the next tick.
    #
    # @param hotkey [Hotkey] The hotkey.
    def self.watch(hotkey)
      codes = [hotkey.default, hotkey.wasd_default]
      codes << code(hotkey.action) if Run.started?
      codes.each { |code| UI::Engine::Key.watch(code) if code?(code) }
    end
    private_class_method :watch

    # Tells whether a key went down at this frame's tick, no key never.
    #
    # @param code [Integer] Windows' code of the key, UNBOUND for none.
    # @return [Boolean] Whether it did.
    def self.triggered?(code)
      code?(code) && UI::Engine::Key.triggered?(code)
    end
    private_class_method :triggered?

    # Tells whether a key is held now, no key never.
    #
    # @param code [Integer] Windows' code of the key, UNBOUND for none.
    # @return [Boolean] Whether it is.
    def self.down?(code)
      code?(code) && UI::Engine::Key.down?(code)
    end
    private_class_method :down?

    # Tells whether a value is a key code Windows has.
    #
    # @param code [Object] The value.
    # @return [Boolean] Whether it is.
    def self.code?(code)
      code.is_a?(Integer) && code >= 1 && code <= MAX_CODE
    end
    private_class_method :code?

    # Logs a definition refused, once per mod and reason.
    #
    # @param mod [String] The file of the mod that defined it.
    # @param why [String] Why.
    # @return [Boolean] false.
    def self.refuse(mod, why)
      log_once([:refused, mod, why], "#{mod} defined a hotkey, refused: #{why}")
      false
    end
    private_class_method :refuse

    define(:accept, :key => UI::Engine::Confirm::ACCEPT_KEY, :name => GROUP + "Accept Notification",
                    :help => "Answers yes in a question box and accepts a notice.")
    define(:decline, :key => UI::Engine::Confirm::DECLINE_KEY, :name => GROUP + "Decline Notification",
                     :help => "Answers no in a question box and declines a notice.")

    # Only the framework's mod list takes the move hotkeys: C#'s tree moves the rows of the Mod
    # List, which gives move_hotkeys:.
    define(:list_move_up, :key => MOVE_UP_KEY, :name => GROUP + "Move Up",
                          :help => "Moves the mod under the cursor in the Mod List one place up within its tag, so it loads earlier.")
    define(:list_move_down, :key => MOVE_DOWN_KEY, :name => GROUP + "Move Down",
                            :help => "Moves the mod under the cursor in the Mod List one place down within its tag, so it loads later.")

    define(:list_jump, :key => LIST_JUMP_KEY, :name => GROUP + "Jump Out of a List",
                       :help => "Hold it with an arrow key to jump from a list to the box beside it, or between the sections of a window. On a gamepad, hold A with the d-pad.")

    Run.on_start("hotkeys", :dll => true) { Mod_Framework::Hotkeys.start }
    Run.on_reset("hotkey claims") { Mod_Framework::Hotkeys.forget_claims }
  end
end
