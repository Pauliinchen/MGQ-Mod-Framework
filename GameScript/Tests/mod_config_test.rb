#----------------------------------------------------------------
#  mod_config_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Covered how often the Mods tab checks the mods' files as it opens
#      Paulinchen  2026-12-11: Checked that a row of values on the Display tab shows its arrows, which a click steps, and that a
#                              mod's line of Left and Right leaves its help
#      Paulinchen  2026-12-03: Checked that the lit tab shows its rows at once and confirm gives them the keys
#                            - Checked the Display order and that the rows draw as the game's list draws its rows
#      Paulinchen  2026-12-02: Sorted the rows' names by mod through the shared test support
#                            - Checked that the Theme window hides the Display tab until it closes
#                            - Checked that the translation's tab under the cursor shows its rows and its help before it is confirmed
#                            - Checked that the help of each row of Mod Framework breaks a line only after a sentence
#                            - Checked that the Display tab's row Theme opens the Theme window in place of the game's Window Color box
#                            - Checked that opening Settings logs the tabs the translation shows
#                            - Expected the rows of the Display tab in the order the user decided, the rows of no mod first in their groups
#                            - Expected the Autosave row among the game's rows
#                            - Covered the Display tab with the game's Window Color and Button Explanation moved onto it
#                            - Covered the tab row of Settings over the game's one list and its tabs as groups of the tabbed options
#      Paulinchen  2026-11-15: Checked that the page opens on Layout, its help in the game's help window
#                            - Checked that the row and the tab of the page are named Keybinds
#                            - Covered the row and the tab Hotkeys after Mods opening the Hotkeys page, in place of the screens of Game
#                              Hotkeys, and the help of a mod naming its options alone
#                            - Checked that the row Hotkeys still follows Mods after a plugin put its rows between them
#                            - Checked that Options > Mods closes with its ended scene, whose windows are disposed, without a failure
#                            - Checked that a patch of the options list leaves the screens of Game Hotkeys alone and still applies past them
#      Paulinchen  2026-11-14: Covered the screens of Game Hotkeys and the key rows a screen slides in
#      Paulinchen  2026-11-07: Covered a row of Options > Mods greyed through UI.patch
#                            - Covered a mod made for Mod Config Remake calling its methods
#      Paulinchen  2026-11-06: Called the engine's classes by their names under UI::Engine
#                            - Covered Options > Mods on the UI layer, the mods on the left and the rows of the mod picked
#                              on the right, its help in the game's help window
#      Paulinchen  2026-11-04: Checked each outcome of the Mod Config window on its own
#                            - Rewrote the checks as flow tests of the Mod Config window
#      Paulinchen  2026-10-31: Covered the game's windows the Mod Config covers hidden while it is open
#      Paulinchen  2026-10-30: Created
#
#----------------------------------------------------------------

# Covers mod_config.rbx and settings_screen.rbx in a booted game against FakeTree: Settings puts a
# tab row over the untranslated game's one list, whose Mods tab opens Options > Mods over the list, the mods on the left and the rows of the mod
# picked on the right, the help in the game's help window; it presses a mod's button rows,
# refreshes the rows and gives the tab row back as it closes. The translation's tabbed options get
# the framework's entries as groups of their own after every other row, and their tabs open the
# pages over the tab's list; the tab Keybinds opens the Keybinds page the same way. A mod made for Mod Config Remake gets its answers.

require_relative "game_lists_support"

$sounds = []

# The options screen of the untranslated game: a list of the options and a help window, made as it
# starts; a mod's hook sets the handler of its button row after the start, as Party Sheet does.
SCENE = <<-RUBY
  class Window_Base
    def hide; self.visible = false; self; end
  end
  class HelpStandIn
    attr_reader :text
    def height; 120; end
    def standard_padding; 12; end
    def line_height; 24; end
    def set_text(text); @text = text; end
  end
  class Window_Selectable
    def call_update_help; @help_window.set_text("The options' row.") if @help_window; end
    def help_window=(window); @help_window = window; end
  end
  class Window_HorzCommand < Window_Command
    def window_height; fitting_height(1); end
  end
  class Scene_Config
    attr_reader :config_window, :help_window, :mod_config_window, :item_window, :settings_tabs
    def return_scene; $returned = true; end
    def update; end
    def start
      create_config_window
      @mod_config_window.set_handler(:mod_write, lambda { $written << :write }) if @mod_config_window
    end
    def create_config_window
      @help_window = HelpStandIn.new
      @config_window = Window_Selectable.new(0, 120, 640, 360)
      @config_window.help_window = @help_window
      @config_window.activate
    end
  end
