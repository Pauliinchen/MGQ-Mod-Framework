#----------------------------------------------------------------
#  game_frame.rbx
#
#  Changelog:
#      Paulinchen  2026-12-02: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # Leaves out the work of the game's map frame that changes nothing yet makes objects, since in the
  # game's Ruby every Float worked out is an object of its own and the garbage collection that frees
  # them stops the game. The map, its characters and its events do what they did without it.
  #
  # Its wraps install as the framework loads, before any mod, not at the game's run as the other
  # hooks do: each stands in for one layer of the game's own scripts, which a mod's wrap above it
  # must keep calling.
  module GameFrame
    # Who the hooks are registered by.
    TAG = "Mod Framework game frame"

    # The name under which VXAce_SP1 keeps the game's own position update of a character's sprite.
    PLACE = :vxace_sp1_update_position

    # The move types of an event that move it on its own: random, toward the player and custom.
    MOVING = 1..3

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "game frame"

    # Puts both fixes into the game where it has what they fix.
    def self.install
      sprite_places
      event_moves
    end

    # Has a character's sprite work out where its animation moves only while an animation runs.
    #
    # VXAce_SP1 works out the character's place on the screen on every update to move the sprite's
    # animation along, and the game's own update works it out again; without an animation the move
    # does nothing, so the update runs the game's own alone.
    def self.sprite_places
      unless defined?(::Sprite_Character) && ::Sprite_Character.method_defined?(PLACE)
        return log("the game has no #{PLACE}, so a character's sprite places itself as the game does")
      end

      Hooks.around(::Sprite_Character, :update_position, TAG, nil, :lend => true) do |sprite, _args, original|
        sprite.animation? ? original.call : sprite.__send__(PLACE)
      end
      log("a character's sprite works out its animation's move only while an animation runs")
    end

    # Has an event check its move type and wait before the game asks whether it is near the screen.
    #
    # The game asks every event standing still on every frame, at four Floats, though only an event
    # that moves on its own and waited long enough moves; both are its own conditions after that one.
    def self.event_moves
      unless defined?(::Game_Event) && ::Game_Event.method_defined?(:update_self_movement)
        return log("the game has no Game_Event#update_self_movement, so events move as the game has them")
      end

      Hooks.around(::Game_Event, :update_self_movement, TAG, nil, :lend => true) do |event, _args, original|
        original.call if Mod_Framework::GameFrame.moves?(event)
      end
      log("an event asks whether it is near the screen only once it may move on its own")
    end

    # Tells whether an event may move on its own now, by the game's conditions but the screen's: it
    # moves on its own and waited past its threshold.
    #
    # @param event [Game_Event] The event.
    # @return [Boolean] Whether it may.
    def self.moves?(event)
      MOVING === event.instance_variable_get(:@move_type) && event.instance_variable_get(:@stop_count) > event.stop_count_threshold
    end

    install
  end
end
