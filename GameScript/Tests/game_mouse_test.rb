#----------------------------------------------------------------
#  game_mouse_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Expected the pointer and the wheel to leave the game's cursor, which confirm takes, a click moves and
#                              an arrow or confirm brings back into sight
#                            - Checked that Right on a cursor out of sight only brings it back
#                            - Checked that a double click picks a row once and advances a message twice
#      Paulinchen  2026-12-08: Checked that pointing at a tab of a row of tabs keeps the tab and a click picks it
#      Paulinchen  2026-11-18: Dropped the click with the mouse turned off, which the player can no longer turn off
#      Paulinchen  2026-11-06: Called the engine's classes by their names under UI::Engine
#      Paulinchen  2026-11-04: Kept a few flows of the mouse on the game's windows with a check per step that matters
#                            - Rewrote the checks as flow tests of the mouse on the game's windows
#      Paulinchen  2026-10-29: Created
#
#----------------------------------------------------------------

# Covers game_mouse.rbx and the message window's adoption in defaults.rbx in a booted game: the
# player points at the title commands, whose cursor stays with the keys, and clicks them, points at a
# row of tabs, which keeps its tab until a click, clicks the equip slots, scrolls a long list, whose
# cursor the next arrow or confirm brings back, and clicks windows that are left alone; no
# click passes a root or Alt; and
# the message window takes a click without its choices taking it too.

require_relative "game_lists_support"

# The tick's bits of the left button held and gone down.
LEFT_CLICK = 1 | 4

# The tick's bits of the right button held and gone down.
RIGHT_CLICK = 2 | 8

# Runs one frame with the pointer at a place and mouse buttons gone down in it, then a window's update.
#
# @param window [Window] The window.
# @param at [Array<Integer>] The pointer on the game's screen.
# @param buttons [Integer] The tick's mouse bits.
# @param pressed [Array<Symbol>] The game's buttons pressed in the frame.
def mouse_frame(window, at, buttons = 0, pressed = [])
  $mouse_at = at
  $mouse_buttons = buttons
  frame(pressed)
  $mouse_buttons = 0
  window.update
end

# Runs the two clicks of a double click at a place, each on the window that takes the pointer then.
#
# @param first [Window] The window of the first click.
# @param second [Window] The window of the second.
# @param at [Array<Integer>] The pointer on the game's screen.
def double_click(first, second, at)
  mouse_frame(first, at, LEFT_CLICK)
  $mouse_double = true
  mouse_frame(second, at, LEFT_CLICK)
ensure
  $mouse_double = false
end

# Tells the middle of a title row on the screen, the title at 240,312 with its padding of 12.
#
# @param row [Integer] The row.
# @return [Array<Integer>] The place.
def title_row(row)
  [300, 312 + 12 + row * 24 + 10]
end

