#----------------------------------------------------------------
#  settings_screen.rbx
#
#  Changelog:
#      Paulinchen  2026-12-21: Put HD Text after Resolution on the Display tab
#                            - Put HD Text Limit after HD Text on the Display tab
#      Paulinchen  2026-12-10: Let a fresh Up on the first row of every tab go back to the tab row
#                            - Showed no cursor on the rows while the tab row has the keys, the last row lit again on entering
#                            - Showed the help of the tab again as cancel goes back to the tab row from the game's rows
#                            - Gave the tabs the keys back the same way from the game's rows and from a page
#                            - Gave the translation's tabs and rows the same keys and cursor as the other tab row
#      Paulinchen  2026-12-03: Showed the page of the lit tab at once, entered by confirm or Down, and gave its cancel the tabs back
#                            - Drew the pages in the look and the rows of the game's rows window
#                            - Ordered the Display tab as decided, Theme after UI Size and Button Explanation last
#      Paulinchen  2026-12-02: Hid Settings while the Theme window is open
#                            - Showed the rows and the help of the translation's tab under the cursor before it is confirmed
#                            - Named the tabs of the translation's tab window for the screen frame and the log
#                            - Offered the row Theme, which opens the Theme window, on the Display tab in place of Window Color
#                            - Logged the tabs Settings shows as it opens, the translation's groups too
#                            - Ordered the rows of the Display tab as decided, the window's first and the game's last
#                            - Named the window of the game's rows in both forms of the game's Config
#                            - Moved Window Color and Button Explanation to the Display tab, the color's box opening from it
#                            - Opened Settings from a title command, the Keybinds tab there with the remembered keybinds
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  # Settings, the game's Config remade as the place of every setting. The game's own scene runs and
  # builds its rows, boxes and handlers, as the installed game and translation make them; a tab row
  # over its rows holds the game's rows (General, or the translation's own groups) and then the
  # framework's tabs Display, Keybinds and Mods, entries whose page lies over the rows. The
  # translation's tabbed Config gets the entries as rows of their own group, so its own tab window
  # shows them; the game's one list gets Window_SettingsTabs over it. The lit tab shows its rows at
  # once, a framework tab its page, which waits without the keys until confirm or Down enters it,
  # as the translation's tabs show a group's rows; cancel or a fresh Up on the first row goes back
  # to the tab row, and cancel there closes Settings. While the tab row has the keys no row shows a
  # cursor. Every page draws its rows as the game's rows window draws them, in the look of the
  # game's windows, see List's :game_rows.
  module SettingsScreen
    # The screen's name: its window's title and the menu's command.
    TITLE = "Settings"

    # The tab of the game's rows where the game shows them in one list.
    GENERAL = { :key => :mf_general, :name => "General", :help => "Change the game's own settings." }

    # The keys of the entries of the Display and the Keybinds tab.
    DISPLAY_KEY = :mf_display
    KEYBINDS_KEY = :mf_hotkeys

    # The framework's tabs after the game's rows, in their order, each an entry of the game's rows
    # that opens its page; Mods by the key Mod Config Remake gave its row.
    TABS = [{ :key => DISPLAY_KEY, :name => "Display", :sub => false, :help => "Change the window, its size and the look of the menus." },
            { :key => KEYBINDS_KEY, :name => "Keybinds", :sub => false, :help => "Change the keybinds of the game and your mods." },
            { :key => Options::ENTRY_KEY, :name => "Mods", :sub => false, :help => "Change the options of your mods." }]

    # The symbol of the game menu's command that opens the game's Config.
    MENU_COMMAND = :config

    # The symbol of the title's command Settings.
    TITLE_COMMAND = :mf_settings

    # The keys of the game's rows that move to the Display tab, as the user decided: Button
    # Explanation.
    MOVED_KEYS = [:key_text]

    # The keys of the game's rows the Display tab's row Theme takes the place of: Window Color, since
    # every window takes its colors from the Theme window.
    REPLACED_KEYS = [:window_tone]

    # The row of the Display tab that opens the Theme window.
    THEME_ROW = { :key => :mf_theme, :name => "Theme", :sub => false,
                  :help => "Change the colors of the game's windows and of every part of the interface." }

    # The reasons a page closes that leave the screen as it is: the screen ended, F12, or Settings
    # closed the page itself, such as for another tab.
    QUIET_CLOSES = [:scene, :reset, :script]

    # The game's rows taken to the Display tab, as the game made them.
    @moved = []

    # Whether the page of the lit tab has the keys.
    @entered = false

    # Counts the changes of whether the page has the keys, which the pages watch.
    @page_serial = 0

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "settings screen"

    # A tab row of Settings, the framework's or the translation's: Down enters the tab under the
    # cursor, as confirm does.
    module TabRow
      # Goes into the tab under the cursor, as confirm does.
      #
      # @param _wrap [Boolean] Whether the cursor would wrap, which a row of tabs never does.
      def cursor_down(_wrap = false)
        process_ok if ok_enabled?
      end
    end

    # The game's rows under a tab row, the one list or the translation's rows: a fresh Up on their
    # first row takes cancel, which gives the tab row the keys back, the counterpart of Down on the
    # tab row entering the rows.
    module RowsUnderTabs
      # Takes a fresh Up on the first row as cancel before the game moves the cursor, which would
      # wrap it to the last row.
      def process_cursor_move
        return process_cancel if cursor_movable? && ::Input.trigger?(:UP) && index < col_max && cancel_enabled?

        super
      end
    end

    # Remakes the game's Config as Settings once the game runs with the DLL, every plugin loaded:
    # the tab row or the entries, the pages, the game's rows of the Display tab, the menu's command
    # named Settings and the title's command Settings.
    def self.install
      define_tabs_window if defined?(::Window_HorzCommand) && !defined?(::Window_SettingsTabs)
      define_scene_methods
      put_entries unless tab_row?
      move_rows
      Hooks.before(::Scene_Config, :start, LOG_TAG) { Mod_Framework::SettingsScreen.keep_entries_last }
      Hooks.after(::Scene_Config, :create_config_window, LOG_TAG) { link_settings }
      follow_translation_tabs if tabbed?
      Hooks.after(::Window_MenuCommand, :make_command_list, LOG_TAG) { Mod_Framework::SettingsScreen.rename(@list) } if defined?(::Window_MenuCommand)
      add_title_command
      log("Settings remakes the game's Config: #{form}")
    end

    # Hooks the translation's tabbed Config: confirm on a framework's tab opens its page, the tab
    # under the cursor shows its rows and its help before it is confirmed, and coming back from its
    # rows gives the tabs the keys back as from every tab.
    def self.follow_translation_tabs
      Hooks.around(::Scene_Config, :on_config_tab_ok, LOG_TAG, self) { |scene, args, original| Mod_Framework::SettingsScreen.tab_ok(scene, args, original) }
      Hooks.after(::Window_BetterConfigTabs, :update_help, LOG_TAG) { Mod_Framework::SettingsScreen.preview(self) }
      Hooks.after(::Window_BetterConfigItems, :call_cancel_handler, LOG_TAG) { Mod_Framework::SettingsScreen.keys_back }
    end
    private_class_method :follow_translation_tabs

    # Shows the rows and the help of the translation's tab under the cursor while the tabs have the
    # keys: the translation fills its rows' window with a tab of the game's rows, which waits
    # without a cursor, and a framework's tab shows its page over the emptied window.
    #
    # @param tabs [Window_BetterConfigTabs] The tab window.
    def self.preview(tabs)
      scene = ::SceneManager.scene
      return unless defined?(::Scene_Config) && scene.is_a?(::Scene_Config) && tabs.active

      rows = scene.instance_variable_get(:@item_window)
      tab = tabs.current_tab
      return unless rows && tab

      entry = entry_of(tab)
      entry || tab[:items].nil? ? rows.clear_items : rows.set_items(tab[:items])
      scene.settings_rows_wait if scene.respond_to?(:settings_rows_wait)
      help = scene.instance_variable_get(:@help_window)
      help.set_text(entry ? entry[:help] : GENERAL[:help]) if help
      scene.settings_lit(entry && entry[:key]) if scene.respond_to?(:settings_lit)
    end

    # Tells whether the page of the lit tab has the keys, else it shows without them.
    #
    # @return [Boolean] Whether it has.
    def self.entered?
      @entered
    end

    # Tells how often the page took or gave back the keys, which the pages watch.
    #
    # @return [Integer] The count.
    def self.page_serial
      @page_serial
    end

    # Gives the page of the lit tab the keys or takes them back; the page renders anew by it.
    #
    # @param entered [Boolean] Whether it has the keys.
    def self.enter(entered)
      return if @entered == entered

      @entered = entered
      @page_serial += 1
    end

    # Gives a page that showed without the keys the keys once it rendered with them.
    #
    # @param page [Object] The page's handle.
    def self.enter_page(page)
      enter(true)
      UI::Engine::Layer.after_render { page.forward if page.open? }
    end

    # Takes cancel on a page that has the keys: it stays under its tab, which takes the keys back.
    #
    # @param scene [Scene_Config] The screen.
    # @return [Boolean] False, so the page stays open.
    def self.leave_page(scene)
      log("the page gave the keys back to the tabs")
      scene.settings_back
      false
    end

    # Takes the close of a page: one the player asked for gives the screen the keys back; the end
    # of the screen, F12 and a close by Settings itself change nothing.
    #
    # @param scene [Scene_Config] The screen.
    # @param id [Symbol] The page's id, for the log.
    # @param why [Symbol, String] Why it closed.
    def self.page_closed(scene, id, why)
      log("#{id} closed (#{why.inspect})")
      scene.end_settings_page unless QUIET_CLOSES.include?(why)
    end

    # Tells whether a page draws a frame: over a game window, as that window does, and not over a
    # part of the screen frame, whose window frames it already.
    #
    # @param over [String, Window_Base] What the page lies over, see ModConfig.over.
    # @return [Boolean] Whether it does.
    def self.framed?(over)
      !over.is_a?(String)
    end

    # Finds the game's rows window of the screen, whose rows the pages' rows look like.
    #
    # @param scene [Scene_Config] The screen.
    # @return [Window_Selectable, nil] The window.
    def self.rows_of(scene)
      scene.instance_variable_get(:"@#{rows_window}")
    end

    # Gives the translation's tabs the keys back as every tab does, as the player came back from its
    # rows, which it emptied.
    def self.keys_back
      scene = ::SceneManager.scene
      scene.settings_keys_back if defined?(::Scene_Config) && scene.is_a?(::Scene_Config) && scene.respond_to?(:settings_keys_back)
    end

    # Puts the command Settings on the title's commands, before Shutdown, as a mod's title command
    # goes there, and has the cursor come back onto it as Settings closes.
    def self.add_title_command
      return unless defined?(::Scene_Title)

      Mods.title_command(TITLE, :symbol => TITLE_COMMAND) { |_window| Mod_Framework::SettingsScreen.open_from_title }
      return unless ::Scene_Title.method_defined?(:create_command_window)

      Hooks.after(::Scene_Title, :create_command_window, LOG_TAG) { Mod_Framework::SettingsScreen.back_at_title(@command_window) }
    end
    private_class_method :add_title_command

    # Opens Settings from the title, its game settings those a new game starts with.
    def self.open_from_title
      SettingsValues.ready_for_title
      @from_title = true
      log("Settings opens from the title")
      ::SceneManager.call(::Scene_Config)
    end

    # Puts the cursor of the title's commands back onto Settings once it closed.
    #
    # @param commands [Window_TitleCommand, nil] The title's commands.
    def self.back_at_title(commands)
      return unless @from_title

      @from_title = false
      commands.select_symbol(TITLE_COMMAND) if commands && commands.respond_to?(:select_symbol)
    end

    # Tells whether the game's Config has the translation's tabs.
    #
    # @return [Boolean] Whether it has.
    def self.tabbed?
      defined?(::Window_BetterConfigTabs) ? true : false
    end

    # Tells the screen's variable that keeps the window of the game's rows: the translation's item
    # window under its tabs, else the game's one list.
    #
    # @return [Symbol] The variable's name.
    def self.rows_window
      tabbed? ? :item_window : :config_window
    end

    # Tells whether the framework puts its tab row over the game's one list.
    #
    # @return [Boolean] Whether it does.
    def self.tab_row?
      !tabbed? && defined?(::Window_SettingsTabs) ? true : false
    end

    # Logs the tabs Settings shows as it opens, as the scene made them: the translation's tab
    # window's, else the framework's.
    #
    # @param scene [Scene_Config] The screen.
    def self.log_tabs(scene)
      window = scene.instance_variable_get(:@config_window)
      names = tabbed? && window.respond_to?(:tabs) ? tab_names(window) : tabs.map { |tab| tab[:name] }
      log("Settings shows #{names.join(', ')}")
    end

    # Names the tabs of the translation's tab window, its groups as it built them.
    #
    # @param window [Window_BetterConfigTabs] The tab window.
    # @return [Array<String>] The names, in its order.
    def self.tab_names(window)
      window.tabs.map { |tab| tab[:name].to_s }
    end

    # Names the form of the game's Config, for the log.
    #
    # @return [String] The form.
    def self.form
      return "the translation's tabs, the framework's after its groups" if tabbed?

      tab_row? ? "the game's one list under the framework's tab row" : "the game's one list with the framework's entries as its last rows"
    end
    private_class_method :form

    # Lists the tabs of the framework's tab row: General, then the framework's.
    #
    # @return [Array<Hash>] Each {:key, :name, :help}.
    def self.tabs
      [GENERAL] + TABS
    end

    # Tells the help of a tab.
    #
    # @param key [Symbol] The tab's key.
    # @return [String] Its help, "" for none.
    def self.help_of(key)
      tab = tabs.find { |each| each[:key] == key }
      tab ? tab[:help] : ""
    end

    # Puts the framework's entries into the game's rows before their last, Return, each in a group
    # of its own name, which the translation's tabbed Config makes a tab of.
    def self.put_entries
      rows = ::NWConst::Config::CONTENTS
      TABS.each do |tab|
        rows.insert(-2, tab.merge(:group => tab[:name])) unless rows.any? { |row| row[:key] == tab[:key] }
      end
    end
    private_class_method :put_entries

    # Moves the framework's entries back to the end of the game's rows, before Return, as the screen
    # starts, so their tabs come after every group a plugin or a mod added since.
    def self.keep_entries_last
      rows = ::NWConst::Config::CONTENTS
      entries = TABS.map { |tab| rows.find { |row| row[:key] == tab[:key] } }.compact
      return if entries.empty?

      last = rows[-(entries.size + 1), entries.size] || []
      return if last.each_with_index.all? { |row, place| row.equal?(entries[place]) }

      rows.reject! { |row| entries.any? { |entry| entry.equal?(row) } }
      rows.insert(-2, *entries)
      log("moved #{entries.map { |entry| entry[:name] }.join(', ')} back after the rows a script put after them")
    end

    # Opens a framework tab's page over the game's rows, without the keys until it is entered: the
    # rows' window it covers hides and waits, the help shows in the game's help window.
    #
    # @param key [Symbol] The tab's key.
    # @param scene [Scene_Config] The screen.
    # @param covered [Window_Base] The window of the rows.
    # @param place [String] How the player opened it, "tab" or "row", for the log.
    # @return [Object, nil] The page's handle, nil when it did not open.
    def self.open_page(key, scene, covered, place)
      help = scene.instance_variable_get(:@help_window)
      enter(false)
      log("#{name_of(key)} shows from its #{place} over the #{covered.class} at #{[covered.x, covered.y, covered.width, covered.height].join(', ')}")
      case key
      when DISPLAY_KEY then UI.open(DisplayPage, :scene => scene, :over => ModConfig.over(covered), :help_window => help)
      when KEYBINDS_KEY then UI.open(HotkeysWindow, :scene => scene, :over => ModConfig.over(covered), :help_window => help, :place => place, :title => Options.title?)
      else ModConfig.open(scene, covered)
      end
    end

    # Names a tab, for the log.
    #
    # @param key [Symbol] The tab's key.
    # @return [String] Its name.
    def self.name_of(key)
      tab = tabs.find { |each| each[:key] == key }
      tab ? tab[:name] : key.to_s
    end
    private_class_method :name_of

    # Takes confirm on a tab of the translation's tabbed Config: a framework's tab gives its page over
    # the tab's rows, which clear, the keys; the game's tabs give their rows the keys as the
    # translation does.
    #
    # @param scene [Scene_Config] The screen.
    # @param args [Array] The method's arguments.
    # @param original [Object] Runs the translation's method.
    # @return [Object] What the method returns.
    def self.tab_ok(scene, args, original)
      tab = scene.instance_variable_get(:@config_window).current_tab
      entry = tab && entry_of(tab)
      return original.call(*args) unless entry

      scene.instance_variable_get(:@item_window).clear_items
      scene.open_settings_page(entry[:key], "tab")
    end

    # Finds the framework's entry a tab of the translation's tabbed Config holds.
    #
    # @param tab [Hash] The tab, {:name, :items}.
    # @return [Hash, nil] The entry, nil for a tab of the game's rows.
    def self.entry_of(tab)
      items = tab[:items]
      TABS.find { |entry| items ? items.any? { |row| row[:key] == entry[:key] } : tab[:name] == entry[:name] }
    end
    private_class_method :entry_of

    # Names the game menu's Config command Settings.
    #
    # @param list [Array<Hash>, nil] The menu's commands.
    def self.rename(list)
      Array(list).each { |command| command[:name] = TITLE if command[:symbol] == MENU_COMMAND }
    end

    # Takes the game's rows that move to the Display tab or that the row Theme replaces out of the
    # game's rows, so the game's tab no longer shows them.
    def self.move_rows
      rows = ::NWConst::Config::CONTENTS
      @moved = MOVED_KEYS.map { |key| rows.find { |row| row[:key] == key } }.compact
      replaced = rows.select { |row| REPLACED_KEYS.include?(row[:key]) }
      rows.reject! { |row| @moved.any? { |moved| moved.equal?(row) } || replaced.any? { |each| each.equal?(row) } }
      log("moved #{@moved.map { |row| Options.text(row[:name]) }.join(', ')} from the game's rows to the Display tab") unless @moved.empty?
      log("left out #{replaced.map { |row| Options.text(row[:name]) }.join(', ')}, whose place the row Theme takes") unless replaced.empty?
    end
    private_class_method :move_rows

    # Tells the order of the framework's rows of the Display tab by their keys, as the user decided:
    # the window's rows, then the row Theme, then the interface's.
    #
    # @return [Array<Symbol>] The keys.
    def self.display_order
      engine = UI::Engine
      [Screen::MODE_OPTION, Screen::OPTION, Screen::HD_OPTION, Screen::HD_LIMIT_OPTION, Screen::UI_OPTION, THEME_ROW[:key], engine::SceneViews::OPTION, engine::Layout::OPTION,
       engine::Notices::CORNER_OPTION, engine::Animations::OPTION]
    end

    # Lists the rows of the Display tab: the framework's and the row Theme in display_order, the
    # rows mods put on it in the order they came, then the game's rows moved to it.
    #
    # @return [Array<Hash>] The rows, as an options_list's rows: takes them.
    def self.display_rows
      order = display_order
      own, others = Options.rows.select { |row| row[:tab] == Options::DISPLAY_TAB }.partition { |row| order.include?(row[:key]) }
      (own + [THEME_ROW.merge(:press => lambda { open_theme })]).sort_by { |row| order.index(row[:key]) } + others + @moved
    end

    # Opens the Theme window in place of Settings, as the row Theme was confirmed: the windows of
    # Settings hide while it is open and show again as it closes, as the game's own screens take the
    # menu's place.
    #
    # @remarks The Theme window's back is see-through, so Settings would read through it.
    # @return [Boolean] Whether it opened.
    def self.open_theme
      hidden = windows.select { |root| root.visible? }
      handle = ThemeWindow.open do
        shown = hidden.select { |root| root.open? }
        shown.each { |root| root.visible = true }
        log("Settings shows again as the Theme window closed (#{shown.size} windows)")
      end
      return false unless handle

      hidden.each { |root| root.visible = false }
      log("Settings hides behind the Theme window (#{hidden.size} windows)")
      true
    end
    private_class_method :open_theme

    # Lists the open windows of Settings: the screen frame that draws the game's Config and the
    # Display tab over it.
    #
    # @return [Array<UI::Engine::Root>] The windows.
    def self.windows
      UI::Engine::Layer.tops.select { |top| !top.closed && top.root && (top.scene_view || top.root.engine.id == DisplayPage::ID) }.map { |top| top.root.engine }
    end
    private_class_method :windows

    # Defines the screen's methods of the tab row and the pages, and those mods made for the Mod
    # Config Menu call: create_mod_config_window, start_mod_config and refresh_mod_config.
    def self.define_scene_methods
      ::Scene_Config.class_eval do
        # Makes the hidden window mods set the handlers of their button rows on, once.
        define_method(:create_mod_config_window) do
          return if @mod_config_window

          begin
            @mod_config_window = ::Window_ModConfig.new
            @mod_config_window.viewport = @viewport if @viewport
          rescue => e
            Mod_Framework::ModConfig.log("making the window of the button rows' handlers FAILED, so button rows buzz: #{Mod_Framework::Logging.failure(e)}")
          end
        end

        # Joins the framework's tabs to the game's rows as the game made its windows, before the hooks
        # mods put on the screen's start set their handlers: the tab row over the one list, the rows
        # of the translation's first tab under its tabs, which take the keys of every tab row, else
        # the entries' rows of the one list.
        define_method(:link_settings) do
          create_mod_config_window
          Mod_Framework::SettingsScreen.log_tabs(self)
          rows = Mod_Framework::SettingsScreen.rows_of(self)
          Mod_Framework::UI::Engine::GameDrawing.row_layout(rows) if rows
          if Mod_Framework::SettingsScreen.tab_row?
            make_settings_tabs
          elsif @item_window
            @config_window.extend(Mod_Framework::SettingsScreen::TabRow)
            @item_window.extend(Mod_Framework::SettingsScreen::RowsUnderTabs)
            Mod_Framework::SettingsScreen.preview(@config_window) if @config_window.respond_to?(:current_tab)
          else
            Mod_Framework::SettingsScreen::TABS.each do |tab|
              key = tab[:key]
              @config_window.set_handler(key, lambda { open_settings_page(key, "row") })
            end
          end
        end

        # Shows the rows of the lit tab: a framework tab's page over the game's rows, without the
        # keys, or the game's rows themselves for nil; the page of the tab lit before closes.
        define_method(:settings_lit) do |key|
          return if key == @settings_lit && (key.nil? || (@settings_page && @settings_page.open?))

          @settings_lit = key
          page = @settings_page
          @settings_page = nil
          page.close if page && page.open?
          rows = Mod_Framework::SettingsScreen.rows_of(self)
          @settings_page = Mod_Framework::SettingsScreen.open_page(key, self, rows, "tab") if key && rows
        end

        # Puts the tab row over the game's one list, which moves down under it and waits without a
        # cursor while the tab row has the keys; cancel or a fresh Up on its first row goes back to
        # the tab row.
        define_method(:make_settings_tabs) do
          rows = @config_window
          tabs = ::Window_SettingsTabs.new(rows.x, rows.y, rows.width)
          tabs.viewport = @viewport if @viewport
          rows.y += tabs.height
          rows.height -= tabs.height
          settings_rows_wait
          rows.extend(Mod_Framework::SettingsScreen::RowsUnderTabs)
          tabs.help_window = @help_window if @help_window
          tabs.set_handler(Mod_Framework::SettingsScreen::GENERAL[:key], method(:settings_general))
          Mod_Framework::SettingsScreen::TABS.each do |tab|
            key = tab[:key]
            tabs.set_handler(key, lambda { open_settings_page(key, "tab") })
          end
          tabs.set_handler(:cancel, method(:return_scene))
          rows.set_handler(:cancel, method(:settings_keys_back))
          @settings_tabs = tabs
          tabs.activate
        end

        # Gives the game's one list the keys, from the tab General, its cursor on the row it was on
        # last.
        define_method(:settings_general) do
          @settings_tabs.deactivate
          @config_window.activate
          @config_window.select(@settings_row || 0)
        end

        # Tells the screen's tab row: the framework's over the game's one list, else the
        # translation's tabs.
        #
        # @return [Window_Selectable, nil] The tab row, nil where the game's one list has none.
        define_method(:settings_tab_row) do
          @settings_tabs || (Mod_Framework::SettingsScreen.tabbed? ? @config_window : nil)
        end

        # Has the game's rows under the tab row wait without the keys and without a cursor,
        # keeping the row they were on for settings_general.
        define_method(:settings_rows_wait) do
          rows = Mod_Framework::SettingsScreen.rows_of(self)
          next unless rows

          @settings_row = rows.index if rows.index >= 0
          rows.deactivate
          rows.unselect
        end

        # Gives the tab row the keys and its help back, or the game's one list where no tab row lies
        # over it; the rows under a tab row wait meanwhile.
        define_method(:settings_keys_back) do
          tabs = settings_tab_row
          settings_rows_wait if tabs
          back = tabs || @config_window
          next unless back

          back.activate
          back.call_update_help if back.respond_to?(:call_update_help)
        end

        # Gives a framework tab's page over the game's rows the keys, shown first where its tab was
        # not lit, the screen's windows waiting meanwhile.
        define_method(:open_settings_page) do |key, place|
          create_mod_config_window
          [@config_window, @item_window, @settings_tabs].each { |window| window.deactivate if window }
          unless @settings_lit == key && @settings_page && @settings_page.open?
            @settings_lit = key
            @settings_page = Mod_Framework::SettingsScreen.open_page(key, self, Mod_Framework::SettingsScreen.rows_of(self), place)
          end
          @settings_page ? Mod_Framework::SettingsScreen.enter_page(@settings_page) : end_settings_page
        end

        # Gives the tabs the keys back from the page, which stays under its tab; without tabs the
        # page closes, as an entry row of the game's list opened it.
        define_method(:settings_back) do
          Mod_Framework::SettingsScreen.enter(false)
          next end_settings_page unless @settings_tabs || Mod_Framework::SettingsScreen.tabbed?

          settings_keys_back
        end

        # Goes back to the tabs once a page closed: they take the keys again, and the help window and
        # the rows show those of the lit tab once more.
        define_method(:end_settings_page) do
          root = @settings_page
          @settings_page = nil
          @settings_lit = nil
          Mod_Framework::SettingsScreen.enter(false)
          root.close if root && root.open?
          settings_keys_back
        end

        # Opens Options > Mods over the game's rows, as mods made for the Mod Config Menu ask.
        define_method(:start_mod_config) do
          open_settings_page(Mod_Framework::Options::ENTRY_KEY, "row")
        end

        # Draws the rows of Options > Mods anew, as a mod asks after one of its rows changed others.
        define_method(:refresh_mod_config) do
          Mod_Framework::ModConfig.redraw(nil) if @settings_page && @settings_page.open?
        end
      end
    end
    private_class_method :define_scene_methods

    # Defines Window_SettingsTabs, the tab row over the game's one list, a command window of the
    # game the screen frame draws as tabs.
    def self.define_tabs_window
      Object.class_eval <<-RUBY
        # The tab row of Settings over the game's one list of its settings: General for the game's
        # rows, then the framework's tabs.
        class Window_SettingsTabs < Window_HorzCommand
          include Mod_Framework::SettingsScreen::TabRow

          # Makes the row at a place, as wide as the list under it.
          #
          # @param x [Integer] Its left.
          # @param y [Integer] Its top.
          # @param width [Integer] Its width.
          def initialize(x, y, width)
            @settings_width = width
            super(x, y)
          end

          # @return [Integer] Its width, the list's.
          def window_width
            @settings_width
          end

          # @return [Integer] Its columns, one per tab.
          def col_max
            [item_max, 1].max
          end

          # Lists the tabs.
          def make_command_list
            Mod_Framework::SettingsScreen.tabs.each { |tab| add_command(tab[:name], tab[:key]) }
          end

          # @return [Integer] The names' alignment, centered.
          def alignment
            1
          end

          # Shows the help and the rows of the tab under the cursor: the game's rows under General,
          # else the tab's page.
          def update_help
            @help_window.set_text(Mod_Framework::SettingsScreen.help_of(current_symbol)) if @help_window
            scene = SceneManager.scene
            lit = current_symbol == Mod_Framework::SettingsScreen::GENERAL[:key] ? nil : current_symbol
            scene.settings_lit(lit) if active && scene.respond_to?(:settings_lit)
          end
        end
      RUBY
    end
    private_class_method :define_tabs_window
  end

  # The Display tab of Settings, a window of the UI layer that lies exactly over the game's rows: the
  # rows put on the Display tab, the row Theme and the game's rows moved to it, drawn as the game's
  # rows. Cancel gives the tab row the keys back; its help shows in the game's help window.
  class DisplayPage < UI::Component
    # The id of its window.
    ID = :mf_display

    # The id of its rows.
    ROWS_ID = :mf_display_rows

    # The screen.
    param :scene

    # The window it lies over.
    param :over

    # The game's help window, nil for none.
    param :help_window, nil

    # Taking and giving back the keys renders it again.
    watch { SettingsScreen.page_serial }

    # Describes the window: the Display tab's rows, the help in the game's help window while it has
    # the keys.
    def render
      entered = SettingsScreen.entered?
      window nil, id: ID, cover: over, movable: false, theme: :game, frame: SettingsScreen.framed?(over), captures: entered, inert: !entered,
                  on_cancel: ->(_why) { SettingsScreen.leave_page(scene) }, on_close: ->(why) { SettingsScreen.page_closed(scene, ID, why) } do
        options_list rows: -> { SettingsScreen.display_rows }, headings: false, help_line: false, help_window: entered ? help_window : nil, id: ROWS_ID,
                     game_rows: SettingsScreen.rows_of(scene), up_cancels: true, width: :fill, align_self: :stretch, on_change: ->(key, value) { changed(key, value) }
      end
    end

    private

    # Logs a row the player changed.
    #
    # @param key [Symbol] The row's key.
    # @param value [Object] Its value now.
    def changed(key, value)
      SettingsScreen.log("#{ID} changed #{key} to #{value.inspect}")
    end
  end
end