RUBY

# The translation's tabbed options screen: tabs over a list of the picked tab's options.
TABS = <<-RUBY
  class Window_BetterConfigTabs < Window_Selectable
    attr_accessor :tab
    def current_tab; { :name => @tab }; end
    def tabs; NWConst::Config::CONTENTS.map { |row| row[:group] || "General" }.uniq.map { |name| { :name => name } }; end
  end
  class Window_BetterConfigItems < Window_Selectable
    def clear_items; $cleared = true; end
  end
  class Scene_Config
    def create_config_window
      @help_window = HelpStandIn.new
      @config_window = Window_BetterConfigTabs.new(0, 120, 640, 48)
      @item_window = Window_BetterConfigItems.new(0, 168, 640, 312)
    end
    def on_config_tab_ok; $opened_tabs << @config_window.current_tab[:name]; end
  end
RUBY

# Defines the game's lists, its options with a few mods' rows and its options screen.
#
# @param tabs [Boolean] Whether the options screen has the translation's tabs.
# @return [Proc] What boot_tree runs before the mods load.
def game_with(tabs)
  lambda do
    define_game_lists
    [:NWConst, :ModConfigRemake, :Scene_Config, :Window_ModConfig, :Window_BetterConfigTabs, :Window_BetterConfigItems, :HelpStandIn,
     :Window_HorzCommand, :Window_SettingsTabs].each do |name|
      Object.send(:remove_const, name) if Object.const_defined?(name)
    end
    Object.class_eval("module NWConst; module Config; CONTENTS = [{ :key => :bgm }, { :key => :return }]; DATA = {}; DATA_TEXT = {}; DEFAULT = {}; end; end")
    Object.class_eval(SCENE)
    Object.class_eval(TABS) if tabs
  end
end

# Makes the DLL of a booted game that sorts the rows by mod and has no mods to list, the checks of
# their files counted in $checks.
#
# @param tree [FakeTree] The tree.
# @return [Object] The DLL.
def options_dll(tree)
  dll = tree_dll(tree)
  dll.answer("options.groups") { |names| grouped_names(names) }
  $checks = 0
  dll.answer("mods.state") { |_request| $checks += 1; { "mods" => [] } }
  dll
end

# Adds the mods' rows to Options > Mods: Level Cap's value, its help ending in a line of Left and
# Right as mods made for Mod Config Remake write it, and its indented button row, and Party Sheet's
# value.
def add_rows
  config = NWConst::Config
  config::DATA[:mod_cap] = [1, 0]
  config::DATA_TEXT[:mod_cap] = { 1 => { :name => "On", :help => "Caps it." }, 0 => { :name => "Off", :help => "No cap." } }
  config::MOD_CONTENTS.insert(-2, { :key => :mod_cap, :name => lambda { $cap_name }, :sub => true, :help => "The cap.\r\n←/→ Select" })
  config::MOD_CONTENTS.insert(-2, { :key => :mod_write, :name => "     -> Write Now", :sub => false, :help => "Writes it." })
  config::DATA[:mod_sheet] = [0, 1]
  config::DATA_TEXT[:mod_sheet] = { 0 => { :name => "Off" }, 1 => { :name => "On" } }
  config::MOD_CONTENTS.insert(-2, { :key => :mod_sheet, :name => "[Party Sheet] Shown", :sub => true, :help => "Shows the sheet." })
end

# Finds the two lists of the open Options > Mods: the mods and the rows of the mod picked.
#
# @param tree [FakeTree] The tree.
# @return [Array<Mod_Framework::UI::Engine::List>] The list of the mods and the list of the rows.
def both_lists(tree)
  window = tree.last("window")
  lists = tree.nodes.keys.sort.select { |node| tree.nodes[node][:kind] == "list" && node > window }
  lists.map { |node| Mod_Framework::UI::Engine::Tree.component(node) }
end

# Tells the texts of a list's rows.
#
# @param list [Mod_Framework::UI::Engine::List] The list.
# @return [Array<String>] The texts.
def texts_of(list)
  list.rows.map { |row| row.is_a?(Hash) ? row[:heading] || row[:text] : row.to_s }
end

# Posts what C# tells, then lets a frame tick and draw.
#
# @param tree [FakeTree] The tree.
# @param events [Array<Array>] The events, each [node, name, values...].
def tell(tree, events)
  tree.post("events", events)
  frame
  Graphics.update
