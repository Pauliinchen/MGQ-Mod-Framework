#----------------------------------------------------------------
#  additions.rbx
#
#  Changelog:
#      Paulinchen  2026-12-21: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # UI Additions: the framework's own additions to the game's screens, the Equipment Window first,
  # turned on and off as a whole by the UI Additions row and each by a row of its own under the
  # entry "UI Additions" of Settings > Mods. The rows are kept in Mod_Framework.ini, the same in
  # every save, and take effect at once.
  module Additions
    # The name the rows are grouped under, and the owner of what UI Additions draws.
    NAME = Options::UI_ADDITIONS

    # What the rows' names start with.
    GROUP = "[#{NAME}] "

    # The values of an On and Off row.
    ON = "On"
    OFF = "Off"

    # The setting that keeps whether UI Additions is on, 1 or 0.
    SETTING = "ui_additions"

    # The UI Additions row's key, name and help.
    OPTION = :mf_ui_additions
    OPTION_NAME = NAME
    OPTION_HELP = "On: the Equipment Window and the other additions below show, each as its row picks.\n" \
                  "Off: none of them shows, whatever its row says, and the game keeps its own screens."

    # The setting that keeps which screen the menu's Equip opens, 1 for the Equipment Window or 0.
    EQUIP_SETTING = "ui_additions_equip_command"

    # The Equip Command row's key, name, help and values.
    EQUIP_OPTION = :mf_ui_additions_equip_command
    EQUIP_NAME = "Equip Command"
    EQUIP_HELP = "Equipment Window: the menu's Equip opens one window with the equipment slots, the items for each " \
                 "and how they would change the stats.\nGame's Screen: Equip opens the game's own equip screen."
    EQUIPMENT_WINDOW = "Equipment Window"
    GAME_SCREEN = "Game's Screen"

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "ui additions"

    # Tells whether UI Additions is on, as its row says.
    #
    # @return [Boolean] Whether it is; on until the player turns it off.
    def self.on?
      Settings.setting(SETTING).to_s != "0"
    end

    # Tells whether the Equipment Window replaces the game's equip screen: while UI Additions is on
    # and the Equip Command row says Equipment Window.
    #
    # @return [Boolean] Whether it does.
    def self.equipment_window?
      on? && Settings.setting(EQUIP_SETTING).to_s != "0"
    end

    # Keeps a row's pick of two and logs it.
    #
    # @param setting [String] The setting that keeps it, 1 for the first value or 0.
    # @param first [Boolean] Whether the first value is picked.
    # @param lines [Array<String>] What the log says for the first value and for the other.
    def self.turn(setting, first, lines)
      kept = Settings.store(setting, first ? 1 : 0)
      log("#{first ? lines[0] : lines[1]}#{kept ? '' : ', not kept'}")
    end

    # Offers the rows of UI Additions under its entry of Settings > Mods.
    def self.add_rows
      on_off = lambda { [ON, OFF] }
      rows = [Options.keep(OPTION, GROUP + OPTION_NAME, OPTION_HELP, on_off, lambda { on? ? ON : OFF },
                           lambda { |value| turn(SETTING, value == ON, %w[on off]) }),
              Options.keep(EQUIP_OPTION, GROUP + EQUIP_NAME, EQUIP_HELP, lambda { [EQUIPMENT_WINDOW, GAME_SCREEN] },
                           lambda { Settings.setting(EQUIP_SETTING).to_s == "0" ? GAME_SCREEN : EQUIPMENT_WINDOW },
                           lambda { |value| turn(EQUIP_SETTING, value == EQUIPMENT_WINDOW, ["Equip opens the Equipment Window", "Equip opens the game's screen"]) })]
      log("no rows of UI Additions in Settings > Mods, see the options lines") unless rows.all?
    end

    Run.on_start(LOG_TAG, :dll => true) { Mod_Framework::Additions.add_rows }
  end
end
