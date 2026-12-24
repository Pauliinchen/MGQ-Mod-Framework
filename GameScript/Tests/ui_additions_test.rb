#----------------------------------------------------------------
#  ui_additions_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Checked that Speech Bubbles is a row of UI Additions, keeps an earlier pick and follows the group's switch
#      Paulinchen  2026-12-21: Created
#
#----------------------------------------------------------------

# Covers UI Additions as a player meets it: its entry in Settings > Mods with the UI Additions and
# Equip Command rows, the Equipment Window the framework loads from its own folder, and the menu's
# Equip, which opens the window while both rows say so and the game's screen otherwise; and the
# Speech Bubbles row in the same entry, with the pick a player made before it stood there.

require_relative "game_lists_support"
require_relative "layer_support"
require_relative "equip_support"
require_relative "speech_support"

# Defines the game's options screen, and the menu scenes the Equipment Window replaces, before the
# framework loads it from its folder.
MENU_SCENES = lambda do
  define_game_lists
  Object.class_eval("module NWConst; module Config; CONTENTS = [{ :key => :return }]; DATA = {}; DATA_TEXT = {}; DEFAULT = {}; MOD_CONTENTS = [{ :key => :return }]; end; end")
  [:Scene_MenuBase, :Scene_Equip].each { |name| Object.send(:remove_const, name) if Object.const_defined?(name) }
  Object.class_eval <<-RUBY
    class Scene_Base; end
    class Scene_MenuBase < Scene_Base
      def start; end
      def return_scene; end
    end
    class Scene_Equip < Scene_MenuBase; end
  RUBY
  FileUtils.mkdir_p("#{STANDALONE}/Additions")
  FileUtils.cp(File.expand_path("../Mod_Framework/Additions/Equipment_Window.rbx", __dir__), "#{STANDALONE}/Additions")
end

# Finds a row of Settings > Mods by its key.
#
# @param key [Symbol] The key.
# @return [Hash, nil] The row.
def additions_row(key)
  Mod_Framework::ModOptions.rows.find { |row| row[:key] == key }
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => MENU_SCENES) do
    ui = Mod_Framework::UI
    additions = Mod_Framework::Additions
    options = Mod_Framework::Options
    equip_party
    frame
    switch = additions_row(additions::OPTION)
    command = additions_row(additions::EQUIP_OPTION)
    check("Settings > Mods holds the rows of UI Additions, On and Equipment Window at first, and the framework loaded the Equipment Window from its folder",
          [[switch, command].map { |row| [row[:name], options.value_text(row)] }, defined?(Equipment_Window::EquipWindow) ? true : false],
          [[["[UI Additions] UI Additions", "On"], ["[UI Additions] Equip Command", "Equipment Window"]], true])

    # The menu's Equip opens the stand-in scene, which opens the window on the menu's character.
    equip = lambda do
      SceneManager.call(Scene_Equip)
      $scene_now.start
      frame
      $scene_now.is_a?(Scene_Equip) ? :game_screen : ui::Engine::Layer.tops.last
    end
    window = equip.call
    key = tree.nodes[window.root.engine.node][:props]["layout_id"]
    check("the menu's Equip opens the Equipment Window, its place kept under UI Additions",
          [window.id, key], ["ew_equipment_window", "UI_Additions/ew_equipment_window"])
    window.handle.close
    frame

    $logged = []
    options.step(switch, 1)
    off = [options.value_text(switch), equip.call]
    options.step(switch, 1)
    options.step(command, 1)
    game_screen = [options.value_text(command), equip.call]
    options.step(command, 1)
    frame
    check("with UI Additions Off, or Equip Command on Game's Screen, Equip opens the game's screen; each pick is kept and logged",
          [off, game_screen, Mod_Framework::Settings.setting(additions::SETTING), $logged.grep(/\Aui additions: /)],
          [["Off", :game_screen], ["Game's Screen", :game_screen], "1",
           ["ui additions: off", "ui additions: on", "ui additions: Equip opens the game's screen", "ui additions: Equip opens the Equipment Window"]])
    check("with both rows back on, Equip opens the Equipment Window again", equip.call.id, "ew_equipment_window")
  end
end

# A player who had Speech Bubbles on before the row stood under UI Additions.
in_game_folder do
  fake = tree_dll(FakeTree.new)
  boot_tree(fake, :game => SPEECH_MAP) do
    additions = Mod_Framework::Additions
    speech = Mod_Framework::Speech
    options = Mod_Framework::Options
    $data_actors, $data_mapinfos = [nil], {}
    handed = 0
    fake.answer(speech::ACTORS_TOPIC) { |_actors| handed += 1 }
    Mod_Framework::Settings.store(additions::SETTING, 0)
    Mod_Framework::Settings.store("ui_speech_bubbles", 1)
    speech.instance_variable_set(:@on, nil)
    row = additions_row(speech::OPTION)
    speech.hand_over
    off = [options.value_text(row), speech.on?, handed]
    options.step(additions_row(additions::OPTION), 1)
    Scene_Map.new([]).start
    check("Speech Bubbles is a row of UI Additions that keeps the player's pick, shows none while UI Additions is Off, and is ready on the map " \
          "once it is On again [name, tab; the row, bubbles on, times C# got the actors: Off, On]",
          [[row[:name], row[:tab]], off, [options.value_text(row), speech.on?, handed]],
          [["[UI Additions] Speech Bubbles", nil], ["On", false, 0], ["On", true, 1]])
    options.step(row, 1)
    check("turned Off it stays Off with UI Additions On", [options.value_text(row), speech.on?, Mod_Framework::Settings.setting("ui_speech_bubbles")], ["Off", false, "0"])
  end
end
