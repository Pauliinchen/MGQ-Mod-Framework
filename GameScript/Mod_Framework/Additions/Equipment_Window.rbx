#----------------------------------------------------------------
#  Equipment_Window.rbx
#
#  Changelog:
#      Paulinchen  2026-12-21: Moved into the Mod Framework's UI Additions, whose Equip Command row it follows, without a version gate
#      Paulinchen  2026-12-02: Read the socket and the colors of the gem dialog once per render
#                            - Asked the framework whether the socket holds the gem after a gem set
#                            - Read the filters and the search of the item and gem lists once per render
#                            - Asked the framework whether a socket holds a gem instead of a copy of its check
#      Paulinchen  2026-11-18: Floated the window over the map at the size its pages need, the same at every UI Size
#                            - Titled the window Equipment and showed the character's name and level over the slot list
#                            - Named the Mod Framework as its requirement in its code
#      Paulinchen  2026-11-16: Greyed Optimize, Clear, Change and Change gem while a mod shows the character only to look at
#      Paulinchen  2026-11-15: Followed the keybinds Previous Page, Next Page, Favorite and Show Only Favorites of the game's Menu
#                            - Answered to the game hotkeys of the equip screen, so a character switch or a favorite key the player moved is moved here too
#                            - Kept the game's equip screen on a Mod Framework older than 0.2.0
#                            - Split the code into short, plainly named parts for the tutorial, without changing what it does
#      Paulinchen  2026-11-11: Took a socket's pick through on_submit, the framework's one name for taking a choice
#                            - Kept the game's equip screen on a Mod Framework older than 0.1.1
#      Paulinchen  2026-11-10: Named Tab in the hotkey help of the slot list while the details show, and confirm on the Gems tab's lines
#      Paulinchen  2026-11-09: Sized the item list by opener_size, a documented call of the framework
#                            - Drew a gem's tooltip as before: each effect line wrapped on its own, the name narrowed beside its elements
#                            - Built every screen from the framework's general parts and its readers of the game's data
#                            - Carried the window's own gear changes: equip, Optimize, Clear, favorites and gems
#                            - Showed a weapon's elements in one chip after the item's name
#                            - Prefixed every id of the window with ew_
#                            - Showed the hotkey help under the pages, naming the keys of the part in focus
#                            - Named a gamepad's shoulders as the tab step while the details show two or more tabs
#      Paulinchen  2026-11-08: Removed the G hotkey, so the window opens only in place of the game's equip screen
#      Paulinchen  2026-11-05: Built the stats, the item's head, its gems, its summary and its details from the gear components
#                              of UI::Equip
#                            - Rewrote the window as a component of the framework's UI layer
#      Paulinchen  2026-11-04: Named the button row and the stats for other mods' changes, and let them read the
#                              character and the item shown
#      Paulinchen  2026-10-30: Stopped loading the framework by hand
#      Paulinchen  2026-10-29: Created
#
#----------------------------------------------------------------

