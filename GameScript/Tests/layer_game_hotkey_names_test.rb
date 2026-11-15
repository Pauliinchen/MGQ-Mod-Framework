#----------------------------------------------------------------
#  layer_game_hotkey_names_test.rb
#
#  Changelog:
#      Paulinchen  2026-11-15: Checked that in Classic a Game Hotkey that follows its button is named as the game's Button Explanation names it
#                            - Checked that at the title the key help names the keyboard's keys
#                            - Checked that Show Only Favorites moved to 8 opens a select's menu by 8 and closes it by 8, not D
#                            - Created
#
#----------------------------------------------------------------

# Covers a framework screen that mirrors the game's own uses through Game Hotkeys in a booted game
# against FakeTree: on_button: and button_help: keyed by a Game Hotkey route the press and name the
# key, a key_help { hotkey: } names a Game Hotkey, page_hotkeys: is told to C#, and a select's
# button: takes a Game Hotkey, whose bound key closes its open menu while D no longer does. The
# bound-key press inside the window is covered in C# (TreeKeysTests).

require_relative "layer_support"

GEAR = <<-RUBY
  module Camp_Gear
    UI = Mod_Framework::UI

    class GearWindow < UI::Component
      state(:did) { [] }

      def render
        window "Gear", id: :camp_gear do
          paper id: :gear, on_page: ->(step) { self.did = did + [step] },
                page_hotkeys: [:game_equip_previous_character, :game_equip_next_character],
                on_button: { game_every_screen_show_only_favorites: -> { self.did = did + [:filter]; part(:gear_filter).open_menu } },
                button_help: { game_every_screen_show_only_favorites: "Filter" } do
            button "Sword", id: :sword, on_click: -> {}
            select placeholder: "Filter", id: :gear_filter, multi: true, button: :game_every_screen_show_only_favorites do
              select_item "Usable", value: :usable
            end
          end
          key_help entries: [{ hotkey: :game_every_screen_favorite, text: "Favorite" }]
        end
      end
    end
  end
RUBY

# The game's Vocab with its Button Explanation on Gamepad, its default: the buttons are the pad's
# numbers.
module Vocab
  def self.key_y; "3"; end
  def self.key_z; "4"; end
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree)) do
    ui = Mod_Framework::UI
    props = lambda { |node| tree.nodes[node][:props] }
    load_mod("Patch/Camp_Gear.rb", GEAR)
    frame

    ui.open(Camp_Gear::GearWindow)
    frame
    Graphics.update
    paper = nodes_of(tree, "box").last
    component = ui::Engine::Layer.tops.last.mount.component

    # The paper names Show Only Favorites' button (Z) as its extra button, maps the hotkey to it,
    # and carries the Equip paging hotkeys for its page step.
    check("the paper tells C# the button, its game hotkey and the page hotkeys",
          props.call(paper).values_at("extra_buttons", "button_hotkeys", "page_hotkeys"),
          [["Z"], { "Z" => "game_every_screen_show_only_favorites" }, ["game_equip_previous_character", "game_equip_next_character"]])

    # A press of the button C# tells by its name reaches the on_button handler keyed by the hotkey.
    tell(tree, [[paper, "button", "Z"]])
    check("the button C# tells reaches the on_button handler keyed by the Game Hotkey", component.did, [:filter])

    # The key help names Show Only Favorites (button_help) and Favorite (key_help) as the game's own
    # key help names their buttons: in Classic with Button Explanation on Gamepad, the pad's numbers.
    engine = ui::Engine::Layer.tops.last.root.engine
    help = engine.children.last
    tree.post("states", engine.find(:sword).node => ui::Engine::Tree::FOCUSED)
    frame
    Graphics.update
    following = help.line
    check("the key help names a Game Hotkey by its button's name in the game while it follows its input", following,
          "3: Favorite  4: Filter")

    # Bound, each names its key, and a press of the button still reaches the handler (following a pad).
    Mod_Framework::Hotkeys.bind(:game_every_screen_show_only_favorites, 0x38)
    Mod_Framework::Hotkeys.bind(:game_every_screen_favorite, 0x39)
    frame
    Graphics.update
    check("the key help names a bound Game Hotkey by its key", help.line, "9: Favorite  8: Filter")

    # Moved to 8: 8 opens the Filter (C# tells the paper's button), D on its open menu closes
    # nothing, and 8 pressed again closes it.
    filter = engine.find(:gear_filter)
    $keys = { 0x38 => 3 }
    tell(tree, [[paper, "button", "Z"]])
    $keys = nil
    frame
    menu_list = filter.instance_variable_get(:@menu).list
    tree.post("states", menu_list.node => ui::Engine::Tree::FOCUSED)
    frame
    opened = filter.menu_open?
    $keys = { 0x44 => 3 }
    frame([:Z])
    $keys = nil
    frame
    after_d = filter.menu_open?
    $keys = { 0x38 => 3 }
    frame
    $keys = nil
    frame
    check("moved to 8, 8 opens the select's menu, D leaves it open and 8 closes it, logged",
          [opened, after_d, filter.menu_open?, $logged.grep(/hotkey 8 pressed: \[Game Hotkeys\] Every Screen: Show Only Favorites/).size > 0],
          [true, true, false, true])

    # At the title no save holds the Button Explanation, so a key help such as the Mod List's names
    # the keyboard's keys rather than the pad's numbers, and the game's names come back after it.
    sort = ui::Engine::KeyHelp.new(:entries => [{ :button => :Y, :text => "Sort" }, { :hotkey => :game_party_formation_sort, :text => "Order" }])
    in_game = sort.line
    Object.class_eval("class Scene_Title < Scene_Base; end") unless defined?(Scene_Title)
    $scene_now = Scene_Title.new
    at_title = sort.line
    $scene_now = :map
    check("at the title a key help names the keyboard's keys, after it the game's names", [in_game, at_title, sort.line],
          ["3: Sort  3: Order", "S: Sort  S: Order", "3: Sort  3: Order"])
  end
end
