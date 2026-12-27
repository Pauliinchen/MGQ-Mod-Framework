#----------------------------------------------------------------
#  additions_bar.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Let a mod's button of an addition's id take that button's place, its keybind resting until the mod's button goes
#                            - Took an addition's button off the Bar and let its keybind rest while its own window says so, as while its row is off
#      Paulinchen  2026-12-24: Lit a window button's plate as an even square around its icon's box, over the box's shadow
#                            - Kept the buttons held back during an event or a message while a window of the Bar is open, such as the Message log opened by Up
#                            - Named a new button's keybind in the log by its action, so a button added while the scripts load reads no key before the DLL starts
#                            - Claimed the keybinds of the quickslots too while its row is on, so a slot closes an open window of the Bar and uses its item
#      Paulinchen  2026-12-21: Moved into the Mod Framework's UI Additions, shown while its Bar row is on, with the window buttons and the party source mods give it
#                            - Gave the keybinds of its buttons back while its row is off, so each window's own opener opens it, and told and closed such a window as one the Bar opened
#                            - Left the room of the game's message to the framework's message room
#                            - Lit every window button's plate around its icon's box alone, the box in its middle, the badge's room after the plate
#                            - Pressed a button by a click on its badge's room too
#                            - Showed the key of each window button's keybind at its box's bottom right, as the slots show theirs
#                            - Drew its groups with the measures C#'s shapes count them with and dimmed its buttons for the reasons C# gives the slots
#                            - Took a window of a button open however it opened as the open one for a press, and forgot it after F12
#                            - Counted a cell only for each button that shows, so the Bar narrows while a button hides
#                            - Made no object in a frame where nothing it follows changed
#                            - Set the slots the gap C#'s shapes count in pixels, at any spacing unit of the look
#      Paulinchen  2026-12-20: Claimed the keybind of each button while it is on the Bar, so the window's own opener leaves its presses to the Bar
#      Paulinchen  2026-12-15: Asked where the Bar lies through its handle, which finds no calling mod at every look
#      Paulinchen  2026-12-14: Asked the Bar's shapes in the Mod Framework's UI pixels, where UI.place tells the Bar, with the least message at the framework's scale under New Look
#      Paulinchen  2026-11-18: Colored each window icon's box in the Bar's own background, lightened
#                            - Set each window button's icon in its own small box with a slight shadow
#      Paulinchen  2026-11-16: Let the player move the Bar to any edge and reshape it by Alt and drag into shapes that hold all its boxes
#      Paulinchen  2026-11-15: Drew the Bar as one framed strip in the middle, its window buttons small icons
#                            - Held the party frames after the buttons
#                            - Held the ten quickslots before the buttons and read their keybinds
#                            - Dropped the key steps between the Bar's windows, as the Bar is mouse only
#                            - Switched from an open Bar window to another by one click on its button
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module Additions
    # The Bar: a framed box against an edge of the map, by default a strip in the middle of the
    # bottom as wide as its boxes, with the ten quickslots (additions_quickslots.rbx), a small icon in a box per
    # window a mod puts on it (Bar.button), and the party frames (additions_party_frames.rbx), the
    # three groups divided by thin lines. It shows while UI Additions and its Bar row are on. The
    # player moves it along and between the edges and reshapes it with Alt and drag; the drag snaps
    # to the shapes C#'s BarShapes offers on each edge, in which every box fits, and the Bar claims
    # the band along its whole edge, which the game's message keeps out of (MessageRoom). A click or
    # a button's keybind opens its window, closes it when it is open, and switches from the open one;
    # one window is open at a time. A window class tells when its button is on the Bar by its own
    # on_bar? and when the button carries the badge by its badge?; without them the button is always
    # there and has no badge. An addition's button rests, off the Bar with its keybind, while its
    # own row is off and while a mod's button stands in for it (stands_in?).
    #
    # It must never interrupt the game, so every entry point rescues. What it asks every frame makes
    # no object while nothing it follows changes: it keeps what it worked out until then and walks
    # lists by index, since find and any? make an object per call in the game's Ruby.
    module Bar
      # The Bar's id and the ids of its box and its groups.
      ID = :bar
      BOX_ID = :bar_box
      SLOTS_ID = :bar_slots
      BUTTONS_ID = :bar_buttons
      PARTY_ID = :bar_party

      # The Bar's name while the player arranges the boxes.
      PLACE_NAME = "Bar"

      # The edges the player may move the Bar to.
      EDGES = [:top, :bottom, :left, :right]

      # The topic that lists the Bar's shapes, see BarTopics.Shapes in C#.
      SHAPES_TOPIC = "ui.bar.shapes"

      # The least width the game's message needs: its face indent, about 20 characters and its padding.
      LEAST_MESSAGE_WIDTH = 376

      # The game's message rows while no add-on sets others, and the height of a window line and its
      # padding, which fitting_height counts with.
      MESSAGE_ROWS = 4
      WINDOW_LINE = 24
      WINDOW_PADDING = 12

      # A button's cell: its plate, a square that lights around the box, and with the badge's room after
      # the plate.
      ICON_WIDTH = 22
      BADGE_WIDTH = 29

      # The side of a button's icon.
      ICON_SIZE = 16

      # The side of the box a button's icon sits in, and how far its shadow falls right and down.
      BOX = 20
      SHADOW = 1

      # The room the plate keeps around the box, which the box's shadow falls into.
      BOX_EDGE = (ICON_WIDTH - BOX) / 2

      # The box's shadow: black, partly see-through.
      SHADOW_COLOR = [0, 0, 0, 110]

      # How far the box lightens the Bar's background toward white.
      BOX_LIFT = 0.08

      # The room above and below the line in a gap between the groups side by side.
      DIVIDER_INSET = 3

      # The topic that tells why the Bar holds back its slots and buttons, see QuickslotTopics.Gate in C#.
      GATE_TOPIC = "quickslots.gate"

      # Why a press of a button that is not shown now is refused.
      NOT_ON_BAR = "not on the Bar now"

      # Why an addition's button rests while no mod's button takes its place, for the log.
      NOT_WANTED = "its window is not there now"

      # The tooltip of a window without a button on the Bar, and the key's name of a keybind
      # without a key.
      NO_TOOLTIP = "".freeze
      NO_KEY = "".freeze

      # Who holds the keybinds of the buttons and follows the screen's changes, for the logs.
      HOLDER = "the Bar of UI Additions"

      # Why a Bar window closed, by the framework's reason, for the log.
      CLOSE_REASONS = { :cancel => "cancel", :outside => "a click outside it", :hotkey => "its keybind", :scene => "the map was left",
                        :button => "its close button", :script => "closed from outside" }

      # A button a mod puts on the Bar.
      #
      # @!attribute id [Symbol] Its id, which the mod gives.
      # @!attribute name [String] Its name, such as "Quests".
      # @!attribute icon_index [Integer] Its icon: an IconSet index.
      # @!attribute window [Class] The component class of the window it opens, which tells it apart.
      # @!attribute keybind [Symbol, nil] The keybind's action in Hotkeys that presses it.
      # @!attribute mod [String] The mod that put it on the Bar, for the log; UI Additions for an addition.
      # @!attribute addition [Boolean] Whether it is an addition's.
      # @!attribute stand_ins [Array<Entry>] The mods' buttons that take its place while they show.
      # @!attribute resting [Boolean] Whether it rested as the map last looked, see rests?.
      Entry = Struct.new(:id, :name, :icon_index, :window, :keybind, :mod, :addition, :stand_ins, :resting)

      # A button on the Bar as it shows.
      #
      # @!attribute window [Class] The component class of the window it opens.
      # @!attribute name [String] Its name.
      # @!attribute hotkey [Symbol, nil] The keybind's action that presses it.
      # @!attribute component [BarButton] The component that draws it, which tells where it lies.
      Button = Struct.new(:window, :name, :hotkey, :component)

      # The buttons mods put on the Bar, in the order they came.
      @entries = []

      # The widths of the cells of the window buttons that show, see icon_cells.
      @icon_cells = [ICON_WIDTH].freeze

      # Counts every change of the buttons mods put on the Bar and of the cells of those that show.
      @serial = 0

      # Counts every change of the screen's size or the UI Size, which the Bar's shapes follow.
      @screen_serial = 0

      # The tooltip of each window's button as written last, by its class: [the button, the key's
      # name, why it is dimmed, the tooltip].
      @tips = {}

      # Why the buttons are held back as C# answered last, and the gates it answered for: whether
      # the player stands free on the map, anything types and a wheel or a dialog holds the game's
      # buttons; @gates_asked is nil before the first answer.
      @refusal = nil
      @gates_asked = nil
      @map_free = nil
      @typing = nil
      @busy = nil

      # Why the buttons show dimmed in the frame of @dimmed_at, see dimmed.
      @dimmed = nil
      @dimmed_at = nil

      # The box color worked out last and the Theme.serial it was worked out at.
      @box_color = nil
      @box_look = nil

      # The shapes C# answered last and what they were asked for: the icon cells, the message rows,
      # New Look, the screen's serial and the UI's shares; @shapes_asked is nil before the first ask.
      @shapes = nil
      @shapes_asked = nil
      @asked_icons = nil
      @asked_rows = nil
      @asked_look = nil
      @asked_screen = nil
      @asked_game_share = nil
      @asked_share = nil

      # The buttons on the Bar as they show, in the order they stand.
      @buttons = []

      # Whether the Bar holds the keybinds of its buttons and the quickslots, as its row said last.
      @holds = nil

      # The open window: [its class, its handle]; nil while none is open.
      @open = nil

      # Why each window is being closed from here, by its class, for the log of its close.
      @closing = {}

      # The id of each window opened from here, by its class, for the log of its close.
      @ids = {}

      # The block that hands the party frames their places, nil for the own party.
      @party_source = nil

      extend Logging

      # What starts this script's lines in the log.
      LOG_TAG = "bar"

      # Puts a button on the Bar that opens a window of the calling mod, after those there; a second
      # call for the same window takes the first one's place. The window class may answer on_bar?
      # (whether its button shows now) and badge? (whether it carries the badge dot). A mod that
      # brings its own window in place of an addition's gives its button the addition's id, alone or
      # after its own prefix, see stands_in?.
      #
      # @param id [Symbol] The button's id.
      # @param name [String] Its name, the first line of its tooltip, such as "Quests".
      # @param icon_index [Integer] Its icon: an IconSet index.
      # @param window_class [Class] The component class of the window it opens with UI.open.
      # @param keybind [Symbol, nil] The action of the mod's keybind (Hotkeys.define) that presses it
      #   while it is on the Bar; its window's own opener opens the window while the Bar is off.
      # @return [Boolean] Whether it was put there.
      def self.button(id, name, icon_index, window_class, keybind = nil)
        trace = caller
        addition = trace.first.to_s =~ Logging::OWN_FILES ? true : false
        mod = addition ? NAME : UI::Engine::Errors.mod(trace)
        unless id.is_a?(Symbol) && window_class.is_a?(Class)
          log("a button of #{mod} refused: it takes a Symbol id and a window class, not #{id.inspect} and #{window_class.inspect}")
          return false
        end

        @entries.reject! { |each| each.window == window_class }
        @entries << Entry.new(id, name.to_s, icon_index.to_i, window_class, keybind, mod, addition, [], false)
        @entries.each { |entry| entry.stand_ins = entry.addition ? @entries.select { |other| !other.addition && stands_in?(other.id, entry.id) } : [] }
        @serial += 1
        log("button #{name} added by #{mod}, keybind #{keybind || 'none'}")
        true
      end

      # Tells whether a mod's button takes the place of an addition's while it shows: by its id alone,
      # which is the addition's or ends with it after a prefix and "_", such as
      # :my_mod_quests_button for :quests_button.
      #
      # @param id [Symbol] The id of the mod's button.
      # @param addition [Symbol] The id of the addition's button.
      # @return [Boolean] Whether it does.
      def self.stands_in?(id, addition)
        id == addition || id.to_s.end_with?("_#{addition}")
      end

      # Tells whether a window's button rests now, off the Bar with its keybind: an addition's while
      # its window's on_bar? says no, as with its row off, or while a mod's button in its place shows.
      #
      # @param window [Class] The window's component class.
      # @return [Boolean] Whether it does.
      def self.rests?(window)
        index = 0
        index += 1 while index < @entries.size && @entries[index].window != window
        return false unless index < @entries.size && @entries[index].addition

        !wanted?(window) || taken?(@entries[index])
      end

      # Tells whether a mod's button in the place of an addition's shows now.
      #
      # @param entry [Entry] The addition's button.
      # @return [Boolean] Whether one does.
      def self.taken?(entry)
        index = 0
        index += 1 while index < entry.stand_ins.size && !wanted?(entry.stand_ins[index].window)
        index < entry.stand_ins.size
      end
      private_class_method :taken?

      # Tells the id a button's part takes: its own, but none for a mod's of an addition's very id
      # while the addition's shows, so one part at a time has the id UI.patch finds it by.
      #
      # @param entry [Entry] The button.
      # @return [Symbol, nil] The id.
      def self.part_id(entry)
        entry.addition || @entries.none? { |other| other.addition && other.id == entry.id && !rests?(other.window) } ? entry.id : nil
      end

      # Lists the buttons mods put on the Bar.
      #
      # @return [Array<Entry>] The buttons, in the order they came.
      def self.entries
        @entries.dup
      end

      # Hands the party frames their places from now on, such as the frontline of a party of
      # players; a later call takes an earlier one's place.
      #
      # @yield Answers the places on each read (every 15 frames), in battle order, nil while it has
      #   none, which shows the own party: each a Hash of :key (which place it is), :player (the
      #   player's name, nil for none), :color (that name's color in the tooltip), :name (the
      #   character's name, nil for a place without a character), :face ([face file, index]),
      #   :level, :hp and :mp (in percent), :away (whether the player is away) and :own_lead (whether
      #   it is the player's own lead character).
      def self.party_source(&block)
        @party_source = block
        log("party source from #{UI::Engine::Errors.mod(caller)}")
      end

      # Reads the places the party source hands, see party_source.
      #
      # @return [Array<Hash>, nil] The places, nil without a source or while it has none.
      def self.party_places
        return nil unless @party_source

        places = @party_source.call
        return nil unless places.is_a?(Array)

        index = 0
        index += 1 while index < places.size && places[index].is_a?(Hash)
        index == places.size ? places : places.select { |place| place.is_a?(Hash) }
      rescue => e
        log_once([:party_source, e.class], "the party source failed, so the own party shows: #{Logging.failure(e)}")
        nil
      end

      # Names the key bound to a keybind, as a button or a slot shows it on itself and in its tooltip.
      #
      # @param action [Symbol, nil] The keybind's action, nil for none.
      # @return [String] The key's name, such as "O"; empty while no key is bound.
      def self.key_of(action)
        key = action ? Hotkeys.label(action).to_s : NO_KEY
        key == Options::Keys::NONE ? NO_KEY : key
      end

      # Takes a button onto the Bar as it mounts, after those there, with the presses of its keybind.
      #
      # @param button [Button] The button.
      def self.join(button)
        @buttons.reject! { |each| each.window == button.window }
        @buttons << button
        hold_keybind(button.window, button.hotkey)
      end

      # Takes a button off the Bar as it unmounts and gives the presses of its keybind back.
      #
      # @param window [Class] The window of its button.
      def self.leave(window)
        gone = @buttons.find { |each| each.window == window }
        @buttons.delete(gone)
        hold_keybind(window, gone.hotkey) if gone
      end

      # Holds a button's keybind while the button is on the Bar and the Bar's row is on, where the Bar
      # reads it, and while the button rests, where nobody does; else gives it back.
      #
      # @param window [Class] The window of the button.
      # @param action [Symbol, nil] The keybind's action, nil for none.
      def self.hold_keybind(window, action)
        return unless action

        (Additions.bar? && button_of(window)) || rests?(window) ? Hotkeys.claim(action, HOLDER) : Hotkeys.release(action, HOLDER)
      end
      private_class_method :hold_keybind

      # Holds the keybinds of the buttons and the quickslots while the Bar's row is on and gives them
      # back while it is off, so each window's own opener opens it then; logs each change.
      #
      # @param holds [Boolean] Whether the Bar shows by its row.
      def self.hold_keybinds(holds)
        note_resting
        return if holds == @holds

        @holds = holds
        @buttons.each { |button| hold_keybind(button.window, button.hotkey) }
        Quickslots::HOTKEYS.each { |action| holds ? Hotkeys.claim(action, HOLDER) : Hotkeys.release(action, HOLDER) }
        log(holds ? "on by its row, keybinds held" : "off by its row, keybinds given back")
      end
      private_class_method :hold_keybinds

      # Follows each addition's button going to rest and coming back, its keybind with it, also while
      # the Bar's row is off; logs each change.
      def self.note_resting
        index = 0
        while index < @entries.size
          entry = @entries[index]
          index += 1
          resting = rests?(entry.window)
          next if resting == entry.resting

          entry.resting = resting
          @serial += 1
          hold_keybind(entry.window, entry.keybind)
          log(resting ? "#{entry.id} and its keybind rest: #{resting_reason(entry)}" : "#{entry.id} is back")
        end
      end
      private_class_method :note_resting

      # Tells why an addition's button rests, for the log.
      #
      # @param entry [Entry] The button.
      # @return [String] Why.
      def self.resting_reason(entry)
        return NOT_WANTED unless taken?(entry)

        "in its place #{entry.stand_ins.select { |each| wanted?(each.window) }.map { |each| "#{each.id} of #{each.mod}" }.join(', ')}"
      end
      private_class_method :resting_reason

      # Tells the id of the window of a Bar button open now, such as for a box that hides under it.
      #
      # @return [Symbol, nil] The window's id, nil while none is open.
      def self.open_id
        return @open[1].id if @open

        top = opened_by_keybind
        top ? top.id : nil
      end

      # Tells which window of a Bar button is open now, whether the Bar or, while the Bar is off,
      # the window's own keybind opened it.
      #
      # @return [Class, nil] Its component class, nil while none is open.
      def self.open_window
        return @open[0] if @open

        top = opened_by_keybind
        top ? top.mount.component.class : nil
      end

      # Finds the window of a Bar button its own keybind opened while the Bar was off.
      #
      # @return [UI::Engine::Layer::Top, nil] Its top, nil for none.
      def self.opened_by_keybind
        return nil if @entries.empty?

        tops = UI::Engine::Layer.tops
        index = 0
        while index < tops.size
          top = tops[index]
          return top if top.kind == :open && !top.closed && entry_window?(top.mount.component)

          index += 1
        end
        nil
      end
      private_class_method :opened_by_keybind

      # Tells whether a component is the window of a button a mod put on the Bar.
      #
      # @param component [UI::Component] The component.
      # @return [Boolean] Whether it is.
      def self.entry_window?(component)
        index = 0
        while index < @entries.size
          return true if component.instance_of?(@entries[index].window)

          index += 1
        end
        false
      end
      private_class_method :entry_window?

      # Finds the button of a window on the Bar.
      #
      # @param window [Class] The window's component class.
      # @return [Button, nil] The button, nil while none shows for it.
      def self.button_of(window)
        index = 0
        while index < @buttons.size
          return @buttons[index] if @buttons[index].window == window

          index += 1
        end
        nil
      end
      private_class_method :button_of

      # Tells why the buttons are dimmed now: an event or a message runs, anything types, or a wheel
      # or a dialog holds the game's buttons (see busy?).
      #
      # @return [String, nil] Why, nil while the buttons may be pressed.
      def self.refusal
        map_free = UI::Game.map_free?
        typing = UI.typing?
        busy = busy?
        return @refusal if @gates_asked && map_free == @map_free && typing == @typing && busy == @busy

        @refusal = Mod_Framework.bridge.call(GATE_TOPIC, "map_free" => map_free, "typing" => typing, "busy" => busy, "menu_locked" => false)
        @gates_asked = true
        @map_free = map_free
        @typing = typing
        @busy = busy
        @refusal
      rescue => e
        log_once(:refusal, "asking why the buttons are held back failed: #{Logging.failure(e)}")
        nil
      end

      # Tells whether a wheel or a dialog holds the game's buttons, which holds back the Bar's buttons
      # and slots, but not an open window of the Bar or a quickslot's list, since a press switches
      # from it.
      #
      # @return [Boolean] Whether one does.
      def self.busy?
        UI.busy? && !open_window && !Quickslots.list_open?
      end

      # Tells why the buttons show dimmed in this frame: refusal as the frame's first look found it.
      #
      # @remarks A press asks refusal itself, since an event may start later in the frame.
      # @return [String, nil] Why, nil while they show undimmed.
      def self.dimmed
        frame = UI::Engine::Key.frame
        return @dimmed if frame == @dimmed_at

        @dimmed_at = frame
        @dimmed = refusal
      end

      # Tells how a window's button shows, as one number its view follows: whether its window is
      # open, whether it is dimmed, on the Bar and carries the badge.
      #
      # @param window [Class] The window's component class.
      # @return [Integer] Each of the four a bit, in that order from the lowest.
      def self.button_look(window)
        (open_window == window ? 1 : 0) | (dimmed ? 2 : 0) | (on_bar?(window) ? 4 : 0) | (badge?(window) ? 8 : 0)
      end

      # Tells whether a window's button is on the Bar now: unless it rests or its window class says no.
      #
      # @param window [Class] The window's component class.
      # @return [Boolean] Whether it is.
      def self.on_bar?(window)
        wanted?(window) && !rests?(window)
      end

      # Tells whether a window class wants its button on the Bar now: always, unless its on_bar? says
      # no.
      #
      # @param window [Class] The window's component class.
      # @return [Boolean] Whether it does.
      def self.wanted?(window)
        window.respond_to?(:on_bar?) ? (window.on_bar? ? true : false) : true
      rescue => e
        log_once([:on_bar, window], "whether #{window} is on the Bar failed: #{Logging.failure(e)}")
        false
      end
      private_class_method :wanted?

      # Tells whether a window's button carries the badge now, as the window class's badge? answers,
      # never while the window is open.
      #
      # @param window [Class] The window's component class.
      # @return [Boolean] Whether it does.
      def self.badge?(window)
        open_window != window && window.respond_to?(:badge?) && window.badge? ? true : false
      rescue => e
        log_once([:badge, window], "whether #{window} carries the badge failed: #{Logging.failure(e)}")
        false
      end

      # Names a button with the key of its keybind, as its tooltip's first line and the log name it.
      #
      # @param button [Button] The button.
      # @return [String] Such as "Quests (L)", the name alone while no key is bound.
      def self.label(button)
        key = key_of(button.hotkey)
        key.empty? ? button.name : "#{button.name} (#{key})"
      end

      # Writes a button's tooltip: its name and key, and why it is dimmed on a second line.
      #
      # @param window [Class] The window of its button.
      # @return [String] The tooltip.
      def self.tooltip(window)
        button = button_of(window)
        return NO_TOOLTIP unless button

        key = key_of(button.hotkey)
        reason = refusal
        tip = @tips[window]
        return tip[3] if tip && tip[0].equal?(button) && tip[1] == key && tip[2] == reason

        written = (reason ? "#{label(button)}\n#{reason}" : label(button).dup).freeze
        @tips[window] = [button, key, reason, written]
        written
      end

      # Takes a press of a button, by a click, its keybind or a mod's call (Bar.press): refused, it
      # buzzes and is logged; on the open window's button it closes that window; else it closes the
      # open window and opens its own.
      #
      # @param window [Class] The window of the button pressed.
      # @param via [String] How, for the log: "click", "keybind" or a mod's words, such as "the action wheel".
      def self.press(window, via)
        button = button_of(window)
        return refuse(button, window, via, NOT_ON_BAR) unless button && on_bar?(window)
        return close("#{label(button)} by #{via}") if open_window == window

        reason = refusal
        return refuse(button, window, via, reason) if reason

        was = open_id
        close("switching to #{button.name}") if was
        Quickslots.close_list("switching to #{button.name}")
        open(button, via, was)
      rescue => e
        log("a press by #{via} failed: #{Logging.failure(e)}")
      end

      # Opens a button's window.
      #
      # @param button [Button] The button.
      # @param via [String] How, for the log.
      # @param was [Symbol, nil] The id of the window open before, nil for none.
      def self.open(button, via, was)
        window = button.window
        handle = UI.open(window) { |_result, why| Mod_Framework::Additions::Bar.closed(window, why) }
        unless handle
          Sound.play_buzzer
          return log("#{label(button)} did not open by #{via}, see the lines before")
        end

        @open = [window, handle]
        @ids[window] = handle.id
        log("#{label(button)} #{was ? "switched from #{was} to" : 'opened'} #{handle.id} by #{via}")
      end
      private_class_method :open

      # Buzzes and logs a refused press.
      #
      # @param button [Button, nil] The button, nil for a window without one.
      # @param window [Class] The window pressed for.
      # @param via [String] How.
      # @param reason [String] Why.
      # @return [nil] Always.
      def self.refuse(button, window, via, reason)
        UI.buzz
        log("#{button ? label(button) : window} refused by #{via}: #{reason}")
        nil
      end
      private_class_method :refuse

      # Closes the window of a Bar button open now, if any, with its dialogs.
      #
      # @param reason [String] Why, for the log.
      def self.close(reason = "closed from outside")
        return close_opened_by_keybind(reason) unless @open

        window, handle = @open
        @closing[window] = reason
        @open = nil
        handle.close
      end

      # Closes the window of a Bar button its own keybind opened while the Bar was off.
      #
      # @param reason [String] Why, for the log.
      def self.close_opened_by_keybind(reason)
        top = opened_by_keybind
        return unless top

        log("#{top.id} closed: #{reason}")
        top.handle.close
      end
      private_class_method :close_opened_by_keybind

      # Follows a Bar window closing, whatever closed it, and logs why. A click outside it on a slot
      # or another button goes on to that part, and a right click on a slot opens the slot's list.
      #
      # @param window [Class] The window.
      # @param why [Symbol, String] The framework's reason, or the window's gate's answer.
      def self.closed(window, why)
        reason = @closing.delete(window) || CLOSE_REASONS.fetch(why, why.to_s)
        @open = nil if @open && @open[0] == window
        log("#{@ids[window] || window} closed: #{reason}")
        slot = Quickslots.slot_under_pointer
        if why == :outside
          slot ? UI::Engine::Layer.after_render { Mod_Framework::Additions::Quickslots.press(slot, false) } : switch_by_click(window)
        elsif why == :cancel && slot && UI::Engine::Mouse.right_clicked?
          UI::Engine::Layer.after_render { Mod_Framework::Additions::Quickslots.right_click(slot) }
        end
      end

      # Presses the Bar button a click outside a Bar window or a quickslot's list landed on, so one
      # click switches.
      #
      # The framework uses up a click outside a window with close_outside: true, so the button under
      # it never hears it. The window's own button is left alone, as a click on it only closes the
      # window.
      #
      # @param window [Class, nil] The window the click closed, nil for a quickslot's list.
      def self.switch_by_click(window)
        button = @buttons.find { |each| each.window != window && on_bar?(each.window) && under_pointer?(each) }
        return unless button

        UI::Engine::Layer.after_render { Mod_Framework::Additions::Bar.press(button.window, "click") }
      rescue => e
        log("switching by a click failed: #{Logging.failure(e)}")
      end

      # Tells whether the pointer lies on a button's plate.
      #
      # @param button [Button] The button.
      # @return [Boolean] Whether it does.
      def self.under_pointer?(button)
        plate = button.component && UI::Engine::Layer.engine_of(button.component.__send__(:__mount))
        rect = plate && plate.rect
        spot = UI::Engine::Mouse.position
        spot && rect && spot[0] >= rect.x && spot[0] < rect.x + rect.width && spot[1] >= rect.y && spot[1] < rect.y + rect.height ? true : false
      end
      private_class_method :under_pointer?

      # Takes the keybinds of the buttons and the quickslots while the Bar's row is on, and gives them
      # back while it is off. Called by the map every frame.
      def self.on_map
        holds = Additions.bar?
        hold_keybinds(holds)
        return close("the Bar's row turned off") if !holds && @open
        return unless holds

        press_by_keybinds
        Quickslots.on_map
        Quickslots::HOTKEYS.each_index { |index| Quickslots.press(index + 1, true) if Hotkeys.pressed?(Quickslots::HOTKEYS[index]) }
        place = self.place
        shown = shown_at?(place)
        log(shown ? "shown" : "hidden in a cutscene") unless shown == @was_shown || (@was_shown.nil? && !shown)
        @was_shown = shown
        note_shape(place)
      rescue => e
        log_once(:on_map, "the Bar's frame failed: #{Logging.failure(e)}")
      end

      # Presses the buttons whose keybinds went down, once every keybind was looked at, since a
      # press opens and closes windows.
      #
      # @remarks The first keybind that asks for a key takes its press, so a button that shows asks
      #   before one that does not.
      def self.press_by_keybinds
        pressed = pressed_buttons(false, pressed_buttons(true, nil))
        pressed.each { |window| press(window, "keybind") } if pressed
      end
      private_class_method :press_by_keybinds

      # Lists the buttons whose keybinds went down, but for those that rest.
      #
      # @param shown [Boolean] Whether to look at those on the Bar now or at the others.
      # @param pressed [Array<Class>, nil] The windows of those found before, nil for none.
      # @return [Array<Class>, nil] Those and the windows of these, nil for none.
      def self.pressed_buttons(shown, pressed)
        @buttons.each do |button|
          next unless button.hotkey && on_bar?(button.window) == shown && !rests?(button.window) && Hotkeys.pressed?(button.hotkey)

          (pressed ||= []) << button.window
        end
        pressed
      end
      private_class_method :pressed_buttons

      # Notes a change of the screen's size or the UI Size, which the Bar's shapes follow.
      def self.screen_changed
        @screen_serial += 1
      end

      # Shows the Bar as the map starts, and again once F12 took it away; its row hides it.
      def self.keep
        @handle = UI.show(View) unless @handle && @handle.shown?
      end

      # Tells where the Bar lies, as the framework placed it.
      #
      # @return [Array, nil] [x, y, width, height, edge, whether it shows] (see UI.place), nil before
      #   it first had a place.
      def self.place
        @handle && @handle.place
      end

      # Tells whether the Bar shows on the map now: placed, shown, on the map and not in a cutscene.
      #
      # @param place [Array, nil] Where it lies, see place.
      # @return [Boolean] Whether it does.
      def self.shown_at?(place)
        place && place[5] && SceneManager.scene.is_a?(::Scene_Map) && !UI::Game.cutscene? ? true : false
      end

      # Tells the edge the Bar lies against.
      #
      # @return [Symbol, nil] :top, :bottom, :left or :right; nil before it first had a place.
      def self.edge
        place = self.place
        place && place[4] ? place[4].to_sym : nil
      end

      # Lists the widths of the cells of the window buttons that show, in the order the buttons came,
      # one empty cell while none shows; the same list while they stay.
      #
      # @return [Array<Integer>] The widths, frozen.
      def self.icon_cells
        return @icon_cells unless cells_changed?

        shown = @entries.select { |entry| on_bar?(entry.window) }
        @serial += 1
        @icon_cells = (shown.empty? ? [ICON_WIDTH] : shown.map { |entry| cell_of(entry.window) }).freeze
      end

      # Tells whether the cells of the window buttons that show differ from icon_cells' last list.
      #
      # @return [Boolean] Whether they do.
      def self.cells_changed?
        shown = 0
        index = 0
        while index < @entries.size
          window = @entries[index].window
          if on_bar?(window)
            return true unless @icon_cells[shown] == cell_of(window)

            shown += 1
          end
          index += 1
        end
        shown.zero? ? !(@icon_cells.size == 1 && @icon_cells[0] == ICON_WIDTH) : @icon_cells.size != shown
      end
      private_class_method :cells_changed?

      # Tells the width of the cell of a window's button: with the badge's room for a window that
      # may carry the badge.
      #
      # @param window [Class] The window's component class.
      # @return [Integer] The width.
      def self.cell_of(window)
        window.respond_to?(:badge?) ? BADGE_WIDTH : ICON_WIDTH
      end
      private_class_method :cell_of

      # Counts the changes the Bar's view renders anew at: of the buttons mods put on it and of the
      # cells of those that show.
      #
      # @return [Integer] The count.
      def self.serial
        icon_cells
        @serial
      end

      # Tells the color of the box a window button's icon sits in: the Bar's background, the theme's
      # back, lightened toward white and as see-through as the background, worked out anew once the
      # player's look changed.
      #
      # @return [Array<Integer>] [red, green, blue, alpha], frozen.
      def self.box_color
        look = UI::Engine::Theme.serial
        return @box_color if @box_color && look == @box_look

        back = UI.color_now(:back)
        @box_look = look
        @box_color = lifted([back.red, back.green, back.blue, back.alpha].map { |value| value.round }).freeze
      end

      # Lightens a color toward white by the box's share, keeping its alpha.
      #
      # @param channels [Array<Integer>] [red, green, blue, alpha].
      # @return [Array<Integer>] The lightened [red, green, blue, alpha].
      def self.lifted(channels)
        channels[0, 3].map { |value| (value + (255 - value) * BOX_LIFT).round } + [channels[3]]
      end

      # Tells the picture a box's shadow is blended from, made once and again after it was freed.
      #
      # @return [Bitmap] The picture, as large as a box, all in the shadow's color.
      def self.shadow_sheet
        @shadow_sheet = nil if @shadow_sheet && @shadow_sheet.disposed?
        @shadow_sheet ||= Bitmap.new(BOX, BOX).tap { |sheet| sheet.fill_rect(sheet.rect, Color.new(*SHADOW_COLOR)) }
      end

      # Tells the least room the game's message needs: its width for the face and a readable line,
      # and the message window's height with its name box above it, as the game counts their rows,
      # in the pixels of the map's windows.
      #
      # @return [Array<Integer>] [width, height].
      def self.least_message
        rows = message_rows
        return [LEAST_MESSAGE_WIDTH, fitting(MESSAGE_ROWS) + fitting(1)] unless rows

        rows = MESSAGE_ROWS if rows <= 0
        name_box = defined?(::Window_NameMessage) ? fitting(1) : 0
        [LEAST_MESSAGE_WIDTH, fitting(rows) + name_box]
      end

      # Reads the rows of the game's message, MESSAGE_ROWS while no add-on sets others.
      #
      # @return [Integer, nil] The rows, nil when reading them failed.
      def self.message_rows
        defined?(::Variable) && ::Variable.respond_to?(:message_rows) ? ::Variable.message_rows.to_i : MESSAGE_ROWS
      rescue StandardError
        nil
      end
      private_class_method :message_rows

      # Measures a game window of rows, as the game's fitting_height does.
      #
      # @param rows [Integer] The rows.
      # @return [Integer] The pixels.
      def self.fitting(rows)
        rows * WINDOW_LINE + 2 * WINDOW_PADDING
      end
      private_class_method :fitting

      # Asks C#'s BarShapes for the Bar's shapes once what they follow changed: the slots, the icon
      # cells, the frames, the screen and the least message, both in the UI's pixels, where the Bar
      # lies. Under New Look the framework draws the game's message at its own scale, so the
      # message's pixels are the UI's.
      #
      # @return [Hash, nil] The answer of SHAPES_TOPIC, nil while the DLL answers none.
      def self.shapes
        icons = icon_cells
        rows = message_rows
        new_look = UI.new_look?
        layer = Screen::Layer
        game_share = layer.game_share
        share = layer.share
        if @shapes_asked && icons.equal?(@asked_icons) && rows == @asked_rows && new_look == @asked_look && @screen_serial == @asked_screen &&
           game_share == @asked_game_share && share == @asked_share
          return @shapes
        end

        screen = layer.in_ui { [Graphics.width, Graphics.height] }
        message = new_look ? least_message : least_message.map { |side| layer.between(side, game_share, share) }
        request = { "slots" => Quickslots::COUNT, "icons" => icons, "frames" => PartyFrames::MOST, "screen" => screen, "message" => message }
        @shapes_asked = true
        @asked_icons = icons
        @asked_rows = rows
        @asked_look = new_look
        @asked_screen = @screen_serial
        @asked_game_share = game_share
        @asked_share = share
        answer = Mod_Framework.bridge.call(SHAPES_TOPIC, request)
        @shapes = answer.is_a?(Hash) ? answer : nil
      rescue => e
        log_once(:shapes, "listing the Bar's shapes failed: #{Logging.failure(e)}")
        @shapes
      end

      # Lists the sizes the Bar's Alt drag snaps to on an edge.
      #
      # @param edge [Symbol, nil] The edge.
      # @return [Array<Array>] Each shape's [width, height, name].
      def self.sizes(edge)
        answer = shapes
        (answer && answer["edges"] && answer["edges"][edge.to_s]) || []
      end

      # Tells the size the Bar takes at its default place.
      #
      # @return [Array<Integer>, nil] [width, height], nil while the DLL answers no shapes.
      def self.default_size
        answer = shapes
        answer && answer["default"] ? answer["default"][0, 2] : nil
      end

      # Tells a measure the Bar's groups are drawn with, as C#'s BarShapes counts them.
      #
      # @param name [String] Its name in the answer's measures, such as "line" or "slot".
      # @return [Integer] The pixels, 0 while the DLL answered no shapes yet.
      def self.measure(name)
        answer = @shapes || shapes
        measures = answer && answer["measures"]
        measures ? measures[name].to_i : 0
      end

      # Finds the shape of a size: the one of that size, else the one nearest by the sum of the width
      # and height differences, the default before the Bar has a size.
      #
      # @param size [Array<Integer>, nil] The Bar's [width, height].
      # @return [Hash, nil] The shape's layout, see BarTopics.Shapes in C#; nil while the DLL answers
      #   no shapes.
      def self.shape_of(size)
        answer = shapes
        layouts = answer && answer["shapes"]
        return nil unless layouts && !layouts.empty?

        size ||= default_size
        layouts.values.min_by { |layout| (layout["size"][0] - size[0]).abs + (layout["size"][1] - size[1]).abs }
      end

      # Names the shape of a size, for the log.
      #
      # @param size [Array<Integer>] The Bar's [width, height].
      # @return [String] Such as "5x2 stacked", "" while unknown.
      def self.shape_name(size)
        answer = shapes
        layouts = (answer && answer["shapes"]) || {}
        layouts.keys.find { |key| layouts[key]["size"] == size[0, 2] }.to_s
      end

      # Logs the shape and place the Bar settled at once the player stopped arranging, each new one
      # once: after a drag, a reset or a load.
      #
      # @param place [Array, nil] Where it lies, see place.
      def self.note_shape(place)
        return if place.nil? || UI.arranging? || settled_at?(place)

        @settled = place
        x, y, width, height, edge = place
        free = UI.free_rect(true)
        along = [:left, :right].include?(edge) ? "y #{y}" : "x #{x}"
        log("shape #{shape_name([width, height])} (#{width} x #{height}) on the #{edge || 'bottom'} edge at #{along}, " \
            "free rect #{free[0]},#{free[1]} #{free[2]}x#{free[3]}")
      end

      # Tells whether a place holds the box and edge the Bar last settled at.
      #
      # @param place [Array] Where it lies, see place.
      # @return [Boolean] Whether it does.
      def self.settled_at?(place)
        settled = @settled
        settled && settled[0] == place[0] && settled[1] == place[1] && settled[2] == place[2] && settled[3] == place[3] && settled[4] == place[4] ? true : false
      end
      private_class_method :settled_at?

      # Hides the Bar while UI Additions or its Bar row is off, and while the DLL answers no shapes.
      HIDDEN = lambda { !Additions.bar? || Mod_Framework::Additions::Bar.shapes.nil? }

      # Follows the map: the Bar shows as it starts, and the keybinds are taken every frame.
      def self.install
        return unless defined?(::Scene_Map)

        Screen.on_change(HOLDER) { Mod_Framework::Additions::Bar.screen_changed }
        Hooks.after(::Scene_Map, :start, LOG_TAG) { Mod_Framework::Additions::Bar.keep }
        Hooks.after(::Scene_Map, :update_scene, LOG_TAG) { Mod_Framework::Additions::Bar.on_map unless scene_changing? } if ::Scene_Map.method_defined?(:update_scene)
      end

      # A button on the Bar: a small icon in its own box of the Bar's background, lightened, with a
      # slight shadow, so every icon reads at one size, the key of its keybind at the box's bottom
      # right as a slot shows its own; its edge lights under the pointer, filled while its window is
      # open, dimmed with why while it may not be pressed, with a tooltip naming its keybind and the
      # gold dot of its badge. A right click on it does nothing, since the player aimed at the Bar,
      # not the map.
      class BarButton < UI::Component
        # Its name, such as "Quests".
        param :name

        # Its icon: an IconSet index.
        param :icon_index

        # The component class of the window it opens, which may answer on_bar? and badge?.
        param :window_class

        # The action of Hotkeys that presses it, nil for none.
        param :hotkey, nil

        watch { Mod_Framework::Additions::Bar.button_look(window_class) }

        # Joins the Bar.
        def mounted
          Bar.join(Button.new(window_class, name, hotkey, self))
        end

        # Leaves the Bar.
        def unmounted
          Bar.leave(window_class)
        end

        # Describes the button, in a holder as high as a row of the Bar so the rows of icons lie as far
        # apart as the slots' rows: its plate, every button's as wide, and the badge's room after it.
        #
        # @remarks The part the pointer lights lies over the box, whose edge covers part of the plate's
        #   frame otherwise.
        def render
          bar = Bar
          opens = window_class
          side = bar.measure("slot")
          stack height: bar.measure("line"), justify: :center, visible: bar.on_bar?(opens) do
            stack row: true, spacing: 0, height: side do
              stack layered: true, spacing: 0, width: ICON_WIDTH, height: ICON_WIDTH, align_self: :center do
                box_shadow
                in_plate(background: bar.open_window == opens ? :primary : false, disabled: !bar.dimmed.nil?) { boxed_icon }
                paper clickable: true, width: ICON_WIDTH, height: ICON_WIDTH, padding: 0, border: false, background: false, disabled: !bar.dimmed.nil?,
                      tooltip: -> { bar.tooltip(opens) }, on_click: -> { bar.press(opens, "click") }, on_right_click: -> {} do
                  in_plate { component Quickslots::KeyLabel, key_name: bar.key_of(hotkey), dimmed: !bar.dimmed.nil? }
                end
              end
              if opens.respond_to?(:badge?)
                badge_dot shown: bar.badge?(opens), disabled: !bar.dimmed.nil?, tooltip: -> { bar.tooltip(opens) },
                          on_press: -> { bar.press(opens, "click") }, on_right_click: -> {}
              end
            end
          end
        end

        private

        # Describes a part as large as the box in the middle of the plate's room.
        #
        # @param look [Hash] The params of the room round it, such as its fill.
        # @yield Describes the part.
        def in_plate(look = {}, &part)
          stack look.merge(spacing: 0, width: ICON_WIDTH, height: ICON_WIDTH, justify: :center) do
            stack(layered: true, spacing: 0, width: BOX, height: BOX, align_self: :center, &part)
          end
        end

        # Describes the icon in its box.
        def boxed_icon
          stack spacing: 0, width: BOX, height: BOX, justify: :center, background: -> { Mod_Framework::Additions::Bar.box_color } do
            icon icon_index, size: ICON_SIZE, align_self: :center
          end
        end
      end

      # The shadow of a button's box, beside and under it and moved along by its own width, under the
      # button's plate, so a lit plate shows whole.
      class BoxShadow < UI::Drawn
        # Takes the plate's room.
        #
        # @param _width [Integer, nil] The room's width.
        # @param _height [Integer, nil] The room's height.
        # @return [Array<Integer>] The width and height.
        def measure(_width, _height)
          [ICON_WIDTH, ICON_WIDTH]
        end

        # Draws the shadow's flat strip, then the upright one down to it.
        #
        # @param bitmap [Bitmap] The game's picture it draws on.
        # @param rect [Rect] Its place.
        def draw(bitmap, rect)
          far = BOX_EDGE + BOX
          near = BOX_EDGE + SHADOW
          bitmap.blt(rect.x + near, rect.y + far, Bar.shadow_sheet, Rect.new(0, 0, BOX, SHADOW))
          bitmap.blt(rect.x + far, rect.y + near, Bar.shadow_sheet, Rect.new(0, 0, SHADOW, BOX - SHADOW))
        end
      end

      # The badge of a button: a gold dot 5 px wide, 1 px from the left and 2 px from the top of its
      # room after the button's plate, drawn by itself so it stays gold while the button is dimmed.
      # The room is part of the button, which a click on it presses, without the plate's lit edge.
      class BadgeDot < UI::Drawn
        # Whether the dot shows.
        param :shown, false

        # Tells a click on it, which presses its button.
        event :press

        # The dot's side and place in the room it takes after the plate.
        DOT = 5
        LEFT = 1
        TOP = 2

        # Takes its room.
        #
        # @param _width [Integer, nil] The room's width.
        # @param _height [Integer, nil] The room's height.
        # @return [Array<Integer>] The width and height.
        def measure(_width, _height)
          [BADGE_WIDTH - ICON_WIDTH, Bar.measure("slot")]
        end

        # Draws the dot while it shows.
        #
        # @param bitmap [Bitmap] The game's picture it draws on.
        # @param rect [Rect] Its place.
        def draw(bitmap, rect)
          bitmap.fill_rect(rect.x + LEFT, rect.y + TOP, DOT, DOT, UI.color_now(:gold)) if shown
        end

        # Takes a click as its button does.
        #
        # @return [Symbol] :button.
        def role
          :button
        end

        # Tells the click.
        def pressed
          emit :press
        end
      end

      # The Bar itself: a box of the theme's back and frame docked at its own size against an edge of
      # the map, which the player moves along and between the edges and reshapes with Alt and drag.
      # It lays its three groups out in the shape its size snapped to: the quickslots, the buttons and
      # the party frames side by side with upright lines between them, or the buttons and the frames
      # under the slots with flat lines. The buttons' group is as wide as the buttons that show; the
      # slots and the frames keep their whole room, so nothing moves as a party forms.
      class View < UI::Component
        # Renders it anew once the buttons on it or those that show change, which change its shapes.
        watch { Mod_Framework::Additions::Bar.serial }

        # Describes the Bar in the shape of its size, nothing while the DLL answers no shapes.
        def render
          shape = Bar.shape_of(own_size)
          return hud(id: ID, place_name: PLACE_NAME, shown_in: [::Scene_Map], hide_while: HIDDEN) {} unless shape

          width, height = Bar.default_size
          hud id: ID, place_name: PLACE_NAME, dock: :bottom, edges: EDGES, shown_in: [::Scene_Map], resizable: true, width: width, height: height,
              sizes: ->(edge) { Mod_Framework::Additions::Bar.sizes(edge) }, mouse: :parts, frame: false, background: false, hide_while: HIDDEN do
            paper id: BOX_ID, width: shape["size"][0], height: shape["size"][1], padding: [0, 1], background: :theme, border: :theme, border_width: 2 do
              shape["stacked"] ? stacked(shape) : side(shape)
            end
          end
        end

        private

        # Describes a shape with the buttons and the frames to the right of the slots, every group's
        # rows from the top.
        #
        # @param shape [Hash] The shape's layout.
        def side(shape)
          rows = shape["slots"][1]
          stack row: true, spacing: 0, height: rows * Bar.measure("line") do
            slots(shape)
            upright(:first_gap, rows)
            buttons(shape["icons"])
            upright(:second_gap, rows)
            frames(shape["frames"])
          end
        end

        # Describes a shape with the buttons and the frames under the slots: side by side where both
        # fit in one row, else the frames under the buttons.
        #
        # @param shape [Hash] The shape's layout.
        def stacked(shape)
          inner = shape["size"][0] - 2 * Bar.measure("border")
          stack spacing: 0, width: inner do
            slots(shape)
            flat(:under_slots, inner)
            if shape["beside"]
              stack row: true, spacing: 0, height: Bar.measure("line"), align_self: :center do
                buttons(shape["icons"])
                upright(:first_gap, 1)
                frames(shape["frames"])
              end
            else
              buttons(shape["icons"])
              flat(:under_buttons, inner)
              frames(shape["frames"])
            end
          end
        end

        # Describes the quickslots in their grid, as wide as the shape counts it, its rows a line apart
        # from the top.
        #
        # @param shape [Hash] The shape's layout.
        def slots(shape)
          _columns, rows, width = shape["slots"]
          stack width: width, height: rows * Bar.measure("line"), justify: :center, align_self: :center do
            stack id: SLOTS_ID, row: true, wrap: true, gap: Bar.measure("cell_gap"), width: width do
              (1..Quickslots::COUNT).each { |slot| component Quickslots::Quickslot, slot: slot, key: slot }
            end
          end
        end

        # Describes the party frames' group.
        #
        # @param group [Array<Integer>] Its width and rows.
        def frames(group)
          stack width: group[0], height: group[1] * Bar.measure("line"), justify: :center, align_self: :start do
            component PartyFrames::FrameRow, across: group[0]
          end
        end

        # Describes a gap between two groups side by side with an upright line 4 px into it.
        #
        # @param gap [Symbol] Which gap, :first_gap or :second_gap, its width's measure.
        # @param rows [Integer] The rows it runs beside.
        def upright(gap, rows)
          high = rows * Bar.measure("line")
          stack key: gap, width: Bar.measure(gap.to_s), height: high, justify: :center, align_self: :start do
            divider vertical: true, height: high - 2 * DIVIDER_INSET, margin: [0, 0, 0, 1]
          end
        end

        # Describes a gap between two groups one under the other with a flat line in its middle.
        #
        # @param key [Symbol] Which gap, such as :under_slots.
        # @param width [Integer] The gap's width.
        def flat(key, width)
          stack key: key, width: width, height: Bar.measure("flat_gap"), justify: :center do
            divider
          end
        end

        # Describes the buttons' group, its rows centered: the button each mod put on the Bar, but for
        # those that rest.
        #
        # @param group [Array<Integer>] Its width and rows.
        def buttons(group)
          stack id: BUTTONS_ID, row: true, wrap: true, spacing: 0, width: group[0], height: group[1] * Bar.measure("line"), justify: :center, align_self: :start do
            Bar.entries.each do |entry|
              next if Bar.rests?(entry.window)

              bar_button id: Bar.part_id(entry), key: entry.window, name: entry.name, icon_index: entry.icon_index, hotkey: entry.keybind, window_class: entry.window
            end
          end
        end
      end

      # Forgets the window the Bar opened, which F12 closed without telling it, and the keybinds it
      # held, which F12 gave back.
      def self.forget_open
        @open = nil
        @closing = {}
        @holds = nil
        @entries.each { |entry| entry.resting = false }
      end

      Run.on_start(LOG_TAG, :dll => true) { Mod_Framework::Additions::Bar.install }
      Run.on_reset(LOG_TAG) { Mod_Framework::Additions::Bar.forget_open }
    end
  end
end