end

# The untranslated game's one list in Settings: a tab row over the list holds General and the
# framework's tabs; General gives the list the keys and cancel there gives them back; the Mods tab
# opens the window, pointing at a mod shows its rows, a button row and a value change refresh them,
# and closing gives the tab row back.
in_game_folder do
  tree = FakeTree.new
  boot_tree(options_dll(tree), :game => game_with(false)) do
    $game_system = Struct.new(:conf, :window_tone).new({}, Tone.new)
    $written = []
    $cap_name = "[Level Cap] Level Cap"
    add_rows
    frame
    scene = Scene_Config.new
    $scene_now = scene
    scene.start
    tabs = scene.settings_tabs
    check("Settings puts a tab row of General, Display, Keybinds and Mods over the game's list, which moves under it and waits, the tabs " \
          "having the keys, and the game's rows hold no entry of the framework",
          [tabs.symbols, [tabs.x, tabs.y, tabs.width], [scene.config_window.y, scene.config_window.height], tabs.active, scene.config_window.active,
           NWConst::Config::CONTENTS.map { |row| row[:key] }],
          [[:mf_general, :mf_display, :mf_hotkeys, :mod_settings], [0, 120, 640], [168, 312], true, false, [:mf_autosave, :bgm, :return]])
    tabs.call_handler(:mf_general)
    general = [tabs.active, scene.config_window.active, scene.config_window.index]
    scene.config_window.call_handler(:cancel)
    check("General gives the game's list the keys on its first row, and cancel there gives them back to the tab row",
          [general, [tabs.active, scene.config_window.active]], [[false, true, 0], [true, false]])
    $checks = 0
    tabs.call_handler(:mod_settings)
    tell(tree, [])
    check("the Mods tab checks the mods' files once as it opens", $checks, 1)
    window = tree.last("window")
    hidden = Mod_Framework::UI::Engine::GameWindows::Hidden
    check("the Mods tab opens the framework's window exactly over the game's list, which hides and waits with the tab row",
          [tree.nodes[window][:props]["at"], tree.nodes[window][:props]["size"], hidden.hidden?(scene.config_window), scene.config_window.active, tabs.active],
          [[0, 168], [640, 312], true, false, false])
    check("the scene holds nothing that answers no Object method, as the game's scripts walk its windows with is_a?",
          scene.instance_variables.reject { |name| Object === scene.instance_variable_get(name) }, [])
    mods, rows = both_lists(tree)
    tell(tree, [[mods.node, "focus"]])
    check("the mods with options list on the left, the framework's own first, and the help names the mod under the cursor",
          [texts_of(mods).first, texts_of(mods).grep(/Level|Party/), scene.help_window.text],
          ["Mod Framework", ["Level Cap", "Party Sheet"], "The options of Mod Framework.\nConfirm to change them."])

    # The player reads the help of each row of Mod Framework, as the help pane wraps it.
    tell(tree, [[rows.node, "focus"]])
    shown = texts_of(rows)
    broken = (0...shown.size).map do |place|
      tell(tree, [[rows.node, "change", place]])
      scene.help_window.text.to_s.split(/\r?\n/)[0...-1].reject { |line| line =~ /[.:!?]\z/ }.map { |line| "#{shown[place]}: #{line}" }
    end
    check("the help of each row of Mod Framework breaks a line only after a sentence, so the help pane wraps the rest [rows, lines broken inside a sentence]",
          [shown.size > 1, broken.flatten], [true, []])
    tell(tree, [[mods.node, "focus"]])

    tell(tree, [[mods.node, "change", texts_of(mods).index("Level Cap")]])
    check("pointing at a mod shows its rows on the right at once, without their heading", texts_of(rows), ["Level Cap", "Write Now"])
    tell(tree, [[mods.node, "change", texts_of(mods).index("Party Sheet")]])
    check("pointing at another mod shows its rows at once and the help names it", [texts_of(rows), scene.help_window.text],
          [["Shown"], "The options of Party Sheet.\nConfirm to change them."])
    tell(tree, [[mods.node, "change", texts_of(mods).index("Level Cap")], [rows.node, "focus"]])
    check("the rows with the focus show the help of the row under the cursor in the game's help window alone, no help line under them, " \
          "without its line of Left and Right, as its value shows the arrows",
          [scene.help_window.text, rows.parent.help], ["The cap.", nil])

    tell(tree, [[rows.node, "submit", 1]])
    check("a button row presses the handler a mod set as the screen started", $written, [:write])
    # A mod that shows a row of its own once the window of the button rows refreshes, as Party
    # Sheet shows its Shown Theme.
    $shown_row = { :key => :mod_shown, :name => "     -> Shown Theme", :sub => false, :help => "Shown." }
    Window_ModConfig.class_eval do
      alias_method :shown_refresh, :refresh
      define_method(:refresh) do
        at = NWConst::Config::MOD_CONTENTS.index { |row| row[:key] == :mod_write }
        NWConst::Config::MOD_CONTENTS.insert(at + 1, $shown_row) unless NWConst::Config::MOD_CONTENTS.include?($shown_row)
        shown_refresh
      end
    end
    tell(tree, [[rows.node, "side", 0, 1]])
    check("a value changed refreshes the mod's window before the rows, so a row it adds shows at once",
          [Mod_Framework::Options.value(:mod_cap), texts_of(rows)], [0, ["Level Cap", "Write Now", "Shown Theme"]])
    $cap_name = "[Level Cap] Level Cap Now"
    scene.refresh_mod_config
    tell(tree, [])
    check("refresh_mod_config reads the rows anew", texts_of(rows).first, "Level Cap Now")

    # A world greys Party Sheet's row for its players through a UI.patch of the rows.
    eval("Mod_Framework::UI.patch(\"#mf_mod_options\") { |t| t.rows(\"#mf_mod_options_list\") { |rows| " \
         "rows.map { |row| row[:key] == :mod_sheet ? row.merge(:disabled => true) : row } } }", TOPLEVEL_BINDING, "Patch/World_Rules.rb", 1)
    tell(tree, [[mods.node, "change", texts_of(mods).index("Party Sheet")]])
    before = Mod_Framework::Options.value(:mod_sheet)
    tell(tree, [[rows.node, "side", 0, 1]])
    check("a row a patch greys shows greyed with its help, and a step buzzes and keeps its value",
          [rows.rows[0][:disabled], scene.help_window.text, $sounds.last, Mod_Framework::Options.value(:mod_sheet)], [true, "Shows the sheet.", :buzzer, before])
    tell(tree, [[window, "close"]])
    check("closing gives the tab row the keys back, the game's list shown and waiting under it",
          [tabs.active, scene.config_window.active, hidden.hidden?(scene.config_window)], [true, false, false])
  end
