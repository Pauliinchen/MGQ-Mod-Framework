<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md)
<!-- /nav -->

# Tutorial: the Equipment Window

The Equipment Window is a whole mod built on the framework. It replaces the game's equip screen
with one window that shows a character's stats, their gear and the details of the picked item, and
it changes the gear through the game's own methods. This tutorial walks through its source,
`Equipment_Window.rb` of the Mod Collection, in the order you would build it. You need a little
Ruby; every part it uses has a page of its own, linked where the part first shows.

The code blocks are excerpts of the real file. `# ...` marks lines left out, and a comment at the
end of a line explains that line here. The file itself explains each method in its doc comment.

A numbered list with each picture names the parts it shows, and a comment such as `# 1` in the
code beside it marks the line that draws part 1. On the website the numbers also show over the picture,
and pointing at one outlines its part.

**Contents**

- [What you build](#what-you-build)
- [The mod's file](#the-mods-file)
- [Opening in place of the game's screen](#opening-in-place-of-the-games-screen)
- [The window component](#the-window-component)
- [The character page](#the-character-page)
- [The gear page](#the-gear-page)
- [The details page](#the-details-page)
- [Shared parts](#shared-parts)
- [The comparison](#the-comparison)
- [The item dialog](#the-item-dialog)
- [The gem dialog](#the-gem-dialog)
- [Changing the game](#changing-the-game)
- [Keys and the key help](#keys-and-the-key-help)
- [Best practices](#best-practices)
- [Where to go next](#where-to-go-next)

## What you build

The menu's Equip opens the window on the character the menu picked. The window floats in the
middle over the map at its own size, and the player moves it with Alt; at UI Size Large it fills
the screen. The numbered list under the picture names its parts:

![The Equipment Window floating over the map: its title, the Optimize and Clear buttons, the portrait, the stats, the slot list, the summary, the gems and the key help](images/tutorial-overview.png)

1. **The window**, titled with the menu's own name for the command, Equipment: `window` in
   `EquipWindow#render`, see [The window component](#the-window-component).
2. **Optimize and Clear**, the buttons the picture shows as Equip Best and Remove All. They show
   the game's own words for its Optimize and Clear commands, which the English translation names
   that way, so they read right in every translation: `command_button` in `character_page`, see
   [The character page](#the-character-page).
3. **The character's art** from the game's Library: `image portrait:`.
4. **The stats**, colored by what the last change raised or lowered: `character_stats`.
5. **The slot list**, under the character's name and level: `list` in `gear_page`, see
   [The gear page](#the-gear-page).
6. **The summary** of the item in the picked slot: `aside` in `gear_page`.
7. **The item's gems**, which a click changes: `summary_gems`.
8. **The key help**, which names the keys of the part in focus: `key_help`, see
   [Keys and the key help](#keys-and-the-key-help).

The window has three pages: the character, the gear and the details of the picked item. Two show
side by side, and Right on a slot slides the details in. Confirm on a slot opens the item dialog,
and a gem opens the gem dialog; both take the window's place until they close.

The file is built from four components and one module of shared helpers:

| Part | What it is |
|---|---|
| `EquipWindow` | the window and its three pages |
| `Compare` | the worn item set against another, in the item dialog |
| `ItemDialog` | the dialog that changes the item in a slot |
| `GemDialog` | the dialog that changes the gem in a socket |
| `Parts` | helpers the four share, such as an item's head |

## The mod's file

The mod is one script, `Patch/Equipment_Window.rb`. It starts with its header comment and puts
everything into one module named after the mod, so none of its names clash with the game's or
another mod's:

```ruby
module Equipment_Window
  # Short name for the framework's UI module.
  UI = Mod_Framework::UI       # the framework takes no short name at the top level, so each mod names its own
  # ...
end
```

### Texts in constants

Every text the player reads is a constant at the top of the module, so the wording lives in one
place and a change of a word never means a search through the code. Only the names of keys, such
as "Tab" in the key help, stand where the key help names them.

```ruby
  # The link that slides the details in.
  DETAILS = "Details #{RIGHT_ARROW}"

  # The text of an empty slot.
  NOTHING_TEXT = "Nothing equipped"

  # The tooltip of the Optimize button.
  OPTIMIZE_TIP = "Equip the strongest items in every slot that can change"

  # What the hotkey help says each key does.
  KEY_TEXTS = {
    change: "Change",
    character: "Character",
    # ...
  }

  # The other texts the window shows, by what they say.
  TEXTS = {
    equipped: "Equipped",
    remove: "Remove",
    # ...
    socket: "Socket %d of %d",           # filled in later: format(TEXTS[:socket], place + 1, count)
    # ...
    basic: "Basic",
    # ...
    gems_tab: "Gems %s",
    # ...
  }

  # The name of the row of Options > Mods that picks which screen the menu's Equip opens.
  OPTION_NAME = "[Equipment Window] Equip Command"     # the name in brackets joins the row to the mod

  # The help of that row.
  OPTION_HELP = "Which screen the menu's Equip opens."

  # The screens that row picks from, by their values.
  OPTION_SCREENS = { 1 => "Equipment Window", 0 => "Game's Screen" }
```

The code then names a text by its key, such as `text TEXTS[:basic]`, and fills the ones with a
place holder through `format`, such as `format(TEXTS[:gems_tab], UI::Equip.gems_text(item))` for
the tab "Gems 3/3".

The arrow and the dot the texts use are built from their code points, so the file itself stays
plain ASCII:

```ruby
  RIGHT_ARROW = [0x2192].pack('U')       # the right arrow
  MIDDLE_DOT = [0xB7].pack('U')          # the middle dot between the parts of a line
```

### Ids with the mod's prefix

Every `id:` in the file starts with `ew_`, short for Equipment Window: `:ew_equipment_window`,
`:ew_slots`, `:ew_stats` and so on. An id is a part's public name. Another mod changes the window
through [`UI.patch`](patch.md) by these ids, such as a button added to `#ew_buttons`, and the
prefix keeps them apart from the ids of every other mod.

### A log line for everything

```ruby
  # Writes a line into the framework's log, after the window's name.
  #
  # @param line [String] The line.
  def self.log(line)
    Mod_Framework.log("Equipment Window: #{line}")
  end
```

Every change the window makes, and every change the game refuses, goes into the framework's log,
`Logs/Mod Framework <day>.log`, after the window's name. When a player reports a problem, that log
tells what happened. See [Mod](mod.md#logs).

## Opening in place of the game's screen

The last lines of the file hook the window into the game. They run once, as the mod loads, after
the classes above them exist:

```ruby
  # The row of the framework's options that picks which screen the menu's Equip opens.
  Mod_Framework::Options.add(:equipment_window_screen, OPTION_NAME, OPTION_HELP, OPTION_SCREENS, 1)   # this window by default

  # The oldest framework whose names the window uses.
  FRAMEWORK_NEEDED = "0.2.0"

  if Mod_Framework.at_least?(FRAMEWORK_NEEDED)
    UI.replace_scene Scene_Equip, EquipWindow,
                     if: -> { Mod_Framework::Options.value(:equipment_window_screen) != 0 },
                     params: ->(_scene) { { actor: $game_party.menu_actor } }
  else
    log("the Mod Framework is older than #{FRAMEWORK_NEEDED}; the game's equip screen stays")
  end
```

- [`Options.add`](options.md) adds a row to Options > Mods, so a player who wants the game's screen
  back picks it there. Its name, help and screens are the constants of
  [Texts in constants](#texts-in-constants). The key `:equipment_window_screen` starts with the mod's name, as every name
  a mod shares does.
- [`UI.replace_scene`](replace_scene.md) opens `EquipWindow` each time the game calls its equip
  screen, over the map as it stood, plain, with the HUDs hidden, while the framework's Game Screens
  row says New Look, and over the game's blurred background under Old Look. `if:` is asked at each
  call, so a change of the row counts at the next call; while it answers false, the game's own
  screen runs.
- `params:` answers the window's params. The game's menu keeps the character it picked in
  `$game_party.menu_actor`, which the game's own equip screen reads too.
- [`Mod_Framework.at_least?`](mod.md#versions-and-platforms) guards the replacement. The framework
  only warns about a mod that needs a newer one, so on an older framework the window keeps the
  game's screen and logs why, instead of failing on a name that framework does not know.

## The window component

`EquipWindow` is a [component](component.md): a class whose `render` describes the window, and
which declares what its caller gives and what it keeps.

```ruby
  class EquipWindow < UI::Component
    include Parts                        # the helpers of Shared parts, below

    # ...

    # The character the window opens on.
    param :actor                         # given by replace_scene's params:

    # The character shown; the character hotkeys switch it.
    state(:shown) { actor }              # a param is read-only, so a state keeps the character shown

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
    watch { UI.pad? }                    # renders again once the answer changes

    # The character other mods' changes may read.
    expose(:actor) { shown }             # another mod's patch reads it with read(:actor)

    # The selected item other mods' changes may read.
    expose(:item) { current_item }
```

- A `param` is what the caller gives; it never changes inside the component.
- A `state` is the component's own value. Writing it, as `self.slot = 2`, renders the window again.
- A `watch` renders it again when something the framework cannot see changes, here whether the
  player last used a gamepad.
- `expose` hands a value to other mods' patches, so a mod that adds a button to the window knows
  which character it shows.

### The render

```ruby
    # Describes the window: the three pages, two of them in view, over the hotkey help.
    def render
      window UI::Game.term(:equip),                # the menu's own name for the command
             id: :ew_equipment_window,
             width: WINDOW_SIZE[0],                # 640 x 480, what the two pages need
             height: WINDOW_SIZE[1],
             min_size: [0, DIALOG_SIZE[1]],
             resizable: :height,                   # the player makes it lower with Alt
             on_page: ->(step) { switch(step) },   # the character hotkeys: -1 or 1
             page_hotkeys: CHARACTER_HOTKEYS do
        slides bind: :page, shown: 2, id: :ew_pages, height: :fill do
          slide(id: :ew_character) { character_page }
          slide(id: :ew_gear) { gear_page }
          slide(id: :ew_details, can_enter: -> { !current_item.nil? }) { details_page }
        end
        key_help entries: key_entries, id: :ew_keys
      end
    end
```

What to notice:

- The render only describes. Each page is a method of its own, so `render` reads as an outline of
  the window. A brace block binds to the nearest call, so a call with arguments and a brace block
  puts its arguments in parentheses, as in `slide(id: :ew_gear) { gear_page }`; a call without
  arguments takes a brace block directly, as `tabs_subheader { type_section(item) }` does.
- [`window`](window.md) takes the size its two pages need, 640 x 480, the same at every UI Size,
  and the player moves it or makes it lower with Alt. Its title is the game's own name for the
  menu's command, as on the game's other screens; the character's name and level show over the
  slot list, see [The gear page](#the-gear-page).
- [`slides`](slides.md) lays the three pages side by side and shows two of them. `bind: :page` ties
  the first page shown to the state `page` both ways: Right on the slot list slides the details in
  and sets `page` to 1, and cancel from the details, or Back, slides them out again.
- `can_enter:` refuses the details for an empty slot, with the buzzer.
- [`key_help`](key_help.md) under the pages names the keys of the part in focus; see
  [Keys and the key help](#keys-and-the-key-help).

### Switching the character

`on_page:` runs for the hotkeys that step the window's page, here the equip screen's own character
hotkeys:

```ruby
    def switch(step)
      other = UI::Game.next_actor(shown, step)    # the menu's character before or after, with the cursor sound
      return unless other

      self.shown = other
      self.slot = [slot, UI::Equip.slot_rows(other).size - 1].min   # the same slot, if the other has as many
      part(:ew_pages).enter_from(step)            # the pages ease in from that side
    end
```

The page and the details' tab stay as they are, so a player comparing one slot across the party
keeps their place.

## The character page

![The character page: the Optimize and Clear buttons, the portrait and the stats](images/tutorial-character.png)

```ruby
    def character_page
      stack row: true, id: :ew_buttons do                                            # 1
        command_button(:optimize, OPTIMIZE_TIP, -> { Equipment_Window.optimize(shown) })
        command_button(:clear, CLEAR_TIP, -> { Equipment_Window.clear(shown) })
      end
      image portrait: shown, fit: :cover, anchor: :top, grow: 1, min_size: [160, 96]  # 2
      paper id: :ew_stats do                                                         # 3
        text TEXTS[:basic], typo: :subtitle2
        character_stats(:basic)
        text TEXTS[:other], typo: :subtitle2
        character_stats(:other)
      end
    end
```

1. Two [buttons](button.md) in a row, built by one helper so they look and behave alike.
2. The character's art from the game's Library ([image](image.md)). `grow: 1` gives it the room the
   buttons and the stats leave, and `fit: :cover` with `anchor: :top` fills that room and keeps the
   top of the art in view.
3. The stats in a [paper](paper.md), in two kinds.

### A button named by the game

```ruby
    def command_button(command, tooltip, action)
      button UI::Game.term(command),                 # the game's own word for the command
             variant: :outlined,
             grow: 1,                                # both buttons share the row
             tooltip: tooltip,
             on_click: action,
             on_focus: -> { self.keys_for = command },   # the key help names this button's keys
             on_blur: -> { self.keys_for = :details }
    end
```

`UI::Game.term` names the button with the game's own term for the command, `:optimize` or `:clear`,
so the window uses the game's words: Equip Best and Remove All in the English translation, the
translation's own words in another.

### Stats that show the last change

```ruby
    def character_stats(kind)
      # Reading the gear, the level and the states renders the stats again when one of them changes.
      [:equips, :level, :states].each { |read| UI::Game.send(read, shown) }
      rows = UI::Game.stat_rows(shown, kind == :basic ? { :rates => [] } : { :params => [] })
      stat_grid rows, before: judged_against(kind, rows), columns: 2, size: :small
    end
```

The framework renders a component again when game data its render read through `UI::Game`
changes ([Rendering again](component.md#rendering-again)). The stats depend on the gear, the level
and the states, so the render reads those three. [`stat_grid`](stat_grid.md) colors each value that
is higher or lower than in `before:` in the game's colors for better and worse.

`judged_against` keeps the rows of the last render, so the stats a change raised stay colored until
the next change:

```ruby
    def judged_against(kind, rows)
      @judged ||= {}                     # a render never writes state, so a plain instance variable remembers
      seen = @judged[kind]
      before = nil
      if seen && seen[:actor].equal?(shown)
        before = seen[:rows] == rows ? seen[:before] : seen[:rows]
      end
      @judged[kind] = { actor: shown, rows: rows, before: before }
      before
    end
```

A render never writes state, since writing one renders the component again; the instance variable
keeps the rows without that.

## The gear page

![The gear page: the character's name, the slot list, the item's head, the Details link, the gems and the item's stats](images/tutorial-gear.png)

```ruby
    def gear_page
      item = current_item
      text UI::Game.actor_title(shown), typo: :subtitle2, fit: :narrow, id: :ew_name   # 1
      list UI::Equip.slot_rows(shown),                     # 2
           bind_index: :slot,                              # the cursor's row is the state slot
           id: :ew_slots,
           most_rows: 8,
           autofocus: true,                                # the focus starts here
           on_submit: -> { pick },                         # confirm opens the item dialog
           on_focus: -> { self.keys_for = :slots },
           on_blur: -> { self.keys_for = :details }
      divider
      aside id: :ew_summary, height: :fill do
        subtitle, look = UI::Equip.slot_note(shown, slot)
        item_head(item, subtitle,                          # 3
                  subtitle_color: look,
                  empty: NOTHING_TEXT,
                  note: -> { details_link },               # 4
                  on_click: (:forward if item))            # a click on the name slides the details in
        summary_gems(item) if UI::Equip.socketed?(item)    # 5
        summary(item) if item                              # 6
      end
    end
```

1. The character's name and level, from `UI::Game.actor_title`. The gear page shows beside the
   character page and beside the details alike, so the name stays in view while Q and W switch
   the character, and the window's title can name the screen.
2. The slot [list](list.md). `UI::Equip.slot_rows` makes a row per slot the way the game shows them.
   With `bind_index: :slot` the cursor and the state are one: moving the cursor sets `slot`, and
   everything that reads `slot` follows, such as the summary and the details.
3. The item's head, a helper of [Shared parts](#shared-parts). `UI::Equip.slot_note` gives the line
   under the name and its color, the warning color for a slot that cannot change.
4. The Details link, which shows while the details are out of view.
5. The item's gems.
6. The item's stats, then its effect lines: what the item adds.

The summary is an [aside](aside.md): only the mouse uses it, and the keys pass over it, so Up and
Down stay in the slot list. A method name such as `:forward` works as a handler: it runs the
component's own `forward`, which slides the slides one page on.

### The gems and what the item adds

```ruby
    def summary_gems(item)
      slot_row socket_slots(UI::Equip.sockets(item)),
               id: :ew_summary_gems,
               empty_icon: UI::Game.empty_socket_icon,
               empty_tooltip: TEXTS[:empty_socket],
               note: -> { gem_note(CLICK_TEXT) },                                # the tooltip's last line
               on_submit: ->(socket) { pick_socket(socket, :ew_summary_gems) }   # the socket, from 0
    end

    def summary(item)
      more = {}
      more = { more_text: MORE_DETAILS, more_color: :system, on_more: :forward } if page == 0
      stack spacing: 1, height: :fill do
        rows = UI::Equip.stats(item)
        effects = UI::Equip.effects(item, :actor => shown)
        item_body(rows, effects, more.merge(grow: 1))
      end
    end
```

A [slot row](slot_row.md) shows a slot per socket, and a click on one opens the gem dialog. The
effect lines are [lines](lines.md), which show as many as their room holds: while the details are
out of view, the last line counts the lines left out, such as "+3 more · Details →", and a click on it
slides the details in.

## The details page

![The details page: Back, the tabs, the item's type and the Info tab](images/tutorial-details.png)

```ruby
    def details_page
      item = current_item
      return item_tabs(item) if item

      button BACK, variant: :text, on_click: :back
      text UI::Game.slot_name(shown, slot), color: :dim
      text NOTHING_TEXT, color: :dim
    end

    def item_tabs(item)
      tabs bind: :details_tab, id: :ew_detail_tabs do              # 2
        tabs_header do
          button BACK,                                             # 1
                 variant: :text,
                 on_click: :back,
                 on_focus: -> { self.keys_for = :back },
                 on_blur: -> { self.keys_for = :details }
        end
        tabs_subheader { type_section(item) }                      # 3
        tab(TEXTS[:info], id: :ew_info) { info_section(item) }     # 4
        if UI::Equip.socketed?(item)
          gems_title = format(TEXTS[:gems_tab], UI::Equip.gems_text(item))   # such as "Gems 3/3"
          tab(gems_title, id: :ew_gems) { gems_section(item) }
        end
        tab(TEXTS[:set], id: :ew_sets) { sets_section(item) } if UI::Equip.in_set?(item)
      end
    end
```

1. Back slides the details out again. `tabs_header` puts it before the tabs, in their row.
2. The [tabs](tabs.md), bound to `details_tab`. Since the state outlives the slot, the player who
   reads the Gems tab of one item finds the Gems tab again on the next.
3. The item's type and the traits every item of that type shares, in `tabs_subheader`, which stays
   where it is as the tabs change.
4. The Info tab: the game's Base Stats and Special Effects of the item. The Gems tab shows only for
   an item with sockets, and the Set tab only for an item of a set.

`can_enter:` refuses to slide the details in for an empty slot. Once they show, though, the slot
list keeps the keys, and its cursor may move onto an empty slot; the lines after `return` show
that slot's name and "Nothing equipped" then.

The Info tab reads the game's own data through `UI::Equip` and groups it under the headings the
game's own info page uses, kept in `TEXTS`:

```ruby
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
                columns: :room,              # two columns whenever every line fits one
                sort: true,
                titles: false,
                escapes: true,               # draws the game's color and icon codes
                empty: TEXTS[:no_effects],
                grow: 1
        end
      end
    end
```

### The Gems tab

The Gems tab is a line per socket that the keys walk; confirm on a line opens the gem dialog for
that socket:

```ruby
    def gems_section(item)
      entries = socket_entries(UI::Equip.sockets(item))
      stack spacing: 1 do
        lines entries,
              id: :ew_tab_gems,
              gutter: SOCKET_GUTTER,                                       # the room of the socket numbers
              escapes: true,
              note: -> { gem_note(CONFIRM_TEXT) },
              on_submit: ->(socket) { pick_socket(socket, :ew_tab_gems) },  # one line per socket
              grow: 1
      end
    end

    def socket_entries(gems)
      memo(gems) do                      # the same entries while the gems stay the same
        gems.each_with_index.map do |gem, place|
          # ... a line of the gem, its description and its tooltip, or Empty
          { label: (place + 1).to_s, color: :dim, lines: [line] }
        end
      end
    end
```

Each entry holds a tooltip written as a lambda, and a lambda written in a render is a new object
every time. `memo` hands back what its block made the render before while its keys, here the gems,
stay the same ([Keeping what a render makes](component.md#keeping-what-a-render-makes)).

## Shared parts

The window, the comparison and both dialogs show items the same way. The helpers they share live in
one module, which each of them includes:

```ruby
  # The parts the window and its dialogs share: an item's head, its gems and what it adds. Its
  # methods run inside the component that includes it, so they write parts like a render does.
  module Parts
    # ...
  end

  class Compare < UI::Component
    include Parts
    # ...
  end
```

A method of `Parts` calls `stack`, `header` or `lines` as a render does, since it runs inside the
component that called it. So a helper is plain Ruby: a method with a name that says what it draws.

### Two halves side by side

```ruby
    def halves(options = {}, &block)
      stack({ row: true, spacing: SIDE_SPACING }.merge(options), &block)
    end
```

The comparison is rows of two halves. Each half it puts in gives itself `width: 0, grow: 1`, so
both start from nothing and share the row's room equally, whatever they hold.

### An item's head

```ruby
    def item_head(item, subtitle, options = {})
      title, color = item ? item_look(item) : [options[:empty].to_s, :dim]   # the empty text, dim, without an item
      params = {
        title_color: color,                     # the game's color for the item's name
        icon: item && item.icon_index,
        subtitle: subtitle,
        title_after: elements_chip(item)        # a chip of the elements a weapon strikes with
      }
      header title, params.merge(options.reject { |name, _value| name == :empty })
    end
```

The summary and both sides of the comparison write an item's head with it, so they look alike. The
caller's options go on to the [header](header.md), such as `note:` or `on_click:`; `empty:` is the
helper's own and is taken out first.

### The frame of both dialogs

```ruby
    def picker(title, name, options)
      frame = { id: :"ew_#{name}_dialog", cover: true, min_size: DIALOG_SIZE }   # in the window's place
      frame[:if] = options[:gate] if options[:gate]
      dialog title, frame do
        stack row: true do
          text_field bind: :search,
                     placeholder: TEXTS[:search],
                     max_length: 30,
                     steer: :"ew_#{name}_list",      # Up, Down and Enter move the list while it types
                     grow: 1
          yield                                      # beside the search: the Filter, or the color toggles
        end
        options[:list].call
        divider
        options[:compare].call
        key_help options[:keys]
      end
    end

    def searched?(item)
      UI::Game.item_name(item).downcase.include?(search.to_s.downcase)
    end
```

Both dialogs are a search with a part beside it, a list, a comparison and a key help. `picker`
draws that frame once, and each dialog hands in its own list and comparison as lambdas. The search
field is bound to a `search` state, so each dialog declares `state :search, ""`.

A [dialog](dialog.md) with `cover: true` takes the place and size of the window that opened it,
wherever the player moved it, and hides that window until it closes.
[`text_field`](text_field.md) with `steer:` moves the list's cursor while the player types.

## The comparison

The item dialog sets the worn item against the item under the list's cursor, as the game's equip
screen does: the heads, the gems with what the change does with each, the stats and the effect
lines.

```ruby
  class Compare < UI::Component
    include Parts

    # ...

    # The character.
    param :actor

    # The slot, from 0.
    param :slot

    # The row of UI::Equip.item_rows set against the worn item, or its item; nil for none yet.
    param :picked, nil

    def render
      worn = UI::Equip.item(actor, slot)
      chosen = picked.is_a?(Hash) ? picked[:data] : picked
      removing = chosen == UI::Game::REMOVE              # the list's Remove row
      item = removing ? nil : chosen
      after = UI::Equip.gems_after(worn, item)           # where each gem goes on the change
      compared = UI::Equip.compare(worn, item, :gems => after[:gems])
      # ...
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
          # ... each side's stats and effect lines
        end
      end
    end
```

Its markup name is its class name in snake case, so the item dialog writes `compare actor: actor,
slot: slot, picked: row`. All the numbers come from [`UI::Equip`](game_data.md), which reads the
game's own data: `gems_after` tells where each gem goes, and `compare` pairs both items' stats so
each stat has a row on both sides.

### Folding when room runs short

A window made lower leaves the comparison less room. Rather than cut it, the comparison names
forms it takes step by step ([Shrink to fit](README.md#shrink-to-fit)):

```ruby
    # The compact step that puts the effect lines in one row.
    STEP_LINES = 1

    # The compact step that turns the gems into a count after each header's line.
    STEP_GEMS = 2

    # The compact step that puts the headers in one row.
    STEP_HEADER = 3
```

Each part names the form it takes at its step. In `side_body`, the effect lines ask for one row:

```ruby
item_body(rows, effects, before: against, compact: { STEP_LINES => { most_rows: 1 } })
```

In `render`, the row of gem cells goes:

```ruby
halves(compact: { STEP_GEMS => { visible: false } }) do
  gem_cell(worn_gems)
  gem_cell(picked_gems)
end
```

In `gem_count`, a count such as "· 3 gems" after each head's line comes in its place where the
line has room for it, the gems named in its tooltip:

```ruby
tooltip content: -> { gems_tip(listed, gems[:note]) },
        visible: false,                                 # hidden in the full form
        width: 0,
        grow: COUNT_GROW,
        compact: { STEP_GEMS => { visible: true } } do
  text [count, ""], typo: :body2, color: :dim           # the count, or nothing where it does not fit
end
```

In `side_head`, the heads take one row:

```ruby
item_head(item, line,
          empty: empty,
          note: gem_count(gems),
          trailing: trailing,
          compact: { STEP_HEADER => { dense: true } })
```

The window tries step 1, then 2 and 3, until what it holds fits. The list takes much of the
[item dialog](#the-item-dialog), so its comparison folds even at the window's full height:
the item dialog's picture shows it folded, the effect lines in one row on each side, the gem cells
gone, and each head in one row.

The item dialog gives the comparison `compact_for:`, copies that never show, one for each of the
items that likely need the most room. The window picks its step for the tallest of them, so the
comparison keeps one form while the cursor moves through the list:

```ruby
    def item_compare(tallest)
      compare actor: actor,
              slot: slot,
              picked: row,
              height: :fill,
              id: :ew_item_compare,
              compact_for: tallest         # [{ picked: item }, ...] from UI::Equip.room
    end
```

## The item dialog

Confirm on a slot opens the item dialog in the window's place:

![The item dialog: the search, the Filter, the item list, the comparison and the key help](images/tutorial-item-dialog.png)

1. The search, which narrows the list by name.
2. The Filter: Favorites, and the types of the slot's items when there are two or more.
3. The items the character can wear in the slot, in two columns.
4. The comparison of the worn item and the one under the cursor.
5. The key help.

### Opening it from the window

```ruby
    # Opens the item dialog for the selected slot and keeps its favorites choice.
    def pick
      UI.open ItemDialog,
              actor: shown,
              slot: slot,
              favorites: favorites,
              on_favorites: ->(on) { self.favorites = on }   # the dialog tells the window when Favorites changes
    end
```

`UI.open` opens a component with its params. The dialog declares `event :favorites`, which gives it
the param `on_favorites:`; the window keeps the answer in its own state, so the Filter opens with
Favorites on the next time too.

### What it keeps

```ruby
  class ItemDialog < UI::Component
    include Parts

    # ...

    param :actor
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
```

A state with a block, such as `filters`, starts from a fresh value made from the params. The render
is short: it works out the rows once and hands the rest to `picker`.

### The Filter

```ruby
    def filter_menu(rows, types)
      select placeholder: KEY_TEXTS[:filter],
             bind: :filters,
             multi: true,                          # any number of entries may be on
             clear_text: TEXTS[:clear],
             steer: :ew_item_list,                 # the menu lines up with the list
             button: FILTER_HOTKEY,                # the key that opened it closes it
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
```

A [select](select.md) with `multi: true` keeps the values that are on in `filters`. `emit` hands
the Favorites choice up to the window. A `select_item` made in a loop gets `key:`, so each keeps its
place as the list changes.

### The list and what it keeps

```ruby
    def item_list(rows)
      list rows,
           id: :ew_item_list,
           bind: :row,                                   # the comparison follows the cursor
           columns: 2,
           spacing: 6,
           most_rows: least_rows,                        # more rows in a taller window
           autofocus: true,
           filter: ->(entry) { kept?(entry[:item]) },
           no_match: TEXTS[:no_item],
           empty: TEXTS[:no_items],
           on_submit: ->(picked) { pick(picked) },
           on_button: list_buttons,
           button_help: list_button_help
    end

    def kept?(item)
      types = filters - [FAVORITES]
      return false if filters.include?(FAVORITES) && !UI::Game.favorite?(item)
      return false unless types.empty? || types.include?(UI::Game.type_key(item))

      searched?(item)
    end
```

`filter:` asks `kept?` for every item. The Filter, the type and the search all narrow the same list;
the list's Remove row always shows. When nothing is left, `no_match:` says so.

`least_rows` sizes the list by the window the dialog stands in for, read through `opener_size`:

```ruby
    def least_rows
      size = opener_size                             # [width, height] of the window that opened it
      height = size ? [size[1], DIALOG_SIZE[1]].max : Graphics.height
      more = (height - DIALOG_SIZE[1]) * MORE_ROWS / MORE_ROWS_HEIGHT
      [LEAST_ROWS + more, 1].max
    end
```

### Equipping the pick

```ruby
    def pick(picked)
      close if Equipment_Window.equip(actor, slot, picked[:data])
    end
```

The dialog closes only when the game took the change; a refusal buzzes and keeps it open. The
change itself is in [Changing the game](#changing-the-game).

### The game's hotkeys on the list

The game's own item lists mark a favorite and show only the favorites by two of its extra buttons.
The list takes the same uses by their Game Hotkeys:

```ruby
    def list_buttons
      return {} if UI.typing?                        # none while the search types, so their keys type

      {
        FILTER_HOTKEY => -> { part(:ew_item_filter).open_menu },
        FAVORITE_HOTKEY => -> { mark_favorite }
      }
    end

    def list_button_help
      favorite = row_item && UI::Game.favorite_text(UI::Game.favorite?(row_item))
      { FILTER_HOTKEY => KEY_TEXTS[:filter], FAVORITE_HOTKEY => favorite }   # nil leaves the favorite out
    end

    def mark_favorite
      unless row_item
        what = row.is_a?(Hash) ? row[:text].inspect : "no row"
        return UI.buzz("a favorite mark on #{what}: it holds no item")   # the buzzer, and why in the log
      end

      UI.confirm_sound
      Equipment_Window.toggle_favorite(row_item)
    end
```

`part(:ew_item_filter)` hands out the select of that id, and `open_menu` opens its menu with the
keys in it. `UI.buzz` plays the game's buzzer and writes why into the log.

## The gem dialog

A click on a gem in the summary, or confirm on a line of the Gems tab, opens the gem dialog for that
socket:

![The gem dialog: the search, the color toggles, the gem list, the comparison and the key help](images/tutorial-gem-dialog.png)

1. The search.
2. A toggle per gem color; the number keys turn them on and off.
3. The gems of the bag that go into the socket, after a row that takes the gem out.
4. The socket's gem now, and after the pick.
5. The key help.

### Opening it, or refusing

```ruby
    def pick_socket(socket, from)
      item = current_item
      if UI::Equip.gems_fixed?(shown, item, slot)
        where = "socket #{socket + 1} of #{UI::Game.item_ref(item)}"
        return UI.buzz("#{where}: #{UI::Game.actor_ref(shown)} wears it where its gems cannot change")
      end

      UI.open GemDialog,
              actor: shown,
              slot: slot,
              socket: socket,
              on_change: ->(sockets) { part(from).pulse(sockets) }   # the changed sockets pulse once
    end
```

`from` is the id of the part the socket was picked in, the summary's gems or the Gems tab, so the
socket that changed pulses where the player looks.

The dialog guards itself too, since another mod or a script may open it on any slot:

```ruby
    def render
      title = format(TEXTS[:gem_title], UI::Game.slot_name(actor, slot), place + 1)
      picker title, "gem",
             gate: -> { changeable },        # the dialog's if:
             list: -> { gem_list },
             compare: -> { gem_compare },
             keys: { entries: key_entries } do
        color_toggles
      end
    end

    def changeable
      return true if UI::Equip.gems_changeable?(actor, slot)

      UI.buzz
      format(TEXTS[:fixed], UI::Game.slot_name(actor, slot), UI::Game.actor_ref(actor))
    end
```

A root's `if:` is asked every frame, and anything but true closes it, the answer as the reason. So
on a slot whose gems cannot change the dialog opens nothing: the buzzer plays, and the framework's
log says that the dialog did not open, and why.

### Color toggles on the number keys

```ruby
    def color_toggles
      toggle_group bind: :colors, multi: true, number_keys: true do   # 1 to 9 press the toggles
        color_filters.each do |color|
          toggle_item "",
                      icon: color[:icon],
                      value: color[:value],
                      tooltip: color[:tooltip],
                      disabled: color[:disabled],     # off where the bag has none, or another socket holds one
                      key: color[:value]
        end
      end
    end

    def kept?(gem)
      (colors.empty? || colors.include?(UI::Equip.gem_color(gem))) && searched?(gem)
    end
```

A [toggle group](toggle_group.md) with `number_keys: true` takes the digits by itself, with no
hotkey of the mod's own. The list keeps the gems of the colors that are on, and every gem while
none is.

### Now and after

```ruby
    def gem_compare
      captions = [TEXTS[:now], TEXTS[:after]]
      after_text, gem = after_side
      halves(height: SIDE_HEIGHT) do                             # as high wherever the cursor rests
        field(TEXTS[:now], caption_width: captions, width: 0, grow: 1) do
          gem_block(UI::Equip.sockets(item)[place])
        end
        field(TEXTS[:after], caption_width: captions, width: 0, grow: 1) do
          after_text ? text(after_text, typo: :body2, color: :dim) : gem_block(gem)
        end
      end
    end
```

Two [fields](field.md), "Now" and "After", whose captions line up since both name the same
`caption_width:`. The comparison keeps one height wherever the cursor rests, so the list above it
keeps its size.

### Setting the gem

```ruby
    def pick(picked)
      gem = picked[:remove] ? nil : picked[:data]
      preview = UI::Equip.gem_preview(item, place, gem)
      if preview[:unchanged]
        what = gem ? UI::Game.item_ref(gem) : "no gem"
        where = "socket #{place + 1} of #{UI::Game.item_ref(item)}"
        return UI.buzz("#{what} into #{where}: #{preview[:note][0].downcase}")
      end
      return unless Equipment_Window.change_gem(actor, slot, place, gem)   # a refusal keeps it open

      emit(:change, preview[:changed])     # the sockets the change touched, for the pulse
      close
    end
```

A pick that changes nothing buzzes. A pick the game refuses keeps the dialog open. A change tells
the window which sockets it touched and closes.

## Changing the game

The screens only read. Every change of the gear is a method of the module, which goes through the
game's own methods, plays the game's sounds and logs what happened:

```ruby
  def self.equip(actor, slot, item, quiet = false)
    item = nil if item == UI::Game::REMOVE
    taken = actor.equip_change_ok?(slot) ? change_slot(actor, slot, item) : false   # a fixed slot never changes
    return taken if quiet                  # inside Optimize: no sound, no log line per slot

    log_equip(actor, slot, item, taken)
    if taken
      Sound.play_equip
    else
      Sound.play_buzzer
    end
    taken
  end

  def self.change_slot(actor, slot, item)
    before = actor.equips[slot]
    actor.change_equip(slot, item)         # the game's own equip, with all its rules
    after = actor.equips[slot]
    return after.nil? if item.nil?

    !after.nil? && (after.equal?(item) || !after.equal?(before))
  end
```

`change_slot` asks the game afterwards whether it took the change, rather than assuming it did. The
log then says either "Equip for ..." or "Equip refused for ...: the slot is fixed".

Optimize and Clear run the game's own commands and log every slot before and after:

```ruby
  def self.optimize(actor)
    Sound.play_equip
    logging_slots(actor, "Optimize") do
      before = actor.equips.dup
      actor.optimize_equipments            # the game's Optimize first
      actor.equips.each_index do |slot|
        equip_strongest(actor, slot) unless actor.equips[slot].equal?(before[slot])
      end
    end
  end

  def self.clear(actor)
    Sound.play_equip
    logging_slots(actor, "Clear") { actor.clear_equipments }
  end
```

The game judges an item by its own parameters alone. So in each slot the game's Optimize changed,
`equip_strongest` then puts the item that raises the character's stats most, worked out by
`UI::Equip.stats_with` on a copy of the character.

Gems change through the game's socketing, after the framework's preview has said whether the game
would refuse:

```ruby
  def self.change_gem(actor, slot, socket, gem)
    item = UI::Equip.item(actor, slot)
    where = "socket #{socket + 1}"
    what = gem ? "#{UI::Game.item_name(gem)} into #{where}" : "the gem out of #{where}"
    why = UI::Equip.gem_preview(item, socket, gem, :actor => actor, :slot => slot)[:refusal]
    why ||= gem ? put_gem(item, socket, gem) : take_gem_out(item, socket)   # nil once the game took it
    if why
      log("Gems refused: #{what} of #{UI::Game.item_ref(item)}: #{why}")
      Sound.play_buzzer
    else
      log("Gems: #{what} of #{UI::Game.item_ref(item)}")
      Sound.play_equip
    end
    why.nil?
  end
```

Nothing tells the window that the gear changed: its pages read the gear through `UI::Equip` and
`UI::Game`, so they render again by themselves. The helpers the module uses inside stay private:

```ruby
  private_class_method :change_slot, :log_equip, :put_gem, :take_gem_out, :same_gem?,
                       :logging_slots, :slot_list, :equip_strongest, :strength
```

## Keys and the key help

### No hotkeys of its own

The window adds no key of its own. Confirm, cancel, the arrows, Tab and the shoulders do what they
do in every window ([Hotkeys](hotkeys.md#the-keys-every-window-knows)). Where the game's equip
screen uses one of its extra buttons, the window names that use's Game Hotkey:

```ruby
  # The game hotkeys that switch the character, as on the game's equip screen.
  CHARACTER_HOTKEYS = [:game_equip_previous_character, :game_equip_next_character]

  # The game hotkey that marks a favorite, as in the game's item lists.
  FAVORITE_HOTKEY = :game_every_screen_favorite

  # The game hotkey that shows only the favorites, as in the game's item lists.
  FILTER_HOTKEY = :game_every_screen_show_only_favorites
```

They go to `page_hotkeys:` on the window, to `on_button:` and `button_help:` on the item list, and
to `button:` on the Filter. A player who moves one of these uses in Options > Mods > Game Hotkeys
finds it moved in the window too, and the key help names the new key
([The game's extra buttons](hotkeys.md#the-games-extra-buttons)).

### Cancel

The window writes nothing for cancel. The game's cancel key and Numpad 0 step back the way the
player came: out of the search's typing, out of the Filter's menu, back from the details, and then
they close the window or the dialog. On the slot list, where the window opened, cancel closes it at
once, even while the details show.

### The key help

The key help names the keys of the part in focus. Each part that changes what the keys do sets
`keys_for` as it takes the focus, and `key_entries` answers the entries for it:

```ruby
    def key_entries
      back = { button: :B, text: KEY_TEXTS[:back] }                 # cancel, as the player bound it
      case keys_for
      when :slots
        change = { button: :C, text: KEY_TEXTS[:change] }           # confirm
        close_entry = { button: :B, text: KEY_TEXTS[:close] }
        [change] + (page == 1 ? tab_entries : []) + [shoulders_entry, close_entry]
      when :optimize, :clear
        [{ button: :C, text: UI::Game.term(keys_for) }, shoulders_entry, back]
      else
        gem_entries + tab_entries + [shoulders_entry, back]
      end
    end

    def tab_entries
      tabbed? && !UI.pad? ? [{ key: "Tab", text: KEY_TEXTS[:next_tab] }] : []
    end

    def shoulders_entry
      return { button: [:L, :R], text: KEY_TEXTS[:tabs] } if UI.pad? && page == 1 && tabbed?

      { hotkey: CHARACTER_HOTKEYS, text: KEY_TEXTS[:character] }    # named with a slash, such as "Q/W"
    end
```

An entry names a key by what it is, never by a letter of the mod's own: `button: :C` is confirm as
the player bound it, `hotkey:` a hotkey wherever it is bound, and `key: "Tab"` a key that never
moves. The way out comes last.

A gamepad's shoulders step the tabs in view that show two or more, else the window's page. So on a
gamepad, with the details in view, the shoulders step the details' tabs; elsewhere they switch the
character. `watch { UI.pad? }` renders the window again when the player picks up the gamepad or
puts it down, and the key help names whichever the shoulders do.

The dialogs follow the same idea, with `watch { UI.typing? }`: while the search types, Tab goes
back to the list, and the key help says so.

## Best practices

What the Equipment Window does, and where you see it:

- **Framework first.** Every screen is built from the framework's general parts and its readers of
  the game's data; the file draws nothing by hand. See [The window component](#the-window-component).
- **Sized to its content.** A window as large as what it holds, so the map shows around it at UI
  Size Medium and Small. See [The render](#the-render).
- **One module, short helpers.** Everything lives in `module Equipment_Window`, each page and each
  piece of a page is a method with a plain name, and shared pieces sit in `Parts`. See
  [Shared parts](#shared-parts).
- **Ids prefixed.** Every `id:` starts with `ew_`, so other mods' `UI.patch` finds the parts and no
  id clashes. See [Ids with the mod's prefix](#ids-with-the-mods-prefix).
- **Texts in constants.** `TEXTS`, `KEY_TEXTS`, the option row's constants and the constants before
  them hold every word the player reads, but the names of keys. See [Texts in constants](#texts-in-constants).
- **The game changes only through its methods.** `change_equip`, `optimize_equipments`,
  `clear_equipments`, `set_favorite_item` and the game's socketing, so the game's rules hold, and
  the game is asked afterwards whether it took the change. See [Changing the game](#changing-the-game).
- **Every action and refusal in the log.** `Equipment_Window.log` names the character, the slot and
  the item, and `UI.buzz` writes why a press was refused. See
  [A log line for everything](#a-log-line-for-everything).
- **The game's sounds.** The equip sound for a change, the buzzer for a refusal, the confirm sound
  for a favorite mark.
- **No hotkeys of its own.** The window mirrors the game's own uses by their Game Hotkeys, and the
  digits of the gem colors come from `number_keys:`. See [Keys and the key help](#keys-and-the-key-help).
- **Cancel closes.** Nothing to write: the game's cancel and Numpad 0 step back, then close. See
  [Cancel](#cancel).
- **The message skip and the mouse work.** A framework window ignores a press that began before it
  opened, so a held message skip never answers it; every part works with the mouse, and the
  summary is for the mouse alone.
- **A guard for the framework's version.** `Mod_Framework.at_least?` keeps the game's screen on an
  older framework. See [Opening in place of the game's screen](#opening-in-place-of-the-games-screen).
- **A way back to the game's screen.** The row of Options > Mods picks either screen, at the
  next call.
- **The game's own Ruby.** The game runs Ruby 1.9.2, so the file uses options Hashes, never keyword
  arguments of its own ([Rules for game scripts](mod.md#rules-for-game-scripts)).

## Where to go next

- The whole source:
  [`Equipment_Window.rb`](https://github.com/Pauliinchen/MGQ-Paradox-Mod-Collection/blob/main/Equipment_Window/Equipment_Window.rb)
  of the Mod Collection, and its
  [player README](https://github.com/Pauliinchen/MGQ-Paradox-Mod-Collection/blob/main/Equipment_Window/README.md).
- [Component](component.md): params, state, events and when a component renders again.
- [Mod](mod.md): your files, tags and logs; [Options](options.md) and [Hotkeys](hotkeys.md).
- The parts the window is made of: [Window](window.md), [Dialog](dialog.md), [Slides](slides.md),
  [Tabs](tabs.md), [List](list.md), [Aside](aside.md), [Header](header.md),
  [Slot row](slot_row.md), [Stat grid](stat_grid.md), [Lines](lines.md), [Select](select.md),
  [Toggle group](toggle_group.md), [Text field](text_field.md), [Field](field.md) and
  [Key help](key_help.md).
- [Game data](game_data.md): every call of `UI::Equip` and `UI::Game`.
- [Patch](patch.md): how another mod changes the window by its ids.

<!-- nav -->
---

[All components](README.md)
<!-- /nav -->
