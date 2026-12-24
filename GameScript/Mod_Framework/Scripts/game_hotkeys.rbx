#----------------------------------------------------------------
#  game_hotkeys.rbx
#
#  Changelog:
#      Paulinchen  2026-12-24: Left the windows that hold no input alone before a call reaches the places of their methods
#      Paulinchen  2026-12-11: Joined the jobs of one kind across screens into the Menu rows Previous, Next, Use and Open, and
#                              gave Remove the hiding of a skill type
#                            - Let a place read other buttons than its use follows, so Open answers Abilities' D and Poker's
#                              Shift from S, its wraps alone at work while no game hotkey is active
#      Paulinchen  2026-12-02: Named the keybinds F5 and Alt+Enter Display Mode and Engine Display Mode
#                            - Found the uses of a call without a list as their key and borrowed the original of each call of a place
#                            - Said in the Engine Fullscreen row's help that it does what Fullscreen does
#      Paulinchen  2026-11-16: Watched the keyboard keys of every gamepad button before one is held, so a number key held the
#                              first time in WASD no longer counts as a gamepad's press
#      Paulinchen  2026-11-15: Added the WASD rows Up, Down, Left, Right, Confirm and Cancel, which bind the keys of WASD's
#                              directions, confirm and cancel and never lose their key
#                            - Gave each game job one row with a fixed action under the sections Game Window, Movement, Menu and
#                              Dialogue or its screen's heading, which only the screens' own rows share a key across, gave Skip,
#                              Shortcut and Novel Window keys of their own in WASD and left Auto Mode on L alone there
#                            - Called a use that cannot move a keybind in its help
#                            - Left the screen pages to the Hotkeys page, which lists every use, and told a use's menu screen
#                            - Kept the key help names of the uses until the keys or the game's Button Explanation change
#                            - Named a part's extra button, its page step and a select's button by the game hotkey it mirrors
#                            - Read a game hotkey a framework part names in place of its button by its key while it is bound
#                            - Named a game hotkey that follows its buttons in a key help as the game's own key help names them
#                            - Left the game's own key uses on their buttons on JoiPlay
#      Paulinchen  2026-11-14: Took the engine's F1, F2, F12 and Alt+Enter as game hotkeys of Game Window, which the framework's DLL
#                              moves for the engine
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The game's own uses of its extra buttons (A, X, Y, Z, L and R), of Ctrl and of F5, F6 and F8,
  # one hotkey of the framework in the group "[Game Hotkeys]" per kind of job, under a section (Game
  # Window, Movement, Menu, Dialogue) or the heading of the one screen that does it, which the
  # player moves on the Keybinds page.
  #
  # Each use follows its button until the player binds it a key: then, inside its places (methods
  # of the game's scripts, each of a class and optionally of a scene), its button answers from that
  # key or a gamepad's press of the button, never from the button's keyboard keys, and the button
  # stays as it was everywhere else. Inside its help places the game's key name of that button
  # names the key. A place may read other buttons than its use follows: there those reads answer
  # for the use as its own buttons do, from its buttons while nothing is bound, and the game's key
  # names of them name its key. An F-key use answers every read of its F key from the bound key, and
  # an engine key (F1, F2, F12, Alt+Enter) is moved for the engine itself by EngineKeys. Of the places
  # running, the innermost that covers the button asked about decides; of places on one call, the
  # narrower class, then the one with a scene. The rows of two different screens' headings may share
  # a key, since two screens never show at once; a section's rows share none.
  #
  # In WASD Skip, Shortcut and Novel Window have keys of their own, which they hold as defaults, and
  # a use that follows fewer buttons there leaves the others idle in its places. WASD alone shows the
  # rows Up, Down, Left, Right, Confirm and Cancel, whose keys Controls reads for those buttons; they
  # have a key in WASD only and never lose it.
  #
  # A few texts of the game that name a key by hand are rewritten while WASD is in use or the use
  # they name is moved. A use whose places this game lacks keeps its button, and its row only
  # buzzes.
  module GameHotkeys
    # The first words of its rows' names.
    GROUP = "[Game Hotkeys] "

    # Who the wraps are registered by: the places, the help places and the text fixes.
    TAG = "Mod Framework game hotkeys"
    HELP_TAG = "Mod Framework game hotkey help"
    TEXT_TAG = "Mod Framework game texts"

    # The headings that no single screen owns, whose rows share a key with no other.
    SECTIONS = ["Game Window", "Movement", "Menu", "Dialogue"]

    # The buttons whose keys a WASD row binds.
    ROW_BUTTONS = [:UP, :DOWN, :LEFT, :RIGHT, :C, :B]

    # What the help of a row that follows two buttons adds in Classic.
    EITHER_KEY = "Either key works."

    # Windows' codes of the F keys of the F-key uses.
    GAME_KEYS = { :F5 => 0x74, :F6 => 0x75, :F8 => 0x77 }

    # The code a key row takes for the chord Alt+Enter, KeyNames.AltEnter in C#: Enter's code with
    # 0x100 for Alt, which no key has.
    ALT_ENTER = 0x10D

    # The engine's own keys with the codes that put each back on its row, and their names.
    ENGINE_KEYS = { :F1 => 0x70, :F2 => 0x71, :F12 => 0x7B, :alt_enter => ALT_ENTER }
    ENGINE_NAMES = { :F1 => "F1", :F2 => "F2", :F12 => "F12", :alt_enter => "Alt+Enter" }

    # Windows' codes of Enter and the Alt keys, which an unmoved Alt+Enter is read from.
    ENTER_KEY = 0x0D
    ALT_KEYS = [0xA4, 0xA5]

    # The F keys that answer also while a framework root holds the game's buttons: fullscreen and
    # the window's size.
    WINDOW_KEYS = [:F5, :F6]

    # Windows' codes of Ctrl, without a side and with each.
    CTRL_KEYS = [0x11, 0xA2, 0xA3]

    # The sided codes a key row reads for Shift and Ctrl, which F1 and a default name without side.
    SIDES = { 0x10 => [0xA0, 0xA1], 0x11 => [0xA2, 0xA3] }

    # The keys the engine reads as L and R whatever F1 binds.
    PAGE_KEYS = { :L => [0x21], :R => [0x22] }

    # The names of the buttons' keys in Classic until F1 binds others.
    CLASSIC_NAMES = { :A => "Shift", :X => "A", :Y => "S", :Z => "D", :L => "Q", :R => "W", :CTRL => "Ctrl" }

    # The buttons a gamepad presses.
    PAD_BUTTONS = [:A, :X, :Y, :Z, :L, :R]

    # The game's extra buttons a part takes with on_button:, which a game hotkey may name in their
    # place.
    EXTRA_BUTTONS = [:X, :Y, :Z]

    # The most places running at once; more means a fiber that waited inside one never came back.
    MOST_FRAMES = 64

    # The help line of a use whose places this game lacks.
    LACKING_HELP = "This keybind cannot move in this game."

    # A use of the game's: its action, heading, name, buttons (or nil), F key (or nil), places, help
    # places, its row's help (or its Classic and WASD helps), whether this game lacks every place of
    # it, its engine key (or nil), the buttons it follows in WASD (nil for its buttons) and the button
    # whose key it binds in WASD (nil for none but a WASD row).
    Use = Struct.new(:action, :heading, :name, :buttons, :game_key, :places, :help_places, :help, :lacking, :engine, :wasd_buttons, :row_button)

    # A place found in the game: its class or module, method, scene (nil for every scene), use,
    # whether the method is the module's own rather than an instance method, and its reads.
    Place = Struct.new(:klass, :method, :scene, :use, :single, :reads)

    # A button the game reads at a place or an F key, the use that answers it and the button or F
    # key that use follows for it.
    Read = Struct.new(:button, :use, :follows)

    # The places of the page steps: the lists, the saves, the backlog, the states, the item details,
    # the characters of the menu's screens, the library's jumps, the storehouse's steps of 10, the
    # name entry's letters and the options' big steps; and their help places.
    PAGE_PLACES = [["Window_Selectable", :process_cursor_move], ["Scene_File", :update_cursor], ["Window_BackLog", :process_cursor_move],
                   ["Window_States_Select", :process_cursor_move], ["EquipInfoScene", :update_all_windows], ["Window_Selectable", :process_handling, "Scene_Status"],
                   ["Window_SkillCommand", :process_handling], ["Window_Selectable", :process_handling, "Scene_Equip"],
                   ["Window_EquipItem", :process_handling, "Scene_Equip"], ["Window_EquipSlot", :process_handling, "Scene_Equip"],
                   ["Scene_EquipStoneActor", :update_socket_selection], ["Window_EnchantItemList", :process_handling], ["Window_EquipStone", :process_handling],
                   ["Foo::Ability::Window_AbilityType", :process_handling], ["Foo::Ability::Window_StandAbility", :process_handling],
                   ["Foo::Ability::Window_EquipAbility", :process_handling], ["Window_Library_MainCommand", :process_cursor_move],
                   ["Window_ItemKeep", :process_cursor_move], ["Window_NameInput", :process_cursor_move],
                   ["Window_ToneConfig", :process_cursor_move, nil, :inherited], ["Window_SoundConfig", :process_cursor_move, nil, :inherited]]
    PAGE_HELP_PLACES = [["ShowKey_Help", :lr_scroll], ["Help", :equip_info_change], ["ShowKey_Help", :lr_actor, "Scene_Status"], ["ShowKey_Help", :lr_actor, "Scene_Skill"],
                        ["ShowKey_Help", :lr_actor, "Scene_Equip"], ["ShowKey_Help", :lr_actor, "Scene_EquipStone"], ["ShowKey_Help", :lr_actor, "Scene_EquipStoneActor"],
                        ["ShowKey_Help", :lr_actor, "Scene_EquipStoneItem"], ["ShowKey_Help", :lr_actor, "Scene_Ability"], ["Help", :library],
                        ["ShowKey_Help", :lr_keep], ["Help", :config_tone], ["Help", :config_sound]]

    # What the keybinds of the Display Mode do, named as the Display tab of Settings names the row
    # and its values.
    DISPLAY_MODE_HELP = format("Switches the %s between %s and %s.", Screen::MODE_OPTION_NAME, Screen::WINDOW_MODE, Screen::BORDERLESS_MODE)

    # Every row of the game's uses in the page's order: heading, name, action, input (buttons, an F
    # key, an engine key or the button a WASD row binds), places, help places, help (or its Classic
    # and its WASD help) and
    # options: :wasd_key (its own key in WASD) and :wasd_buttons (the buttons it follows in WASD, the
    # others idle in its places there). A place is [class, method, scene, :inherited, options], all
    # but the first two optional; :inherited takes a method the class gets from a parent, which a
    # place otherwise must define itself; the option :reads names the buttons the place reads in
    # place of the use's buttons, one for each in their order, such as Abilities' Z for Open's Y.
    USES = [
      ["Game Window", Screen::MODE_OPTION_NAME, :game_fullscreen, :F5, [], [], DISPLAY_MODE_HELP],
      ["Game Window", "Window Size", :game_window_size, :F6, [], [], "Changes the size of the window."],
      ["Game Window", "Key Settings", :game_key_settings, :F1, [], [],
       ["Opens the game's key settings, where Confirm, Cancel and the game's buttons are set.", "Opens the game's key settings; in WASD only their gamepad buttons count."]],
      ["Game Window", "Frame Rate", :game_frame_rate, :F2, [], [], "Shows the frame rate in the window's title."],
      ["Game Window", "Back to Title", :game_back_to_title, :F12, [], [], "Returns to the title screen."],
      ["Game Window", "Engine #{Screen::MODE_OPTION_NAME}", :game_engine_fullscreen, :alt_enter, [], [], "The engine's own key. #{DISPLAY_MODE_HELP}"],
      ["Movement", "Up", :game_up, :UP, [], [], "Moves up, and the cursor in lists. The arrows work too.", { :wasd_key => 0x57 }],
      ["Movement", "Down", :game_down, :DOWN, [], [], "Moves down, and the cursor in lists. The arrows work too.", { :wasd_key => 0x53 }],
      ["Movement", "Left", :game_left, :LEFT, [], [], "Moves left, and the cursor in lists. The arrows work too.", { :wasd_key => 0x41 }],
      ["Movement", "Right", :game_right, :RIGHT, [], [], "Moves right, and the cursor in lists. The arrows work too.", { :wasd_key => 0x44 }],
      ["Movement", "Dash", :game_dash, [:A], [["Game_Player", :dash?]], [], "Held while walking, the hero runs."],
      ["Movement", "World Map", :game_world_map, [:L], [["Scene_Map", :update_draw_map]], [], "Shows the world map and where you are, on a field."],
      ["Movement", "Shortcut", :game_shortcut, [:Y, :Z], [["Scene_Map", :update_call_castle], ["Scene_Map", :update_change_party]], [],
       "On a field, calls the Pocket Castle; where the game splits the party, switches to the other party.", { :wasd_key => "F", :wasd_buttons => [:Y] }],
      ["Menu", "Confirm", :game_confirm, :C, [], [], "Talks and checks on the map, picks in menus, passes messages. Enter and Space work too.", { :wasd_key => 0x45 }],
      ["Menu", "Cancel", :game_cancel, :B, [], [], "Opens the menu on the map, goes back in menus, passes messages. Numpad 0 works too.", { :wasd_key => 0x1B }],
      ["Menu", "Previous Page", :game_previous_page, [:L], PAGE_PLACES, PAGE_HELP_PLACES,
       "Pages back in lists, saves, the backlog and item details; shows the character before in the menu's screens."],
      ["Menu", "Next Page", :game_next_page, [:R], PAGE_PLACES, PAGE_HELP_PLACES,
       "Pages on in lists, saves, the backlog and item details; shows the next character in the menu's screens."],
      ["Menu", "Details", :game_details, [:X],
       [["EquipInfoScene", :update], ["Window_SkillList", :process_handling, "Scene_Skill"], ["Window_SkillList", :process_handling, "Scene_Battle"],
        ["Foo::PTEdit::Window_PartyMember", :process_call_status, "Scene_PartyEdit"], ["Foo::PTEdit::Window_WaitMember", :process_handling, "Scene_PartyEdit"],
        ["MultiParty::Window_MultiMember", :process_call_status], ["Foo::PTEdit::Window_WaitMember", :process_handling, "Scene_MultiPartyEdit"],
        ["Foo::Ability::Window_StandAbility", :process_handling], ["Foo::Ability::Window_EquipAbility", :process_handling], ["AbilityForm::Scene_File", :update_savefile_selection]],
       [["Help", :equip_info_next], ["ShowKey_Help", :equip_info], ["Help", :library], ["Help", :shop_param_compare], ["Help", :item_info_change], ["Help", :item_info_exit],
        ["ShowKey_Help", :lr_skilldesc, "Scene_Skill"], ["ShowKey_Help", :lr_skilldesc, "Scene_Battle"], ["Scene_PartyEdit", :show_key_text], ["Help", :party_edit],
        ["Scene_MultiPartyEdit", :show_key_text], ["ShowKey_Help", :ability_form_show]],
       "Shows more about what the cursor is on: an item, a skill, a party member or an ability set."],
      ["Menu", "Remove", :game_remove, [:A],
       [["Window_EquipSlot", :process_handling], ["Window_EnchantItemList", :process_handling], ["Window_EquipStone", :process_handling],
        ["Scene_EquipStoneBase", :update_socket_selection], ["Scene_EquipStoneActor", :update_socket_selection], ["Foo::Ability::Window_EquipAbility", :process_handling],
        ["Foo::Ability::Window_AbilityType", :process_handling], ["Foo::PTEdit::Window_PartyMember", :process_move_member, "Scene_PartyEdit"],
        ["MultiParty::Window_MultiMember", :process_move_member], ["Window_SkillCommand", :process_handling]],
       [["ShowKey_Help", :equip_shift], ["ShowKey_Help", :stone_shift_all], ["ShowKey_Help", :stone_shift], ["ShowKey_Help", :ability_shift],
        ["ShowKey_Help", :ability_shift_all], ["Scene_PartyEdit", :show_key_text], ["Help", :party_edit], ["Scene_MultiPartyEdit", :show_key_text],
        ["ShowKey_Help", :stype_disable], ["Help", :skill_type_key]],
       "Takes off what the cursor is on: equipment, a gem or all gems, an ability or all of a type, a party member; in Skills, hides the skill type in battle and turns it off in auto mode."],
      ["Menu", "Favorite", :game_favorite, [:Y], [["FavoriteItem", :update]], [["ShowKey_Help", :favorite_item]], "Marks the item under the cursor as a favorite, or takes the mark away."],
      ["Menu", "Show Only Favorites", :game_show_only_favorites, [:Z], [["FavoriteItem", :update]], [["ShowKey_Help", :favorite_mode]], "Shows only the favorite items, or all again."],
      ["Menu", "State Info", :game_state_info, [:Y], [["Window_SkillList", :process_handling, "Scene_Skill"], ["Window_SkillList", :process_handling, "Scene_Battle"]], [],
       "Shows the states of the skill under the cursor, in Skills and in battle, while the game's option for it is on."],
      ["Menu", "Previous", :game_previous, [:Y], [["Foo::JobChange::Window_SortEval", :process_eval], ["Window_Library_MainCommand", :process_handling]],
       [["Help", :job_change], ["Scene_ActorSelectBase", :show_key_text], ["Help", :library]],
       "Sorts by the order before in Job Change; held, scrolls the text up in the Library."],
      ["Menu", "Next", :game_next, [:Z], [["Foo::JobChange::Window_SortEval", :process_eval], ["Window_Library_MainCommand", :process_handling]],
       [["Help", :job_change], ["Scene_ActorSelectBase", :show_key_text], ["Help", :library]],
       "Sorts by the next order in Job Change; held, scrolls the text down in the Library."],
      ["Menu", "Use", :game_use, [:A], [["Window_MenuCommand", :process_handling], ["Foo::JobChange::Window_ClassName", :process_handling]],
       [["Window_PartyRecover", :refresh], ["Scene_JobChange", :show_key_text]],
       "Heals the party in the main menu, as its Heal line says; uses EXP items on the job under the cursor in Job Change."],
      ["Menu", "Open", :game_open, [:Y],
       [["Window_EquipSlot", :process_handling], ["Foo::Ability::Window_AbilityType", :process_handling, { :reads => [:Z] }], ["Window_PokerManual", :update, { :reads => [:A] }]],
       [["ShowKey_Help", :equip_stone], ["ShowKey_Help", :ability_form_call, { :reads => [:Z] }], ["Window_PokerHelp", :refresh, { :reads => [:A] }]],
       "Opens the gems of the slot under the cursor in Equip and the ability sets in Abilities; opens and closes the rules in Poker."],
      ["Skills", "Sort Skill Types", :game_sort_skill_types, [:X], [["Window_SkillCommand", :process_handling], ["Window_SkillCommand", :cursor_movable?]],
       [["ShowKey_Help", :stype_move], ["Help", :skill_type_key]], "Held with Up or Down, moves the skill type; with cancel, puts the order back."],
      ["Equip", "Gems of the Item", :game_gems_of_the_item, [:A], [["Window_EquipItem", :process_handling]], [["ShowKey_Help", :equip_stone_a]], "Opens the gems of the item under the cursor."],
      ["Equip", "Stat Rates", :game_stat_rates, [:CTRL], [["Scene_Equip", :update]], [], "Shows the character's stat rates."],
      ["Party", "Favorite Member", :game_favorite_member, [:A],
       [["Foo::PTEdit::Window_WaitMember", :process_handling, "Scene_PartyEdit"], ["Foo::PTEdit::Window_WaitMember", :process_handling, "Scene_MultiPartyEdit"]],
       [["ShowKey_Help", :favorite_actor, "Scene_PartyEdit"], ["ShowKey_Help", :favorite_actor, "Scene_MultiPartyEdit"]],
       "Marks the member under the cursor as a favorite, or takes the mark away."],
      ["Party", "Sort", :game_sort, [:Y], [["Foo::PTEdit::Window_SortEval", :process_eval, "Scene_PartyEdit"], ["Foo::PTEdit::Window_SortEval", :process_eval, "Scene_MultiPartyEdit"]],
       [["Scene_PartyEdit", :show_key_text], ["Help", :party_edit], ["Scene_MultiPartyEdit", :show_key_text]], "Sorts the waiting members."],
      ["Party", "Warp To", :game_warp_to, [:Z], [["Foo::PTEdit::Window_WaitMember", :process_handling, "Scene_PartyEdit"]], [["Scene_PartyEdit", :show_key_text], ["Help", :party_edit]],
       "In the Pocket Castle, goes to where the member under the cursor stays."],
      ["Shop", "Next Stat Page", :game_next_stat_page, [:A], [["Window_ShopStatus", :update_page]], [], "Turns the stat comparison to its next page."],
      ["Library", "Pocket Castle Music", :game_pocket_castle_music, [:Y], [["LibraryMusic::Window_MainCommand", :process_handling]],
       [["LibraryMusic::Window_MainCommand", :show_key_text]], "Sets the picked piece as the Pocket Castle's music."],
      ["Name Entry", "Jump to OK", :game_jump_to_ok, [:A], [["Window_NameInput", :process_handling]], [], "Moves the cursor to OK."],
      ["Dialogue", "Skip", :game_skip_messages, [:X],
       [["Window_Message", :wait], ["Window_Message", :wait_for_one_character], ["Window_Message", :input_pause], ["Window_Message", :message_pause_input],
        ["Window_NovelMessage", :input_pause], ["Game_Interpreter", :command_111], ["Game_Enemy", :battle_show_skip?], ["Scene_Battle", :battle_show_skip?]], [],
       "Held, passes messages at once and skips battle animations.", { :wasd_key => "Ctrl" }],
      ["Dialogue", "Fast Text", :game_fast_text, [:A],
       [["Window_ScrollText", :show_fast?], ["Scene_Battle", :show_fast?], ["Scene_CasinoBase", :show_fast?], ["Window_Library_RightMain", :scroll_down],
        ["Window_Library_RightMain", :scroll_up]], [], "Held, speeds up battle text, rolling text and the library's scrolling."],
      ["Dialogue", "Hide Window", :game_hide_window, :F8, [], [], "Hides the message window until pressed again, in novel scenes too."],
      ["Dialogue", "Novel Window", :game_novel_window, [:Y, :Z], [["Window_NovelMessage", :update_flip_hide]], [],
       "Hides and pauses the novel scene's window until pressed again.", { :wasd_key => "H", :wasd_buttons => [:Y] }],
      ["Dialogue", "Auto Mode", :game_auto_mode, [:L, :R], [["Window_NovelMessage", :update_flip_auto]], [], "Turns the novel scenes' auto mode on or off.", { :wasd_buttons => [:L] }]
    ]

    # The game's story texts that name a key by hand, each line as the game writes it with the line
    # it becomes (the key's name goes in for %s), the use it names and where it stands, for the log.
    TEXT_LINES = {
      "\\n<Guard>Try pressing Q or W when you're outside. It should display the world map and your current location." =>
        ["\\n<Guard>Try pressing %s when you're outside. It should display the world map and your current location.", :game_world_map, "map 5 event 57"],
      "\\n<Youth>Try holding down button 4 during conversations and events. You'll speed right through the text." =>
        ["\\n<Youth>Try holding down %s during conversations and events. You'll speed right through the text.", :game_skip_messages, "map 8 event 17"],
      "\\n<Alice>Try it out with the slime you just recruited. Use Button 1 (Shift on the keyboard) in the organization screen to remove her from the party." =>
        ["\\n<Alice>Try it out with the slime you just recruited. Use %s in the organization screen to remove her from the party.",
         :game_remove, "map 126 event 1"],
      "\\n<Ilias>Try it out with the slime you just recruited. Use Button 1 (Shift on the keyboard) in the organization screen to remove her from the party." =>
        ["\\n<Ilias>Try it out with the slime you just recruited. Use %s in the organization screen to remove her from the party.",
         :game_remove, "map 126 event 1"],
      "\\n<Scholar>If that happens, if you use button 1 (Shift on the keyboard) and... the whole skill type will no longer be displayed in combat." =>
        ["\\n<Scholar>If that happens, if you use %s and... the whole skill type will no longer be displayed in combat.", :game_remove, "map 252 event 30"],
      "\\n<Scholar>They will only be temporarily hidden and not forgotten, so don't worry. If you press button 1 again, you will make them appear again." =>
        ["\\n<Scholar>They will only be temporarily hidden and not forgotten, so don't worry. If you press %s again, you will make them appear again.",
         :game_remove, "map 252 event 30"],
      "Shall we enter the Towers of Light and Darkness?\\n[To switch between 2 parties press D on keyboard.]" =>
        ["Shall we enter the Towers of Light and Darkness?\\n[To switch between 2 parties press %s.]", :game_shortcut, "common event 9041"]
    }

    # The texts the translation's skill and state windows draw by hand, each with the line it
    # becomes (the key's name goes in for %s) and the use it names, in the skills screen and in
    # battle alike.
    DRAWN_TEXTS = {
      "A:More Results" => ["%s:More Results", :game_details],
      "S:View State Info" => ["%s:View State Info", :game_state_info]
    }

    # The windows that draw DRAWN_TEXTS.
    DRAWING_WINDOWS = ["Window_Item_Description", "Window_Wall_Description"]

    # The key help of the translation's states window, which names confirm and cancel by hand, and
    # the line it becomes in WASD (confirm's and cancel's names go in).
    STATES_KEYS = " ↑↓:Allies/Enemies, ←→:Select Combatant, Z:Details, X:Exit"
    STATES_KEYS_WASD = " ↑↓:Allies/Enemies, ←→:Select Combatant, %s:Details, %s:Exit"

    # What ends the entry of the party edit's key help that names Favorite Member, in a list whose
    # entries name its button through one key name.
    FAVORITE_END = ":Favorite"

    # The uses in their order, and by action.
    @uses = []
    @by_action = {}

    # The places and help places found, by method.
    @places = {}
    @help_places = {}

    # The reads of the F-key uses by F key.
    @game_keys = {}

    # Whether a moved read reads the button it follows now, while which no place answers.
    @following = false

    # The places and help places running, innermost last: each Hash of a button and its read.
    @stack = []
    @help_stack = []

    # Which read each button is on each kind of call, by kind, method, the scene's class and
    # the class of what the call runs on, so a call finds it without a list as its key.
    @mappings = {}

    # The keys' serial @active was worked out at, whether a game hotkey is bound in the layout in use,
    # without which only the wraps of moved reads do anything, and the bound key of each use by
    # action, which a read inside a place asks many times a frame.
    @serial = nil
    @active = false
    @codes = {}

    # The key help name of each use by action, which every key help in view asks every few frames,
    # with the keys' serial and the game's Button Explanation they were named under.
    @help_names = {}
    @help_serial = nil
    @help_explanation = nil

    # The frame each bound key went down in, by its code.
    @starts = {}

    # The press of each use logged last, by action.
    @logged = {}

    extend Logging

    # The methods of the game's windows that read buttons only while the window holds the input.
    INPUT_METHODS = [:process_handling, :process_cursor_move]

    # What starts this script's lines in the log.
    LOG_TAG = "hotkeys"

    # Defines the game hotkeys, once as the framework loads, after its own.
    def self.define_all
      USES.each do |heading, name, action, input, places, help_places, help, options|
        options ||= {}
        buttons = input.is_a?(Array) ? input : nil
        use = Use.new(action, heading, name, buttons, GAME_KEYS.key?(input) ? input : nil, places, help_places, help, false,
                      ENGINE_KEYS.key?(input) ? input : nil, options[:wasd_buttons], ROW_BUTTONS.include?(input) ? input : nil)
        @uses << use
        @by_action[action] = use
        @game_keys[use.game_key] = Read.new(use.game_key, use, use.game_key) if use.game_key
        Hotkeys.define(action, :game => use, :wasd_key => options[:wasd_key], :name => "#{GROUP}#{heading}: #{name}", :help => Array(help).first)
      end
    end

    # Finds a use by its action.
    #
    # @param action [Symbol] The action.
    # @return [Use, nil] The use, nil for none.
    def self.use(action)
      @by_action[action]
    end

    # Tells whether an action names a game hotkey a part may mirror where it names a game button: one
    # whose use is a single extra button (X, Y or Z).
    #
    # @param action [Symbol] The action.
    # @return [Boolean] Whether it does.
    def self.extra_button?(action)
      button = extra_button(action)
      !button.nil?
    end

    # Tells the extra button a game hotkey mirrors, for a part that names it in place of the button.
    #
    # @param action [Symbol] The action.
    # @return [Symbol, nil] The button (:X, :Y or :Z), nil for an action that is no such game hotkey.
    def self.extra_button(action)
      use = @by_action[action]
      use && use.buttons && use.buttons.size == 1 && EXTRA_BUTTONS.include?(use.buttons.first) ? use.buttons.first : nil
    end

    # Reads one of the game's buttons a framework part names, or the game hotkey that mirrors an
    # extra button in its place, inside a root that holds the game's buttons: while that hotkey is
    # bound, its key and a gamepad's press of the button answer, the button's keyboard keys not;
    # else the button as Capture reads it. A press of the bound key is logged.
    #
    # @param name [Symbol] The button, such as :Z, or a game hotkey, such as
    #   :game_show_only_favorites.
    # @param method [Symbol] :press? or :trigger?.
    # @return [Boolean] The answer.
    def self.part_says?(name, method)
      button = extra_button(name)
      use = button && @by_action[name]
      code = use ? bound_code(use) : 0
      return UI::Engine::Capture.send(method, button || name) unless code > 0

      by_key = key_says?(method, code)
      note_press(use, code) if by_key
      by_key || pad_says?(method, button)
    end

    # Tells the page-stepping game hotkey an action names, where a part names one in place of the L
    # or R button for on_page.
    #
    # @param action [Symbol] The action.
    # @return [Boolean] Whether it is a game hotkey of one button, L or R.
    def self.page_button?(action)
      use = @by_action[action]
      use && use.buttons && use.buttons.size == 1 && [:L, :R].include?(use.buttons.first) ? true : false
    end

    # Tells the help of a use's row in the layout in use: its own, which in Classic adds that either
    # key works where it follows two buttons.
    #
    # @param use [Use] The use.
    # @return [String] Its help, or that this game lacks it.
    def self.row_help(use)
      return LACKING_HELP if use.lacking

      layout = UI::Engine::Controls.layout
      helps = Array(use.help)
      help = layout == UI::Engine::Controls::WASD ? helps.last : helps.first
      use.buttons && buttons_in(use, layout).size > 1 ? "#{help} #{EITHER_KEY}" : help
    end

    # Tells the screen a use belongs to, whose rows share a key with those of any other screen.
    #
    # @param use [Use, nil] The use, nil for a mod's hotkey.
    # @return [String, nil] The screen's heading, nil for a mod's hotkey and a section's row.
    def self.menu_screen(use)
      use && !SECTIONS.include?(use.heading) ? use.heading : nil
    end

    # Tells why a use's row does not wait for a key: this game lacks every place of it.
    #
    # @param use [Use] The use.
    # @return [String, nil] Why, nil while it moves.
    def self.fixed(use)
      use.lacking ? "#{full_name(use.action)} cannot move in this game" : nil
    end

    # Tells whether two hotkeys may share a key: the rows of two different screens' headings.
    #
    # @param one [Use, nil] The one's use, nil for a mod's hotkey.
    # @param other [Use, nil] The other's.
    # @return [Boolean] Whether they may.
    def self.share?(one, other)
      return false unless one && other && one.heading != other.heading

      !SECTIONS.include?(one.heading) && !SECTIONS.include?(other.heading)
    end

    # Tells the buttons a use follows in a layout.
    #
    # @param use [Use] The use.
    # @param layout [String] The layout.
    # @return [Array<Symbol>] Its buttons, in WASD its :wasd_buttons where it has them; none for a
    #   use of a key or a WASD row.
    def self.buttons_in(use, layout)
      layout == UI::Engine::Controls::WASD && use.wasd_buttons ? use.wasd_buttons : use.buttons.to_a
    end

    # Names a use's input in a layout, as its row shows it while it follows its input.
    #
    # @param use [Use] The use.
    # @param layout [String] The layout.
    # @return [String] Such as "S or D", "Ctrl", "F5" or "Alt+Enter"; "None" for a WASD row, which
    #   follows no input.
    def self.input_name(use, layout)
      return use.game_key.to_s if use.game_key
      return ENGINE_NAMES[use.engine] if use.engine
      return Options::Keys.name(Hotkeys::UNBOUND) if use.row_button

      buttons_in(use, layout).map { |button| button_name(button, layout) }.uniq.join(" or ")
    end

    # Names a use's input as the game's own key help names it while the use follows it: its
    # buttons by UI::Game.key_name, so in Classic the game's Button Explanation option counts, as
    # it does for a key help entry of a button.
    #
    # @param use [Use] The use.
    # @return [String] Such as "S or D" with the keyboard's names, or the gamepad's numbers.
    def self.key_help_name(use)
      serial = UI::Engine::Serials.serial(:keys)
      explanation = UI::Game.button_explanation
      unless serial == @help_serial && explanation == @help_explanation
        @help_names = {}
        @help_serial = serial
        @help_explanation = explanation
      end
      @help_names[use.action] ||= named_for_key_help(use)
    end

    # Names a use's input for key_help_name.
    #
    # @param use [Use] The use.
    # @return [String] The name.
    def self.named_for_key_help(use)
      return input_name(use, UI::Engine::Controls.layout) unless use.buttons

      buttons_in(use, UI::Engine::Controls.layout).map { |button| button == :CTRL ? CLASSIC_NAMES[:CTRL] : UI::Game.key_name(button) }.uniq.join(" or ")
    end
    private_class_method :named_for_key_help

    # Names the key of one of the game's buttons in a layout.
    #
    # @param button [Symbol] The button.
    # @param layout [String] The layout.
    # @return [String] Such as "2" in WASD and "S" in Classic for Y.
    def self.button_name(button, layout)
      return CLASSIC_NAMES[:CTRL] if button == :CTRL
      return UI::Engine::Controls.wasd_name(button) if layout == UI::Engine::Controls::WASD

      UI::Engine::Pad.key_name(button) || CLASSIC_NAMES[button] || button.to_s
    end

    # Lists the keys of a use's input in a layout, which put it back on its input on its row.
    #
    # @param use [Use] The use.
    # @param layout [String] The layout.
    # @return [Array<Integer>] Windows' codes, sided Shift and Ctrl among them; ALT_ENTER for
    #   Alt+Enter.
    def self.input_keys(use, layout)
      return [GAME_KEYS[use.game_key]] if use.game_key
      return [ENGINE_KEYS[use.engine]] if use.engine

      codes = buttons_in(use, layout).map do |button|
        next CTRL_KEYS if button == :CTRL

        layout == UI::Engine::Controls::WASD ? UI::Engine::Controls.wasd_keys[button].to_a : UI::Engine::Pad.keys(button)
      end.flatten
      with_sides(codes)
    end

    # Adds the sided codes a key row reads to Shift and Ctrl.
    #
    # @param codes [Array<Integer>] Windows' codes.
    # @return [Array<Integer>] The codes with the sided ones.
    def self.with_sides(codes)
      (codes + codes.map { |code| SIDES[code] || [] }.flatten).uniq
    end

    # Tells whether a game hotkey is bound in the layout in use, or in WASD a use follows fewer
    # buttons, worked out anew once the keys' serial changed; while neither, every wrap but those of
    # places with a moved read only runs the game's method.
    #
    # @return [Boolean] Whether one is.
    def self.active?
      serial = UI::Engine::Serials.serial(:keys)
      return @active if serial == @serial

      @serial = serial
      watch_keyboard_keys
      @codes = {}
      @uses.each { |each| @codes[each.action] = Hotkeys.code(each.action).to_i }
      @active = @codes.values.any? { |code| code > 0 } || (UI::Engine::Controls.wasd? && @uses.any? { |each| each.wasd_buttons })
    end

    # Has the DLL read the keyboard keys of every button a gamepad presses, of either layout, before
    # one is held.
    #
    # A key reads up until the tick after it is first watched, so a key held unwatched would count as
    # the gamepad's press of its button.
    def self.watch_keyboard_keys
      PAD_BUTTONS.each { |button| UI::Engine::Key.watch(*keyboard_keys(button)) }
    end
    private_class_method :watch_keyboard_keys

    # Tells the key bound to a use in the layout in use.
    #
    # @param use [Use] The use.
    # @return [Integer] Windows' code of the key, 0 while the use follows its input.
    def self.bound_code(use)
      active?
      @codes[use.action].to_i
    end

    # Tells whether a read of one of the game's buttons asks answer: while a game hotkey is active, or
    # a place runs, which then is one with a moved read.
    #
    # @return [Boolean] Whether it does.
    def self.answers?
      !@stack.empty? || active?
    end

    # Answers a read of one of the game's buttons for the game hotkey that holds it now: an F-key
    # use for its F key, else the innermost place running that covers the button.
    #
    # @param method [Symbol] :press?, :trigger? or :repeat?.
    # @param button [Symbol] The button.
    # @return [Boolean, nil] The answer from the bound key or a gamepad's press of the button the use
    #   follows, while nothing is bound from that button where the place reads another, false for a
    #   button the use does not follow in WASD; nil while the use follows the button read or no place
    #   covers it.
    def self.answer(method, button)
      return nil if @following

      read = @game_keys[button] || placed_read(button)
      return nil unless read

      use = read.use
      code = bound_code(use)
      unless code > 0
        return false if idle?(use, read.follows)

        return read.follows == button ? nil : following { ::Input.send(method, read.follows) }
      end
      by_key = key_says?(method, code)
      note_press(use, code) if by_key
      by_key || pad_says?(method, read.follows)
    end

    # Runs a block that reads the button a moved read follows, through Input or the game's key
    # names, with no place answering, so that button reads as it does outside every place.
    #
    # @yieldreturn [Object] The read.
    # @return [Object] What the block answers.
    def self.following
      @following = true
      yield
    ensure
      @following = false
    end
    private_class_method :following

    # Tells whether a button is idle in a use's places: in WASD one of its buttons it does not follow
    # there, such as Auto Mode's R.
    #
    # @param use [Use] The use.
    # @param button [Symbol] The button.
    # @return [Boolean] Whether it is.
    def self.idle?(use, button)
      use.wasd_buttons && UI::Engine::Controls.wasd? && !use.wasd_buttons.include?(button) ? true : false
    end
    private_class_method :idle?

    # Tells whether an F key answers while a framework root holds the game's buttons: fullscreen and
    # the window's size, unless a field types or a key row waits for its key.
    #
    # @param button [Symbol] The button asked about.
    # @return [Boolean] Whether it does.
    def self.window_key?(button)
      WINDOW_KEYS.include?(button) && !UI.typing? && !UI::Engine::KeyCapture.waiting?
    end

    # Names a button inside a help place running: the key of the use it names there while that use
    # is bound, else where the place reads another button, the button the use follows.
    #
    # @param button [Symbol] The button, such as :A.
    # @return [String, nil] The key's name, nil while no help place names a bound use's button or a
    #   moved one.
    def self.help_name(button)
      return nil if @following || @help_stack.empty?

      read = innermost(@help_stack, button)
      return nil unless read

      code = bound_code(read.use)
      return Options::Keys.name(code) if code > 0

      read.follows == button ? nil : following { UI::Game.key_name(read.follows) }
    end

    # Tells whether a game hotkey's key is held now, as the game's own read at its place would:
    # its button through Input while it follows it, else the bound key or a gamepad's press of the
    # button; idle while a root holds the game's buttons or a field types, as Input is.
    #
    # @param use [Use] The use.
    # @return [Boolean] Whether it is held.
    def self.held?(use)
      read(use, :press?)
    end

    # Tells whether a game hotkey's key went down in this frame, as held? does for a key held.
    #
    # @param use [Use] The use.
    # @return [Boolean] Whether it did.
    def self.pressed?(use)
      read(use, :trigger?)
    end

    # Reads a game hotkey as held? and pressed? tell it.
    #
    # @param use [Use] The use.
    # @param method [Symbol] :press? or :trigger?.
    # @return [Boolean] The answer.
    def self.read(use, method)
      return false if UI.typing?

      code = bound_code(use)
      if code > 0
        return false unless UI::Engine::Buttons.passes?

        return key_says?(method, code) || (use.buttons ? use.buttons.any? { |button| pad_says?(method, button) } : false)
      end
      return engine_key_says?(use.engine, method) if use.engine

      (use.game_key ? [use.game_key] : buttons_in(use, UI::Engine::Controls.layout)).any? { |button| ::Input.send(method, button) }
    end

    # Reads an engine key on its own key, which the game's Input does not know: F1, F2 or F12, or
    # Enter with an Alt held.
    #
    # @param engine [Symbol] :F1, :F2, :F12 or :alt_enter.
    # @param method [Symbol] :press? or :trigger?.
    # @return [Boolean] Whether it is held, or went down in this frame.
    def self.engine_key_says?(engine, method)
      key = UI::Engine::Key
      code = engine == :alt_enter ? ENTER_KEY : ENGINE_KEYS[engine]
      key.watch(code, *ALT_KEYS)
      return false if engine == :alt_enter && !ALT_KEYS.any? { |alt| key.down?(alt) }

      method == :press? ? key.down?(code) : key.triggered?(code)
    end
    private_class_method :engine_key_says?

    # Finds the places, wraps them and the help places, logs what this game lacks, and rewrites the
    # texts that name a key by hand. Called once the game runs with the DLL; where the player picks
    # no layout, as on JoiPlay, nothing is wrapped and the game's uses keep their buttons.
    def self.start
      return log("the game's own key uses keep their buttons on JoiPlay") unless UI::Engine::Controls.supported?

      missing = Hash.new { |hash, key| hash[key] = [] }
      @uses.each do |each|
        found = each.places.map { |spec| add_place(spec, each, @places, missing) }.compact
        each.help_places.each { |spec| add_place(spec, each, @help_places, nil) }
        each.lacking = each.buttons && found.empty? ? true : false
      end
      wrap(@places, TAG, :place)
      wrap(@help_places, HELP_TAG, :help)
      log_missing(missing)
      fix_texts
    end

    # Finds a place in the game and keeps it.
    #
    # @param spec [Array] [class, method, scene, :inherited, options], see USES.
    # @param use [Use] Its use.
    # @param kept [Hash] The places by method it goes into.
    # @param missing [Hash, nil] Where a place not found is noted by its use, nil to note nothing.
    # @return [Place, nil] The place, nil for one this game lacks.
    def self.add_place(spec, use, kept, missing)
      options = spec.last.is_a?(Hash) ? spec.last : {}
      name, method, scene_name, inherited = options.empty? ? spec : spec[0...-1]
      klass = constant(name)
      scene = scene_name ? constant(scene_name) : nil
      place = klass && (scene || !scene_name) ? place_of(klass, method, scene, use, inherited) : nil
      missing[use] << "#{name}##{method}" if missing && !place
      return nil unless place

      place.reads = (options[:reads] || use.buttons).each_with_index.map { |button, at| Read.new(button, use, use.buttons[at]) }
      (kept[method] ||= []) << place
      place
    end
    private_class_method :add_place

    # Makes a place of a class's or module's method: an instance method the class defines itself
    # (or gets from a parent where the place says so), else a module's own method.
    #
    # @param klass [Module] The class or module.
    # @param method [Symbol] The method.
    # @param scene [Class, nil] The scene it is a place in, nil for every scene.
    # @param use [Use] Its use.
    # @param inherited [Symbol, nil] :inherited takes a method the class gets from a parent.
    # @return [Place, nil] The place, nil where the method is not there.
    def self.place_of(klass, method, scene, use, inherited)
      if klass.method_defined?(method) || klass.private_method_defined?(method)
        return nil unless inherited || klass.instance_method(method).owner == klass

        return Place.new(klass, method, scene, use, false)
      end
      single = klass.singleton_class
      single.method_defined?(method) || single.private_method_defined?(method) ? Place.new(klass, method, scene, use, true) : nil
    end
    private_class_method :place_of

    # Finds a class or module by its name, such as "Foo::Ability::Window_EquipAbility".
    #
    # @param name [String] The name.
    # @return [Module, nil] It, nil where the game has none.
    def self.constant(name)
      name.split("::").inject(Object) do |space, part|
        return nil unless space.is_a?(Module) && space.const_defined?(part, false)

        space.const_get(part, false)
      end
    end
    private_class_method :constant

    # Wraps the method of every place once where the class gets it from, so each call runs inside
    # its frame; the wrap of a place with a moved read runs it also while no game hotkey is active.
    # A window's method that reads no button while the window holds no input runs without one then.
    #
    # @param places [Hash] The places by method.
    # @param tag [String] Who wraps.
    # @param kind [Symbol] :place or :help.
    def self.wrap(places, tag, kind)
      moved = {}
      places.each do |method, list|
        list.each { |place| moved[[owner_of(place), method]] ||= place.reads.any? { |read| read.button != read.follows } }
      end
      moved.each do |(owner, method), always|
        guard = INPUT_METHODS.include?(method) && owner <= ::Window_Selectable ? "active" : nil
        Hooks.around(owner, method, tag, nil, :lend => true, :guard => guard) { |object, _args, original| Mod_Framework::GameHotkeys.run(kind, method, object, original, always) }
      end
    end
    private_class_method :wrap

    # Tells where a place's method is wrapped: where its class gets it from.
    #
    # @param place [Place] The place.
    # @return [Module] The class, module or singleton class that defines the method.
    def self.owner_of(place)
      place.single ? place.klass.singleton_class : place.klass.instance_method(place.method).owner
    end
    private_class_method :owner_of

    # Runs a wrapped method inside the frame of its places: while it runs, the buttons its places
    # cover answer for their uses.
    #
    # @param kind [Symbol] :place or :help.
    # @param method [Symbol] The method.
    # @param object [Object] What it runs on.
    # @param original [Hooks::Original] Runs the game's method.
    # @param always [Boolean] Whether a place of the wrap has a moved read, which answers while no
    #   game hotkey is active too.
    # @return [Object] What the game's method returns.
    def self.run(kind, method, object, original, always = false)
      return original.call unless always || active?

      frame = mapping(kind, method, object)
      return original.call unless frame

      stack = kind == :place ? @stack : @help_stack
      if stack.size >= MOST_FRAMES
        log_once([:frames, kind], "#{stack.size} game hotkey places of kind #{kind} were still running, so they were dropped; a waiting fiber never came back")
        stack.clear
      end
      stack.push(frame)
      begin
        original.call
      ensure
        at = stack.rindex { |each| each.equal?(frame) }
        stack.delete_at(at) if at
      end
    end

    # Tells which read each button is in a call: of the places on the method that cover the object
    # and the scene, the narrower class, then the one with a scene. Kept per class, method and scene.
    #
    # @param kind [Symbol] :place or :help.
    # @param method [Symbol] The method.
    # @param object [Object] What it runs on.
    # @return [Hash{Symbol => Read}, nil] Each button with its read, nil for none.
    def self.mapping(kind, method, object)
      scene = UI::Game.current_scene
      klass = object.is_a?(Module) ? object : object.class
      known = ((@mappings[kind] ||= {})[method] ||= {})[scene.class] ||= {}
      return known[klass] if known.key?(klass)

      best = {}
      ((kind == :place ? @places : @help_places)[method] || []).each do |place|
        next unless covers?(place, object) && (place.scene.nil? || scene.is_a?(place.scene))

        rank = [place.single ? 0 : object.class.ancestors.index(place.klass).to_i, place.scene ? 0 : 1]
        place.reads.each { |read| best[read.button] = [rank, read] if best[read.button].nil? || (rank <=> best[read.button][0]) < 0 }
      end
      mapped = {}
      best.each { |button, ranked| mapped[button] = ranked[1] }
      known[klass] = mapped.empty? ? nil : mapped
    end
    private_class_method :mapping

    # Tells whether a place covers a call on an object.
    #
    # @param place [Place] The place.
    # @param object [Object] What the call runs on.
    # @return [Boolean] Whether it does.
    def self.covers?(place, object)
      place.single ? object.equal?(place.klass) : object.is_a?(place.klass)
    end
    private_class_method :covers?

    # Finds the read of the innermost place running that covers a button.
    #
    # @param button [Symbol] The button.
    # @return [Read, nil] The read, nil for none.
    def self.placed_read(button)
      @stack.empty? ? nil : innermost(@stack, button)
    end
    private_class_method :placed_read

    # Finds the read of the innermost frame of a stack that covers a button.
    #
    # @param stack [Array<Hash>] The frames, innermost last.
    # @param button [Symbol] The button.
    # @return [Read, nil] The read, nil for none.
    def self.innermost(stack, button)
      place = stack.size - 1
      while place >= 0
        read = stack[place][button]
        return read if read

        place -= 1
      end
      nil
    end
    private_class_method :innermost

    # Answers a read from a bound key, timed as the game times its buttons: held, gone down in this
    # frame, or repeating while held; gone down and repeating are used up once the game read Input
    # again in the frame.
    #
    # @param method [Symbol] :press?, :trigger? or :repeat?.
    # @param code [Integer] Windows' code of the key.
    # @return [Boolean] The answer.
    def self.key_says?(method, code)
      start = start_of(code)
      return false unless start
      return true if method == :press?
      return false if UI::Engine::Capture.spent?

      timed?(method, UI::Engine::Key.frame - start)
    end
    private_class_method :key_says?

    # Answers a read from a gamepad's press of a button, while none of the button's keyboard keys
    # is held, so a bound use still works on a pad.
    #
    # @param method [Symbol] :press?, :trigger? or :repeat?.
    # @param button [Symbol] The button.
    # @return [Boolean] The answer.
    def self.pad_says?(method, button)
      return false unless PAD_BUTTONS.include?(button)

      count = UI::Engine::Capture.held_frames(button)
      return false if count.nil? || keyboard_held?(button)
      return true if method == :press?
      return false if UI::Engine::Capture.spent?

      timed?(method, count)
    end
    private_class_method :pad_says?

    # Tells whether one of a button's keyboard keys is held, of either layout.
    #
    # @param button [Symbol] The button.
    # @return [Boolean] Whether one is.
    def self.keyboard_held?(button)
      keyboard_keys(button).any? { |code| UI::Engine::Key.down?(code) }
    end
    private_class_method :keyboard_held?

    # Lists a button's keyboard keys of either layout.
    #
    # @param button [Symbol] The button.
    # @return [Array<Integer>] Windows' codes.
    def self.keyboard_keys(button)
      UI::Engine::Pad.keys(button) + UI::Engine::Controls.wasd_keys[button].to_a + PAGE_KEYS[button].to_a
    end
    private_class_method :keyboard_keys

    # Tells whether a press counts for a read after some frames held.
    #
    # @param method [Symbol] :trigger? or :repeat?.
    # @param count [Integer] The frames since it went down, 0 in that frame.
    # @return [Boolean] Whether it counts.
    def self.timed?(method, count)
      return count == 0 if method == :trigger?

      first = UI::Engine::Capture::REPEAT_FIRST
      count == 0 || (count >= first && (count - first) % UI::Engine::Capture::REPEAT_EVERY == 0)
    end
    private_class_method :timed?

    # Tells the frame a key went down in while it is held.
    #
    # @param code [Integer] Windows' code of the key.
    # @return [Integer, nil] The frame, nil while it is up.
    def self.start_of(code)
      key = UI::Engine::Key
      if key.triggered?(code)
        @starts[code] = key.frame
      elsif key.down?(code)
        @starts[code] ||= key.frame
      else
        @starts.delete(code)
      end
      @starts[code]
    end
    private_class_method :start_of

    # Logs a press of a bound key that answered for its use, once per press.
    #
    # @param use [Use] The use.
    # @param code [Integer] Windows' code of the key.
    def self.note_press(use, code)
      start = @starts[code]
      return if @logged[use.action] == start

      @logged[use.action] = start
      log("hotkey #{Options::Keys.name(code)} pressed: #{full_name(use.action)}")
    end
    private_class_method :note_press

    # Logs the places this game lacks, once at the start: a use without any keeps its button.
    #
    # @param missing [Hash{Use => Array<String>}] The places not found by use.
    def self.log_missing(missing)
      missing.each do |use, places|
        outcome = use.lacking ? "follows its button only" : "moves in its other places"
        log("this game has no #{places.uniq.join(', ')}; #{use.heading}: #{use.name} #{outcome}")
      end
    end
    private_class_method :log_missing

    # Rewrites the game's texts that name a key by hand: the story lines as the message window gets
    # them, the skill and state windows' drawn texts, the states window's key help and the party
    # edit's Favorite entry.
    def self.fix_texts
      if defined?(::Game_Message)
        Hooks.around(::Game_Message, :add, TEXT_TAG) { |message, args, original| original.call(Mod_Framework::GameHotkeys.fixed_line(args[0]), *args[1..-1]) }
      end
      DRAWING_WINDOWS.each do |name|
        klass = constant(name)
        next unless klass && klass.method_defined?(:draw_text)

        Hooks.around(klass, :draw_text, TEXT_TAG) { |_window, args, original| original.call(*Mod_Framework::GameHotkeys.fixed_drawing(args)) }
      end
      states = constant("Window_BattlerStates")
      if states && states.method_defined?(:show_key_text)
        Hooks.around(states, :show_key_text, TEXT_TAG) { |_window, _args, original| Mod_Framework::GameHotkeys.fixed_states_keys(original.call) }
      end
      party = constant("Scene_PartyEdit")
      if party && party.method_defined?(:show_key_text)
        Hooks.around(party, :show_key_text, TEXT_TAG) { |_scene, _args, original| Mod_Framework::GameHotkeys.fixed_favorite(original.call) }
      end
    end
    private_class_method :fix_texts

    # Rewrites a story line that names a key by hand, while WASD is in use or its use is bound.
    #
    # @param line [Object] The line the message window gets.
    # @return [Object] The line, rewritten or as it was.
    def self.fixed_line(line)
      rule = line.is_a?(String) ? TEXT_LINES[line] : nil
      return line unless rule && rewrites?(rule[1])

      key = Hotkeys.label(rule[1])
      log_once([:text, line], "game texts: #{rule[2]} names #{full_name(rule[1])} as #{key} (#{UI::Engine::Controls.name})")
      format(rule[0], key)
    end

    # Rewrites a text the skill or state windows draw by hand, while WASD is in use or its use is
    # bound.
    #
    # @param args [Array] The arguments of draw_text, its text fifth, or second after a Rect.
    # @return [Array] The arguments, rewritten or as they were.
    def self.fixed_drawing(args)
      at = args[0].is_a?(Numeric) ? 4 : 1
      rule = args[at].is_a?(String) ? DRAWN_TEXTS[args[at]] : nil
      return args unless rule

      action = rule[1]
      return args unless rewrites?(action)

      key = Hotkeys.label(action)
      log_once([:drawn, args[at], action], "game texts: \"#{args[at]}\" names #{full_name(action)} as #{key} (#{UI::Engine::Controls.name})")
      fixed = args.dup
      fixed[at] = format(rule[0], key)
      fixed
    end

    # Rewrites the states window's key help in WASD, which names confirm and cancel by hand.
    #
    # @param texts [Object] What the window's show_key_text answers.
    # @return [Object] It, rewritten or as it was.
    def self.fixed_states_keys(texts)
      return texts unless texts.is_a?(Array) && UI::Engine::Controls.wasd? && texts.include?(STATES_KEYS)

      log_once([:states_keys], "game texts: the states window's key help names confirm and cancel as #{UI::Game.key_name(:C)} and #{UI::Game.key_name(:B)} (WASD)")
      texts.map { |text| text == STATES_KEYS ? format(STATES_KEYS_WASD, UI::Game.key_name(:C), UI::Game.key_name(:B)) : text }
    end

    # Names Favorite Member's key in the party edit's key help, whose list names Remove and Favorite
    # Member by the same key name, while WASD is in use or either is bound.
    #
    # @param texts [Object] What the screen's show_key_text answers.
    # @return [Object] It, rewritten or as it was.
    def self.fixed_favorite(texts)
      favorite = :game_favorite_member
      return texts unless texts.is_a?(Array) && (rewrites?(favorite) || rewrites?(:game_remove))

      code = Hotkeys.code(favorite).to_i
      key = code > 0 ? Options::Keys.name(code) : ::Vocab.key_a.to_s
      texts.map { |text| text.is_a?(String) && text.end_with?(FAVORITE_END) ? "#{key}#{FAVORITE_END}" : text }
    end

    # Tells whether a text naming a use is rewritten: while WASD is in use or the use is bound.
    #
    # @param action [Symbol] The use's action.
    # @return [Boolean] Whether it is.
    def self.rewrites?(action)
      UI::Engine::Controls.wasd? || Hotkeys.code(action).to_i > 0
    end
    private_class_method :rewrites?

    # Names a use for the log.
    #
    # @param action [Symbol] The use's action.
    # @return [String] Such as "[Game Hotkeys] Movement: World Map".
    def self.full_name(action)
      use = @by_action[action]
      use ? "#{GROUP}#{use.heading}: #{use.name}" : action.to_s
    end
    private_class_method :full_name

    # Forgets the places running, as F12 starts the game's scenes again.
    def self.reset
      @stack.clear
      @help_stack.clear
    end

    define_all
    Run.on_start("game hotkeys", :dll => true) { Mod_Framework::GameHotkeys.start }
    Run.on_reset("game hotkeys") { Mod_Framework::GameHotkeys.reset }
  end
end