end

# Options > Mods closes with its options screen once the scene ended and disposed its windows,
# which raise on every call but disposed?: nothing fails and the screen's windows are left alone.
in_game_folder do
  tree = FakeTree.new
  boot_tree(options_dll(tree), :game => game_with(false)) do
    $game_system = Struct.new(:conf, :window_tone).new({}, Tone.new)
    $cap_name = "[Level Cap] Level Cap"
    add_rows
    frame
    scene = Scene_Config.new
    $scene_now = scene
    scene.start
    scene.settings_tabs.call_handler(:mod_settings)
    tell(tree, [])
    window = scene.config_window
    window.dispose
    [:openness, :activate, :visible=, :call_update_help].each { |name| window.define_singleton_method(name) { |*_args| raise RGSSError, "disposed window" } }
    ended = logged_lines { Mod_Framework::UI::Engine::Tree.scene_ended(scene) }
    check("Options > Mods closes with its ended scene without a failure", [ended.grep(/closed: scene/).size, ended.grep(/FAILED|failed/)], [1, []])
  end
end

# The translation's tabbed options: the Mods tab opens the window over the tab's list.
in_game_folder do
  tree = FakeTree.new
  boot_tree(options_dll(tree), :game => game_with(true)) do
    $game_system = Struct.new(:conf, :window_tone).new({}, Tone.new)
    $written = []
    $opened_tabs = []
    $cap_name = "[Level Cap] Level Cap"
    add_rows
    frame
    scene = Scene_Config.new
    $scene_now = scene
    scene.start
    scene.config_window.tab = "General"
    scene.on_config_tab_ok
    scene.config_window.tab = "Mods"
    scene.on_config_tab_ok
    frame
    window = tree.last("window")
    hidden = Mod_Framework::UI::Engine::GameWindows::Hidden
    check("the Mods tab opens the window over the tab's list, whose items clear and hide while the tabs stay",
          [tree.nodes[window][:props]["at"], tree.nodes[window][:props]["size"], $cleared, hidden.hidden?(scene.item_window), hidden.hidden?(scene.config_window)],
          [[0, 168], [640, 312], true, true, false])
  end
