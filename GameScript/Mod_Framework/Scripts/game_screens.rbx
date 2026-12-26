#----------------------------------------------------------------
#  game_screens.rbx
#
#  Changelog:
#      Paulinchen  2026-12-26: Opened the Custom box of Difficulty over the middle of its window again
#                            - Declared the Gem screens as high as they show
#      Paulinchen  2026-12-12: Declared Warp as wide as its window takes with the tabs of four worlds
#                            - Declared Warp at the size its window takes
#                            - Declared the Storehouse at the size its window takes with its longest help
#      Paulinchen  2026-12-11: Showed Config's value rows between the arrows that step them, their help without its ←/→ line
#      Paulinchen  2026-12-10: Gave Config's help the room of the game's four lines from the start, so Settings keeps its size
#      Paulinchen  2026-12-02: Laid the key help of Job Change and Job Show over the corner of the job sheet, as step 3 laid it
#                            - Gave Party Formation's key help a row of its own under the detail pane, which it covered
#                            - Drew the rows of the game's one list of Config as wide as its help
#                            - Ran Config's help on over the line breaks the game put inside a sentence
#                            - Drew the newest translation's tab window of Config as tabs
#                            - Left out Config's Window Color box, which Settings no longer opens
#                            - Kept the room of Config's rows while they show none, so a page of Settings lies over them
#                            - Laid the translation's tabbed Config out with its tabs over its twelve rows, its boxes in their place
#                            - Showed the decided rows of Skill Erase's skills and abilities, not the game's
#                            - Titled Config Settings
#                            - Titled Config with the game's word for it where no menu named it
#                            - Showed the decided rows of Item, Skill and Storehouse, not the game's
#                            - Showed twelve rows on Config and lowered the declared heights of Config and Synthesis to what they show
#      Paulinchen  2026-11-20: Drew the game's menu screens in the screen frame, each tuned by a row of its decisions
#      Paulinchen  2026-11-19: Drew Party Sets as a window over the map, as Save
#                            - Had a click on game over go to the title, as confirm does
#                            - Centered the page line of Scene Recollection and the Jukebox left of their key help, which covered it
#                            - Drew Shop, Storehouse, Reinforcement, Synthesis, Warp and Prize Exchange as windows over the map
#                            - Had the pointer work the Shop's amount and the Storehouse's Held and Stored box as an amount
#                            - Showed the places of a world clicked on Warp's bar of worlds while the places have the cursor
#                            - Widened Reinforcement's gear list to the game's width at the UI's screen
#                            - Drew the Library, the Combat Replayer, Scene Recollection and the Jukebox as windows over the map
#                            - Had a click on the game's CG viewers press confirm and a right click cancel
#      Paulinchen  2026-11-18: Drew Save, Load, Autosave Load, Game End and the title's commands as windows, and typed the name of
#                              Name Entry into a field beside the character's face
#                            - Gave Config's help pane the lines of the game's help window, which its help wraps into
#                            - Gave each help pane as many lines as the game's help text has
#                            - Declared each screen's largest window, which the UI's screen holds whole, in place of shorter parts at UI Size Large
#                            - Framed Difficulty's number box over the middle and the sort keys of the character picker
#                            - Drew Party Formation, Job Change, Job Show, Skill Erase, Skill Relearn and Difficulty as windows over the map
#                            - Gave Job Change's result line the cancel way out
#                            - Drew Ability as high as its details page while the page shows
#                            - Drew Ability, the Ability Set screens and the Gem screens as windows over the map
#                            - Kept Config's help as wide as the game's, its rows narrow
#                            - Drew the party lists as the game draws them
#                            - Laid Status's key help over the corner of its page, as the game does
#                            - Narrowed Config to what its rows draw
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The framework's own decisions for the game's menu screens, which the screen frame of the UI
  # layer draws as windows over the map while the Game Screens row says New Look: each screen's row
  # of UI.redraw_scene (its title, id and largest size, and where a decision changes the frame's
  # layout), the command windows that draw their own rows, the patches of the windows that take the
  # pointer in their own way, and Name Entry, the one screen drawn anew: a field the player types
  # into, in place of the game's letter grid.
  module GameScreens
    UI = Mod_Framework::UI

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "game screens"

    # The height of a row of the game's lists.
    ROW_HEIGHT = 24

    # The width of Reinforcement's gear inside its frame, its scrollbar's room counted, so its rows
    # are as wide as the game's and long names clear their sockets.
    GEAR_WIDTH = 368

    # The rows of places Warp keeps room for, whatever the world, as the game shows at most.
    WARP_ROWS = 15

    # The rows Config shows, two fewer than the game's, as the rebuild spec sizes its window (4.5).
    CONFIG_ROWS = 12

    # The rows of the lists of Item and Storehouse, two fewer than the game's (4.2, step 5).
    ITEM_ROWS = 10

    # The rows of Skill's list, three fewer than the game's (4.3), and of Skill Erase's skills, as Skill.
    SKILL_ROWS = 6

    # The rows of Skill Erase's abilities, two fewer than the game's (step 3, 10).
    ABILITY_ROWS = 8

    # The size of the character's face on Name Entry, as the game's, and the width of the field
    # beside it, so the window keeps the game's width.
    FACE_SIZE = 96
    NAME_FIELD_WIDTH = 216

    # The largest size of Name Entry's window in the game skin, measured in the game.
    NAME_SIZE = [344, 148]

    # The buttons the pointer on the Library's page presses while its list has the cursor: a click
    # Right, the next page; a notch of the wheel S or D held for four frames, the details text a line
    # up or down, a quarter line a frame as the game scrolls it.
    PAGE_PRESS = { :click => :RIGHT, :wheel => [:Y, :Z], :wheel_frames => 4, :active => :main_command_window }

    # The buttons a notch of the wheel over the lists of Scene Recollection and the Jukebox presses:
    # Q for the page before, away from the player, W for the next.
    SIDEWAYS_PRESS = { :wheel => [:L, :R] }

    # The game's scenes that show only pictures and read the keys themselves, the CG viewers and game
    # over, on which a click presses confirm and a right click cancel.
    CLICK_SCENES = %w[Scene_CGViewer Scene_ActorCGViewer LibraryH::Scene_CGViewer Scene_Gameover]

    # The game's names of the Library's Job Info, Race Info, Job Info+ and Race Info+, by the kind the
    # Library passes Job Show, with the names where the game has none.
    JOB_INFO_NAMES = [[:lib_class, "Job Info"], [:lib_tribe, "Race Info"], [:lib_class_mod, "Job Info+"], [:lib_tribe_mod, "Race Info+"]]

    # The windows of the game that take an amount the arrows change, which the pointer works as an
    # amount: the Shop's number and the Storehouse's Held and Stored box.
    AMOUNTS = %w[Window_ShopNumber Window_ItemKeep]

    # The game's command windows that draw their own rows, such as the party lists with their faces
    # and the Shop's commands, which the frame draws as the game does.
    OWN_ROWS = %w[Window_SkillCommand Window_RootCommand Window_EquipAbility Window_StandAbility Window_EquipStone Window_PartyMember
                  Window_WaitMember Window_Actors Window_ClassName Window_ClassType Window_Popup Window_MultiMember Window_Confirm
                  Window_Library_MainCommand Window_Library_EnemyCommand Window_Vertical_Command Window_SubCommand Window_SelectPlace
                  Window_SelectType Window_SaveLoadSelect Window_PopupConfirmInner Window_ShopCommand Window_SynthesizeCommand
                  Window_CasinoPrizeCommand]

    # The framework's rows of the game's windows in a frame: Config's rows by the id the docs name,
    # the newest translation's tab window of Config drawn as tabs (the user's "Framework tabs"), the
    # Library's page turned and scrolled by the pointer, and the pages of Scene Recollection and the
    # Jukebox turned by the wheel.
    WINDOWS = [["Window_Config", { :id => :mf_config_rows }], ["Window_BetterConfigTabs", { :tabs => lambda { |window| SettingsScreen.tab_names(window) } }],
               ["Window_Library_RightMain", { :press => PAGE_PRESS }],
               ["LibraryH::Window_MainCommand", { :press => SIDEWAYS_PRESS }], ["LibraryMusic::Window_MainCommand", { :press => SIDEWAYS_PRESS }]]

    # The title of the Gem screens: the menu's command, else the game's word.
    GEM_TITLE = lambda { GameScreens.title(:stone, GameScreens.game_text("Vocab::ENCHANT_STONE", "Gem")) }

    # Each screen's row of UI.redraw_scene by its scene's class name: its title (Q9, C2, D1, D3, E5,
    # E6, F2, F3), its id and its window's largest size in the game skin, and the user's decisions on
    # its layout: the target list in place of the rest (replace and grow), the skill types' help in
    # place of the help (Q12), a gem's description in place of the help, the rows of Item, Skill,
    # Storehouse, Skill Erase's lists and Config, Config's Volume box in place of its rows, by the window that holds them in
    # the game's one list and in the translation's tabs, the rows keeping their
    # room while they show none, as a page of Settings lies over them, Config's help running on over
    # the game's line breaks inside a sentence and keeping a room of two lines from the start right on
    # the tabs, a longer help scrolling by itself, Config's value rows between the arrows that step
    # them, their help without its line of Left and Right, an ability's details in place of
    # the lists, as high as the page, the key help over the corner (Status, Job Change, Job Show),
    # Party Formation's key help in a row of its own under the detail pane, Difficulty's labels
    # ending under their lowest
    # row and its Custom box over the middle, the autosave alone (D2), the title's
    # commands where the game puts them beside the Mods box, the gear's width (E5), room for fifteen
    # places (E2) and the Library's key line and page line.
    SCREENS = {
      "Scene_Menu" => { :id => :mf_menu_screen, :size => [624, 480] },
      "Scene_Item" => { :id => :mf_item_screen, :title => lambda { UI::Game.term(:item) }, :size => [664, 532], :alone => [:actor_window],
                        :rows => { :item_window => ITEM_ROWS } },
      "Scene_Skill" => { :id => :mf_skill_screen, :title => lambda { UI::Game.term(:skill) }, :size => [648, 532], :alone => [:actor_window],
                         :rows => { :item_window => SKILL_ROWS }, :instead => { :key_help_window => :help_window } },
      "Scene_Status" => { :id => :mf_status_screen, :title => lambda { UI::Game.term(:status) }, :size => [640, 492], :keys => :over },
      "Scene_Config" => { :id => :mf_config_screen, :title => SettingsScreen::TITLE, :size => [640, 468],
                          :rows => lambda { { SettingsScreen.rows_window => CONFIG_ROWS } }, :room => lambda { [SettingsScreen.rows_window] },
                          :instead => lambda { { :sound_config_window => SettingsScreen.rows_window } }, :sentences => [:help_window],
                          :full_help => [:help_window], :steps => lambda { [SettingsScreen.rows_window] } },
      "Scene_Ability" => { :id => :mf_ability_screen, :title => lambda { GameScreens.title(:ability, GameScreens.game_text("Vocab::Ability", "Ability")) },
                           :size => [640, 396], :trim => { :xstatus_ability_window => :bottom },
                           :instead => { :xstatus_ability_window => [:ability_type_window, :equip_ability_window, :stand_ability_window] } },
      "AbilityForm::Scene_Save" => { :id => :mf_ability_set_slots_screen, :title => lambda { GameScreens.game_text("Vocab::AbilitySave", "Save Ability Set") },
                                     :size => [640, 476] },
      "AbilityForm::Scene_Load" => { :id => :mf_ability_set_slots_screen, :title => lambda { GameScreens.game_text("Vocab::AbilityLoad", "Load Ability Set") },
                                     :size => [640, 476] },
      "AbilityForm::Scene_ShowAbility" => { :id => :mf_ability_set_details_screen, :title => "Ability Set Details", :size => [640, 396] },
      "Scene_EquipStoneActor" => { :id => :mf_gem_screen, :title => GEM_TITLE, :size => [640, 468], :instead => { :stones_help_window => :help_window } },
      "Scene_EquipStoneItem" => { :id => :mf_gem_item_screen, :title => GEM_TITLE, :size => [640, 468], :instead => { :stones_help_window => :help_window } },
      "Scene_EquipStone" => { :id => :mf_gem_equip_screen, :title => GEM_TITLE, :size => [640, 384] },
      "Scene_PartyEdit" => { :id => :mf_formation_screen, :title => "Party Formation", :size => [640, 516] },
      "Scene_MultiPartyEdit" => { :id => :mf_multi_formation_screen, :title => "Party Formation", :size => [648, 498] },
      "Scene_JobChange" => { :id => :mf_job_change_screen, :title => "Job Change", :size => [640, 500], :keys => :over },
      "Scene_JobShow" => { :id => :mf_job_show_screen, :title => lambda { GameScreens.job_info_name }, :size => [640, 500], :keys => :over },
      "Scene_Forget" => { :id => :mf_skill_erase_screen, :title => "Skill Erase", :size => [640, 500] },
      "SkillForget::Scene_ForgetSkill" => { :id => :mf_skill_erase_screen, :title => "Skill Erase", :size => [640, 396], :rows => { :item_window => SKILL_ROWS } },
      "SkillForget::Scene_ForgetAbility" => { :id => :mf_skill_erase_screen, :title => "Skill Erase", :size => [640, 444], :rows => { :item_window => ABILITY_ROWS } },
      "Scene_InitSkill" => { :id => :mf_skill_relearn_screen, :title => "Skill Relearn", :size => [640, 500] },
      "Scene_ParamSetting" => { :id => :mf_difficulty_screen, :title => "Difficulty", :size => [640, 516], :trim => { :param_setting_window => :bottom },
                                :middle => [:param_setting_window_custom_window] },
      "Scene_Save" => { :id => :mf_file_screen, :title => lambda { GameScreens.title(:save, UI::Game.term(:save)) }, :size => [640, 476] },
      "Scene_Load" => { :id => :mf_file_screen, :title => lambda { GameScreens.title(:continue, UI::Game.term(:continue)) }, :size => [640, 476] },
      "Scene_AutoSave_Load" => { :id => :mf_file_screen, :title => lambda { GameScreens.title(:auto_continue, GameScreens.game_text("SaveData::AutoCommandName", "Load Autosave")) },
                                 :size => [640, 228], :rows => { :savefile_windows => 1 } },
      "Scene_PartySave" => { :id => :mf_party_sets_screen, :title => "Party Sets", :size => [640, 476] },
      "Scene_PartyLoad" => { :id => :mf_party_sets_screen, :title => "Party Sets", :size => [640, 476] },
      "Scene_End" => { :id => :mf_game_end_screen, :title => lambda { GameScreens.title(:game_end, UI::Game.term(:game_end)) }, :size => [184, 124] },
      "Scene_Title" => { :id => :mf_title_screen, :over => "Window_TitleCommand", :size => [214, 168] },
      "Scene_Shop" => { :id => :mf_shop_screen, :title => "Shop", :size => [640, 500] },
      "Scene_Storehouse" => { :id => :mf_storehouse_screen, :title => "Storehouse", :size => [640, 432], :rows => { :item_window => ITEM_ROWS } },
      "Scene_Smith" => { :id => :mf_smith_screen, :title => "Reinforcement", :size => [666, 468], :width => { :item_window => GEAR_WIDTH } },
      "Scene_Synthesize" => { :id => :mf_synthesis_screen, :title => "Synthesis", :size => [640, 500] },
      "Scene_Warp" => { :id => :mf_warp_screen, :title => "Warp", :size => [500, 480], :height => { :select_place_window => WARP_ROWS * ROW_HEIGHT } },
      "Scene_CasinoPrize" => { :id => :mf_prize_screen, :title => "Prize Exchange", :size => [640, 528] },
      "Scene_Library" => { :id => :mf_library_screen, :title => lambda { GameScreens.title(:library, GameScreens.library_name(:lib_top, "Library")) },
                           :size => [632, 488], :keys => :footer_help_window },
      "Scene_BattleLibrary" => { :id => :mf_combat_replayer_screen, :title => "Combat Replayer", :size => [632, 488], :keys => :footer_help_window },
      "Scene_Library_H" => { :id => :mf_recollection_screen, :title => lambda { GameScreens.title(:call_library_h, GameScreens.game_text("LibraryH::CALL_COMMAND_NAME", "Scene Recollection")) },
                             :size => [640, 472], :foot => :page_window },
      "Scene_Library_Music" => { :id => :mf_jukebox_screen, :title => "Jukebox", :size => [640, 472], :foot => :page_window }
    }

    # The names of the menu's and the title's commands by their symbol, as they showed last.
    @names = {}

    # Keeps the names of the menu's or the title's commands, the titles of the screens they open.
    #
    # @param commands [Window_Command] The commands.
    def self.remember(commands)
      list = commands.instance_variable_get(:@list)
      list.each { |command| @names[command[:symbol]] = command[:name].to_s } if list.is_a?(Array)
    end

    # Keeps the names of the menu's and the title's commands each time the game makes them, hooked
    # once every mod loaded, as the framework hooks the game's command windows.
    def self.remember_names
      ["Window_MenuCommand", "Window_TitleCommand"].each do |name|
        commands = game_class(name)
        Hooks.after(commands, :make_command_list, LOG_TAG) { Mod_Framework::GameScreens.remember(self) } if commands
      end
    end

    # Tells the title of a screen: the name of the menu's or the title's command that opens it.
    #
    # @param symbol [Symbol] The command's symbol, such as :config.
    # @param fallback [String, nil] The title before the menu showed the command.
    # @return [String, nil] The title.
    def self.title(symbol, fallback = nil)
      @names[symbol] || fallback
    end

    # Tells the title of Job Show: the name of the Library's command that opened it, Job Info, Race
    # Info, Job Info+ or Race Info+.
    #
    # @return [String] The title.
    def self.job_info_name
      kind = $game_temp.respond_to?(:lib_class_type_id) ? $game_temp.lib_class_type_id.to_i : 0
      key, fallback = JOB_INFO_NAMES[kind] || JOB_INFO_NAMES[0]
      library_name(key, fallback)
    end

    # Tunes the screen frame of each screen by its row, has the frame draw the command windows with
    # their own rows as the game does, keeps the names of the menu's and the title's commands, types
    # Name Entry into a window of its own, gives Job Change's result line the cancel way out, has the
    # pointer work the game's amounts and a click pick a world of Warp, has a click on the CG
    # viewers and game over press confirm and a right click cancel, and draws the rows of Config's
    # one list as wide as the list.
    def self.install
      SCREENS.each do |name, row|
        scene = game_class(name)
        UI.redraw_scene(scene, row) if scene
      end
      UI::Engine::ScreenFrame.own_rows(OWN_ROWS)
      UI::Engine::WindowView.rows(WINDOWS)
      Run.on_start(LOG_TAG) { Mod_Framework::GameScreens.remember_names }
      if (naming = game_class("Scene_Name"))
        UI.replace_scene(naming, NameScreen, :if => lambda { UI.new_look? }, :size => NAME_SIZE,
                                             :params => lambda { |_scene, actor_id, most| { :actor => $game_actors[actor_id], :most => most } })
      end
      UI.patch("Foo::JobChange::Window_PopupResult") { |window| window.set :cancel => :ok }
      AMOUNTS.each { |name| UI.patch(name) { |window| window.set :amount => true } }
      worlds = game_class("Foo::Warp::Window_SelectArea")
      Hooks.after(worlds, :update, LOG_TAG) { Mod_Framework::GameScreens.warp_click(self) } if worlds
      CLICK_SCENES.each do |name|
        viewer = game_class(name)
        UI::Game.click_scene(viewer) if viewer
      end
      config = game_class("Window_Config")
      Hooks.around(config, :item_rect, LOG_TAG, self, :lend => true) { |rows, args, original| Mod_Framework::GameScreens.config_row(rows, args[0], original) } if config
    end

    # Tells the place of a row of Config's one list: as wide as the list while the screen frame
    # draws Config, as the user decided ("Full width"), else the game's own.
    #
    # @remarks The game draws these rows at a fixed place 320 pixels wide, narrower than its help.
    # @param rows [Window_Config] The list.
    # @param index [Integer] The row.
    # @param original [Object] Runs the game's method.
    # @return [Rect] The row's place.
    def self.config_row(rows, index, original)
      return original.call unless UI::Engine::SceneViews.drawn?(UI::Game.current_scene)

      Rect.new(0, index * rows.item_height, rows.contents_width, rows.item_height)
    end

    # Shows the places of the world a click picks on Warp's bar of worlds while the places have the
    # cursor, as Left or Right at the places' edge does: the cursor stays on its row, in the left
    # column.
    #
    # @param worlds [Foo::Warp::Window_SelectArea] The bar of worlds.
    def self.warp_click(worlds)
      scene = ::SceneManager.scene
      places = scene.instance_variable_get(:@select_place_window)
      return unless places && places.active

      index = UI::Engine::GameMouse.waiting_click(worlds)
      return unless index && index != worlds.index

      ::Sound.play_cursor
      worlds.select(index)
      worlds.update_help
      row = places.index - places.index % places.col_max
      places.select([[row, places.item_max - 1].min, 0].max)
      log("Warp: a click on #{worlds.current_ext} shows its places")
    end

    # Tells which characters the game's name entry offers on its letter pages, which its font
    # draws.
    #
    # @return [Regexp] One of them.
    def self.letters
      Regexp.union(UI::Game.letter_pages.flatten.uniq)
    end

    # Finds a class of the game by its name, also one inside a module, such as
    # "AbilityForm::Scene_Save".
    #
    # @param name [String] The name.
    # @return [Class, nil] The class, nil where the game has none.
    def self.game_class(name)
      name.split("::").inject(Object) { |space, part| space && space.const_defined?(part, false) ? space.const_get(part, false) : nil }
    end

    # Tells a text of the game's words, such as the name of a command, where the game has it.
    #
    # @param name [String] The constant's name, such as "Vocab::AbilitySave".
    # @param fallback [String] The text where the game has none.
    # @return [String] The text.
    def self.game_text(name, fallback)
      space, text = name.split("::")
      holder = game_class(space)
      holder && holder.const_defined?(text, false) ? holder.const_get(text, false).to_s : fallback
    end

    # Tells a name of the Library's commands, as the game's NWConst::Library::INDEX_STRING has it.
    #
    # @param key [Symbol] The command's key, such as :lib_top.
    # @param fallback [String] The name where the game has none.
    # @return [String] The name.
    def self.library_name(key, fallback)
      names = game_class("NWConst::Library")
      names = names && names.const_defined?(:INDEX_STRING, false) ? names.const_get(:INDEX_STRING, false) : {}
      (names[key] || fallback).to_s
    end

    # Name Entry, in place of the game's letter grid: the character's face and a field the player
    # types the name into, with the game's letters and the event's most letters. Enter keeps the
    # name; on an empty field it puts the old name back first, as the game's OK does. The first
    # cancel stops typing and puts the old name back, the next closes the window with the name as it
    # was.
    class NameScreen < UI::Component
      # The title, as no command names the screen.
      TITLE = "Name Entry"

      # The character the event names.
      param :actor

      # The most letters the event allows.
      param :most

      # The name in the field.
      state :name, ""

      # Puts the character's name into the field, cut to the most letters, as the game's does.
      def setup
        self.name = old_name
        GameScreens.log("Name Entry opened for #{UI::Game.actor_ref(actor)}, at most #{most} letters")
      end

      # Describes the window.
      def render
        window TITLE, id: :mf_name_screen, on_close: ->(why) { left(why) } do
          stack row: true do
            image face: actor, width: FACE_SIZE, height: FACE_SIZE, id: :mf_name_face
            text_field bind: :name, max_length: most, allowed: GameScreens.letters, width: NAME_FIELD_WIDTH, align_self: :center, id: :mf_name_field,
                       on_submit: ->(text) { keep(text) }, on_cancel: -> { self.name = old_name }
          end
        end
      end

      private

      # Tells the name the field starts with and takes back: the character's, cut to the most
      # letters.
      #
      # @return [String] The name.
      def old_name
        actor.name.to_s[0, most.to_i]
      end

      # Gives the character the name typed and closes the window; an empty field takes the old name
      # back first with the confirm sound, or buzzes where that is empty too, as the game's OK does.
      #
      # @param text [String] The name typed.
      def keep(text)
        return keep_old if text.empty?

        GameScreens.log("Name Entry: #{UI::Game.actor_ref(actor)} is now named #{text}")
        actor.name = text
        @kept = true
        close
      end

      # Puts the old name back into an empty field, as the game's OK on an empty name does.
      def keep_old
        return UI.buzz("Name Entry: an empty name, and the old one is empty too") if old_name.empty?

        UI.confirm_sound
        self.name = old_name
      end

      # Logs a window closed without a name kept.
      #
      # @param why [Symbol] Why it closed.
      def left(why)
        GameScreens.log("Name Entry closed (#{why}), #{UI::Game.actor_ref(actor)} keeps the name") unless @kept
      end
    end

    # Registered as the framework loads, before the mods, so a mod that redraws one of these
    # screens itself loads later and wins.
    install if defined?(::Scene_Base)
  end
end
