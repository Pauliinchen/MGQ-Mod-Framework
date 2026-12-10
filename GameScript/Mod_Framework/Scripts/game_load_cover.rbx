#----------------------------------------------------------------
#  game_load_cover.rbx
#
#  Changelog:
#      Paulinchen  2026-12-10: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # Keeps the screen black after a save's load while the event the load starts on the map runs, so
  # its work lands behind the black screen instead of in the first frames the player sees.
  #
  # The game runs such an event in the frames after the map faded in: Paradox's Transfer Process
  # changes classes, skills and gear of the whole party on every load. Held here, those frames run
  # as the game's own map frames at brightness 0, without the scene changes the map would make in
  # them, and one black frame draws after them, so what the first drawn map frame builds, such as a
  # mod's first frame on the graphics card, builds there too; then the map fades in as before.
  module LoadCover
    # Who the hooks are registered by.
    TAG = "Mod Framework load cover"

    # The gate of the wrap that holds back the map's scene changes while the screen is held black.
    GATE = "Mod Framework load cover"

    # The most map frames the screen stays black for, half a second at 60 frames a second.
    #
    # @remarks An event that waits longer, such as for a timed wait, goes on after the fade.
    MOST_FRAMES = 30

    @loaded = false

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "load cover"

    # Follows a save's load and the map's fade-in after it, and holds back the map's scene changes
    # behind the gate.
    #
    # @remarks The map's start is followed on Scene_Map's own perform_transition: a hook on the
    #   post_start it inherits would copy Scene_Base's method as it is now, so a mod's later wrap of
    #   Scene_Base#post_start would never run for the map.
    def self.install
      unless defined?(::Scene_Load) && ::Scene_Load.method_defined?(:on_load_success) && defined?(::Scene_Map) &&
             ::Scene_Map.method_defined?(:fadein) && ::Scene_Map.method_defined?(:scene_change_ok?) &&
             ::Scene_Map.instance_method(:perform_transition).owner == ::Scene_Map
        return log("the game has no Scene_Load#on_load_success, Scene_Map#fadein, #scene_change_ok? or #perform_transition of its own, so the map fades in at once after a load")
      end

      Hooks.after(::Scene_Load, :on_load_success, TAG) { Mod_Framework::LoadCover.loaded = true }
      Hooks.before(::Scene_Map, :fadein, TAG) { |_duration| Mod_Framework::LoadCover.hold(self) }
      Hooks.after(::Scene_Map, :perform_transition, TAG) { Mod_Framework::LoadCover.loaded = false }
      Hooks.around(::Scene_Map, :scene_change_ok?, TAG, nil, :gate => GATE) { |_scene, _args, _original| false }
      Hooks.gate(GATE, false)
    end

    class << self
      # @return [Boolean] Whether a save's load happened whose map has not shown yet: the fade-in of
      #   that map's transition holds the black screen.
      attr_accessor :loaded
    end

    # Runs the map's frames at brightness 0 as the map fades in after a load, while an event the
    # load started runs and needs nothing the player must see; logs what it held.
    #
    # @remarks The game's transition before the fade-in put the brightness back to 255, though no
    #   frame showed it; the held frames draw at 0, as the fade's first would draw at nearly 0. The
    #   engine skips drawing the frames it fell behind on, so the timing starts anew before the
    #   black frame, which then draws, and before the fade-in, whose frames all draw.
    # @param scene [Scene_Map] The map scene that fades in.
    def self.hold(scene)
      return unless @loaded

      @loaded = false
      Graphics.brightness = 0
      started = Time.now
      frames = 0
      event = nil
      Hooks.gate(GATE, true)
      begin
        loop do
          scene.update
          frames += 1
          event ||= running_event
          break if frames >= MOST_FRAMES || stop_reason(scene)
        end
      ensure
        Hooks.gate(GATE, false)
      end
      draw_black
      log("held the black screen #{frames} #{frames == 1 ? 'frame' : 'frames'} (#{((Time.now - started) * 1000).round} ms) after the load on map #{$game_map.map_id}" \
          "#{event ? " while #{event} ran" : ''}; #{stop_reason(scene) || "#{MOST_FRAMES} frames reached"}")
    end

    # Draws one frame of the black screen on time and starts the timing anew after it, so the fade-in
    # that follows draws every frame.
    def self.draw_black
      Graphics.frame_reset
      Graphics.update
      Graphics.frame_reset
    end

    # Tells why the black screen no longer holds, nil while it holds.
    #
    # @param scene [Scene_Map] The map scene.
    # @return [String, nil] Why: the map's event ended, shows a message or moves the player, or the
    #   scene changed.
    def self.stop_reason(scene)
      return "the scene changed" unless SceneManager.scene.equal?(scene)
      return "the map's event shows a message" if $game_message.busy?
      return "the map's event moves the player to another place" if $game_player.transfer?

      $game_map.interpreter.running? ? nil : "no event of the map runs"
    end

    # Names the event the map's interpreter runs, for the log.
    #
    # @return [String, nil] Such as "common event 114", nil while none runs.
    def self.running_event
      interpreter = $game_map.interpreter
      return nil unless interpreter.running?

      id = UI::Game.common_event_of(interpreter.instance_variable_get(:@list))
      return "common event #{id}" if id

      interpreter.event_id > 0 ? "map event #{interpreter.event_id}" : "an event"
    end

    Run.on_start(LOG_TAG) { Mod_Framework::LoadCover.install }
    Run.on_reset(LOG_TAG) { Mod_Framework::LoadCover.loaded = false }
  end
end