end

# The newest translation's tabbed options as its PluginFramework.rb makes them: the tabs over the
# window of a tab's rows, which the translation fills only as a tab is confirmed and empties on
# cancel, the cursor's moves telling the help as the game's windows do.
TRANSLATION = <<-RUBY
  class HelpStandIn
    attr_reader :text
    def set_text(text); @text = text; end
    def clear; @text = ""; end
  end
  class Window_BetterConfigTabs < Window_Selectable
    attr_reader :tabs
    def initialize(tabs); @tabs = tabs; super(0, 120, 640, 48); activate; select(0); end
    def item_max; @tabs.size; end
    def col_max; [item_max, 1].max; end
    def current_tab; @tabs[@index]; end
    def select(index); super; call_update_help; end
  end
  class Window_BetterConfigItems < Window_Selectable
    attr_reader :items
    def initialize; @items = []; super(0, 168, 640, 312); end
    def set_items(items); @items = items; select(0); end
    def clear_items; @items = []; deactivate; end
    def item_max; @items.size; end
    def update_help; @help_window.set_text(@items[@index][:help]) if @items[@index]; end
    def call_cancel_handler; clear_items; SceneManager.scene.config_window.activate; end
  end
  class Scene_Config
    attr_reader :config_window, :help_window, :item_window
    def start; create_config_window; end
    def create_config_window
      groups = []
      NWConst::Config::CONTENTS.each do |row|
        name = row[:group] || "General"
        (groups.find { |group| group[:name] == name } || (groups << { :name => name, :items => [] }).last)[:items] << row
      end
      @groups = groups
      @help_window = HelpStandIn.new
      @config_window = Window_BetterConfigTabs.new(@groups)
      @config_window.help_window = @help_window
      @item_window = Window_BetterConfigItems.new
      @item_window.help_window = @help_window
    end
    def on_config_tab_ok; @item_window.set_items(@groups[@config_window.index][:items]); @item_window.activate; end
  end
RUBY

# The translation's tabbed options before a tab is confirmed, as the older translation's one list
# shows its rows under the tab row: the tab under the cursor shows its rows and a short help, a
# framework's tab no rows, and coming back from a tab's rows shows them again.
in_game_folder do
  tree = FakeTree.new
  game = lambda do
    define_game_lists
    [:NWConst, :ModConfigRemake, :Scene_Config, :Window_ModConfig, :Window_BetterConfigTabs, :Window_BetterConfigItems, :HelpStandIn,
     :Window_HorzCommand, :Window_SettingsTabs].each { |name| Object.send(:remove_const, name) if Object.const_defined?(name) }
    Object.class_eval("module NWConst; module Config; CONTENTS = [{ :key => :bgm, :help => \"The music.\" }, { :key => :return }]; " \
                      "DATA = {}; DATA_TEXT = {}; DEFAULT = {}; end; end")
    Object.class_eval(TRANSLATION)
  end
  boot_tree(options_dll(tree), :game => game) do
    $game_system = Struct.new(:conf, :window_tone).new({}, Tone.new)
    frame
    scene = Scene_Config.new
    $scene_now = scene
    scene.start
    tabs = scene.config_window
    items = scene.item_window
    shown = lambda { [items.items.map { |row| row[:key] }, items.active, scene.help_window.text] }
    general = Mod_Framework::SettingsScreen::GENERAL[:help]
    check("Settings opens on General, whose rows show under the tabs with its short help, waiting [rows, they have the keys, help]",
          shown.call, [[:mf_autosave, :bgm, :return], false, general])
    tabs.select(tabs.tabs.index { |tab| tab[:name] == "Display" })
    check("the cursor on the Display tab shows no rows and its short help", shown.call, [[], false, Mod_Framework::SettingsScreen.help_of(:mf_display)])
    tell(tree, [])
    page = lambda do
      top = Mod_Framework::UI::Engine::Layer.tops.find { |each| !each.closed && each.id.to_s == "mf_display" }
      top && [top.root.engine.find(:mf_display_rows).list.rows.first[:text], top.root.engine.captures_now?, top.root.engine.inert?, tabs.active]
    end
    lit = page.call
    scene.on_config_tab_ok
    tell(tree, [])
    entered = page.call
    tell(tree, [[tree.last("window"), "cancel"]])
    back = page.call
    tabs.select(0)
    tell(tree, [])
    check("the lit Display tab shows its rows at once without the keys, confirm gives them the keys, cancel gives the tabs the keys back " \
          "with the rows still shown, and lighting General shows its rows in their place [first row, page has the keys, page inert, tabs have the keys]",
          [lit, entered, back, page.call, shown.call[0]],
          [["Display Mode", false, true, true], ["Display Mode", true, false, false], ["Display Mode", false, true, true], nil, [:mf_autosave, :bgm, :return]])
    tabs.select(0)
    tabs.deactivate
    scene.on_config_tab_ok
    items.call_cancel_handler
    check("back from General's rows, the tabs show its rows and its short help again", shown.call, [[:mf_autosave, :bgm, :return], false, general])
  end
