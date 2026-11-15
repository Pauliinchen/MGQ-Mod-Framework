<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Your mod](README.md#your-mod)
<!-- /nav -->

# Hotkeys

`Mod_Framework::Hotkeys` keeps the hotkeys of every mod. A mod defines a hotkey once, and the player
binds it to another key in Options > Mods, or at the title in the Mod Configuration. A screen needs
no hotkey of its own, since the keys below reach every part: give a part a hotkey only where players
asked for one or where your screen mirrors one of the game's own that has it.

## The keys every window knows

They work in every window of the framework as in the game's own menus, and mods do not redefine
them. The player binds the game's buttons in F1.

| Key | Keyboard | Pad | Does |
|---|---|---|---|
| Confirm | Enter, Space, Z | A | press, pick, go into a box |
| Cancel | Esc, X, Numpad 0 | B | step back, then close |
| Arrows | arrow keys | d-pad, stick | move the focus and the cursor |
| Q, W | Q, W | | the window's page, such as the Equipment Window's characters |
| Page Up, Page Down | Page Up, Page Down | | page the focused list |
| Tab, Shift+Tab | Tab | | step the nearest tabs, or go into the window's text field and back |
| Shoulders | | LB, RB | the tabs in view that show two or more, else the window's page |
| Jump Out of a List | Ctrl + arrow | A held + d-pad | leave a list toward the parts around it |
| Arranging | left Alt + drag | | move a part; Alt + double click puts it back |

Cancel is the game's cancel key as the player bound it, plus Numpad 0. The framework's own hotkeys
are bindable like a mod's: Accept Notification (Y) and Decline Notification (N), which answer a
question box and the first offer of the notices, Move Up (I) and Move Down (K) in the Mod List, and
Jump Out of a List (Ctrl).

## Examples

### Defining a hotkey

```ruby
module Camp_Notes
  UI = Mod_Framework::UI

  # H on the map writes the party leader's name into the log.
  Mod_Framework::Hotkeys.define(:camp_notes_leader, key: "H", name: "[Camp Notes] Note the Leader",
                                help: "Writes the name of the party leader into the log.",
                                scenes: [Scene_Map]) do
    Mod_Framework.log("#{UI::Game.leader.name} leads the party")
  end
end
```

- `key:` takes a name (`"G"`, `"F5"`) or a key code. `name:` starts with your mod's name in
  brackets, which puts the hotkey after your options under "Hotkeys". The block runs on the
  `scenes:` given, on every scene without.
- Start the hotkey's own name with your mod's name (`:camp_notes_leader`): a second definition
  of a name is refused.
- `log:` names where a failing block is logged, such as your mod's module.

### A key in each layout

The player picks Classic or WASD in *Controls*, and every hotkey has a key in each. `key:` is the
Classic key, and `wasd_key:` the WASD key, `key:` again without it. WASD takes no key it uses
itself (W, A, S, D, E, R, Q and the framework's own keys) and none of the number row's 1, 2 and
3, which are the game's extra buttons there: a hotkey whose WASD key is one of them has no key in
WASD, its row shows *None* until the player binds one, and the log says why once.

```ruby
# E confirms in WASD, so the Emote Wheel moves to G there.
Mod_Framework::Hotkeys.define(:mgq_online_emotes, key: "E", wasd_key: "G", name: "[MGQ Online Hotkeys] Emote Wheel",
                              help: "Opens the wheel of emotes.") { open_emotes }
```

- Each layout keeps its own binding: a key bound in Classic never counts in WASD, and the other
  way round. The store keeps the WASD key under the setting with `_wasd` added, such as
  `key_mgq_online_emotes_wasd`.
- `code`, `label`, `pressed?`, the key rows and the key help answer the layout in use;
  `Hotkeys.code(name, :classic)` or `:wasd` asks one layout.
- `Hotkeys.held?(name)` tells whether the hotkey's key is held now, quiet whenever `pressed?` is,
  for a mod that mirrors a held hotkey.

### A hotkey that opens a window

`hotkey :name` in a component class, after the definition, opens that component with the hotkey
and closes its window by it again. `hotkey:` on a `button` presses it, and `show_key: true` draws
the bound key before its text, "J: Journal". A [key help](key_help.md) names by itself the hotkeys
of the part in focus and of the parts it lies in, such as the window's.

```ruby
module Camp_Journal
  UI = Mod_Framework::UI

  Mod_Framework::Hotkeys.define(:camp_journal_open, key: "J", name: "[Camp Journal] Open",
                                help: "Opens the journal of the camp.", scenes: [Scene_Map])

  # The journal, which J opens and closes.
  class JournalWindow < UI::Component
    hotkey :camp_journal_open

    def render
      window "Camp journal", width: 320 do
        text "The party rests by the fire."
        key_help
      end
    end
  end
end
```

## Rules

- **The framework's keys are never a hotkey's.** A `key:` on Tab, Enter, Space, the arrows, Page Up,
  Page Down, Home, End, the Menu key, the left Alt, the jump key, Esc, Numpad 0 or a key F1 binds to
  confirm, cancel, L or R (such as Z, X, Q and W) is refused with a line in the log, and the hotkey
  stays unbound. A key kept from an older binding there is ignored, and the hotkey keeps its default.
- **No two hotkeys share a key the player bound.** Where a kept key, or a default in place of a
  refused one, is another hotkey's, the hotkey stays unbound with a line in the log until the player
  binds it a key. Two defaults may share a key.
- **A hotkey stays quiet** while any mod types, while a window above holds the game's buttons, while
  its part is hidden, and outside its `scenes:`; the log names each refusal. On a key F1 binds to
  one of the game's extra buttons (Shift, A, S and D) it works wherever no screen uses that button.
- **A hotkey of a mod that is not loaded is remembered,** so the Mod Configuration lists it while
  the mod is on, and a key the player binds there reaches it once the mod defines it again. Once
  the mod loads without defining it, it is forgotten.
- `Hotkeys.pressed?(name)`, `held?(name)`, `code(name)`, `label(name)` and `bind(name, code)` read
  and change a hotkey from your code, in the layout in use. A key bound to the hotkey's own default
  forgets the binding, so the hotkey follows its default again.

## The game's own uses: Game Hotkeys

Every use the game makes of its extra buttons (A, X, Y, Z, L, R), of Ctrl and of F5, F6 and F8 is a
hotkey of the framework in the group "[Game Hotkeys]", one screen of the game each, such as
`:game_map_world_map` (Map: World Map) or `:game_skip_messages` (Messages: Skip Messages). Each
follows its button, and so the layout and F1, until the player binds it a key in *Options > Mods >
Game Hotkeys*; then the game's own reads of that button answer from the key inside that use's
places alone, and the game's help texts there name the key. A gamepad's press of the button still
counts.

- `Hotkeys.label(:game_map_world_map)` names what its row shows: the button's keys while it
  follows them ("Q", "S or D"), else the key.
- `Hotkeys.held?(:game_skip_messages)` and `pressed?` answer as the game's own read would, such as
  for a mod that mirrors the player's message skip; `code` answers 0 while the use follows its
  button.
- Game hotkeys of two different menu screens may share a key, since two menu screens never show at
  once; against every other hotkey the rules below hold.
- *Reset Hotkeys* under *Controls* forgets every key bound in the layout in use, the game
  hotkeys' and the mods' alike, and keeps the other layout's.
- The engine's own keys are game hotkeys of *Game Window* too: Key Settings (F1), Frame Rate (F2),
  Back to Title (F12) and Engine Fullscreen (Alt+Enter). The engine reads them past the game's
  scripts, so once the player moves one, the framework's DLL answers the engine for it: the old key
  does nothing and the new key does what the old one did. The DLL takes over the engine's checks of
  the keyboard only then, and the log says how. A moved engine key stays quiet while a field types
  or a key row waits, and the game's buttons stay idle while it is held. Engine Fullscreen goes back
  on its row by Alt+Enter, the one chord a key row takes.

## The game's extra buttons

Where your screen mirrors one of the game's own that uses its extra buttons, a window, dialog,
paper, stack or list takes them with `on_button: { z: -> { open_filter } }` (the game's `:a`, `:x`,
`:y` and `:z`: Shift, A, S and D on the keyboard), and `button_help: { z: "Filter" }` names them in
the key help, "D: Filter".

Where the use your screen mirrors is one of the Game Hotkeys above, name the Game Hotkey in place of
the button, so a player who moved the use finds it moved on your screen too, and the key help names
the key it is on:

```ruby
module Camp_Gear
  UI = Mod_Framework::UI

  # The Filter mirrors the game's Show Only Favorites. Moved to 8, 8 opens the Filter here and the
  # key help reads "8: Filter"; the equip screen's character paging steps the page.
  class GearWindow < UI::Component
    def render
      window "Gear" do
        paper on_button: { game_every_screen_show_only_favorites: -> { Mod_Framework.log("filter") } },
              button_help: { game_every_screen_show_only_favorites: "Filter" },
              on_page: ->(step) { Mod_Framework.log("character #{step}") },
              page_hotkeys: [:game_equip_previous_character, :game_equip_next_character] do
          button "Sword", on_click: -> {}
        end
        key_help entries: [{ hotkey: :game_every_screen_favorite, text: "Favorite" }]
      end
    end
  end
end
```

- `on_button:` and `button_help:` take a Game Hotkey in place of a button symbol (its one button must
  be X, Y or Z). `page_hotkeys: [before, after]` names the two Game Hotkeys that step `on_page`, such
  as the equip screen's Previous and Next Character. `select ... button:` takes one too, and its open
  menu closes by it. While the hotkey follows its button, nothing changes; once moved, its key
  presses the part in place of the button's keyboard key, and a gamepad's button still does.

## Outside the framework's parts

- `UI.typing?` tells whether the player types into a text field of any mod now; meanwhile every
  hotkey defined through `Mod_Framework::Hotkeys` stays quiet. A mod that reads keys itself, such
  as through GetAsyncKeyState, skips them while `UI.typing?` is true.
- `UI.cancel?` tells whether the player cancelled in this frame by the keys every window takes, for
  a sprite of your own.
- Hints name the keys as the player bound them, in the layout the player picked in *Controls*:
  `UI.close_hint` gives "X or Numpad 0: close" in Classic and "Esc or Numpad 0: close" in WASD, and
  `UI.cancel_keys` "X or Numpad 0" ("Esc or Numpad 0" in WASD and while a field types). Never write
  "Esc" into a hint yourself, and name the game's buttons through `UI::Game.key_name` or a
  `key_help` entry, never as a letter of your own.
- Read the game's buttons through the game's `Input` (or `UI.cancel?`); they follow the layout, so
  in WASD `Input.press?(:X)` answers the number row's 1, not A.
- `UI.pad?` tells whether the player used a gamepad last, so a hint of your own names the pad's
  buttons.
- `UI.pad_trigger?(:L)` tells whether one of the game's buttons went down on a gamepad in this
  frame and not on the keyboard, so the pad's shoulders step the tabs of a sprite of your own while
  Q and W stay for its page.

<!-- nav -->
---

← [Options](options.md) · [All components](README.md) · [Settings](settings.md) →
<!-- /nav -->
