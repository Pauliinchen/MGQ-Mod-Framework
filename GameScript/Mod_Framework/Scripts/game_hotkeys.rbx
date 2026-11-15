#----------------------------------------------------------------
#  game_hotkeys.rbx
#
#  Changelog:
#      Paulinchen  2026-11-15: Kept the key help names of the uses until the keys or the game's Button Explanation change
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
  # each a hotkey of the framework in the group "[Game Hotkeys]", one screen group each, which the
  # player moves in Options > Mods > Game Hotkeys.
  #
  # Each use follows its button until the player binds it a key: then, inside its places (methods
  # of the game's scripts, each of a class and optionally of a scene), its button answers from that
  # key or a gamepad's press of the button, never from the button's keyboard keys, and the button
  # stays as it was everywhere else. Inside its help places the game's key name of that button
  # names the key. An F-key use answers every read of its F key from the bound key, and an engine
  # key (F1, F2, F12, Alt+Enter) is moved for the engine itself by EngineKeys. Of the places
  # running, the innermost that covers the button asked about decides; of places on one call, the
  # narrower class, then the one with a scene. Game hotkeys of two different menu screens may share
  # a key, since two menu screens never show at once.
  #
  # A few texts of the game that name a key by hand are rewritten while WASD is in use or the use
  # they name is moved. A use whose places this game lacks keeps its button, and its row only
  # buzzes.
  module GameHotkeys
    # The group's name in Options > Mods and the first words of its rows' names.
    GROUP_NAME = "Game Hotkeys"
    GROUP = "[Game Hotkeys] "

    # Who the wraps are registered by: the places, the help places and the text fixes.
    TAG = "Mod Framework game hotkeys"
    HELP_TAG = "Mod Framework game hotkey help"
    TEXT_TAG = "Mod Framework game texts"

    # The screen groups that are no menu screen, whose game hotkeys share a key with no other.
    NOT_MENUS = ["Map", "Messages", "Game Window", "Every Screen"]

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

    # The help line of a use whose places this game lacks; the use's name goes in.
    LACKING_HELP = "This game has no %s to move."

    # A use of the game's: its action, screen group, name, buttons (or nil), F key (or nil), places,
    # help places, its row's help, whether this game lacks every place of it, and its engine key (or
    # nil).
    Use = Struct.new(:action, :screen, :name, :buttons, :game_key, :places, :help_places, :help, :lacking, :engine)

    # A place found in the game: its class or module, method, scene (nil for every scene), use and
    # whether the method is the module's own rather than an instance method.
    Place = Struct.new(:klass, :method, :scene, :use, :single)

    # Every use: screen, name, buttons or F key, places, help places and help. A place is [class,
    # method, scene, :inherited], the last two optional; :inherited takes a method the class gets
    # from a parent, which a place otherwise must define itself.
    USES = [
      ["Map", "Dash", [:A], [["Game_Player", :dash?]], [], "Held while walking, the hero runs."],
      ["Map", "World Map", [:L], [["Scene_Map", :update_draw_map]], [], "Shows the world map and where you are, on a field."],
      ["Map", "Pocket Castle", [:Y, :Z], [["Scene_Map", :update_call_castle]], [], "Calls the Pocket Castle from a field."],
      ["Map", "Next Party", [:Y, :Z], [["Scene_Map", :update_change_party]], [], "Switches to the other party where the game splits it in two."],
      ["Messages", "Skip Messages", [:X], [["Window_Message", :wait], ["Window_Message", :wait_for_one_character], ["Window_Message", :input_pause],
                                          ["Window_Message", :message_pause_input], ["Window_NovelMessage", :input_pause], ["Game_Interpreter", :command_111]],
       [], "Held, passes every message at once."],
      ["Messages", "Fast Text", [:A], [["Window_ScrollText", :show_fast?], ["Scene_Battle", :show_fast?], ["Scene_CasinoBase", :show_fast?]], [],
       "Held, speeds up battle text and rolling text."],
      ["Messages", "Hide Message Window", :F8, [], [], "Hides the message window until pressed again."],
      ["Messages", "Hide Novel Window", [:Y, :Z], [["Window_NovelMessage", :update_flip_hide]], [], "Hides the window of the novel scenes until pressed again."],
      ["Messages", "Novel Auto Mode", [:L, :R], [["Window_NovelMessage", :update_flip_auto]], [], "Turns the novel scenes' auto mode on or off."],
      ["Game Window", "Fullscreen", :F5, [], [], "Switches between the window and fullscreen."],
      ["Game Window", "Window Size", :F6, [], [], "Changes the size of the window."],
      ["Game Window", "Key Settings", :F1, [], [], "Opens the game's key settings."],
      ["Game Window", "Frame Rate", :F2, [], [], "Shows the frame rate in the window's title."],
      ["Game Window", "Back to Title", :F12, [], [], "Returns to the title screen."],
      ["Game Window", "Engine Fullscreen", :alt_enter, [], [], "The engine's own switch to fullscreen, apart from Fullscreen above."],
      ["Every Screen", "Previous Page", [:L], [["Window_Selectable", :process_cursor_move], ["Scene_File", :update_cursor], ["Window_BackLog", :process_cursor_move],
                                               ["Window_States_Select", :process_cursor_move]], [["ShowKey_Help", :lr_scroll]], "Pages a list back."],
      ["Every Screen", "Next Page", [:R], [["Window_Selectable", :process_cursor_move], ["Scene_File", :update_cursor], ["Window_BackLog", :process_cursor_move],
                                           ["Window_States_Select", :process_cursor_move]], [["ShowKey_Help", :lr_scroll]], "Pages a list on."],
      ["Every Screen", "Equip Info", [:X], [["EquipInfoScene", :update]],
       [["Help", :equip_info_next], ["ShowKey_Help", :equip_info], ["Help", :library], ["Help", :shop_param_compare], ["Help", :item_info_change], ["Help", :item_info_exit]],
       "Shows the details of the item under the cursor."],
      ["Every Screen", "Previous Info Page", [:L], [["EquipInfoScene", :update_all_windows]], [["Help", :equip_info_change]], "Turns the item details back a page."],
      ["Every Screen", "Next Info Page", [:R], [["EquipInfoScene", :update_all_windows]], [["Help", :equip_info_change]], "Turns the item details on a page."],
      ["Every Screen", "Favorite", [:Y], [["FavoriteItem", :update]], [["ShowKey_Help", :favorite_item]], "Marks the item under the cursor as a favorite, or takes the mark away."],
      ["Every Screen", "Show Only Favorites", [:Z], [["FavoriteItem", :update]], [["ShowKey_Help", :favorite_mode]], "Shows only the favorite items, or all again."],
      ["Main Menu", "Heal Party", [:A], [["Window_MenuCommand", :process_handling]], [["Window_PartyRecover", :refresh]], "Heals the party, as the menu's Heal line says."],
      ["Status", "Previous Character", [:L], [["Window_Selectable", :process_handling, "Scene_Status"]], [["ShowKey_Help", :lr_actor, "Scene_Status"]], "Shows the character before."],
      ["Status", "Next Character", [:R], [["Window_Selectable", :process_handling, "Scene_Status"]], [["ShowKey_Help", :lr_actor, "Scene_Status"]], "Shows the next character."],
      ["Skills", "Sort Skill Types", [:X], [["Window_SkillCommand", :process_handling], ["Window_SkillCommand", :cursor_movable?]],
       [["ShowKey_Help", :stype_move], ["Help", :skill_type_key]], "Held with Up or Down, moves the skill type; with cancel, puts the order back."],
      ["Skills", "Hide Skill Type", [:A], [["Window_SkillCommand", :process_handling]], [["ShowKey_Help", :stype_disable], ["Help", :skill_type_key]],
       "Hides the skill type in battle and turns it off in auto mode."],
      ["Skills", "Previous Character", [:L], [["Window_SkillCommand", :process_handling]], [["ShowKey_Help", :lr_actor, "Scene_Skill"]], "Shows the character before."],
      ["Skills", "Next Character", [:R], [["Window_SkillCommand", :process_handling]], [["ShowKey_Help", :lr_actor, "Scene_Skill"]], "Shows the next character."],
      ["Skills", "Skill Details", [:X], [["Window_SkillList", :process_handling, "Scene_Skill"]], [["ShowKey_Help", :lr_skilldesc, "Scene_Skill"]],
       "Shows more about the skill under the cursor, while the game's option for it is on."],
      ["Skills", "State Info", [:Y], [["Window_SkillList", :process_handling, "Scene_Skill"]], [],
       "Shows the states of the skill under the cursor, while the game's option for it is on."],
      ["Equip", "Previous Character", [:L], [["Window_Selectable", :process_handling, "Scene_Equip"], ["Window_EquipItem", :process_handling, "Scene_Equip"],
                                             ["Window_EquipSlot", :process_handling, "Scene_Equip"]], [["ShowKey_Help", :lr_actor, "Scene_Equip"]], "Shows the character before."],
      ["Equip", "Next Character", [:R], [["Window_Selectable", :process_handling, "Scene_Equip"], ["Window_EquipItem", :process_handling, "Scene_Equip"],
                                         ["Window_EquipSlot", :process_handling, "Scene_Equip"]], [["ShowKey_Help", :lr_actor, "Scene_Equip"]], "Shows the next character."],
      ["Equip", "Remove Equipment", [:A], [["Window_EquipSlot", :process_handling]], [["ShowKey_Help", :equip_shift]], "Takes off the item of the slot under the cursor."],
      ["Equip", "Gems of the Slot", [:Y], [["Window_EquipSlot", :process_handling]], [["ShowKey_Help", :equip_stone]], "Opens the gems of the slot under the cursor."],
      ["Equip", "Gems of the Item", [:A], [["Window_EquipItem", :process_handling]], [["ShowKey_Help", :equip_stone_a]], "Opens the gems of the item under the cursor."],
      ["Equip", "Stat Rates", [:CTRL], [["Scene_Equip", :update]], [], "Shows the character's stat rates."],
      ["Gems", "Remove All Gems", [:A], [["Window_EnchantItemList", :process_handling]], [["ShowKey_Help", :stone_shift_all]], "Takes every gem out of the item under the cursor."],
      ["Gems", "Remove Gem", [:A], [["Window_EquipStone", :process_handling], ["Scene_EquipStoneBase", :update_socket_selection], ["Scene_EquipStoneActor", :update_socket_selection]],
       [["ShowKey_Help", :stone_shift]], "Takes the gem under the cursor out."],
      ["Gems", "Previous Character", [:L], [["Scene_EquipStoneActor", :update_socket_selection], ["Window_EnchantItemList", :process_handling], ["Window_EquipStone", :process_handling]],
       [["ShowKey_Help", :lr_actor, "Scene_EquipStone"], ["ShowKey_Help", :lr_actor, "Scene_EquipStoneActor"], ["ShowKey_Help", :lr_actor, "Scene_EquipStoneItem"]],
       "Shows the character before."],
      ["Gems", "Next Character", [:R], [["Scene_EquipStoneActor", :update_socket_selection], ["Window_EnchantItemList", :process_handling], ["Window_EquipStone", :process_handling]],
       [["ShowKey_Help", :lr_actor, "Scene_EquipStone"], ["ShowKey_Help", :lr_actor, "Scene_EquipStoneActor"], ["ShowKey_Help", :lr_actor, "Scene_EquipStoneItem"]],
       "Shows the next character."],
      ["Abilities", "Remove Ability", [:A], [["Foo::Ability::Window_EquipAbility", :process_handling]], [["ShowKey_Help", :ability_shift]], "Takes off the ability under the cursor."],
      ["Abilities", "Remove All Abilities", [:A], [["Foo::Ability::Window_AbilityType", :process_handling]], [["ShowKey_Help", :ability_shift_all]],
       "Takes off every ability of the type under the cursor."],
      ["Abilities", "Ability Set Function", [:Z], [["Foo::Ability::Window_AbilityType", :process_handling]], [["ShowKey_Help", :ability_form_call]], "Opens the ability sets."],
      ["Abilities", "Ability Set Details", [:X], [["Foo::Ability::Window_StandAbility", :process_handling], ["Foo::Ability::Window_EquipAbility", :process_handling],
                                                  ["AbilityForm::Scene_File", :update_savefile_selection]], [["ShowKey_Help", :ability_form_show]],
       "Shows the abilities of the set under the cursor."],
      ["Abilities", "Previous Character", [:L], [["Foo::Ability::Window_AbilityType", :process_handling], ["Foo::Ability::Window_StandAbility", :process_handling],
                                                 ["Foo::Ability::Window_EquipAbility", :process_handling]], [["ShowKey_Help", :lr_actor, "Scene_Ability"]], "Shows the character before."],
      ["Abilities", "Next Character", [:R], [["Foo::Ability::Window_AbilityType", :process_handling], ["Foo::Ability::Window_StandAbility", :process_handling],
                                             ["Foo::Ability::Window_EquipAbility", :process_handling]], [["ShowKey_Help", :lr_actor, "Scene_Ability"]], "Shows the next character."],
      ["Party Formation", "Remove from Party", [:A], [["Foo::PTEdit::Window_PartyMember", :process_move_member, "Scene_PartyEdit"]],
       [["Scene_PartyEdit", :show_key_text], ["Help", :party_edit]], "Takes the member under the cursor out of the party."],
      ["Party Formation", "Favorite Member", [:A], [["Foo::PTEdit::Window_WaitMember", :process_handling, "Scene_PartyEdit"]], [["ShowKey_Help", :favorite_actor, "Scene_PartyEdit"]],
       "Marks the member under the cursor as a favorite, or takes the mark away."],
      ["Party Formation", "Status", [:X], [["Foo::PTEdit::Window_PartyMember", :process_call_status, "Scene_PartyEdit"], ["Foo::PTEdit::Window_WaitMember", :process_handling, "Scene_PartyEdit"]],
       [["Scene_PartyEdit", :show_key_text], ["Help", :party_edit]], "Shows the status of the member under the cursor."],
      ["Party Formation", "Sort", [:Y], [["Foo::PTEdit::Window_SortEval", :process_eval, "Scene_PartyEdit"]], [["Scene_PartyEdit", :show_key_text], ["Help", :party_edit]],
       "Sorts the waiting members."],
      ["Party Formation", "Warp To", [:Z], [["Foo::PTEdit::Window_WaitMember", :process_handling, "Scene_PartyEdit"]], [["Scene_PartyEdit", :show_key_text], ["Help", :party_edit]],
       "In the Pocket Castle, goes to where the member under the cursor stays."],
      ["Party Split", "Remove from Party", [:A], [["MultiParty::Window_MultiMember", :process_move_member]], [["Scene_MultiPartyEdit", :show_key_text]],
       "Takes the member under the cursor out of the party."],
      ["Party Split", "Favorite Member", [:A], [["Foo::PTEdit::Window_WaitMember", :process_handling, "Scene_MultiPartyEdit"]],
       [["ShowKey_Help", :favorite_actor, "Scene_MultiPartyEdit"]], "Marks the member under the cursor as a favorite, or takes the mark away."],
      ["Party Split", "Status", [:X], [["MultiParty::Window_MultiMember", :process_call_status], ["Foo::PTEdit::Window_WaitMember", :process_handling, "Scene_MultiPartyEdit"]],
       [["Scene_MultiPartyEdit", :show_key_text]], "Shows the status of the member under the cursor."],
      ["Party Split", "Sort", [:Y], [["Foo::PTEdit::Window_SortEval", :process_eval, "Scene_MultiPartyEdit"]], [["Scene_MultiPartyEdit", :show_key_text]], "Sorts the waiting members."],
      ["Job Change", "Previous Sort", [:Y], [["Foo::JobChange::Window_SortEval", :process_eval]], [["Help", :job_change], ["Scene_ActorSelectBase", :show_key_text]],
       "Sorts the list by the order before."],
      ["Job Change", "Next Sort", [:Z], [["Foo::JobChange::Window_SortEval", :process_eval]], [["Help", :job_change], ["Scene_ActorSelectBase", :show_key_text]],
       "Sorts the list by the next order."],
      ["Job Change", "Use EXP Items", [:A], [["Foo::JobChange::Window_ClassName", :process_handling]], [["Scene_JobChange", :show_key_text]], "Uses EXP items on the job under the cursor."],
      ["Shop", "Next Stat Page", [:A], [["Window_ShopStatus", :update_page]], [], "Turns the stat comparison to its next page."],
      ["Library", "Previous Jump", [:L], [["Window_Library_MainCommand", :process_cursor_move]], [["Help", :library]], "Jumps back in the library's list."],
      ["Library", "Next Jump", [:R], [["Window_Library_MainCommand", :process_cursor_move]], [["Help", :library]], "Jumps on in the library's list."],
      ["Library", "Scroll Text Up", [:Y], [["Window_Library_MainCommand", :process_handling]], [["Help", :library]], "Held, scrolls the text up."],
      ["Library", "Scroll Text Down", [:Z], [["Window_Library_MainCommand", :process_handling]], [["Help", :library]], "Held, scrolls the text down."],
      ["Library", "Fast Scroll", [:A], [["Window_Library_RightMain", :scroll_down], ["Window_Library_RightMain", :scroll_up]], [], "Held, scrolls the text faster."],
      ["Library", "Pocket Castle Music", [:Y], [["LibraryMusic::Window_MainCommand", :process_handling]], [["LibraryMusic::Window_MainCommand", :show_key_text]],
       "Sets the picked piece as the Pocket Castle's music."],
      ["Storehouse", "Back 10", [:L], [["Window_ItemKeep", :process_cursor_move]], [["ShowKey_Help", :lr_keep]], "Moves the cursor 10 rows back."],
      ["Storehouse", "Forward 10", [:R], [["Window_ItemKeep", :process_cursor_move]], [["ShowKey_Help", :lr_keep]], "Moves the cursor 10 rows on."],
      ["Name Entry", "Jump to OK", [:A], [["Window_NameInput", :process_handling]], [], "Moves the cursor to OK."],
      ["Name Entry", "Previous Letters", [:L], [["Window_NameInput", :process_cursor_move]], [], "Shows the letters before."],
      ["Name Entry", "Next Letters", [:R], [["Window_NameInput", :process_cursor_move]], [], "Shows the next letters."],
      ["Options", "Big Step Down", [:L], [["Window_ToneConfig", :process_cursor_move, nil, :inherited], ["Window_SoundConfig", :process_cursor_move, nil, :inherited]],
       [["Help", :config_tone], ["Help", :config_sound]], "Lowers a color or volume in big steps."],
      ["Options", "Big Step Up", [:R], [["Window_ToneConfig", :process_cursor_move, nil, :inherited], ["Window_SoundConfig", :process_cursor_move, nil, :inherited]],
       [["Help", :config_tone], ["Help", :config_sound]], "Raises a color or volume in big steps."],
      ["Battle", "Skip Battle Animations", [:X], [["Game_Enemy", :battle_show_skip?], ["Scene_Battle", :battle_show_skip?]], [], "Held, skips battle animations."],
      ["Battle", "Skill Details", [:X], [["Window_SkillList", :process_handling, "Scene_Battle"]], [["ShowKey_Help", :lr_skilldesc, "Scene_Battle"]],
       "Shows more about the skill under the cursor, while the game's option for it is on."],
      ["Battle", "State Info", [:Y], [["Window_SkillList", :process_handling, "Scene_Battle"]], [],
       "Shows the states of the skill under the cursor, while the game's option for it is on."],
      ["Poker", "Rules", [:A], [["Window_PokerManual", :update]], [["Window_PokerHelp", :refresh]], "Opens and closes the poker rules."]
    ]

    # The game's story texts that name a key by hand, each line as the game writes it with the line
    # it becomes (the key's name goes in for %s), the use it names and where it stands, for the log.
    TEXT_LINES = {
      "\\n<Guard>Try pressing Q or W when you're outside. It should display the world map and your current location." =>
        ["\\n<Guard>Try pressing %s when you're outside. It should display the world map and your current location.", :game_map_world_map, "map 5 event 57"],
      "\\n<Youth>Try holding down button 4 during conversations and events. You'll speed right through the text." =>
        ["\\n<Youth>Try holding down %s during conversations and events. You'll speed right through the text.", :game_skip_messages, "map 8 event 17"],
      "\\n<Alice>Try it out with the slime you just recruited. Use Button 1 (Shift on the keyboard) in the organization screen to remove her from the party." =>
        ["\\n<Alice>Try it out with the slime you just recruited. Use %s in the organization screen to remove her from the party.",
         :game_party_formation_remove_from_party, "map 126 event 1"],
      "\\n<Ilias>Try it out with the slime you just recruited. Use Button 1 (Shift on the keyboard) in the organization screen to remove her from the party." =>
        ["\\n<Ilias>Try it out with the slime you just recruited. Use %s in the organization screen to remove her from the party.",
         :game_party_formation_remove_from_party, "map 126 event 1"],
      "\\n<Scholar>If that happens, if you use button 1 (Shift on the keyboard) and... the whole skill type will no longer be displayed in combat." =>
        ["\\n<Scholar>If that happens, if you use %s and... the whole skill type will no longer be displayed in combat.", :game_skills_hide_skill_type, "map 252 event 30"],
      "\\n<Scholar>They will only be temporarily hidden and not forgotten, so don't worry. If you press button 1 again, you will make them appear again." =>
        ["\\n<Scholar>They will only be temporarily hidden and not forgotten, so don't worry. If you press %s again, you will make them appear again.",
         :game_skills_hide_skill_type, "map 252 event 30"],
      "Shall we enter the Towers of Light and Darkness?\\n[To switch between 2 parties press D on keyboard.]" =>
        ["Shall we enter the Towers of Light and Darkness?\\n[To switch between 2 parties press %s.]", :game_map_next_party, "common event 9041"]
    }

    # The texts the translation's skill and state windows draw by hand, each with the line it
    # becomes (the key's name goes in for %s) and the use it names in the skills screen and in
    # battle.
    DRAWN_TEXTS = {
      "A:More Results" => ["%s:More Results", :game_skills_skill_details, :game_battle_skill_details],
      "S:View State Info" => ["%s:View State Info", :game_skills_state_info, :game_battle_state_info]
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

    # The F-key uses by F key.
    @game_keys = {}

    # The places and help places running, innermost last: each Hash of a button and its use.
    @stack = []
    @help_stack = []

    # Which use each button belongs to on each kind of call, by [kind, class, method, scene].
    @mappings = {}

    # The keys' serial @active was worked out at, whether a game hotkey is bound in the layout in use,
    # without which no wrap does anything, and the bound key of each use by action, which a read
    # inside a place asks many times a frame.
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

    # What starts this script's lines in the log.
    LOG_TAG = "hotkeys"

    # Defines the game hotkeys, once as the framework loads, after its own.
    def self.define_all
      USES.each do |screen, name, input, places, help_places, help|
        action = action_of(screen, name)
        buttons = input.is_a?(Array) ? input : nil
        use = Use.new(action, screen, name, buttons, GAME_KEYS.key?(input) ? input : nil, places, help_places, help, false, ENGINE_KEYS.key?(input) ? input : nil)
        @uses << use
        @by_action[action] = use
        @game_keys[use.game_key] = use if use.game_key
        Hotkeys.define(action, :game => use, :name => "#{GROUP}#{screen}: #{name}", :help => help)
      end
    end

    # Names a use's action: :game_<screen>_<use> in lower case; Messages' Skip Messages is
    # :game_skip_messages, as mods ask for it.
    #
    # @param screen [String] The screen group.
    # @param name [String] The use's name.
    # @return [Symbol] The action.
    def self.action_of(screen, name)
      return :game_skip_messages if name == "Skip Messages"

      :"game_#{screen.downcase.gsub(/\W+/, '_')}_#{name.downcase.gsub(/\W+/, '_')}"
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
    #   :game_every_screen_show_only_favorites.
    # @param method [Symbol] :press? or :trigger?.
    # @return [Boolean] The answer.
    def self.part_says?(name, method)
      button = extra_button(name)
      use = button && @by_action[name]
      code = use ? bound_code(use) : 0
      return UI::Engine::Capture.send(method, button || name) unless code > 0

      UI::Engine::Key.watch(*keyboard_keys(button))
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

    # Lists the screen groups in their order.
    #
    # @return [Array<String>] The groups.
    def self.screens
      @uses.map { |each| each.screen }.uniq
    end

    # Lists the uses of a screen group.
    #
    # @param screen [String] The group.
    # @return [Array<Use>] The uses in their order.
    def self.uses_of(screen)
      @uses.select { |each| each.screen == screen }
    end

    # Tells a screen group's help: the names of its uses.
    #
    # @param screen [String] The group.
    # @return [String] Such as "Dash, World Map, Pocket Castle, Next Party."
    def self.screen_help(screen)
      "#{uses_of(screen).map { |each| each.name }.join(', ')}."
    end

    # Tells how many uses of a screen group the player bound in the layout in use.
    #
    # @param screen [String] The group.
    # @return [Integer] The count.
    def self.moved(screen)
      uses_of(screen).count { |each| Hotkeys.code(each.action).to_i > 0 }
    end

    # Tells what a screen group's row says at its end.
    #
    # @param screen [String] The group.
    # @return [String] Such as "2 moved", "" while none is.
    def self.moved_text(screen)
      count = moved(screen)
      count > 0 ? "#{count} moved" : ""
    end

    # Lists the key rows of a screen group's page, each named by its use alone.
    #
    # @param screen [String] The group.
    # @return [Array<Hash>] The rows, as those of Options > Mods.
    def self.page_rows(screen)
      actions = uses_of(screen).map { |each| each.action }
      Options.rows.select { |row| actions.include?(row[:action]) }.map { |row| row.merge(:name => @by_action[row[:action]].name) }
    end

    # Logs that a screen group's page opened.
    #
    # @param screen [String] The group.
    def self.opened(screen)
      Options.log("#{GROUP_NAME} > #{screen} opened (#{moved(screen)} moved in #{UI::Engine::Controls.name})")
    end

    # Tells the help of a use's row.
    #
    # @param use [Use] The use.
    # @return [String] Its help, or that this game lacks it.
    def self.row_help(use)
      use.lacking ? format(LACKING_HELP, use.name) : use.help
    end

    # Tells why a use's row does not wait for a key: this game lacks every place of it.
    #
    # @param use [Use] The use.
    # @return [String, nil] Why, nil while it moves.
    def self.fixed(use)
      use.lacking ? "#{GROUP}#{use.screen}: #{use.name} cannot move in this game" : nil
    end

    # Tells whether two hotkeys may share a key: game hotkeys of two different menu screens.
    #
    # @param one [Use, nil] The one's use, nil for a mod's hotkey.
    # @param other [Use, nil] The other's.
    # @return [Boolean] Whether they may.
    def self.share?(one, other)
      return false unless one && other && one.screen != other.screen

      !NOT_MENUS.include?(one.screen) && !NOT_MENUS.include?(other.screen)
    end

    # Names a use's input in a layout, as its row shows it while it follows its input.
    #
    # @param use [Use] The use.
    # @param layout [String] The layout.
    # @return [String] Such as "S or D", "Ctrl", "F5" or "Alt+Enter".
    def self.input_name(use, layout)
      return use.game_key.to_s if use.game_key
      return ENGINE_NAMES[use.engine] if use.engine

      use.buttons.map { |button| button_name(button, layout) }.uniq.join(" or ")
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

      use.buttons.map { |button| button == :CTRL ? CLASSIC_NAMES[:CTRL] : UI::Game.key_name(button) }.uniq.join(" or ")
    end
    private_class_method :named_for_key_help

    # Names the key of one of the game's buttons in a layout.
    #
    # @param button [Symbol] The button.
    # @param layout [String] The layout.
    # @return [String] Such as "2" in WASD and "S" in Classic for Y.
    def self.button_name(button, layout)
      return CLASSIC_NAMES[:CTRL] if button == :CTRL
      return UI::Engine::Controls::WASD_NAMES[button] if layout == UI::Engine::Controls::WASD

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

      codes = use.buttons.map do |button|
        next CTRL_KEYS if button == :CTRL

        layout == UI::Engine::Controls::WASD ? UI::Engine::Controls::WASD_KEYS[button].to_a : UI::Engine::Pad.keys(button)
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

    # Tells whether a game hotkey is bound in the layout in use, worked out anew once the keys'
    # serial changed; while none is, every wrap only runs the game's method.
    #
    # @return [Boolean] Whether one is.
    def self.active?
      serial = UI::Engine::Serials.serial(:keys)
      return @active if serial == @serial

      @serial = serial
      @codes = {}
      @uses.each { |each| @codes[each.action] = Hotkeys.code(each.action).to_i }
      @active = @codes.values.any? { |code| code > 0 }
    end

    # Tells the key bound to a use in the layout in use.
    #
    # @param use [Use] The use.
    # @return [Integer] Windows' code of the key, 0 while the use follows its input.
    def self.bound_code(use)
      active?
      @codes[use.action].to_i
    end

    # Answers a read of one of the game's buttons for the game hotkey that holds it now: an F-key
    # use for its F key, else the innermost place running that covers the button.
    #
    # @param method [Symbol] :press?, :trigger? or :repeat?.
    # @param button [Symbol] The button.
    # @return [Boolean, nil] The answer from the bound key or a gamepad's press of the button; nil
    #   while the use follows its button or no place covers it.
    def self.answer(method, button)
      use = @game_keys[button] || placed_use(button)
      return nil unless use

      code = bound_code(use)
      return nil unless code > 0

      by_key = key_says?(method, code)
      note_press(use, code) if by_key
      by_key || pad_says?(method, button)
    end

    # Tells whether an F key answers while a framework root holds the game's buttons: fullscreen and
    # the window's size, unless a field types or a key row waits for its key.
    #
    # @param button [Symbol] The button asked about.
    # @return [Boolean] Whether it does.
    def self.window_key?(button)
      WINDOW_KEYS.include?(button) && !UI.typing? && !UI::Engine::KeyCapture.waiting?
    end

    # Names a button inside a help place running: the key of the use it names there while that use
    # is bound.
    #
    # @param button [Symbol] The button, such as :A.
    # @return [String, nil] The key's name, nil while no help place names a bound use's button.
    def self.help_name(button)
      return nil if @help_stack.empty? || !active?

      use = innermost(@help_stack, button)
      code = use ? bound_code(use) : 0
      code > 0 ? Options::Keys.name(code) : nil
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

      (use.game_key ? [use.game_key] : use.buttons).any? { |button| ::Input.send(method, button) }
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
    # @param spec [Array] [class, method, scene, :inherited], see USES.
    # @param use [Use] Its use.
    # @param kept [Hash] The places by method it goes into.
    # @param missing [Hash, nil] Where a place not found is noted by its use, nil to note nothing.
    # @return [Place, nil] The place, nil for one this game lacks.
    def self.add_place(spec, use, kept, missing)
      name, method, scene_name, inherited = spec
      klass = constant(name)
      scene = scene_name ? constant(scene_name) : nil
      place = klass && (scene || !scene_name) ? place_of(klass, method, scene, use, inherited) : nil
      missing[use] << "#{name}##{method}" if missing && !place
      (kept[method] ||= []) << place if place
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
    # its frame.
    #
    # @param places [Hash] The places by method.
    # @param tag [String] Who wraps.
    # @param kind [Symbol] :place or :help.
    def self.wrap(places, tag, kind)
      wrapped = {}
      places.each do |method, list|
        list.each do |place|
          owner = place.single ? place.klass.singleton_class : place.klass.instance_method(method).owner
          next if wrapped[[owner, method]]

          wrapped[[owner, method]] = true
          Hooks.around(owner, method, tag) { |object, _args, original| Mod_Framework::GameHotkeys.run(kind, method, object, original) }
        end
      end
    end
    private_class_method :wrap

    # Runs a wrapped method inside the frame of its places: while it runs, the buttons its places
    # cover answer for their uses.
    #
    # @param kind [Symbol] :place or :help.
    # @param method [Symbol] The method.
    # @param object [Object] What it runs on.
    # @param original [Hooks::Original] Runs the game's method.
    # @return [Object] What the game's method returns.
    def self.run(kind, method, object, original)
      return original.call unless active?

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

    # Tells which use each button belongs to in a call: of the places on the method that cover the
    # object and the scene, the narrower class, then the one with a scene. Kept per class, method and
    # scene.
    #
    # @param kind [Symbol] :place or :help.
    # @param method [Symbol] The method.
    # @param object [Object] What it runs on.
    # @return [Hash{Symbol => Use}, nil] Each button with its use, nil for none.
    def self.mapping(kind, method, object)
      scene = UI::Game.current_scene
      key = [kind, object.is_a?(Module) ? object : object.class, method, scene.class]
      return @mappings[key] if @mappings.key?(key)

      best = {}
      ((kind == :place ? @places : @help_places)[method] || []).each do |place|
        next unless covers?(place, object) && (place.scene.nil? || scene.is_a?(place.scene))

        rank = [place.single ? 0 : object.class.ancestors.index(place.klass).to_i, place.scene ? 0 : 1]
        place.use.buttons.to_a.each { |button| best[button] = [rank, place.use] if best[button].nil? || (rank <=> best[button][0]) < 0 }
      end
      mapped = {}
      best.each { |button, ranked| mapped[button] = ranked[1] }
      @mappings[key] = mapped.empty? ? nil : mapped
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

    # Finds the use of the innermost place running that covers a button.
    #
    # @param button [Symbol] The button.
    # @return [Use, nil] The use, nil for none.
    def self.placed_use(button)
      @stack.empty? ? nil : innermost(@stack, button)
    end
    private_class_method :placed_use

    # Finds the use of the innermost frame of a stack that covers a button.
    #
    # @param stack [Array<Hash>] The frames, innermost last.
    # @param button [Symbol] The button.
    # @return [Use, nil] The use, nil for none.
    def self.innermost(stack, button)
      place = stack.size - 1
      while place >= 0
        use = stack[place][button]
        return use if use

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
      UI::Engine::Pad.keys(button) + UI::Engine::Controls::WASD_KEYS[button].to_a + PAGE_KEYS[button].to_a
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
      log("hotkey #{Options::Keys.name(code)} pressed: #{GROUP}#{use.screen}: #{use.name}")
    end
    private_class_method :note_press

    # Logs the places this game lacks, once at the start: a use without any keeps its button.
    #
    # @param missing [Hash{Use => Array<String>}] The places not found by use.
    def self.log_missing(missing)
      missing.each do |use, places|
        outcome = use.lacking ? "follows its button only" : "moves in its other places"
        log("this game has no #{places.join(', ')}; #{use.screen}: #{use.name} #{outcome}")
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
    # bound: the skills screen's use, or the battle's in a battle.
    #
    # @param args [Array] The arguments of draw_text, its text fifth, or second after a Rect.
    # @return [Array] The arguments, rewritten or as they were.
    def self.fixed_drawing(args)
      at = args[0].is_a?(Numeric) ? 4 : 1
      rule = args[at].is_a?(String) ? DRAWN_TEXTS[args[at]] : nil
      return args unless rule

      action = defined?(::Scene_Battle) && UI::Game.current_scene.is_a?(::Scene_Battle) ? rule[2] : rule[1]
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

    # Names Favorite Member's key in the party edit's key help, whose list names Remove from Party
    # and Favorite Member by the same key name, while WASD is in use or either is bound.
    #
    # @param texts [Object] What the screen's show_key_text answers.
    # @return [Object] It, rewritten or as it was.
    def self.fixed_favorite(texts)
      favorite = :game_party_formation_favorite_member
      return texts unless texts.is_a?(Array) && (rewrites?(favorite) || rewrites?(:game_party_formation_remove_from_party))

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
    # @return [String] Such as "[Game Hotkeys] Map: World Map".
    def self.full_name(action)
      use = @by_action[action]
      use ? "#{GROUP}#{use.screen}: #{use.name}" : action.to_s
    end
    private_class_method :full_name

    # Forgets the places running, as F12 starts the game's scenes again.
    def self.reset
      @stack.clear
      @help_stack.clear
    end

    # The Game Hotkeys entry of Options > Mods and of the title's Mod Configuration: a list of the
    # screen groups, each with how many of its uses are moved, that slides in a group's key rows on
    # confirm or a click; cancel slides back to the list on the row it came from. The window that
    # includes it declares the states game_page and game_screen, and may define entered_pages, which
    # runs as the focus comes onto the list of the screens.
    module Pages
      # Describes the pages.
      #
      # @param list_id [Symbol] The id of the list of the screen groups, where the window's list of
      #   the mods hands the focus.
      # @param help_window [Window_Help, nil] A game window that shows the screens' help, nil for help
      #   lines.
      # @param rows_window [Window_Help, nil] The game window the key rows show their help in while
      #   they have the window's help, nil while not or for a help line; only while their page shows.
      # @param changed [Proc] Hears a row the player changed, with its key and value.
      def game_hotkey_pages(list_id, help_window, rows_window, changed)
        screens = GameHotkeys.screens
        shown = screens.include?(game_screen) ? game_screen : screens.first
        slides bind: :game_page, enter: true, id: :"#{list_id}_pages", width: :fill, align_self: :stretch do
          slide do
            list screens, bind: :game_screen, id: list_id, rows_shown: :fill, align_self: :stretch, right: ->(screen) { GameHotkeys.moved_text(screen) },
                          help: GameHotkeys.screen_help(shown), on_focus: -> { focused_pages(help_window) },
                          on_change: ->(screen) { screen_help(help_window, screen) }, on_submit: ->(screen) { open_screen(screen) }
            help_line unless help_window
          end
          slide do
            options_list rows: -> { GameHotkeys.page_rows(shown) }, headings: false, id: :"#{list_id}_rows", width: :fill, align_self: :stretch,
                         help_line: help_window.nil?, help_window: game_page == 1 ? rows_window : nil, on_change: ->(key, value) { changed.call(key, value) }
          end
        end
      end

      private

      # Follows the focus coming onto the list of the screens: the window hears it, and the help
      # tells the screen under the cursor.
      #
      # @param help_window [Window_Help, nil] The game's help window, nil while a help line shows it.
      def focused_pages(help_window)
        entered_pages if respond_to?(:entered_pages, true)
        screen_help(help_window, game_screen)
      end

      # Shows a screen group's help in the game's help window.
      #
      # @param help_window [Window_Help, nil] The window, nil while a help line shows it.
      # @param screen [String, nil] The group.
      def screen_help(help_window, screen)
        UI::Engine::OptionsList.show_in(help_window, GameHotkeys.screen_help(screen)) if help_window && screen
      end

      # Slides in the key rows of a screen group.
      #
      # @param screen [String] The group.
      def open_screen(screen)
        self.game_screen = screen
        self.game_page = 1
        GameHotkeys.opened(screen)
      end
    end

    define_all
    Run.on_start("game hotkeys", :dll => true) { Mod_Framework::GameHotkeys.start }
    Run.on_reset("game hotkeys") { Mod_Framework::GameHotkeys.reset }
  end
end
