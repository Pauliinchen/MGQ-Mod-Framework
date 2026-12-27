#----------------------------------------------------------------
#  additions_quickslots.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Wrote the HP or MP of the characters to pick from as the framework's boxes write them
#      Paulinchen  2026-12-24: Held the slots back during an event or a message while a window of the Bar is open, which a refused press leaves open
#      Paulinchen  2026-12-21: Moved into the Mod Framework's UI Additions, the slots kept in the save's @mf_quickslots and their keybinds the framework's
#                            - Drew a slot's key through the key label the Bar's window buttons share, at the bottom right in the theme's highlight color
#                            - Moved an item's count to the slot's top right
#                            - Drew a slot at the side C#'s shapes count it with, read the scopes through the game's own checks and forgot an open list after F12
#      Paulinchen  2026-12-15: Named the slots' hotkeys once instead of every frame
#      Paulinchen  2026-11-16: Opened the slot and target lists beside the slot on the Bar's inner side, on any edge
#                            - Counted the lists' place from the dialog zone, 8 px in from the screen's edges
#      Paulinchen  2026-11-15: Read what holds the slots back before closing the window a press switches from
#                            - Greyed a warp item or skill where the game bans warping, as its menus grey it
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module Additions
    # The ten quickslots of the Bar, on the map only. A slot holds nothing, an item, or a skill of one
    # party character, its caster; a click or its keybind (Quickslot 1 to 10, 1 to 0 by default) uses
    # it, as the game's own item and skill menus would. A right click on a slot, or a click on an
    # empty one, opens the slot list beside it: the items and skills a slot can hold, and "Empty slot".
    # An item or skill for one ally opens the target list of the party characters first. The slots
    # live in the save, in $game_system's field @mf_quickslots.
    #
    # The DLL decides (topics quickslots.*, Quickslots in C#): the slots and their format in the save,
    # what a press does, why a slot is dimmed, and the log of it. This script reads the game's facts,
    # opens the two lists, applies a use with the game's own steps and draws the slots.
    #
    # It must never interrupt the game, so every entry point rescues.
    module Quickslots
      # How many slots the Bar holds.
      COUNT = 10

      # Each slot's keybind, Quickslot 1 to 10, and its key until the player binds another: 1 to 9, then
      # 0 for the tenth, as the slots stand on the Bar.
      HOTKEYS = (1..COUNT).map { |slot| :"mf_quickslot_#{slot}" }
      KEYS = [0x31, 0x32, 0x33, 0x34, 0x35, 0x36, 0x37, 0x38, 0x39, 0x30]

      # The save's field on $game_system that keeps the slots.
      FIELD = :@mf_quickslots

      # The bridge topics, see QuickslotTopics in C#.
      READ_TOPIC = "quickslots.read"
      PLACE_TOPIC = "quickslots.place"
      CLEAR_TOPIC = "quickslots.clear"
      PLAN_TOPIC = "quickslots.plan"
      LOOK_TOPIC = "quickslots.look"
      GREYED_TOPIC = "quickslots.greyed"

      # How often the game's facts are read again for the slots' looks, as the party box reads.
      READ_FRAMES = 15

      # The kinds of an entry, [kind, id, caster].
      ITEM = "item"
      SKILL = "skill"

      # The game's scope of an item or skill without a target, which is offered beside those for allies.
      NO_TARGET_SCOPE = 0

      # The game's effect that grows a stat, as a seed does.
      GROW_EFFECT = 42

      # The game's effects that restore HP and MP, and its damage types that restore or take MP.
      RECOVER_HP_EFFECT = 11
      RECOVER_MP_EFFECT = 12
      MP_DAMAGE_TYPES = [2, 4]

      # The pixels between a list and the Bar.
      LIST_GAP = 2

      # How the log names the side of the Bar a list opened on.
      SIDE_WORDS = { :top => "above", :bottom => "under", :left => "left of", :right => "right of" }

      # The widths of the slot list and the target list.
      SLOT_LIST_WIDTH = 208
      TARGET_LIST_WIDTH = 240

      # The most rows a list shows before it scrolls.
      MOST_ROWS = 8

      # The side of a party character's face in the target list.
      FACE_SIDE = 20

      # The width of the target list's column of HP or MP.
      VALUE_WIDTH = 112

      # The ids of the two lists.
      SLOT_LIST_ID = :bar_quickslot_list
      TARGET_LIST_ID = :bar_quickslot_targets

      # The key a refusal's toast takes, so a newer one takes its place.
      TOAST_KEY = :bar_quickslot

      # The slot list's rows.
      EMPTY_ROW = "Empty slot"
      ITEMS_HEADING = "Items"
      NOTHING = "Nothing to place"

      # Why a list closed, by the framework's reason, for the log.
      CLOSE_REASONS = { :cancel => "cancel", :outside => "a click outside it", :scene => "the map was left", :script => "closed from outside" }

      # The slots' entries, slot 1 first, each nil or [kind, id, caster].
      @slots = Array.new(COUNT)

      # How each slot looks, see look; nil before the first read.
      @looks = Array.new(COUNT)

      # Counts the changes of the looks, which the slots render again by.
      @serial = 0

      # Counts each slot's placements, which pulse it.
      @pulses = Array.new(COUNT, 0)

      # The $game_system the slots were read from.
      @system = nil

      # The frame of the last read of the facts.
      @read_at = nil

      # The list open: [:slots or :targets, its slot, its handle, how the press came]; nil while none is.
      @list = nil

      # Why the list open is being closed from here, for the log of its close.
      @closing = nil

      # Each slot's component on the Bar, which tells where it lies.
      @views = {}

      extend Logging

      # What starts this script's lines in the log.
      LOG_TAG = "quickslots"

      class << self
        # @return [Integer] Counts the changes of the looks.
        attr_reader :serial
      end

      # Tells how a slot looks now.
      #
      # @param slot [Integer] The slot, from 1.
      # @return [Array] [dim reason or nil, count or nil, tooltip lines [[text, dim], ...]], empty
      #   values before the first read.
      def self.look(slot)
        @looks[slot - 1] || [nil, nil, []]
      end

      # Tells the icon a slot shows.
      #
      # @param slot [Integer] The slot, from 1.
      # @return [Integer, nil] Its IconSet index, nil for an empty slot.
      def self.icon(slot)
        item = data_of(@slots[slot - 1])
        item ? item.icon_index : nil
      end

      # Names the key bound to a slot's keybind, as the slot shows it.
      #
      # @param slot [Integer] The slot, from 1.
      # @return [String] Such as "2", empty while none is bound.
      def self.key(slot)
        Bar.key_of(HOTKEYS[slot - 1])
      end

      # Tells how often a slot was filled, which pulses it once each time.
      #
      # @param slot [Integer] The slot, from 1.
      # @return [Integer] The count.
      def self.pulse(slot)
        @pulses[slot - 1]
      end

      # Tells whether one of the two lists is open, which the Bar counts as its own.
      #
      # @return [Boolean] Whether one is.
      def self.list_open?
        !@list.nil?
      end

      # Notes a slot's component as it mounts, and forgets it as it unmounts.
      #
      # @param slot [Integer] The slot, from 1.
      # @param view [UI::Component, nil] Its component, nil as it leaves.
      def self.view(slot, view)
        view ? @views[slot] = view : @views.delete(slot)
      end

      # Reads the slots afresh once $game_system is another object (a load, a new game), and the facts
      # of their items and skills every READ_FRAMES frames. Called by the Bar every frame on the map.
      def self.on_map
        reread if $game_system && !$game_system.equal?(@system)
        now = UI::Engine::Key.frame
        refresh if @read_at.nil? || now - @read_at >= READ_FRAMES
      rescue => e
        log_once(:on_map, "the slots' frame failed: #{Logging.failure(e)}")
      end

      # Takes the slots the save keeps.
      def self.reread
        @system = $game_system
        field = $game_system.instance_variable_get(FIELD)
        known = field.is_a?(Array) ? field.first(COUNT).map { |entry| !data_of(entry).nil? } : []
        taken(Mod_Framework.bridge.call(READ_TOPIC, "field" => plain(field), "known" => known))
      end
      private_class_method :reread

      # Hands the DLL only the plain values of the save's field, which a mod or an older game could
      # have filled with anything.
      #
      # @param field [Object] The field.
      # @return [Object] The field, nil when it holds more than Arrays, Strings, Integers and nil.
      def self.plain(field)
        return nil if field.nil?
        return [] unless field.is_a?(Array)

        field.first(COUNT).map { |entry| entry.is_a?(Array) && entry.all? { |part| part.is_a?(String) || part.is_a?(Integer) } ? entry : nil }
      end
      private_class_method :plain

      # Keeps the slots the DLL answered.
      #
      # @param slots [Array, nil] Ten entries, nil when the DLL did not answer.
      # @return [Boolean] Whether it answered.
      def self.taken(slots)
        return false unless slots.is_a?(Array)

        @slots = Array.new(COUNT) { |place| slots[place] }
        true
      end
      private_class_method :taken

      # Reads the facts of every slot and asks the DLL how each looks; the slots render again once a
      # look changed.
      def self.refresh
        @read_at = UI::Engine::Key.frame
        looks = Mod_Framework.bridge.call(LOOK_TOPIC, "gates" => gates, "facts" => @slots.map { |entry| facts(entry) },
                                                         "keys" => (1..COUNT).map { |slot| key(slot) })
        return unless looks.is_a?(Array) && looks != @looks

        @looks = looks
        @serial += 1
      end

      # Reads what holds every slot back now, as it holds back the Bar's buttons (Bar.refusal), and
      # the game's locked menu.
      #
      # @return [Hash] "map_free", "typing", "busy" and "menu_locked".
      def self.gates
        { "map_free" => UI::Game.map_free?, "typing" => UI.typing?, "busy" => Bar.busy?,
          "menu_locked" => $game_system && $game_system.menu_disabled ? true : false }
      end

      # Finds the item or skill of an entry in the game's data.
      #
      # @param entry [Array, nil] [kind, id, caster].
      # @return [RPG::UsableItem, nil] It, nil for an empty slot or one the data lacks.
      def self.data_of(entry)
        return nil unless entry.is_a?(Array)

        kind, id = entry
        table = kind == ITEM ? $data_items : kind == SKILL ? $data_skills : nil
        found = table && id.is_a?(Integer) && id > 0 ? table[id] : nil
        found && !found.name.to_s.empty? ? found : nil
      end

      # Finds who uses an item: the party character the game's menu picks.
      #
      # @return [Game_Actor, nil] The character, nil while nobody can move.
      def self.item_user
        $game_party.movable_members.max_by { |member| member.pha }
      end

      # Finds who uses an entry: its caster, or for an item the character the menu picks.
      #
      # @param entry [Array] [kind, id, caster].
      # @return [Game_Actor, nil] The user.
      def self.user_of(entry)
        entry[0] == SKILL ? $game_actors[entry[2]] : item_user
      end

      # Lists the party characters an item or skill would act on, as the game's menu picks them.
      #
      # @param item [RPG::UsableItem] The item or skill.
      # @param user [Game_Actor, nil] Its user.
      # @return [Array<Game_Actor>] The characters.
      def self.targets_of(item, user)
        return [] unless item.for_friend?
        return user ? [user] : [] if item.for_user?

        $game_party.members
      end

      # Reads what the game says of an entry's item or skill now, as the DLL takes it.
      #
      # @param entry [Array, nil] [kind, id, caster].
      # @return [Hash, nil] The facts, nil for an empty slot or one the data lacks.
      def self.facts(entry)
        item = data_of(entry)
        return nil unless item

        user = user_of(entry)
        targets = user ? targets_of(item, user) : []
        plain_facts(entry, item).merge("mp_cost" => entry[0] == SKILL && user ? user.skill_mp_cost(item) : 0, "scope" => item.scope,
                                       "warp" => warp?(item), "effective" => targets.count { |target| target.item_test(user, item) },
                                       "grow" => grow_of(item), "user" => user ? user.name.to_s : "")
      end

      # Reads what the slot list's greying needs of an entry: its name, the party's count, its caster
      # and whether the game's menu shows it usable, a warp only while the game lets the party warp.
      #
      # @param entry [Array] [kind, id, caster].
      # @param item [RPG::UsableItem] Its item or skill.
      # @return [Hash] The facts.
      def self.plain_facts(entry, item)
        if entry[0] == SKILL
          caster = $game_actors[entry[2]]
          in_party = caster ? $game_party.members.include?(caster) : false
          usable = in_party && caster.usable?(item) && warp_allowed?(item)
          return { "name" => item.name.to_s, "caster" => caster ? caster.name.to_s : "", "in_party" => in_party, "usable" => usable ? true : false,
                   "cost_short" => in_party && !caster.skill_cost_payable?(item) }
        end

        { "name" => item.name.to_s, "count" => $game_party.item_number(item), "usable" => $game_party.usable?(item) && warp_allowed?(item) ? true : false }
      end
      private_class_method :plain_facts

      # Tells whether the game lets the party use a warp item or skill now; the game's item and skill
      # menus grey one while a story scene bans warping or no place is open yet.
      #
      # @param item [RPG::UsableItem] The item or skill.
      # @return [Boolean] Whether it may be used, true for one that does not warp.
      def self.warp_allowed?(item)
        !warp?(item) || !defined?(WarpManager) || WarpManager.usable? ? true : false
      end
      private_class_method :warp_allowed?

      # Tells whether an item or skill opens the game's warp screen.
      #
      # @param item [RPG::UsableItem] The item or skill.
      # @return [Boolean] Whether it does.
      def self.warp?(item)
        item.respond_to?(:warp_item?) && item.warp_item? ? true : false
      end

      # Names the stat an item or skill grows, as the game's menu names it when it cannot.
      #
      # @param item [RPG::UsableItem] The item or skill.
      # @return [String, nil] Such as "ATK", nil for none.
      def self.grow_of(item)
        effect = item.effects.find { |each| each.code == GROW_EFFECT }
        effect ? $data_system.terms.params[effect.data_id].to_s : nil
      end
      private_class_method :grow_of

      # Takes a press of a slot by a click or its keybind: asks the DLL what it does and does it. A
      # Bar window open closes first, as one click switches between Bar windows, but not during an
      # event or a message, which refuses the press.
      #
      # The gates are read before that window closes, since it holds the game's buttons until the
      # frame ends and would refuse the press as a dialog.
      #
      # @param slot [Integer] The slot, from 1.
      # @param by_key [Boolean] Whether its keybind pressed it, else a click.
      def self.press(slot, by_key)
        return if by_key && list_open?

        held = gates
        close_list("switching to quickslot #{slot}")
        Bar.close("switching to quickslot #{slot}") if held["map_free"] && Bar.open_window
        reread if $game_system && !$game_system.equal?(@system)
        entry = @slots[slot - 1]
        plan = Mod_Framework.bridge.call(PLAN_TOPIC, "slot" => slot, "key" => by_key, "gates" => held, "facts" => facts(entry), "target" => nil)
        follow(slot, entry, plan, by_key, nil)
      rescue => e
        log("a press of quickslot #{slot} failed: #{Logging.failure(e)}")
      end

      # Does what the DLL planned for a press.
      #
      # @param slot [Integer] The slot, from 1.
      # @param entry [Array, nil] Its entry.
      # @param plan [Hash, nil] "act", "reason" and "toast"; nil when the DLL did not answer.
      # @param by_key [Boolean] Whether its keybind pressed it.
      # @param target [Game_Actor, nil] The party character picked in the target list.
      # @param buzz [Boolean] Whether a refusal buzzes, which a greyed row of the target list did already.
      def self.follow(slot, entry, plan, by_key, target, buzz = true)
        return UI.buzz unless plan.is_a?(Hash)

        case plan["act"]
        when "refuse" then refused(plan, buzz)
        when "slot_list" then open_slot_list(slot)
        when "target_list" then open_target_list(slot, by_key)
        when "warp" then warp(entry)
        else use(entry, plan["act"], target)
        end
      end
      private_class_method :follow

      # Buzzes a refused press, and shows a reason of the slot's own as a toast.
      #
      # @param plan [Hash] The DLL's answer.
      # @param buzz [Boolean] Whether to buzz.
      def self.refused(plan, buzz)
        UI.buzz if buzz
        Mod_Framework.toast(plan["reason"].to_s, :severity => :warning, :key => TOAST_KEY) if plan["toast"]
        refresh
      end
      private_class_method :refused

      # Uses a slot's item or skill as the game's menu uses it: its sound, the user pays, each target
      # gets its repeats, then what it does once, the reserved common event runs on the map, and the
      # game-over check. What the game's menus remember (the last item, the last skill) stays.
      #
      # @param entry [Array] [kind, id, caster].
      # @param how [String] "target", "all", "user" or "none".
      # @param target [Game_Actor, nil] The party character picked, for "target".
      def self.use(entry, how, target)
        item = data_of(entry)
        user = user_of(entry)
        targets = case how
                  when "target" then [target]
                  when "all" then $game_party.members
                  when "user" then [user]
                  else []
                  end
        entry[0] == SKILL ? Sound.play_use_skill : Sound.play_use_item
        user.use_item(item)
        targets.each { |each| item.repeats.times { each.item_apply(user, item) } }
        user.item_one_use_apply(item, targets, nil) if user.respond_to?(:item_one_use_apply)
        SceneManager.goto(Scene_Gameover) if $game_party.all_dead?
        refresh
      end
      private_class_method :use

      # Opens the game's warp screen for a warp item or skill, which takes its cost once the player
      # warps; for a skill its caster pays, as the skill menu's character.
      #
      # @param entry [Array] [kind, id, caster].
      def self.warp(entry)
        $game_party.menu_actor = user_of(entry) if entry[0] == SKILL
        SceneManager.call(Scene_Warp)
        SceneManager.scene.prepare(data_of(entry))
      end
      private_class_method :warp

      # Takes a right click on a slot: on the slot whose list is open it closes the list, else it
      # opens the slot list, closing a Bar window or another list first.
      #
      # @param slot [Integer] The slot, from 1.
      def self.right_click(slot)
        if @list && @list[0] == :slots && @list[1] == slot
          return close_list("a right click on quickslot #{slot}")
        end

        reason = Bar.refusal
        close_list("a right click on quickslot #{slot}")
        Bar.close("switching to the list of quickslot #{slot}") if reason.nil? && Bar.open_window
        open_slot_list(slot, reason)
      rescue => e
        log("a right click on quickslot #{slot} failed: #{Logging.failure(e)}")
      end

      # Opens a slot's slot list where a Bar window may open.
      #
      # @param slot [Integer] The slot, from 1.
      # @param reason [String, nil] Why no Bar window may open, read before a press closed one.
      def self.open_slot_list(slot, reason = Bar.refusal)
        if reason
          UI.buzz
          return log("the list of quickslot #{slot} refused: #{reason}")
        end

        open_list(:slots, slot, SlotList, false)
      end
      private_class_method :open_slot_list

      # Opens the target list of a slot.
      #
      # @param slot [Integer] The slot, from 1.
      # @param by_key [Boolean] Whether the slot's keybind pressed it.
      def self.open_target_list(slot, by_key)
        open_list(:targets, slot, TargetList, by_key)
      end
      private_class_method :open_target_list

      # Opens one of the lists at a slot.
      #
      # @param kind [Symbol] :slots or :targets.
      # @param slot [Integer] The slot, from 1.
      # @param window [Class] The list's component.
      # @param by_key [Boolean] Whether the slot's keybind pressed it.
      def self.open_list(kind, slot, window, by_key)
        beside, side = list_place(slot)
        return log("the #{kind == :slots ? 'slot' : 'target'} list of quickslot #{slot} did not open: the slot does not show") unless beside

        handle = UI.open(window, :slot => slot, :next_to => beside, :toward => side) { |_result, why| Quickslots.list_closed(kind, slot, why) }
        unless handle
          UI.buzz
          return log("the #{kind == :slots ? 'slot' : 'target'} list of quickslot #{slot} did not open, see the Mod Framework's log")
        end

        @list = [kind, slot, handle, by_key]
        refresh
        log("quickslot #{slot}: #{kind == :slots ? 'slot' : 'target'} list opened #{SIDE_WORDS[side]} the Bar")
      end
      private_class_method :open_list

      # Tells where a slot's lists open: on the Bar's inner side, LIST_GAP from it, lined up with the
      # slot (their left at the slot's left above or under the Bar, their top at the slot's top beside
      # it), as the place they lie beside and the side of it.
      #
      # @param slot [Integer] The slot, from 1.
      # @return [Array(Array<Integer>, Symbol), nil] The place [x, y, width, height] and :top, :bottom,
      #   :left or :right; nil while the Bar or the slot does not show.
      def self.list_place(slot)
        bar = Bar.place
        rect = rect_of(@views[slot])
        return nil unless bar && rect

        x, y, width, height, edge = bar
        cell = [rect.x, rect.y, rect.width, rect.height]
        case edge.to_s
        when "top" then [[cell[0], y, cell[2], height + LIST_GAP], :bottom]
        when "left" then [[x, cell[1], width + LIST_GAP, cell[3]], :right]
        when "right" then [[x - LIST_GAP, cell[1], width + LIST_GAP, cell[3]], :left]
        else [[cell[0], y - LIST_GAP, cell[2], height + LIST_GAP], :top]
        end
      end
      private_class_method :list_place

      # Finds where a component lies on the screen.
      #
      # @param view [UI::Component, nil] The component.
      # @return [Object, nil] Its rectangle, nil while it does not show.
      def self.rect_of(view)
        plate = view && UI::Engine::Layer.engine_of(view.__send__(:__mount))
        plate ? plate.rect : nil
      end
      private_class_method :rect_of

      # Tells the slot under the pointer.
      #
      # @return [Integer, nil] The slot, nil for none.
      def self.slot_under_pointer
        spot = UI::Engine::Mouse.position
        return nil unless spot

        @views.keys.sort.find do |slot|
          rect = rect_of(@views[slot])
          rect && spot[0] >= rect.x && spot[0] < rect.x + rect.width && spot[1] >= rect.y && spot[1] < rect.y + rect.height
        end
      end

      # Closes the list open, if any.
      #
      # @param reason [String] Why, for the log.
      def self.close_list(reason)
        return unless @list

        handle = @list[2]
        @closing = reason
        @list = nil
        handle.close
      end

      # Follows a list closing, whatever closed it, and logs why. A click outside it on a slot or a
      # Bar button, or a right click on another slot, goes on to that part, as one click switches.
      #
      # @param kind [Symbol] :slots or :targets.
      # @param slot [Integer] Its slot.
      # @param why [Symbol, String] The framework's reason.
      def self.list_closed(kind, slot, why)
        reason = @closing || CLOSE_REASONS.fetch(why, why.to_s)
        @closing = nil
        @list = nil if @list && @list[0] == kind && @list[1] == slot
        log("the #{kind == :slots ? 'slot' : 'target'} list of quickslot #{slot} closed: #{reason}")
        refresh
        go_on(slot, why)
      rescue => e
        log("following a list's close failed: #{Logging.failure(e)}")
      end

      # Hands a click outside a list on to the slot or the Bar button under it, and a right click on
      # another slot to that slot's list; the framework uses both up.
      #
      # @param slot [Integer] The slot whose list closed.
      # @param why [Symbol, String] The framework's reason.
      def self.go_on(slot, why)
        under = slot_under_pointer
        if why == :outside
          return UI::Engine::Layer.after_render { Quickslots.press(under, false) } if under

          Bar.switch_by_click(nil)
        elsif why == :cancel && under && under != slot && UI::Engine::Mouse.right_clicked?
          UI::Engine::Layer.after_render { Quickslots.right_click(under) }
        end
      end
      private_class_method :go_on

      # Places a row of the slot list in its slot, or empties the slot for "Empty slot", and closes the
      # list; the slot pulses once.
      #
      # @param slot [Integer] The slot, from 1.
      # @param row [Hash] The row picked.
      def self.place(slot, row)
        entry = row.is_a?(Hash) ? row[:data] : nil
        return unless entry

        answer = if entry == :empty
                   Mod_Framework.bridge.call(CLEAR_TOPIC, slot)
                 else
                   item = data_of(entry)
                   caster = entry[0] == SKILL ? $game_actors[entry[2]] : nil
                   Mod_Framework.bridge.call(PLACE_TOPIC, "slot" => slot, "entry" => entry, "name" => item.name.to_s, "caster" => caster ? caster.name.to_s : nil)
                 end
        if taken(answer)
          $game_system.instance_variable_set(FIELD, @slots.map { |each| each ? each.dup : nil })
          @pulses[slot - 1] += 1
        end
        close_list(entry == :empty ? "Empty slot picked" : "#{item.name} picked")
      rescue => e
        log("placing in quickslot #{slot} failed: #{Logging.failure(e)}")
      end

      # Uses a slot's item or skill on the party character picked in the target list, once the DLL
      # agrees; a character it would do nothing for is refused.
      #
      # @param slot [Integer] The slot, from 1.
      # @param actor [Game_Actor] The character.
      # @param works [Boolean] Whether it would act on them.
      def self.aim(slot, actor, works)
        by_key = @list ? @list[3] : false
        entry = @slots[slot - 1]
        plan = Mod_Framework.bridge.call(PLAN_TOPIC, "slot" => slot, "key" => by_key, "gates" => gates, "facts" => facts(entry),
                                                        "target" => [actor.id, actor.name.to_s, works])
        close_list("#{actor.name} picked") if plan.is_a?(Hash) && plan["act"] != "refuse"
        follow(slot, entry, plan, by_key, actor, works)
      rescue => e
        log("using quickslot #{slot} on #{actor.name} failed: #{Logging.failure(e)}")
      end

      # Lists the slot list's rows: "Empty slot" while the slot holds something, the heading "Items"
      # with each item offered, then a heading per party character with their skills offered; an
      # offered entry the game's menu greys stays, faint with why as its tooltip.
      #
      # @param slot [Integer] The slot, from 1.
      # @return [Array<Hash>] The rows, without "Empty slot" and headings when nothing is offered.
      def self.slot_rows(slot)
        items = $game_party.items.select { |item| offered?(item) }.map { |item| [[ITEM, item.id, 0], item] }
        skills = $game_party.members.map { |actor| [actor, actor.skills.select { |skill| offered?(skill) }] }.reject { |_actor, offered| offered.empty? }
        entries = items + skills.map { |actor, offered| offered.map { |skill| [[SKILL, skill.id, actor.id], skill] } }.flatten(1)
        why = greyed(entries)
        rows = []
        rows << { :heading => ITEMS_HEADING } unless items.empty?
        items.each { |entry, item| rows << row_of(entry, item, $game_party.item_number(item).to_s, why[entry]) }
        skills.each do |actor, offered|
          rows << { :heading => actor.name.to_s }
          offered.each do |skill|
            entry = [SKILL, skill.id, actor.id]
            cost = actor.skill_mp_cost(skill)
            rows << row_of(entry, skill, cost > 0 ? "#{cost} MP" : nil, why[entry])
          end
        end
        rows
      end

      # Tells whether an item or skill is offered: the menu may use it and it acts on allies, the user
      # or nobody, as the game's menu would use it.
      #
      # @param item [RPG::UsableItem] The item or skill.
      # @return [Boolean] Whether it is.
      def self.offered?(item)
        item.menu_ok? && (item.scope == NO_TARGET_SCOPE || item.for_friend?)
      end
      private_class_method :offered?

      # Asks the DLL why each offered entry is greyed.
      #
      # @param entries [Array<Array>] Each [entry, item or skill].
      # @return [Hash] The reason by entry; an entry that may be used is not in it.
      def self.greyed(entries)
        answers = Mod_Framework.bridge.call(GREYED_TOPIC, entries.map { |entry, item| [entry[0], plain_facts(entry, item)] })
        found = {}
        entries.each_with_index { |(entry, _item), place| found[entry] = answers[place] if answers.is_a?(Array) && answers[place] }
        found
      end
      private_class_method :greyed

      # Makes a row of the slot list.
      #
      # @param entry [Array] [kind, id, caster].
      # @param item [RPG::UsableItem] Its item or skill.
      # @param right [String, nil] What it says at its right: the count, or the MP cost.
      # @param why [String, nil] Why it is greyed, nil while it may be used.
      # @return [Hash] The row.
      def self.row_of(entry, item, right, why)
        row = { :text => item.name.to_s, :icon => item.icon_index, :data => entry }
        row[:right] = right if right
        row.merge!(:faint => true, :tooltip => why) if why
        row
      end
      private_class_method :row_of

      # Tells the row of the slot list the cursor starts on: the entry the slot holds.
      #
      # @param slot [Integer] The slot, from 1.
      # @param rows [Array<Hash>] The rows, "Empty slot" included.
      # @return [Hash, nil] The row.
      def self.start_row(slot, rows)
        rows.find { |row| row[:data] == @slots[slot - 1] } || rows.find { |row| row[:data] }
      end

      # Tells whether a slot holds something.
      #
      # @param slot [Integer] The slot, from 1.
      # @return [Boolean] Whether it does.
      def self.filled?(slot)
        !data_of(@slots[slot - 1]).nil?
      end

      # Lists the target list's rows: each party character with their face, name and HP, or MP for
      # what restores MP alone; a character it would do nothing for greyed with why.
      #
      # @param slot [Integer] The slot, from 1.
      # @return [Array<Hash>] The rows.
      def self.target_rows(slot)
        entry = @slots[slot - 1]
        item = data_of(entry)
        return [] unless item

        user = user_of(entry)
        mp = mp_only?(item)
        $game_party.members.map do |actor|
          works = user ? actor.item_test(user, item) : false
          value = mp ? "MP #{UI::Game.points_text(actor.mp, actor.mmp)}" : "HP #{UI::Game.points_text(actor.hp, actor.mhp)}"
          row = { :cells => [{ :avatar => { :character => actor, :shape => :box, :width => FACE_SIDE, :height => FACE_SIDE }, :text => actor.name.to_s },
                             { :text => value, :align => :end }], :data => [actor, works] }
          row.merge!(:disabled => true, :tooltip => "No effect on #{actor.name}.") unless works
          row
        end
      end

      # Tells whether an item or skill only restores MP, whose target list shows MP.
      #
      # @param item [RPG::UsableItem] The item or skill.
      # @return [Boolean] Whether it does.
      def self.mp_only?(item)
        codes = item.effects.map { |effect| effect.code }
        return true if MP_DAMAGE_TYPES.include?(item.damage.type)

        item.damage.type == 0 && codes.include?(RECOVER_MP_EFFECT) && !codes.include?(RECOVER_HP_EFFECT)
      end
      private_class_method :mp_only?

      # Names what a slot holds, the target list's title.
      #
      # @param slot [Integer] The slot, from 1.
      # @return [String] The item's or skill's name.
      def self.name_of(slot)
        item = data_of(@slots[slot - 1])
        item ? item.name.to_s : ""
      end

      # The slot list: the items and skills a slot can hold, beside the slot on the Bar's inner side.
      class SlotList < UI::Component
        # The slot, from 1.
        param :slot

        # The place it opens beside, see Quickslots.list_place.
        param :next_to

        # The side of that place it opens on.
        param :toward

        # The rows, read as it opens.
        state(:rows) { Quickslots.slot_rows(slot) }

        # The row the cursor stands on.
        state(:picked) { Quickslots.start_row(slot, (Quickslots.filled?(slot) ? [{ :text => EMPTY_ROW, :data => :empty }] : []) + rows) }

        # Describes the list.
        def render
          quickslots = Quickslots
          empty = quickslots.filled?(slot) ? [{ :text => EMPTY_ROW, :data => :empty }] : []
          dialog "Quickslot #{slot}", id: SLOT_LIST_ID, beside: next_to, side: toward, start: true, width: SLOT_LIST_WIDTH,
                                      movable: false, close_outside: true, if: :map_free do
            list(empty + rows, bind: :picked, most_rows: MOST_ROWS, autofocus: true, on_submit: ->(row) { quickslots.place(slot, row) }) unless empty.empty? && rows.empty?
            text(NOTHING, color: :dim) if rows.empty?
          end
        end
      end

      # The target list: the party characters a slot's item or skill acts on, beside the slot on the
      # Bar's inner side.
      class TargetList < UI::Component
        # The slot, from 1.
        param :slot

        # The place it opens beside, see Quickslots.list_place.
        param :next_to

        # The side of that place it opens on.
        param :toward

        # The rows, read as it opens.
        state(:rows) { Quickslots.target_rows(slot) }

        # The row the cursor stands on: the first character it would act on.
        state(:picked) { rows.find { |row| row[:data][1] } }

        # Describes the list.
        def render
          quickslots = Quickslots
          dialog quickslots.name_of(slot), id: TARGET_LIST_ID, beside: next_to, side: toward, start: true, width: TARGET_LIST_WIDTH,
                                           movable: false, close_outside: true, if: :map_free do
            list rows, bind: :picked, most_rows: MOST_ROWS, autofocus: true, cells: [nil, VALUE_WIDTH],
                       on_submit: ->(row) { quickslots.aim(slot, row[:data][0], true) }, on_refuse: ->(row) { quickslots.aim(slot, row[:data][0], false) }
          end
        end
      end

      # A slot on the Bar: a dark box that lights its edge under the pointer, holding the slot's face,
      # with its tooltip. A click uses it, a right click opens its slot list.
      class Quickslot < UI::Component
        # The slot, from 1.
        param :slot

        watch { Quickslots.serial }

        # Notes where the slot lies.
        def mounted
          Quickslots.view(slot, self)
        end

        # Forgets where the slot lay.
        def unmounted
          Quickslots.view(slot, nil)
        end

        # Describes the slot.
        def render
          quickslots = Quickslots
          number = slot
          dim, count, lines = quickslots.look(number)
          tooltip content: -> { lines.each { |line, faint| text line, color: faint ? :dim : :text } } do
            side = Bar.measure("slot")
            paper clickable: true, width: side, height: side, padding: 0, background: :field, border: :track, border_width: 1,
                  pulse: -> { quickslots.pulse(number) }, on_click: -> { quickslots.press(number, false) }, on_right_click: -> { quickslots.right_click(number) } do
              quickslot_face icon_index: quickslots.icon(number), key_label: quickslots.key(number), count_text: count, dimmed: !dim.nil?
            end
          end
        end
      end

      # The name of a keybind's key in the bottom right corner of a box, as a slot and a window button of
      # the Bar show it: small text in the theme's highlight color with a black outline, grey while the
      # box is dimmed.
      class KeyLabel < UI::Drawn
        # The key's name, empty for none.
        param :key_name, ""

        # Whether the box is dimmed.
        param :dimmed, false

        # The size of the key's text, and of a slot's count beside it.
        FONT_SIZE = 12

        # The pixels the key keeps free at each side of its room; a key too wide for the rest shows in
        # the tooltip alone, so a slot shows keys up to 20 px wide.
        INSET = 2

        # The theme's role the key takes, the Highlight of the Theme window.
        COLOR = :picked

        # Takes its whole room.
        #
        # @param width [Integer, nil] The room's width.
        # @param height [Integer, nil] The room's height.
        # @return [Array<Integer, nil>] The width and height.
        def measure(width, height)
          [width, height]
        end

        # Draws the key at the bottom right of its place.
        #
        # @param bitmap [Bitmap] The game's picture it draws on.
        # @param rect [Rect] Its place.
        def draw(bitmap, rect)
          KeyLabel.in_font(bitmap) { KeyLabel.write(bitmap, rect, key_name, dimmed) }
        end

        # Sets the picture's font to the key's for a block and back after it.
        #
        # @param bitmap [Bitmap] The picture.
        def self.in_font(bitmap)
          font = bitmap.font
          kept = [font.size, font.color.dup, font.outline, font.out_color.dup, font.bold]
          font.size = FONT_SIZE
          font.outline = true
          font.out_color = Color.new(0, 0, 0)
          font.bold = false
          yield
        ensure
          font.size, font.color, font.outline, font.out_color, font.bold = kept if kept
        end

        # Writes a key right-aligned at the bottom of a room, in the font in_font sets; nothing for no
        # key or one wider than the room less its insets.
        #
        # @param bitmap [Bitmap] The picture.
        # @param room [Rect] The room.
        # @param text [String] The key's name.
        # @param dimmed [Boolean] Whether the box is dimmed.
        def self.write(bitmap, room, text, dimmed)
          return if text.to_s.empty? || bitmap.text_size(text).width > room.width - 2 * INSET

          bitmap.font.color = UI.color_now(dimmed ? :dim : COLOR)
          bitmap.draw_text(room.x, room.y + room.height - FONT_SIZE, room.width - INSET, FONT_SIZE, text, 2)
        end
      end

      # What a slot shows inside its box: the icon at 1:1, the key at the bottom right, an item's count
      # at the top right, greyed while the slot is dimmed.
      class QuickslotFace < UI::Drawn
        # The IconSet index, nil for an empty slot.
        param :icon_index, nil

        # The key's name, empty for none.
        param :key_label, ""

        # The count, nil for none.
        param :count_text, nil

        # Whether the slot is dimmed.
        param :dimmed, false

        # The icons' side and how many stand in a row of the IconSet.
        ICON_SIDE = 24
        ICONS_PER_ROW = 16

        # The opacity of a dimmed icon.
        DIM_OPACITY = 128

        # Takes the icon's size inside the slot's border.
        #
        # @param _width [Integer, nil] The room's width.
        # @param _height [Integer, nil] The room's height.
        # @return [Array<Integer>] The width and height.
        def measure(_width, _height)
          [ICON_SIDE, ICON_SIDE]
        end

        # Draws the icon, the key and the count.
        #
        # @param bitmap [Bitmap] The game's picture it draws on.
        # @param rect [Rect] Its place, 1 px inside the slot's border.
        def draw(bitmap, rect)
          if icon_index
            sheet = Cache.system("Iconset")
            source = Rect.new(icon_index % ICONS_PER_ROW * ICON_SIDE, icon_index / ICONS_PER_ROW * ICON_SIDE, ICON_SIDE, ICON_SIDE)
            bitmap.blt(rect.x, rect.y, sheet, source, dimmed ? DIM_OPACITY : 255)
          end
          KeyLabel.in_font(bitmap) do
            KeyLabel.write(bitmap, Rect.new(rect.x, rect.y, ICON_SIDE, ICON_SIDE), key_label, dimmed)
            if count_text
              bitmap.font.color = dimmed ? UI.color_now(:dim) : Color.new(255, 255, 255)
              bitmap.draw_text(rect.x, rect.y, ICON_SIDE - 1, KeyLabel::FONT_SIZE, count_text, 2)
            end
          end
        end
      end

      # Defines the slots' keybinds, Quickslot 1 to 10, under UI Additions.
      def self.install
        HOTKEYS.each_with_index do |action, place|
          Hotkeys.define(action, :key => KEYS[place], :name => "#{Additions::GROUP}Quickslot #{place + 1}",
                                 :help => "The keybind that uses quickslot #{place + 1} on the Bar, on the map.", :log => self)
        end
      end

      # Forgets the list open at a slot, which F12 closed without telling it.
      def self.forget_list
        @list = nil
        @closing = nil
      end

      Run.on_start(LOG_TAG, :dll => true) { Mod_Framework::Additions::Quickslots.install }
      Run.on_reset(LOG_TAG) { Mod_Framework::Additions::Quickslots.forget_list }
    end
  end
end
