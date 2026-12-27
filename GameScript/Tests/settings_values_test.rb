#----------------------------------------------------------------
#  settings_values_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Read the player's own window color, which a look no longer changes
#      Paulinchen  2026-12-21: Listed UI Additions before the remembered mods at the title
#      Paulinchen  2026-12-02: Checked that a kept setting the game has no row or value for stays out of the game and in the ini
#                            - Checked that the Mods tab lists the remembered mods at the title in the order they load
#                            - Covered the remembered rows a mod inserts into Options > Mods by hand as it loads
#                            - Covered the remembered rows of a mod at the title and a rule of one playthrough
#                            - Created
#
#----------------------------------------------------------------

# Covers settings_values.rbx in a booted game: a game setting changed on Settings, at the title or
# in a game, counts in every save loaded after and in a new game, while a setting never changed
# keeps each save's own value; the windows take their color from the kept values. A kept setting
# the installed game has no row for, or whose value its row no longer offers, stays out of the game
# and in the framework's settings. The rows of a
# mod that loads only on entering a game show at the title as remembered: a pick for a row the save
# keeps counts in the save loaded next, a pick for a row the mod keeps itself waits in the settings
# and goes to the row as the mod adds it again, and a rule of one playthrough is greyed out there.
# A row a mod inserts into Options > Mods by hand as it loads is remembered as its mod's too. The
# Mods tab lists the remembered mods in the order they load, as the Mod List shows them.

require_relative "tree_support"

# The game's Config as far as the copy meets it: its DEFAULT table, the settings each Game_System
# keeps, the making and loading of the game's objects, and the Config screen with its tone refresh.
GAME = <<-RUBY
  module NWConst
    module Config
      CONTENTS = [{ :key => :volume_bgm, :sub => true }, { :key => :key_text, :sub => true }, { :key => :return }]
      DATA = { :volume_bgm => [50, 70, 90], :key_text => [:gamepad, :keyboard] }
      DATA_TEXT = {}
      DEFAULT = { :tone_r => 0, :volume_bgm => 70, :key_text => :gamepad }
    end
  end
  class Game_System
    attr_accessor :window_tone
    def initialize; init_config; end
    def init_config; @data_config = NWConst::Config::DEFAULT.dup; end
    def conf; @data_config; end
  end
  module DataManager
    def self.create_game_objects; $game_system = Game_System.new; end
    def self.extract_save_contents(contents); $game_system = contents[:system]; end
  end
  class Scene_Config < Scene_Base
    def start; end
    def tone_refresh; $game_system.window_tone = [$game_system.conf[:tone_r], 0, 0]; end
  end
RUBY

# Makes a save whose settings differ from the defaults.
#
# @param values [Hash] The save's settings.
# @return [Hash] The save's contents.
def save_with(values)
  system = Game_System.new
  system.conf.update(values)
  { :system => system }
end

# Opens Settings, changes settings on it and closes it.
#
# @param values [Hash] The settings the player changes.
def change_in_settings(values)
  scene = Scene_Config.new
  scene.start
  $game_system.conf.update(values)
  scene.terminate
end

in_game_folder do
  game = lambda do
    [:NWConst, :Game_System, :DataManager, :Scene_Config].each { |name| Object.send(:remove_const, name) if Object.const_defined?(name) }
    Object.class_eval("class Scene_Base; def terminate; end; end")
  end
  plugins = lambda { Object.class_eval(GAME) }
  boot_tree(tree_dll(FakeTree.new), :game => game, :plugins => plugins) do
    DataManager.create_game_objects
    change_in_settings(:volume_bgm => 50)
    DataManager.extract_save_contents(save_with(:volume_bgm => 90, :key_text => :keyboard))
    check("a setting changed at the title counts in a save loaded after, and one never changed keeps the save's own",
          $game_system.conf.values_at(:volume_bgm, :key_text), [50, :keyboard])

    change_in_settings(:tone_r => -20)
    DataManager.extract_save_contents(save_with(:volume_bgm => 70, :tone_r => 30))
    check("a setting changed in one game counts in another save too, whose windows take their color from it",
          [$game_system.conf.values_at(:volume_bgm, :tone_r), Mod_Framework::UI::Engine::ThemeTone.own_tone], [[50, -20], [-20, 0, 0]])

    DataManager.create_game_objects
    check("a new game starts with the kept settings", $game_system.conf.values_at(:volume_bgm, :tone_r, :key_text), [50, -20, :gamepad])
    frame
    check("the copy lies in the framework's settings, one line per key changed",
          $files[Mod_Framework::Settings::FILE].select { |key, _value| key.start_with?("game_setting.") }, { "game_setting.volume_bgm" => "i:50", "game_setting.tone_r" => "i:-20" })

    Mod_Framework::SettingsValues.keep(:other_translation_row => 1, :key_text => :touch)
    DataManager.extract_save_contents(save_with(:key_text => :keyboard))
    frame
    check("a kept setting of a row this game lacks, or of a value its row no longer offers, stays out of the game and in the "           "framework's settings, the others counting [in the save, the save's settings, settings kept, log]",
          [$game_system.conf.key?(:other_translation_row), $game_system.conf.values_at(:key_text, :volume_bgm, :tone_r),
           Mod_Framework::SettingsValues.copy.values_at(:other_translation_row, :key_text), $logged.grep(/left out/).last.to_s[/left out .*/]],
          [false, [:keyboard, 50, -20], [1, :touch],
           "left out other_translation_row=1, key_text=:touch, which this game has no setting or value for; the framework keeps them"])
  end
