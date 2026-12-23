#----------------------------------------------------------------
#  engine_keys.rbx
#
#  Changelog:
#      Paulinchen  2026-11-15: Named the engine's keys by the fixed actions of their rows under Game Window
#      Paulinchen  2026-11-14: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The engine's own keys the player moves under Game Window on the Keybinds page: F1 (Key Settings), F2
  # (Frame Rate), F12 (Back to Title) and Alt+Enter (Engine Display Mode). The engine reads them
  # itself, past the game's scripts, so the framework's DLL answers the engine for them: the old key
  # does nothing and the new key does what the old one did. The DLL takes over the engine's key
  # checks only once one is moved, so a player who never moves them runs the game untouched.
  #
  # A moved key stays quiet while a text field types or a key row waits for its key, and the game's
  # buttons stay idle while it is held, so the Enter it stands for never confirms in the game.
  module EngineKeys
    # The topic that tells the DLL the moved keys, WindowTopics.EngineKeysTopic in C#.
    TOPIC = "window.engine_keys"

    # The engine's keys in the order the DLL takes them, each with its game hotkey.
    KEYS = [[:F1, :game_key_settings], [:F2, :game_frame_rate], [:F12, :game_back_to_title], [:alt_enter, :game_engine_fullscreen]]

    # Who the hooks are registered by.
    TAG = "Mod Framework engine keys"

    # The keys told to the DLL last, each Windows' code or 0, then whether they were quiet; the DLL
    # starts with none moved.
    @told = [0, 0, 0, 0, false]

    # The keys' serial and the codes the keys are moved to, worked out at it.
    @serial = nil
    @codes = [0, 0, 0, 0]

    # Whether a moved key's new key is held in this frame while it stands for the engine's key.
    @holding = false

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "engine keys"

    # Tells the DLL the moved keys from now on, every frame after the game read its keys, and keeps
    # the game's buttons idle while one stands for the engine's key. Called once the game runs with
    # the DLL where the layout may change.
    def self.start
      return log("the engine's keys are not moved on JoiPlay") unless UI::Engine::Controls.supported?

      Hooks.outermost(::Input.singleton_class, :update, :after, TAG) { Mod_Framework::EngineKeys.update }
      UI::Engine::Buttons.gate(TAG) { !Mod_Framework::EngineKeys.holding? }
      update
      log("none moved; the engine reads its keys as always") unless @codes.any? { |code| code > 0 }
    end

    # Follows the moved keys once a frame: tells the DLL each change of a key or of their quiet,
    # logs each moved key pressed, and notes whether one is held.
    def self.update
      quiet = UI.typing? || UI::Engine::KeyCapture.waiting?
      moved = codes
      tell(moved + [quiet]) unless told?(moved, quiet)
      @holding = false
      return if quiet

      place = 0
      while place < KEYS.size
        note_key(place, moved[place]) if moved[place] > 0
        place += 1
      end
    rescue => e
      log_once([:update, e.class], "following the engine's keys FAILED: #{Logging.failure(e)}")
    end

    # Tells whether a moved key's new key is held in this frame, while the game's buttons stay idle.
    #
    # @return [Boolean] Whether one is.
    def self.holding?
      @holding
    end

    # Tells the codes the engine's keys are moved to in the layout in use, worked out anew once the
    # keys' serial changed.
    #
    # @return [Array<Integer>] Windows' codes in the order of KEYS, 0 for a key not moved.
    def self.codes
      serial = UI::Engine::Serials.serial(:keys)
      return @codes if serial == @serial

      @serial = serial
      @codes = KEYS.map { |_engine, action| Hotkeys.code(action).to_i }
      @codes.each { |code| UI::Engine::Key.watch(code) if code > 0 }
      @codes
    end
    private_class_method :codes

    # Tells whether the DLL knows these moved keys already, their quiet only while one is moved,
    # without the objects a comparison of Arrays makes every frame.
    #
    # @param moved [Array<Integer>] The codes in the order of KEYS.
    # @param quiet [Boolean] Whether they are quiet.
    # @return [Boolean] Whether it does.
    def self.told?(moved, quiet)
      any = false
      place = 0
      while place < KEYS.size
        return false unless @told[place] == moved[place]

        any ||= moved[place] > 0
        place += 1
      end
      !any || @told[KEYS.size] == quiet
    end
    private_class_method :told?

    # Notes a moved key's new key in this frame: held, the game's buttons stay idle; gone down, the
    # press is logged.
    #
    # @param place [Integer] The key's place in KEYS.
    # @param code [Integer] Windows' code of its new key.
    def self.note_key(place, code)
      @holding ||= UI::Engine::Key.down?(code)
      return unless UI::Engine::Key.triggered?(code)

      use = GameHotkeys.use(KEYS[place][1])
      log("engine key #{Options::Keys.name(code)} pressed: #{GameHotkeys::GROUP}#{use.heading}: #{use.name} (#{GameHotkeys::ENGINE_NAMES[KEYS[place][0]]})")
    end
    private_class_method :note_key

    # Tells the DLL the moved keys and logs each change of a key.
    #
    # @param moves [Array] The codes in the order of KEYS, then whether they are quiet.
    def self.tell(moves)
      before = @told
      @told = moves
      KEYS.each_with_index do |(engine, _action), place|
        next if moves[place] == before[place]

        name = GameHotkeys::ENGINE_NAMES[engine]
        log(moves[place] > 0 ? "#{name} moved to #{Options::Keys.name(moves[place])}" : "#{name} back on #{name}")
      end
      Mod_Framework.bridge.call(TOPIC, moves)
    rescue => e
      log_once([:tell, e.class], "telling the DLL the moved keys FAILED: #{Logging.failure(e)}")
    end
    private_class_method :tell

    Run.on_start("engine keys", :dll => true) { Mod_Framework::EngineKeys.start }
  end
end
