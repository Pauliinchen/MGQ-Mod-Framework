#----------------------------------------------------------------
#  screen_layouts.rbx
#
#  Changelog:
#      Paulinchen  2026-12-24: Ran a pinned method at once where the code runs in its space already
#      Paulinchen  2026-12-02: Left the originals the wraps of Hooks keep unwrapped
#                            - Ran the hooked methods through wraps of Hooks that make no object per call
#      Paulinchen  2026-11-20: Removed the fixes of the screens the framework draws, which run as on the game's 640x480 screen now
#      Paulinchen  2026-11-19: Ran the battle's Status rows' height, which reads the screen's height, in its window's space
#                            - Kept a box of the game over the middle of a screen the framework draws inside its window
#                            - Kept the game's width of a window beside another in a screen a component of the framework draws
#      Paulinchen  2026-11-18: Kept the game's rows and columns in a window a part of the framework sized
#                            - Ran a screen the framework draws at the framework's share, and folded the parties of its Party Formation of
#                              several parties as on the game's screen
#                            - Kept the game's rows of a screen a component of the framework draws, such as Gem's sockets and the Ability Set slots
#                            - Kept the game's columns and rows in a list a part of the framework draws
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module Screen
    # The game's own screens at the UI Size: each screen, from its start to its end, runs in the
    # UI's space at the share picked as it opens, one the framework draws at the framework's, so its
    # windows lay out in the UI's larger screen by Graphics.width and height and draw sharp at the
    # UI's factor; the share stays the screen's until it closes. What the game draws as art keeps the resolution's factor and today's view:
    # the parts PINS names run in the game's space, or in the space of the sprite they belong to.
    # The message box and the battle log keep the 640 wide band in the middle of the UI's screen at
    # its bottom, see BANDS. Windows the game lays out by fixed numbers for 640x480 are fixed by hand
    # per screen, see LAYOUTS.
    module Layouts
      # The game's code that runs in the game's space, each [class or module, the method, nil for the
      # class' initialize and every public method it defines itself, whether it is the module's own,
      # how]: :game leaves the UI's space for the game's, :game_screen has Graphics tell the game's
      # screen and keeps the space, for code that waits for frames, :own runs in the space of the
      # sprite or the window it belongs to, also when the framework asks it, :sprite makes the sprites of the class in the game's space and runs each
      # of their methods in their own.
      PINS = [["Spriteset_Map", nil, false, :game], ["Spriteset_Battle", nil, false, :game],
              ["Spriteset_Novel", nil, false, :game], ["CutIn", :execute_slide, false, :game_screen],
              ["LibraryH::SpriteSet_Background", nil, false, :game], ["LibraryH::SpriteSet_CGViewer", nil, false, :game],
              ["Sprite_CGViewer", nil, false, :sprite],
              ["Game_Map", :screen_tile_x, false, :game], ["Game_Map", :screen_tile_y, false, :game],
              ["Game_Map", :parallax_ox, false, :game], ["Game_Map", :parallax_oy, false, :game],
              ["Game_Player", :center_x, false, :game], ["Game_Player", :center_y, false, :game],
              ["Game_Event", :near_the_screen?, false, :game],
              ["Game_Troop", :setup, false, :game], ["Game_Troop", :auto_correct_bitmap_xy, false, :game],
              ["Sprite_Base", :start_animation, false, :own], ["Sprite_Base", :set_animation_origin, false, :own],
              ["Sprite_Base", :animation_set_sprites, false, :own], ["Sprite", :vxa_640x480_zoom, false, :own],
              ["Sprite_Timer", :update_position, false, :own], ["Sprite_Character", :is_visibility?, false, :own],
              ["Sprite_Battler", :setup_bar, false, :own], ["Window_BattlerStates", :item_height, false, :own],
              ["Scene_MenuBase", :create_background, false, :game], ["Scene_Title", :create_background, false, :game],
              ["Scene_Gameover", :create_background, false, :game], ["Scene_End", :create_background, false, :game],
              ["Scene_Warp", :create_background, false, :game], ["Scene_CasinoBase", :create_background, false, :game],
              ["Scene_Poker", :create_background, false, :game], ["Scene_CGViewer", :create_background_sprite, false, :game],
              ["SceneManager", :snapshot_for_background, true, :game], ["HZM_VXA::ScreenShot", :add, true, :game]]

      # When a pinned method leaves the space the code runs in, by how it runs, as code the method asks
      # itself, see Hooks.around; any other call runs the method at once.
      ELSEWHERE = { :game => "::Mod_Framework::Screen::Layer.ui?", :own => "!::Mod_Framework::Screen::Layer.own_space?(self)" }

      # The windows of the message band, each [class, the method, how]: :made makes the window with
      # Graphics telling the band's width and moves it into the band, :placed places it so,
      # :measured measures it so, :centered centers the message box in the band once made, :gold
      # moves the message's gold window to the band's right edge.
      BANDS = [["Window_Message", :window_width, :measured], ["Window_Message", :initialize, :centered],
               ["Window_Message", :create_all_windows, :gold], ["Window_BattleLog", :initialize, :made],
               ["Window_ChoiceList", :update_placement, :placed], ["Window_ExChoiceList", :update_placement, :placed],
               ["Window_NumberInput", :update_placement, :placed], ["Window_KeyItem", :initialize, :made],
               ["Window_KeyItem", :update_placement, :placed]]

      # The layout fixes of the game's screens below Large, by screen, each [class or module, the
      # method, how]: :narrow runs the method with Graphics telling the game's width, :rows with the
      # window telling the height it has on the game's screen, :columns, :more_rows and :wider grow
      # what the method answers with the room, :middle, :right and :column place what the method
      # makes, see PLACES. Where the screen has no room beyond the game's each runs as it is.
      LAYOUTS = [
        # Menu and the party's lists: the rows keep their height, in more columns where they fit.
        ["Window_MenuStatus", :item_height, :rows], ["Window_MenuStatus", :col_max, :columns],
        # Items, storehouse, equipment, shop and skills: the lists show more columns.
        ["Window_ItemList", :col_max, :columns], ["Window_StorehouseItemList", :col_max, :columns],
        ["Window_SkillList", :col_max, :columns],
        # Enchant stones, save and load: the sockets and the files keep about their height, and more
        # of them show.
        ["Scene_EquipStoneActor", :visible_max, :more_rows], ["Scene_EquipStoneItem", :visible_max, :more_rows],
        ["Scene_File", :visible_max, :more_rows],
        # Parameter settings and options: their columns of choices keep their width.
        ["ParamSetting::Window_Setting", :initialize, :narrow], ["Window_Config", :initialize, :narrow],
        # Equipment info: the item's name, the pages and the info stay together in the middle.
        ["EquipInfoScene", :create_equip_info_itemname_window, :middle], ["EquipInfoScene", :create_equip_info_page_window, :middle],
        ["EquipInfoScene", :create_equip_info_window, :middle],
        # Status: the whole screen in the middle.
        ["Scene_Status", :start, :middle],
        # Skills: the state's info, its barrier line and its list in the middle.
        ["Window_States_Description", :initialize, :middle], ["Window_Wall_Description", :initialize, :middle],
        ["Window_States_Select", :initialize, :middle],
        # Smith: the categories reach the gold window.
        ["Window_SmithItemCategory", :window_width, :wider],
        # Library: a monster's commands in the middle.
        ["Window_Library_EnemyCommand", :initialize, :middle],
        # Field: the leader's HP and MP at the right edge.
        ["Window_SimpleStatus", :initialize, :right],
        # Novel: the backlog in the message band's column, the screen's height tall.
        ["Window_BackLog", :create_contents_viewport, :column]]

      # How :middle, :right and :column place the windows and viewports a method makes, each
      # [how far they move right, how far down, how much taller a viewport grows], as shares of the
      # room the UI's screen has beyond the game's.
      PLACES = { :middle => [0.5, 0.5, 0], :right => [1, 0, 0], :column => [0.5, 0, 1] }

      # Who the hooks are registered by.
      TAG = "Mod Framework screen layouts"

      # The methods hooked, each true by [class or singleton class, the method].
      @wrapped = {}

      # The windows and viewports the method a placement runs makes, nil outside one, see place.
      @placing = nil

      # The layout fixes logged once each, by the method's label and the share.
      @logged = {}

      # Hooks the game's screens, the pins, the band and the layout fixes once, and logs which it
      # hooked and which this game lacks.
      def self.install
        return if @installed

        @installed = true
        main = hook("Scene_Base", :main, false, :screen)
        pinned, missing = PINS.partition { |path, name, own, kind| hook(path, name, own, kind) }
        banded, lacking = BANDS.partition { |path, name, kind| hook(path, name, false, kind) }
        fixed, unfixed = LAYOUTS.partition { |path, name, kind| hook(path, name, false, kind) }
        Screen.log("the game's screens run in the UI's space#{main ? '' : ', except: found no Scene_Base#main, so they keep the game\'s'}; " \
                   "in the game's space: #{pinned.map { |path, name, own, kind| "#{label(path, name, own)} (#{kind})" }.join(', ')}; " \
                   "in the message band: #{banded.map { |path, name, kind| "#{label(path, name, false)} (#{kind})" }.join(', ')}; " \
                   "fixed by hand below Large: #{fixed.map { |path, name, kind| "#{label(path, name, false)} (#{kind})" }.join(', ')}")
        found_none = missing.map { |path, name, own| label(path, name, own) } + (lacking + unfixed).map { |path, name| label(path, name, false) }
        Screen.log("this game has no #{found_none.join(', ')}") unless found_none.empty?
      end

      # Names a hooked method for the log.
      #
      # @param path [String] Its class or module.
      # @param name [Symbol, nil] The method, nil for all of them.
      # @param own [Boolean] Whether it is the module's own.
      # @return [String] Such as "Scene_Base#main" or "Spriteset_Map#all".
      def self.label(path, name, own)
        "#{path}#{own ? '.' : '#'}#{name || :all}"
      end


      # Hooks a method, or every method a class defines itself, by how it runs.
      #
      # @param path [String] Its class or module.
      # @param name [Symbol, nil] The method, nil for the class' initialize and every public method it
      #   defines itself but the framework's own and the originals the wraps of Hooks keep.
      # @param own [Boolean] Whether it is the module's own.
      # @param kind [Symbol] How it runs, see PINS, BANDS and run.
      # @return [Boolean] Whether it was there to hook.
      def self.hook(path, name, own, kind)
        holder = path.split("::").inject(Object) { |space, part| space && space.const_defined?(part, false) ? space.const_get(part, false) : nil }
        return false unless holder

        owner = own ? holder.singleton_class : holder
        return wrap(owner, name, kind) if name

        names = [:initialize] + owner.public_instance_methods(false).reject { |each| each.to_s.start_with?("mf_") || Hooks.original?(each) }
        names.each { |each| wrap(owner, each, kind == :sprite && each != :initialize ? :own : kind) }
        true
      rescue StandardError => error
        Screen.log("could not hook #{label(path, name, own)}: #{error.class}: #{error.message}")
        false
      end

      # Runs a method by how it runs, through a wrap of Hooks that makes no object per call, since
      # the game calls many of them every frame; a method hooked already on the same class stays as
      # it is.
      #
      # @param owner [Module] The class, or the module's singleton class.
      # @param name [Symbol] The method.
      # @param kind [Symbol] How it runs.
      # @return [Boolean] Whether the method is there.
      def self.wrap(owner, name, kind)
        return false unless owner.method_defined?(name) || owner.private_method_defined?(name)
        return true if @wrapped[[owner, name]]

        kind = :game if kind == :sprite
        Hooks.around(owner, name, TAG, nil, :lend => true, :guard => ELSEWHERE[kind]) { |object, _args, original| Mod_Framework::Screen::Layouts.run(kind, object, name, original) }
        @wrapped[[owner, name]] = true
      end

      # Runs a hooked method by how it runs.
      #
      # @param kind [Symbol] How it runs: :screen runs a game screen, see Layer.run_scene; :game,
      #   :game_screen, :own, :made, :placed, :measured, :centered and :gold, see PINS and BANDS;
      #   the layout fixes, see LAYOUTS.
      # @param object [Object] What the method runs on.
      # @param name [Symbol] The method.
      # @param original [Hooks::Original] Runs the method's own code.
      # @return [Object] What it answers.
      def self.run(kind, object, name, original)
        case kind
        when :screen then Layer.run_scene(object, UI::Engine::SceneViews.drawn?(object)) { original.call }
        when :game then Layer.in_space(false) { original.call }
        when :game_screen then Layer.in_game_screen { original.call }
        when :own then Layer.in_own_space(object) { original.call }
        when :made then Layer.in_band(object, true) { original.call }
        when :placed then Layer.in_band(object) { original.call }
        when :measured then Layer.in_band(nil) { original.call }
        when :centered then center(object) { original.call }
        when :gold then gold_to_band(object) { original.call }
        when :narrow then narrow(object, name) { original.call }
        when :rows then rows(object, name) { original.call }
        when :columns then columns(object, name, original.call)
        when :more_rows then more_rows(object, name, original.call)
        when :wider then wider(object, name, original.call)
        when :middle, :right, :column then place(kind, object, name) { original.call }
        else original.call
        end
      end

      # Tells how much larger the UI's screen at a share is than the game's.
      #
      # @param share [Numeric, nil] The share, nil outside a game screen.
      # @return [Array<Integer>] The width and the height more, 0 each at Large or outside a game screen.
      def self.room(share)
        return [0, 0] if share.nil? || share == 1

        screen = Layer.screen(true, share)
        [screen[0] - Layer.logical[0], screen[1] - Layer.logical[1]]
      end

      # Logs a layout fix the first time it changes a screen at a share.
      #
      # @param object [Object] What the fixed method runs on.
      # @param name [Symbol] The fixed method.
      # @param share [Numeric] The share.
      # @param text [String] What the fix did.
      def self.fixed(object, name, share, text)
        key = [object.class, name, share]
        return if @logged[key]

        @logged[key] = true
        Screen.log("#{key[0].name}##{name} at UI Size #{UI_SIZES.key(share)}: #{text}")
      end

      # Runs a method with Graphics telling the game's width, for a window whose contents the game
      # draws at fixed columns, which keeps its width then.
      #
      # @param object [Object] What the method runs on.
      # @param name [Symbol] The method.
      # @return [Object] What the method answers.
      def self.narrow(object, name)
        share = Layer.scene_share
        return yield if room(share) == [0, 0]

        fixed(object, name, share, "ran with Graphics telling the game's width")
        Layer.in_told(true, false) { yield }
      end

      # Runs a method of a window while the window tells the height it has on the game's screen, for
      # rows the game spaces by the window's height, which keep their height then.
      #
      # @param window [Window] The window.
      # @param name [Symbol] The method.
      # @return [Object] What the method answers.
      def self.rows(window, name)
        extra = room(window.mf_share)[1]
        return yield if extra <= 0

        kept = window.mf_told_height
        window.mf_told_height = (kept || window.height) - extra
        answer = yield
        fixed(window, name, window.mf_share, "answered #{answer}, the rows' height on the game's screen")
        answer
      ensure
        window.mf_told_height = kept if extra > 0
      end

      # Tells a list's columns: as many of the game's as the window's contents hold, for a list that
      # grows with the screen's width, whose room goes to more columns instead of wider ones; a list
      # no wider than the game's screen, such as one in the message band, keeps the game's.
      #
      # @param window [Window_Base] The list.
      # @param name [Symbol] The method.
      # @param columns [Integer] The game's columns.
      # @return [Integer] The columns, the game's at least.
      def self.columns(window, name, columns)
        extra = room(window.mf_share)[0]
        return columns unless extra > 0 && columns.is_a?(Integer) && window.width > Layer.logical[0]

        inner = window.contents_width
        games = inner - extra
        return columns if games <= 0

        answer = [columns, columns * inner / games].max
        fixed(window, name, window.mf_share, "#{answer} columns where the game has #{columns}") unless answer == columns
        answer
      end

      # Tells a screen's rows: as many more as its height holds, for rows the screen spaces by its
      # height, which keep their height then.
      #
      # @param object [Object] What the method runs on.
      # @param name [Symbol] The method.
      # @param count [Integer] The game's rows.
      # @return [Integer] The rows.
      def self.more_rows(object, name, count)
        share = Layer.scene_share
        extra = room(share)[1]
        return count unless extra > 0 && count.is_a?(Integer)

        answer = count * (Layer.logical[1] + extra) / Layer.logical[1]
        fixed(object, name, share, "#{answer} rows where the game has #{count}")
        answer
      end

      # Tells a width that grows with the screen's room, for a window beside another at the edge.
      #
      # @param object [Object] What the method runs on.
      # @param name [Symbol] The method.
      # @param width [Integer] The game's width.
      # @return [Integer] The width.
      def self.wider(object, name, width)
        share = Layer.scene_share
        extra = room(share)[0]
        return width unless extra > 0 && width.is_a?(Integer)

        fixed(object, name, share, "#{width + extra} wide where the game has #{width}")
        width + extra
      end

      # Notes a window or a viewport made while a placement runs, see place.
      #
      # @param object [Window, Viewport] What was made.
      def self.made(object)
        @placing << object if @placing
      end

      # Runs a method that lays windows out by fixed numbers for 640x480, with Graphics telling the
      # game's screen along the axes it moves on, and places every window and viewport it made by
      # PLACES: a window in a viewport it made moves with the viewport. Inside another placement it
      # runs as it is, and the outer one places what it made.
      #
      # @param kind [Symbol] A key of PLACES.
      # @param object [Object] What the method runs on.
      # @param name [Symbol] The method.
      # @return [Object] What the method answers.
      def self.place(kind, object, name)
        share = Layer.scene_share
        extra = room(share)
        return yield if @placing || extra == [0, 0]

        right, down, taller = PLACES[kind]
        @placing = []
        begin
          answer = Layer.in_told(right > 0, down > 0 || taller > 0) { yield }
        ensure
          made = @placing
          @placing = nil
        end
        move_made(made, (extra[0] * right).round, (extra[1] * down).round, (extra[1] * taller).round)
        fixed(object, name, share, "placed #{made.size} windows and viewports #{kind == :column ? 'in the middle column' : "at the #{kind}"}")
        answer
      end

      # Moves windows and viewports, a window in one of the viewports with it, and makes the
      # viewports taller.
      #
      # @param made [Array<Window, Viewport>] The windows and viewports.
      # @param right [Integer] How far they move right.
      # @param down [Integer] How far they move down.
      # @param taller [Integer] How much taller the viewports grow.
      def self.move_made(made, right, down, taller)
        viewports = made.select { |each| each.is_a?(::Viewport) && !Layer.freed?(each) }
        viewports.each do |viewport|
          box = viewport.rect
          box.set(box.x + right, box.y + down, box.width, box.height + taller)
        end
        made.each do |window|
          next unless window.is_a?(::Window) && !window.disposed?
          next if window.viewport && viewports.any? { |viewport| viewport.equal?(window.viewport) }

          window.x += right
          window.y += down
        end
      end

      # Makes the message box and centers it in the band, as the game centers it once a page starts.
      #
      # @param window [Window_Message] The message box.
      # @return [Object] What the block answers.
      def self.center(window)
        margin = Layer.band_margin
        answer = yield
        window.x = margin + (LOGICAL_WIDTH - window.width) / 2 if margin > 0 && !window.disposed?
        answer
      end

      # Makes the message's windows and moves its gold window from the screen's right edge, where
      # the game puts it, to the band's.
      #
      # @param window [Window_Message] The message box.
      # @return [Object] What the block answers.
      def self.gold_to_band(window)
        margin = Layer.band_margin
        answer = yield
        gold = window.instance_variable_get(:@gold_window)
        gold.x -= margin if margin > 0 && gold.is_a?(::Window) && !gold.disposed?
        answer
      end
    end
  end
end