end

# A mod made for Mod Config Remake asks Remake about the rows as it did: their groups, a row's name
# for a message, values, the key row a key is bound to, a help in the help window and a key held.
in_game_folder do
  tree = FakeTree.new
  dll = options_dll(tree)
  dll.answer("keys.names") { |codes| codes.map { |code| code.chr } }
  boot_tree(dll, :game => game_with(false)) do
    $game_system = Struct.new(:conf, :window_tone).new({ :mod_cap => 0 }, Tone.new)
    $cap_name = "[Level Cap] Level Cap"
    add_rows
    camp = { :key => :mod_camp_key, :name => "[Camp Notes] Open", :keybind => true, :value => lambda { 0x4A }, :help => "Opens the notes." }
    NWConst::Config::MOD_CONTENTS.insert(-2, camp)
    frame
    remake = ModConfigRemake
    row = lambda { |key| NWConst::Config::MOD_CONTENTS.find { |each| each[:key] == key } }
    groups = remake.groups.map { |mod, rows| [mod, rows.map { |each| each[:key] }] }
    check("the rows sort by mod as Remake sorted them, an indented row under the row above it",
          groups.select { |mod, _rows| ["Level Cap", "Party Sheet", "Camp Notes"].include?(mod) },
          [["Level Cap", [:mod_cap, :mod_write]], ["Party Sheet", [:mod_sheet]], ["Camp Notes", [:mod_camp_key]]])
    check("a row named for a message carries its mod in brackets, an indented row only its name",
          [remake.option_name(camp), remake.option_name(row.call(:mod_write))], ["Open (Camp Notes)", "Write Now"])
    check("a value reads from the save, its place among the row's values, and a key row's key from the mod",
          [remake.value_of(:mod_cap), remake.index_of(remake.values_of(row.call(:mod_cap)), 0), remake.entry_value(camp)], [0, 1, 0x4A])
    check("a key bound already names the row that has it, while that row asking about its own key finds none",
          [remake.key_owner(0x4A, nil)[:key], remake.key_owner(0x4A, camp)], [:mod_camp_key, nil])
    help = HelpStandIn.new
    remake.show_help(help, "One\r\nTwo\r\nThree\r\nFour\r\nFive")
    check("a help longer than the help window joins its last lines onto the window's last line", help.text, "One\nTwo\nThree\nFour Five")
    remake::Keys.down?(0x4A)
    $keys = { 0x4A => 1 }
    frame
    held = [remake::Keys.down?(0x4A), remake::Keys.down?(0x4C)]
    $keys = {}
    check("a key is named as the framework names it, and a key held reads as held", [remake::Keys.layout_name(0x4A), *held], ["J", true, false])
  end
end

# The tab Keybinds of the untranslated game's one list opens the Keybinds page over the list, on
# Layout, its help in the game's help window.
in_game_folder do
  tree = FakeTree.new
  boot_tree(options_dll(tree), :game => game_with(false)) do
    $game_system = Struct.new(:conf, :window_tone).new({}, Tone.new)
    frame
    scene = Scene_Config.new
    $scene_now = scene
    scene.start
    scene.settings_tabs.call_handler(:mf_hotkeys)
    tell(tree, [])
    window = tree.last("window")
    hidden = Mod_Framework::UI::Engine::GameWindows::Hidden
    check("the tab Keybinds opens the page exactly over the game's list, which hides and waits, on Layout, its help in the game's help window",
          [tree.nodes[window][:props]["at"], tree.nodes[window][:props]["size"], hidden.hidden?(scene.config_window), scene.config_window.active,
           scene.help_window.text.lines.first.to_s.strip],
          [[0, 168], [640, 312], true, false, Mod_Framework::UI::Engine::Controls.help])
  end
end

