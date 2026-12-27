#----------------------------------------------------------------
#  hotkeys_page.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Added the rows Mouse and Click walk under Layout
#      Paulinchen  2026-12-24: Asked for the installed mods once as the page opens
#                            - Took the title of a group from Hotkeys, which knows the word its name ends with
#      Paulinchen  2026-12-10: Let a fresh Up on the first row of the Keybinds tab go back to the tab row
#      Paulinchen  2026-12-03: Drew the Keybinds tab in the look and the rows of the game's rows window, its cancel giving the tabs the keys back
#      Paulinchen  2026-12-02: Titled the keybinds of a mod the website does not know by the group of its rows, not its file
#                            - Found the place of a mod in the load order through the Mod List
#                            - Gave the Keybinds tab of Settings the keys back as its page closes
#                            - Showed the remembered keybinds on the Keybinds tab at the title, in place of the title's Keybinds window
#      Paulinchen  2026-11-15: Grouped the game hotkeys under the sections and the screens' own headings, one row per job
#                            - Put the row Layout first, which asks the save question before it switches the layout
#                            - Opened the page at the title in a Keybinds window of its own with a note last, no longer an entry of Mod Configuration
#                            - Called hotkeys keybinds in the save question, the log and the places of Reset Keybinds
#                            - Grouped the game hotkeys under a heading per screen, each row named by its use
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The Keybinds page: every hotkey in one list, Layout, Mouse, Click walk and Reset Keybinds first, then the game's own
  # jobs under their section's or screen's heading, then the framework's under "Mod Framework", then each mod's
  # under the title the website gives it, else under the group its rows carry, in load order, and
  # last those of no mod in the Mod List under their group. Layout switches the layout once the held keys are saved or dropped.
  # A new key is held, yellow, until the player leaves the page, where the save question saves or
  # drops every held key (UI::Engine::HeldKeys); a key another hotkey holds opens a warning first,
  # whose Confirm holds it and that hotkey's loss of it. It fills the Keybinds tab of Settings
  # (HotkeysWindow), at the title with the remembered hotkeys of the Regular mods that are on and a
  # note last that a mod's show once it has run once.
  class HotkeysPage < UI::Component
    # The texts it shows, by what they say.
    TEXTS = {
      :game => "Base Game",
      :framework => "Mod Framework",
      :other_mods => "Other Mods",
      :question => "Save the keybinds you changed? Cancel keeps the old keys.",
      :save => "Save",
      :cancel => "Cancel",
      :note => "A mod's keybinds show here once it has run once."
    }

    # The id of its list.
    ROWS_ID = :mf_hotkeys_rows

    # The key and the name of the row Layout.
    LAYOUT_ROW = :mf_layout
    LAYOUT_NAME = "Layout"

    # The rows that turn the mouse on and off, by the switch of UI::Engine::Mouse each turns, with its
    # key, name and help.
    MOUSE_ROWS = [
      [:mouse, :mf_mouse, "Mouse", "Off: the mouse does nothing in the whole game. The Bar's buttons need it On."],
      [:click_walk, :mf_click_walk, "Click walk", "On: a left click on the map walks the leader there. Off: it does not; clicks in windows and " \
                                                  "on messages still work."]
    ]

    # The values of those rows.
    ON = "On"
    OFF = "Off"

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "keybinds page"

    # Whether it shows at the title, with the remembered hotkeys.
    param :title, false

    # Where it shows, for the log, such as "Options (row)".
    param :where, ""

    # A game window that shows the help, nil for the help line under the rows.
    param :help_window, nil

    # Whether the help line shows under the rows while no game window shows the help.
    param :help_below, true

    # A game list window whose rows its rows look like, see options_list's game_rows:; nil for its own.
    param :game_rows, nil

    # Whether a fresh Up on its first row takes cancel, see options_list's up_cancels:.
    param :up_cancels, false

    # The installed mods as the page opened, whose titles and order the headings take.
    state(:listed) { Mods.listed }

    # Describes the list.
    def render
      options_list rows: -> { HotkeysPage.rows(title, listed) }, hold_keys: true, id: ROWS_ID, help_line: help_below && help_window.nil?,
                   help_window: help_window, game_rows: game_rows, up_cancels: up_cancels, width: :fill, align_self: :stretch,
                   on_enter: -> { HotkeysPage.opened(where, HotkeysPage.rows(title, listed)) }
    end

    # Lists the page's rows: Layout, Mouse, Click walk and Reset Keybinds where the player picks a
    # layout, the game hotkeys under their section's or screen's heading, then the framework's and each mod's under a heading
    # of its title, and at the title the note last.
    #
    # @param title [Boolean] Whether it shows at the title, with the remembered hotkeys of the
    #   Regular mods that are on.
    # @param listed [Array<Hash>] The installed mods, asked now by default, see Mods.listed.
    # @return [Array<Hash>] The rows, as an options_list's rows: take them.
    def self.rows(title, listed = Mods.listed)
      source = title ? Hotkeys.rows_with_remembered.select { |row| Options.title_row?(row) } : Options.rows
      keys = source.select { |row| Options.key_row?(row) && Options.shown?(row) }
      game, others = keys.partition { |row| row[:action] && GameHotkeys.use(row[:action]) }
      framework, mods = others.partition { |row| Options.text(row[:name]).start_with?(Hotkeys::GROUP) }
      rows = UI::Engine::Controls.supported? ? [layout_row(title)] + mouse_rows + [reset_row(title)] : []
      rows += screens(game)
      rows += [heading(TEXTS[:framework])] + framework unless framework.empty?
      blocks(mods, listed).each { |named, members| rows += [heading(named)] + members }
      title ? rows + [{ :note => TEXTS[:note] }] : rows
    end

    # Asks whether to save the held keys, and saves or drops them by the answer.
    #
    # @param title [Boolean] Whether the page shows at the title.
    # @param switching [String, nil] The layout that the answer switches to, for the log; nil for none.
    # @yield Runs after the answer, where the focus goes on.
    # @return [Boolean] Whether the question shows; false while another question is open.
    def self.ask_save(title, switching = nil, &after)
      count = UI::Engine::HeldKeys.changes.size
      asked = UI.confirm(TEXTS[:question], :yes => TEXTS[:save], :no => TEXTS[:cancel], :lit => :yes) do |yes|
        layout = UI::Engine::Controls.name
        answer = yes ? TEXTS[:save] : TEXTS[:cancel]
        answer += ", then switched to #{UI::Engine::Controls.name(switching)}" if switching
        Mod_Framework::HotkeysPage.log("asked to save #{UI.counted(count, 'change')} in #{layout}, answered #{answer}")
        yes ? UI::Engine::HeldKeys.save(Mod_Framework::HotkeysPage.rows(title)) : UI::Engine::HeldKeys.drop(answer)
        after.call if after
      end
      log("the save question did not open; another question is open") unless asked
      asked ? true : false
    end

    # Switches the layout as the player stepped the row Layout: at once without held keys, else
    # after the save question, so held keys never cross layouts.
    #
    # @param value [String] The layout's name, "Classic" or "WASD".
    # @param title [Boolean] Whether the page shows at the title.
    # @return [Boolean] Whether the layout switched or waits for the answer.
    def self.pick_layout(value, title)
      which = UI::Engine::Controls::NAMES.key(value)
      return false unless which

      where = title ? "title Keybinds" : "Options > Keybinds"
      return UI::Engine::Controls.switch(which, where) unless UI::Engine::HeldKeys.held?

      ask_save(title, which) { UI::Engine::Controls.switch(which, where) }
    end

    # Logs that the page got the focus, with its hotkeys and how many are off their default.
    #
    # @param where [String] Where it shows.
    # @param rows [Array<Hash>] The page's rows, see rows.
    def self.opened(where, rows)
      keys = rows.select { |row| Options.key_row?(row) }
      moved = keys.count { |row| row[:default_label].respond_to?(:call) && Options.value_text(row) != Options.text(row[:default_label]) }
      log("opened in #{where} (#{UI::Engine::Controls.name}): #{UI.counted(keys.size, 'hotkey')}, #{moved} bound")
    end

    # Makes the row Layout, which steps the layout in use.
    #
    # @param title [Boolean] Whether the page shows at the title.
    # @return [Hash] The row.
    def self.layout_row(title)
      controls = UI::Engine::Controls
      { :key => LAYOUT_ROW, :name => LAYOUT_NAME, :sub => true, :mod_stored => true, :help => lambda { controls.help },
        :values => lambda { controls::NAMES.values }, :value => lambda { controls.name },
        :on_change => lambda { |value| Mod_Framework::HotkeysPage.pick_layout(value, title) } }
    end
    private_class_method :layout_row

    # Makes the rows of MOUSE_ROWS, each turning its switch at once.
    #
    # @return [Array<Hash>] The rows.
    def self.mouse_rows
      mouse = UI::Engine::Mouse
      MOUSE_ROWS.map do |switch, key, name, help|
        { :key => key, :name => name, :sub => true, :mod_stored => true, :help => help, :values => lambda { [ON, OFF] },
          :value => lambda { mouse.on?(switch) ? ON : OFF }, :on_change => lambda { |value| mouse.turn(switch, value == ON) } }
      end
    end
    private_class_method :mouse_rows

    # Makes Reset Keybinds, which also drops the held keys.
    #
    # @param title [Boolean] Whether the page shows at the title.
    # @return [Hash] The row.
    def self.reset_row(title)
      Hotkeys.reset_row(title ? "title Keybinds" : "Options > Keybinds") { UI::Engine::HeldKeys.drop(Hotkeys::RESET_NAME) }
    end
    private_class_method :reset_row

    # Makes a heading row of a title.
    #
    # @param text [String] The title.
    # @param place [String, nil] The place a warning names for its rows, nil for the title.
    # @return [Hash] The row.
    def self.heading(text, place = nil)
      row = { :heading => text, :size => :normal }
      row[:place] = place if place
      row
    end
    private_class_method :heading

    # Sorts the game hotkeys' rows under their headings, a section's or a screen's, in their order,
    # each named by its job alone.
    #
    # A warning still names such a row "Movement: World Map" in "Base Game", since the heading is out
    # of sight there.
    #
    # @param rows [Array<Hash>] The game hotkeys' key rows in their order.
    # @return [Array<Hash>] The headings and rows.
    def self.screens(rows)
      screens = []
      rows.each do |row|
        use = GameHotkeys.use(row[:action])
        screen = screens.find { |each| each[0] == use.heading } || (screens << [use.heading, []]).last
        screen[1] << row.merge(:list_name => use.name)
      end
      screens.map { |screen, members| [heading(screen, TEXTS[:game])] + members }.flatten(1)
    end
    private_class_method :screens

    # Sorts the mods' rows under their titles, in load order: the title the website gives the mod
    # whose file defined the hotkey, as the Mod List shows it, else the group its rows carry, as the
    # Mods tab names the mod; the rows of no mod in the Mod List last, under their group.
    #
    # @remarks The Mod List names a mod the website does not know by its file, such as "Party_Sheet".
    # @param rows [Array<Hash>] The mods' key rows in their order.
    # @param mods [Array<Hash>] The installed mods, see Mods.listed.
    # @return [Array<Array>] Each title with its rows, [[title, [row, ...]], ...].
    def self.blocks(rows, mods)
      blocks = []
      rows.each do |row|
        place = Mods.place_in(mods, row[:mod])
        mod = place && mods[place]
        named = mod && mod["source"] && !mod["title"].to_s.empty? ? mod["title"].to_s : group_title(row, mod)
        block = blocks.find { |each| each[1] == named } || (blocks << [place || mods.size + blocks.size, named, []]).last
        block[0] = place if place && place < block[0]
        block[2] << row
      end
      blocks.sort_by { |order, _named, _members| order }.map { |_order, named, members| [named, members] }
    end
    private_class_method :blocks

    # Names the title of a row whose mod has no title from the website: its group without
    # " Hotkeys", else the name the Mod List shows, logged once.
    #
    # @param row [Hash] The row.
    # @param mod [Hash, nil] Its mod in the Mod List, nil for none.
    # @return [String] The title, such as "Camp Rules"; TEXTS[:other_mods] for a row of no group and no mod.
    def self.group_title(row, mod)
      name = Options.text(row[:name])
      group = name[/\A\s*\[([^\]]+)\]/, 1]
      named = if group then Hotkeys.group_title(group.strip)
              elsif mod && !mod["title"].to_s.empty? then mod["title"].to_s
              else TEXTS[:other_mods]
              end
      log_once([:untitled, named], "no title from the website for #{name.strip}; listed under \"#{named}\"")
      named
    end
    private_class_method :group_title
  end

  # The Keybinds page on the Keybinds tab of Settings, a window of the UI layer that lies exactly over the
  # window it covers: the tab's rows window of the translation's tabbed Options, else the options
  # list, its rows drawn as that window's. Its help shows in the game's help window. Cancel gives
  # the tabs the keys back, with held keys after the save question; a close the player did not ask
  # for, such as Back to Title, drops them.
  class HotkeysWindow < UI::Component
    # The id of its window.
    ID = :mf_hotkeys

    # The reasons of a close the player did not ask for.
    FORCED = [:scene, :reset]

    # The options screen.
    param :scene

    # The window it lies over.
    param :over

    # The game's help window, nil for none.
    param :help_window, nil

    # How the player opened it, "tab" or "row", for the log.
    param :place, "row"

    # Whether it shows at the title, with the remembered hotkeys.
    param :title, false

    # Taking and giving back the keys renders it again.
    watch { SettingsScreen.page_serial }

    # Describes the window: the page alone, the help in the game's help window while it has the keys.
    def render
      entered = SettingsScreen.entered?
      window nil, id: ID, cover: over, movable: false, theme: :game, frame: SettingsScreen.framed?(over), captures: entered, inert: !entered,
                  on_cancel: ->(_why) { leaving }, on_close: ->(why) { closed(why) } do
        component HotkeysPage, title: title, where: "Settings (#{place})", help_window: entered ? help_window : nil, help_below: false,
                               game_rows: SettingsScreen.rows_of(scene), up_cancels: true, width: :fill, height: :fill
      end
    end

    private

    # Gives the tabs the keys back, with held keys after the save question.
    #
    # @return [Boolean] False, so the window stays under its tab.
    def leaving
      return SettingsScreen.leave_page(scene) unless UI::Engine::HeldKeys.held?

      HotkeysPage.ask_save(title) { SettingsScreen.leave_page(scene) }
      false
    end

    # Drops the held keys on a close the player did not ask for, and gives the options screen the
    # keys back where the player closed it.
    #
    # @param why [Symbol, String, nil] Why it closed.
    def closed(why)
      UI::Engine::HeldKeys.drop("the screen closed") if FORCED.include?(why)
      SettingsScreen.page_closed(scene, ID, why)
    end
  end
end