end

# A Regular mod's rows: a row the save keeps, a row the mod keeps itself and a rule of one
# playthrough.
CAMP_NOTES = <<-RUBY
  $camp_look = "Plain"
  Mod_Framework::Options.add(:camp_size, "[Camp Notes] Size", "How large the notes are.", { 1 => "Small", 2 => ["Large", "Twice as large."] }, 1)
  Mod_Framework::Options.keep(:camp_look, "[Camp Notes] Look", "How the notes look.", lambda { ["Plain", "Fancy"] }, lambda { $camp_look },
                              lambda { |value| $camp_look = value })
  Mod_Framework::Options.add(:camp_rule, "[Camp Notes] Hard Camps", "Camps cost gold.", { 0 => "Off", 1 => "On" }, 0, :rule => true)
RUBY

# A Regular mod made for the Mod Config Menu, which inserts its row into Options > Mods by hand.
PARTY_SHEET = <<-RUBY
  NWConst::Config::DATA[:party_theme] = [0, 1]
  NWConst::Config::DATA_TEXT[:party_theme] = { 0 => { :name => "Dynamic", :help => "" }, 1 => { :name => "Static", :help => "" } }
  NWConst::Config::DEFAULT[:party_theme] = 0
  NWConst::Config::MOD_CONTENTS.insert(-2, { :key => :party_theme, :name => "[Party Sheet] Theme", :sub => true, :help => "The colours." })
RUBY

# Finds a row of Options > Mods by its key.
#
# @param key [Symbol] The key.
# @return [Hash, nil] The row.
def mods_row(key)
  Mod_Framework::ModOptions.rows.find { |row| row[:key] == key }
end

in_game_folder do
  game = lambda do
    [:NWConst, :Game_System, :DataManager, :Scene_Config].each { |name| Object.send(:remove_const, name) if Object.const_defined?(name) }
    Object.class_eval("class Scene_Base; def terminate; end; end")
  end
  plugins = lambda { Object.class_eval(GAME) }
  dll = tree_dll(FakeTree.new)
  dll.answer("mods.state") do |_request|
    { "mods" => [{ "name" => "Party_Sheet", "title" => "Party Sheet", "tag" => "Regular", "on" => true },
                 { "name" => "Camp_Notes", "title" => "Camp Notes", "tag" => "Regular", "on" => true }] }
  end
  dll.answer("options.groups") { |names| grouped_names(names) }
  boot_tree(dll, :game => game, :plugins => plugins) do
    DataManager.create_game_objects
    eval(CAMP_NOTES, TOPLEVEL_BINDING, "Patch/Camp_Notes.rb", 1)
    File.write("Patch/Party_Sheet.rb", PARTY_SHEET)
    Mod_Framework::Mods::Loader.evaluate_all(["Patch/Party_Sheet.rb"], "Party_Sheet")
    Mod_Framework::SettingsValues.remember_rows(["Camp_Notes", "Party_Sheet"])
    NWConst::Config::MOD_CONTENTS.reject! { |row| row[:key].to_s =~ /\A(camp|party)_/ }
    check("at the title a row a mod inserted by hand as it loaded shows as remembered, under its mod",
          [mods_row(:party_theme) && mods_row(:party_theme)[:mod], mods_row(:party_theme) && Mod_Framework::Options.value_text(mods_row(:party_theme))],
          ["Party_Sheet", "Dynamic"])
    check("at the title the Mods tab lists UI Additions, then the remembered mods in the order they load, Party Sheet moved before Camp Notes in the Mod List",
          Mod_Framework::ModOptions.mods - ["Mod Framework"], ["UI Additions", "Party Sheet", "Camp Notes"])

    size, look, rule = [:camp_size, :camp_look, :camp_rule].map { |key| mods_row(key) }
    options = Mod_Framework::Options
    check("at the title a mod that did not run shows its rows as last seen, a rule greyed out and marked as set in a game",
          [[size, look, rule].map { |row| options.value_text(row) }, options.enabled?(rule), options.help_text(rule)],
          [["Small", "Plain", "Off"], false, "Camps cost gold.\r\nYou can change this only in a game."])

    options.step(size, 1)
    options.step(look, 1)
    check("picks at the title show at once, with the value's own help", [options.value_text(size), options.help_text(size), options.value_text(look), $camp_look],
          ["Large", "How large the notes are.\r\nTwice as large.", "Fancy", "Plain"])

    DataManager.extract_save_contents(save_with({}))
    eval(CAMP_NOTES, TOPLEVEL_BINDING, "Patch/Camp_Notes.rb", 1)
    frame
    check("as the save loads and the mod adds its rows, the save takes the size kept for every save and the mod the look picked at the title, once",
          [$game_system.conf[:camp_size], $camp_look, $files[Mod_Framework::Settings::FILE].keys.grep(/pending/)], [2, "Fancy", []])

    change_in_settings(:camp_rule => 1)
    DataManager.extract_save_contents(save_with(:camp_rule => 0))
    check("a rule of one playthrough changed in a game stays that save's own", $game_system.conf[:camp_rule], 0)
  end
end
