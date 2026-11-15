#----------------------------------------------------------------
#  layer_tab_hotkey_test.rb
#
#  Changelog:
#      Paulinchen  2026-11-15: Created
#
#----------------------------------------------------------------

# Covers hotkey :action, tab: of the UI layer in a booted game against FakeTree: a tab hotkey opens
# the component on its tab, turns to that tab while open, closes while that tab shows, and refuses a
# tab the component does not show, logged.

require_relative "layer_support"

TAB_HOTKEYS = <<-RUBY
  module Camp_Tabs
    UI = Mod_Framework::UI

    Mod_Framework::Hotkeys.define(:camp_tabs_players, :key => "O", :name => "[Camp Tabs] Players Page")
    Mod_Framework::Hotkeys.define(:camp_tabs_quests, :key => "U", :name => "[Camp Tabs] Quests Page")
    Mod_Framework::Hotkeys.define(:camp_tabs_secret, :key => "V", :name => "[Camp Tabs] Secret Page")

    class Pages < UI::Component
      state :page, :players
      state :secret, false

      def render
        window "Pages", id: :camp_pages do
          tabs bind: :page, arrows: true, id: :camp_tabs_bar do
            tab "Players", id: :players do
              text "Ana and Mia."
            end
            tab "Quests", id: :quests do
              text "Go to the harpy village."
            end
            tab "Secret", id: :secret, visible: secret do
              text "Hidden."
            end
          end
        end
      end

      hotkey :camp_tabs_players, tab: :players
      hotkey :camp_tabs_quests, tab: :quests
      hotkey :camp_tabs_secret, tab: :secret
    end

    def self.open?
      UI::Engine::Layer.tops.any? { |top| !top.closed && top.mount.component.is_a?(Pages) }
    end

    def self.page
      top = UI::Engine::Layer.tops.find { |each| !each.closed && each.mount.component.is_a?(Pages) }
      top ? UI::Engine::Layer.shown_tab(top.mount.component) : nil
    end
  end
RUBY

# Windows' codes of the hotkeys' keys.
KEY_O = 0x4F
KEY_U = 0x55
KEY_V = 0x56

# Holds a key for a frame so the hotkey fires, then lets it go, each with a Graphics.update so the
# render that the press caused takes.
#
# @param code [Integer] Windows' code of the key.
def press_hotkey(code)
  $keys = { code => 3 }
  frame
  Graphics.update
  $keys = {}
  frame
  Graphics.update
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree)) do
    load_mod("Patch/Camp_Tabs.rb", TAB_HOTKEYS)
    frame

    # Players opens the window on the Players tab.
    press_hotkey(KEY_O)
    check("the Players hotkey opens the window on its Players tab", [Camp_Tabs.open?, Camp_Tabs.page], [true, :players])

    # Quests turns the open window to the Quests tab.
    press_hotkey(KEY_U)
    check("the Quests hotkey turns the open window to its Quests tab", [Camp_Tabs.open?, Camp_Tabs.page], [true, :quests])

    # Quests again, while Quests shows, closes the window.
    press_hotkey(KEY_U)
    check("the Quests hotkey closes the window while its Quests tab shows", Camp_Tabs.open?, false)

    # Players opens it again, on Players.
    press_hotkey(KEY_O)
    check("the Players hotkey opens it again on Players", [Camp_Tabs.open?, Camp_Tabs.page], [true, :players])

    # Secret, a tab the window does not show, is refused: it stays open on Players, logged.
    refused = logged_lines { press_hotkey(KEY_V) }
    check("a tab the window does not show refuses the press, logged, nothing turns",
          [Camp_Tabs.open?, Camp_Tabs.page, refused.grep(/did not reach Camp_Tabs::Pages on its secret tab: its secret tab is not there/).size], [true, :players, 1])
  end
end
