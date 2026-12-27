#----------------------------------------------------------------
#  memory_limit.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The memory limit of the game's program: at every start the DLL lets it use up to 4 GB where it
  # uses 2 GB, which counts from the next start, so the title asks whether to start the game again
  # now; where the limit stays at 2 GB, the title tells why.
  module MemoryLimit
    # The topic that raises the limit, GameExeTopics.LargeAddressTopic in C#.
    TOPIC = "game_exe.large_address"

    # Who the hooks are registered by.
    TAG = "Mod Framework memory limit"

    # What starts this script's lines in the log.
    LOG_TAG = "memory limit"

    # The setting that keeps the outcome the player was told, so each start does not tell it again.
    TOLD_SETTING = "memory_limit_told"

    # The line of the restart bar and of the question at the title.
    RAISED_TEXT = "The game can use 4 GB of memory instead of 2 GB once it starts again."

    # The title of the message.
    TITLE = "Memory"

    # Why the limit stays at 2 GB, by the DLL's outcome; %s is what failed.
    REFUSED_TEXTS = {
      "smart_app_control" => "The game can only use 2 GB of memory and may close when it needs more. Raising this to 4 GB changes Game.exe, " \
                             "and Windows' Smart App Control, which is on or may turn itself on later, blocks a changed Game.exe.",
      "unknown_program" => "The game can only use 2 GB of memory and may close when it needs more. Raising this to 4 GB only works " \
                           "when the game is started with its own Game.exe in the game folder.",
      "failed" => "The game can only use 2 GB of memory and may close when it needs more. Raising this to 4 GB failed, since Game.exe " \
                  "could not be changed: %s An antivirus or a write-protected game folder can cause this.",
    }

    # What the title still shows the player: [:ask], [:tell, outcome, error], nil for nothing.
    @waiting = nil

    extend Logging

    # Has the DLL raise the limit where it is missing, and keeps what the title shows of it.
    #
    # @param bridge [Bridge] The DLL.
    def self.raise_limit(bridge)
      return if Mod_Framework.platform == Mod_Framework::JOIPLAY || !bridge.has?(TOPIC)

      answer = bridge.call(TOPIC)
      return unless answer.is_a?(Hash)

      outcome = answer["outcome"]
      if REFUSED_TEXTS.key?(outcome)
        @waiting = [:tell, outcome, answer["error"]] unless Settings.setting(TOLD_SETTING) == outcome
      else
        Settings.forget(TOLD_SETTING) if Settings.setting(TOLD_SETTING)
        return unless outcome == "set"

        @waiting = [:ask]
        Mods.wait_for_restart(:memory_limit, RAISED_TEXT)
      end
    end

    # Follows each title until the player saw what waits, once its commands opened.
    def self.install
      return unless @waiting && defined?(::Scene_Title) && ::Scene_Base.method_defined?(:post_start)

      Hooks.after(::Scene_Base, :post_start, TAG) { Loading.once_over { Mod_Framework::MemoryLimit.show } if is_a?(::Scene_Title) }
    end

    # Shows what waits while the title is the scene, so a save loaded right after a restart leaves it
    # to the next title.
    def self.show
      return unless @waiting && ::SceneManager.scene.is_a?(::Scene_Title)

      kind, outcome, error = @waiting
      shown = kind == :ask ? Mods.ask_restart(RAISED_TEXT, "the player restarted for 4 GB of memory") { Mods.know_restart_lines } : tell(outcome, error)
      @waiting = nil if shown
    end

    # Tells the player why the limit stays at 2 GB, once for each outcome.
    #
    # @param outcome [String] The DLL's outcome.
    # @param error [String, nil] What failed.
    # @return [Object, nil] The message's handle, nil when it did not open.
    def self.tell(outcome, error)
      shown = UI.message(format(REFUSED_TEXTS[outcome], error), :title => TITLE)
      return unless shown

      log("told the player why the game keeps using up to 2 GB: #{outcome}")
      Settings.store(TOLD_SETTING, outcome)
      shown
    end
    private_class_method :tell

    Run.on_start(LOG_TAG, :dll => true) do
      Mod_Framework::MemoryLimit.raise_limit(Mod_Framework.bridge)
      Mod_Framework::MemoryLimit.install
    end
  end
end
