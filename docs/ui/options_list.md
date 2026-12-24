<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Buttons and forms](README.md#buttons-and-forms)
<!-- /nav -->

# Options list

`options_list` shows the options rows mods add with `Mod_Framework::Options`, as *Settings → Mods*
shows them: a heading per mod, each row with its value in the
order the mod added them, and a help line under them that tells the row under the cursor, as many
lines high as the help needs, never cut. Each
heading has a thin line under it across the list, in the theme's edge color, so it reads apart from
a row in the warning color. Left and Right step a value, confirm steps it on or opens the list of a row with `list: true` (see [Options](options.md)), and a keybind row waits for its key as a [hotkey field](hotkey_field.md) does. Every
change is kept at once.

## Examples

### A mod's own rows

<!-- example: options_list-mod -->
```ruby
# Once, as the mod loads:
Mod_Framework::Options.add(:trap_message_time, "[Trap Templates] Message Time", "How long trap messages show.",
                           { 2 => "2 s", 3 => "3 s", 5 => "5 s" }, 3)
Mod_Framework::Options.add(:trap_sound, "[Trap Templates] Sound", "Whether a trap plays a sound.",
                           { 1 => "On", 0 => "Off" }, 1)

# In render:
options_list mod: "Trap Templates"
```
![A mod's options under its heading with the help line](images/options_list-mod.png)

`mod:` names the mod by the name in brackets its rows start with; the indented rows under them
belong to it too, and "Global" names the rows of no mod. A row with `tab:` shows on its own tab of Settings, such
as the Display tab, and not among the rows of its mod, as on the Mods tab. Without it the list shows every mod's
rows; `only:` keeps the rows its lambda answers true for.

### Beside the list of the mods

<!-- example: options_list-beside-mods -->
```ruby
options = Mod_Framework::Options.rows.reject { |row| Mod_Framework::Options.key_row?(row) }
stack row: true do
  list Mod_Framework::Options.mods(options), bind: :picked, submit_to: :mod_rows, id: :mods, width: 200
  options_list mod: picked, headings: false, only: ->(row) { !Mod_Framework::Options.key_row?(row) }, id: :mod_rows, width: :fill
end
```
![The mods with options on the left, the rows of the mod picked on the right](images/options_list-beside-mods.png)

This is how *Settings → Mods* shows them: a mod's options alone, as its keybinds are on the
Keybinds page. `Mod_Framework::Options.mods` lists the mods that have rows that show among the rows
it is given, the framework's own first; given the rows without the keybinds, it leaves out a mod with
keybinds alone. The rows of the mod the cursor points at show on the right at once, without their
heading (`headings: false`), and `only:` leaves their keybinds out. Confirm or Right goes into the
rows, cancel comes back to the mod, and Left on a row without arrows, such as one with `list: true`, does too. `on_enter` and
`on_leave` tell when the focus comes onto the rows and leaves them; `help:` is what the help line
says while the rows lack the focus, such as "The options of Camp Notes. Confirm to change
them.", the help of the row under the cursor without it.

### Button rows

<!-- example: options_list-press -->
```ruby
# Once, as the mod loads:
NWConst::Config::MOD_CONTENTS.insert(-2, { key: :camp_clear, name: "[Camp Notes] Clear Notes", sub: false, help: "Clears every note." })

# In render:
options_list mod: "Camp Notes", on_press: ->(key) { key == :camp_clear && clear_notes }
```
![A button row among the rows of a mod](images/options_list-press.png)

A row without a value (`sub: false`), as mods made for the Mod Config Menu add, is a button row:
confirm on it tells `on_press` its key with the confirm sound; an answer of false, or no
`on_press`, buzzes. A button row with a `press:` lambda of its own presses through it instead,
in every options list and at the title too, as the framework's *Reset Keybinds* does.

### Rows of your own

```ruby
options_list rows: -> { [{ heading: "Party Sheet", size: :normal }] + party_sheet_hotkeys }, hold_keys: true, untitled: "Base Game"
```

`rows:` shows the rows a lambda answers in place of those of *Settings → Mods*. A row `{ heading:
"Party Sheet" }` heads the rows under it, in the small font unless `size: :normal`; while the rows
hold a heading they show in their order, each by its `list_name:` or else its name without its
mod's, and the list adds no headings of its own. A heading's `place:` is the place a warning names
for its rows in place of the heading, as the Keybinds page's screen headings ("Map") name "Base
Game". A key a keybind row of them waits for is still judged against every keybind's key.

A row `{ note: "A mod's keybinds show here once it has run once." }` draws one line in the dim text
color that the cursor passes over, as the last line of the Keybinds tab at the title; a list whose
last rows are such lines shows them as its cursor reaches its last row.

`hold_keys: true` holds a key the player gives a keybind row instead of binding it, as the Keybinds
page does: the row shows the key in the warning color and nothing counts it yet. A key another row
has opens a warning that names that row and its place, the heading over it (its `place:` where it
has one) or `untitled:` for a row under none ("7 is already the key of Map: World Map in Base
Game. Confirm takes it from Map: World Map."), with Confirm and Cancel; the row shows the key in the error color while it asks. Confirm
holds the key, and the other row's loss of it: a keybind shows None, a game keybind its buttons, both
in the warning color. Cancel, the cancel key or Numpad 0 leave the row as it was. The held keys
outlast the list: `Mod_Framework::UI::Engine::HeldKeys.save(rows)` writes them in the order given,
each loss before the key that took it, and `HeldKeys.drop(why)` forgets them; `HeldKeys.held?`
tells whether any is held. The help of a held row reads "Not saved yet (was Q). Default: Q.". The
refusals of the framework's, the game's and the WASD keys stay.

### Hearing a change

<!-- example: options_list-change -->
```ruby
options_list mod: "Trap Templates", help_line: false,
             on_change: ->(key, value) { say("#{key} is now #{value}") }
```
![The same rows without the help line](images/options_list-change.png)

`on_change` gets the row's key and its value now. Read a value anywhere with
`Mod_Framework::Options.value(:trap_message_time)`.

### The keybinds of mods not loaded

<!-- example: options_list-hotkeys -->
```ruby
options_list hotkeys: :remembered, only: ->(row) { Mod_Framework::Options.key_row?(row) }, height: 220
```
![The keybinds of the framework and the mods under a heading per mod](images/options_list-hotkeys.png)

`hotkeys: :remembered` adds a row for every keybind the framework remembers from an earlier game for
a mod that is on but not loaded now, such as a Default mod at the title, as the Keybinds tab of
Settings does there; here `only:` keeps the keybind rows alone, grouped by mod. Confirm on a row
waits for a key, as a [hotkey field](hotkey_field.md) does, and the help says "Press the new key
for Chat in Classic. Esc keeps F5."; a key another keybind has is refused with the buzzer and "F5 is already the
key of [Level Cap] Open. Press another key, or Esc to keep F5."; Esc, Numpad 0, the pad's B or a
click outside keeps the old key; while a row waits nothing else acts. A key bound for a mod not
loaded applies once the mod loads.

### The help in a game window

<!-- example: options_list-help-window -->
```ruby
options_list mod: "Mod Framework", help_window: SceneManager.scene.instance_variable_get(:@help_window)
```
![The framework's rows with their help in the help window of Settings](images/options_list-help-window.png)

`help_window:` names a game window that shows a text, here the help window of Settings,
which then tells the row under the cursor in place of the help line. Lines past the window's last
one are joined onto that line, since the untranslated game's help window has two lines and the
translation's four.

### Rows that grey out, hide or stay the player's own

<!-- example: options_list-rules -->
```ruby
# Once, as the mod loads:
Mod_Framework::Options.add(:camp_show_gold, "[Camp Notes] Show Gold", "Whether the notes show the party's gold.",
                           { 1 => "On", 0 => "Off" }, 0, if: -> { $game_party.members.size > 1 },
                           disabled: -> { !$game_switches[12] }) { |value| show_gold(value == 1) }

# In render:
options_list mod: "Camp Notes"
```
![A row that is greyed out](images/options_list-rules.png)

`Options.add(key, name, help, values, default, params) { |value| }` and `Options.keep(key, name,
help, values, read, write, params)` take these params last:

| Param | Takes | About |
|---|---|---|
| `disabled:` | a lambda | while it answers true the row is greyed out and a change buzzes |
| `if:` | a lambda | the row shows only while it answers true, in *Settings → Mods* and the game's own options; the cursor and the help line follow |
| `list:` | true | the row changes only through the list of its values that confirm opens beside it |
| `tab:` | `Options::DISPLAY_TAB`, or `Options::GENERAL_TAB` on `Options.add` | the row shows on the Display tab of Settings, or among the game's own rows, instead of under its mod |
| `rule:` | true, on `Options.add` | a rule of one playthrough: kept in each save alone, greyed out at the title |

The block of `Options.add` runs with the new value after the save took it. The help may be a lambda
too, asked each time the help line shows it.

## Params, events and keys

Every part also takes [the params every part takes](README.md#params-every-part-takes).

<!-- generated: options_list -->
The options rows mods add with Mod_Framework::Options, as the Mods tab of Settings shows them: under a heading per mod, each with its value, in their order, and a help line under them that tells the row under the cursor.

Written `options_list ...`.

| Param | Takes | Default | Live | About |
|---|---|---|---|---|
| `mod:` | a text |  |  | the mod whose rows it shows, by the name in brackets its rows start with, such as "Camp Notes", with the indented rows under them, or "Global" for the rows of no mod, as Options.rows_of reads them, a row with tab: left out as on the Mods tab; every mod's by default |
| `headings:` | true, false | `true` |  | false leaves out the heading over each mod's rows, such as beside a list of the mods, and shows the rows in their order |
| `only:` | a lambda of one item, or its method name |  |  | a lambda of a row answering whether it shows, such as ->(row) { row[:key] != :camp_debug } |
| `rows:` | a lambda without arguments answering rows as those of the Mods tab of Settings |  |  | the rows it shows in place of those of the Mods tab of Settings, such as every keybind's; its rows' keys are judged against every keybind's; a row { heading: "Party Sheet", size: :normal } heads the rows under it, its place: the place a warning names for them in place of the heading, a row { note: "..." } draws one dim line that takes no cursor, and rows that hold a heading or a note show in their order, each by its list_name: or else its name without its mod's, without the headings of the mods |
| `hold_keys:` | true, false | `false` |  | true holds a keybind row's new key until Mod_Framework::UI::Engine::HeldKeys saves or drops it: the row draws in the warning color, and a key another row holds opens a warning instead of a refusal, whose Confirm holds the key and that row's loss of it |
| `untitled:` | a text |  |  | the place a warning names for a row under no heading of rows:, such as "Base Game" |
| `start:` | a Symbol or a text |  |  | the key of the row the cursor starts on, such as :window_tone; the first row by default |
| `hotkeys:` | `:remembered` |  |  | :remembered adds a keybind row for every keybind remembered from an earlier game of the mods that are on and not loaded now, such as the Default mods' at the title, as the Keybinds tab of Settings shows them there |
| `help_line:` | true, false | `true` |  | the help line under the rows |
| `up_cancels:` | true, false | `false` |  | a fresh Up on its first row takes cancel, as rows under a tab row go back to it, the opposite of Down entering them; a held Up stops there |
| `help_window:` | a game window that shows a text with set_text, such as the scene's help window |  |  | a game window that shows the row's help in place of the help line, such as the help window of the game's Options |
| `empty:` | a text |  |  | what it says without rows |
| `game_rows:` | a game list window that draws its rows with draw_item, such as the scene's options rows |  |  | a game list window, such as the game's Config rows, whose rows its rows look like: that row height, the cursor over that window's cursor box, the names and the values in its columns and font size, at the same share of a narrower row, every value Left and Right step between its arrows, a keybind's key and the value of a row with list: true without; measured from the window's rows, the last measure kept while the window has none |

| Event | Tells |
|---|---|
| `on_change` | the key of the row the player changed and its value now, a keybind row's key code |
| `on_press` | the key of a button row the player confirmed; answering false buzzes, and without on_press a button row buzzes |
| `on_enter` | nothing; the focus came onto its rows |
| `on_leave` | nothing; the focus left its rows |

**Keys:** Up and Down move; Left and Right step a row's value, dimmed at its end, and on a row without a value or with list: true move to the part beside; confirm steps a value on, opens the list of a row with list: true, the only way to change it, presses a button row or has a keybind row wait for its key, as hotkey_field does: the help says "Press the new key for Chat in Classic. Esc keeps F5.", a key another keybind has is refused with the buzzer and the help names that keybind (with hold_keys: a warning asks, Confirm or Cancel), and Esc or Numpad 0 keeps the old key; while a row waits nothing else acts

**Pad:** as the keys; B keeps a waiting row's key

**Mouse:** a click on a value's arrows steps it; a click on a row picks it; a click outside a waiting row keeps its key
<!-- /generated -->

<!-- nav -->
---

← [Hotkey field](hotkey_field.md) · [All components](README.md) · [Text](text.md) →
<!-- /nav -->
