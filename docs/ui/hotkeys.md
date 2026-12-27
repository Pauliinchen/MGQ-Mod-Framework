<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Your mod](README.md#your-mod)
<!-- /nav -->

# Keybinds

`Mod_Framework::Hotkeys` keeps the keybinds of every mod. A mod defines a keybind once, and the player
binds it to another key on the Keybinds tab of Settings, at the title and in the game. A screen needs
no keybind of its own, since the keys below reach every part: give a part a keybind only where players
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
| Jump Out of a List | Ctrl + arrow | A held + d-pad | leave a list toward the parts around it, or an [area](#areas) whole |
| Arranging | left Alt + drag | | move a part; Alt + double click puts it back |

Cancel is the game's cancel key as the player bound it, plus Numpad 0. The framework's own keybinds
are bindable like a mod's: Accept Notification (Y) and Decline Notification (N), which answer a
question box and the first offer of the notices, Move Up (I) and Move Down (K) in the Mod List, and
Jump Out of a List (Ctrl).

### Areas

A part marked `area: true`, one of the [params every part takes](README.md#params-every-part-takes),
is one area, and so is every plane, such as the hive of a [color picker](color_picker.md), which
takes every arrow itself. The plain arrows move the focus only inside the area it lies in and stop
at its edge; the parts of a window outside every area are one area together. Jump Out of a List
with an arrow leaves an area whole from any part inside it, to the part or the area beside it that
way, and comes into an area on the part that held the focus there last, else its first. Mark each
pane of a window the player moves between, such as the parts and the picker of the
[Theme window](theme_window.md). An area may hold areas, as that picker holds its field, its
brightness bar and the column of its other fields: the keybind leaves the nearest area around the
focus, so give every key stop of such an area an area of its own. Without areas the arrows walk the whole window, and the keybind
leaves only the list or the row the focus stands in.

A window with several areas may take `cancel_home: true`: cancel anywhere in it moves the focus back
to the part it opened on, which a part with `autofocus:` names, and closes the window only there.

## Examples

### Defining a keybind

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

- `key:` takes a name (`"G"`, `"F5"`), a key code, or `:none` for a keybind without a key until the
  player binds one. `name:` starts with your mod's name in
  brackets, which names the keybind in the log; the Keybinds page lists it under the title the Mod
  List shows for your mod, without the brackets; a group named "... Hotkeys" reads "... Keybinds"
  wherever the player sees it. The block runs on the `scenes:` given, on every
  scene without.
- Start the keybind's own name with your mod's name (`:camp_notes_leader`): a second definition
  of a name is refused.
- `over_windows: true` lets the keybind work while a window of another mod is open, too. Give it to a
  key the player needs at any moment and that takes nothing away from the open window, such as a bug
  report or a screenshot; leave it out for a key that opens a list or uses an item. It counts for the
  block, `pressed?` and `held?`, not for a component the keybind opens with `hotkey :name`. The
  keybind still stays quiet for every other reason, such as while the player types or while a menu or
  a select's list opened from a part is open.
- `log:` names where a failing block is logged, such as your mod's module.

### A key in each layout

The player picks Classic or WASD in *Layout*, the first row of the Keybinds page, and every keybind has a key in each. `key:` is the
Classic key, and `wasd_key:` the WASD key, `key:` again without it. WASD takes no key it uses
itself (the keys of its rows Up, Down, Left, Right, Confirm and Cancel, W, S, A, D, E and Esc by
default, R, Q and the framework's own keys): a keybind whose WASD key is one of them has no key in
WASD, its row shows *None* until the player binds one, and the log says why once. The number
row's 1, 2 and 3 are the game's extra buttons in WASD, as Shift is in both: a keybind keeps them,
and where a screen of the game reads that button, the button wins there, logged once.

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
- `Hotkeys.held?(name)` tells whether the keybind's key is held now, quiet whenever `pressed?` is,
  for a mod that mirrors a held keybind.

### A keybind that opens a window

`hotkey :name` in a component class, after the definition, opens that component with the keybind
and closes its window by it again. `hotkey:` on a `button` presses it, and `show_key: true` draws
the bound key before its text, "J: Journal". A [key help](key_help.md) names by itself the keybinds
of the part in focus and of the parts it lies in, such as the window's. A press the window's `if:`
refuses is logged with the gate's answer, in the log the keybind's `log:` names too, and with
`buzz: true` in the definition it plays the buzzer.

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

### A keybind another part reads

A part that takes a keybind's presses itself, such as a bar whose button the keybind presses
through `hotkey:` or that asks `pressed?`, claims them with `Hotkeys.claim(name, holder)` while it
shows and gives them back with `Hotkeys.release(name, holder)`. While claimed, the keybind's block
and the component its class opens do nothing, and that component's window leaves the keybind to
the holder, so the key is read once. The holder reads the keybind over an open window too, so it can
close or switch its own; it asks `UI.busy?` before it opens anything else. `Hotkeys.claimed_by(name)`
tells the holder; the log names each claim and release. F12 gives every claimed keybind back, so a part claims again as it shows again.

```ruby
module Camp_Bar
  UI = Mod_Framework::UI

  # The bar with the journal's button: J goes to the bar while it shows.
  class Bar < UI::Component
    def mounted
      Mod_Framework::Hotkeys.claim(:camp_journal_open, "the Camp Bar")
    end

    def unmounted
      Mod_Framework::Hotkeys.release(:camp_journal_open, "the Camp Bar")
    end

    def render
      hud anchor: :bottom do
        button "Journal", hotkey: :camp_journal_open, on_click: -> { UI.open(Camp_Journal::JournalWindow) }
      end
    end
  end
end
```

## Rules

- **The framework's keys are never a keybind's.** A `key:` on Tab, Enter, Space, the arrows, Page Up,
  Page Down, Home, End, the Menu key, the left Alt, the jump key, Esc, Numpad 0 or a key F1 binds to
  confirm, cancel, L or R (such as Z, X, Q and W) is refused with a line in the log, and the keybind
  stays unbound. A key kept from an older binding there is ignored, and the keybind keeps its default.
- **No two keybinds share a key the player bound.** Where a kept key, or a default in place of a
  refused one, is another keybind's, the keybind stays unbound with a line in the log until the player
  binds it a key. Two defaults may share a key.
- **On the Keybinds page a key is held until saved.** A key the player presses on a row shows yellow
  and counts nowhere until the player leaves the page and answers *Save* in the save question;
  *Cancel* drops every held key. A key another keybind has opens a warning that names that keybind and
  its place ("7 is already the key of Map: World Map in Base Game."), with *Confirm* and *Cancel*.
  Confirm takes the key from that keybind in the held keys: a mod's or the framework's shows None, a
  game keybind its buttons, both yellow, and Save writes it (`Hotkeys.unbind`). Cancel leaves the row
  as it was.
- **A keybind stays quiet** while any mod types, while a window above holds the game's buttons, while
  its part is hidden, and outside its `scenes:`; the log names each refusal. On a key F1 binds to
  one of the game's extra buttons (Shift, A, S and D) it works wherever no screen uses that button.
- **Over an open window only its own mod's keybinds work:** those of the mod that opened the topmost
  window or wheel, or defined its component, whether they run a block or your code asks `pressed?` or
  `held?`. A keybind defined with `over_windows: true` works over the windows of every mod. While a
  menu or a select's list opened from a part is open, no such keybind works, not even its own mod's,
  since the menu lies above everything the keybind could open.
- **A keybind of a mod that is not loaded is remembered,** so the Keybinds tab at the title lists it
  while the mod is on, and a key the player binds there reaches it once the mod defines it again. Once
  the mod loads without defining it, it is forgotten. A mod with a part for the title loads the rest
  only as a game is entered; that part calls `Hotkeys.forget(name)` for a keybind the mod no longer
  defines, so the title does not list it.
- `Hotkeys.pressed?(name)`, `held?(name)`, `code(name)`, `label(name)` and `bind(name, code)` read
  and change a keybind from your code, in the layout in use. A key bound to the keybind's own default
  forgets the binding, so the keybind follows its default again. `bind(name, code, :classic)` or
  `:wasd` binds it in one layout.

## The game's own uses: Game Hotkeys

Every job the game does with its extra buttons (A, X, Y, Z, L, R), with Ctrl and with F5, F6 and F8
is one keybind of the framework in the group "[Game Hotkeys]", such as `:game_world_map` (Movement:
World Map), `:game_previous_page` (Menu: Previous Page) or `:game_skip_messages` (Dialogue: Skip).
The Keybinds page lists them first, under the sections *Game Window*, *Movement* and *Menu*, then
the headings of the screens that have jobs of their own (*Skills*, *Equip*, ...), then *Dialogue*,
each row named by its job ("World Map" under "Movement"). A job the game does in several screens is
one row: *Remove* takes off equipment, gems, abilities and party members alike. Jobs of one kind
join across screens into one row under *Menu* too: *Previous* and *Next* sort in Job Change and
scroll the Library's text, *Use* heals the party in the main menu and uses EXP items in Job Change,
*Open* opens the gems of a slot, the ability sets and the poker rules, and *Remove* also hides a
skill type. Each follows its button, and so the layout and F1, until the player binds it a key
there; then the game's own reads of that button answer from the key inside that job's places alone,
and the game's help texts there name the key. A gamepad's press of the button still counts. Where a
screen read another button for a joined job, the job follows its row's button there: the ability
sets and the poker rules open on S (the game's Y) in place of D and Shift, and their key help names S.

| Section | Rows and actions |
|---|---|
| Game Window | Display Mode `:game_fullscreen`, Window Size `:game_window_size`, Key Settings `:game_key_settings`, Frame Rate `:game_frame_rate`, Back to Title `:game_back_to_title`, Engine Display Mode `:game_engine_fullscreen` |
| Movement | in WASD alone Up `:game_up`, Down `:game_down`, Left `:game_left`, Right `:game_right`; Dash `:game_dash`, World Map `:game_world_map`, Shortcut `:game_shortcut` |
| Menu | in WASD alone Confirm `:game_confirm`, Cancel `:game_cancel`; Previous Page `:game_previous_page`, Next Page `:game_next_page`, Details `:game_details`, Remove `:game_remove`, Favorite `:game_favorite`, Show Only Favorites `:game_show_only_favorites`, State Info `:game_state_info`, Previous `:game_previous`, Next `:game_next`, Use `:game_use`, Open `:game_open` |
| Dialogue | Skip `:game_skip_messages`, Fast Text `:game_fast_text`, Hide Window `:game_hide_window`, Novel Window `:game_novel_window`, Auto Mode `:game_auto_mode` |

The screens' own rows take `:game_` and their job's name the same way, such as `:game_sort_skill_types`
(Skills: Sort Skill Types) or `:game_sort` (Party: Sort).

- `Hotkeys.label(:game_world_map)` names what its row shows: the button's keys while it
  follows them ("Q", "S or D"), else the key. A row that follows its buttons draws its key dim, as
  the game's default rather than a bound key, so several rows may show the same key.
- `Hotkeys.held?(:game_skip_messages)` and `pressed?` answer as the game's own read would, such as
  for a mod that mirrors the player's message skip; `code` answers 0 while the job follows its
  button.
- In WASD Skip, Shortcut and Novel Window have keys of their own, Ctrl, F and H, so the number row's
  1, 2 and 3 do nothing in their places; Auto Mode follows Q alone there. Each holds its key as a
  default: a key the player takes for another keybind leaves it on its button until *Reset Keybinds*
  or its own key puts it back.
- The rows of two different screens may share a key, since two screens never show at once; the rows
  of the four sections share none, and against every other keybind the rules below hold.
- In WASD the rows Up, Down, Left, Right, Confirm and Cancel bind the keys of those buttons (W, S,
  A, D, E and Esc by default). They never lose their key, and no other keybind takes it: a keybind
  kept on such a key reads its default, logged. `UI::Game.key_name(:C)` and the key help name
  confirm and cancel by those keys.
- *Reset Keybinds*, the second row of the Keybinds page, forgets every key bound in the layout in
  use, the game keybinds' and the mods' alike, and keeps the other layout's.
- The engine's own keys are game keybinds of *Game Window* too: Key Settings (F1), Frame Rate (F2),
  Back to Title (F12) and Engine Display Mode (Alt+Enter). The engine reads them past the game's
  scripts, so once the player moves one, the framework's DLL answers the engine for it: the old key
  does nothing and the new key does what the old one did. The DLL takes over the engine's checks of
  the keyboard only then, and the log says how. A moved engine key stays quiet while a field types
  or a key row waits, and the game's buttons stay idle while it is held. Engine Display Mode goes back
  on its row by Alt+Enter, the one chord a key row takes. Wherever the framework sizes the game,
  Engine Display Mode, moved or not, switches the Display Mode between Window and Borderless, the
  framework's fullscreen, in place of the engine's fullscreen, as Display Mode (F5) does (see
  [Screen](screen.md)).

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
  # key help reads "8: Filter"; Previous Page and Next Page step the page.
  class GearWindow < UI::Component
    def render
      window "Gear" do
        paper on_button: { game_show_only_favorites: -> { Mod_Framework.log("filter") } },
              button_help: { game_show_only_favorites: "Filter" },
              on_page: ->(step) { Mod_Framework.log("character #{step}") },
              page_hotkeys: [:game_previous_page, :game_next_page] do
          button "Sword", on_click: -> {}
        end
        key_help entries: [{ hotkey: :game_favorite, text: "Favorite" }]
      end
    end
  end
end
```

- `on_button:` and `button_help:` take a Game Hotkey in place of a button symbol (its one button must
  be X, Y or Z). `page_hotkeys: [before, after]` names the two Game Hotkeys that step `on_page`, such
  as Menu's Previous Page and Next Page. `select ... button:` takes one too, and its open
  menu closes by it. While the keybind follows its button, nothing changes; once moved, its key
  presses the part in place of the button's keyboard key, and a gamepad's button still does.

## Outside the framework's parts

- `UI.typing?` tells whether the player types into a text field of any mod now; meanwhile every
  keybind defined through `Mod_Framework::Hotkeys` stays quiet. A mod that reads keys itself, such
  as through GetAsyncKeyState, skips them while `UI.typing?` is true.
- `UI.cancel?` tells whether the player cancelled in this frame by the keys every window takes, for
  a sprite of your own.
- Hints name the keys as the player bound them, in the layout the player picked in *Layout*:
  `UI.close_hint` gives "X or Numpad 0: Close" in Classic and "Esc or Numpad 0: Close" in WASD, and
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