# An equipment window that replaces the game's equip screen, part of the Mod Framework's UI
# Additions. It is the modders' example of a whole mod on the framework's UI layer: every screen is
# built from the framework's general parts and its readers of the game's data, and the window
# changes the gear itself through the game's own methods.
module Equipment_Window
  # Short name for the framework's UI module.
  UI = Mod_Framework::UI

  # Characters outside ASCII, built from their code points so the file itself stays ASCII.
  RIGHT_ARROW = [0x2192].pack('U')
  LEFT_ARROW = [0x2190].pack('U')
  MIDDLE_DOT = [0xB7].pack('U')

  # The link that slides the details in.
  DETAILS = "Details #{RIGHT_ARROW}"

  # The link that slides the details out.
  BACK = "#{LEFT_ARROW} Back"

  # The last line of a summary that is cut off while the details are out of view.
  MORE_DETAILS = "+%d more #{MIDDLE_DOT} #{DETAILS}"

  # The text of an empty slot.
  NOTHING_TEXT = "Nothing equipped"

  # The tooltip of the Optimize button.
  OPTIMIZE_TIP = "Equip the strongest items in every slot that can change"

  # The tooltip of the Clear button.
  CLEAR_TIP = "Take off everything in the slots that can change"

  # The last tooltip line of a gem in the summary: how to change it.
  CLICK_TEXT = "Click to change"

  # The last tooltip line of a gem on the Gems tab: how to change it.
  CONFIRM_TEXT = "Confirm or click to change"

  # The last tooltip line of a gem whose slot is fixed.
  FIXED_TEXT = "Fixed: gems cannot change"

  # Tooltip of Optimize and Clear and last tooltip line of a gem while the character is shown only
  # to look at.
  LOOK_TEXT = "Only to look at."

  # Why the log says a change was refused while the character is shown only to look at.
  LOOK_REFUSAL = "the character is shown only to look at"

  # What the key help says each key does.
  KEY_TEXTS = {
    change: "Change",
    character: "Character",
    next_tab: "Next tab",
    tabs: "Tabs",
    close: "Close",
    back: "Back",
    search: "Search",
    list: "Back to the list",
    filter: "Filter",
    colors: "Colors",
    gem: "Change gem"
  }

  # The other texts the window shows, by what they say.
  TEXTS = {
    equipped: "Equipped",
    remove: "Remove",
    remove_note: "Leaves the slot empty",
    selected: "Selected",
    nothing_selected: "Nothing selected",
    gem_words: ["gem", "gems"],
    gem_count: "#{MIDDLE_DOT} %s",
    empty_socket: "Empty socket",
    empty_line: "Empty",
    socket: "Socket %d of %d",
    no_effects: "None",
    now: "Now",
    after: "After",
    no_change: "No change",
    pick: "Pick a gem",
    no_gems: "No gems in the bag",
    search: "Search by name",
    favorites: "Favorites",
    clear: "Clear",
    no_items: "No items for this slot",
    no_item: "No item matches",
    no_gem: "No gem matches",
    gem_title: "%s: Socket %d",
    color_tip: "%s gems",
    fixed: "the gems of %s of %s cannot change",
    basic: "Basic",
    other: "Other",
    info: "Info",
    gems_tab: "Gems %s",
    set: "Set",
    base_stats: "Base Stats",
    special_effects: "Special Effects"
  }

  # The game hotkeys Previous Page and Next Page, which switch the character as on the game's equip
  # screen.
  CHARACTER_HOTKEYS = [:game_previous_page, :game_next_page]

  # The game hotkey Favorite, which marks a favorite as in the game's item lists.
  FAVORITE_HOTKEY = :game_favorite

  # The game hotkey Show Only Favorites, which shows only the favorites as in the game's item lists.
  FILTER_HOTKEY = :game_show_only_favorites

  # What joins the parts of the line under an item's name.
  JOIN = " #{MIDDLE_DOT} "

  # The window's size in UI pixels, the same at every UI Size: two pages of 302 side by side and the
  # character's art 144 high. At UI Size Large it fills the screen.
  WINDOW_SIZE = [640, 480]

  # The least size of the dialogs, which take the window's place and size: the window at its least
  # height.
  DIALOG_SIZE = [640, 400]

  # What the log says when the game did not take a change.
  NOT_TAKEN = "the game did not take it"

  # Writes a line into the framework's log, after the window's name.
  #
  # @param line [String] The line.
  def self.log(line)
    Mod_Framework.log("Equipment Window: #{line}")
  end

  # Puts an item into a slot, or takes its item out, through the game's change_equip. Plays the
  # equip sound, or the buzzer when the slot is fixed or the game refused it.
  #
  # @param actor [Game_Actor] The character.
  # @param slot [Integer] The slot.
  # @param item [RPG::EquipItem, Symbol, nil] The item; nil or UI::Game::REMOVE takes it out.
  # @param quiet [Boolean] Whether it plays no sound and logs nothing, as inside Optimize.
  # @return [Boolean] Whether the game took the change.
  def self.equip(actor, slot, item, quiet = false)
    item = nil if item == UI::Game::REMOVE
    taken = actor.equip_change_ok?(slot) ? change_slot(actor, slot, item) : false
    return taken if quiet

    log_equip(actor, slot, item, taken)
    if taken
      Sound.play_equip
    else
      Sound.play_buzzer
    end
    taken
  end

  # Runs the game's Optimize, then puts into each slot it changed the item that raises the
  # character's stats most.
  #
  # The game judges an item by its own parameters alone, which can pick an item that raises the
  # character's stats less.
  #
  # @param actor [Game_Actor] The character.
  def self.optimize(actor)
    Sound.play_equip
    logging_slots(actor, "Optimize") do
      before = actor.equips.dup
      actor.optimize_equipments
      actor.equips.each_index do |slot|
        equip_strongest(actor, slot) unless actor.equips[slot].equal?(before[slot])
      end
    end
  end

  # Takes off everything in the slots that can change, as the game's Clear does.
  #
  # @param actor [Game_Actor] The character.
  def self.clear(actor)
    Sound.play_equip
    logging_slots(actor, "Clear") { actor.clear_equipments }
  end

  # Marks an item a favorite or takes the mark away, as the game's item lists do.
  #
  # @param item [RPG::BaseItem] The item.
  def self.toggle_favorite(item)
    return unless $game_party.respond_to?(:set_favorite_item)

    $game_party.set_favorite_item(item)
    name = UI::Game.item_ref(item)
    log("Favorite: #{name} #{UI::Game.favorite?(item) ? 'marked' : 'unmarked'}")
  end

  # Puts a gem into a socket of the item in a character's slot, or empties the socket, as the
  # game's gem screen does. Plays the equip sound, or the buzzer when the game refused it.
  #
  # @param actor [Game_Actor] The character.
  # @param slot [Integer] The slot.
  # @param socket [Integer] The socket, from 0.
  # @param gem [RPG::Item, nil] The gem, nil to empty the socket.
  # @return [Boolean] Whether the game took the change.
  def self.change_gem(actor, slot, socket, gem)
    item = UI::Equip.item(actor, slot)
    where = "socket #{socket + 1}"
    what = gem ? "#{UI::Game.item_name(gem)} into #{where}" : "the gem out of #{where}"
    why = UI::Equip.gem_preview(item, socket, gem, :actor => actor, :slot => slot)[:refusal]
    why ||= gem ? put_gem(item, socket, gem) : take_gem_out(item, socket)
    if why
      log("Gems refused: #{what} of #{UI::Game.item_ref(item)}: #{why}")
      Sound.play_buzzer
    else
      log("Gems: #{what} of #{UI::Game.item_ref(item)}")
      Sound.play_equip
    end
    why.nil?
  end

  # Changes a slot's item through the game. The game took it when the slot then holds the item,
  # or any item other than the one before; for no item, when the slot is empty.
  #
  # @param actor [Game_Actor] The character.
  # @param slot [Integer] The slot.
  # @param item [RPG::EquipItem, nil] The item, nil to take it out.
  # @return [Boolean] Whether the game took the change.
  def self.change_slot(actor, slot, item)
    before = actor.equips[slot]
    actor.change_equip(slot, item)
    after = actor.equips[slot]
    return after.nil? if item.nil?

    !after.nil? && (after.equal?(item) || !after.equal?(before))
  end

  # Logs an equip or why it was refused.
  #
  # @param actor [Game_Actor] The character.
  # @param slot [Integer] The slot.
  # @param item [RPG::EquipItem, nil] The item, nil for none.
  # @param taken [Boolean] Whether the game took it.
  def self.log_equip(actor, slot, item, taken)
    what = item ? UI::Game.item_ref(item) : "nothing"
    change = "#{UI::Game.actor_ref(actor)}, #{UI::Game.slot_name(actor, slot)}: #{what}"
    return log("Equip for #{change}") if taken

    why = actor.equip_change_ok?(slot) ? NOT_TAKEN : "the slot is fixed"
    log("Equip refused for #{change}: #{why}")
  end

  # Puts a gem into a socket through the game's socketing. The game took it when the socket then
  # holds the gem.
  #
  # @param item [RPG::EquipItem] The item.
  # @param socket [Integer] The socket, from 0.
  # @param gem [RPG::Item] The gem.
  # @return [String, nil] Why the game did not take it, nil when it did.
  def self.put_gem(item, socket, gem)
    socketed = $game_party.create_socket_item(item) do |socket_item|
      socket_item.change_stone(socket, gem)
    end
    UI::Equip.same_gem?(UI::Equip.sockets(socketed)[socket], gem) ? nil : NOT_TAKEN
  end

  # Takes the gem out of a socket through the game's socketing.
  #
  # @param item [RPG::EquipItem] The item.
  # @param socket [Integer] The socket, from 0.
  # @return [String, nil] Why the game did not take it, nil when it did.
  def self.take_gem_out(item, socket)
    item.change_stone(socket, nil)
    UI::Equip.sockets($game_party.restore_socket_item(item))[socket].nil? ? nil : NOT_TAKEN
  end

  # Runs a command on a character's gear and logs the slots before and after.
  #
  # @param actor [Game_Actor] The character.
  # @param command [String] The command's name.
  def self.logging_slots(actor, command)
    before = slot_list(actor)
    yield
    log("#{command} for #{actor.name}: before #{before}; after #{slot_list(actor)}")
  end

  # Tells each slot's name and item, for the log.
  #
  # @param actor [Game_Actor] The character.
  # @return [String] The slots, such as "Right Hand Sword, Left Hand -".
  def self.slot_list(actor)
    actor.equips.each_with_index.map do |item, slot|
      "#{UI::Game.slot_name(actor, slot)} #{item ? UI::Game.item_name(item) : '-'}"
    end.join(", ")
  end

  # Puts into a slot the item that raises the character's stats most; the worn item wins a tie.
  #
  # @param actor [Game_Actor] The character.
  # @param slot [Integer] The slot.
  def self.equip_strongest(actor, slot)
    worn = actor.equips[slot]
    items = UI::Equip.item_rows(actor, slot).map { |row| row[:item] }.compact.uniq
    return if items.empty?

    candidates = [worn] + items
    empty, *stats = UI::Equip.stats_with(actor, slot, [nil] + candidates)
    best = candidates.each_with_index.max_by { |_item, place| strength(stats[place], empty) }[0]
    equip(actor, slot, best, true) unless best.equal?(worn)
  end

  # Sums a character's stats with an item, each as a share of its value with the slot empty, so a
  # stat counts by its change and not its size.
  #
  # @param stats [Array<Integer>] The stats with the item.
  # @param empty [Array<Integer>] The stats with the slot empty.
  # @return [Float] The sum.
  def self.strength(stats, empty)
    stats.zip(empty).inject(0.0) { |sum, (value, without)| sum + value.to_f / [without, 1].max }
  end
  private_class_method :change_slot, :log_equip, :put_gem, :take_gem_out, :logging_slots,
                       :slot_list, :equip_strongest, :strength

  # The parts the window and its dialogs share: an item's head, its gems and what it adds. Its
  # methods run inside the component that includes it, so they write parts like a render does.
  module Parts
    # The room between two halves, 4 px a unit.
    SIDE_SPACING = 3

    # The room between a gem cell's slots and its note, 4 px a unit.
    SOCKET_SPACING = 2

    # The game's escape codes in an effect line, left out where the lines sort.
    ESCAPE_CODE = /\\[A-Za-z]+(\[[^\]]*\])?/

    # Describes two halves side by side, each as wide as the other.
    #
    # @param options [Hash] More params of their row.
    def halves(options = {}, &block)
      stack({ row: true, spacing: SIDE_SPACING }.merge(options), &block)
    end

    # Tells an item's name and the game's color for it.
    #
    # @param item [RPG::BaseItem] The item.
    # @return [Array] The name and the color, nil for the plain text color.
    def item_look(item)
      color = UI::Game.item_color(item)
      [UI::Game.item_name(item), color == 0 ? nil : color]
    end

    # Describes an icon with a name after it in the small font.
    #
    # @param mark [Integer, nil] The icon, nil for none.
    # @param name [String] The name.
    # @param color [Symbol, Integer, nil] Its color.
    # @param options [Hash] More params of their row, such as key:.
    def named(mark, name, color, options = {})
      stack({ row: true, spacing: 0.5 }.merge(options)) do
        icon mark if mark
        text name, typo: :body2, color: color, align: :center
      end
    end

    # Tells the chip of the elements an item strikes with, their names in its tooltip.
    #
    # @param item [RPG::EquipItem, nil] The item.
    # @return [Proc, nil] The markup, nil without elements.
    def elements_chip(item)
      elements = UI::Equip.elements(item)
      return nil if elements.empty?

      icons = elements.map { |element| element[:icon] }
      names = elements.map { |element| element[:name] }.join(", ")
      -> { chip_set { chip icons: icons, tooltip: names } }
    end

    # Describes an item's header: its icon, its name in its color with its elements' chip after it,
    # and a line under it. Without an item the empty text, dim, stands for the name.
    #
    # @param item [RPG::EquipItem, nil] The item.
    # @param subtitle [String] The line under the name.
    # @param options [Hash] :empty (the text without an item) and more params of the header.
    def item_head(item, subtitle, options = {})
      title, color = item ? item_look(item) : [options[:empty].to_s, :dim]
      params = {
        title_color: color,
        icon: item && item.icon_index,
        subtitle: subtitle,
        title_after: elements_chip(item)
      }
      header title, params.merge(options.reject { |name, _value| name == :empty })
    end

    # Tells a slot per socket, a gem's with its tooltip, kept while the gems and notes stay the same.
    #
    # @param gems [Array<RPG::Item, nil>] A gem or nil per socket.
    # @param notes [Array, nil] Per socket the note ending its tooltip, a text and its color.
    # @return [Array<Hash, nil>] The slots, nil for an empty socket.
    def socket_slots(gems, notes = nil)
      memo(gems, notes) do
        gems.each_with_index.map do |gem, place|
          note = notes && notes[place]
          gem && { icon: gem.icon_index, tooltip: -> { gem_tip(gem, place, gems.size, note) } }
        end
      end
    end

    # Describes a gem's tooltip: its name and elements, its socket, what it adds and a note.
    #
    # @param gem [RPG::Item] The gem.
    # @param place [Integer] Its socket, from 0.
    # @param count [Integer] The item's sockets.
    # @param note [Array, nil] The note's text and color.
    def gem_tip(gem, place, count, note)
      info = UI::Equip.gem_info(gem)
      name, color = item_look(gem)
      no_stats = info[:stats].flatten.empty?
      stack spacing: 1 do
        stack row: true, spacing: 0.5 do
          icon gem.icon_index
          text name, typo: :subtitle1, color: color, align: :center, fit: :narrow
          info[:elements].each do |element|
            icon element[:icon], tooltip: element[:name], key: element[:id], margin: [0, 0, 0, 0.5]
          end
        end
        socket_line = format(TEXTS[:socket], place + 1, count)
        text socket_line, typo: :body2, color: :dim, padding: [0, 0, 0, UI::ICON_STEP / 4.0]
        text UI::Equip::NOTHING_TEXT, typo: :body2, color: :dim if no_stats && info[:effects].empty?
        stats_block(info[:stats], dense: false) unless no_stats
        tip_lines(info[:effects]).each { |line| text line, typo: :body2, escapes: true, wrap: true }
        text note[0], typo: :body2, color: note[1], wrap: true if note
      end
    end

    # Tells the effect lines of a gem one after another, each group's sorted by its text without
    # escape codes, ignoring case.
    #
    # @param effects [Array<Hash>] Its groups, see UI::Equip.effects.
    # @return [Array<String>] The lines.
    def tip_lines(effects)
      effects.map do |group|
        ordered = group[:lines].each_with_index.sort_by do |line, place|
          [line.gsub(ESCAPE_CODE, "").downcase, place]
        end
        ordered.map { |line, _place| line }
      end.flatten
    end

    # Describes the stats an item adds: the parameters over the rates, a line between them.
    #
    # @param rows [Array<Array<Hash>>] The rows of the parameters and of the rates.
    # @param options [Hash] :before (the rows to judge them against) and :dense.
    def stats_block(rows, options = {})
      basic, rates = rows
      before = options[:before] || []
      dense = options.fetch(:dense, true)
      stack spacing: 0 do
        stat_grid basic, before: before[0], columns: 2, size: :small, dense: dense unless basic.empty?
        divider unless basic.empty? || rates.empty?
        stat_grid rates, before: before[1], columns: 2, size: :small, dense: dense unless rates.empty?
      end
    end

    # Describes what an item adds: its stats, then its effect lines, or a line that it adds nothing.
    #
    # @param rows [Array<Array<Hash>>] The rows of its parameters and of its rates.
    # @param effects [Array] Its effect lines, see UI::Equip.effects.
    # @param options [Hash] :before (see stats_block) and more params of its lines.
    def item_body(rows, effects, options = {})
      no_stats = rows.flatten.empty?
      stats_block(rows, before: options[:before]) unless no_stats
      empty_text = no_stats && effects.empty? ? UI::Equip::NOTHING_TEXT : nil
      line_params = { columns: :room, sort: true, titles: false, escapes: true, empty: empty_text }
      lines effects, line_params.merge(options.reject { |name, _value| name == :before })
    end

    # Describes a dialog in the window's place: a search beside the block's filter, the list, the
    # comparison under it and the hotkey help.
    #
    # @param title [String] The title.
    # @param name [String] What the ids of the dialog and its list are named after, such as "item".
    # @param options [Hash] :gate (its if:), :list and :compare (lambdas of markup), :keys (its
    #   key_help's params).
    def picker(title, name, options)
      frame = { id: :"ew_#{name}_dialog", cover: true, min_size: DIALOG_SIZE }
      frame[:if] = options[:gate] if options[:gate]
      dialog title, frame do
        stack row: true do
          text_field bind: :search,
                     placeholder: TEXTS[:search],
                     max_length: 30,
                     steer: :"ew_#{name}_list",
                     grow: 1
          yield
        end
        options[:list].call
        divider
        options[:compare].call
        key_help options[:keys]
      end
    end

    # Tells whether an item's name holds a search, ignoring case.
    #
    # @param item [RPG::BaseItem] The item.
    # @param words [String] The search in lowercase, read once per render.
    # @return [Boolean] Whether it does.
    def searched?(item, words)
      words.empty? || lowercase_name(item).include?(words)
    end

    # Tells an item's name in lowercase, kept per item while the dialog is open.
    #
    # The list asks its filter about every item on every render and a name lowered anew there
    # would make a String per item each time.
    #
    # @param item [RPG::BaseItem] The item.
    # @return [String] The name.
    def lowercase_name(item)
      (@lowercase_names ||= {})[item] ||= UI::Game.item_name(item).downcase
    end
  end

  # The worn item set against another, side by side as the game's equip screen sets them: headers,
  # gems with what the equip does with each, stats judged against the worn item's and effect lines.
  # Short of room it folds step by step: the effect lines take one row, the gems become a count
  # after each header's line, the headers take one row.
  class Compare < UI::Component
    include Parts

    # The compact step that puts the effect lines in one row.
    STEP_LINES = 1

    # The compact step that turns the gems into a count after each header's line.
    STEP_GEMS = 2

    # The compact step that puts the headers in one row.
    STEP_HEADER = 3

    # How opaque the star of an item that is no favorite draws.
    STAR_OFF_OPACITY = 96

    # The gem count's share of the room its header's line leaves, so it shows only where it fits.
    COUNT_GROW = 99

    # The character.
    param :actor

    # The slot, from 0.
    param :slot

    # The row of UI::Equip.item_rows set against the worn item, or its item; nil for none yet.
    param :picked, nil

    # Describes the comparison: the headers, the gems and the stats with the effect lines, each
    # row as two halves.
    def render
      worn = UI::Equip.item(actor, slot)
      chosen = picked.is_a?(Hash) ? picked[:data] : picked
      removing = chosen == UI::Game::REMOVE
      item = removing ? nil : chosen
      after = UI::Equip.gems_after(worn, item)
      compared = UI::Equip.compare(worn, item, :gems => after[:gems])
      worn_gems = worn_side_gems(worn, after)
      picked_gems = picked_side_gems(item, after)
      stack spacing: 1 do
        halves do
          worn_head(worn, worn_gems)
          picked_head(item, removing, picked_gems)
        end
        if worn_gems || picked_gems
          halves(compact: { STEP_GEMS => { visible: false } }) do
            gem_cell(worn_gems)
            gem_cell(picked_gems)
          end
        end
        halves do
          against = worn && compared[:worn]
          side_body(worn, nil, compared[:worn], compared[:shared], nil, !worn.nil?)
          side_body(item, after[:gems], compared[:item], compared[:shared], against, item || removing)
        end
      end
    end

    private

    # Tells the worn side's gems: those it holds, with what the equip does with each.
    #
    # @param worn [RPG::EquipItem, nil] The worn item.
    # @param after [Hash] What the equip does with the gems, see UI::Equip.gems_after.
    # @return [Hash, nil] :gems, :notes and :note; nil for an item without sockets.
    def worn_side_gems(worn, after)
      return nil unless UI::Equip.socketed?(worn)

      { gems: UI::Equip.sockets(worn), notes: after[:worn_notes], note: after[:worn_note] }
    end

    # Tells the picked side's gems: those it holds after the equip, with where each comes from.
    #
    # @param item [RPG::EquipItem, nil] The item picked.
    # @param after [Hash] What the equip does with the gems, see UI::Equip.gems_after.
    # @return [Hash, nil] :gems, :notes and :note; nil for an item without sockets.
    def picked_side_gems(item, after)
      return nil unless UI::Equip.socketed?(item)

      { gems: after[:gems], notes: after[:item_notes], note: after[:item_note] }
    end

    # Describes the worn side's header: the worn item, or that nothing is equipped.
    #
    # @param worn [RPG::EquipItem, nil] The worn item.
    # @param gems [Hash, nil] The side's gems, see worn_side_gems.
    def worn_head(worn, gems)
      return side_head(nil, [TEXTS[:equipped]], nil, NOTHING_TEXT) unless worn

      side_head(worn, [TEXTS[:equipped], UI::Game.type_name(worn)], gems)
    end

    # Describes the picked side's header: the item with its star, the remove row's, or nothing picked.
    #
    # @param item [RPG::EquipItem, nil] The item picked.
    # @param removing [Boolean] Whether the worn item comes out.
    # @param gems [Hash, nil] The side's gems, see picked_side_gems.
    def picked_head(item, removing, gems)
      if item
        return side_head(item, [TEXTS[:selected], UI::Game.type_name(item)], gems, nil, star(item))
      end
      return side_head(nil, [TEXTS[:remove_note]], nil, TEXTS[:remove]) if removing

      side_head(nil, [TEXTS[:selected]], nil, TEXTS[:nothing_selected])
    end

    # Describes a side's header in its half.
    #
    # @param item [RPG::EquipItem, nil] The item.
    # @param parts [Array<String>] The parts of the line under the name.
    # @param gems [Hash, nil] The side's gems, see worn_side_gems.
    # @param empty [String, nil] What stands for the name without an item.
    # @param trailing [Proc, nil] The markup at the end of the name's row, such as the star.
    def side_head(item, parts, gems, empty = nil, trailing = nil)
      line = parts.map { |part| part.to_s }.reject { |part| part.empty? }.join(JOIN)
      stack width: 0, grow: 1 do
        item_head(item, line,
                  empty: empty,
                  note: gem_count(gems),
                  trailing: trailing,
                  compact: { STEP_HEADER => { dense: true } })
      end
    end

    # Tells the markup of a side's gem count after its header's line, such as "· 3 gems", whose
    # tooltip lists each gem with what the equip does with it, then the side's note. The count
    # shows only in the compact step that hides the gem cells.
    #
    # @param gems [Hash, nil] The side's gems, see worn_side_gems.
    # @return [Proc, nil] The markup, nil without gems or a note to tell.
    def gem_count(gems)
      return nil unless gems

      held = gems[:gems].each_with_index.select { |gem, _place| gem }
      listed = held.map { |gem, place| [gem, gems[:notes][place]] }
      return nil if listed.empty? && gems[:note].nil?

      count = format(TEXTS[:gem_count], UI.counted(listed.size, *TEXTS[:gem_words]))
      lambda do
        tooltip content: -> { gems_tip(listed, gems[:note]) },
                visible: false,
                width: 0,
                grow: COUNT_GROW,
                compact: { STEP_GEMS => { visible: true } } do
          text [count, ""], typo: :body2, color: :dim
        end
      end
    end

    # Describes the tooltip of a gem count: each gem with its note under it, then the side's note.
    #
    # @param listed [Array<Array>] Each gem and its note, a text and its color, or nil.
    # @param note [Array, nil] The side's note, a text and its color.
    def gems_tip(listed, note)
      stack spacing: 1 do
        listed.each_with_index do |(gem, gem_note), place|
          named(gem.icon_index, *item_look(gem), key: place)
          text gem_note[0], typo: :body2, color: gem_note[1], wrap: true, key: place if gem_note
        end
        text note[0], typo: :body2, color: note[1], wrap: true if note
      end
    end

    # Tells the markup of the star after the picked item's header: lit while it is a favorite,
    # and a click marks it or takes the mark away.
    #
    # @param item [RPG::EquipItem] The item picked.
    # @return [Proc, nil] The markup, nil in a game without favorites.
    def star(item)
      return nil unless UI::Game.favorite_icon

      on = UI::Game.favorite?(item)
      lambda do
        icon UI::Game.favorite_icon,
             opacity: on ? nil : STAR_OFF_OPACITY,
             tooltip: UI::Game.favorite_text(on),
             on_click: -> { Equipment_Window.toggle_favorite(item) }
      end
    end

    # Describes a side's gem slots with their note beside them, or under them without room.
    #
    # @param gems [Hash, nil] The side's gems, see worn_side_gems; nil for an empty half.
    def gem_cell(gems)
      stack row: true, spacing: SOCKET_SPACING, wrap: true, width: 0, grow: 1 do
        if gems
          slot_row socket_slots(gems[:gems], gems[:notes]),
                   empty_icon: UI::Game.empty_socket_icon,
                   empty_tooltip: TEXTS[:empty_socket]
          text gems[:note][0], typo: :body2, color: gems[:note][1], align: :center if gems[:note]
        end
      end
    end

    # Describes a side's stats and effect lines, those both items share left out.
    #
    # @param item [RPG::EquipItem, nil] The side's item.
    # @param gems [Array<RPG::Item, nil>, nil] Its gems after the equip, nil for those it holds.
    # @param rows [Array<Array<Hash>>] The rows of its parameters and of its rates.
    # @param shared [Array<String>] The effect lines both items have.
    # @param against [Array<Array<Hash>>, nil] The worn side's rows to judge them against.
    # @param shown [Boolean] Whether the side shows anything.
    def side_body(item, gems, rows, shared, against, shown)
      stack spacing: 1, width: 0, grow: 1 do
        if shown
          effects = UI::Equip.effects(item, :gems => gems, :shared => shared, :actor => actor)
          item_body(rows, effects, before: against, compact: { STEP_LINES => { most_rows: 1 } })
        end
      end
    end
  end

  # The dialog that changes the item in a slot, as the game's equip list does: a search and a Filter
  # over the items in two columns, the worn item set against the one under the cursor. D (the game's
  # Z) opens the Filter, S (its Y) marks a favorite; a pick equips the item and closes the dialog.
  class ItemDialog < UI::Component
    include Parts

    # The rows the list shows in a dialog of the least height.
    LEAST_ROWS = 6

    # The list shows MORE_ROWS more rows per MORE_ROWS_HEIGHT px the dialog is higher, so the
    # comparison keeps about half the room.
    MORE_ROWS = 3
    MORE_ROWS_HEIGHT = 80

    # The value of the Filter's favorites entry.
    FAVORITES = :favorites

    # The character.
    param :actor

    # The slot, from 0.
    param :slot

    # Whether the Filter keeps the favorites only as it opens.
    param :favorites, false

    # Whether the Filter keeps the favorites only, each time that changes.
    event :favorites

    # What the search holds.
    state :search, ""

    # The values of the Filter's entries that are on.
    state(:filters) { favorites ? [FAVORITES] : [] }

    # The row under the list's cursor: the first item's as it opens.
    state(:row) { UI::Equip.item_rows(actor, slot).find { |entry| entry[:item] } }

    # Whether the Filter's menu is open.
    state :menu_open, false

    # Whether a field types, which names other keys in the key help.
    watch { UI.typing? }

    # Describes the dialog: the search and the Filter, the item list and the comparison.
    def render
      rows = UI::Equip.item_rows(actor, slot)
      types = UI::Game.type_filters(rows)
      tallest = UI::Equip.room(rows, UI::Equip.item(actor, slot)).map { |item| { picked: item } }
      picker UI::Game.slot_name(actor, slot), "item",
             list: -> { item_list(rows) },
             compare: -> { item_compare(tallest) },
             keys: { entries: key_entries, auto: !menu_open } do
        filter_menu(rows, types)
      end
    end

    private

    # Describes the Filter: Favorites, then a type per type of the slot's items while there are
    # two or more.
    #
    # @param rows [Array<Hash>] The list's rows.
    # @param types [Array<Hash>] The types, see UI::Game.type_filters.
    def filter_menu(rows, types)
      select placeholder: KEY_TEXTS[:filter],
             bind: :filters,
             multi: true,
             clear_text: TEXTS[:clear],
             steer: :ew_item_list,
             button: FILTER_HOTKEY,
             id: :ew_item_filter,
             on_change: ->(values) { emit(:favorites, values.include?(FAVORITES)) },
             on_open: -> { self.menu_open = true },
             on_close: -> { self.menu_open = false } do
        no_favorites = rows.none? { |entry| UI::Game.favorite?(entry[:item]) }
        select_item TEXTS[:favorites],
                    value: FAVORITES,
                    icon: UI::Game.favorite_icon,
                    disabled: no_favorites
        if types.size > 1
          types.each { |type| select_item type[:text], value: type[:value], key: type[:value] }
        end
      end
    end

    # Describes the item list in two columns, which the Filter and the search narrow.
    #
    # @param rows [Array<Hash>] Its rows, see UI::Equip.item_rows.
    def item_list(rows)
      list rows,
           id: :ew_item_list,
           bind: :row,
           columns: 2,
           spacing: 6,
           most_rows: least_rows,
           autofocus: true,
           filter: row_filter,
           no_match: TEXTS[:no_item],
           empty: TEXTS[:no_items],
           on_submit: ->(picked) { pick(picked) },
           on_button: list_buttons,
           button_help: list_button_help
    end

    # Describes the worn item set against the row under the cursor, as high as the item of the
    # most stats needs.
    #
    # @param tallest [Array<Hash>] The params of the comparisons that need the most room.
    def item_compare(tallest)
      compare actor: actor,
              slot: slot,
              picked: row,
              height: :fill,
              id: :ew_item_compare,
              compact_for: tallest
    end

    # Tells the list's filter of a row, which reads the Filter and the search once per render, so it
    # makes no object per item.
    #
    # @return [Proc] The filter.
    def row_filter
      favorites_only = filters.include?(FAVORITES)
      types = filters - [FAVORITES]
      words = search.to_s.downcase
      ->(entry) { kept?(entry[:item], favorites_only, types, words) }
    end

    # Tells whether the Filter and the search keep an item: a favorite while Favorites is on, one of
    # the types that are on, and a name that holds the search.
    #
    # @param item [RPG::EquipItem] The item.
    # @param favorites_only [Boolean] Whether Favorites is on.
    # @param types [Array] The values of the types that are on, see UI::Game.type_filters.
    # @param words [String] The search in lowercase.
    # @return [Boolean] Whether they keep it.
    def kept?(item, favorites_only, types, words)
      return false if favorites_only && !UI::Game.favorite?(item)
      return false unless types.empty? || types.include?(UI::Game.type_key(item))

      searched?(item, words)
    end

    # Tells how many rows the list shows by the height of the window whose place the dialog takes.
    #
    # @return [Integer] The rows, at least one.
    def least_rows
      size = opener_size
      height = size ? [size[1], DIALOG_SIZE[1]].max : Graphics.height
      more = (height - DIALOG_SIZE[1]) * MORE_ROWS / MORE_ROWS_HEIGHT
      [LEAST_ROWS + more, 1].max
    end

    # Tells the game hotkeys the list takes: none while the search types, so their keys type.
    #
    # @return [Hash] Each hotkey's handler.
    def list_buttons
      return {} if UI.typing?

      {
        FILTER_HOTKEY => -> { part(:ew_item_filter).open_menu },
        FAVORITE_HOTKEY => -> { mark_favorite }
      }
    end

    # Tells what the hotkey help says the list's game hotkeys do; the favorite hotkey only on a row
    # of an item.
    #
    # @return [Hash] Each hotkey's text.
    def list_button_help
      favorite = row_item && UI::Game.favorite_text(UI::Game.favorite?(row_item))
      { FILTER_HOTKEY => KEY_TEXTS[:filter], FAVORITE_HOTKEY => favorite }
    end

    # Tells the item under the cursor.
    #
    # @return [RPG::EquipItem, nil] The item, nil on a row of no item.
    def row_item
      row.is_a?(Hash) ? row[:item] : nil
    end

    # Tells the key help's entries: only what closes the Filter's menu while it is open; else Tab
    # into the search or back to the list, and Back last while no field types.
    #
    # @return [Array<Hash>] The entries.
    def key_entries
      return [{ hotkey: FILTER_HOTKEY, text: KEY_TEXTS[:close] }] if menu_open
      return [{ key: "Tab", text: KEY_TEXTS[:list] }] if UI.typing?

      [{ key: "Tab", text: KEY_TEXTS[:search] }, { button: :B, text: KEY_TEXTS[:back] }]
    end

    # Equips a picked row's item, or takes the slot's item out, and closes; a refusal only buzzes.
    #
    # @param picked [Hash] The row.
    def pick(picked)
      close if Equipment_Window.equip(actor, slot, picked[:data])
    end

    # Marks the cursor's item a favorite or takes the mark away; a row of no item buzzes.
    def mark_favorite
      unless row_item
        what = row.is_a?(Hash) ? row[:text].inspect : "no row"
        return UI.buzz("a favorite mark on #{what}: it holds no item")
      end

      UI.confirm_sound
      Equipment_Window.toggle_favorite(row_item)
    end
  end

  # The dialog that changes the gem in one socket of the item in a slot: the bag's gems that go in
  # without pushing another socket's gem out, a search and a toggle per color over them, which the
  # digits turn on and off, and the socket's gem now set against the one under the cursor. A change
  # closes it, a refused one keeps it open; on a slot whose gems cannot change it only buzzes.
  class GemDialog < UI::Component
    include Parts

    # The rows a gem's lines take in the comparison.
    LINE_ROWS = 2

    # The height of each of those rows.
    LINE_HEIGHT = 14

    # The height of a side of the comparison: a gem's name with its icon and its lines.
    SIDE_HEIGHT = UI::ICON_SIZE + LINE_ROWS * LINE_HEIGHT

    # The character.
    param :actor

    # The slot, from 0.
    param :slot

    # The socket it changes, from 0; the first empty one when not given.
    param :socket, nil

    # The sockets the change changed, from 0.
    event :change

    # What the search holds.
    state :search, ""

    # The colors whose toggles are on, by their icons.
    state(:colors) { [] }

    # The row under the list's cursor: the first gem's as it opens.
    state :row do
      rows = gem_rows(place)
      rows.find { |entry| entry[:item] } || rows.first
    end

    # Whether a field types, which names other keys in the key help.
    watch { UI.typing? }

    # Describes the dialog: the search and the color toggles, the gem list and the comparison. It
    # opens only while the slot's gems may change. It reads the colors once, as they come from the
    # bag.
    def render
      at = place
      filters = color_filters(at)
      title = format(TEXTS[:gem_title], UI::Game.slot_name(actor, slot), at + 1)
      picker title, "gem",
             gate: -> { changeable },
             list: -> { gem_list(at) },
             compare: -> { gem_compare(at) },
             keys: { entries: key_entries(filters) } do
        color_toggles(filters)
      end
    end

    private

    # Describes a toggle per color, which the digits turn on and off too.
    #
    # @param filters [Array<Hash>] The colors, see color_filters.
    def color_toggles(filters)
      toggle_group bind: :colors, multi: true, number_keys: true do
        filters.each do |color|
          toggle_item "",
                      icon: color[:icon],
                      value: color[:value],
                      tooltip: color[:tooltip],
                      disabled: color[:disabled],
                      key: color[:value]
        end
      end
    end

    # Describes the gem list, which the color toggles and the search narrow.
    #
    # @param at [Integer] The socket, see place.
    def gem_list(at)
      list gem_rows(at),
           id: :ew_gem_list,
           bind: :row,
           height: :fill,
           rows_shown: :fill,
           autofocus: true,
           filter: row_filter,
           no_match: TEXTS[:no_gem],
           on_submit: ->(picked) { pick(picked) }
    end

    # Describes the socket's gem now set against the gem under the cursor, as high wherever it rests.
    #
    # @param at [Integer] The socket, see place.
    def gem_compare(at)
      captions = [TEXTS[:now], TEXTS[:after]]
      after_text, gem = after_side(at)
      halves(height: SIDE_HEIGHT) do
        field(TEXTS[:now], caption_width: captions, width: 0, grow: 1) do
          gem_block(UI::Equip.sockets(item)[at])
        end
        field(TEXTS[:after], caption_width: captions, width: 0, grow: 1) do
          after_text ? text(after_text, typo: :body2, color: :dim) : gem_block(gem)
        end
      end
    end

    # Works out what the cursor's row does: no row asks for a pick, the dim row of an empty bag says
    # so, the socket's own gem changes nothing, any other row puts its gem or none there.
    #
    # @param at [Integer] The socket, see place.
    # @return [Array] The text the After side shows instead of a gem, or nil, and the gem afterwards.
    def after_side(at)
      return [TEXTS[:pick], nil] unless row.is_a?(Hash)
      return [TEXTS[:no_gems], nil] if row[:disabled] == true && !row[:remove]

      preview = UI::Equip.gem_preview(item, at, row[:remove] ? nil : row[:data])
      [preview[:unchanged] ? TEXTS[:no_change] : nil, preview[:gem]]
    end

    # Describes a gem with the lines it adds under its name in the tiny font, or the empty socket.
    #
    # @param gem [RPG::Item, nil] The gem, nil for an empty socket.
    def gem_block(gem)
      return named(UI::Game.empty_socket_icon, TEXTS[:empty_socket], :dim) unless gem

      stack spacing: 0 do
        named(gem.icon_index, *item_look(gem))
        lines UI::Equip.gem_info(gem)[:lines],
              size: :tiny,
              columns: :auto,
              gutter: UI::ICON_STEP,
              height: LINE_ROWS * LINE_HEIGHT
      end
    end

    # Tells the key help's entries: Tab into the search or back to the list, the digits of the colors
    # while there are two or more and Back last, both while no field types.
    #
    # @param filters [Array<Hash>] The colors, see color_filters.
    # @return [Array<Hash>] The entries.
    def key_entries(filters)
      typing = UI.typing?
      entries = [{ key: "Tab", text: typing ? KEY_TEXTS[:list] : KEY_TEXTS[:search] }]
      if !typing && filters.size >= 2
        entries << { key: "1-#{filters.size}", text: KEY_TEXTS[:colors] }
      end
      entries << { button: :B, text: KEY_TEXTS[:back] } unless typing
      entries
    end

    # Tells whether the slot's gems may change, the dialog's gate: true, else why not, with the buzzer.
    #
    # @return [Boolean, String] true, or why not.
    def changeable
      return true if UI::Equip.gems_changeable?(actor, slot)

      UI.buzz
      format(TEXTS[:fixed], UI::Game.slot_name(actor, slot), UI::Game.actor_ref(actor))
    end

    # Tells the item, as the slot holds it now.
    #
    # @return [RPG::EquipItem, nil] The item.
    def item
      UI::Equip.item(actor, slot)
    end

    # Tells the socket it changes: the one given, kept on the item's sockets, else the first empty one.
    #
    # @return [Integer] The socket, from 0.
    def place
      gems = UI::Equip.sockets(item)
      given = socket.nil? ? gems.index(nil) || 0 : socket.to_i
      [[given, gems.size - 1].min, 0].max
    end

    # Tells the list's rows: the remove row, greyed while the socket is empty, then the gems.
    #
    # @param at [Integer] The socket, see place.
    # @return [Array<Hash>] The rows.
    def gem_rows(at)
      UI::Equip.gem_rows(item, at)
    end

    # Tells the list's filter of a row, which reads the color toggles and the search once per
    # render, so it makes no object per gem.
    #
    # @return [Proc] The filter.
    def row_filter
      kept_colors = colors
      words = search.to_s.downcase
      ->(entry) { kept?(entry[:item], kept_colors, words) }
    end

    # Tells whether the color toggles and the search keep a gem.
    #
    # @param gem [RPG::Item] The gem.
    # @param kept_colors [Array<Integer>] The colors whose toggles are on, see UI::Equip.gem_color.
    # @param words [String] The search in lowercase.
    # @return [Boolean] Whether they keep it.
    def kept?(gem, kept_colors, words)
      (kept_colors.empty? || kept_colors.include?(UI::Equip.gem_color(gem))) && searched?(gem, words)
    end

    # Tells a toggle per color, off where the bag has none or another socket holds one.
    #
    # @param at [Integer] The socket, see place.
    # @return [Array<Hash>] Each color's :icon, :value, :tooltip and :disabled.
    def color_filters(at)
      UI::Equip.gem_colors(item, at, :tooltip => TEXTS[:color_tip])
    end

    # Puts a picked row's gem into the socket, or empties it for the remove row, and closes. A pick
    # that changes nothing buzzes, and one the game refuses keeps the dialog open.
    #
    # @param picked [Hash] The row.
    def pick(picked)
      gem = picked[:remove] ? nil : picked[:data]
      preview = UI::Equip.gem_preview(item, place, gem)
      if preview[:unchanged]
        what = gem ? UI::Game.item_ref(gem) : "no gem"
        where = "socket #{place + 1} of #{UI::Game.item_ref(item)}"
        return UI.buzz("#{what} into #{where}: #{preview[:note][0].downcase}")
      end
      return unless Equipment_Window.change_gem(actor, slot, place, gem)

      emit(:change, preview[:changed])
      close
    end
  end

  # The window: the character, the gear and the details, two of the three pages side by side, and
  # the hotkey help under them.
  class EquipWindow < UI::Component
    include Parts

    # The width of the socket numbers' gutter on the Gems tab.
    SOCKET_GUTTER = 16

    # The width of the pieces' gutter on the Set tab.
    STEP_GUTTER = 36

    # The character the window opens on.
    param :actor

    # The character shown; the character hotkeys switch it.
    state(:shown) { actor }

    # The index of the selected slot.
    state :slot, 0

    # The first page shown: 0 for character and gear, 1 for gear and details.
    state :page, 0

    # The details' tab, kept while the slot changes.
    state :details_tab, :info

    # Whether the item dialog lists favorites only.
    state :favorites, false

    # The part in focus the key help names keys for: :slots, :optimize, :clear, :details or :back for
    # the details' Back.
    state :keys_for, :slots

    # Whether a gamepad was used last, whose shoulders step the details' tabs while they show.
    watch { UI.pad? }

    # The character other mods' changes may read.
    expose(:actor) { shown }

    # The selected item other mods' changes may read.
    expose(:item) { current_item }

    # Describes the window: the three pages, two of them in view, over the hotkey help.
    def render
      window UI::Game.term(:equip),
             id: :ew_equipment_window,
             width: WINDOW_SIZE[0],
             height: WINDOW_SIZE[1],
             min_size: [0, DIALOG_SIZE[1]],
             resizable: :height,
             on_page: ->(step) { switch(step) },
             page_hotkeys: CHARACTER_HOTKEYS do
        slides bind: :page, shown: 2, id: :ew_pages, height: :fill do
          slide(id: :ew_character) { character_page }
          slide(id: :ew_gear) { gear_page }
          slide(id: :ew_details, can_enter: -> { !current_item.nil? }) { details_page }
        end
        key_help entries: key_entries, id: :ew_keys
      end
    end

    # Describes the character page: Optimize and Clear, greyed while the character is shown only to
    # look at, the Library art and the stats.
    def character_page
      stack row: true, id: :ew_buttons do
        command_button(:optimize, OPTIMIZE_TIP, -> { Equipment_Window.optimize(shown) })
        command_button(:clear, CLEAR_TIP, -> { Equipment_Window.clear(shown) })
      end
      image portrait: shown, fit: :cover, anchor: :top, grow: 1, min_size: [160, 96]
      paper id: :ew_stats do
        text TEXTS[:basic], typo: :subtitle2
        character_stats(:basic)
        text TEXTS[:other], typo: :subtitle2
        character_stats(:other)
      end
    end

    # Describes the button of a command on all the gear, named as the game names the command and
    # greyed while the character is shown only to look at; the key help names its keys while it has
    # focus.
    #
    # @param command [Symbol] The command, :optimize or :clear.
    # @param tooltip [String] Its tooltip.
    # @param action [Proc] What a click does.
    def command_button(command, tooltip, action)
      look = UI::Game.look_only?
      button UI::Game.term(command),
             variant: :outlined,
             grow: 1,
             disabled: look,
             tooltip: look ? LOOK_TEXT : tooltip,
             on_click: action,
             on_focus: -> { self.keys_for = command },
             on_blur: -> { self.keys_for = :details }
    end

    # Describes one kind of the character's stats, those the last change raised or lowered in the
    # game's colors for better and worse until they change again or another character shows.
    #
    # @param kind [Symbol] :basic for HP, MP and the parameters, :other for the rates.
    def character_stats(kind)
      # Reading the gear, the level and the states renders the stats again when one of them changes.
      [:equips, :level, :states].each { |read| UI::Game.send(read, shown) }
      rows = UI::Game.stat_rows(shown, kind == :basic ? { :rates => [] } : { :params => [] })
      stat_grid rows, before: judged_against(kind, rows), columns: 2, size: :small
    end

    # Tells the rows a kind of stats is judged against and keeps the rows shown for the next
    # render: those before the last change, while the same character shows.
    #
    # @param kind [Symbol] The kind, see character_stats.
    # @param rows [Array<Hash>] The rows shown now.
    # @return [Array<Hash>, nil] The rows to judge them against, nil for none.
    def judged_against(kind, rows)
      @judged ||= {}
      seen = @judged[kind]
      before = nil
      if seen && seen[:actor].equal?(shown)
        before = seen[:rows] == rows ? seen[:before] : seen[:rows]
      end
      @judged[kind] = { actor: shown, rows: rows, before: before }
      before
    end

    # Describes the gear page: the character's name and level, the slot list and the summary only the
    # mouse uses. The page shows beside the character and beside the details alike, so the name, which
    # the window's title does not give, stays in view while Q and W switch the character.
    def gear_page
      item = current_item
      text UI::Game.actor_title(shown), typo: :subtitle2, fit: :narrow, id: :ew_name
      list UI::Equip.slot_rows(shown),
           bind_index: :slot,
           id: :ew_slots,
           most_rows: 8,
           autofocus: true,
           on_submit: -> { pick },
           on_focus: -> { self.keys_for = :slots },
           on_blur: -> { self.keys_for = :details }
      divider
      aside id: :ew_summary, height: :fill do
        subtitle, look = UI::Equip.slot_note(shown, slot)
        item_head(item, subtitle,
                  subtitle_color: look,
                  empty: NOTHING_TEXT,
                  note: -> { details_link },
                  on_click: (:forward if item))
        summary_gems(item) if UI::Equip.socketed?(item)
        summary(item) if item
      end
    end

    # Describes the summary's gem slots, whose pick opens the gem dialog on that socket.
    #
    # @param item [RPG::EquipItem] The item.
    def summary_gems(item)
      slot_row socket_slots(UI::Equip.sockets(item)),
               id: :ew_summary_gems,
               empty_icon: UI::Game.empty_socket_icon,
               empty_tooltip: TEXTS[:empty_socket],
               note: -> { gem_note(CLICK_TEXT) },
               on_submit: ->(socket) { pick_socket(socket, :ew_summary_gems) }
    end

    # Describes what an item adds; while the details are out of view the last line counts the lines
    # left out and slides the details in.
    #
    # @param item [RPG::EquipItem] The item.
    def summary(item)
      more = {}
      more = { more_text: MORE_DETAILS, more_color: :system, on_more: :forward } if page == 0
      stack spacing: 1, height: :fill do
        rows = UI::Equip.stats(item)
        effects = UI::Equip.effects(item, :actor => shown)
        item_body(rows, effects, more.merge(grow: 1))
      end
    end

    # Describes the link to the details while they are out of view.
    def details_link
      button DETAILS, variant: :text, disabled: current_item.nil?, on_click: :forward if page == 0
    end

    # Describes the details page: Back and the item's tabs over its type, or the empty slot's name.
    def details_page
      item = current_item
      return item_tabs(item) if item

      button BACK, variant: :text, on_click: :back
      text UI::Game.slot_name(shown, slot), color: :dim
      text NOTHING_TEXT, color: :dim
    end

    # Describes Back and the Info, Gems and Set tabs of an item, its type under them.
    #
    # @param item [RPG::EquipItem] The item.
    def item_tabs(item)
      tabs bind: :details_tab, id: :ew_detail_tabs do
        tabs_header do
          button BACK,
                 variant: :text,
                 on_click: :back,
                 on_focus: -> { self.keys_for = :back },
                 on_blur: -> { self.keys_for = :details }
        end
        tabs_subheader { type_section(item) }
        tab(TEXTS[:info], id: :ew_info) { info_section(item) }
        if UI::Equip.socketed?(item)
          gems_title = format(TEXTS[:gems_tab], UI::Equip.gems_text(item))
          tab(gems_title, id: :ew_gems) { gems_section(item) }
        end
        tab(TEXTS[:set], id: :ew_sets) { sets_section(item) } if UI::Equip.in_set?(item)
      end
    end

    # Describes the item's type and the traits all items of that type share, small and grey.
    #
    # @param item [RPG::EquipItem] The item.
    def type_section(item)
      type = UI::Game.type_name(item)
      traits = UI::Equip.type_lines(item)
      stack spacing: 1 do
        unless type.empty?
          group type, size: :tiny, title_color: :dim, dense: true, spacing: 0 do
            unless traits.empty?
              lines traits, size: :tiny, color: :dim, columns: :room, span: true, spacing: 2,
                            escapes: true
            end
          end
        end
      end
    end

    # Describes the item's Base Stats and Special Effects, as the game's info page names them.
    #
    # @param item [RPG::EquipItem] The item.
    def info_section(item)
      base = UI::Equip.base_stats(item)
      stack spacing: 2.5 do
        unless base.empty?
          group TEXTS[:base_stats], dense: true, spacing: 0 do
            stat_grid base, columns: 2, size: :small, dense: true
          end
        end
        group TEXTS[:special_effects], dense: true, spacing: 0, grow: 1 do
          lines UI::Equip.special_effects(item),
                columns: :room,
                sort: true,
                titles: false,
                escapes: true,
                empty: TEXTS[:no_effects],
                grow: 1
        end
      end
    end

    # Describes a line per socket with its gem and the gem's description, which the keys walk and
    # confirm picks.
    #
    # @param item [RPG::EquipItem] The item.
    def gems_section(item)
      entries = socket_entries(UI::Equip.sockets(item))
      stack spacing: 1 do
        lines entries,
              id: :ew_tab_gems,
              gutter: SOCKET_GUTTER,
              escapes: true,
              note: -> { gem_note(CONFIRM_TEXT) },
              on_submit: ->(socket) { pick_socket(socket, :ew_tab_gems) },
              grow: 1
      end
    end

    # Tells the Gems tab's entry per socket: its number over its gem with the gem's description and
    # tooltip, or Empty; kept while the gems stay the same.
    #
    # @param gems [Array<RPG::Item, nil>] A gem or nil per socket.
    # @return [Array<Hash>] The entries.
    def socket_entries(gems)
      memo(gems) do
        gems.each_with_index.map do |gem, place|
          line = { text: TEXTS[:empty_line], icon: UI::Game.empty_socket_icon, color: :dim }
          if gem
            line = {
              item: gem,
              detail: UI::Equip.gem_info(gem)[:description],
              tooltip: -> { gem_tip(gem, place, gems.size, nil) }
            }
          end
          { label: (place + 1).to_s, color: :dim, lines: [line] }
        end
      end
    end

    # Describes each set the item belongs to side by side: its name and worn pieces over its bonuses.
    #
    # @param item [RPG::EquipItem] The item.
    def sets_section(item)
      stack row: true, spacing: 3, grow: 1 do
        UI::Equip.set_lines(item, shown).each do |set|
          group set[:name],
                note: set[:note],
                title_color: set[:color],
                size: :medium,
                dense: true,
                width: 0,
                grow: 1,
                key: set[:name] do
            lines set[:lines], gutter: STEP_GUTTER, group_spacing: 1, escapes: true, grow: 1
          end
        end
      end
    end

    # Describes the last tooltip line of a gem: how to change it, that the character is shown only to
    # look at, or that its slot is fixed.
    #
    # @param how [String] The line when it can change.
    def gem_note(how)
      return text(LOOK_TEXT, color: :warning) if UI::Game.look_only?
      return text(how, color: :system) if UI::Equip.gems_changeable?(shown, slot)

      text(FIXED_TEXT, color: :warning)
    end

    # Tells the key help's entries for the part in focus: Change (left out while the character is
    # shown only to look at), Next tab, the shoulders and Close on the slot list; the button's action,
    # the shoulders and Back on Optimize and Clear; on the details Change gem on the Gems tab's lines,
    # Next tab, the shoulders and Back.
    #
    # @return [Array<Hash>] The entries.
    def key_entries
      back = { button: :B, text: KEY_TEXTS[:back] }
      case keys_for
      when :slots
        change = UI::Game.look_only? ? [] : [{ button: :C, text: KEY_TEXTS[:change] }]
        close_entry = { button: :B, text: KEY_TEXTS[:close] }
        change + (page == 1 ? tab_entries : []) + [shoulders_entry, close_entry]
      when :optimize, :clear
        [{ button: :C, text: UI::Game.term(keys_for) }, shoulders_entry, back]
      else
        gem_entries + tab_entries + [shoulders_entry, back]
      end
    end

    # Tells Tab's entry while the item has two or more tabs and no gamepad was used last, whose
    # shoulders step them instead; Tab steps them from the slot list too while the details show.
    #
    # @return [Array<Hash>] The entry, or none.
    def tab_entries
      tabbed? && !UI.pad? ? [{ key: "Tab", text: KEY_TEXTS[:next_tab] }] : []
    end

    # Tells confirm's entry on a line of the Gems tab, which opens the gem dialog for that socket,
    # while the slot's gems can change.
    #
    # @return [Array<Hash>] The entry, or none.
    def gem_entries
      on_gem_lines = keys_for == :details && details_tab == :ew_gems
      changeable = on_gem_lines && UI::Equip.socketed?(current_item) &&
                   UI::Equip.gems_changeable?(shown, slot)
      changeable ? [{ button: :C, text: KEY_TEXTS[:gem] }] : []
    end

    # Tells what the character switch or a gamepad's shoulders do: a gamepad's shoulders step the
    # details' tabs while two or more show, as the framework's tabs in view take them; else the
    # equip screen's character hotkeys switch the character.
    #
    # @return [Hash] The entry.
    def shoulders_entry
      return { button: [:L, :R], text: KEY_TEXTS[:tabs] } if UI.pad? && page == 1 && tabbed?

      { hotkey: CHARACTER_HOTKEYS, text: KEY_TEXTS[:character] }
    end

    # Tells whether the selected item shows two or more tabs on the details page.
    #
    # @return [Boolean] Whether it does.
    def tabbed?
      item = current_item
      UI::Equip.socketed?(item) || UI::Equip.in_set?(item) ? true : false
    end

    # Returns the item in the selected slot.
    #
    # @return [RPG::EquipItem, nil] The item, or nil for an empty slot.
    def current_item
      UI::Equip.item(shown, slot)
    end

    # Opens the item dialog for the selected slot and keeps its favorites choice; while the character
    # is shown only to look at it buzzes instead.
    def pick
      if UI::Game.look_only?
        return UI.buzz("a change of #{UI::Game.slot_name(shown, slot)} of #{UI::Game.actor_ref(shown)}: #{LOOK_REFUSAL}")
      end

      UI.open ItemDialog,
              actor: shown,
              slot: slot,
              favorites: favorites,
              on_favorites: ->(on) { self.favorites = on }
    end

    # Opens the gem dialog on a socket picked, whose changed sockets pulse in the part it was picked
    # in; in a slot whose gems cannot change, or while the character is shown only to look at, it
    # buzzes instead.
    #
    # @param socket [Integer] The socket, from 0.
    # @param from [Symbol] The id of that part.
    def pick_socket(socket, from)
      item = current_item
      return UI.buzz("socket #{socket + 1} of #{UI::Game.item_ref(item)}: #{LOOK_REFUSAL}") if UI::Game.look_only?

      if UI::Equip.gems_fixed?(shown, item, slot)
        where = "socket #{socket + 1} of #{UI::Game.item_ref(item)}"
        return UI.buzz("#{where}: #{UI::Game.actor_ref(shown)} wears it where its gems cannot change")
      end

      UI.open GemDialog,
              actor: shown,
              slot: slot,
              socket: socket,
              on_change: ->(sockets) { part(from).pulse(sockets) }
    end

    # Switches to the previous or next character and keeps the page, the slot and the tab.
    #
    # @param step [Integer] -1 for the previous character, 1 for the next.
    def switch(step)
      other = UI::Game.next_actor(shown, step)
      return unless other

      self.shown = other
      self.slot = [slot, UI::Equip.slot_rows(other).size - 1].min
      part(:ew_pages).enter_from(step)
    end
  end

  # The window takes the game's equip screen's place while UI Additions and its Equip Command row
  # say so.
  UI.replace_scene Scene_Equip, EquipWindow,
                   if: -> { Mod_Framework::Additions.equipment_window? },
                   params: ->(_scene) { { actor: $game_party.menu_actor } }
end