# Defines the game's row of tabs, a command window of one line with a column per command.
def define_tab_row
  Object.class_eval <<-RUBY
    class Window_HorzCommand < Window_Command
      def col_max; [item_max, 1].max; end
      def item_width; (width - padding * 2) / col_max; end
      def window_height; 48; end
    end
  RUBY
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => lambda { define_game_lists; define_tab_row }) do
    ui = Mod_Framework::UI
    frame

    # The player points at the title commands, clicks one and right-clicks to cancel.
    title = Window_TitleCommand.new
    title.openness = 255
    picked = []
    title.set_handler(:continue, lambda { picked << :continue; title.activate })
    title.set_handler(:cancel, lambda { picked << :cancel; title.activate })
    title.set_handler(:new_game, lambda { picked << :new_game; title.activate })
    $sounds = []
    mouse_frame(title, title_row(2))
    pointed = [title.index, $sounds.size]
    mouse_frame(title, title_row(3), 0, [:C])
    check("the pointer leaves the cursor on its row and confirm takes that row [cursor, sounds, picked]", [*pointed, *picked], [0, 0, :new_game])
    picked.clear
    $sounds = []
    mouse_frame(title, title_row(1), LEFT_CLICK)
    check("a click confirms the row through its handler with the ok sound, not as the game's confirm",
          [title.index, *picked, $sounds.include?(:ok), Input.trigger?(:C)], [1, :continue, true, false])
    mouse_frame(title, [20, 20], RIGHT_CLICK)
    mouse_frame(title, [243, 316], LEFT_CLICK)
    check("a right click cancels and a click on the edge presses nothing", picked, [:continue, :cancel])

    # A row of tabs, as Settings shows over its rows: pointing at a tab keeps the tab picked, since
    # picking one shows its page; a click picks the tab under the pointer and confirms it.
    tabbed = []
    tabs = Class.new(Window_HorzCommand) { def make_command_list; add_command("General", :general); add_command("Display", :display); end }.new(0, 0)
    tabs.set_handler(:display, lambda { tabbed << :display; tabs.activate })
    mouse_frame(tabs, [12 + 68 + 10, 17])
    pointed = tabs.index
    mouse_frame(tabs, [12 + 68 + 10, 17], LEFT_CLICK)
    check("pointing at a tab keeps the tab picked and a click picks the tab under it [pointed, clicked, handled]", [pointed, tabs.index, *tabbed], [0, 1, :display])
    tabs.dispose

    # The equip slots, a long list under the wheel, and the windows left alone.
    slots = Window_EquipSlot.new(0, 0, 200, 144)
    slots.activate
    slots.select(0)
    $sounds = []
    mouse_frame(slots, [50, 12 + 3 * 24 + 5], LEFT_CLICK)
    unhandled = [slots.index, $sounds.size]
    equipped = []
    slots.set_handler(:ok, lambda { equipped << slots.index })
    mouse_frame(slots, [50, 12 + 4 * 24 + 5], LEFT_CLICK)
    check("a click on the equip slots picks the row and confirms it only with an ok handler", [*unhandled, *equipped], [3, 0, 4])

    # A double click, also where the first one hands the cursor to another list under the pointer.
    equipped.clear
    items = Window_EquipSlot.new(0, 0, 200, 144)
    items.set_handler(:ok, lambda { equipped << [:item, items.index] })
    slots.set_handler(:ok, lambda { equipped << slots.index; slots.activate })
    slots.activate
    double_click(slots, slots, [50, 12 + 2 * 24 + 5])
    slots.set_handler(:ok, lambda { equipped << slots.index; items.activate })
    double_click(slots, items, [50, 12 + 1 * 24 + 5])
    mouse_frame(items, [50, 12 + 1 * 24 + 5], LEFT_CLICK)
    check("a double click picks a row once and nothing of the list it opens, whose next click picks", equipped, [2, 1, [:item, 1]])
    items.dispose
    slots.dispose
    stepped = []
    long = Class.new(Window_Selectable) { def item_max; 20; end }.new(0, 0, 200, 5 * 24 + 24)
    long.define_singleton_method(:process_cursor_move) { super(); stepped << index if Input.repeat?(:RIGHT) }
    long.activate
    mouse_frame(long, [50, 20])
    long.select(0)
    $wheel = -2
    mouse_frame(long, [50, 20])
    scrolled = [long.top_row, long.index]
    opened = []
    long.set_handler(:ok, lambda { opened << long.index; long.activate })
    mouse_frame(long, [50, 20], 0, [:C])
    back = [long.top_row, *opened]
    mouse_frame(long, [50, 20], 0, [:C])
    sides = [1, 2].map do |time|
      $wheel = -9 if time == 1
      mouse_frame(long, [50, 20]) if time == 1
      mouse_frame(long, [50, 20], 0, [:RIGHT])
      mouse_frame(long, [50, 20])
      [long.top_row, stepped.dup]
    end
    $wheel = -9
    mouse_frame(long, [50, 20])
    mouse_frame(long, [50, 20], 0, [:DOWN])
    check("the wheel scrolls a list without its cursor, confirm and Right then only bring the cursor back, and Down comes back and moves on",
          [scrolled, back, opened, sides, [long.top_row, long.index]], [[2, 0], [0], [0], [[0, []], [0, [0]]], [0, 1]])
    long.dispose
    number = Window_NumberInput.new(0, 0, 200, 48)
    number.activate
    $sounds = []
    mouse_frame(number, [50, 20], LEFT_CLICK)
    number.dispose
    title.cursor_fix = true
    mouse_frame(title, title_row(4))
    title.cursor_fix = false
    check("the number input and a fixed cursor are left alone", [$sounds.size, title.index], [0, 1])

    # Nothing reaches a game window under a root or while Alt arranges.
    window = ui::Engine::Window.new(:at => [0, 0]).open
    mouse_frame(title, title_row(1), LEFT_CLICK)
    window.close
    box = ui::Engine::Box.new(:at => [240, 312], :size => [160, 144]).open
    frame
    tree.post("over", box.node)
    mouse_frame(title, title_row(1), LEFT_CLICK)
    box.close
    tree.post("over", nil)
    $keys = { 0xA4 => 1 }
    mouse_frame(title, title_row(1), LEFT_CLICK)
    $keys = {}
    check("no click reaches a game window while a root holds the buttons, the pointer is on a root or the left Alt arranges",
          picked, [:continue, :cancel])

    # The message window and its choices.
    title.deactivate
    message = Window_Message.new
    double_click(message, message, [100, 400])
    twice = message.answers.dup
    message.answers.clear
    mouse_frame(message, [100, 400], LEFT_CLICK)
    mouse_frame(message, [100, 400], RIGHT_CLICK)
    mouse_frame(message, [100, 100], LEFT_CLICK)
    choices = Window_TitleCommand.new
    choices.openness = 255
    chosen = []
    choices.set_handler(:new_game, lambda { chosen << :new_game })
    message.choices = choices
    mouse_frame(message, [100, 400], LEFT_CLICK)
    check("the message window takes a click on it as confirm and a right click as cancel, none elsewhere, and its choices do not take the click",
          [*message.answers, chosen.size], [:C, :B, :C, 0])
    check("each click of a double click advances the message", twice, [:C, :C])
  end
end
