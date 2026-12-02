#----------------------------------------------------------------
#  autosave_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-02: Created
#
#----------------------------------------------------------------

# Covers autosave.rbx in a booted game: the Autosave row sits among the game's own rows before
# Defaults and Return, 5 minutes by default; opening the menu from the map autosaves only once that
# time passed since a save loaded or the last autosave, a battle won still autosaves and counts,
# Every Menu autosaves at each opening as the game does, and Off never on opening the menu.

require_relative "tree_support"

# The game's Config, its settings, its autosave and the map's opening of the menu, which autosaves
# first; $now stands for the clock.
GAME = <<-RUBY
  module NWConst
    module Config
      CONTENTS = [{ :key => :bgm, :sub => true }, { :key => :default }, { :key => :return }]
      DATA = { :bgm => [70] }
      DATA_TEXT = { :bgm => { 70 => { :name => "70" } } }
      DEFAULT = { :bgm => 70 }
    end
  end
  class Game_System
    def initialize; @data_config = NWConst::Config::DEFAULT.dup; end
    def conf; @data_config; end
  end
  module DataManager
    def self.create_game_objects; $game_system = Game_System.new; end
    def self.extract_save_contents(_contents); end
    def self.auto_save_game; auto_save_game_without_rescue("01"); true; end
    def self.auto_save_game_without_rescue(_index); $autosaves += 1; true; end
  end
  class Scene_Map
    def call_menu; DataManager.auto_save_game; $menus += 1; end
  end
RUBY

in_game_folder do
  game = lambda do
    [:NWConst, :Game_System, :DataManager, :Scene_Map].each { |name| Object.send(:remove_const, name) if Object.const_defined?(name) }
    Object.class_eval(GAME)
  end
  $now = Time.at(0)
  $autosaves = 0
  $menus = 0
  boot_tree(tree_dll(FakeTree.new), :game => game) do
    Time.define_singleton_method(:now) { $now }
    config = NWConst::Config
    check("the Autosave row sits among the game's own rows before Defaults and Return, Off, 5 Minutes, 10 Minutes and Every Menu, 5 minutes by default",
          [config::CONTENTS.map { |row| row[:key] }, config::DATA[:mf_autosave].map { |value| config::DATA_TEXT[:mf_autosave][value][:name] }, config::DEFAULT[:mf_autosave]],
          [[:bgm, :mf_autosave, :default, :return], ["Off", "5 Minutes", "10 Minutes", "Every Menu"], 5])

    DataManager.create_game_objects
    DataManager.extract_save_contents({})
    map = Scene_Map.new
    map.call_menu
    $now += 4 * 60
    map.call_menu
    before = $autosaves
    $now += 60
    map.call_menu
    check("opening the menu within 5 minutes of the load skips the autosave, once 5 minutes passed it autosaves, the menu opening each time",
          [before, $autosaves, $menus], [0, 1, 3])

    $now += 3 * 60
    DataManager.auto_save_game
    $now += 3 * 60
    map.call_menu
    check("a battle won autosaves as the game does and counts, so the menu 3 minutes after it skips", $autosaves, 2)

    $game_system.conf[:mf_autosave] = :every_menu
    2.times { map.call_menu }
    every = $autosaves
    $game_system.conf[:mf_autosave] = :off
    $now += 60 * 60
    map.call_menu
    check("Every Menu autosaves at each opening, Off never on opening the menu", [every, $autosaves], [4, 4])
  end
end