# The translation's tabbed options get the framework's entries as groups of their own after every
# other row, also after a plugin added a row once the game ran, so no entry lands in the
# translation's General or Extra; the tabs Keybinds and Display open their pages over the tab's
# list at its full size.
in_game_folder do
  tree = FakeTree.new
  boot_tree(options_dll(tree), :game => game_with(true)) do
    $game_system = Struct.new(:conf, :window_tone).new({}, Tone.new)
    $opened_tabs = []
    frame
    NWConst::Config::CONTENTS.insert(-3, { :key => :job_menu, :group => "Extra" })
    scene = Scene_Config.new
    $scene_now = scene
    opened = logged_lines { scene.start }
    rows = NWConst::Config::CONTENTS.map { |row| [row[:key], row[:group]] }
    check("opening logs the tabs as the translation shows them, its own groups too", opened.grep(/Settings shows/).map { |line| line[/Settings shows .*/] },
          ["Settings shows General, Extra, Display, Keybinds, Mods"])
    scene.config_window.tab = "Keybinds"
    scene.on_config_tab_ok
    frame
    window = tree.last("window")
    check("the entries follow every row as the groups Display, Keybinds and Mods, and the tab Keybinds opens the page over the tab's list " \
          "at its full size, the tabs staying",
          [rows, tree.nodes[window][:props]["at"], tree.nodes[window][:props]["size"], Mod_Framework::UI::Engine::GameWindows::Hidden.hidden?(scene.item_window), $opened_tabs],
          [[[:mf_autosave, nil], [:bgm, nil], [:job_menu, "Extra"], [:mf_display, "Display"], [:mf_hotkeys, "Keybinds"], [:mod_settings, "Mods"], [:return, nil]],
           [0, 168], [640, 312], true, []])
    tell(tree, [[window, "close"]])
    scene.config_window.tab = "Display"
    scene.on_config_tab_ok
    frame
    check("the tab Display opens its page over the tab's list", Mod_Framework::UI::Engine::Layer.tops.last.root.engine.id, :mf_display)
  end
end

# The game's one list as the older translation's Window_Config draws it: rows 30 high, the cursor
# box from 40 for 320, each name 20 into the box and its value at 380.
GAME_ROWS = <<-RUBY
  class Window_ConfigStandIn < Window_Selectable
    def initialize(*args); super; create_contents; end
    def item_max; NWConst::Config::CONTENTS.size; end
    def item_height; 30; end
    def item_rect(index); Rect.new(40, index * 30, 320, 30); end
    def draw_item(index)
      rect = item_rect(index)
      draw_text(rect.x + 20, rect.y, 200, 30, NWConst::Config::CONTENTS[index][:key].to_s)
      draw_text(380, rect.y, 200, 30, "On")
    end
  end
  class Scene_Config
    def create_config_window
      @help_window = HelpStandIn.new
      @config_window = Window_ConfigStandIn.new(0, 120, 640, 360)
      @config_window.help_window = @help_window
      @config_window.activate
    end
  end
RUBY

