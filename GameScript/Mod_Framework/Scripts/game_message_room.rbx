#----------------------------------------------------------------
#  game_message_room.rbx
#
#  Changelog:
#      Paulinchen  2026-12-21: Moved into the Mod Framework for every box docked along an edge
#      Paulinchen  2026-12-14: Told the game's message and its boxes the room in the places the Mod Framework gives the game's windows (UI.game_room)
#                            - Placed the name box by the message's left in a room that reaches past the game's screen, which Yanfly keeps it on
#                            - Lined the choice list, the number input and the key item choice up with the game's message, as the game's own screen does
#                            - Lined the gold window up with the message's right edge, as the game's own screen does
#      Paulinchen  2026-11-16: Drew a box moved over the game's message above the message
#                            - Kept the game's message and its boxes in the room the Bar leaves
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The room the game's message and the boxes with it keep to: beside the bands the boxes docked
  # along an edge of the screen claim (UI.free_rect), such as a bar the player moved to the left, so
  # they never cover such a box. Each is placed by the game's own rule with that room for the
  # screen; while no docked box shows the room is the screen, where these are the game's own places.
  # Only the game's placement calls this, so a message that shows never moves when a box moves.
  #
  # It must never interrupt the game, so every entry point rescues.
  module MessageRoom
    UI = Mod_Framework::UI

    # The game's message positions at the top and the bottom.
    TOP = 0
    BOTTOM = 2

    # The pixels the game leaves between the number input and the message.
    NUMBER_GAP = 8

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "message room"

    # Tells the room the game's message and its boxes keep to, in the places the game's windows take
    # (UI.game_room), the whole screen while no docked box claims a band; logs it once it changes
    # while they place.
    #
    # @param logged [Boolean] Whether a change is logged.
    # @return [Array<Integer>] [x, y, width, height].
    def self.room(logged = true)
      free = UI.free_rect
      screen = Screen::Layer.screen(true)
      whole = free == [0, 0, screen[0], screen[1]]
      rect = whole ? [0, 0, Graphics.width, Graphics.height] : UI.game_room(free)
      log("the game's message boxes keep to #{rect[0]},#{rect[1]} #{rect[2]}x#{rect[3]}") if logged && rect != @room && !(@room.nil? && whole)
      @room = rect if logged
      rect
    end

    # Places the game's message window in the room as the game places it on the screen: as wide as
    # the game makes it but no wider than the room and centered in it, at the room's top, middle or
    # bottom by the message's position; the gold window at the message's right edge, kept in the
    # room, at the room's top unless the message stands there.
    #
    # @param window [Window_Message] The message window.
    def self.place_message(window)
      free = room
      width = [window.respond_to?(:window_width) ? window.window_width : Graphics.width, free[2]].min
      if window.width != width
        window.width = width
        window.create_contents
      end
      center_message(window, free)
      position = $game_message ? $game_message.position.to_i : BOTTOM
      window.y = kept_in(free[1] + position * (free[3] - window.height) / 2, window.height, 0, Graphics.height)
      gold = window.instance_variable_get(:@gold_window)
      return unless gold

      gold.x = kept_in(along_x(:right, gold.width, window.x, window.width), gold.width, free[0], free[2])
      gold.y = window.y > free[1] ? free[1] : free[1] + free[3] - gold.height
      raise_over(gold, window)
    rescue => e
      log_once(:place_message, "placing the game's message in its room failed: #{Logging.failure(e)}")
    end

    # Centers the message window in the room, which Yanfly's message sets back to the screen's
    # middle before it places the name box.
    #
    # @param window [Window_Message] The message window.
    # @param free [Array<Integer>, nil] The room, see room; read again when nil.
    def self.center_message(window, free = nil)
      free ||= room(false)
      window.x = free[0] + (free[2] - window.width) / 2
    rescue => e
      log_once(:center_message, "centering the game's message in its room failed: #{Logging.failure(e)}")
    end

    # Moves the game's message onto the game's screen while Yanfly places its name box from the
    # message's left, since Yanfly keeps the box on that screen and the room the game's windows take
    # reaches past it, such as beside a box at the right; place_name_box moves both back.
    #
    # @param box [Window_NameMessage] The name box.
    def self.lend_screen(box)
      message = box.instance_variable_get(:@message_window)
      @name_shift = message ? kept_in(message.x, message.width, 0, Graphics.width) - message.x : 0
      message.x += @name_shift if message
    rescue => e
      @name_shift = 0
      log_once(:lend_screen, "moving the game's message onto the screen for its name box failed: #{Logging.failure(e)}")
    end

    # Places Yanfly's name box as the game does, from the message's left where the message stands in
    # the room (see lend_screen), but under a message at the top of the room, where the game reckons
    # with a message at the screen's top, and kept in the room.
    #
    # @param box [Window_NameMessage] The name box.
    def self.place_name_box(box)
      message = box.instance_variable_get(:@message_window)
      shift = @name_shift.to_i
      @name_shift = 0
      return unless message

      message.x -= shift
      free = room(false)
      box.y += message.y if $game_message && $game_message.position.to_i == TOP
      box.x = kept_in(box.x - shift, box.width, free[0], free[2])
    rescue => e
      log_once(:place_name_box, "placing the name box in its room failed: #{Logging.failure(e)}")
    end

    # Places a box the game puts beside its message, such as the choice list and the number input,
    # in the room: at the message's right edge or centered on it, as the game's own screen places it
    # beside its message as wide as the screen; above the message while the room holds more above it
    # than under it, else under it, with the game's own offsets; then kept in the room, covering the
    # message's edge rather than a docked box where the room holds no more, drawn over the message
    # there.
    #
    # @param box [Window] The box.
    # @param along [Symbol] :right for a box at the message's right edge, :center for one centered on it.
    # @param gap [Integer] The pixels the game leaves between the box and the message.
    def self.place_beside_message(box, along, gap)
      message = box.instance_variable_get(:@message_window)
      return unless message

      free = room
      dx = box.x - along_x(along, box.width, 0, Graphics.width)
      game_y = beside_y(box, message, gap, message.y >= Graphics.height / 2)
      dy = game_y < 0 ? 0 : box.y - game_y
      box.width = free[2] if along == :right && box.width > free[2]
      x = along_x(along, box.width, message.x, message.width)
      y = beside_y(box, message, gap, more_room_above?(message, free))
      box.x = kept_in(x + dx, box.width, free[0], free[2])
      box.y = kept_in(y + dy, box.height, free[1], free[3])
      raise_over(box, message)
    rescue => e
      log_once([:place_beside, box.class], "placing #{box.class} in the message's room failed: #{Logging.failure(e)}")
    end

    # Places the key item choice and the gift window from the message's left edge and as wide as the
    # message, as the game's own screen places it beside its message as wide as the screen, kept in the
    # room, which a message that showed before a docked box moved may leave; as wide as the room
    # without a message; at the room's top while it holds more above the message than under it, else
    # at its bottom.
    #
    # @param box [Window_KeyItem] The box.
    def self.place_key_item(box)
      message = box.instance_variable_get(:@message_window)
      free = room
      width = message ? [message.width, free[2]].min : free[2]
      box.width = width if box.width != width
      box.x = message ? kept_in(message.x, width, free[0], free[2]) : free[0]
      box.y = message && more_room_above?(message, free) ? free[1] : free[1] + free[3] - box.height
      raise_over(box, message) if message
    rescue => e
      log_once([:place_key_item, box.class], "placing #{box.class} in the message's room failed: #{Logging.failure(e)}")
    end

    # Lays the message's dim background under the message alone, which the game draws across the
    # whole screen, where it would lie over a box docked at a side.
    #
    # @param window [Window_Message] The message window.
    def self.place_back(window)
      sprite = window.instance_variable_get(:@back_sprite)
      return unless sprite && !sprite.disposed? && sprite.bitmap

      sprite.x = window.x
      sprite.src_rect.set(0, 0, [window.width, sprite.bitmap.width].min, sprite.bitmap.height)
    rescue => e
      log_once(:place_back, "laying the message's background in its room failed: #{Logging.failure(e)}")
    end

    # Tells the left of a box at the right edge of a span or centered on it.
    #
    # @param along [Symbol] :right or :center, see place_beside_message.
    # @param width [Integer] The box's width.
    # @param from [Integer] Where the span starts.
    # @param span [Integer] The span's length.
    # @return [Integer] The box's left.
    def self.along_x(along, width, from, span)
      along == :right ? from + span - width : from + (span - width) / 2
    end
    private_class_method :along_x

    # Tells the top of a box above or under the message.
    #
    # @param box [Window] The box.
    # @param message [Window_Message] The message window.
    # @param gap [Integer] The pixels between the box and the message.
    # @param above [Boolean] Whether the box stands above the message.
    # @return [Integer] The box's top.
    def self.beside_y(box, message, gap, above)
      above ? message.y - box.height - gap : message.y + message.height + gap
    end
    private_class_method :beside_y

    # Tells whether the room holds more above a message than under it, which puts the boxes beside it
    # above it. On the whole screen it says what the game's halves say for its three positions; in a
    # low room it keeps a bottom message's choices above it rather than under it over most of its text.
    #
    # @param message [Window_Message] The message window.
    # @param free [Array<Integer>] The room, see room.
    # @return [Boolean] Whether it does.
    def self.more_room_above?(message, free)
      message.y - free[1] > free[1] + free[3] - message.y - message.height
    end
    private_class_method :more_room_above?

    # Draws a box over the game's message while it covers part of it, as a box kept in a low room
    # does, and at the game's own z otherwise, which lies under the message's.
    #
    # @param box [Window] The box.
    # @param message [Window_Message] The message window.
    def self.raise_over(box, message)
      game_z = box.instance_variable_get(:@mf_game_z) || box.z
      box.instance_variable_set(:@mf_game_z, game_z)
      box.z = overlap?(box, message) ? [game_z, message.z + 1].max : game_z
    end
    private_class_method :raise_over

    # Tells whether two windows cover part of each other.
    #
    # @param one [Window] The one window.
    # @param other [Window] The other.
    # @return [Boolean] Whether they do.
    def self.overlap?(one, other)
      one.x < other.x + other.width && other.x < one.x + one.width && one.y < other.y + other.height && other.y < one.y + one.height
    end
    private_class_method :overlap?

    # Keeps a side of a box inside a span, at its start where the box is longer.
    #
    # @param start [Integer] Where the box starts.
    # @param length [Integer] The box's length.
    # @param from [Integer] Where the span starts.
    # @param span [Integer] The span's length.
    # @return [Integer] The start kept inside.
    def self.kept_in(start, length, from, span)
      [[start, from + span - length].min, from].max
    end
    private_class_method :kept_in

    # Follows the game's placement of its message and the boxes with it. Yanfly's message centers
    # itself on the screen again after its placement, before its name box reads where it stands.
    def self.install
      return unless defined?(::Window_Message)

      Hooks.after(::Window_Message, :update_placement, LOG_TAG) { Mod_Framework::MessageRoom.place_message(self) }
      Hooks.after(::Window_Message, :update_back_sprite, LOG_TAG) { Mod_Framework::MessageRoom.place_back(self) } if ::Window_Message.method_defined?(:update_back_sprite)
      Hooks.before(::Window_Message, :start_name_window, LOG_TAG) { Mod_Framework::MessageRoom.center_message(self) } if ::Window_Message.method_defined?(:start_name_window)
      if defined?(::Window_NameMessage)
        Hooks.before(::Window_NameMessage, :start, LOG_TAG) { |*_args| Mod_Framework::MessageRoom.lend_screen(self) }
        Hooks.after(::Window_NameMessage, :start, LOG_TAG) { |*_args| Mod_Framework::MessageRoom.place_name_box(self) }
      end
      Hooks.after(::Window_ChoiceList, :update_placement, LOG_TAG) { Mod_Framework::MessageRoom.place_beside_message(self, :right, 0) } if defined?(::Window_ChoiceList)
      Hooks.after(::Window_NumberInput, :update_placement, LOG_TAG) { Mod_Framework::MessageRoom.place_beside_message(self, :center, NUMBER_GAP) } if defined?(::Window_NumberInput)
      Hooks.after(::Window_KeyItem, :update_placement, LOG_TAG) { Mod_Framework::MessageRoom.place_key_item(self) } if defined?(::Window_KeyItem)
    end

    Run.on_start(LOG_TAG) { Mod_Framework::MessageRoom.install }
  end
end
