#----------------------------------------------------------------
#  additions.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Added the Quests and Quest Portraits rows and told whether the Quests window is there and shows faces
#      Paulinchen  2026-12-21: Added the Leader HUD and Leader HUD Look rows and told whether the Leader HUD shows and its look
#                            - Added the Bar row and told whether the Bar shows
#                            - Read the rows and the look without making an object, as the map asks them every frame
#                            - Created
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

    # What a row's setting keeps while the row is off.
    KEPT_OFF = "0"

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

    # The setting that keeps whether the Leader HUD shows, 1 or 0.
    LEADER_HUD_SETTING = "ui_additions_leader_hud"

    # The Leader HUD row's key, name and help.
    LEADER_HUD_OPTION = :mf_ui_additions_leader_hud
    LEADER_HUD_NAME = "Leader HUD"
    LEADER_HUD_HELP = "On: a frame at the top left of the map shows the party leader's picture, name, level, HP, MP and how far " \
                      "they are to their next levels. Alt and drag moves or resizes it.\nOff: the map shows no such frame."

    # The setting that keeps the Leader HUD's look, auto, small or large.
    LOOK_SETTING = "ui_additions_leader_hud_look"

    # The Leader HUD Look row's key, name and help, and its values with the look of each.
    LOOK_OPTION = :mf_ui_additions_leader_hud_look
    LOOK_NAME = "Leader HUD Look"
    LOOK_HELP = "Auto: the Leader HUD shows the map sprite while it is narrow and the face once it is wide.\n" \
                "Small or Large: it keeps the map sprite or the face at every size."
    LOOKS = Hash[UI::Engine::Builtins::UNIT_FRAME_LOOKS.map { |look| [look.to_s.capitalize, look] }]

    # The setting that keeps whether the Bar shows, 1 or 0.
    BAR_SETTING = "ui_additions_bar"

    # The Bar row's key, name and help.
    BAR_OPTION = :mf_ui_additions_bar
    BAR_NAME = "Bar"
    BAR_HELP = "On: a bar along an edge of the map holds ten quickslots for items and skills, a button for each window " \
               "mods put on it and the party's faces. Alt and drag moves or reshapes it.\nOff: the map shows no such bar; " \
               "the keybinds of its windows still open them."

    # The setting that keeps whether the Quests window is there, 1 or 0.
    QUESTS_SETTING = "ui_additions_quests"

    # The Quests row's key, name and help.
    QUESTS_OPTION = :mf_ui_additions_quests
    QUESTS_NAME = "Quests"
    QUESTS_HELP = "On: a window shows the main quest, the side quests and what your companions ask for. Its button on the Bar " \
                  "and its keybind open it.\nOff: the window is gone, and so is its button."

    # The setting that keeps how the Quests window shows its characters, 1 for their map sprite or 0
    # for their face.
    PORTRAITS_SETTING = "ui_additions_quest_portraits"

    # The Quest Portraits row's key, name, help and values.
    PORTRAITS_OPTION = :mf_ui_additions_quest_portraits
    PORTRAITS_NAME = "Quest Portraits"
    PORTRAITS_HELP = "How the Quests window shows Amira and the companions asking for help:\n" \
                     "Sprites by their map sprite, Faces by their face."
    SPRITES = "Sprites"
    FACES = "Faces"

    # The look the Leader HUD Look row picked as read last, and the Settings.serial it was read at.
    @look = nil
    @look_serial = nil

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "ui additions"

    # Tells whether UI Additions is on, as its row says.
    #
    # @return [Boolean] Whether it is; on until the player turns it off.
    def self.on?
      kept_on?(SETTING)
    end

    # Tells whether a row's setting says on: anything but 0, and on while it keeps none.
    #
    # @param setting [String] The setting.
    # @return [Boolean] Whether it does.
    def self.kept_on?(setting)
      value = Settings.setting(setting)
      value.nil? || value.to_s != KEPT_OFF
    end

    # Tells whether the Equipment Window replaces the game's equip screen: while UI Additions is on
    # and the Equip Command row says Equipment Window.
    #
    # @return [Boolean] Whether it does.
    def self.equipment_window?
      on? && kept_on?(EQUIP_SETTING)
    end

    # Tells whether the Leader HUD shows: while UI Additions and its Leader HUD row are on.
    #
    # @return [Boolean] Whether it does.
    def self.leader_hud?
      on? && kept_on?(LEADER_HUD_SETTING)
    end

    # Tells whether the Bar shows: while UI Additions and its Bar row are on.
    #
    # @return [Boolean] Whether it does.
    def self.bar?
      on? && kept_on?(BAR_SETTING)
    end

    # Tells whether the Quests window is there: while UI Additions and its Quests row are on.
    #
    # @return [Boolean] Whether it is.
    def self.quests?
      on? && kept_on?(QUESTS_SETTING)
    end

    # Tells whether the Quests window shows its characters by their face, as the Quest Portraits row
    # says.
    #
    # @return [Boolean] Whether it does; by their map sprite until the player picks faces.
    def self.quest_faces?
      !kept_on?(PORTRAITS_SETTING)
    end

    # Tells the look the Leader HUD Look row picked, which a box that takes the Leader HUD's steps
    # follows too.
    #
    # @return [Symbol] :auto, :small or :large; :auto until the player picks another.
    def self.leader_hud_look
      serial = Settings.serial
      return @look if @look && serial == @look_serial

      @look_serial = serial
      @look = LOOKS[LOOKS.keys.find { |name| name.casecmp(Settings.setting(LOOK_SETTING).to_s).zero? } || LOOKS.keys.first]
    end

    # Keeps the Leader HUD Look row's pick and logs it.
    #
    # @param value [String] One of the keys of LOOKS.
    def self.pick_look(value)
      kept = Settings.store(LOOK_SETTING, value)
      log("Leader HUD Look #{value}#{kept ? '' : ', not kept'}")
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
                           lambda { kept_on?(EQUIP_SETTING) ? EQUIPMENT_WINDOW : GAME_SCREEN },
                           lambda { |value| turn(EQUIP_SETTING, value == EQUIPMENT_WINDOW, ["Equip opens the Equipment Window", "Equip opens the game's screen"]) }),
              Options.keep(LEADER_HUD_OPTION, GROUP + LEADER_HUD_NAME, LEADER_HUD_HELP, on_off,
                           lambda { kept_on?(LEADER_HUD_SETTING) ? ON : OFF },
                           lambda { |value| turn(LEADER_HUD_SETTING, value == ON, ["Leader HUD on", "Leader HUD off"]) }),
              Options.keep(LOOK_OPTION, GROUP + LOOK_NAME, LOOK_HELP, lambda { LOOKS.keys },
                           lambda { LOOKS.key(leader_hud_look) }, lambda { |value| pick_look(value) }),
              Options.keep(BAR_OPTION, GROUP + BAR_NAME, BAR_HELP, on_off, lambda { kept_on?(BAR_SETTING) ? ON : OFF },
                           lambda { |value| turn(BAR_SETTING, value == ON, ["Bar on", "Bar off"]) }),
              Options.keep(QUESTS_OPTION, GROUP + QUESTS_NAME, QUESTS_HELP, on_off, lambda { kept_on?(QUESTS_SETTING) ? ON : OFF },
                           lambda { |value| turn(QUESTS_SETTING, value == ON, ["Quests on", "Quests off"]) }),
              Options.keep(PORTRAITS_OPTION, GROUP + PORTRAITS_NAME, PORTRAITS_HELP, lambda { [SPRITES, FACES] },
                           lambda { quest_faces? ? FACES : SPRITES },
                           lambda { |value| turn(PORTRAITS_SETTING, value == SPRITES, ["Quest Portraits by map sprites", "Quest Portraits by faces"]) })]
      log("no rows of UI Additions in Settings > Mods, see the options lines") unless rows.all?
    end

    Run.on_start(LOG_TAG, :dll => true) { Mod_Framework::Additions.add_rows }
  end
end