# The Display tab of the untranslated game's one list: the framework's display rows in their
# decided order, Theme after the window's rows in place of the game's Window Color, and the game's
# Button Explanation last, both of which leave the game's own rows; the rows draw as the game's
# list draws its rows; Button Explanation steps the save's value, and Theme opens the Theme window
# over the tab.
in_game_folder do
  tree = FakeTree.new
  moved = lambda do
    config = NWConst::Config
    config::CONTENTS.insert(0, { :key => :window_tone, :name => "Window Color", :sub => false, :help => "Change the Window Color" },
                            { :key => :key_text, :name => "Button Explanation", :sub => true, :help => "Change display of button help." })
    config::DATA[:key_text] = [:gamepad, :keyboard]
    config::DATA_TEXT[:key_text] = { :gamepad => { :name => "Gamepad", :help => "" }, :keyboard => { :name => "Keyboard", :help => "" } }
    config::DEFAULT[:key_text] = :gamepad
    Object.class_eval(GAME_ROWS)
  end
  boot_tree(options_dll(tree), :game => game_with(false), :plugins => moved) do
    $game_system = Struct.new(:conf, :window_tone).new({ :key_text => :gamepad }, Tone.new)
    frame
    scene = Scene_Config.new
    $scene_now = scene
    scene.start
    scene.settings_tabs.call_handler(:mf_display)
    tell(tree, [])
    rows = Mod_Framework::UI::Engine::Layer.tops.last.root.engine.find(:mf_display_rows).list
    texts = rows.rows.map { |row| row[:text] }
    check("the Display tab shows the window's rows, Theme, the interface's rows with Game Screens alone deciding the look, then Button Explanation, " \
          "and the game's rows hold neither Window Color nor Button Explanation",
          [texts, NWConst::Config::CONTENTS.map { |row| row[:key] }],
          [["Display Mode", "Resolution", "UI Size", "Theme", "Game Screens", "Interface Positions", "Notice Corner", "Animations", "Button Explanation"],
           [:mf_autosave, :bgm, :return]])
    drawn = lambda do |width|
      tree.rects[rows.node] = [12, 180, width, 270]
      rows.placed([12, 180, width, 270])
      frame
      Graphics.update
      sheet = rows.inner_surface
      left = rows.rect.x - sheet.x
      top = rows.rect.y - sheet.y
      [sheet, sheet.bitmap.texts.map { |x, y, text| [x - left, y - top, text] }.sort_by { |x, y, _text| [y, x] }, left, top]
    end
    sheet, shown, left, top = drawn.call(616)
    plate = sheet.bitmap.fills.map { |x, y, width, height| [x - left, y - top, width, height] }.find { |_x, y, _width, height| y == 0 && height == 30 }
    check("the Display tab's rows draw as the game's list draws its rows: 30 high, each name at 60 and its value at 380, a row with list: true " \
          "with its down mark and no arrows, the cursor's plate over the box from 40 for 320 [row height, texts of the first two rows, plate]",
          [rows.line_height, shown.select { |_x, y, _text| y < 60 }, plate],
          [30, [[60, 0, "Display Mode"], [380, 0, "Window ▾"], [60, 30, "Resolution"], [380, 30, "640x480 ▾"]], [40, 0, 320, 30]])
    explanation = 30 * texts.index("Button Explanation")
    arrows = shown.select { |_x, y, _text| y == explanation }
    room = Mod_Framework::UI::Engine::List::VALUE_GAP + 12
    check("a row Left and Right step shows its value at 380 between the list's arrows, as every such row does at all times, not only under the cursor",
          arrows, [[60, explanation, "Button Explanation"], [380 - room, explanation, "<"], [380, explanation, "Gamepad"], [380 + 7 * 12 + Mod_Framework::UI::Engine::List::VALUE_GAP, explanation, ">"]])
    check("in a list narrower than the game's, as the rows of a mod on the Mods tab, the values keep their share of the row",
          drawn.call(412)[1].select { |_x, y, _text| y < 60 }.map { |x, _y, _text| x }, [60, 254, 60, 254])
    tell(tree, [[rows.node, "side", texts.index("Button Explanation"), 1]])
    check("Button Explanation steps the save's value", $game_system.conf[:key_text], :keyboard)
    drawn.call(616)
    $mouse_at = [12 + 380 + 7 * 12 + Mod_Framework::UI::Engine::List::VALUE_GAP + 4, 180 + explanation + 5]
    $mouse_buttons = 16
    tell(tree, [[rows.node, "submit", texts.index("Button Explanation")]])
    $mouse_buttons = 0
    check("a click on the right arrow of Button Explanation steps its value on, as Right does", $game_system.conf[:key_text], :gamepad)
    # The Theme window itself is theme_window_test's; a window of its id stands in for it here.
    stand_in = Class.new(Mod_Framework::UI::Component) { def render; window("Theme", id: :mf_theme) { text "Colors" }; end }
    Mod_Framework::ThemeWindow.define_singleton_method(:open) { |&closed| Mod_Framework::UI.open(stand_in, {}, &closed) }
    display = Mod_Framework::UI::Engine::Layer.tops.find { |top| !top.closed && top.id.to_s == "mf_display" }.root.engine
    tell(tree, [[rows.node, "submit", texts.index("Theme")]])
    theme = tree.last("window")
    check("Theme opens the Theme window in place of the Display tab, which stays open hidden, without the game's Window Color box [the tab open, shown, the sound]",
          [display.open?, tree.nodes[display.node][:props]["visible"], $sounds.last], [true, false, :ok])
    tell(tree, [[theme, "close"]])
    check("closing the Theme window shows the Display tab again", tree.nodes[display.node][:props]["visible"], true)
  end
end

in_game_folder do
  boot_tree(tree_dll(FakeTree.new), :dll => false, :game => game_with(false)) do
    frame
    check("without the DLL neither the row Mods nor the row Keybinds is in the game's options", NWConst::Config::CONTENTS.map { |row| row[:key] }, [:mf_autosave, :bgm, :return])
  end
end
