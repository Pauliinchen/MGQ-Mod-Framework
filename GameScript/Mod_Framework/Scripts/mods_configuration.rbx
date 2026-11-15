#----------------------------------------------------------------
#  mods_configuration.rbx
#
#  Changelog:
#      Paulinchen  2026-11-15: Left the Keybinds page to the Keybinds window of the Mods box
#                            - Named the entry of the page Keybinds
#                            - Kept the Hotkeys page made while a mod's entry shows, so it keeps the row the player left
#                            - Listed every hotkey on the Hotkeys entry after Mod Framework, the save question asked as the focus
#                              leaves it, and only their options on the mods' entries
#                            - Gave Game Hotkeys' list of the screens an id of its own, so a patch of the options list's rows gets no screens
#      Paulinchen  2026-11-14: Showed Game Hotkeys as a list of the game's screens that slides in a screen's key rows
#      Paulinchen  2026-11-07: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module Mods
    # The Mod Configuration at the title, a window of the UI layer laid out as the game's Options >
    # Mods: on the left the mods whose options show at the title, the framework's groups first; on
    # the right the picked mod's options. At the title only the framework, the Framework mods and the
    # Title mods run, so it shows their options; their keybinds are in the Keybinds window of the
    # title's Mods box (KeybindsWindow).
    # Confirm or Right goes into the rows, cancel there comes back to the mod, and cancel on the mods
    # closes it.
    class ModsConfiguration < UI::Component
      # The texts it shows, by what they say.
      TEXTS = {
        :title => "Mod Configuration",
        :no_options => "No options here. Your other mods' options are in the game's Options > Mods."
      }

      # The id of its window.
      ID = :mf_mods_config

      # The id of the options list of a mod.
      ROWS_ID = :mf_mods_options

      # The width of the list of the mods, as in Options > Mods.
      LIST_WIDTH = 200

      # The name of the mod under the cursor of the list of the mods.
      state(:picked) { ModsConfiguration.entries.first }

      # Describes the window: the list of the mods beside the rows of the mod picked, with the help
      # line under the rows.
      def render
        entries = ModsConfiguration.entries
        shown = entries.include?(picked) ? picked : entries.first
        size = ModsScreen::SIZE
        window TEXTS[:title], id: ID, width: size[0], height: size[1], min_size: [size[0], ModsScreen::LEAST_HEIGHT], max_size: size,
                              resizable: :height, on_close: ->(why) { closed(why) } do
          stack row: true, height: :fill do
            list entries, bind: :picked, empty: TEXTS[:no_options], id: :mf_mods_config_mods, submit_to: ROWS_ID, width: LIST_WIDTH,
                          align_self: :stretch, rows_shown: :fill, autofocus: true
            options_list mod: shown.to_s, headings: false, only: ->(row) { ModsConfiguration.shown?(row) },
                         help: shown && format(ModOptions::TEXTS[:mod_help], shown), id: ROWS_ID, width: :fill, align_self: :stretch,
                         visible: !shown.nil?, on_change: ->(key, value) { changed(key, value) }
          end
        end
      end

      # Lists the entries of the list of the mods: the mods whose options show at the title.
      #
      # @return [Array<String>] The entries.
      def self.entries
        Options.mods(Options.rows.select { |row| shown?(row) })
      end

      # Tells whether a row shows here: an option that shows at the title, no key row.
      #
      # @param row [Hash] The row.
      # @return [Boolean] Whether it shows.
      def self.shown?(row)
        Options.title_row?(row) && !Options.key_row?(row)
      end

      private

      # Logs a row the player changed.
      #
      # @param key [Symbol] The row's key.
      # @param value [Object] Its value now.
      def changed(key, value)
        Screen.log("#{ID} changed #{key} to #{value.inspect}")
      end

      # Logs that it closed.
      #
      # @param why [Symbol, String] Why it closed.
      def closed(why)
        Screen.log("#{ID} closed (#{why})")
      end
    end
  end
end
