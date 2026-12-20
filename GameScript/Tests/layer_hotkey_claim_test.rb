#----------------------------------------------------------------
#  layer_hotkey_claim_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-20: Created
#
#----------------------------------------------------------------

# Covers the hotkey a component class declares in a booted game against FakeTree, through a mod's
# ledger window with a gate: the hotkey opens the window, which closes by it; a press the gate
# refuses buzzes and is logged in the mod's log; while a bar claims the hotkey, the bar reads its
# presses, the hotkey opens nothing itself and the window the bar opens leaves the hotkey to the
# bar; released, the hotkey opens the window again.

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

    Mod_Framework::Hotkeys.define(:camp_ledger_open, :key => "L", :name => "[Camp Ledger] Ledger", :log => self, :buzz => true)

    class LedgerWindow < UI::Component
      hotkey :camp_ledger_open

      def render
        window "Ledger", id: :camp_ledger, if: -> { Camp_Ledger.shut_reason || true } do
          text "40 G spent at the inn."
        end
      end
    end

    def self.open?
      UI::Engine::Layer.tops.any? { |top| !top.closed && top.mount.component.is_a?(LedgerWindow) }
    end
  end
RUBY

# Windows' code of L, the ledger's key.
KEY_L = 0x4C

# Holds L for a frame, lets a block read it as a bar does, then lets it go, each with a
# Graphics.update so the render that the press caused takes.
#
# @yield Runs in the frame L went down.
# @return [Object] What the block answered.
def press_ledger_key
  $keys = { KEY_L => 3 }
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
  boot_tree(tree_dll(tree)) do
    hotkeys = Mod_Framework::Hotkeys
    load_mod("Patch/Camp_Ledger.rb", LEDGER)
    frame
    window_hotkey = lambda { tree.nodes[nodes_of(tree, "window").last][:props]["hotkey"] }

    # L opens the ledger, whose window closes by L.
    press_ledger_key
    check("L opens the ledger, its window closing by L", [Camp_Ledger.open?, window_hotkey.call], [true, "camp_ledger_open"])
    tell(tree, [[nodes_of(tree, "window").last, "close", "hotkey"]])
    check("the window closed by its hotkey", Camp_Ledger.open?, false)

    # Shut, the gate refuses the press: the buzzer sounds and the mod's log says why.
    Camp_Ledger.shut = true
    $sounds = []
    press_ledger_key
    check("a press the gate refuses buzzes, opens nothing and is logged in the mod's log",
          [Camp_Ledger.open?, $sounds, Camp_Ledger.lines.last], [false, [:buzzer], "hotkey L did not reach Camp_Ledger::LedgerWindow: the ledger is shut"])
    Camp_Ledger.shut = false

    # A bar claims L: it reads the press, the hotkey opens nothing, and the window the bar opens
    # leaves L to the bar.
    hotkeys.claim(:camp_ledger_open, "the Camp Bar")
    bar_read = press_ledger_key { hotkeys.pressed?(:camp_ledger_open) }
    check("while the bar claims L, the bar reads the press and the hotkey opens nothing", [bar_read, Camp_Ledger.open?], [true, false])
    handle = Mod_Framework::UI.open(Camp_Ledger::LedgerWindow)
    frame
    Graphics.update
    check("the window the bar opens leaves L to the bar", [Camp_Ledger.open?, window_hotkey.call], [true, ""])
    handle.close
    frame

    # Released, L opens the ledger again.
    hotkeys.release(:camp_ledger_open, "the Camp Bar")
    press_ledger_key
    check("released, L opens the ledger again", [hotkeys.claimed_by(:camp_ledger_open), Camp_Ledger.open?], [nil, true])
  end
end
