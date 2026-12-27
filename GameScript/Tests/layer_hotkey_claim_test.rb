#----------------------------------------------------------------
#  layer_hotkey_claim_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Opened the ledger by O, as the Quests window of UI Additions has L
#      Paulinchen  2026-12-24: Checked that every keybind stays quiet while a menu holds the keys, and works while one the keys never reach shows
#                            - Checked that another mod's keybind stays quiet over an open window unless it is defined to work there, and the window's own mod keeps its keybinds
#      Paulinchen  2026-12-20: Created
#
#----------------------------------------------------------------

# Covers the hotkey a component class declares in a booted game against FakeTree, through a mod's
# ledger window with a gate: the hotkey opens the window, which closes by it; a press the gate
# refuses buzzes and is logged in the mod's log; while a bar claims the hotkey, the bar reads its
# presses, the hotkey opens nothing itself and the window the bar opens leaves the hotkey to the
# bar; released, the hotkey opens the window again. While the window is open, a hotkey of another mod
# does nothing unless it is defined with over_windows:, which still waits while the player types, and
# one of the window's own mod still runs. While a menu is open over it, neither runs, but for the
# answers of a question; a menu the keys never reach and a toast keep none quiet.

require_relative "layer_support"

LEDGER = <<-RUBY
  module Camp_Ledger
    UI = Mod_Framework::UI

    def self.log(line)
      (@lines ||= []) << line
    end

    def self.lines
      @lines || []
    end

    def self.shut=(value)
      @shut = value
    end

    def self.shut_reason
      @shut ? "the ledger is shut" : nil
    end

    Mod_Framework::Hotkeys.define(:camp_ledger_open, :key => "O", :name => "[Camp Ledger] Ledger", :log => self, :buzz => true)

    Mod_Framework::Hotkeys.define(:camp_ledger_count, :key => "T", :name => "[Camp Ledger] Count") { $counted = $counted.to_i + 1 }

    class LedgerWindow < UI::Component
      hotkey :camp_ledger_open

      def render
        window "Ledger", id: :camp_ledger, if: -> { Camp_Ledger.shut_reason || true } do
          text "40 G spent at the inn.", id: :camp_ledger_line, on_click: -> { UI.menu(["Strike out"], at: [40, 40], mouse_only: true) { |_choice, _index| } }
          menu "Sort", id: :camp_ledger_sort, items: ["By day"]
        end
      end
    end

    def self.open?
      UI::Engine::Layer.tops.any? { |top| !top.closed && top.mount.component.is_a?(LedgerWindow) }
    end
  end
RUBY

# Another mod, whose P writes a sheet by its block, whose U it reads itself and whose R, a report,
# works over every window. Its frame lies around the game's, as that of a mod that aliases a method
# of the game's loop.
SHEETS = <<-RUBY
  module Camp_Sheets
    def self.around
      yield
    end

    Mod_Framework::Hotkeys.define(:camp_sheets_write, :key => "P", :name => "[Camp Sheets] Write") { $sheets = $sheets.to_i + 1 }
    Mod_Framework::Hotkeys.define(:camp_sheets_send, :key => "U", :name => "[Camp Sheets] Send")
    Mod_Framework::Hotkeys.define(:camp_sheets_report, :key => "R", :name => "[Camp Sheets] Report", :over_windows => true) { $reports = $reports.to_i + 1 }
  end
RUBY

# Windows' codes of O, the ledger's key, of T, which counts in it, and of the sheets' P, U and R.
KEY_O = 0x4F
KEY_T = 0x54
KEY_P = 0x50
KEY_U = 0x55
KEY_R = 0x52

# Holds a key for a frame, lets a block read it as a bar does, then lets it go, each with a
# Graphics.update so the render that the press caused takes.
#
# @param key [Integer] Windows' code of the key.
# @yield Runs in the frame the key went down.
# @return [Object] What the block answered.
def press_ledger_key(key = KEY_O)
  $keys = { key => 3 }
  frame
  read = block_given? ? yield : nil
  Graphics.update
  $keys = {}
  frame
  Graphics.update
  read
end

