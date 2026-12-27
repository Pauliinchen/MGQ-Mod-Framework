#----------------------------------------------------------------
#  layer_builtins.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Let a paper scroll any number of rows with row_count: and rows_from:, go to one with scroll_to_row and take Left and Right by on_side
#                            - Gave a paper spacing:
#                            - Told that the wheel leaves a list's cursor on its row
#      Paulinchen  2026-12-26: Told that columns of a stack in game: end at the right edge as the game ends them there
#      Paulinchen  2026-12-24: Let a window lie with the dialogs by layer: :dialogs
#                            - Took theme: :player, the player's pick, on every built-in and on a patched game window
#                            - Gave a paper and a hud plate_opacity:, how see-through their frame and background draw
#      Paulinchen  2026-12-23: Let a bubble with a pin take the corner places above and below its character in sides:
#                            - Removed a chip's shape:, which nothing draws any more
#                            - Gave a hud that follows a character preferred_side:, the side of sides: it takes while that side lies clear
#      Paulinchen  2026-12-22: Let a hud or a bubble that follows a character lie at its left or right side
#                            - Gave every root save_place:, false for a place the player's move keeps only until it opens again
#                            - Gave a text italic:, which draws it slanted, and faint:, at half its opacity
#                            - Gave a chip shape:, a pill or a slanted tab
#                            - Gave a divider faint:
#                            - Gave a hud link:, a line from its edge to a map character's feet
#                            - Gave a paper scroll_to_end
#                            - Gave a window title_note:, a short text at the right end of its title row
#                            - Gave key_help chips:, each entry's keys in a thin box
#                            - Gave a hud and a bubble that follow a character sides:, the sides they pick the one among that covers the fewest characters
#                            - Told a paper's on_scroll the ids of the parts scrolled up past the top of its sight
#                            - Named the param of the frames a root's coming and going take
#      Paulinchen  2026-12-21: Gave a hud neighbor_gap:, which leaves out the sizes that would reach a hud of another zone in its row
#                            - Let a stack's spacing: be 0.25, 1 px
#                            - Gave stack gap:, the room between its parts in pixels, for a gap a measure in pixels gives
#                            - Named the Mods and Keybinds tabs of Settings in the docs of options_list, hotkey_field and cover:,
#                              and told what options_list game_rows: takes
#                            - Let a stack's gap: below 0 lay its parts over each other
#      Paulinchen  2026-12-12: Gave stack game: places of helps, which a part over the middle never covers
#      Paulinchen  2026-12-11: Gave a text steps:, the game lists whose help leaves out the line of Left and Right while they have the cursor,
#                              a list row arrows:, and drew the values options_list game_rows: steps between their arrows
#                            - Let a window and a dialog sit beside a map character with beside:
#                            - Drew every badge on a pill in the color of what it means, the primary color unless told, and gave a
#                              tab badge_color: and a list check_color:
#                            - Lit the picked tab of tabs that follow a game window while the window is active
#                            - Gave text scroll: :auto, a longer text scrolling by itself in the room of its most_lines:
#                            - Gave stack game: places joined to the part under them, with no gap between
#      Paulinchen  2026-12-10: Showed a hud on the title or the game over once its shown_in: names them
#                            - Gave list and options_list up_cancels:, a fresh Up on the first row taking cancel
#                            - Gave window and dialog cancel_home:, cancel moving the focus back to the part they opened on first
#      Paulinchen  2026-12-08: Made a button with on_click: :close a key stop, so the arrows reach a dialog's Back, which the focus
#                              starts on only when nothing else takes the keys
#      Paulinchen  2026-12-03: Let a hud close quietly with quiet_close:, leaving the frame's confirm and cancel to the game
#                            - Moved a hud with stacking: off the stacking huds before it that it would overlap
#                            - Gave a hud that follows a character lift:, the pixels above its feet it lies at
#                            - Gave paper cutout:, which leaves its place out of the back of its window
#                            - Gave options_list game_rows:, a game list window whose rows its rows look like
#      Paulinchen  2026-12-02: Gave a text that follows a game window sentences:, its line breaks inside a sentence run on
#                            - Gave a game window tabs:, the names of the items of a row the screen frame draws as tabs
#                            - Passed area: on to every built-in
#                            - Gave options_list start:, the row the cursor starts on
#      Paulinchen  2026-12-02: Named the growth of a game arrangement under a part over it flush with the bottom
#                            - Passed steady: on to every built-in
#                            - Kept the items a list filter: keeps once per render, and read labels and avatar heights only of rows that have them
#      Paulinchen  2026-11-20: Gave stack game:, its parts laid out as the game lays out the windows they draw
#      Paulinchen  2026-11-19: Gave a game window draw:, id:, box:, zone:, press: and z: for the framework's view of it
#                            - Showed a hud with at: :game_window over a CG, as the game's windows it draws in place of
#                            - Gave hud box: :art, the game's whole screen over the framework's as the game's art lies
#                            - Gave press: right_click:, the button a right click on the part presses, and active: true
#                            - Gave hud box: :bottom, the game's whole screen at the bottom middle for at: :game_window
#                            - Gave hud at: :game_window, its parts where the game places the windows they draw
#                            - Gave a game window amount:, which the wheel steps and a click confirms
#                            - Gave key_help game_window:, a game window whose text is the screen's key help
#                            - Gave the parts that follow a game window press:, the game's buttons a click or the wheel on them presses
#      Paulinchen  2026-11-18: Joined a window beside a window whose part follows a game window, and put a window over the middle of
#                              what it sits beside with side: :over
#                            - Gave a game window cancel: :ok, which has cancel do what confirm does
#                            - Hid a text that follows a game window while the window's text is empty
#                            - Gave stack layered:, its parts over one another, such as a key help over the corner of a list
#                            - Named a box the wheel scrolls among the parts that take the pointer under mouse: :parts
#                            - Gave key_help game:, the running scene's own key help line, and a game window cover:, a part it lies over
#                            - Gave list, tabs and text game_window:, a game window of the running scene they follow and pass the pointer to
#                            - Left a screen's key help line out with key_help: false on a game window
#                            - Gave an image trim:, which cuts its see-through margin before it scales
#      Paulinchen  2026-11-16: Gave a game window key_help:, which puts the screen's key help line at its corner
#                            - Gave a window and a dialog opaque:, which draws their back whole so nothing behind reads through
#                            - Passed inert: on to every part
#                            - Gave a dialog modal: false, which leaves the roots below it their input, and a list hover_lit:, which the
#                              pointer alone lights, both for the framework's menus for the mouse alone
#                            - Let a window's and a dialog's beside: take a place [x, y, width, height], and gave them start:
#                            - Gave a text font_size:, its size in any whole pixels
#                            - Gave a window, a dialog and a hud sizes:, the sizes the player's resize snaps to
#                            - Told a window's, a dialog's and a hud's on_resize of each new size they take
#                            - Gave a hud edges:, which docks it at its own length and lets the player move it to those edges
#      Paulinchen  2026-11-15: Told a part's on_right_click of a right click on it
#                            - Gave options_list hold_keys:, untitled: and headings among its rows:, without the Hotkeys caption
#                            - Cast the shadows of a hud, a popover and a temporary drawer by the look
#                            - Kept the game hotkey a select's button: names, so its menu closes by the hotkey's key while it is bound
#                            - Told that a moved game hotkey's key steps a page and presses a button in place of the keyboard's own
#                            - Named the look's fade frames as the default of a hud's motion_frames:
#      Paulinchen  2026-11-14: Told a window's and a dialog's on_cancel why: :cancel, or :outside for a click outside
#                            - Told the context menu whether a right click opened it
#                            - Gave options_list rows:, a lambda listing the rows it shows
#      Paulinchen  2026-11-11: Gave an alert its close mark by on_close: alone, without closeable:
#                            - Counted a list's lines of cards by most_rows: or rows_shown:, without lines_shown:
#                            - Sized the labels' column of a list with filter: by the labels of all items, so the filter never moves it
#      Paulinchen  2026-11-10: Told a list's on_refuse the item and the step of a dim arrow Left or Right pressed
#      Paulinchen  2026-11-09: Gave an image scale: :auto, which scales it to its room at any factor keeping its proportions, and sampling:
#                            - Passed padding_shrinks: on to every part
#                            - Gave a text fit:, which cuts a line too wide, squeezes it into its width or narrows it
#                            - Gave a hud column:, the named column of UI.column it stacks in
#                            - Gave a list filter:, which keeps some items, and no_match:, the row once it keeps none
#                            - Gave a chip icons:, several icons side by side
#                            - Gave a text line_height:, the height of each of its lines
#                            - Gave a hud enter: :move, leave: and motion_frames:, and let a root's at: be live
#                            - Gave a list label_width: and let its note_at: take texts, of which the widest sets the column
#                            - Gave a list leave_ends:, which moves the focus on past its first and last rows instead of wrapping
#                            - Passed margin:, padding:, border:, border_width: and background: on to every part, the room in pixels
#                            - Told that a text field in a field titles its letter pages by the field's caption
#      Paulinchen  2026-11-08: Let a list's cell take an avatar before its text, the rows as high as the highest one
#                            - Added the looks a row of a game list window takes from UI.patch
#                            - Told that a text field shows its placeholder while the player types too
#                            - Told that key_help names only the keys of the part in focus and of the parts it lies in
#      Paulinchen  2026-11-07: Passed contrast: on to every part, the text on a fill by contrast
#                            - Made chip_set and chip only show, without bind:, multi:, read_only:, number_keys:, the
#                              checks of a form, on_change, on_close, value:, closeable: and disabled:
#                            - Gave an options list help:, its caller's text while its rows lack the focus, and had
#                              hotkeys: :remembered add the remembered hotkeys of the mods that are on to its rows
#                            - Passed outline: on to every part, the outline of its texts
#                            - Gave text and list highlight:, a text drawn on the picked color wherever it occurs
#                            - Gave a button size:, small, medium or large
#                            - Added badge, a count, a text or a dot over the corner of the parts it holds
#                            - Added measures, the part of a part and its copies that the markup makes for compact_for:
#                            - Added opacity: to icon, such as for a star that is off
#                            - Added forms, the part of a part's compact forms that the markup makes for compact:
#                            - Let a chip's color: fill it and gave the chip a variant:
#                            - Gave an options list the rows blocks of UI.patch
#                            - Removed the enabled: of a command, which disabled: replaces
#                            - Told a text field refuses typing only when its text box does not open
#      Paulinchen  2026-11-06: Removed digit_field, which a numeric field replaces
#                            - Removed the params no mod gave: answers_under:, hidden_in:, follow_gap:, a paper's backdrop:, a list's picture_at:, a command's remember: and the old side names
#                            - Let a hud slide in from its zone's edge with enter: :slide
#                            - Added icon, an icon on its own in one of three sizes or in pixels
#                            - Let the framework's own menus close and move with the part they opened from
#                            - Let a text take ever shorter texts, of which the first that fits its line shows
#                            - Told a part's on_focus and on_blur as the focus moves onto it and leaves it
#                            - Told a list's on_refuse the item of a greyed row the player tried to pick
#                            - Let the framework's own menus have a list's cursor follow the pointer
#                            - Gave a window layer: and mouse:, and let them and its frame: change while it shows
#                            - Gave a list cells:, the columns its rows' cells stand in, under heading rows across the row
#                            - Gave a paper clickable:, one part that confirm or a click presses, telling on_click
#                            - Typed a digit field as a numeric field types once a digit starts it, without the calculator start
#                            - Gave a list click_picks:, which picks any row a click lands on at once
#                            - Gave slides enter:, which moves the focus onto the page their bound state slides to
#                            - Gave a text field leave_sides:, which hands the focus to the part beside it at either end of its
#                              text, and on_cancel, the cancel that stopped its typing
#                            - Showed an options list of one mod as Options > Mods groups its rows, gave it headings:,
#                              on_press for its button rows, and on_enter and on_leave as the focus comes onto its rows
#                              and leaves them
#                            - Gave a list submit_to:, the part of its window a pick moves the focus to
#                            - Told a paper the keys stop on when the focus comes onto it and leaves it, and walked cancel on
#                              it back to the part the focus came from
#                            - Put the keys a key help adds before its entry of cancel when that entry ends it
#                            - Gave a list row a badge, a count or a dot at its end
#                            - Kept theme: :game as the look of the game's own windows and marked a text without typo: as body text
#                            - Marked a window with join: as joined, which takes the keys only from its game window
#      Paulinchen  2026-11-05: Gave an alert most_lines:, its text wrapped into lines up to that many
#                            - Gave a hud layer: :notices, which lies above every window and dialog and gives room first in a full zone
#                            - Gave a window and a dialog cover: a game window, which they lie exactly over and hide while open
#                            - Gave an options_list hotkeys: :remembered, the hotkeys of every mod that is on, and
#                              help_window:, a game window that shows the help
#                            - Gave a window frame:, which false leaves out with its background, such as a screen of framed boxes
#                            - Gave a paper scroll: :vertical and focusable:, a box of text the player scrolls, and on_scroll, the lines in sight
#                            - Gave an alert text_color:, which keeps its text in a color of its own beside the bar of its severity
#                            - Gave a button badge:, a count or a dot at its end, in badge_color:
#                            - Let a list's columns: change while it shows, its cursor staying on its item in sight
#                            - Gave a list rows with a picture at their left and lines under their name, and rows_shown:, rows that
#                              share its height
#                            - Gave a card's picture a badge, its name line a right text, and each of its lines a right text of icons and counts
#                            - Gave a list's rows an on/off box at their start, and a note in a column of its own
#                            - Took a game text color by its number in every color param, and a stack's spacing also in half units
#                            - Gave a paper backdrop:, a picture under what it holds
#                            - Titled the game's letters of a text field by its label:
#                            - Added required: and validate: to every input, whose error shows under it, and on_click:
#                              :submit, which sends the form a button lies in
#                            - Gave a window and a dialog captures: :typing, which holds the game's buttons only while a field inside types
#                            - Let a text field's steer: name a log
#                            - Let a bar of tabs alone with enter: hand the focus to the part under it
#                            - Added digit_field, a number the player sets digit by digit as in the game's number window
#                            - Added help_line, a line that tells what the part under the pointer or the focus does, with say
#                            - Gave a window and a dialog menu:, a menu scene of their own over the blurred map
#                            - Gave a list rows with a value that Left and Right step, told by on_side, and describe:, a game
#                              item's description as its row's tooltip
#                            - Gave a stack tail:, a column that keeps its newest parts
#                            - Gave a hud hide_while:, mouse: and fade:, and follow: with side:, follow_gap:, flip: and on_screen:
#                            - Added tabs_subheader, the parts under the row of tabs and over every page
#                            - Let a dialog cover the window that opened it, hiding it until it closes
#                            - Let a window take the screen's whole width
#                            - Set the room between the columns of a list by spacing:
#                            - Gave a select open_menu and close_menu, calls of its handle, lined its menu up with the list its steer: names, closed it
#                              by its button: and told its menu opening and closing
#                            - Gave slides enter_from, a call of their handle
#                            - Told a paper the keys enter its on_enter and on_leave as the focus goes inside and comes out
#                            - Added a window's join:, one cursor with the game window it lies beside, whose cancel it follows
#                            - Added alert, a notice across its parent in the color of its severity with its buttons and a
#                              close mark
#                            - Added drawer and drawer_header, a panel at the side of what it lies in that opens and closes,
#                              beside the rest, as a narrow strip while shut, or over the rest
#                            - Added options_list, the options rows of the mods as Options > Mods shows them
#                            - Added hotkey_field, a field the player presses to bind a hotkey to the next key
#                            - Showed a list's rows as cards in columns with look: :cards, each with a picture and lines
#                            - Gave a list's rows toggles, heading rows and groups, and let its rows move within their group by a
#                              drag, and on the framework's own mod list by its Move Up and Move Down hotkeys
#                            - Offered a text field's completions: for the last word typed, from an Array or a lambda of the word
#      Paulinchen  2026-11-04: Added text_field, chip_set with chip and select with select_item, each bound to a state and under
#                              its label:, and sent a list's pick a field steers up to the nearest on_submit
#                            - Kept a chip set to most: chips, read only, with closeable chips in a color of their own that
#                              Remove in its context menu closes too
#                            - Let a window take the screen's whole height and a button draw an icon
#                            - Gave a list row Hashes, a row: per item, an icon: and a right: per item and the game's text codes
#                            - Added tooltip, markup shown for the part it wraps on its side:, and the slot a content param of a
#                              built-in fills
#                            - Added to text align:, plate:, escapes:, on_click and most_lines: :fill
#                            - Added divider, a line across a column or upright in a row, in a color and thickness
#                            - Added image, a picture file or a character's art, face or figure scaled to its room
#                            - Added tabs, tab and tabs_header, the picked tab bound to a state by its id, in rows with wrap:
#                            - Added slides and slide, pages side by side bound to a state, a page refusing to slide into view
#                            - Added command, a command of a game command window that a UI.patch adds, and the params a
#                              UI.patch sets on a game window
#                            - Drew a button by its variant: in the theme, and handed the color names, the typography, the
#                              spacing and a dense row through the theme of the part
#                            - Added a button's text_color:, which wins over the theme's
#                            - Handed a part's theme: to the engine
#                            - Placed a window, a dialog and a hud by anchor:, dock:, at:, beside: and side:, a hud in the
#                              nine zones by order:, and each root in the band of its layer by z:
#                            - Added shown_in: to every root and kept a hud open across scene changes
#                            - Let a hud resize with Alt
#                            - Added popover, a framed box beside a part or the pointer, lined up with its start
#                            - Kept the keys out of a hud, also after a click on its buttons
#                            - Named in a button's hotkey param that a screen using the game's button of its key wins
#                            - Sent the pick of a list without on_submit up to the nearest window, dialog, paper or stack
#                              with one
#                            - Told the engine whether a part has a context menu and opened it where C# tells
#                            - Added on_button and button_help to windows, dialogs, papers, stacks and lists
#                            - Added on_page to windows, dialogs, papers, stacks and lists, a window's hotkey that closes it,
#                              a window's shoulders that keep a gamepad's shoulders for its tabs, a button's hotkey and
#                              show_key, answers_under, and key_help, which adds the hotkeys of the parts in view by
#                              itself
#                            - Let a window's and a dialog's on_cancel keep them open by answering false
#                            - Added paper, a framed box that the keys may enter as a whole
#                            - Told the engine whether a button or a list has an action or a bind and whether a button
#                              repeats a key, and added aside, whose parts only the pointer uses
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # The new UI layer's built-in components: what each one declares and how each one becomes a
      # part of the engine. The engine's classes are read only when a part is made, so this file
      # loads without the game too.
      module Builtins
        # The engine's font size each typo stands for where the theme gives none, as without the DLL.
        TYPO_SIZE = { :h6 => :TITLE_SIZE, :subtitle1 => :TEXT_SIZE, :subtitle2 => :SMALL_SIZE, :body1 => :TEXT_SIZE, :body2 => :SMALL_SIZE,
                      :caption => :TINY_SIZE, :overline => :TINY_SIZE }

        # The handlers that slide the slides a button lies in, which the arrows do anyway, so the keys
        # skip it.
        REPEATED_KEYS = [:back, :forward]

        # The params that give a list an action or a bind.
        LIST_ACTIONS = [:bind, :bind_index, :on_submit, :on_change, :on_toggle, :on_side]

        # The nine zones of the screen a root sits in, row by row from the top left.
        ZONES = [:top_left, :top, :top_right, :left, :center, :right, :bottom_left, :bottom, :bottom_right]

        # The edges of the screen a root docks along.
        EDGES = [:left, :right, :top, :bottom]

        # The sides of a part a root lies on.
        SIDES = [:top, :bottom, :left, :right]

        # The sides of a part a window or a dialog lies on: SIDES, and over its middle.
        BESIDE_SIDES = SIDES + [:over]


        # The params every root takes.
        ROOT = {
          :at => { :kind => :live, :type => :point,
                   :doc => "an exact spot [x, y] on the screen instead of its zone, rarely needed; a lambda is read every frame, and it jumps to a new spot the frame the answer changes" },
          :movable => { :type => :bool, :default => true, :doc => "false keeps the player from moving it with Alt" },
          :save_place => { :type => :bool, :default => true,
                           :doc => "false keeps the place the player moved it to only until it opens again, never in the settings, such as a box that finds its own place for each line" },
          :shown_in => { :type => :scenes, :doc => "the only scenes it shows in; elsewhere it fades out without closing and keeps its place" },
          :place_name => { :type => :text, :doc => "the name the player sees for its stored place" },
          :if => { :type => :gate, :doc => "asked every frame; anything but true closes it, the answer its reason" },
          :z => { :type => :int, :doc => "which root lies above which within the band of its layer, 0 by default" },
          :opened_from => { :hidden => true,
                            :doc => "the engine part it opened from, which it closes and moves with as a popup; only the framework's own menus give it" }
        }

        # The params of a window and a dialog that place them besides ROOT's.
        WINDOW_PLACE = {
          :anchor => { :values => ZONES, :default => :center, :doc => "the zone of the screen it sits in; a dialog without one sits over the window that opened it" },
          :dock => { :values => EDGES, :doc => "the edge of the screen it takes the whole length of, such as a full-height side window" },
          :beside => { :type => :beside,
                       :doc => "what it sits next to: a game window's class name, another window's #id, a place on the screen, such as a bar of your mod's by UI.place(:camp_bar)[0, 4], " \
                               "or a map character, such as an event, whose sprite it follows as the map scrolls, hidden while the sprite does not show and closed once the character left the map; " \
                               "a place given anew as it renders moves it there" },
          :side => { :values => BESIDE_SIDES, :default => :right, :doc => "the side of beside: it sits on, the other side where that has no room; :over centers it on what it sits next to, such as a window drawn in the place of a game window" },
          :start => { :type => :bool, :default => false, :doc => "with beside:, lines it up with the left or the top of what it sits next to instead of its middle" }
        }

        # The event of a part that takes the window's page step.
        PAGE_EVENT = { :page => "Q or W, or a gamepad's shoulder without tabs in view, reached it from the focus upward: -1 for the page before, 1 for the next" }

        # The params of a part that takes the game's extra buttons.
        BUTTONS = {
          :on_button => { :type => :buttons,
                          :doc => "what the game's buttons :a, :x, :y and :z (Shift, A, S and D on the keyboard) do while the focus is on it or inside it, such as { z: -> { open_filter } }; where a screen mirrors the game's own, a key may be a Game Hotkey that mirrors the button, such as { game_show_only_favorites: -> { open_filter } }, so a moved use's key presses it in place of the button's keyboard key, a gamepad's button still counting" },
          :button_help => { :type => :button_texts, :doc => "what each button of on_button: does, which the key help names, such as { z: \"Filter\" }; nil leaves a button out, such as on a row it does nothing on" },
          :page_hotkeys => { :type => :page_hotkeys,
                             :doc => "the Game Hotkeys whose keys step on_page, [the page before, the next], such as [:game_previous_page, :game_next_page]; Q, W and the shoulders step it while the keybinds follow their buttons; a moved one's key steps it in place of the keyboard's key, a gamepad's shoulder still counting" }
        }

        # What sizes: of a window, a dialog and a hud says.
        SIZES_DOC = "with resizable:, the only sizes the player's Alt drag shows, each [width, height] or [width, height, :name], or plain widths with resizable: :width " \
                    "and heights with :height; the drag jumps live to the one nearest the pointer, and a kept size snaps to them as the list changes; a lambda is " \
                    "read at each render, and with dock: and edges: it is asked once for each edge, which it takes"

        # The params of a window and a dialog besides ROOT.
        WINDOW = {
          :width => { :type => :size, :values => [:fill, :content, :screen], :default => :content, :doc => "pixels; :screen for the screen's whole width" },
          :height => { :type => :size, :values => [:fill, :content, :screen], :default => :content, :doc => "pixels; :screen for the screen's whole height" },
          :hotkey => { :type => :hotkey, :doc => "a keybind of Mod_Framework::Hotkeys that closes it again, with the reason :hotkey; by default the keybind its component class declares with hotkey :name, which opens it too" },
          :shoulders => { :values => [:tabs_or_page, :tabs], :default => :tabs_or_page,
                          :doc => "what a gamepad's shoulders do: :tabs_or_page steps the tabs in view, else on_page, else the focused list's page; :tabs only steps the tabs" },
          :title => { :kind => :live, :type => :text, :doc => "the title bar's text" },
          :closable => { :type => :bool, :default => true, :doc => "the game's cancel key and Numpad 0 close it" },
          :cancel_home => { :type => :bool, :default => false,
                            :doc => "true: cancel anywhere else in it moves the focus back to the part it opened on, and closes it only there, such as a window of several areas" },
          :resizable => { :values => [false, true, :width, :height], :default => false, :doc => "the player resizes it with Alt" },
          :sizes => { :type => :sizes, :doc => SIZES_DOC },
          :close_outside => { :type => :bool, :default => false, :doc => "a click outside closes it" },
          :opaque => { :type => :bool, :default => false,
                       :doc => "true draws its back whole in the theme's color, so no text behind it reads through, such as a dialog over a list; by default as see-through as its theme" },
          :captures => { :values => [true, false, :typing], :default => true,
                         :doc => "it holds the game's buttons while open; :typing only while a text field inside it types, such as a chat whose log stays on the screen while the player walks" },
          :menu => { :type => :bool, :default => false,
                     :doc => "opened outside the game's menu, it opens in a menu scene of its own over the blurred map, which waits behind it, and the game goes back as it closes; opened in a menu it opens in place" }
        }

        # The param of a window or a dialog that stands in for another window, which it hides.
        COVER = {
          :cover => { :type => :cover, :default => false,
                      :doc => "true: it lies over the window that opened it at that window's place, such as a dialog as large as the window it stands in for; " \
                              "a game window or its class name, such as \"Window_Config\": it lies exactly over that game window, its place and size, such as " \
                              "the Mods tab of Settings over the game's options list; either window hides until it closes" }
        }

        # The param of a window with a short text at the end of its title row.
        TITLE_NOTE = {
          :title_note => { :kind => :live, :type => :text, :doc => "a short text at the right end of the title row, small and dim, such as a count of lines" }
        }

        # The param of a window that leaves out its frame.
        FRAME = {
          :frame => { :type => :bool, :default => true,
                      :doc => "false draws neither its frame nor its background and keeps no room for them, so only the papers it holds show, such as the mod browser over the whole screen; " \
                              "it may change while the window shows, such as a chat framed only while it types" }
        }

        # The param of a box whose frame and background draw see-through.
        PLATE_OPACITY = {
          :plate_opacity => { :type => :int, :doc => "how see-through its frame and background draw, 0 to 255, on top of the look's own; what it holds and an animated color stay whole" }
        }

        # The params of a window that may rest under the game's windows while it holds no keys.
        WINDOW_LAYER = {
          :layer => { :values => [:windows, :dialogs, :over, :hud], :default => :windows,
                      :doc => ":windows lies with the framework's windows above the game's; :dialogs with the dialogs above every window; :over above the game's windows but under the framework's windows and dialogs; " \
                              ":hud with the HUD parts under the game's windows, such as the message box, and without its frame; it may change while the window shows, such as a chat " \
                              "that rests under the message box while closed and rises above the windows and dialogs open while it types" },
          :mouse => { :values => [:all, :parts, :none], :default => :all,
                      :doc => ":all takes the pointer on all of it, :parts only on its parts that take clicks or a right click, show a tooltip or scroll by the wheel and lets it through elsewhere, :none nowhere, " \
                              "such as a chat's log of recent lines while it is closed; it may change while the window shows" }
        }

        # The param of a window beside a game window that gives the two one cursor.
        JOIN = {
          :join => { :type => :bool, :default => false,
                     :doc => "with beside: a game window such as \"Window_TitleCommand\", or a window by #id one of whose parts follows a game window with game_window:, such as the title commands the framework draws, " \
                             "the two share one cursor with that game window: the arrow toward it or the pointer moving onto it hands it the keys, which it never takes as it opens, " \
                             "the arrow back or the pointer moving onto the game window hands them back, cancel does what it does in the game window, and L, R, Page Up and Page Down do nothing; " \
                             "a window or a dialog its handler opens hides both until it closes, and it then takes the keys back on the row that opened it" }
        }

        # The param of a dialog that leaves the roots below it their input.
        DIALOG_MODAL = {
          :modal => { :type => :bool, :default => true, :hidden => true,
                      :doc => "false leaves the roots below it their keys and clicks, as for a menu for the mouse alone; only the framework's own menus give it" }
        }

        # The events of a root.
        ROOT_EVENTS = { :open => "once it shows", :close => "why it closed: :cancel, :button, :hotkey, :script, :scene, :outside or the gate's answer" }

        # The event of a part that takes the pick of a list inside it without on_submit.
        SUBMIT_EVENT = { :submit => "a list inside it without on_submit: picked an item, nearest first: the item" }

        # The events of a window and a dialog.
        # The event of a root whose size changes.
        RESIZE_EVENT = { :resize => "its new size, [width, height], as it takes its first place and each time the player's drag or a snap to its sizes: changes it" }

        WINDOW_EVENTS = ROOT_EVENTS.merge(RESIZE_EVENT).merge(PAGE_EVENT).merge(SUBMIT_EVENT).merge(:cancel => "cancel reached it, told why: :cancel for the cancel key, Numpad 0, a gamepad's B or a right click, :outside for a click outside with close_outside:; a handler that takes no value works too; answering false keeps it open without the cancel sound, such as to ask first or to buzz while something runs")

        # Tells the engine's color of a color param: a color name stays a name, which the part finds
        # in the palette of its theme as it draws, and a game text color stays its number.
        #
        # @param value [Symbol, Integer, String, Array, nil] A color name, a game text color, "#RRGGBB"
        #   or [r, g, b(, a)].
        # @return [Symbol, Integer, Color, nil] The name, the number or the color, nil for the default.
        def self.color(value)
          case value
          when nil, :default then nil
          when Symbol, Integer then value
          when String then Color.new(value[1, 2].to_i(16), value[3, 2].to_i(16), value[5, 2].to_i(16))
          else Color.new(*value)
          end
        end

        # Tells a font size of a typography name in the player's preset.
        #
        # @param typo [Symbol] The name, such as :h6.
        # @return [Integer] The pixels.
        def self.typo_size(typo)
          Theme.typo_size(typo) || Style.const_get(TYPO_SIZE[typo])
        end

        # Tells the pixels a text draws in: its font_size:, at least one, else its typo:'s size.
        #
        # @param params [Hash] The text's params.
        # @return [Integer] The pixels.
        def self.text_px(params)
          params[:font_size] ? [params[:font_size], 1].max : typo_size(params[:typo] || :body1)
        end

        # Tells the pixels of units of spacing in the player's preset.
        #
        # @param units [Numeric] The units, also half ones.
        # @return [Integer] The pixels.
        def self.spacing(units)
          (units * Theme.spacing).round
        end

        # Turns room in units of spacing into the pixels of each side.
        #
        # @param value [Numeric, Array<Numeric>] The units for every side, [vertical, horizontal] or
        #   [top, right, bottom, left].
        # @return [Array<Integer>] Top, right, bottom and left in pixels.
        def self.sides(value)
          units = value.is_a?(Array) ? value : [value]
          units = units.size == 2 ? [units[0], units[1], units[0], units[1]] : (units.size == 4 ? units : units * 4)
          units.map { |each| spacing(each) }
        end

        # Turns a border: or a background:'s color into the engine's: false, :theme and :shade stay.
        #
        # @param value [Object] The value.
        # @return [Object] The engine's value.
        def self.look_color(value)
          value == false || value == :theme || value == :shade ? value : color(value)
        end

        # Turns the params every part takes into the engine's options.
        #
        # @param params [Hash] The params, live values read.
        # @return [Hash] The options.
        def self.common(params)
          options = { :visible => params[:visible] != false, :enabled => params[:disabled] != true }
          options[:id] = params[:id] if params[:id]
          options[:tooltip] = params[:tooltip].to_s if params[:tooltip]
          options[:help] = params[:help].to_s if params[:help]
          [:width, :height].each do |side|
            value = params[side]
            options[side] = value if value.is_a?(Integer)
            options[:grow] = 1 if value == :fill
          end
          options[:grow] = params[:grow] if params[:grow]
          options[:min_size] = params[:min_size] if params[:min_size]
          options[:max_size] = params[:max_size] if params[:max_size]
          options[:steady] = true if params[:steady]
          options[:align] = params[:align_self] if params[:align_self]
          options[:autofocus] = true if params[:autofocus]
          options[:area] = true if params[:area]
          options[:inert] = true if params[:inert]
          options[:context_menu] = !params[:context_menu].nil?
          options[:right_clicks] = !params[:on_right_click].nil?
          options[:theme] = Theme.carried(params[:theme])
          options[:outline] = color(params[:outline])
          options[:contrast] = params[:contrast]
          options[:margin] = sides(params[:margin]) unless params[:margin].nil?
          options[:padding] = sides(params[:padding]) unless params[:padding].nil?
          options[:padding_shrinks] = true if params[:padding_shrinks]
          options[:border] = look_color(params[:border]) unless params[:border].nil?
          options[:border_width] = params[:border_width] unless params[:border_width].nil?
          background = params[:background]
          unless background.nil?
            options[:background] = background.is_a?(Hash) ? { :color => look_color(background[:color]), :fade => background[:fade] } : look_color(background)
          end
          options
        end

        # Tells whether a part takes the window's page step and the pick of a list: it has on_page and
        # on_submit.
        #
        # @param params [Hash] The params.
        # @return [Hash] The option.
        def self.pages(params)
          result = { :page_step => !params[:on_page].nil?, :submits => !params[:on_submit].nil? }
          result[:page_hotkeys] = Array(params[:page_hotkeys]).map { |action| action.to_s } if params[:page_hotkeys]
          result
        end

        # Tells the game's extra buttons a part takes: those its on_button: gives a handler, each a
        # button symbol or the game hotkey that mirrors it; a game hotkey's bound key presses the
        # button too.
        #
        # @param params [Hash] The params.
        # @return [Hash] The options, :extra_buttons and :button_hotkeys ({ "Z" => action }).
        def self.buttons(params)
          taken = (params[:on_button] || {}).reject { |_key, handler| handler.nil? }.keys
          buttons = []
          hotkeys = {}
          taken.each do |key|
            button = GameHotkeys.extra_button(key) || key
            buttons << button.to_s.upcase
            hotkeys[button.to_s.upcase] = key.to_s if GameHotkeys.extra_button(key)
          end
          hotkeys.empty? ? { :extra_buttons => buttons } : { :extra_buttons => buttons, :button_hotkeys => hotkeys }
        end

        # Tells the button a select's button: names for its menu: a Game Hotkey that mirrors a button
        # as it is, which the menu reads by the hotkey's key while it is bound, else the game's button.
        #
        # @param value [Symbol, nil] The button or the hotkey.
        # @return [Symbol, nil] The game's button, such as :Z, or the hotkey; nil for none.
        def self.select_button(value)
          return nil unless value

          GameHotkeys.extra_button(value) ? value : value.to_s.upcase.to_sym
        end

        # Turns a root's params into the engine's options.
        #
        # @param params [Hash] The params.
        # @return [Hash] The options.
        def self.root(params)
          options = common(params).merge(pages(params)).merge(:movable => params[:movable] != false, :layer => true)
          options[:shown_in] = params[:shown_in] if params[:shown_in]
          options[:place_name] = params[:place_name].to_s if params[:place_name]
          options[:if] = params[:if] if params[:if]
          options[:opened_from] = params[:opened_from] if params[:opened_from]
          options
        end

        # Turns a window's or a dialog's params into the engine's options.
        #
        # @param params [Hash] The params.
        # @return [Hash] The options.
        def self.window(params)
          options = root(params).merge(buttons(params))
          options.merge!(:title => params[:title].nil? ? nil : params[:title].to_s, :closable => params[:closable] != false,
                         :resizable => params[:resizable] || false, :close_outside => params[:close_outside] == true, :cancel_home => params[:cancel_home] == true,
                         :captures => params[:captures] == :typing ? :typing : params[:captures] != false, :declared_hotkey => params[:hotkey] || false,
                         :shoulders => params[:shoulders] == :tabs ? :tabs : false, :menu => params[:menu] == true, :frame => params[:frame] != false && params[:layer] != :hud,
                         :under_windows => params[:layer] == :hud, :mouse => HUD_MOUSE[params[:mouse] || :all])
          options[:width] = Graphics.width if params[:width] == :screen
          options[:height] = Graphics.height if params[:height] == :screen
          options.update(:captures => false, :joined => true) if params[:join]
          options[:modal] = false if params[:modal] == false
          options[:back_opacity] = Component::OPAQUE if params[:opaque] == true
          options[:sizes] = size_lists(params) if params[:sizes]
          options[:title_note] = params[:title_note].to_s if params[:title_note]
          options
        end

        # Turns a root's sizes: into the lists the layout snaps to, by the edge they apply on, "" for
        # a root along no edge; a lambda that takes an edge is asked once for each edge the root may
        # lie along.
        #
        # @param params [Hash] The root's params.
        # @return [Hash{String => Array}] The lists, each size [width, height, name or nil].
        def self.size_lists(params)
          given = params[:sizes]
          edges = Array(params[:edges] || params[:dock]).map { |edge| edge.to_sym }
          return { "" => size_list(given, params[:resizable]) } unless given.respond_to?(:call)
          return { "" => size_list(given.arity == 0 ? given.call : given.call(nil), params[:resizable]) } if given.arity == 0 || edges.empty?

          lists = {}
          edges.each { |edge| lists[edge.to_s] = size_list(given.call(edge), params[:resizable]) }
          lists
        end

        # Turns one list of sizes into the layout's: [width, height, name or nil] each, a plain number
        # a width, or a height with resizable: :height, its other side 0 and so free.
        #
        # @param list [Array] The sizes, each [width, height], [width, height, name] or a number.
        # @param resizable [Object] The root's resizable:.
        # @return [Array<Array>] The sizes.
        def self.size_list(list, resizable)
          Array(list).map do |size|
            next(resizable == :height ? [0, size.to_i, nil] : [size.to_i, 0, nil]) if size.is_a?(Numeric)

            [size[0].to_i, size[1].to_i, size[2].nil? ? nil : size[2].to_s]
          end
        end

        # Tells the scenes a HUD hides in unless its shown_in: names its scenes: the title and the game
        # over.
        #
        # @return [Array] The scenes.
        def self.hud_scenes
          [:Scene_Title, :Scene_Gameover].select { |name| Object.const_defined?(name) }.map { |name| Object.const_get(name) }
        end

        # Tells the text of a list's item.
        #
        # @param text [Proc, Symbol, nil] The list's text: param.
        # @param item [Object] The item.
        # @return [String] The text.
        def self.item_text(text, item)
          value = case text
                  when Proc then text.call(item)
                  when Symbol then item.__send__(text)
                  else item
                  end
          value.to_s
        end

        # Tells a list's row of an item: its row: answer, the item itself when it is a row, else its
        # text, with an icon and a right text where the list gives them.
        #
        # @param params [Hash] The list's params.
        # @param item [Object] The item.
        # @return [String, Hash] The row.
        def self.list_row(params, item)
          return per_item(params[:row], item) if params[:row]
          return item if item.is_a?(Hash) && (params[:text].nil? || heading_row?(item))

          text = item_text(params[:text], item)
          return text if params[:icon].nil? && params[:right].nil?

          row = { :text => text }
          row[:icon] = per_item(params[:icon], item) if params[:icon]
          row[:right] = per_item(params[:right], item).to_s if params[:right]
          row
        end

        # The height of a card with a picture, which takes its card's width at 16:9 above the card's
        # texts: the mod browser's card in three columns.
        CARD_HEIGHT = 192

        # The height of a card without a picture: its name and two lines, the last of them two lines
        # long, within the card's room.
        TEXT_CARD_HEIGHT = 102

        # The lines a card's last line wraps to, such as a summary.
        CARD_WRAP = 2

        # Room between two cards.
        CARD_GAP = 8

        # The band across a blurred card picture, as the mod browser marks a spoiler.
        SPOILER_TEXT = "Spoiler"

        # Turns a card list's rows into cards: each row a Hash with its lines, so it draws as a card
        # on its dark plate, its last line wrapped to CARD_WRAP lines, a blurred picture marked
        # SPOILER_TEXT unless it has a label of its own.
        #
        # @param params [Hash] The list's params.
        # @param items [Array] The items, one for each row.
        # @param rows [Array<String, Hash>] The rows.
        # @return [Array<Hash>] The cards.
        def self.card_rows(params, items, rows)
          rows.each_with_index.map do |row, place|
            row = { :text => row.to_s } unless row.is_a?(Hash)
            next row if heading_row?(row)

            { :lines => [], :plate => true, :wrap_lines => CARD_WRAP }.merge(picture_look(params, items[place], row))
          end
        end

        # Turns the rows of a list of rows that show pictures or lines into rows with lines, so each
        # draws its picture at its left, its name and its lines beside it; the other rows stay.
        #
        # @param params [Hash] The list's params.
        # @param items [Array] The items, one for each row.
        # @param rows [Array<String, Hash>] The rows.
        # @return [Array<String, Hash>] The rows.
        def self.pictured_rows(params, items, rows)
          return rows unless params[:picture] || params[:lines] || rows.any? { |row| lined_row?(row) }

          rows.each_with_index.map do |row, place|
            next row if heading_row?(row)

            row = picture_look(params, items[place], row.is_a?(Hash) ? row : { :text => row.to_s })
            lined_row?(row) ? { :lines => [], :picture_at => :left }.merge(row) : row
          end
        end

        # Tells whether a row shows a picture or lines under its name.
        #
        # @param row [String, Hash] The row.
        # @return [Boolean] Whether it does.
        def self.lined_row?(row)
          row.is_a?(Hash) && (row[:picture].is_a?(Hash) || row[:lines].is_a?(Array))
        end

        # Gives a row an item's picture: and lines: and the list's picture_width:,
        # where the row has none of its own, a blurred picture marked SPOILER_TEXT unless it has a
        # label of its own.
        #
        # @param params [Hash] The list's params.
        # @param item [Object] The row's item.
        # @param row [Hash] The row.
        # @return [Hash] The row.
        def self.picture_look(params, item, row)
          row = row.merge(:picture => per_item(params[:picture], item)) if params[:picture]
          row = row.merge(:lines => Array(per_item(params[:lines], item))) if params[:lines]
          picture = row[:picture]
          return row unless picture.is_a?(Hash)

          row = row.merge(:picture => { :label => SPOILER_TEXT }.merge(picture)) if picture[:blur]
          row = row.merge(:picture_width => params[:picture_width]) if params[:picture_width] && !row.key?(:picture_width)
          row
        end

        # Tells the height of a list's cards: a share of its height: by its lines of cards, else a
        # card's height with a picture across its top or without.
        #
        # @param params [Hash] The list's params.
        # @param rows [Array<Hash>] The cards.
        # @return [Integer] The pixels.
        def self.card_height(params, rows)
          return params[:height] / card_lines(params) if params[:height].is_a?(Integer)

          rows.any? { |row| row[:picture] && row[:picture_at] != :left } ? CARD_HEIGHT : TEXT_CARD_HEIGHT
        end

        # Tells how many lines of cards a list shows before it scrolls: its rows_shown: count, else its
        # most_rows:, else 2.
        #
        # @param params [Hash] The list's params.
        # @return [Integer] The lines.
        def self.card_lines(params)
          params[:rows_shown].is_a?(Integer) ? params[:rows_shown] : params[:most_rows] || 2
        end

        # Tells the height of a list's rows with lines: as high as the highest row's picture at its
        # left, 16:9 of its width, or its name and lines, with the card's room around them.
        #
        # @param rows [Array<String, Hash>] The rows.
        # @return [Integer] The pixels.
        def self.lined_height(rows)
          rows.map do |row|
            next 0 unless lined_row?(row)

            picture = row[:picture].is_a?(Hash) ? (row[:picture_width] || List::PICTURE_BESIDE).to_i * 9 / 16 : 0
            [List::CARD_TEXT_ROW + List::CARD_NOTE_ROW * Array(row[:lines]).size, picture].max + 2 * List::CARD_INSET
          end.max
        end

        # Tells the height of a list's rows with avatars in their cells: the highest avatar's, with
        # the room a row keeps above and below it.
        #
        # @param rows [Array<String, Hash>] The engine's rows.
        # @return [Integer] The pixels, 0 without an avatar.
        def self.avatar_height(rows)
          return 0 unless rows.any? { |row| row.is_a?(Hash) && row[:cells] }

          rows.map do |row|
            cells = row.is_a?(Hash) ? Array(row[:cells]) : []
            cells.map { |cell| cell.is_a?(Hash) && cell[:avatar].is_a?(Hash) ? cell[:avatar][:height].to_i + 2 * List::AVATAR_ROOM : 0 }.max.to_i
          end.max.to_i
        end

        # The items list_items kept last, after the items:, filter: and no_match: it kept them by;
        # nil once listed_items took them.
        @listed = nil

        # Tells the items a list shows: those its filter: keeps, as a table's filter: keeps them, an
        # item a search cannot find (a row of search: false or a heading) always, and after them the
        # dim row of its no_match: once the filter left out every item it asked about.
        #
        # @param params [Hash] The list's params.
        # @return [Array] The items.
        def self.list_items(params)
          items = Array(params[:items])
          filter = params[:filter]
          return items unless filter

          found = false
          left_out = false
          kept = items.select do |item|
            next true if item.is_a?(Hash) && (item[:search] == false || !item[:heading].nil?)

            keep = per_item(filter, item) ? true : false
            keep ? found = true : left_out = true
            keep
          end
          kept += [{ :text => params[:no_match].to_s, :color => :dim, :faint => true, :disabled => true, :search => false }] unless found || !left_out || params[:no_match].nil?
          @listed = [params[:items], filter, params[:no_match], kept]
          kept
        end

        # Tells the items list_items kept last for a list's params, as a render works out its
        # options just before it binds the list's cursor, else keeps them anew.
        #
        # @param params [Hash] The list's params.
        # @return [Array] The items.
        def self.listed_items(params)
          listed = @listed
          @listed = nil
          return list_items(params) unless listed && listed[0].equal?(params[:items]) && listed[1].equal?(params[:filter]) && listed[2].equal?(params[:no_match])

          listed[3]
        end

        # Tells the labels of all a list's items, kept or not, which size the labels' column of a list
        # with filter:, so the filter never moves it.
        #
        # @param params [Hash] The list's params.
        # @return [Array<String, nil>, nil] The labels, nil for an item without one; nil while no item
        #   has one.
        def self.list_labels(params)
          items = Array(params[:items])
          return nil unless items.any? { |item| labelled?(list_row(params, item)) }

          items.map do |item|
            row = list_row(params, item)
            row[:label] if row.is_a?(Hash)
          end
        end

        # Tells whether a row has a label.
        #
        # @param row [String, Hash] The row.
        # @return [Boolean] Whether it has.
        def self.labelled?(row)
          row.is_a?(Hash) && !row[:label].nil?
        end

        # Turns a list's items into the engine's rows: a heading row's text becomes its heading, a
        # row's check: its box, an item's toggles: join its row, and with reorder: each row gets its
        # group, its own group: or else the heading above it, so a row moves only among the rows
        # under the same heading.
        #
        # @param params [Hash] The list's params.
        # @param items [Array] The items.
        # @return [Array<String, Hash>] The rows.
        def self.list_rows(params, items)
          section = 0
          items.map do |item|
            row = list_row(params, item)
            if heading_row?(row)
              section += 1
              next engine_heading(row)
            end

            row = { :text => row.to_s } if !row.is_a?(Hash) && (params[:toggles] || params[:reorder])
            row = engine_box(row) if row.is_a?(Hash) && row.key?(:check)
            row = row.merge(:cells => Array(row[:cells]).map { |cell| engine_cell(cell) }) if row.is_a?(Hash) && row.key?(:cells)
            row = row.merge(:toggles => per_item(params[:toggles], item)) if params[:toggles]
            if params[:reorder]
              group = params[:group] ? per_item(params[:group], item) : row[:group]
              row = row.merge(:group => group.nil? ? [:section, section] : group)
            end
            row
          end
        end

        # Turns a row's check: into the engine's box: true or false draws the box, nil none.
        #
        # @param row [Hash] The row.
        # @return [Hash] The engine's row.
        def self.engine_box(row)
          boxed = row.reject { |key, _value| key == :check }
          row[:check].nil? ? boxed : boxed.merge(:checked => row[:check] ? true : false)
        end

        # Turns a cell of a row's cells: into the engine's: a text stays, a Hash's avatar: becomes the
        # engine's avatar and its typo: its font size.
        #
        # @param cell [String, Hash] The cell: a text, or { text:, color:, typo:, align:, icons:, avatar: }.
        # @return [String, Hash] The engine's cell.
        def self.engine_cell(cell)
          return cell.to_s unless cell.is_a?(Hash)

          cell = cell.merge(:avatar => cell_avatar(cell[:avatar])) if cell[:avatar].is_a?(Hash)
          return cell unless cell[:typo]

          cell.reject { |key, _value| key == :typo }.merge(:font_size => typo_size(cell[:typo]))
        end

        # Tells whether a row is a heading.
        #
        # @param row [String, Hash] The row.
        # @return [Boolean] Whether it is.
        def self.heading_row?(row)
          row.is_a?(Hash) && (row[:heading] == true || row[:heading].is_a?(String))
        end

        # Turns a heading row { text:, heading: true } into the engine's, whose heading holds its
        # text.
        #
        # @param row [Hash] The row.
        # @return [Hash] The engine's row.
        def self.engine_heading(row)
          return row unless row[:heading] == true

          row.reject { |key, _value| key == :heading || key == :text }.merge(:heading => row[:text].to_s)
        end

        # Answers a per-item param for an item: a lambda's answer, or the item's method the Symbol
        # names.
        #
        # @param given [Proc, Symbol] The param.
        # @param item [Object] The item.
        # @return [Object] The answer.
        def self.per_item(given, item)
          given.is_a?(Proc) ? given.call(item) : item.__send__(given)
        end

        # Wires a root's open and close to the layer.
        #
        # @param part [Object] The layer's part of the root.
        def self.wire_root(part)
          part.engine.on(:open) { Layer.dispatch(part, :on_open, []) }
          part.engine.on(:close) { |why| Layer.root_closed(part, why) }
          part.engine.on(:resize) { |width, height| Layer.root_resized(part, [width, height]) }
          wire_page(part)
          wire_submit(part)
        end

        # Opens a part's context menu where C#'s tree tells it to, tells its on_right_click of a right
        # click on it, and its on_focus and on_blur as the focus moves onto it and leaves it.
        #
        # @param part [Object] The layer's part.
        def self.wire_context(part)
          part.engine.on(:context) { |x, y, right| Layer.open_context(part, x, y, right == true) }
          part.engine.on(:right_click) { Layer.dispatch(part, :on_right_click, []) }
          part.engine.on(:focus) { Layer.dispatch(part, :on_focus, []) }
          part.engine.on(:blur) { Layer.dispatch(part, :on_blur, []) }
        end

        # Hands the window's page step C#'s tree tells a part to its on_page, and one of the game's
        # extra buttons to its on_button.
        #
        # @param part [Object] The layer's part.
        def self.wire_page(part)
          part.engine.on(:page) { |step, _pad| Layer.dispatch(part, :on_page, [step]) }
          part.engine.on(:button) { |name| Layer.press_button(part, name) }
        end

        # Hands the pick of a list inside a part that C#'s tree sends up to it to its on_submit.
        #
        # @param part [Object] The layer's part.
        def self.wire_submit(part)
          part.engine.on(:submit) { |row, list| Layer.submit_up(part, row, list) }
        end

        # Hands a click on a part that only the mouse presses to its on_click, when it has one as it
        # is made, so a part without one lets the pointer through in a hud.
        #
        # @param part [Object] The layer's part.
        def self.wire_click(part)
          part.engine.on(:click) { Layer.dispatch(part, :on_click, []) } if part.node.params[:on_click]
        end

        # Has cancel ask a window's on_cancel before it closes the window, while it has one, telling
        # it why, so the engine closes a window without one at once; a joined window does what cancel
        # does in its game window instead and stays.
        #
        # @param part [Object] The layer's part of the window.
        def self.follow_cancel(part)
          wanted = !part.node.params[:on_cancel].nil? || part.node.params[:join] == true
          return if wanted == part.engine.listens?(:cancel)

          wanted ? part.engine.on(:cancel) { |why| part.node.params[:join] ? Layer.join_cancel(part) : Layer.ask(part, :on_cancel, [why || :cancel]) } : part.engine.off(:cancel)
        end

        Declarations.define(:window,
                            :summary => "A window that holds the game's buttons while it is open. UI.open opens a component whose top part is one.",
                            :args => [:title], :root => :open, :content => true, :params => ROOT.merge(WINDOW_PLACE).merge(WINDOW).merge(TITLE_NOTE).merge(FRAME).merge(WINDOW_LAYER).merge(JOIN).merge(COVER).merge(BUTTONS),
                            :events => WINDOW_EVENTS,
                            :keys => "the game's cancel key and Numpad 0 step back: out of a paper the keys entered, with cancel_home: to the part it opened on, then on_cancel is asked, then it closes; " \
                                     "Q and W reach the nearest on_page from the focus upward; Page Up and Page Down page the focused list; Tab steps the tabs " \
                                     "nearest the focus, or goes into its first text field and back; its hotkey: closes it; " \
                                     "Shift, A, S and D (the game's buttons :a, :x, :y and :z) reach the nearest on_button: from the focus upward",
                            :pad => "B as cancel; the shoulders step the tabs in view that show two or more, else reach on_page, else page the focused list",
                            :mouse => "as mouse: says; a right click steps back as cancel does, but on a part with on_right_click: or whose context menu has choices; Alt-drag moves it; Alt double-click puts it back",
                            :make => lambda { |options| Window.new(options) }, :options => lambda { |params| window(params) },
                            :wire => lambda { |part| wire_root(part) }, :follow => lambda { |part| follow_cancel(part); Layer.follow_join(part) })

        Declarations.define(:dialog,
                            :summary => "A window over whatever opened it; the windows under it keep their look but take no input while it is open.",
                            :args => [:title], :root => :open, :content => true,
                            :params => ROOT.merge(WINDOW_PLACE).merge(WINDOW).merge(BUTTONS).merge(COVER).merge(DIALOG_MODAL), :events => WINDOW_EVENTS,
                            :keys => "as window", :pad => "as window", :mouse => "as window",
                            :make => lambda { |options| Dialog.new(options) }, :options => lambda { |params| window(params) },
                            :wire => lambda { |part| wire_root(part) }, :follow => lambda { |part| follow_cancel(part) })

        # How a hud comes and goes, by the names enter: and leave: take.
        HUD_MOTIONS = [:fade, :slide, :move]

        # What a hud's mouse: names, as the engine's root takes it.
        HUD_MOUSE = { :parts => :parts, :all => true, :none => false }

        # What a hud's at: names to lay its parts where the game places the windows they draw.
        GAME_WINDOW_PLACE = :game_window

        # The side of a character a root that follows it lies on, by the names a mod gives, and the
        # corner places above and below it a bubble with a pin hangs from (Root::CORNER_PLACES).
        FOLLOW_SIDES = { :top => :above, :bottom => :below, :middle => :middle, :left => :left, :right => :right,
                         :top_right => :above_right, :top_left => :above_left, :bottom_right => :below_right, :bottom_left => :below_left }

        # The hiding of hide_while: :top_message, asked every frame.
        TOP_MESSAGE = lambda { Game.top_message? }

        # The hiding of hide_while: true.
        ALWAYS_HIDDEN = lambda { true }

        # The params of a hud that follows a map character.
        FOLLOW = {
          :follow => { :type => :character,
                       :doc => "the map character it lies beside, above the map's pictures and the screen's tone and flash; it hides while the character is gone, see-through or on another map, and shows over a CG; huds that follow one tile stack upward in the order they opened; with shown_in: naming a menu scene that draws the map on behind its windows, it shows on that map too; anchor:, dock: and at: give way, and it does not move with Alt" },
          :side => { :values => [:top, :bottom, :middle, :left, :right], :default => :top,
                     :doc => "with follow:, over the character's head, under its feet, on it, or beside it at its left or right, its middle about the height of the character's head" },
          :flip => { :type => :bool, :default => false, :doc => "with follow:, it takes the other side where its own leaves the screen or a HUD that stays put covers it even moved along that side by up to 40 pixels of a 1280x960 screen, or where the screen's edge and the boxes before it would push it more than 40 pixels of a 1280x960 screen from its character and the other side pushes it less: the bottom for the top, the right for the left, and back" },
          :sides => { :type => :array,
                      :doc => "with follow:, the sides of the character it may take, such as [:left, :right, :top, :bottom], in place of side: and flip:: it takes the one that covers the fewest other characters " \
                              "among those on the screen, clear of the HUDs that stay put and moved no more than 40 pixels of a 1280x960 screen, each judged where it would lie moved off the HUDs and the figures drawn there, the earlier on a tie, and keeps it while it stays so; " \
                              "a bubble with pin: also takes :top_right, :top_left, :bottom_right and :bottom_left, above or below the character with its body stretching right or left of its pin" },
          :preferred_side => { :values => [:top, :bottom, :left, :right, :top_right, :top_left, :bottom_right, :bottom_left],
                               :doc => "with sides:, the side among them it takes where that side lies clear as sides: judges it, or where no side does, such as the side the one before it took; else it picks among the clear sides as without it" },
          :on_screen => { :type => :bool, :default => false, :doc => "with follow:, it slides back onto the screen whole at the screen's edges" },
          :lift => { :type => :int,
                     :doc => "with follow:, the pixels of the character above its feet its side lies at, in place of the top of the character's frame, such as just above the head of a figure shorter than its frame; they grow with the map's zoom" },
          :stacking => { :type => :bool, :default => false,
                         :doc => "with follow:, it moves off the huds with stacking: placed before it that it would overlap, up over them on the top side, or down under them where up would leave the screen, and down under them on the bottom, as the nameplates of games stack, so each stays readable" }
        }

        # Turns a hide_while: into the engine's hiding, asked every frame.
        #
        # @param value [Proc, Boolean, Symbol, nil] A lambda, true, false or :top_message.
        # @return [Proc, nil] The hiding, nil for none.
        def self.hiding(value)
          case value
          when :top_message then TOP_MESSAGE
          when true then ALWAYS_HIDDEN
          when Proc then value
          end
        end

        # The param of the frames a root's coming and going take.
        MOTION_FRAMES = { :type => :frames,
                          :doc => "the frames its coming and its going take, one number for both or [in, out], such as [15, 30], or [nil, 1] to come in the look's frames and go at once; the look's fade frames by default, 12 in the built-in looks" }

        # Turns a hud's params into the engine's options: a box that never takes the keys, faded,
        # hidden by hide_while:, in the map's band while it follows one; one in the notices'
        # layer gives room first in a full zone.
        #
        # @param params [Hash] The params.
        # @return [Hash] The options.
        def self.hud(params)
          layer = params[:layer] || :hud
          options = root(params).merge(:under_windows => layer == :hud, :resizable => params[:resizable] || false, :fade => params[:fade] != false,
                                       :mouse => HUD_MOUSE[params[:mouse] || :parts], :hide_while => hiding(params[:hide_while]), :gives_room => layer == :notices,
                                       :frame => params[:frame] != false, :enter_motion => params[:enter] || :fade, :leave_motion => params[:leave],
                                       :motion_frames => params[:motion_frames], :elevation => 1, :quiet_close => params[:quiet_close] == true,
                                       :plate_opacity => params[:plate_opacity])
          options.merge!(:hidden_in => params[:shown_in] ? nil : hud_scenes, :aside => true, :keep => true)
          options.merge!(:layout => :absolute, :frame => false, :movable => false, :resizable => false, :over_cg => true) if params[:at] == GAME_WINDOW_PLACE
          options[:sizes] = size_lists(params) if params[:sizes]
          options[:neighbor_gap] = params[:neighbor_gap].to_i if params[:neighbor_gap]
          options[:link] = params[:link] if params[:link]
          return options if params[:follow].nil?

          options.merge(:follow => params[:follow], :side => FOLLOW_SIDES[params[:side] || :top], :sides => follow_sides(params), :preferred_side => FOLLOW_SIDES[params[:preferred_side]],
                        :flip => params[:flip] == true, :on_screen => params[:on_screen] == true, :lift => params[:lift], :stacking => params[:stacking] == true,
                        :movable => false, :resizable => false)
        end

        # Reads the sides: a root that follows a character may take, as the engine names them.
        #
        # @param params [Hash] The params.
        # @return [Array<Symbol>, nil] The sides, nil without sides:.
        def self.follow_sides(params)
          params[:sides] ? Array(params[:sides]).map { |side| FOLLOW_SIDES[side] }.compact : nil
        end

        Declarations.define(:hud,
                            :summary => "A box over the map or the battle that never takes the keys, or one that follows a map character. " \
                                        "UI.show shows a component whose top part is one.",
                            :root => :show, :content => true,
                            :params => ROOT.merge(:shown_in => { :type => :scenes,
                                                                 :doc => "the only scenes it shows in; elsewhere it fades out without closing and keeps its place; without it, it hides on the title and the game over" },
                                                  :at => { :kind => :live, :type => :place,
                                                           :doc => "an exact spot [x, y] on the screen instead of its zone, rarely needed; a lambda is read every frame, and it jumps to a new spot the frame the answer changes; " \
                                                                   ":game_window in a component of UI.replace_window lays each part directly in it where the game places the window that part draws, " \
                                                                   "its own game_window: or the first inside it, moved into the band of the framework's screen, without a frame, not moved with Alt and shown over a CG as the game's windows; " \
                                                                   "a replaced window in a viewport, such as the battle's band, cuts the parts to the viewport's rectangle and hides them while the viewport hides" },
                                                  :box => { :values => [:bottom, :art],
                                                            :doc => "with at: :game_window, :bottom lays the game's whole screen at the bottom middle of the framework's, so the windows keep their places to one another " \
                                                                    "at every UI Size, such as a list right above the battle's band; :art lays it over the whole screen as the game's art lies, each window " \
                                                                    "keeping its place on the art: flush with an edge it stays flush, in the middle it stays in the middle, else its start keeps its place, " \
                                                                    "and a window right under another stays joined to it; by default each window moves into the band in the screen's middle" },
                                                  :anchor => { :values => ZONES, :default => :top_left,
                                                               :doc => "the zone of the screen it stacks in with the other parts there, by order: and then the load order of their mods" },
                                                  :dock => { :values => EDGES, :doc => "the edge of the screen it takes the whole length of, such as a boss strip; the zones keep clear of it" },
                                                  :edges => { :type => :symbols,
                                                              :doc => "with dock:, the edges the player may move it to with Alt: it docks at its own size, in the middle of its edge or where the player left it, " \
                                                                      "and claims the band of its height (at the top or bottom) or width along the whole edge, which the zones keep clear of; " \
                                                                      "it moves to another of these edges once the pointer lies 8 px nearer it and that edge's sizes: hold its size, and never floats free; " \
                                                                      "while Alt is held its band shows tinted" },
                                                  :order => { :type => :int, :default => 0, :doc => "its place in its zone's stack, lower nearer the edge; notices are 100" },
                                                  :link => { :type => :character,
                                                             :doc => "a map character a thin line in the theme's edge color runs to from its edge, up or down to the character's feet and across to its side, " \
                                                                     "such as from a box to the character it speaks for; it shows while the character shows" },
                                                  :column => { :type => :id,
                                                               :doc => "the name of a column UI.column defined, which it joins as it shows: the column stacks its huds down from its spot, the newest on top, " \
                                                                       "and one that leaves keeps its place until its leave: ends; anchor:, dock: and at: give way, and it does not move with Alt; " \
                                                                       "a name no UI.column defined leaves it at its own place, logged" },
                                                  :layer => { :values => [:hud, :over, :notices], :default => :hud,
                                                              :doc => ":hud lies under the game's windows, :over above them, :notices above every window and dialog with the notices, such as a notice of your own; "                                                                       "in a zone too full for its parts, a hud in :notices shrinks to its min_size: first" },
                                                  :resizable => { :values => [false, true, :width, :height], :default => false, :doc => "the player resizes it with Alt" },
                                                  :sizes => { :type => :sizes, :doc => SIZES_DOC },
                                                  :neighbor_gap => { :type => :int,
                                                                     :doc => "with sizes: and anchor:, the least pixels it keeps from a hud of another zone in its row whose rows it shares: " \
                                                                             "a size that would end nearer is not offered, the first always is, while both lie in their zones; " \
                                                                             "a kept size shows as the widest offered and comes back once it is offered again" },
                                                  :hide_while => { :type => :while,
                                                                   :doc => "asked every frame: while it answers true it fades out without closing, keeps its place and frees its room in its zone; :top_message hides it while the game's message shows at the top of the screen" },
                                                  :mouse => { :values => HUD_MOUSE.keys, :default => :parts,
                                                              :doc => ":parts takes the pointer only on its parts that take clicks or a right click, show a tooltip or scroll by the wheel, such as a long text, and lets it through elsewhere, :all on all of it, :none nowhere, such as a line of info" },
                                                  :fade => { :type => :bool, :default => true, :doc => "it comes and goes by enter: and leave: as it shows and hides; false shows and hides it at once" },
                                                  :enter => { :values => HUD_MOTIONS, :default => :fade,
                                                              :doc => "how it comes as it shows: :fade fades it in; :slide also slides it in from beyond the screen's edge at its zone as it fades in, as a toast does: " \
                                                                      "the top left, left and bottom left from the left, the top from above, the bottom and the center from below, one at a spot from the edge nearest it; :move slides it so without fading" },
                                                  :leave => { :values => HUD_MOTIONS, :doc => "how it goes as it hides or closes, the way enter: comes reversed: out there by :slide or :move; enter:'s by default" },
                                                  :motion_frames => MOTION_FRAMES,
                                                  :frame => { :type => :bool, :default => true,
                                                              :doc => "false draws neither its frame nor its background and keeps no room for them, so only what it holds shows, such as a notice that is all its alert" },
                                                  :quiet_close => { :type => :bool, :default => false,
                                                                    :doc => "a script closing it in a frame confirm or cancel went down leaves that press to the game, for a hud no press closes, such as a nameplate taken off as its character leaves reach; " \
                                                                            "by default that press stays away from the scene to the frame's end, as it may have closed the hud" }).merge(PLATE_OPACITY).merge(FOLLOW),
                            :events => ROOT_EVENTS.merge(RESIZE_EVENT), :keys => "none: cancel, the arrows and confirm stay the game's, also after a click on its buttons",
                            :mouse => "as mouse: says: clicks on its buttons, while the pointer passes through the rest; Alt-drag moves it",
                            :make => lambda { |options| Box.new(options) },
                            :options => lambda { |params| hud(params) },
                            :wire => lambda { |part| wire_root(part) })

        Declarations.define(:popover,
                            :summary => "A framed box beside a part or the pointer, over the window it lies in, such as more about a slot.",
                            :content => true, :detached => true,
                            :params => { :target => { :type => :target, :required => true, :doc => "the part it sits next to, or :pointer for where the pointer is as it opens" },
                                         :side => { :values => SIDES, :default => :bottom, :doc => "the side of target: it sits on, lined up with its left edge or its top" },
                                         :open => { :type => :bool, :default => false, :doc => "it opens as this turns true and closes as it turns false" },
                                         :bind => { :kind => :bind, :doc => "a state that holds whether it is open, both ways, instead of open:" },
                                         :close_outside => { :type => :bool, :default => true, :doc => "a click outside closes it" },
                                         :flip => { :type => :bool, :default => true, :doc => "it takes the other side where its own has no room" },
                                         :z => { :type => :int, :doc => "which root lies above which within the dialogs' band, 0 by default" } },
                            :events => { :close => "why it closed: :cancel, :outside, :script or :scene" },
                            :keys => "it takes the keys while open; cancel closes it and the focus goes back to target:", :pad => "B closes it",
                            :mouse => "a click outside closes it",
                            :make => lambda { |options| Box.new(options) },
                            :options => lambda do |params|
                              common(params).merge(:layer => true, :captures => true, :closable => true, :close_outside => params[:close_outside] != false,
                                                   :beside_side => params[:side] || :bottom, :beside_flip => params[:flip] != false, :movable => false,
                                                   :elevation => 2)
                            end,
                            :wire => lambda { |part| part.engine.on(:close) { |why| Placement.popover_closed(part, why) } },
                            :follow => lambda { |part| Placement.follow_popover(part) })

        # The spacings a stack takes, in half units, so a column of sections can keep the room between
        # them that the game's own pages have, and a quarter unit, 1 px, such as between thin bars.
        STACK_SPACINGS = [0, 0.25] + (1..12).map { |halves| halves.even? ? halves / 2 : halves / 2.0 }

        Declarations.define(:stack,
                            :summary => "Parts in a column, in a row with row: true, over one another with layered: true, or as the game lays out its windows with game:.", :content => true,
                            :events => PAGE_EVENT.merge(SUBMIT_EVENT),
                            :params => { :row => { :type => :bool, :default => false, :doc => "true lays its parts out in a row" },
                                         :layered => { :type => :bool, :default => false,
                                                       :doc => "true lays its parts over one another, each as wide as the stack, the later over the earlier, at its top, with justify: :end at its bottom or with justify: :center in its middle, " \
                                                               "such as a key help over the corner of a list or a question over the middle of a screen" },
                                         :game => { :type => :array,
                                                    :doc => "the places on the game's 640x480 screen of the game windows its parts draw, one per part in order, each [x, y, width, height], [x, y, width, height, true] for one that lies over the others, " \
                                                            "[x, y, width, height, :joined] for one with no gap to the part under it, [x, y, width, height, :help] for a help, both for a help right on the tabs: " \
                                                            "the places are cut into bands and columns along lines no window crosses and each part takes its own size there, so a part that hides closes its gap, and columns the game ends at the right edge of the parts around them end there too; " \
                                                            "one over the others keeps its place as the game lines it up, flush with an edge or in the middle, the stack growing by its padding under one flush with the bottom edge, so what it holds lines up with theirs; " \
                                                            "one in the middle or as high as the game's screen lies in the room the helps leave, no larger than it, never makes the stack larger while parts lie among the others, and shows whole rows only where what it holds asks (contents whole_rows:)" },
                                         :spacing => { :values => STACK_SPACINGS, :default => 2, :doc => "room between its parts, 4 px a unit, also half a unit such as 2.5, or 0.25 for 1 px" },
                                         :gap => { :type => :int,
                                                   :doc => "room between its parts in pixels, in place of spacing:, for a gap a measure in pixels gives, such as one C# counts a size with; " \
                                                           "it stays at any spacing unit of the look; below 0 its parts lie over each other by that much, such as a line of text right under another whose font leaves empty rows above and below its letters" },
                                         :justify => { :values => [:start, :center, :end, :space_between], :default => :start, :doc => "where its parts sit along it when room is left" },
                                         :wrap => { :type => :bool, :default => false, :doc => "a row goes on in a new line when full" },
                                         :tail => { :type => :bool, :default => false,
                                                    :doc => "a column keeps its newest parts: it lays them out from its bottom and leaves out from the top what its height does not hold, a wrapped text its first lines first, such as status lines or a log" } }.merge(BUTTONS),
                            :make => lambda { |options| Stack.new(options) },
                            :options => lambda do |params|
                              justify = params[:justify] == :space_between ? :between : (params[:justify] || :start)
                              common(params).merge(pages(params)).merge(buttons(params)).merge(:layout => params[:game] ? :game : (params[:layered] ? :layered : (params[:row] ? :row : :column)), :gap => params[:gap] || spacing(params[:spacing] || 2),
                                                                        :game_places => params[:game],
                                                                        :justify => justify, :wrap => params[:wrap] == true, :tail => params[:tail] == true && !params[:row])
                            end,
                            :wire => lambda { |part| wire_page(part); wire_submit(part) })


        # Turns a paper's params into the engine's options: a box the keys may enter whole, or one
        # that scrolls what it holds, a key stop with focusable: that keeps the focus at its ends.
        #
        # A paper the keys stop on is a way in for C#'s tree (:panel), so cancel on it walks back to
        # the part the focus came from, as from a tab's page.
        #
        # @param params [Hash] The params.
        # @return [Hash] The options.
        def self.paper(params)
          options = common(params).merge(pages(params)).merge(buttons(params)).merge(:enter => params[:enter] == true, :clickable => params[:clickable] == true,
                                                                                    :cutout => params[:cutout] == true, :plate_opacity => params[:plate_opacity])
          scrolls = params[:scroll] == :vertical
          options.merge!(:scroll => scrolls, :keep_ends => scrolls, :gap => spacing(params[:spacing] || 1), :row_total => params[:rows_from] && params[:row_count].to_i,
                         :sides => !params[:on_side].nil?)
          options.merge!(:focusable => true, :panel => true) if reading_paper?(params)
          options
        end

        # Tells whether a paper scrolls and the keys stop on it, such as a description the player
        # reads.
        #
        # @param params [Hash] The paper's params.
        # @return [Boolean] Whether it does.
        def self.reading_paper?(params)
          params[:scroll] == :vertical && params[:focusable] ? true : false
        end

        Declarations.define(:paper,
                            :summary => "A framed box around its parts. With enter: true the keys stop on it as a whole first; with clickable: true it is one part that confirm or a click " \
                                        "presses; with scroll: it scrolls what it holds, such as a text the player reads.",
                            :content => true,
                            :params => { :enter => { :type => :bool, :default => false,
                                                     :doc => "the arrows stop on it as a whole; confirm goes inside onto the part picked there last, cancel inside comes back out" },
                                         :clickable => { :type => :bool, :default => false,
                                                         :doc => "one key stop that confirm or a click anywhere on it presses, telling on_click, what it holds taking neither the keys nor the pointer, such as a box of the party that opens the party's screen" },
                                         :scroll => { :values => [false, :vertical], :default => false,
                                                      :doc => ":vertical scrolls what it holds up and down when it is higher than the paper, by the wheel and its scrollbar; give it a key: of what it shows, such as the mod, so another text starts at its top" },
                                         :focusable => { :type => :bool, :default => false,
                                                         :doc => "with scroll:, the keys stop on it and scroll it, such as a description the player reads" },
                                         :row_count => { :type => :count,
                                                         :doc => "with scroll: and rows_from:, how many rows there are, any number; give the paper a height: or a grow:, as the rows it does not hold give it none" },
                                         :rows_from => { :type => :rows,
                                                         :doc => "with scroll: and row_count:, a lambda that hands out rows, such as ->(first, count) { log[first, count] }, first counted from 0; the block then describes one row, which it takes " \
                                                                 "with its number, and the paper makes only the rows around those in sight, so it opens and scrolls as fast with 50,000 rows as with 50" },
                                         :spacing => { :values => STACK_SPACINGS, :default => 1, :doc => "room between its parts, or its rows, 4 px a unit; a row that describes nothing takes none" },
                                         :cutout => { :type => :bool, :default => false,
                                                      :doc => "the back of the window it lies in leaves its place out, so its own background alone lies over what is behind the window, " \
                                                              "as see-through as the window's back, such as a preview of another look's back" } }.merge(PLATE_OPACITY).merge(BUTTONS),
                            :events => PAGE_EVENT.merge(SUBMIT_EVENT).merge(:click => "nothing; with clickable: true, confirm or a click on it pressed it",
                                                                            :enter => "nothing; with enter: true, the focus went inside it; with scroll: and focusable: true, the focus came onto it",
                                                                            :leave => "nothing; with enter: true, the focus came out of it; with scroll: and focusable: true, the focus left it",
                                                                            :scroll => "with scroll:, the lines of its texts in sight changed: { first:, last:, total:, passed: }, counted from 1 over every line " \
                                                                                       "of every text it holds, 0 for none, such as for \"Lines 1-12 of 40\"; passed: the ids of the parts whose top scrolled up past the top " \
                                                                                       "of the sight, in their order, such as the headings above, the last of which a heading over the paper shows; " \
                                                                                       "with rows_from: the rows in sight changed: { row:, first:, last:, total: }, row: the number of the row at the top, counted from 0, " \
                                                                                       "first: and last: the rows wholly in sight, counted from 1, 0 for none",
                                                                            :side => "with scroll: and focusable: true, Left or Right was pressed on it: -1 or 1, such as to go to the section before or after with scroll_to_row; without it they leave the paper"),
                            :keys => "with enter: true, the arrows stop on it whole and from it pick the box below, above or beside it whole by where it lies, confirm goes in and cancel comes back out; cancel on it whole closes the window; " \
                                     "with clickable: true, the arrows stop on it as one part and confirm presses it; " \
                                     "with scroll: and focusable: true, Up and Down scroll it a line and Page Up and Page Down a page, at its ends nothing, Left and Right leave it or tell on_side, " \
                                     "and cancel goes back to the part the focus came from",
                            :pad => "as the keys", :mouse => "a click on a part inside goes straight in; with clickable: true, a click anywhere on it presses it; with scroll:, the wheel over it scrolls it and its scrollbar drags",
                            :actions => { :scroll_to_end => { :doc => "with scroll:, scrolls to the end of what it holds and keeps it there as it grows, until the player scrolls it, such as a history that opens at its newest line",
                                                              :call => lambda { |part| part.engine.scroll_to_end } },
                                          :scroll_to_row => { :args => "number", :doc => "with rows_from:, scrolls to a row by its number, counted from 0, which then lies at the top, or as far up as the rows after it let it",
                                                              :call => lambda { |part, number| part.engine.scroll_to_row(number) } } },
                            :make => lambda { |options| Box.new(options) },
                            :options => lambda { |params| paper(params) },
                            :around => lambda do |params, content|
                              params[:rows_from] && content ? lambda { component PaperRows, :source => PaperRows::Source.new(params[:row_count].to_i, params[:rows_from], content) } : nil
                            end,
                            :wire => lambda do |part|
                              wire_page(part)
                              wire_submit(part)
                              part.engine.on(:click) { Layer.dispatch(part, :on_click, []) }
                              part.engine.on(:went_in) { Layer.dispatch(part, :on_enter, []) }
                              part.engine.on(:came_out) { Layer.dispatch(part, :on_leave, []) }
                              part.engine.on(:focus) { Layer.dispatch(part, :on_enter, []) if reading_paper?(part.node.params) }
                              part.engine.on(:blur) { Layer.dispatch(part, :on_leave, []) if reading_paper?(part.node.params) }
                              part.engine.on(:scroll) { |lines| Layer.dispatch(part, :on_scroll, [lines]) }
                              part.engine.on(:side) { |step| Layer.dispatch(part, :on_side, [step]) }
                              part.engine.on(:rows) { |first, count| PaperRows.ask(part, first, count) }
                            end)

        Declarations.define(:paper_row,
                            :summary => "A row of a paper with rows_from:, which the markup makes for each row it holds.", :hidden => true, :content => true,
                            :params => { :number => { :type => :count, :required => true, :doc => "the row's number, counted from 0" } },
                            :make => lambda { |options| NumberedRow.new(options) },
                            :options => lambda { |params| { :number => params[:number] } })

        Declarations.define(:aside,
                            :summary => "Parts beside the rest that only the mouse uses, such as a summary beside a list; the keys never enter it.",
                            :content => true, :keys => "none: the keys pass over it and what it holds", :mouse => "as its parts",
                            :make => lambda { |options| Stack.new(options) },
                            :options => lambda { |params| common(params).merge(:layout => :column, :gap => spacing(2), :aside => true) })

        # A drawer's width while open unless told.
        DRAWER_WIDTH = 240

        # Turns a drawer's params into the engine's options: one that lies over the rest is a root of
        # its own over its window, inside the edge of what it lies in, that takes the keys while open
        # and closes on cancel and a click outside.
        #
        # @param params [Hash] The params.
        # @return [Hash] The options.
        def self.drawer(params)
          options = common(params)
          options.delete(:width)
          options.delete(:visible)
          options.merge!(:open_width => params[:width].is_a?(Integer) ? params[:width] : DRAWER_WIDTH, :mini => params[:variant] == :mini)
          return options unless params[:variant] == :temporary

          options.merge(:floating => true, :layer => true, :captures => true, :closable => true, :close_outside => true, :movable => false,
                        :z => Placement.depth(:popover, params), :beside_side => params[:side] == :right ? :inside_right : :inside_left, :elevation => 2)
        end

        Declarations.define(:drawer,
                            :summary => "A panel at the left or right of what it lies in that opens and closes, such as the filters beside a list; " \
                                        "a button the owner places opens it. Its drawer_header stays at its top.",
                            :content => true, :detached => lambda { |params| params[:variant] == :temporary },
                            :params => { :side => { :values => [:left, :right], :default => :left, :doc => "the side of what it lies in it opens at" },
                                         :open => { :type => :bool, :default => false, :doc => "it opens as this turns true and closes as it turns false" },
                                         :bind => { :kind => :bind, :doc => "a state that holds whether it is open, both ways, instead of open:" },
                                         :variant => { :values => [:persistent, :temporary, :mini], :default => :persistent,
                                                       :doc => ":persistent stands beside the rest and takes no room while shut; :mini keeps a narrow strip with its drawer_header while shut; " \
                                                               ":temporary lies over the rest and takes the keys while open" },
                                         :width => { :type => :int, :default => DRAWER_WIDTH, :doc => "its width while open, in pixels" } },
                            :events => { :change => "whether it is open now, after cancel or a click outside closed a :temporary drawer" },
                            :keys => "an open drawer's parts take the keys as the parts beside them do: Left from the left edge of the rest enters an open :left drawer; " \
                                     "a :temporary drawer takes the focus as it opens, and cancel closes it and gives the focus back",
                            :pad => "as the keys", :mouse => "a click outside a :temporary drawer closes it",
                            :places => "`drawer_header`", :make => lambda { |options| Drawer.new(options) },
                            :options => lambda { |params| drawer(params) },
                            :wire => lambda { |part| Layer.wire_drawer(part) },
                            :sync => lambda { |part, wanted| Layer.sync_drawer(part, wanted) },
                            :follow => lambda { |part| Layer.follow_drawer(part) })

        Declarations.define(:drawer_header,
                            :summary => "The top of a drawer, which a :mini drawer keeps while shut, such as the button that opens it.", :content => true, :inside => [:drawer],
                            :make => lambda { |options| Stack.new(options) },
                            :options => lambda { |params| common(params).merge(:layout => :row, :gap => spacing(2)) })

        # The color of each severity of an alert and a toast, nil for none of its own.
        SEVERITY_COLORS = { :normal => nil, :info => :info, :success => :success, :warning => :warning, :error => :error }

        Declarations.define(:alert,
                            :summary => "A notice on a plate across its parent in the color of its severity, such as a change that waits for the game " \
                                        "to start again, with the buttons it holds after its text.", :args => [:text], :content => true,
                            :params => { :text => { :kind => :live, :type => :text, :doc => "what it says; cut to its room, the whole text becomes its tooltip" },
                                         :severity => { :values => SEVERITY_COLORS.keys, :default => :normal,
                                                        :doc => "its color: the text's and a bar down its left edge; :normal draws the plain text without a bar" },
                                         :icon => { :type => :icon, :doc => "an icon before its text" },
                                         :text_color => { :type => :color, :doc => "its text's color instead of its severity's, which keeps the bar, such as :text for a toast in the plain text color" },
                                         :dense => { :type => :bool, :default => false, :doc => "lower, with less room above and below its text" },
                                         :most_lines => { :type => :count,
                                                          :doc => "its text breaks into lines that fit, at most this many; the last ends in ... and the whole text becomes its tooltip; without it one line cut to its room" } },
                            :events => { :close => "nothing; the player clicked its close mark, which shows at its end only with on_close:, or pressed it; hide it there" },
                            :keys => "none of its own: the keys reach its buttons and its close mark", :pad => "as the keys",
                            :mouse => "a click on its close mark tells on_close",
                            :make => lambda { |options| Alert.new(options) },
                            :options => lambda do |params|
                              severity = SEVERITY_COLORS[params[:severity] || :normal]
                              common(params).merge(:text => params[:text].to_s, :color => color(params[:text_color]) || severity || :text, :accent => severity, :icon => params[:icon],
                                                   :dense => params[:dense] == true, :closeable => !params[:on_close].nil?, :align_text => :start,
                                                   :most_lines => params[:most_lines])
                            end,
                            :wire => lambda { |part| part.engine.on(:close) { Layer.dispatch(part, :on_close, []) } },
                            :sync => lambda { |part, wanted| Layer.sync_alert(part, wanted) })

        Declarations.define(:divider,
                            :summary => "A thin line between parts: across a column, or upright in a row with vertical: true.",
                            :params => { :vertical => { :type => :bool, :default => false, :doc => "true draws it upright, between parts of a row" },
                                         :color => { :type => :color, :default => :edge, :doc => "its color" },
                                         :thickness => { :type => :int, :default => 1, :doc => "how many pixels thick it is" },
                                         :faint => { :type => :bool, :default => false, :doc => "draws it at half its opacity, as a faint text, such as the lines of a place's marker in a log" } },
                            :keys => "none", :mouse => "none",
                            :make => lambda { |options| Divider.new(options) },
                            :options => lambda do |params|
                              common(params).merge(:direction => params[:vertical] ? :vertical : :horizontal, :color => color(params[:color]),
                                                   :thickness => params[:thickness] || 1, :faint => params[:faint] == true)
                            end)

        # How far the pages of slides start beside their place as they ease in.
        ENTER_SHIFT = 24

        Declarations.define(:slides,
                            :summary => "Pages side by side that slide, such as a character page that gives way to the details of the item picked. " \
                                        "Each page is a slide; shown: tells how many show at once.", :content => true,
                            :params => { :bind => { :kind => :bind, :doc => "a state that holds the first page shown, both ways: 0 for the first" },
                                         :shown => { :values => [1, 2, 3], :default => 1, :doc => "how many pages show side by side" },
                                         :spacing => { :values => (0..6).to_a, :default => 3, :doc => "room between two pages, 4 px a unit" },
                                         :enter => { :type => :bool, :default => false,
                                                     :doc => "a page the bound state slides to takes the focus: its part with autofocus:, else its first key stop, such as the buttons of a page a pick opened" } },
                            :events => { :change => "the first page shown, as a slide starts: 0 for the first",
                                         :refuse => "the page a slide would have brought into view, refused by its can_enter: false" },
                            :keys => "Right or Left at the edge of the page the focus is on slides a page that way; cancel slides a page back " \
                                     "before it reaches the window, except on the part the window opened on; a slide brings a page into view as the focus enters it",
                            :pad => "the d-pad as the arrows; B as cancel",
                            :mouse => "a button inside with on_click: :forward or :back slides a page on or back, which the keys skip",
                            :actions => { :enter_from => { :args => "step",
                                                           :doc => "the pages ease in from the side a step points to, the right for 1 and the left for -1, such as after the window switched to another character",
                                                           :call => lambda { |part, step| part.engine.enter_from([ENTER_SHIFT * (step.to_i <=> 0), 0]) } } },
                            :make => lambda { |options| Slides.new(options) },
                            :options => lambda { |params| common(params).merge(:shown => params[:shown] || 1, :gap => spacing(params[:spacing] || 3)) },
                            :wire => lambda { |part| Layer.wire_slides(part) },
                            :synced => lambda { |part| Layer.bind_slides(part) })

        Declarations.define(:slide,
                            :summary => "One page of slides: a column of parts. Its slides decides when it shows.", :content => true, :inside => [:slides],
                            :params => { :can_enter => { :kind => :live, :type => :bool, :default => true,
                                                         :doc => "false refuses a slide that would bring it into view, with the buzzer and on_refuse of its slides" },
                                         :spacing => { :values => (0..6).to_a, :default => 2, :doc => "room between its parts, 4 px a unit" } },
                            :make => lambda { |options| Stack.new(options) },
                            :options => lambda do |params|
                              options = common(params).merge(:layout => :column, :gap => spacing(params[:spacing] || 2))
                              options.delete(:visible)
                              options
                            end)

        # The param of a list, tabs and a text that follow a game window of the running scene.
        GAME_PANE = { :game_window => { :doc => "a window of the running game scene, such as scene_window(:item_window), which it follows: what it shows, its cursor and scroll, " \
                                                 "and whether it shows; the window draws nothing while the part is there, and the pointer on the part works the window by the game's rules; " \
                                                 "nil, for a window the scene lacks, hides the part and leaves the game's drawing" },
                      :press => { :doc => "{ click:, right_click:, wheel:, wheel_frames:, active: } with game_window:, for a window the game turns or pages by keys alone: a click on the part presses the game's button click: once, " \
                                          "a right click the button right_click: once, a notch of the wheel over it the buttons of wheel: [away from the player, toward], each a button or an Array pressed together, " \
                                          "held for wheel_frames: frames, 1 by default; only while the game window active: names has the cursor, the one it follows by default, or always with active: true" } }

        # Tells the serials a part that follows a game window reads, so its component renders again
        # once the window changes.
        GAME_PANE_READS = lambda { |params| GamePanes.reads(params[:game_window]) }

        # Has a part that follows a game window keep that window from drawing.
        GAME_PANE_FOLLOW = lambda { |part| GamePanes.place(part) }

        Declarations.define(:tabs,
                            :summary => "Tabs over one page each; only the picked tab's page shows. Each page is a tab, tabs_header holds parts " \
                                        "before the tabs in their row, such as a Back button, and tabs_subheader parts under that row that stay " \
                                        "as the tabs change.", :content => true,
                            :params => { :bind => { :kind => :bind, :doc => "a state that holds the picked tab, both ways: its id:, else its place from 0" },
                                         :pages => { :type => :bool, :default => true,
                                                     :doc => "false makes a bar of tabs alone, whose tabs the arrows walk with the parts beside them" },
                                         :wrap => { :type => :bool, :default => false, :doc => "the tabs go on in a new row when their row is full, such as many tabs in a narrow window" },
                                         :enter => { :type => :bool, :default => false, :doc => "a tab picked moves the focus into its page; on a bar alone, into the part under the bar, such as the list the tab fills" },
                                         :arrows => { :type => :bool, :default => false, :doc => "Left and Right step the tabs too, wherever the focus has no use for them" },
                                         :spacing => { :values => (0..6).to_a, :default => 1, :doc => "room between the row of tabs and the page, 4 px a unit" } }.merge(GAME_PANE),
                            :events => { :change => "the tab the player picked: its id:, else its place from 0" },
                            :keys => "Tab and Shift+Tab step the tabs nearest the focus, round at either end; the arrows stay in the page",
                            :pad => "the shoulders step the tabs nearest the focus; tabs that show a single tab pass them on, such as to the window's on_page", :mouse => "a click on a tab picks it",
                            :places => "`tabs_header` (parts before the tabs), `tabs_subheader` (parts under the tabs, over every page), each `tab` by its id",
                            :make => lambda { |options| LayerTabs.new(options) },
                            :options => lambda do |params|
                              options = common(params).merge(:pages => params[:pages] != false, :enter => params[:enter] == true, :arrows => params[:arrows] == true,
                                                             :wrap => params[:wrap] == true, :gap => spacing(params[:spacing] || 1))
                              params.key?(:game_window) ? GamePanes.tabs_options(options, params) : options
                            end,
                            :filled => lambda { |params| GamePanes.tabs_of(params) },
                            :reads => GAME_PANE_READS, :follow => GAME_PANE_FOLLOW,
                            :wire => lambda { |part| Layer.wire_tabs(part) },
                            :sync => lambda { |part, wanted| part.engine.layer_sync(wanted) },
                            :synced => lambda { |part| part.node.params[:game_window] ? GamePanes.follow_tabs(part) : Layer.bind_tabs(part) })

        Declarations.define(:tab,
                            :summary => "One tab of tabs and its page, a column of parts.", :args => [:title], :content => true, :inside => [:tabs],
                            :params => { :title => { :kind => :live, :type => :text, :required => true, :doc => "the tab's text" },
                                         :badge => { :kind => :live, :doc => "a count above 0 on a pill at the tab's end, \"9+\" above 9; true shows a dot" },
                                         :badge_color => { :type => :color, :doc => "the color of what its badge means, such as :info for unread lines; the primary color by default; see badge" },
                                         :color => { :type => :color, :doc => "the tab's own color: its text and the bar under it while it is picked" },
                                         :icon => { :type => :icon, :doc => "an icon drawn before its text" },
                                         :spacing => { :values => (0..6).to_a, :default => 1, :doc => "room between the parts of its page, 4 px a unit" } },
                            :make => lambda { |options| LayerTabPage.new(options) },
                            :options => lambda do |params|
                              options = common(params).merge(:layout => :column, :gap => spacing(params[:spacing] || 1))
                              options[:tab_look] = { :text => params[:title].to_s, :badge => params[:badge], :badge_color => color(params[:badge_color]), :color => color(params[:color]), :icon => params[:icon],
                                                     :tooltip => options.delete(:tooltip), :visible => options.delete(:visible), :enabled => options.delete(:enabled) }
                              options
                            end)

        Declarations.define(:tabs_header,
                            :summary => "The parts before the tabs in their row, such as a Back button.", :content => true, :inside => [:tabs],
                            :make => lambda { |options| Stack.new(options) },
                            :options => lambda { |params| common(params).merge(:layout => :row, :gap => spacing(2)) })

        Declarations.define(:tabs_subheader,
                            :summary => "The parts under the row of tabs and over every page, which stay where they are as the tabs change, " \
                                        "such as what every page is about.", :content => true, :inside => [:tabs],
                            :make => lambda { |options| TabsSubheader.new(options) },
                            :options => lambda { |params| common(params).merge(:layout => :column, :gap => spacing(1)) })

        # The param of a text, a list and a table that highlights a text wherever it occurs.
        HIGHLIGHT = { :highlight => { :kind => :live, :type => :text,
                                      :doc => "a text drawn on the theme's primary color, its letters in their own color and outline, wherever it occurs, ignoring case, such as the words a search typed" } }

        Declarations.define(:text,
                            :summary => "A line of text.", :args => [:text],
                            :params => { :text => { :kind => :live, :type => :texts,
                                                    :doc => "what it says, or an Array of ever shorter texts of which the first that fits its line shows, picked by its pixels; the whole text then becomes its tooltip" },
                                         :typo => { :values => TYPO_SIZE.keys, :default => :body1, :doc => "its size and weight" },
                                         :font_size => { :type => :int,
                                                         :doc => "its size in pixels, any whole size, such as 24 for a name in a large box; it wins over typo:'s size, and its lines grow with it" },
                                         :color => { :kind => :live, :type => :color, :doc => "its color" },
                                         :align => { :values => [:start, :center, :end], :doc => "where its lines sit in its width, and it across its stack" },
                                         :wrap => { :type => :bool, :default => false, :doc => "breaks into lines that fit" },
                                         :most_lines => { :type => :count, :values => [:fill],
                                                          :doc => "the most lines, or :fill for as many as its room holds; the last ends in ... and the whole text becomes its tooltip" },
                                         :min_font_size => { :type => :int, :doc => "it gets this small before it cuts; texts in one row share the smallest size" },
                                         :italic => { :type => :bool, :default => false, :doc => "draws it slanted, such as a place's name between the rows of a log" },
                                         :faint => { :type => :bool, :default => false, :doc => "draws it at half its opacity, such as a place's name between the rows of a log" },
                                         :fit => { :values => [:cut, :squeeze, :narrow], :default => :cut,
                                                   :doc => "what a line too wide for its room does: :cut ends it in ...; " \
                                                           ":squeeze hands it whole to the game's draw_text, which draws it narrower into its width as the game's own windows draw a line too wide; not with escapes:; " \
                                                           ":narrow gives up its room in a row first, then draws narrower, down to 85% of its width, and past that ends in ... with the whole text as its tooltip" },
                                         :line_height => { :type => :int, :doc => "the height of each of its lines in pixels, its text in their middle, never below an icon it draws; its typo:'s own by default" },
                                         :scroll => { :values => [false, :auto], :default => false,
                                                      :doc => "with most_lines:, :auto keeps a longer text whole in the room of those lines: it scrolls by itself, with a scrollbar at its right, waiting 1.2 s at its top and its end, " \
                                                              "and goes back to its top; the pointer on it holds it, and the wheel and the scrollbar move it; a new text starts at its top" },
                                         :plate => { :type => :bool, :default => false, :doc => "draws it on a dark plate as wide as its text, so it reads over a busy map" },
                                         :escapes => { :type => :bool, :default => false, :doc => "draws the game's text codes, such as \\C[2] for a color and \\I[64] for an icon" },
                                         :sentences => { :type => :bool, :default => false,
                                                         :doc => "with game_window:, a line break the game put inside a sentence becomes a space, so the wrap breaks the line where it fits; " \
                                                                 "a break after . ! ? or :, before or after a line of keys such as ←/→ Select, and around an empty line stays" },
                                         :steps => { :doc => "with game_window:, the game lists whose rows show their value arrows, see contents steps:; while one of them has the cursor, " \
                                                             "a line of keys that names Left and Right, such as ←/→ Select, leaves the text, as the arrows show those keys" } }.merge(HIGHLIGHT).merge(GAME_PANE),
                            :events => { :click => "nothing; it was clicked" },
                            :keys => "none", :mouse => "a click tells on_click",
                            :make => lambda { |options| Label.new(options) },
                            :reads => GAME_PANE_READS, :follow => GAME_PANE_FOLLOW,
                            :options => lambda do |params|
                              if params.key?(:game_window)
                                shown = GamePanes.help_text(params[:game_window], params[:steps], params[:sentences] == true)
                                params = params.merge(:text => shown, :escapes => true, :wrap => true)
                              end
                              texts = params[:text].is_a?(Array) ? params[:text] : [params[:text]]
                              options = common(params).merge(:text => texts.first.to_s, :shorter => texts.size > 1 ? texts.drop(1).map { |each| each.to_s } : nil,
                                                             :font_size => text_px(params), :body => params[:typo].nil? && params[:font_size].nil?,
                                                             :color => color(params[:color]), :wrap => params[:wrap] == true || !params[:most_lines].nil?,
                                                             :escapes => params[:escapes] == true, :plate => params[:plate] ? :text : false)
                              options[:align] = params[:align] if params[:align]
                              options[:most_lines] = params[:most_lines] if params[:most_lines]
                              options[:min_font_size] = params[:min_font_size] if params[:min_font_size]
                              options[:italic] = true if params[:italic]
                              options[:faint] = true if params[:faint]
                              options[:row_height] = params[:line_height] if params[:line_height]
                              options[:scroll] = params[:scroll] if params[:scroll]
                              options[:whole] = true if params[:fit] == :squeeze
                              options[:squeeze] = options[:shrink] = true if params[:fit] == :narrow
                              options[:highlight] = params[:highlight].to_s if params[:highlight]
                              next options unless params.key?(:game_window)

                              options = GamePanes.pane_options(options, params)
                              options[:visible] = false if params[:text].to_s.strip.empty?
                              options[:inert] = false if options[:scroll]
                              options
                            end,
                            :wire => lambda { |part| wire_click(part) })

        Declarations.define(:image,
                            :summary => "A picture scaled to its room: a picture file, or a character's art, face or map figure.",
                            :params => { :file => { :type => :text, :doc => "a picture file of the game or of your mod, such as \"Graphics/Pictures/bg010\"" },
                                         :portrait => { :doc => "a character whose art the game's Library shows" },
                                         :face => { :doc => "a character whose face shows" },
                                         :figure => { :doc => "a character whose map figure shows, standing" },
                                         :fit => { :values => [:contain, :cover, :fill],
                                                   :doc => ":contain shows all of it, :cover fills its room and cuts what sticks out, :fill stretches it to its room; without fit: a figure scales by whole steps so its pixels stay sharp, the others as :contain" },
                                         :anchor => { :values => [:top, :center, :bottom], :doc => "which part stays when it is cut, and where a smaller picture sits; :bottom for a figure, else :center" },
                                         :scale => { :values => [:auto],
                                                     :doc => ":auto scales it to the room it gets, keeping its proportions: its height follows the width it gets, such as a grid item's or its width:'s, " \
                                                             "and its width its height:; it draws at any size, larger or smaller; without it as told under fit:" },
                                         :sampling => { :values => [:sharp, :smooth],
                                                        :doc => "with scale: :auto, how its pixels scale: :sharp takes each pixel's nearest pixel, so pixel art stays crisp, :smooth blends them; " \
                                                                ":sharp for a figure, else :smooth" },
                                         :trim => { :type => :bool, :default => false,
                                                    :doc => "cuts the picture's see-through margin before it scales, such as a character's art drawn in the middle of a large canvas; a figure is trimmed already" },
                                         :blur => { :type => :bool, :default => false, :doc => "draws a picture file blurred, such as a screenshot that spoils the story" },
                                         :label => { :kind => :live, :type => :text, :doc => "a text on a dark band across its middle" } },
                            :events => { :click => "nothing; it was clicked" },
                            :keys => "none", :mouse => "a click tells on_click",
                            :make => lambda { |options| Picture.new(options) },
                            :options => lambda do |params|
                              options = common(params).merge(:blur => params[:blur] == true, :auto_scale => params[:scale] == :auto, :trim => params[:trim] == true)
                              [:file, :portrait, :face, :figure, :fit, :anchor, :sampling].each { |name| options[name] = params[name] unless params[name].nil? }
                              options[:label] = params[:label].to_s unless params[:label].nil?
                              options
                            end,
                            :wire => lambda { |part| wire_click(part) })

        # The sides of an icon by the names its size: takes, :medium the IconSet's own.
        ICON_SIDES = { :small => 16, :medium => 24, :large => 48 }

        Declarations.define(:icon,
                            :summary => "An icon on its own, such as the mark of a quest in a head, drawn from the game's IconSet or a picture file.",
                            :args => [:icon],
                            :params => { :icon => { :type => :icon, :required => true, :doc => "the icon" },
                                         :size => { :type => :size, :values => ICON_SIDES.keys, :default => :medium,
                                                    :doc => "its side: :small (16 px), :medium (24 px, the IconSet's own) or :large (48 px), or pixels" },
                                         :opacity => { :type => :int, :doc => "how see-through it draws, 0 to 255, such as a star that is off; opaque without it" } },
                            :events => { :click => "nothing; it was clicked" },
                            :keys => "none", :mouse => "a click tells on_click",
                            :make => lambda { |options| Icon.new(options) },
                            :options => lambda do |params|
                              side = ICON_SIDES[params[:size] || :medium] || params[:size]
                              common(params).merge(:icon => params[:icon], :size => [side, side])
                            end,
                            :wire => lambda { |part| wire_click(part) },
                            :follow => lambda do |part|
                              wanted = part.node.params[:opacity]
                              part.engine.opacity = wanted unless part.engine.opacity == (wanted || Component::OPAQUE)
                            end)

        Declarations.define(:tooltip,
                            :summary => "Wraps a part and shows markup while the pointer rests on it, or while the keys focus it, such as a gem " \
                                        "with what it adds; a plain text needs no tooltip part, as every part takes tooltip:.", :content => true,
                            :params => { :content => { :kind => :content, :required => true, :doc => "the markup it shows, such as -> { text \"Gem of Attack\" }" },
                                         :side => { :values => SIDES, :doc => "the side of the part inside it shows on, flush with its start; without side: beside the pointer, and under the part as the keys focus it" } },
                            :keys => "none of its own; it shows under the part inside, or on its side:, as the keys focus it",
                            :mouse => "it shows beside the pointer, or on its side: of the part inside, once the pointer rests on the part inside",
                            :make => lambda { |options| Stack.new(options) },
                            :options => lambda { |params| common(params).merge(:layout => :column, :gap => 0) },
                            :sync => lambda { |part, wanted| Layer.sync_tooltip(part, wanted) })

        Declarations.define(:slot,
                            :summary => "The markup a content param of a built-in describes, which the built-in places itself.", :hidden => true,
                            :common => false, :params => { :name => { :type => :id, :doc => "the content param" } },
                            :make => lambda { |options| Stack.new(options) },
                            :options => lambda { |_params| { :layout => :column, :gap => 0 } })

        Declarations.define(:forms,
                            :summary => "A part and its compact forms, of which the one its window's step picks shows; the markup makes it for compact:.",
                            :hidden => true, :content => true,
                            :params => { :steps => { :type => :array, :doc => "the step from which each form shows, the first 0" } },
                            :make => lambda { |options| Forms.new(options) },
                            :options => lambda { |params| common(params).merge(:steps => params[:steps]) })

        Declarations.define(:measures,
                            :summary => "A part and its hidden copies, which its window picks the step of compact forms for; the markup makes it for compact_for:.",
                            :hidden => true, :content => true,
                            :make => lambda { |options| Measures.new(options) },
                            :options => lambda { |params| common(params) })

        Declarations.define(:button,
                            :summary => "A button the player presses.", :args => [:text],
                            :params => { :text => { :kind => :live, :type => :text, :doc => "what it says" },
                                         :variant => { :values => [:filled, :outlined, :text], :default => :text,
                                                       :doc => "its look, which the theme draws in its color: :filled a plate in it, :outlined its text in it inside the frame every part has, :text its text in it; each lights while the pointer, a press or the focus is on it, a filled one lightening under the pointer or a press and darkening while it holds the keys" },
                                         :color => { :type => :color, :doc => "its color, a color name of its theme's palette or one a mod added" },
                                         :text_color => { :type => :color, :doc => "its text's color, which wins over the theme's, such as the text on a :filled plate" },
                                         :hotkey => { :type => :hotkey, :doc => "a keybind of Mod_Framework::Hotkeys that presses it; quiet while anything types, while a window above holds the game's buttons, while it is hidden, off the keybind's scenes, and where a screen uses the game's button its key is bound to" },
                                         :show_key => { :type => :bool, :default => false, :doc => "draws its keybind's key before its text, \"Y: Accept\", anew after the player binds another" },
                                         :icon => { :kind => :live, :type => :icon, :doc => "an icon drawn before its text" },
                                         :badge => { :type => :count, :values => [true, false],
                                                     :doc => "a count at its end on a pill, such as the filters picked: \"9+\" above 9 and nothing at 0, or a dot for true; it keeps its room at 0, so the button never changes its width" },
                                         :badge_color => { :type => :color, :doc => "the color of what its badge means, such as :secondary for the player's own picks; the primary color by default; see badge" },
                                         :size => { :values => [:small, :medium, :large], :default => :medium,
                                                    :doc => "its size, as MudBlazor's: :small in the small font with less room around it, such as beside a list's row; :large in the large font with more room" } },
                            :events => { :click => "nothing; it was pressed. on_click: :close closes the root with the reason :button, on_click: :submit sends the form it lies in" },
                            :keys => "confirm presses it, and so does its keybind; the keys skip a button without on_click and one whose on_click is :back or :forward, as the arrows slide the slides anyway; one with on_click: :close is a key stop, which the focus starts on only when nothing else takes the keys, and cancel closes its root too",
                            :pad => "A presses it", :mouse => "a click presses it",
                            :make => lambda { |options| Button.new(options) },
                            :options => lambda do |params|
                              common(params).merge(:text => params[:text].to_s, :color => color(params[:color]), :text_color => color(params[:text_color]),
                                                   :variant => params[:variant] || :text, :acts => !params[:on_click].nil?,
                                                   :repeats => REPEATED_KEYS.include?(params[:on_click]), :closes => params[:on_click] == :close, :quiet => params[:on_click] == :submit, :declared_hotkey => params[:hotkey] || false,
                                                   :show_key => params[:show_key] == true, :icon => params[:icon], :badge => params[:badge] == false ? nil : params[:badge],
                                                   :badge_color => color(params[:badge_color]) || Badge::COLOR, :button_size => params[:size])
                            end,
                            :wire => lambda { |part| part.engine.on(:click) { Layer.dispatch(part, :on_click, []) } })

        Declarations.define(:badge,
                            :summary => "A count, a short text or a dot over the top right corner of the parts it holds, as MudBlazor's badge, such as the count of unread letters on a button.",
                            :content => true,
                            :params => { :content => { :kind => :live, :doc => "a count, \"9+\" above 9 and nothing at 0, or a short text such as \"New\"; nil shows nothing" },
                                         :dot => { :type => :bool, :default => false, :doc => "a dot instead of the content, such as for something new without a count" },
                                         :color => { :type => :color,
                                                     :doc => "the color of what it means, the primary color by default: :primary a plain count, :secondary a count of the player's own picks, :info something new, :success done, :warning something to look at, :error broken" } },
                            :keys => "none: the keys reach the parts it holds", :mouse => "the pointer passes through the badge to the parts it holds",
                            :make => lambda { |options| BadgeHolder.new(options) },
                            :options => lambda { |params| common(params).merge(:content => params[:content], :dot => params[:dot] == true, :color => color(params[:color]) || Badge::COLOR) },
                            :sync => lambda { |part, wanted| part.engine.hold(wanted) })

        # What a param of a part that only gives a value to its parent hands its engine part: nothing.
        NO_OPTIONS = lambda { |_params| {} }

        # The engine part of a part that only gives a value to its parent, such as a chip, which is
        # never put on the screen.
        HELD = lambda { |_options| Component.new }

        # The param every input takes for its label, which the markup draws above it (input_label).
        INPUT_LABEL = { :label => { :kind => :live, :type => :text, :doc => "a caption above it, as MudBlazor draws an input's label" } }

        # The params every input takes that check its value, which shows its error under it.
        FORM_INPUT = {
          :required => { :doc => "true, or the error to show, such as \"Name the formation\": an empty value is an error, \"Required\" by default" },
          :validate => { :kind => :item,
                         :doc => "a lambda of its value answering the error to show, or nil while the value is fine, such as ->(name) { \"Too short\" if name.size < 3 }; " \
                                 "a method name calls that method of the component" }
        }

        Declarations.define(:input_label,
                            :summary => "An input with its label: the label above the input and its error under it, in a column the markup makes for an " \
                                        "input's label: or its required: and validate:.",
                            :hidden => true, :content => true,
                            :make => lambda { |options| Stack.new(options) },
                            :options => lambda { |params| common(params).merge(:layout => :column, :gap => spacing(1)) },
                            :sync => lambda { |part, wanted| Layer.sync_input_label(part, wanted) })

        Declarations.define(:text_field,
                            :summary => "A field the player types into, with the chat's text input: Shift, Caps Lock, AltGr, accented letters and " \
                                        "Ctrl+V work, and the game's buttons and every mod's keybinds stay quiet while it types.", :args => [:label], :labelled => true,
                            :params => INPUT_LABEL.merge(:bind => { :kind => :bind, :doc => "a state that holds its text, both ways" },
                                         :placeholder => { :kind => :live, :type => :text, :doc => "a dim text it shows while it is empty, also while the player types, such as \"Search\"" },
                                         :password => { :type => :bool, :default => false, :doc => "shows a * for each character" },
                                         :lines => { :type => :int, :default => 1, :doc => "its lines; with more than 1 it ends in ... while it does not type" },
                                         :max_length => { :type => :int, :doc => "the most characters it takes, 10,000 when not given" },
                                         :allowed => { :doc => "a Regexp of the characters it takes, such as /[0-9]/; any other plays the buzzer" },
                                         :read_only => { :type => :bool, :default => false, :doc => "it takes the focus and shows its text but takes no typing" },
                                         :confirm_to_type => { :type => :bool, :default => false,
                                                               :doc => "the focus rests on it until confirm or a click starts typing; cancel then puts the text back" },
                                         :letters => { :type => :bool, :default => true, :doc => "a gamepad's A opens the game's letter pages for it" },
                                         :completions => { :type => :completions,
                                                           :doc => "words it offers for the last word typed: an Array, narrowed to the words that hold it anywhere, ignoring case, or a lambda of that word answering its own words; Up and Down move, Enter or Tab take one" },
                                         :steer => { :type => :id,
                                                     :doc => "the id of a list in its window whose cursor Up, Down, Page Up, Page Down and Enter move while it types, as a search over a list; or of a log, which Up, Down, Page Up and Page Down scroll, as a chat's line over its log" },
                                         :keys => { :type => :array, :doc => "names of keys it claims while it types, such as [\"Alt+Up\"], which tell on_key" },
                                         :typing_help => { :type => :text, :doc => "the help line's text while it types" },
                                         :leave_sides => { :type => :bool, :default => false,
                                                           :doc => "Right with the caret at the end of its text and Left at its start move the focus to the part beside it, as along a bar of buttons with a search among them" }).merge(FORM_INPUT),
                            :events => { :change => "its text, as the player typed it", :submit => "its text, as Enter gave it; a field that steers a list picks the list's row instead, and one that offers completions takes the lit one first",
                                         :revert => "nothing; a field with confirm_to_type: put its text back on cancel",
                                         :key => "the name of a key of keys: pressed while it types", :complete => "the completion taken and its place",
                                         :type => "nothing; a field with confirm_to_type: started typing",
                                         :refuse => "nothing; it could not start typing, as its text box did not open",
                                         :cancel => "nothing; the first cancel stopped its typing, such as to empty a search" },
                            :keys => "reached by Tab or an arrow it waits: the arrows walk on past it, and confirm, a click or a key it types starts typing; " \
                                     "reached any other way, such as by a click or as its window opens, it types at once; " \
                                     "typing, Left, Right, Home, End and Ctrl+V; Enter submits, as does a key bound to confirm that it does not type, and in a field that waited stops typing; " \
                                     "the first cancel stops typing and the next goes on; " \
                                     "Up and Down leave a field of one line, and with leave_sides: Right at the end of its text and Left at its start; " \
                                     "Tab goes into the window's first field and back while the window shows no tabs",
                            :pad => "A opens the game's letter pages unless letters: false, titled by its label: or else the caption of the field it sits in, where B takes the last letter away and closes them on an empty text; B as cancel", :mouse => "a click puts the caret there and types",
                            :make => lambda { |options| TextField.new(options) },
                            :options => lambda do |params|
                              options = common(params).merge(:placeholder => params[:placeholder], :mask => params[:password] ? "*" : nil, :lines => params[:lines] || 1,
                                                             :max_length => params[:max_length], :allowed => params[:allowed], :keys => Array(params[:keys]),
                                                             :read_only => params[:read_only] == true, :confirm_to_type => params[:confirm_to_type] == true,
                                                             :letters => params[:letters] != false, :leave_sides => params[:leave_sides] == true)
                              options[:typing_help] = params[:typing_help].to_s if params[:typing_help]
                              options[:letters_title] = params[:label].to_s unless params[:label].nil?
                              options
                            end,
                            :wire => lambda { |part| Layer.wire_text_field(part) },
                            :synced => lambda { |part| Layer.follow_text_field(part) })

        # Tells the block that keeps the options rows an options_list shows: those its only: answers
        # true for.
        #
        # @param params [Hash] The options_list's params.
        # @return [Proc, nil] The block, nil for every row.
        def self.options_filter(params)
          params[:only] && lambda { |row| per_item(params[:only], row) }
        end

        # Presses a button row of an options_list through its on_press, which may answer false.
        #
        # @param part [Object] The options_list's part.
        # @param key [Symbol] The row's key.
        # @return [Boolean] Whether it was pressed; false without on_press.
        def self.press_option(part, key)
          return false if part.gone || part.node.params[:on_press].nil?

          Layer.ask(part, :on_press, [key])
        end

        # The param up_cancels: of list and options_list.
        UP_CANCELS = { :type => :bool, :default => false,
                       :doc => "a fresh Up on its first row takes cancel, as rows under a tab row go back to it, the opposite of Down entering them; a held Up stops there" }

        # The rows of options_list hotkeys: :remembered, read each time the list reads its rows.
        REMEMBERED_HOTKEYS = lambda { Mod_Framework::Hotkeys.rows_with_remembered }

        Declarations.define(:options_list,
                            :summary => "The options rows mods add with Mod_Framework::Options, as the Mods tab of Settings shows them: under a heading per mod, " \
                                        "each with its value, in their order, and a help line under them that tells the row under the cursor.",
                            :params => { :mod => { :type => :text,
                                                   :doc => "the mod whose rows it shows, by the name in brackets its rows start with, such as \"Camp Notes\", with the indented rows under them, " \
                                                           "or \"Global\" for the rows of no mod, as Options.rows_of reads them, a row with tab: left out as on the Mods tab; every mod's by default" },
                                         :headings => { :type => :bool, :default => true, :doc => "false leaves out the heading over each mod's rows, such as beside a list of the mods, and shows the rows in their order" },
                                         :only => { :kind => :item, :doc => "a lambda of a row answering whether it shows, such as ->(row) { row[:key] != :camp_debug }" },
                                         :rows => { :type => :option_rows,
                                                    :doc => "the rows it shows in place of those of the Mods tab of Settings, such as every keybind's; its rows' keys are judged against every keybind's; " \
                                                            "a row { heading: \"Party Sheet\", size: :normal } heads the rows under it, its place: the place a warning names for them " \
                                                            "in place of the heading, a row { note: \"...\" } draws one dim line that takes no cursor, " \
                                                            "and rows that hold a heading or a note show in their order, each by its list_name: or else its name " \
                                                            "without its mod's, without the headings of the mods" },
                                         :hold_keys => { :type => :bool, :default => false,
                                                         :doc => "true holds a keybind row's new key until Mod_Framework::UI::Engine::HeldKeys saves or drops it: the row draws in the " \
                                                                 "warning color, and a key another row holds opens a warning instead of a refusal, whose Confirm holds the key and " \
                                                                 "that row's loss of it" },
                                         :untitled => { :type => :text, :doc => "the place a warning names for a row under no heading of rows:, such as \"Base Game\"" },
                                         :start => { :type => :id, :doc => "the key of the row the cursor starts on, such as :window_tone; the first row by default" },
                                         :hotkeys => { :values => [:remembered],
                                                       :doc => ":remembered adds a keybind row for every keybind remembered from an earlier game of the mods that are on and not loaded now, " \
                                                               "such as the Default mods' at the title, as the Keybinds tab of Settings shows them there" },
                                         :help_line => { :type => :bool, :default => true, :doc => "the help line under the rows" },
                                         :up_cancels => UP_CANCELS,
                                         :help_window => { :type => :text_window,
                                                           :doc => "a game window that shows the row's help in place of the help line, such as the help window of the game's Options" },
                                         :empty => { :type => :text, :doc => "what it says without rows" },
                                         :game_rows => { :type => :list_window,
                                                         :doc => "a game list window, such as the game's Config rows, whose rows its rows look like: that row height, the cursor over " \
                                                                 "that window's cursor box, the names and the values in its columns and font size, at the same share of a " \
                                                                 "narrower row, every value Left and Right step between its arrows, a keybind's key and the value of a row " \
                                                                 "with list: true without; measured from the window's rows, the last measure kept while the window has none" },
                                         :help => { :type => :text,
                                                    :doc => "what the help line or help_window: tells while the rows lack the focus, such as what the list of the mods beside them does; " \
                                                            "the help of the row under the cursor by default" },
                                         :patched_rows => { :hidden => true, :doc => "the blocks of UI.patch's rows, each run in turn on the rows it shows; only UI.patch gives them" } },
                            :events => { :change => "the key of the row the player changed and its value now, a keybind row's key code",
                                         :press => "the key of a button row the player confirmed; answering false buzzes, and without on_press a button row buzzes",
                                         :enter => "nothing; the focus came onto its rows", :leave => "nothing; the focus left its rows" },
                            :keys => "Up and Down move; Left and Right step a row's value, dimmed at its end, and on a row without a value or with list: true move to the part beside; " \
                                     "confirm steps a value on, opens the list of a row with list: true, the only way to change it, presses a button row or " \
                                     "has a keybind row wait for its key, as hotkey_field does: the help says \"Press the new key for Chat in Classic. Esc keeps F5.\", " \
                                     "a key another keybind has is refused with the buzzer and the help names that keybind (with hold_keys: a warning asks, Confirm or Cancel), " \
                                     "and Esc or Numpad 0 keeps the old key; while a row waits nothing else acts",
                            :pad => "as the keys; B keeps a waiting row's key", :mouse => "a click on a value's arrows steps it; a click on a row picks it; a click outside a waiting row keeps its key",
                            :make => lambda { |options| OptionsList.new(options) },
                            :options => lambda do |params|
                              options = common(params).merge(:only => options_filter(params), :mod => params[:mod] && params[:mod].to_s, :headings => params[:headings] != false,
                                                             :help_line => params[:help_line] != false, :help_window => params[:help_window], :help => params[:help] && params[:help].to_s,
                                                             :hold_keys => params[:hold_keys] == true, :untitled => params[:untitled] && params[:untitled].to_s,
                                                             :start => params[:start], :up_cancels => params[:up_cancels] == true)
                              options[:game_rows] = GameDrawing.row_layout(params[:game_rows]) if params[:game_rows]
                              options[:rows] = REMEMBERED_HOTKEYS if params[:hotkeys] == :remembered
                              options[:rows] = params[:rows] if params[:rows].respond_to?(:call)
                              options[:empty_text] = params[:empty].to_s if params[:empty]
                              options[:patched_rows] = params[:patched_rows] if params[:patched_rows]
                              options
                            end,
                            :wire => lambda do |part|
                              part.engine.on(:change) { |row, value| Layer.dispatch(part, :on_change, [row[:key], value]) }
                              part.engine.on(:enter) { Layer.dispatch(part, :on_enter, []) }
                              part.engine.on(:leave) { Layer.dispatch(part, :on_leave, []) }
                              part.engine.handler = lambda { |key| press_option(part, key) }
                            end,
                            :sync => lambda { |_part, _wanted| nil },
                            :follow => lambda { |part| part.engine.refresh })

        Declarations.define(:hotkey_field,
                            :summary => "A field the player presses to bind one of the keybinds mods define to another key, as the Keybinds tab of Settings does: " \
                                        "the keybind's name at its start and its key at its end.", :args => [:hotkey], :labelled => true,
                            :params => INPUT_LABEL.merge(:hotkey => { :type => :hotkey, :required => true, :doc => "the keybind it binds, as Mod_Framework::Hotkeys.define named it" },
                                                         :text => { :kind => :live, :type => :text, :doc => "the name at its start; the keybind's own name without its group by default" }),
                            :events => { :change => "the name of the key the player bound, such as \"F5\"" },
                            :keys => "confirm waits for one key: a free key binds as it is let go, unless another key was held with it; Esc, Numpad 0 " \
                                     "or a key bound to cancel keeps the old key; a key one of the game's buttons, the game, the framework or " \
                                     "another keybind has is refused with the buzzer, the field says why and waits on; while it waits, every " \
                                     "other key and every keybind stays quiet",
                            :pad => "A waits for a key; B keeps the old one", :mouse => "a click waits for a key; a click outside it keeps the old one",
                            :make => lambda { |options| HotkeyField.new(options) },
                            :options => lambda do |params|
                              common(params).merge(:action => params[:hotkey], :name => params[:text].nil? ? nil : params[:text].to_s, :acts => true)
                            end,
                            :wire => lambda { |part| part.engine.on(:change) { |key| Layer.dispatch(part, :on_change, [key]) } })

        # The text of the last chip of a chip_set that stands for the chips left out, by how many.
        MORE_CHIPS_TEXT = "+%d more"

        Declarations.define(:chip_set,
                            :summary => "A wrapping row of chips that only show, such as a mod's tags; each chip is a chip. A filter the player turns on and off is a checkbox, a switch or a toggle_group.",
                            :content => true, :labelled => true,
                            :params => INPUT_LABEL.merge(:most => { :type => :count, :values => [:fit], :default => :fit,
                                                                    :doc => "the most chips it shows, or :fit for as many as one row of its width holds; a last chip \"+3 more\" stands for the others and names them in its tooltip" }),
                            :keys => "none: the chips take no focus", :pad => "none",
                            :mouse => "the pointer shows a chip's tooltip; a click does nothing",
                            :make => lambda { |options| Chips.new(options) },
                            :options => lambda do |params|
                              options = common(params).merge(:more_text => MORE_CHIPS_TEXT)
                              most = params[:most] || :fit
                              if most == :fit
                                options[:most_rows] = 1
                              else
                                options[:most] = most
                              end
                              options
                            end,
                            :sync => lambda { |part, _wanted| Layer.sync_chips(part) })

        Declarations.define(:chip,
                            :summary => "One chip of a chip_set.", :args => [:text], :inside => [:chip_set], :common => false,
                            :params => { :text => { :type => :text, :doc => "what it says" },
                                         :icon => { :type => :icon, :doc => "an icon; a chip of an icon alone shows it in its middle" },
                                         :icons => { :type => :array, :doc => "several icons side by side in place of icon:, such as the elements a weapon strikes with" },
                                         :variant => { :values => [:filled, :outlined, :text], :default => :filled,
                                                       :doc => "its look, which the theme draws in its color: :filled the chip in it, :outlined its edge and text in it, :text its text in it" },
                                         :color => { :type => :color, :doc => "its color, which fills it; the theme's primary color without one" },
                                         :tooltip => Declarations::COMMON[:tooltip], :key => Declarations::COMMON[:key] },
                            :make => HELD, :options => NO_OPTIONS)

        Declarations.define(:select,
                            :summary => "A button that opens a menu of values below it: one is picked, or any number turned on with multi: true, " \
                                        "such as the filters of a list. Each value is a select_item.", :args => [:label], :content => true, :labelled => true,
                            :params => INPUT_LABEL.merge(:placeholder => { :kind => :live, :type => :text,
                                                                           :doc => "the button's text while no value is on, such as \"Filter\"; with multi: true it names how many are on, \"Filter (2)\"" },
                                                         :bind => { :kind => :bind, :doc => "a state that holds the value picked, both ways; with multi: true the values that are on, an Array" },
                                                         :multi => { :type => :bool, :default => false, :doc => "any number of values may be on; false keeps one, which a pick turns on and closes the menu, and the button shows it" },
                                                         :columns => { :type => :count, :values => [:auto], :default => :auto,
                                                                       :doc => "the menu's columns; :auto as many as keep it to most_rows: lines" },
                                                         :most_rows => { :type => :int, :default => 8, :doc => "the most lines of the menu with columns: :auto" },
                                                         :clear_text => { :type => :text, :doc => "an entry after the others that turns every value off, such as \"Clear\"" },
                                                         :steer => { :type => :id,
                                                                     :doc => "the id of a list in its window whose left edge and width its menu takes, and whose rows its clear_text: entry counts while a value is on" },
                                                         :button => { :type => :game_button,
                                                                      :doc => "one of the game's buttons that closes its open menu, such as the one a list's on_button: opens it with, or a Game Hotkey that mirrors it, whose key closes it while it is moved" }).merge(FORM_INPUT),
                            :events => { :change => "the value picked, nil once cleared; with multi: true the values that are on now",
                                         :open => "nothing; its menu opened", :close => "nothing; its menu closed" },
                            :actions => { :open_menu => { :doc => "opens its menu with the keys in it, such as from a list's on_button:",
                                                          :call => lambda { |part| part.engine.open_menu } },
                                          :close_menu => { :doc => "closes its menu", :call => lambda { |part| part.engine.close_menu } } },
                            :keys => "confirm opens the menu; in it the arrows move, confirm turns a value on or off, cancel, its button: or confirm on the button closes it",
                            :pad => "as the keys", :mouse => "a click opens and closes the menu; a click on a value turns it on or off",
                            :make => lambda { |options| Dropdown.new(options) },
                            :options => lambda do |params|
                              multi = params[:multi] == true
                              options = common(params).merge(:text => params[:placeholder].to_s, :multi => multi, :count_text => multi ? Dropdown::COUNT_TEXT : nil,
                                                             :columns => params[:columns] || :auto, :most_rows => params[:most_rows] || 8, :acts => true,
                                                             :button => select_button(params[:button]))
                              options[:clear_text] = params[:clear_text].to_s if params[:clear_text]
                              options
                            end,
                            :wire => lambda do |part|
                              part.engine.on(:change) { |values| Layer.choices_changed(part, values) }
                              part.engine.on(:open) { Layer.dispatch(part, :on_open, []) }
                              part.engine.on(:close) { Layer.dispatch(part, :on_close, []) }
                            end,
                            :sync => lambda { |part, _wanted| Layer.sync_choices(part, :select_item) },
                            :synced => lambda { |part| Layer.follow_steer(part) })

        Declarations.define(:select_item,
                            :summary => "One value of a select.", :args => [:text], :inside => [:select], :common => false,
                            :params => { :text => { :type => :text, :doc => "what it says" },
                                         :icon => { :type => :icon, :doc => "an icon before its text" },
                                         :value => { :doc => "what stands for it in the select's bound values; its text by default" },
                                         :disabled => Declarations::COMMON[:disabled], :key => Declarations::COMMON[:key] },
                            :make => HELD, :options => NO_OPTIONS)

        Declarations.define(:list,
                            :summary => "Rows to pick from, one per item; it stays one part however many rows it has.", :args => [:items],
                            :params => { :items => { :type => :array, :default => [], :doc => "the items, one row each" },
                                         :bind => { :kind => :bind, :doc => "the state that holds the picked item, both ways" },
                                         :bind_index => { :kind => :bind, :doc => "the state that holds the picked row's place, both ways" },
                                         :text => { :kind => :item, :doc => "an item's row text; the item itself by default" },
                                         :icon => { :kind => :item, :doc => "an item's icon before its text: an IconSet index, a name UI.icon gave one, or { file: }" },
                                         :right => { :kind => :item, :doc => "what an item's row says at its right end, such as a count; on a card, at the end of its name line, such as its version" },
                                         :row => { :kind => :item,
                                                   :doc => "an item's whole row, a Hash of :text, :icon, :right (a text, or parts [{ text:, icon:, color: }]), :right_color, :color, :disabled, :tooltip, :item (a game item shown as the game's menus show it), :faint, " \
                                                           ":label (a caption in the system color in a column before its text, see label_width:), " \
                                                           ":check (true or false draws an on/off box at its start, filled while true, nil none; confirm and a click on the box tell on_submit), " \
                                                           ":note and :note_color (a small text after its text, from the column note_at:, dim unless told), " \
                                                           ":badge and :badge_color (a count above 0 on a pill at its end, \"9+\" above 9, true a dot, in the color of what it means, see badge, the primary color unless told; its room kept while it shows nothing), " \
                                                           "and :value with :less and :more (a value at its right end between arrows in the primary color, which Left and Right step, see on_side; less: false or more: false dims that arrow " \
                                                           "and buzzes a step that way, see on_refuse; arrows: false draws the value without its arrows, for a value Left and Right do not step), :cells (its texts in the list's columns, see cells:); a row { heading: \"Online (2)\" } heads the rows under it " \
                                                           "across the whole row, line: true drawing a thin line in the edge color under it, and the cursor passes over it; an item that is such a Hash is its own row" },
                                         :cells => { :type => :array,
                                                     :doc => "the widths of the columns the rows' cells: stand in, such as [52, 172, nil, 64], each in pixels or nil to share the room left; " \
                                                             "a cell is a text, { text:, color:, typo:, align: :start, :center or :end } or { icons: [...] }, each cut with \"...\" to its column; " \
                                                             "a cell's avatar: { character:, index:, face:, hue:, image:, shape:, size:, width:, height: } draws that avatar before its text, and the rows grow to the highest avatar and 2 px above and below it" },
                                         :describe => { :type => :bool, :default => false,
                                                        :doc => "a row of a game item (its :item) shows the item's description as its tooltip, unless the row has a tooltip: of its own" },
                                         :escapes => { :type => :bool, :default => false, :doc => "the rows draw the game's text codes" },
                                         :dense => { :type => :bool, :default => false, :doc => "lower rows, as high as the theme's dense row" },
                                         :click_picks => { :type => :bool, :default => false,
                                                           :doc => "a click on any row picks it at once, such as a card that opens its page; else a click on another row only moves the cursor there" },
                                         :leave_ends => { :type => :bool, :default => false,
                                                          :doc => "Up on its first row and Down on its last move the focus to the part above or below instead of wrapping, Up to the text field that steers it when one does, as a search over a list" },
                                         :up_cancels => UP_CANCELS,
                                         :empty => { :type => :text, :doc => "what it says without items" },
                                         :filter => { :kind => :item,
                                                      :doc => "keeps only the items it answers true for, such as those the toggles over the list allow; a row with search: false, such as a Remove row, always shows" },
                                         :no_match => { :type => :text, :doc => "a dim row that shows once filter: keeps none of the items it was asked about, such as \"No item matches\"" },
                                         :submit_to => { :type => :id,
                                                         :doc => "the id: of another part of its window that a pick moves the focus to once on_submit heard it, such as the slots of the character picked" },
                                         :note_at => { :type => :measure,
                                                       :doc => "where the rows' notes start, so they stand in one column: pixels from a row's left, or texts, of which the widest fits before the notes after a row's box, label and icon; " \
                                                               "half the row by default; a long text pushes its note on" },
                                         :label_width => { :type => :measure, :doc => "the width of the rows' label: column: pixels, or texts of which the widest sets it; the widest label of all rows by default, so a filter never moves it; " \
                                                                              "a row without a label: starts at the left, and label: \"\" keeps the column" },
                                         :most_rows => { :type => :int, :doc => "the most rows, with look: :cards lines of cards, before it scrolls; 6 rows or 2 lines" },
                                         :rows_shown => { :type => :count, :values => [:fill],
                                                          :doc => "instead of most_rows:, a count of rows that share its height between them, each at least as high as its own, such as 6 rows of mods that fill a box, " \
                                                                  "with look: :cards a count of lines that share its height:; :fill shows as many whole rows as the room its column leaves holds" },
                                         :toggles => { :kind => :item,
                                                       :doc => "an item's toggles, small on/off buttons at its row's end: an Array of { text:, on:, tooltip:, color: }, filled while on; a row Hash takes toggles: too" },
                                         :reorder => { :values => [false, :within_group], :default => false,
                                                       :doc => ":within_group lets the player move a row within its group by a drag" },
                                         :follow_pointer => { :type => :bool, :default => false, :hidden => true,
                                                              :doc => "the cursor follows the pointer, as the rows of a menu do; only the framework's own menus take it" },
                                         :hover_lit => { :type => :bool, :default => false, :hidden => true,
                                                         :doc => "the pointer alone lights its rows, as the theme's picked row, the keys never reach it and a click takes a row at once; only the framework's menus for the mouse alone take it" },
                                         :move_hotkeys => { :type => :bool, :default => false, :hidden => true,
                                                            :doc => "with reorder:, the framework's keybinds Move Up and Move Down (I and K) move the cursor's row too; only the framework's own mod list takes them" },
                                         :group => { :kind => :item, :doc => "an item's group, which reorder: keeps it within; by default the heading row above it" },
                                         :look => { :values => [:rows, :cards], :default => :rows,
                                                    :doc => ":cards shows each item as a card on a dark plate: its picture across its top, its text, then its lines" },
                                         :columns => { :type => :int, :doc => "how many rows or cards stand side by side; 3 for cards, else 1; it may change while the list shows, such as 2 cards across beside an open drawer, and the cursor stays on its item, scrolled into sight" },
                                         :spacing => { :values => (0..6).to_a, :doc => "room between two columns of rows or cards, 4 px a unit; 2 for rows, else the cards' own" },
                                         :picture => { :kind => :item, :doc => "an item's picture: { file:, blur:, label:, badge: { text:, color: } }, blur: for a picture that spoils the story, marked Spoiler unless label: says otherwise, " \
                                                                                     "badge: a small text on a pill in its color at its top left, such as Installed in :success; a card shows it across its top, a row at its left; a row Hash takes picture: too" },
                                         :picture_width => { :type => :int, :default => 96, :doc => "the width of a picture at a row's left, its height 16:9 of it; a row Hash takes picture_width: too" },
                                         :check_color => { :type => :color,
                                                           :doc => "the color of the mark in a row's check: box while it is on, the primary color by default, such as :secondary for filters, as Material 3 colors filters" },
                                         :lines => { :kind => :item, :doc => "an item's lines under its text on a card or a row, such as [\"by Ana\", summary], on a card the last wrapped to two lines; a line is a text or { text:, color:, right: }, its right a text or parts [{ text:, icon:, color: }] at the line's end; a row Hash takes lines: too" } }.merge(BUTTONS).merge(HIGHLIGHT).merge(GAME_PANE),
                            :events => { :change => "the item the cursor moved to", :submit => "the item picked; without on_submit: the pick goes to the nearest on_submit: around the list",
                                         :toggle => "the item and the place of its toggle the player pressed, from 0; the toggle shows its new state once the items say so",
                                         :reorder => "the item the player moved and its new place among the items; the rows show the new order once the items have it",
                                         :side => "Left or Right stepped the value of an item's row: the item and -1 or 1; the row shows its new value once the items say so",
                                         :refuse => "the item of a row with disabled: true the player tried to pick, or the item and -1 or 1 of a step of a dim arrow, which buzzed" }.merge(PAGE_EVENT),
                            :keys => "Up/Down, Page Up/Down and Home/End move; a fresh press at an end wraps, but at the edge an arrow brought the focus in from " \
                                     "the opposite arrow goes back where it came from; confirm picks; Left and Right walk a row's toggles and confirm presses one; " \
                                     "on a row with a value Left and Right step it and stay in the row at its end; " \
                                     "the keys skip a list without bind:, bind_index:, on_submit:, on_change:, on_toggle:, on_side: or reorder:, which shows rows to read: no cursor, and the pointer neither lights nor picks them, while their tooltips show",
                            :pad => "the d-pad moves; A picks",
                            :mouse => "a click moves the cursor there, and a click on the cursor's row picks it, with click_picks: a click on any row; a click on a row's box moves the cursor there and picks at once; a click on a toggle presses it; " \
                                      "a click on the left or right half of a row's value steps it; " \
                                      "with reorder:, a drag moves a row within its group; the wheel scrolls and leaves the cursor on its row, to which an arrow, confirm, a button of on_button: or Move Up and Move Down come back",
                            :make => lambda { |options| List.new(options) },
                            :reads => GAME_PANE_READS, :follow => GAME_PANE_FOLLOW,
                            :options => lambda do |params|
                              params = GamePanes.list_params(params) if params[:game_window]
                              items = list_items(params)
                              rows = list_rows(params, items)
                              rows = GamePanes.with_looks(params[:game_window], rows) if params[:game_window]
                              cards = params[:look] == :cards
                              rows = cards ? card_rows(params, items, rows) : pictured_rows(params, items, rows)
                              reorder = params[:reorder] == :within_group
                              options = common(params).merge(pages(params)).merge(buttons(params)).merge(:rows => rows, :most_rows => params[:most_rows] || 6,
                                                                                  :acts => reorder || LIST_ACTIONS.any? { |name| !params[name].nil? },
                                                                                  :reorder => reorder, :move_hotkeys => reorder && params[:move_hotkeys] == true, :columns => params[:columns] || (cards ? 3 : 1),
                                                                                  :highlight => params[:highlight] && params[:highlight].to_s)
                              if cards
                                options.merge!(:row_height => card_height(params, rows), :most_rows => card_lines(params), :cell_gap => CARD_GAP)
                                options.delete(:height)
                              end
                              options[:cell_gap] = spacing(params[:spacing]) if params[:spacing]
                              options[:empty_text] = params[:empty].to_s if params[:empty]
                              options[:note_at] = params[:note_at] if params[:note_at]
                              labels = params[:label_width] || (list_labels(params) if params[:filter])
                              options[:label_width] = labels if labels
                              options[:cells] = Array(params[:cells]) if params[:cells]
                              options[:row_height] = Theme.rows[1] if params[:dense]
                              options[:row_height] = lined_height(rows) if !cards && rows.any? { |row| lined_row?(row) }
                              tallest = avatar_height(rows)
                              options[:row_height] = [options[:row_height].to_i, tallest].max if tallest > 0
                              options.merge!(:rows_shown => params[:rows_shown], :share_room => params[:rows_shown].is_a?(Integer)) if params[:rows_shown] && !cards
                              options[:escapes] = true if params[:escapes]
                              options[:describe] = true if params[:describe]
                              options[:click_picks] = true if params[:click_picks]
                              options[:leave_ends] = true if params[:leave_ends]
                              options[:up_cancels] = true if params[:up_cancels]
                              options[:follow_pointer] = true if params[:follow_pointer]
                              options[:check_color] = color(params[:check_color]) if params[:check_color]
                              options.update(:hover_lit => true, :pointer_only => true, :click_picks => true, :index => -1) if params[:hover_lit]
                              options[:sides] = true if rows.any? { |row| row.is_a?(Hash) && !row[:value].nil? }
                              params.key?(:game_window) ? GamePanes.pane_options(options, params) : options
                            end,
                            :wire => lambda do |part|
                              part.engine.on(:change) { |_row, index| Layer.list_moved(part, index) }
                              part.engine.on(:side) { |_row, index, step| Layer.dispatch(part, :on_side, [Layer.item_at(part, index), step]) }
                              part.engine.on(:submit) { |_row, index| Layer.list_submitted(part, index) }
                              part.engine.on(:toggle) { |_row, index, toggle| Layer.dispatch(part, :on_toggle, [Layer.item_at(part, index), toggle]) }
                              part.engine.on(:refuse) { |_row, index, step| Layer.dispatch(part, :on_refuse, [Layer.item_at(part, index), step]) }
                              part.engine.on(:moved) { |_row, from, to| Layer.list_reordered(part, from, to) }
                              wire_page(part)
                            end)

        # The params UI.patch sets on a game window itself.
        GAME_WINDOW = {
          :opacity => { :type => :int, :doc => "how see-through its frame and background draw, 0 to 255, on top of the look's own; its text stays whole, and 0 leaves out both" },
          :anchor => { :values => ZONES, :doc => "the zone of the screen it sits in, flush with the screen's edges there" },
          :at => { :type => :point, :doc => "an exact spot [x, y] on the screen" },
          :width => { :type => :int, :doc => "its width in pixels" },
          :height => { :type => :int, :doc => "its height in pixels" },
          :theme => { :type => :theme, :doc => ":game leaves it undressed; :player dresses it in the player's pick, a preset's name in that preset" },
          :movable => { :type => :bool, :doc => "true lets the player move it with Alt, where it then stays" },
          :key_help => { :type => :bool,
                         :doc => "true draws the screen's key help line at its bottom right corner instead of the screen's; false leaves the line out while the window is there, for a mod that shows a key help of its own" },
          :cover => { :type => :text, :doc => "a part of the framework by its #id, such as a pane of a redrawn screen: the window lies exactly over it, in its place and size, while it shows" },
          :cancel => { :values => [:ok], :doc => ":ok has cancel and Numpad 0 do what confirm does, for a window that reads only confirm, such as the game's result line of a job change, so it has the cancel way out" },
          :amount => { :type => :bool,
                       :doc => "true has the pointer work the window as an amount the arrows change, such as the shop's number: a notch of the wheel over it presses Right, away from the player, or Left once, a click on it confirms and a right click cancels" },
          :draw => { :values => [:game], :doc => ":game leaves the window to the game's drawing where the framework draws the game's windows" },
          :id => { :type => :id, :doc => "the id of the framework's view of the window, which UI.patch selects; its frame's id ends in _window" },
          :box => { :values => [:bottom, :art], :doc => "where the view lies: :bottom in the game's screen at the bottom middle, :art where the game places it on the art" },
          :zone => { :doc => "{ at:, order:, name: }: the view lies in that zone of the screen at that place in it, and the player moves it with Alt under that name" },
          :press => { :doc => "{ click:, right_click:, wheel:, active: }: the game's buttons a click or the wheel on the view presses, see contents" },
          :z => { :type => :int, :doc => "the view's z:, above the views of the windows it opens over" },
          :tabs => { :kind => :item,
                     :doc => "a lambda of the window answering the names of its items, or the name of its method that does, for a window that lays its items " \
                             "in one row and is no command window, such as a translation's own tab row: a screen frame draws it as tabs, one per name" }
        }

        # The looks a row of a game list window takes from the rows of a UI.patch of the window.
        GAME_ROW = {
          :name => { :type => :text, :doc => "the text the character's name in the row shows instead; a command's text is its name already" },
          :name_color => { :type => :color, :doc => "the color the character's name in the row draws in, or a command's text" },
          :grey => { :type => :bool, :doc => "true greys the row's texts, faces and icons" },
          :line_above => { :type => :color, :doc => "a line of that color along the row's top edge" }
        }

        Declarations.define(:command,
                            :summary => "A command of a game command window, such as the menu's, which a UI.patch of the window adds with "                                         "before, after, prepend or append; it works only there. Its id: is its symbol, which "                                         "other patches name as #id.", :args => [:text], :common => false,
                            :params => { :text => { :kind => :live, :type => :text, :doc => "what it says" },
                                         :id => { :type => :id, :required => true, :doc => "its symbol, unique in the window, such as :gear_compare" },
                                         :class => Declarations::COMMON[:class], :key => Declarations::COMMON[:key],
                                         :if => { :type => :gate, :doc => "asked each time the window makes its list; while it answers false the command takes no line" },
                                         :disabled => { :kind => :live, :type => :bool, :default => false, :doc => "true greys it out and a pick buzzes" },
                                         :visible => { :kind => :live, :type => :bool, :default => true, :doc => "false takes it off the list" },
                                         :icon => { :type => :int, :doc => "an IconSet index drawn before its text" },
                                         :badge => { :kind => :live, :doc => "a count above 0 on a pill at the end of its row, \"9+\" above 9; true shows a dot" },
                                         :badge_color => { :type => :color, :doc => "the color of what its badge means, such as :info for new medals; the primary color by default; see badge" } },
                            :events => { :click => "nothing; the player picked it. The window takes the keys again once the windows its handler opened closed" },
                            :keys => "as the game's own commands: confirm picks it", :pad => "as the keys", :mouse => "a click picks it",
                            :make => lambda { |_options| raise MarkupError, "command goes only into a game command window, through a UI.patch of it such as UI.patch \"Window_MenuCommand\"" })

        Declarations.define(:key_help,
                            :summary => "A line that names keys as the player bound them and what they do, as the game's key help does: \"X or Numpad 0: Close\"; each text starts with a capital.",
                            :params => { :entries => { :type => :array, :default => [],
                                                       :doc => "each { button:, key:, hotkey:, text: }: one of the game's buttons such as :B, a key's name or a keybind, and what it does; the pair [:L, :R], or the two Game Hotkeys that step a page, is named with a slash, such as \"Q/W\"" },
                                         :auto => { :type => :bool, :default => true,
                                                    :doc => "adds the keybinds and the game's buttons of the part in focus and of the parts it lies in, and the jump keys while a list with other parts around it is in focus, after its entries, or before its entry of cancel when that one ends them" },
                                         :game => { :type => :bool, :default => false,
                                                    :doc => "shows the running game scene's own key help line, such as \"D:Display only favorites\", in the game's words, after its entries and in place of auto:; the game's line then draws nothing" },
                                         :game_window => { :doc => "a window of the running game scene that shows the screen's key help as its text, such as the Library's line at its foot: its entries, split at the game's wide spaces, " \
                                                                   "after its entries and in place of auto:; the window draws nothing while the part is there, and nil, for a window the scene lacks, hides the part" },
                                         :chips => { :type => :bool, :default => false, :doc => "draws each entry's keys in a thin box in the theme's edge color and its text dim, in place of \"Keys: Text\"" } },
                            :keys => "none", :mouse => "none",
                            :make => lambda { |options| KeyHelp.new(options) },
                            :reads => GAME_PANE_READS,
                            :options => lambda do |params|
                              options = common(params).merge(:entries => Array(params[:entries]))
                              options[:chips] = true if params[:chips]
                              params.key?(:game_window) ? GamePanes.pane_options(options, params) : options
                            end,
                            :follow => lambda do |part|
                              GamePanes.place(part) if part.node.params.key?(:game_window)
                              Layer.follow_key_help(part)
                            end)

        # The call of a help line's handle that says a text until the focus moves.
        SAY = { :args => "text",
                :doc => "says a text, such as what just happened, until the focus moves; said right after a part took the focus, until the focus leaves that part; nil clears it",
                :call => lambda { |part, text| part.engine.say(text.nil? ? nil : text.to_s) } }

        Declarations.define(:help_line,
                            :summary => "A small dim line that tells what the part the player is on does: what say said last, else the typing_help: " \
                                        "of a text field of its window while it types, else the help: of the part under the pointer, else the help: " \
                                        "of the focused part or the nearest part holding it.",
                            :params => { :lines => { :type => :int, :default => 2, :doc => "the most lines it wraps to; the last ends in ... and the whole text becomes its tooltip" } },
                            :actions => { :say => SAY },
                            :keys => "none", :mouse => "none",
                            :make => lambda { |options| HelpLine.new(options) },
                            :options => lambda { |params| common(params).merge(:lines => params[:lines] || 2) })
      end
    end
  end
end
