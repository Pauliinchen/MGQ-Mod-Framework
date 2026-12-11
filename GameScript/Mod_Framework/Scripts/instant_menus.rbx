#----------------------------------------------------------------
#  instant_menus.rbx
#
#  Changelog:
#      Paulinchen  2026-12-11: Let go of kept sprites that fail to come back, so the map makes new ones in place of the game closing
#      Paulinchen  2026-12-02: Told the mods as the map hides behind the menus and shows again
#                            - Kept the map's sprites hidden behind the menus while the address space has room, and showed them
#                              again as the menus close
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  # Switches between the map and the menus at once, for every player: leaving the map for a menu,
  # one menu for another while the map waits and a menu for the map again skip the screen's freeze
  # and the transition from it, so the next screen shows on the next frame. Every other scene
  # change, a battle, the title and a map change among them, keeps the game's freeze and fade.
  # The map's sprites stay alive, hidden behind the menus, which show the picture of the map, and
  # show again as the menus close, in place of the game's making them anew.
  #
  # The engine's transition from a frozen screen takes about seven frames even when it lasts none,
  # during which nothing moves; the menu's measured 170 ms to open and 255 ms to close.
  module InstantMenus
    # The free address space, in megabytes as Mod_Framework.memory reads it, below which the map's
    # sprites are not kept behind the menus but made anew as the menus close.
    #
    # @remarks Kept sprites held 2 MB on a town map (measured 2026-12-02), since the tiles' chunks and
    #   the pictures stay in their caches either way; the bound keeps them only well above the floor
    #   of the memory check (MemoryGuard in C#) and the pictures a screen change makes at once.
    KEEP_FREE_MB = 512

    # The viewports of the map's sprites, which hide while the sprites are kept.
    VIEWPORTS = [:@viewport1, :@viewport2, :@viewport3]

    # The map's sprites kept behind the menus: the spriteset, what it shows (see stamp) and whether
    # each of its viewports showed.
    Kept = Struct.new(:spriteset, :stamp, :shown) do
      # Tells the id of the map the sprites show.
      #
      # @return [Integer] The id.
      def map_id
        stamp[1]
      end
    end

    # The map's sprites kept behind the menus, nil while none are.
    @kept = nil

    # The blocks of on_map_hidden, each [tag, block, log].
    @hidden = []

    # The blocks of on_map_shown, each [tag, block, log].
    @shown = []

    # Whether the scene that ends now skips its freeze.
    @skip_freeze = false

    # Whether the last freeze was skipped, so the transition after it is skipped too.
    @unfrozen = false

    # Whether the player left the map for the menus at once and has not come back.
    @away = false

    # The switches made at once since the player left the map.
    @switches = 0

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "instant menus"

    # Runs a block as the map ends for a menu and keeps its sprites alive, hidden behind the menus:
    # Map hidden, in place of Scene_Map#dispose_spriteset, which does not run then.
    #
    # @remarks Sprites kept and let go of later are freed through Spriteset_Map#dispose, and the map
    #   then makes new ones through Scene_Map#create_spriteset, so Map shown never follows them.
    # @param tag [String] Who registers, such as the mod's name; a second registration of the same
    #   tag replaces the first.
    # @param options [Hash] :log (where a failing block is logged, such as the mod's module; the
    #   framework's log by default).
    # @yield [spriteset] Runs with the map's Spriteset_Map, hidden.
    def self.on_map_hidden(tag, options = {}, &block)
      listen(@hidden, tag, options, block)
    end

    # Runs a block as the map starts again from the menus with the sprites it kept, shown and brought
    # up to date: Map shown, in place of Scene_Map#create_spriteset, which does not run then.
    #
    # @param tag [String] Who registers, such as the mod's name; a second registration of the same
    #   tag replaces the first.
    # @param options [Hash] :log (where a failing block is logged).
    # @yield [spriteset] Runs with the map's Spriteset_Map.
    def self.on_map_shown(tag, options = {}, &block)
      listen(@shown, tag, options, block)
    end

    # Keeps a block in a list of on_map_hidden or on_map_shown, in place of the tag's earlier one.
    #
    # @param list [Array<Array>] The list.
    # @param tag [String] Who registers.
    # @param options [Hash] :log.
    # @param block [Proc] The block.
    def self.listen(list, tag, options, block)
      list.reject! { |entry| entry[0] == tag }
      list << [tag, block, options[:log]]
      nil
    end
    private_class_method :listen

    # Tells whether a scene is the map.
    #
    # @param scene [Scene_Base, nil] The scene.
    # @return [Boolean] Whether it is.
    def self.map?(scene)
      scene.is_a?(::Scene_Map)
    end

    # Tells whether a scene is a menu: the game's menus, the framework's rebuilt screens and its
    # own menu scenes, Settings among them.
    #
    # @param scene [Scene_Base, nil] The scene.
    # @return [Boolean] Whether it is.
    def self.menu?(scene)
      scene.is_a?(::Scene_MenuBase)
    end

    # Tells whether leaving a scene for another switches at once: the map for a menu, and a menu
    # for a menu or the map while the player is away from the map in the menus.
    #
    # @remarks A menu reached otherwise, such as the title's Load, keeps the game's fade.
    # @param from [Scene_Base] The scene left.
    # @param to [Scene_Base, nil] The scene next, nil when the game ends.
    # @return [Boolean] Whether it switches at once.
    def self.instant?(from, to)
      return menu?(to) if map?(from)

      @away && menu?(from) && (menu?(to) || map?(to))
    end

    # Ends a scene, skipping its freeze when the next scene comes in at once.
    #
    # @param from [Scene_Base] The scene that ends.
    # @yield The scene's own end, which freezes the screen.
    # @return [Object] What the end answers.
    def self.leave(from)
      to = ::SceneManager.scene
      @skip_freeze = instant?(from, to)
      count(from, to)
      drop("#{to ? to.class : 'the end of the game'} comes next") unless @skip_freeze
      yield
    ensure
      @skip_freeze = false
    end

    # Counts a switch at once while the player is away from the map, and logs the sum once the
    # player is back on the map or the menus lead to a scene with the game's fade.
    #
    # @param from [Scene_Base] The scene that ends.
    # @param to [Scene_Base, nil] The scene next.
    def self.count(from, to)
      if @skip_freeze
        @switches += 1
        @away = !map?(to)
        return if @away

        log("back on map #{$game_map ? $game_map.map_id : '?'} from #{from.class} at once; switches at once since leaving it: #{@switches}")
      elsif @away
        log("left the menus for #{to ? to.class : 'the end of the game'} with the game's fade; switches at once since leaving the map: #{@switches}")
        @away = false
      else
        return
      end
      @switches = 0
    end
    private_class_method :count

    # Tells whether to skip a freeze of the screen, and notes whether it was skipped. Called by
    # Graphics.freeze.
    #
    # @remarks A freeze outside the end of a scene switched at once belongs to its own transition.
    # @return [Boolean] Whether to skip it.
    def self.skip_freeze?
      @unfrozen = @skip_freeze
    end

    # Tells whether to skip a transition, as after a skipped freeze, and forgets the skip. Called by
    # Graphics.transition.
    #
    # @return [Boolean] Whether to skip it.
    def self.skip_transition?
      skipped = @unfrozen
      @unfrozen = false
      skipped
    end

    # Forgets a skipped freeze once a scene started, so a scene that shows itself without a
    # transition leaves no skip for a later one. Called after every Scene_Base#post_start.
    def self.started
      @unfrozen = false
    end

    # Keeps the map's sprites hidden behind the menus as the map ends for a menu at once, while
    # KEEP_FREE_MB of address space are free, and runs the blocks of on_map_hidden; else frees them
    # as the game does. Called in place of Scene_Map#dispose_spriteset.
    #
    # @param scene [Scene_Map] The map.
    # @param original [Hooks::Original] Frees the sprites.
    # @return [Object] What freeing them answers, nil where they are kept.
    def self.keep_spriteset(scene, original)
      spriteset = scene.instance_variable_get(:@spriteset)
      to = ::SceneManager.scene
      return original.call unless spriteset && instant?(scene, to) && room?(to)

      drop("the map left for the menus again")
      shown = VIEWPORTS.map do |name|
        viewport = spriteset.instance_variable_get(name)
        next nil unless viewport

        was = viewport.visible
        viewport.visible = false
        was
      end
      @kept = Kept.new(spriteset, stamp, shown)
      @hidden.each { |entry| Run.call(entry, "as the map hid behind the menus", spriteset) }
      nil
    end

    # Gives the map the sprites kept behind the menus as it starts again, shown and brought up to
    # date, while they show the map there is now, and runs the blocks of on_map_shown; else lets go
    # of them and has the game make them anew. Called in place of Scene_Map#create_spriteset.
    #
    # @param scene [Scene_Map] The map.
    # @param original [Hooks::Original] Makes the sprites.
    # @return [Object] The sprites.
    def self.reuse_spriteset(scene, original)
      kept = @kept
      return original.call unless kept

      @kept = nil
      unless kept.stamp == stamp && !Screen::Tilemap.gone?(kept.spriteset)
        dispose(kept, "the map or the screen changed behind the menus")
        return original.call
      end
      return original.call unless bring_back(scene, kept)

      log("showed the kept sprites of map #{kept.map_id} again")
      @shown.each { |entry| Run.call(entry, "as the map showed again", kept.spriteset) }
      kept.spriteset
    end

    # Shows kept sprites again on the map and brings them up to date, or lets go of them where that
    # fails, so the map makes new ones in place of the game closing.
    #
    # @param scene [Scene_Map] The map.
    # @param kept [Kept] The sprites.
    # @return [Boolean] Whether they show again.
    def self.bring_back(scene, kept)
      spriteset = kept.spriteset
      VIEWPORTS.each_with_index do |name, index|
        viewport = spriteset.instance_variable_get(name)
        viewport.visible = kept.shown[index] if viewport
      end
      scene.instance_variable_set(:@spriteset, spriteset)
      spriteset.update
      true
    rescue => e
      scene.instance_variable_set(:@spriteset, nil)
      dispose(kept, "bringing them back FAILED: #{Logging.failure(e)}")
      false
    end
    private_class_method :bring_back

    # Tells whether the address space has the room to keep the map's sprites behind a menu, and
    # logs either.
    #
    # @param to [Scene_Base] The menu.
    # @return [Boolean] Whether it has, true where the free space cannot be read, as on JoiPlay.
    def self.room?(to)
      free = free_mb
      map = $game_map.map_id
      if free && free < KEEP_FREE_MB
        log("made the sprites of map #{map} anew after #{to.class}: #{free} MB of address space free, keeping them needs #{KEEP_FREE_MB} MB")
        return false
      end

      log("kept the sprites of map #{map} behind #{to.class}, #{free ? "#{free} MB" : 'an unread amount'} of address space free")
      true
    end
    private_class_method :room?

    # Reads the free address space.
    #
    # @return [Integer, nil] The megabytes, nil where they cannot be read.
    def self.free_mb
      reading = Mod_Framework.memory
      free = reading.is_a?(Hash) ? reading["free"] : nil
      free.is_a?(Integer) ? free : nil
    rescue => e
      log_once(:memory, "reading the free address space FAILED: #{Logging.failure(e)}")
      nil
    end
    private_class_method :free_mb

    # Tells what the map's sprites show: the map, its id and its events, and the screen's size.
    #
    # @return [Array] The values.
    def self.stamp
      [$game_map.object_id, $game_map.map_id, $game_map.events.object_id, ::Graphics.width, ::Graphics.height]
    end
    private_class_method :stamp

    # Lets go of the map's sprites kept behind the menus, as a save is written or loaded, a scene
    # other than the map or a menu comes next, the game runs low on memory or F12 resets it.
    #
    # @param why [String] What happened, for the log.
    def self.drop(why)
      kept = @kept
      return unless kept

      @kept = nil
      dispose(kept, why)
    end

    # Frees kept sprites, unless the engine freed them already.
    #
    # @param kept [Kept] The sprites.
    # @param why [String] What happened, for the log.
    def self.dispose(kept, why)
      kept.spriteset.dispose unless Screen::Tilemap.gone?(kept.spriteset)
      log("let go of the kept sprites of map #{kept.map_id}: #{why}")
    rescue => e
      log("letting go of the kept sprites of map #{kept.map_id} FAILED: #{Logging.failure(e)}")
    end
    private_class_method :dispose

    # Forgets the switches and lets go of the kept sprites as F12 starts the game's scenes again.
    def self.reset
      @skip_freeze = @unfrozen = @away = false
      @switches = 0
      drop("F12 reset the game")
    end

    # Hooks the end and the start of every scene, the screen's freeze and transition, the making and
    # freeing of the map's sprites and the saves' writing and loading once the game runs, every
    # plugin loaded.
    def self.install
      unless defined?(::Scene_Base) && defined?(::Scene_Map) && defined?(::Scene_MenuBase) && defined?(::SceneManager) &&
             ::Graphics.respond_to?(:freeze) && ::Graphics.respond_to?(:transition)
        return log("the game has no map, menus or screen transition, so its scenes switch as the game switches them")
      end

      Hooks.around(::Scene_Base, :terminate, LOG_TAG) { |scene, _args, original| Mod_Framework::InstantMenus.leave(scene) { original.call } }
      Hooks.after(::Scene_Base, :post_start, LOG_TAG) { Mod_Framework::InstantMenus.started }
      Hooks.around(::Graphics.singleton_class, :freeze, LOG_TAG) { |_graphics, _args, original| Mod_Framework::InstantMenus.skip_freeze? ? nil : original.call }
      Hooks.around(::Graphics.singleton_class, :transition, LOG_TAG) { |_graphics, _args, original| Mod_Framework::InstantMenus.skip_transition? ? nil : original.call }
      install_kept_map
    end

    # Hooks the making and freeing of the map's sprites and the saves' writing and loading, where the
    # game has them.
    def self.install_kept_map
      map = ::Scene_Map
      manager = defined?(::DataManager) ? ::DataManager.singleton_class : nil
      unless [:create_spriteset, :dispose_spriteset].all? { |name| map.method_defined?(name) || map.private_method_defined?(name) } &&
             manager && manager.method_defined?(:save_game) && manager.method_defined?(:load_game)
        return log("the game makes its map's sprites or writes its saves otherwise, so the map makes them anew as the menus close")
      end

      Hooks.around(map, :dispose_spriteset, LOG_TAG) { |scene, _args, original| Mod_Framework::InstantMenus.keep_spriteset(scene, original) }
      Hooks.around(map, :create_spriteset, LOG_TAG) { |scene, _args, original| Mod_Framework::InstantMenus.reuse_spriteset(scene, original) }
      Hooks.after(manager, :save_game, LOG_TAG) { Mod_Framework::InstantMenus.drop("a save was written") }
      Hooks.after(manager, :load_game, LOG_TAG) { Mod_Framework::InstantMenus.drop("a save was loaded") }
    end
    private_class_method :install_kept_map

    Run.on_start(LOG_TAG) { Mod_Framework::InstantMenus.install }
    Run.on_reset(LOG_TAG) { Mod_Framework::InstantMenus.reset }
  end
end