in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  fake.answer("ui.edit.open") { |_request| 1 }
  fake.answer("ui.edit.type") { |request| { "text" => request["text"], "cursor" => 1, "outcomes" => ["typed"] } }
  %w[ui.edit.close ui.edit.set ui.edit.view].each { |topic| fake.answer(topic) { |_request| nil } }
  boot_tree(fake) do
    hotkeys = Mod_Framework::Hotkeys
    load_mod("Patch/Camp_Ledger.rb", LEDGER)
    frame
    window_hotkey = lambda { tree.nodes[nodes_of(tree, "window").last][:props]["hotkey"] }

    # O opens the ledger, whose window closes by O.
    press_ledger_key
    check("L opens the ledger, its window closing by L", [Camp_Ledger.open?, window_hotkey.call], [true, "camp_ledger_open"])
    tell(tree, [[nodes_of(tree, "window").last, "close", "hotkey"]])
    check("the window closed by its hotkey", Camp_Ledger.open?, false)

    # Shut, the gate refuses the press: the buzzer sounds and the mod's log says why.
    Camp_Ledger.shut = true
    $sounds = []
    press_ledger_key
    check("a press the gate refuses buzzes, opens nothing and is logged in the mod's log",
          [Camp_Ledger.open?, $sounds, Camp_Ledger.lines.last], [false, [:buzzer], "hotkey O did not reach Camp_Ledger::LedgerWindow: the ledger is shut"])
    Camp_Ledger.shut = false

    # Over the open ledger P and U of another mod do nothing, though its code ran around the press that
    # opened the ledger, and the log says why; T, the ledger's
    # own, still counts, and so does R, defined to work there, until the player types into a field.
    # Closed, P and U work again.
    load_mod("Patch/Camp_Sheets.rb", SHEETS)
    frame
    sheets = lambda do
      press_ledger_key(KEY_P)
      [press_ledger_key(KEY_U) { hotkeys.pressed?(:camp_sheets_send) }, $sheets.to_i]
    end
    Camp_Sheets.around { press_ledger_key }
    $logged = []
    over = sheets.call
    press_ledger_key(KEY_T)
    quiet = $logged.grep(/Camp Sheets.* ignored/)
    press_ledger_key(KEY_R)
    reported = [$reports.to_i]
    asked = Mod_Framework::UI.number(5, :title => "Gold") { |_gold, _shown| nil }
    frame
    Graphics.update
    field = nodes_of(tree, "numeric_field").last
    tell(tree, [[field, "focus"]])
    tell(tree, [[field, "wake", [0x31, "1"]]])
    typing = Mod_Framework::UI.typing?
    press_ledger_key(KEY_R)
    reported << $reports.to_i
    asked.close
    frame
    Graphics.update
    check("a keybind of another mod defined with over_windows: works over the ledger and not while the player types into a field " \
          "[reports: over the ledger, after a press while typing; typing]", [reported, typing], [[1, 1], true])
    counted = $counted
    ledger = Mod_Framework::UI::Engine::Layer.tops.find { |top| top.id == "camp_ledger" }.root.engine
    tell(tree, [[ledger.find(:camp_ledger_sort).node, "click"]])
    menu = Mod_Framework::UI::Engine::Tree.roots.last
    kept = logged_lines { [KEY_R, KEY_T].each { |code| press_ledger_key(code) } }.grep(/ignored/)
    pressed = [[$reports.to_i, $counted]]
    question = Mod_Framework::UI.confirm("Close the ledger?") { |_yes| nil }
    frame
    Graphics.update
    answered = press_ledger_key(hotkeys.code(:decline)) { hotkeys.pressed?(:decline) }
    question.close
    frame
    tell(tree, [[menu.node, "close", "cancel"]])
    tell(tree, [[ledger.find(:camp_ledger_line).node, "click"]])
    pointer_menu = Mod_Framework::UI::Engine::Tree.roots.last
    Mod_Framework.toast("40 G spent")
    frame
    Graphics.update
    [KEY_R, KEY_T].each { |code| press_ledger_key(code) }
    pressed << [$reports.to_i, $counted]
    check("over an open menu neither the keybind with over_windows: nor the ledger's own mod's runs, a menu the keys never reach and a toast keep both " \
          "[reports, counted: over the menu; over the menu of the pointer]", pressed, [[1, counted], [2, counted + 1]])
    check("both menus lie in the popups' band", [menu, pointer_menu].map { |popup| Mod_Framework::UI::BANDS[:popups].include?(popup.z) }, [true, true])
    check("the log names the menu", kept.map { |line| line[/ignored: .*/] }, ["ignored: an open menu holds the game's buttons (Dialog mf_menu)"] * 2)
    check("a question asked while the menu is open still hears the keybind of its answer", answered, true)
    tell(tree, [[nodes_of(tree, "window").last, "close", "hotkey"]])
    check("over the open ledger another mod's keybinds do nothing while the ledger's own mod's still run, and all run again once it closed " \
          "[U read, sheets written: open, closed; counted]", [over, sheets.call, counted], [[false, 0], [true, 1], 1])
    check("the log says which window kept each quiet", [quiet.size, quiet.first.to_s[/ignored: .*/]], [2, "ignored: the open window camp_ledger holds the game's buttons"])

    # A bar claims O: it reads the press, the hotkey opens nothing, and the window the bar opens
    # leaves O to the bar.
    hotkeys.claim(:camp_ledger_open, "the Camp Bar")
    bar_read = press_ledger_key { hotkeys.pressed?(:camp_ledger_open) }
    check("while the bar claims O, the bar reads the press and the hotkey opens nothing", [bar_read, Camp_Ledger.open?], [true, false])
    handle = Mod_Framework::UI.open(Camp_Ledger::LedgerWindow)
    frame
    Graphics.update
    bar_read = press_ledger_key { hotkeys.pressed?(:camp_ledger_open) }
    check("the window the bar opens leaves O to the bar, which reads it over the window too", [Camp_Ledger.open?, window_hotkey.call, bar_read], [true, "", true])
    handle.close
    frame

    # Released, O opens the ledger again.
    hotkeys.release(:camp_ledger_open, "the Camp Bar")
    press_ledger_key
    check("released, O opens the ledger again", [hotkeys.claimed_by(:camp_ledger_open), Camp_Ledger.open?], [nil, true])
  end
end
