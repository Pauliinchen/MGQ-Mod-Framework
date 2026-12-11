#----------------------------------------------------------------
#  map_zoom.rbx
#
#  Changelog:
#      Paulinchen  2026-12-11: Put the width of a place of the world on the screen at the zoom too
#      Paulinchen  2026-12-02: Told the zoom a step goes to and the next step out, for the chunks of the map's tiles
#                            - Made the pictures of the world's screen anew once a step ended
#                            - Worked the view's size and the bounds of the events near it out once per zoom and camera place
#                            - Put the game's own camera and characters back while the map is at 100% again
#                            - Counted the wheel reads by the framework frames instead of the game frame count
#                            - Wrapped the methods the game calls every frame through wraps of Hooks that make no object per call
#      Paulinchen  2026-11-18: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The map zoom: the mouse wheel zooms the map's world in STEPS, up in and down out, on every map no
  # mod turned it off for, while the pointer lies on the map with no window of the game's or the
  # framework's under it and no event runs; a list under it keeps its own wheel. Every map entry and
  # every loaded save starts at 100%.
  #
  # The zoom is one more factor of the world's space, see Screen::Layer: the map's tiles,
  # characters, balloons, animations, weather, parallax and shake. The game's camera works with the
  # world's view, 20 over the zoom by 15 over the zoom tiles; a map smaller than the view shows in
  # its middle. A step shows over FRAMES frames: the world takes each frame's zoom and the tiles
  # show stretched from the smaller zoom of the two, so they cover the view the whole way, drawn
  # anew once, at a zoom out's start or at a zoom in's end. The camera keeps the player in the
  # middle while it sits around the player, else the view's middle.
  module MapZoom
    # The zooms the wheel steps through, smallest first.
    STEPS = [0.5, 0.75, 1, 1.5, 2]

    # The step every map entry starts at.
    HOME = STEPS.index(1)

    # The frames a step takes to show.
    FRAMES = 8

    # Who registers the hooks of the game's map with Hooks.
    TAG = "Mod Framework map zoom"

    # The gate of the hooks a zoom step needs, see install_steps, which is off while the map is at
    # 100% with no step running.
    STEPS_GATE = "Mod Framework map zoom steps"

    # The methods of the map's spriteset that make and update its parts that stay on the screen,
    # which run in the game's space; every other create_ and update_ method runs in the world's.
    SCREEN_PARTS = [:create_viewports, :update_viewports, :create_pictures, :update_pictures, :create_timer, :update_timer]

    # The step the zoom goes to (an index of STEPS), the zooms it started from and goes to, and the
    # frames it still takes.
    @step = HOME
    @from = 1
    @to = 1
    @left = 0

    # The zoom the tiles are drawn at.
    @drawn = 1

    # Above zero while the characters tell their place on the screen in the screen's pixels.
    @screen_depth = 0

    # The maps mods turned the wheel's zoom off for, each true.
    @off = {}

    # Whether the zoom was installed, see install; it never is on JoiPlay or where the drawing
    # classes did not load.
    @installed = false

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "map zoom"

    class << self
      # @return [Numeric] The zoom the map's tiles are drawn at: the zoom now once a step ended,
      #   else the smallest since its start.
      attr_reader :drawn
    end

    # Tells the zoom the step that runs goes to, the zoom now once it ended.
    #
    # @return [Numeric] The zoom.
    def self.target
      @to
    end

    # Tells the zoom of the next step out from a zoom, the zoom itself at the smallest or where it is
    # no step.
    #
    # @param zoom [Numeric] The zoom.
    # @return [Numeric] The zoom one step out.
    def self.outward(zoom)
      index = STEPS.index(zoom)
      index && index > 0 ? STEPS[index - 1] : zoom
    end

    # Lets the wheel zoom a map again, or turns its zoom off; every map zooms until a mod turns it
    # off, and a map shown zoomed goes back to 100% as its zoom goes off.
    #
    # @param map_id [Integer] The map's id.
    # @param on [Boolean] Whether the wheel zooms it.
    def self.allow(map_id, on = true)
      if on
        @off.delete(map_id.to_i)
      else
        @off[map_id.to_i] = true
      end
      log("map #{map_id} #{on ? 'zooms' : 'no longer zooms'} with the wheel")
      reset("map #{map_id} no longer zooms") if !on && map_id.to_i == self.map_id
    end

    # Tells whether the wheel zooms a map: every map no mod turned it off for, wherever the zoom
    # works.
    #
    # @param map_id [Integer] The map's id.
    # @return [Boolean] Whether it does.
    def self.allowed?(map_id)
      @installed && !@off[map_id.to_i]
    end

    # Tells the map's zoom as it shows now.
    #
    # @return [Numeric] 1 at 100%, 0.5 to 2.
    def self.zoom
      Screen::Layer.zoom
    end

    # Hooks the game's map, its spriteset and saves for the zoom, once the game runs; the camera and
    # the characters follow at the first zoom step, see install_steps.
    def self.install
      hook_spriteset
      Hooks.around(::Game_Map, :setup, TAG) do |_map, args, original|
        MapZoom.reset("map #{args[0]} entered")
        original.call
      end
      Hooks.after(::Game_Player, :perform_transfer, TAG) { MapZoom.transferred }
      ::Sprite_SightShadow.send(:define_method, :mf_screen_remade) { @last_w = nil } if defined?(::Sprite_SightShadow)
      hook_saves
      @installed = true
    end

    # Hooks the camera, the characters and the game's own map zoom the first time the wheel zooms,
    # behind STEPS_GATE, so a game that stays at 100% or comes back to it runs without them.
    def self.install_steps
      Hooks.gate(STEPS_GATE, true)
      return if @steps

      @steps = true
      hook_camera
      [:screen_x, :screen_y].each do |name|
        Hooks.around(::Game_CharacterBase, name, TAG, nil, :lend => true, :gate => STEPS_GATE) do |_character, _args, original|
          MapZoom.screen_pixels? ? original.call * Screen::Layer.zoom : original.call
        end
      end
      Hooks.around(::Game_Event, :near_the_screen?, TAG, nil, :lend => true, :gate => STEPS_GATE) do |event, args, original|
        Screen::Layer.zoom == 1 ? original.call : MapZoom.near_view?(event, args[0] || 12, args[1] || 8)
      end
      hook_game_zoom
    end

    # Puts the game's own camera, characters and map zoom back once the map is at 100% with no step
    # running, see install_steps.
    def self.uninstall_steps
      Hooks.gate(STEPS_GATE, false) unless away?
    end

    # Runs the map spriteset's parts in the world's space, those of SCREEN_PARTS in the game's,
    # marks its characters' viewport as the world's and reads the wheel as it updates.
    #
    # @remarks Another script's alias of a method, such as the game's map zoom's of update, shows its
    #   first name in brackets and is no part of the world's.
    def self.hook_spriteset
      spriteset = ::Spriteset_Map
      names = (spriteset.instance_methods + spriteset.private_instance_methods).uniq.select do |name|
        name.to_s =~ /\A(create|update)_/ && spriteset.instance_method(name).inspect !~ /\(\w+\)>\z/ &&
          !SCREEN_PARTS.any? { |part| name.to_s.start_with?("#{part}_") }
      end
      names.each do |name|
        if SCREEN_PARTS.include?(name)
          Hooks.around(spriteset, name, TAG, nil, :lend => true) { |_spriteset, _args, original| Screen::Layer.in_space(false) { original.call } }
        else
          Hooks.around(spriteset, name, TAG, nil, :lend => true) { |_spriteset, _args, original| Screen::Layer.in_world { original.call } }
        end
      end
      Hooks.before(spriteset, :update, TAG) { Mod_Framework::MapZoom.frame(self) }
      Hooks.after(spriteset, :create_viewports, TAG) { @viewport1.mf_world! if @viewport1 }
      log("the map's spriteset makes and updates in the world's space but #{SCREEN_PARTS.join(', ')}: #{(names - SCREEN_PARTS).join(', ')}")
    end

    # Has the game's camera work with the world's view while zoomed: its size in tiles, the place
    # it keeps the player at, and a map smaller than the view in its middle.
    def self.hook_camera
      Hooks.around(::Game_Map, :screen_tile_x, TAG, nil, :lend => true, :gate => STEPS_GATE) { |_map, _args, original| zoomed_tiles(original, 0) }
      Hooks.around(::Game_Map, :screen_tile_y, TAG, nil, :lend => true, :gate => STEPS_GATE) { |_map, _args, original| zoomed_tiles(original, 1) }
      Hooks.around(::Game_Map, :set_display_pos, TAG, nil, :gate => STEPS_GATE) do |map, args, original|
        Screen::Layer.zoom == 1 ? original.call : MapZoom.display_at(map, args[0], args[1])
      end
      { :scroll_down => [1, 1], :scroll_up => [1, -1], :scroll_right => [0, 1], :scroll_left => [0, -1] }.each do |name, (axis, way)|
        Hooks.around(::Game_Map, name, TAG, nil, :lend => true, :gate => STEPS_GATE) do |map, args, original|
          looping = axis == 0 ? map.loop_horizontal? : map.loop_vertical?
          Screen::Layer.zoom == 1 || looping ? original.call : MapZoom.scroll(map, axis, args[0] * way)
        end
      end
      Hooks.around(::Game_Player, :center_x, TAG, nil, :lend => true, :gate => STEPS_GATE) do |_player, _args, original|
        Screen::Layer.zoom == 1 ? original.call : ($game_map.screen_tile_x - 1) / 2.0
      end
      Hooks.around(::Game_Player, :center_y, TAG, nil, :lend => true, :gate => STEPS_GATE) do |_player, _args, original|
        Screen::Layer.zoom == 1 ? original.call : ($game_map.screen_tile_y - 1) / 2.0
      end
    end

    # Hooks the game's own map zoom, which zooms a picture of the screen around the player.
    def self.hook_game_zoom
      return unless defined?(::ZoomMap)

      Hooks.around(::ZoomMap, :update, TAG, nil, :lend => true, :gate => STEPS_GATE) do |_zoom, _args, original|
        Screen::Layer.in_space(false) { MapZoom.screen_pixels { original.call } }
      end
    end

    # Keeps a save's view at 100% around the player and puts a loaded save back at 100%.
    def self.hook_saves
      manager = ::DataManager.singleton_class
      Hooks.around(manager, :save_game, TAG) { |_manager, _args, original| MapZoom.as_at_home { original.call } }
      if manager.method_defined?(:auto_save_game_without_rescue)
        Hooks.around(manager, :auto_save_game_without_rescue, TAG) { |_manager, _args, original| MapZoom.as_at_home { original.call } }
      end
      Hooks.after(manager, :load_game_without_rescue, TAG) { MapZoom.reset("a save was loaded") }
    end

    # Tells the view's width or height in tiles: the world's while zoomed.
    #
    # @param original [Hooks::Original] The game's own.
    # @param axis [Integer] 0 for the width, 1 for the height.
    # @return [Numeric] The tiles, a Float while zoomed.
    def self.zoomed_tiles(original, axis)
      zoom = Screen::Layer.zoom
      zoom == 1 ? original.call : view_tiles(zoom)[axis]
    end

    # Tells the world's view in tiles at a zoom, worked out once per zoom and screen size, since the
    # game asks for it many times a frame and every Float is an object.
    #
    # @param zoom [Numeric] The zoom.
    # @return [Array<Float>] Its width and height.
    def self.view_tiles(zoom)
      logical = Screen::Layer.logical
      kept = @view_tiles
      return kept if kept && kept[2] == zoom && kept[3] == logical[0] && kept[4] == logical[1]

      tile = Screen::Tilemap::TILE.to_f
      @view_tiles = [logical[0] / tile / zoom, logical[1] / tile / zoom, zoom, logical[0], logical[1]]
    end

    # Sets the view's top left while zoomed, a map smaller than the view in its middle.
    #
    # @param map [Game_Map] The map.
    # @param x [Numeric] The left in tiles.
    # @param y [Numeric] The top in tiles.
    def self.display_at(map, x, y)
      x = clamp(x, map.width, map.screen_tile_x) unless map.loop_horizontal?
      y = clamp(y, map.height, map.screen_tile_y) unless map.loop_vertical?
      map.instance_variable_set(:@display_x, map.loop_horizontal? ? (x + map.width) % map.width : x)
      map.instance_variable_set(:@display_y, map.loop_vertical? ? (y + map.height) % map.height : y)
      map.instance_variable_set(:@parallax_x, x)
      map.instance_variable_set(:@parallax_y, y)
    end

    # Scrolls the view of a map that does not loop that way while zoomed, kept on the map as
    # display_at keeps it.
    #
    # @param map [Game_Map] The map.
    # @param axis [Integer] 0 across, 1 down.
    # @param distance [Numeric] The tiles, negative left or up.
    def self.scroll(map, axis, distance)
      shown, parallax = axis == 0 ? [:@display_x, :@parallax_x] : [:@display_y, :@parallax_y]
      last = map.instance_variable_get(shown)
      size = axis == 0 ? map.width : map.height
      view = axis == 0 ? map.screen_tile_x : map.screen_tile_y
      now = clamp(last + distance, size, view)
      map.instance_variable_set(shown, now)
      map.instance_variable_set(parallax, map.instance_variable_get(parallax) + now - last)
    end

    # Tells whether an event lies near the view while zoomed, which its own moves wait for: zoomed
    # out as far beyond the world's view as beyond the game's at 100%, zoomed in as near as at 100%;
    # across a looping map's edge too.
    #
    # @param event [Game_Event] The event.
    # @param dx [Integer] The tiles from the view's middle across at 100%.
    # @param dy [Integer] The tiles from it down at 100%.
    # @return [Boolean] Whether it does.
    def self.near_view?(event, dx, dy)
      map = $game_map
      near = near_bounds(map, dx, dy)
      near_axis?(event.real_x, near[0], near[1], map.loop_horizontal? ? map.width : nil) &&
        near_axis?(event.real_y, near[2], near[3], map.loop_vertical? ? map.height : nil)
    end

    # Tells the tiles of the map an event near the view lies within, as whole numbers, worked out
    # once per camera place, zoom and distance, so every event only compares.
    #
    # @param map [Game_Map] The map.
    # @param dx [Integer] The tiles from the view's middle across at 100%.
    # @param dy [Integer] The tiles from it down at 100%.
    # @return [Array<Integer>] The least and the most x, then the least and the most y.
    def self.near_bounds(map, dx, dy)
      left = map.display_x
      top = map.display_y
      zoom = Screen::Layer.zoom
      kept = @near
      if kept && kept[4].equal?(left) && kept[5].equal?(top) && kept[6] == zoom && kept[7] == dx && kept[8] == dy
        return kept
      end

      tile = Screen::Tilemap::TILE
      half_x = map.screen_tile_x / 2.0
      half_y = map.screen_tile_y / 2.0
      reach_x = dx + [half_x - Screen::Layer.logical[0] / 2 / tile, 0].max
      reach_y = dy + [half_y - Screen::Layer.logical[1] / 2 / tile, 0].max
      @near = [(left + half_x - reach_x).floor, (left + half_x + reach_x).ceil, (top + half_y - reach_y).floor,
               (top + half_y + reach_y).ceil, left, top, zoom, dx, dy]
    end

    # Tells whether a place lies within bounds along an axis, or its copy a map's size before them on
    # a map that loops that way.
    #
    # @param place [Numeric] The place in tiles.
    # @param least [Integer] The least place near the view.
    # @param most [Integer] The most.
    # @param size [Integer, nil] The map's tiles along the axis where it loops, else nil.
    # @return [Boolean] Whether it does.
    def self.near_axis?(place, least, most, size)
      (place >= least && place <= most) || (size ? place >= least - size && place <= most - size : false)
    end

    # Tells whether the world is zoomed or zooms.
    #
    # @return [Boolean] Whether it is.
    def self.away?
      Screen::Layer.zoom != 1 || @to != 1
    end

    # Reads the wheel for the map scene's spriteset and moves the step on, each once a frame. Called
    # as a map's spriteset updates.
    #
    # @param spriteset [Spriteset_Map] The spriteset.
    def self.frame(spriteset)
      now = UI::Engine::Key.frame
      if @read != now && map_shown?(spriteset)
        @read = now
        read_wheel
      end
      return if @advanced == now || @left == 0

      @advanced = now
      advance
    end

    # Tells whether a spriteset is the map scene's own, which the wheel zooms.
    #
    # @param spriteset [Spriteset_Map] The spriteset.
    # @return [Boolean] Whether it is.
    def self.map_shown?(spriteset)
      scene = defined?(::SceneManager) ? ::SceneManager.scene : nil
      scene.is_a?(::Scene_Map) && scene.instance_variable_get(:@spriteset).equal?(spriteset)
    end

    # Takes the wheel's notches of the frame: each notch up a step in, each down a step out, unless
    # refused.
    def self.read_wheel
      engine = UI::Engine
      notches = engine::Mouse.wheel.to_i
      return if notches == 0

      why = allowed?(map_id) ? refusal(engine, engine::Mouse.position) : "a mod turned the zoom off on this map"
      return refuse(why) if why

      step = [[@step + notches, 0].max, STEPS.size - 1].min
      return refuse("the zoom is at its #{notches > 0 ? 'largest' : 'smallest'}, #{percent(STEPS[step])}") if step == @step

      go(step)
    rescue StandardError => error
      return if @failed

      @failed = true
      log("reading the wheel failed, so it zooms no more: #{Screen.failure(error)}")
    end

    # Tells why the wheel does not zoom the map now.
    #
    # @param engine [Module] The framework's Engine.
    # @param position [Array<Integer>, nil] The pointer in the game's pixels.
    # @return [String, nil] Why, nil when it zooms.
    def self.refusal(engine, position)
      return "the pointer is not on the map" unless position

      over = engine::Tree.over
      return "the pointer is over the framework's #{over.class.name}#{over.respond_to?(:id) && over.id ? " #{over.id}" : ''}" if over
      return "a window of the framework holds the buttons" if engine::Capture.on?
      return "the pointer is over a game window" if engine::MapClicks.game_window_at?(position)
      return "an event scrolls the map" if $game_map.scrolling?
      return "an event runs" if $game_map.interpreter.running?

      nil
    end

    # Logs a refusal of the wheel: the first of a kind at once, the ones after it summed.
    #
    # @param why [String] Why.
    def self.refuse(why)
      if @refused && @refused[0] == why
        @refused[1] += 1
        return
      end

      flush_refusals
      @refused = [why, 0]
      log("map #{map_id}: refused the wheel: #{why}")
    end

    # Logs how often the last refusal came again.
    def self.flush_refusals
      return unless @refused

      log("map #{map_id}: refused the wheel #{@refused[1]} more times: #{@refused[0]}") if @refused[1] > 0
      @refused = nil
    end

    # Starts a step to a zoom from the zoom now.
    #
    # @param step [Integer] An index of STEPS.
    def self.go(step)
      install_steps
      flush_refusals
      before = STEPS[@step]
      @anchor = anchor_now
      @step = step
      @from = Screen::Layer.zoom
      @to = STEPS[step]
      @left = FRAMES
      @drawn = [@drawn, @to].min
      switched = Screen::Tilemap.switch_all
      log("map #{map_id}: the wheel zoomed from #{percent(before)} to #{percent(@to)}" \
                     "#{@from == before ? '' : ", going on from #{percent(@from)}"}" \
                     "#{switched > 0 ? ", the map's tiles drawn by this mod's tilemap" : ''}")
    end

    # Moves the step on by a frame, eased in and out, the camera following; at its end the tiles
    # take the zoom, and the engine's tilemap comes back at 640x480 and 100%.
    def self.advance
      @left -= 1
      if @left > 0
        done = 1 - @left.to_f / FRAMES
        zoom = @from * (@to.to_f / @from) ** (done * done * (3 - 2 * done))
      else
        zoom = @to
        @drawn = @to
      end
      Screen::Layer.rezoom(zoom, @left == 0)
      place_camera
      return unless @left == 0

      remade = Screen::Layer.take_remade
      log("map #{map_id}: drew #{remade} pictures of the world's screen anew at the zoom's sizes") if remade > 0
      log("map #{map_id}: the engine's tilemap draws the map's tiles again at 100%") if Screen::Tilemap.switch_all > 0
      uninstall_steps
    end

    # Tells what the camera keeps in the middle as the zoom changes: the player while the camera sits
    # around the player, else the view's middle.
    #
    # @return [Symbol, Array<Float>] :player, or the middle's x and y in tiles.
    def self.anchor_now
      return :player if player_centred?

      [$game_map.display_x + $game_map.screen_tile_x / 2.0, $game_map.display_y + $game_map.screen_tile_y / 2.0]
    end

    # Tells whether the camera sits where the game puts it around the player, kept on the map.
    #
    # @return [Boolean] Whether it does.
    def self.player_centred?
      now = [$game_map.display_x, $game_map.display_y]
      centred = keeping_camera do
        $game_map.set_display_pos($game_player.real_x - $game_player.center_x, $game_player.real_y - $game_player.center_y)
        [$game_map.display_x, $game_map.display_y]
      end
      same_place?(now[0], centred[0], $game_map.width) && same_place?(now[1], centred[1], $game_map.height)
    end

    # Tells whether two places of the camera along an axis are the same, also across a loop's seam.
    #
    # @param first [Numeric] The one place in tiles.
    # @param second [Numeric] The other.
    # @param size [Integer] The map's tiles along the axis.
    # @return [Boolean] Whether they are.
    def self.same_place?(first, second, size)
      apart = (first - second).abs % size
      [apart, size - apart].min < 0.01
    end

    # Runs a block and puts the camera back where it was.
    #
    # @return [Object] What the block answers.
    def self.keeping_camera
      names = [:@display_x, :@display_y, :@parallax_x, :@parallax_y]
      kept = names.map { |name| $game_map.instance_variable_get(name) }
      yield
    ensure
      names.zip(kept) { |name, value| $game_map.instance_variable_set(name, value) }
    end

    # Takes what the camera keeps in the middle anew once the player moved on the map by a transfer,
    # which put the camera around the player. Called after Game_Player#perform_transfer.
    def self.transferred
      return if @left == 0 || !@anchor

      @anchor = anchor_now
      log("map #{map_id}: the player was moved during a zoom step; the step keeps #{@anchor == :player ? 'the player' : 'the view'} in the middle")
    end

    # Puts the camera for the zoom now around what it keeps in the middle, unless an event scrolls
    # the map.
    def self.place_camera
      return unless $game_map && $game_player && @anchor
      return if $game_map.scrolling?

      if @anchor == :player
        $game_map.set_display_pos($game_player.real_x - $game_player.center_x, $game_player.real_y - $game_player.center_y)
      else
        $game_map.set_display_pos(@anchor[0] - $game_map.screen_tile_x / 2.0, @anchor[1] - $game_map.screen_tile_y / 2.0)
      end
    end

    # Puts the zoom back to 100% at once, as at a map entry.
    #
    # @param why [String] What happened, for the log.
    def self.reset(why)
      flush_refusals
      zoom = Screen::Layer.zoom
      @step = HOME
      @left = 0
      return if zoom == 1 && @to == 1

      @from = @to = @drawn = 1
      @anchor = nil
      Screen::Layer.rezoom(1)
      Screen::Tilemap.switch_all
      uninstall_steps
      log("#{why}: the zoom went from #{percent(zoom)} back to 100%")
    end

    # Tells where the view's top or left lies along an axis of a map that does not loop: inside the
    # map, or for a map smaller than the view so the map lies in its middle.
    #
    # @param value [Numeric] The top or left asked for, in tiles.
    # @param size [Integer] The map's tiles along the axis.
    # @param view [Numeric] The view's tiles along it.
    # @return [Numeric] The top or left.
    def self.clamp(value, size, view)
      return (size - view) / 2.0 if view >= size

      [[value, size - view].min, 0].max
    end

    # Tells the map tile under a point of the screen at the zoom now.
    #
    # @param position [Array<Integer>, nil] The point in the game's pixels.
    # @return [Array<Integer>, nil] The tile's x and y, nil for no point.
    def self.tile_at(position)
      return nil unless position && $game_map

      side = Screen::Tilemap::TILE * Screen::Layer.zoom.to_f
      [$game_map.round_x(($game_map.display_x + position[0] / side).floor), $game_map.round_y(($game_map.display_y + position[1] / side).floor)]
    end

    # Tells whether the map shows zoomed now, which map clicks and places of the world follow.
    #
    # @return [Boolean] Whether it does.
    def self.zoomed?
      Screen::Layer.zoom != 1
    end

    # Runs a block in the world's space with a point of the screen turned into the world's pixels,
    # for a map click that looks for the character under the pointer.
    #
    # @param position [Array<Integer>, nil] The point in the game's pixels.
    # @yieldparam world [Array<Integer>, nil] The point in the world's pixels.
    # @return [Object] What the block answers.
    def self.in_world_at(position)
      zoom = Screen::Layer.zoom
      world = position && [(position[0] / zoom).floor, (position[1] / zoom).floor]
      Screen::Layer.in_world { yield world }
    end

    # Puts a place of the world on the screen at the zoom now, unless a spot worked out from it
    # puts it there whole, see spot_on_screen.
    #
    # @param place [Hash, nil] An anchor, :x, :y, :width and :height in the world's pixels.
    # @param target [Object] What the place is asked for.
    # @return [Hash, nil] The place on the screen.
    def self.anchor_on_screen(place, target)
      zoom = Screen::Layer.zoom
      return place unless zoom != 1 && place.is_a?(Hash) && !@raw && world_target?(target)

      place.merge(:x => (place[:x] * zoom).round, :y => (place[:y] * zoom).round, :width => (place[:width].to_i * zoom).round,
                  :height => (place[:height].to_i * zoom).round)
    end

    # Works a spot out of a place of the world, the anchors it reads left in the world's pixels, and
    # puts it on the screen at the zoom now.
    #
    # @param target [Object] What the spot is asked for.
    # @yieldreturn [Array<Integer>, nil] The spot in the world's pixels.
    # @return [Array<Integer>, nil] The spot on the screen.
    def self.spot_on_screen(target)
      zoom = Screen::Layer.zoom
      return yield if zoom == 1

      kept = @raw
      @raw = true
      spot = begin
        yield
      ensure
        @raw = kept
      end
      spot.is_a?(Array) && world_target?(target) ? [(spot[0] * zoom).round, (spot[1] * zoom).round] : spot
    end


    # Tells whether a place the framework asks for lies in the world: a character's, a tile's, or a
    # sprite's of the world.
    #
    # @param target [Object] What the place is asked for.
    # @return [Boolean] Whether it does.
    def self.world_target?(target)
      !(defined?(::Sprite) && target.is_a?(::Sprite)) || target.mf_world?
    end

    # Runs a block while the characters tell their place in the screen's pixels, for the game's
    # own map zoom, which zooms a picture of the screen around the player.
    #
    # @return [Object] What the block answers.
    def self.screen_pixels
      @screen_depth += 1
      yield
    ensure
      @screen_depth -= 1
    end

    # Tells whether the characters tell their place in the screen's pixels now.
    #
    # @return [Boolean] Whether they do.
    def self.screen_pixels?
      @screen_depth > 0
    end

    # Runs a save with the camera of 100% around the player, so a save keeps what a game without
    # the zoom keeps; the view stays as it is.
    #
    # @return [Object] What the block answers.
    def self.as_at_home
      return yield if Screen::Layer.zoom == 1 || !$game_map || !$game_player

      log("map #{map_id}: a save keeps the view of 100% around the player; the zoom stays at #{percent(Screen::Layer.zoom)}")
      keeping_camera do
        Screen::Layer.with_zoom(1) do
          $game_player.center($game_player.x, $game_player.y)
          yield
        end
      end
    end

    # Tells the map's id for the log.
    #
    # @return [Integer, nil] The id.
    def self.map_id
      $game_map ? $game_map.map_id : nil
    end

    # Writes a zoom as the log shows it.
    #
    # @param zoom [Numeric] The zoom.
    # @return [String] Such as "150%".
    def self.percent(zoom)
      "#{(zoom * 100).round}%"
    end

    Run.on_start("map zoom", :dll => true) do
      if Mod_Framework::Screen.usable?
        Mod_Framework::MapZoom.install
      else
        Mod_Framework::MapZoom.log("the wheel does not zoom the map: the drawing classes are the engine's own here, see the screen's lines")
      end
    end
  end
end
