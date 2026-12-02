#----------------------------------------------------------------
#  autosave.rbx
#
#  Changelog:
#      Paulinchen  2026-12-02: Wrote the help of the row in plain words
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The game's autosave as the menu opens from the map, which writes the whole save each time: the
  # Autosave row of the game's own rows, the General tab of Settings, lets it run only once a set
  # time passed since the last autosave, Every Menu as the game does, or never. The time starts
  # anew as a game starts or a save loads, and every autosave the game writes counts, those after a
  # battle won too, which the row leaves as the game has them.
  module Autosave
    # The row's key, its value's key in the game's settings.
    KEY = :mf_autosave

    # The row's name and help.
    NAME = "Autosave"
    HELP = "How often opening the menu autosaves: once this much time has passed since the last autosave, or since " \
           "the game started or loaded. Winning a battle still autosaves."

    # The values that never autosave on opening the menu and that always do, as the game does.
    OFF = :off
    EVERY_MENU = :every_menu

    # The row's values in order, minutes between two autosaves or OFF or EVERY_MENU, each with its name.
    VALUES = { OFF => "Off", 5 => "5 Minutes", 10 => "10 Minutes", EVERY_MENU => "Every Menu" }

    # The value until the player picks another.
    DEFAULT = 5

    # Seconds in a minute of the row's values.
    MINUTE = 60

    # When the last autosave was written or the game started or loaded; nil before.
    @since = nil

    # Whether the menu is opening, the autosave the game runs then being the one the row decides.
    @opening = false

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "autosave"

    # Tells whether opening the menu autosaves now, by the row's value.
    #
    # @return [Boolean] Whether it does.
    def self.due?
      value = Options.value(KEY)
      return false if value == OFF
      return true unless value.is_a?(Integer) && @since

      Time.now - @since >= value * MINUTE
    end

    # Runs the game's opening of the menu, which autosaves as the row decides.
    #
    # @yield Opens the menu.
    # @return [Object] What opening the menu answered.
    def self.opening_menu
      @opening = true
      yield
    ensure
      @opening = false
    end

    # Runs the game's autosave, unless the menu opens and the row's time has not passed.
    #
    # @param args [Array] The method's arguments.
    # @param original [Object] Runs the game's autosave.
    # @return [Object] What the game's autosave answered; nil when it was skipped.
    def self.autosave(args, original)
      return original.call(*args) unless @opening && !due?

      log("opening the menu skipped the autosave: Autosave is #{VALUES[Options.value(KEY)] || Options.value(KEY).inspect}, " \
          "#{@since ? "#{(Time.now - @since).round} seconds since the last" : 'none yet'}")
      nil
    end

    # Starts the time anew, as an autosave was written or a game started or loaded.
    #
    # @param why [String] What happened, for the log.
    def self.restart(why)
      @since = Time.now
      log("#{why}; the time to the next autosave on opening the menu starts")
    end

    # Hooks the game's opening of the menu from the map and its autosave once the game runs, every
    # plugin loaded.
    def self.install
      unless defined?(::DataManager) && ::DataManager.respond_to?(:auto_save_game) && defined?(::Scene_Map) && ::Scene_Map.method_defined?(:call_menu)
        return log("the game has no autosave on opening the menu, so the Autosave row changes nothing")
      end

      data = ::DataManager.singleton_class
      Hooks.around(::Scene_Map, :call_menu, LOG_TAG) { |_scene, args, original| Mod_Framework::Autosave.opening_menu { original.call(*args) } }
      Hooks.around(data, :auto_save_game, LOG_TAG) { |_manager, args, original| Mod_Framework::Autosave.autosave(args, original) }
      Hooks.after(data, :auto_save_game_without_rescue, LOG_TAG) { |_index| Mod_Framework::Autosave.restart("autosaved") }
      Hooks.after(data, :create_game_objects, LOG_TAG) { Mod_Framework::Autosave.restart("the game's objects were made") }
      Hooks.after(data, :extract_save_contents, LOG_TAG) { |_contents| Mod_Framework::Autosave.restart("a save loaded") }
    end

    Options.add(KEY, NAME, HELP, VALUES, DEFAULT, :tab => Options::GENERAL_TAB)
    Run.on_start(LOG_TAG) { Mod_Framework::Autosave.install }
  end
end
