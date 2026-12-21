<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Services](README.md#services)
<!-- /nav -->

# Game windows

While *Game Screens* says *New Look*, the framework draws the game's own windows on the map, in
battle, in the novel and in Poker and Slot through one view of its own, and those of a menu screen
in one window, its [screen frame](redraw_scene.md#the-games-menu-screens-in-the-screen-frame). The
game still makes,
opens, closes and draws its windows and keeps every rule, key, text and timing; each window only
draws nothing while the framework draws what it drew in its place, at the framework's scale. The
windows of mods are left alone, and *Old Look* gives every window back to the game. A
[UI.patch](patch.md) of a window's class changes how its view lies; [Replace window](replace_window.md)
draws a component of your own in its place instead.

## Examples

### A game window in a zone of the screen

```ruby
UI.patch("Window_SimpleStatus") { |hp| hp.set zone: { at: :bottom_left, name: "Hero HP" } }
```

Luka's HP shows at the screen's bottom left instead of the top right, framed as the game frames
it, and the player moves it with Alt under the name "Hero HP". `order:` puts it among the other
parts of that zone, as `order:` of a [HUD](hud.md) does, and `width:` gives the width inside its
frame.

### A game window left to the game

```ruby
UI.patch("Window_Gold") { |gold| gold.set draw: :game }
```

The gold draws as the game draws it, in the game's skin and size, while the windows around it are
the framework's.

## How a window is drawn

- **Which windows.** The windows of the classes the game's scripts define, its translation's
  too, made on the map, in battle, in the novel and in Poker and Slot. A class all of whose own
  methods come from a file of the `Patch` folder is a mod's and keeps its own drawing; so does
  `Window_Base` itself, which plugins draw on as a plain canvas, such as the enemies' HP bars.
  The log names each class once with the file it comes from.
- **Where.** Each view lies where the game places its window. On the map and in the novel the
  game's windows keep the band in the middle of the framework's screen, the window against the
  screen's top or bottom edge keeping to it, and the window a mod puts against the room beside a
  docked part ([UI.game_room](component.md)) lying flush on that part; the battle's lie in the
  game's whole screen at the bottom middle (`box: :bottom`), and Poker's and Slot's where the game places them on the art
  (`box: :art`), see [Hud](hud.md#where-the-game-places-its-windows).
- **Look.** A window that draws its frame shows in a frame, a message on the dim strip shows on
  the dim strip, a window without a frame that keeps a dark strip behind it, such as the battle's
  log, on a strip that ends under its last line; any other shows what it draws alone. A help, such
  as the battle's, ends under its last line too, holding two lines at least, or one where the game's
  holds one, and keeps the tallest height it needed. The game's own strips and darkenings hide while
  the view draws.
- **The windows a window keeps.** A window the game keeps inside another, and not in its scene
  itself, draws in that window's view: beside it in a box of its own, such as the message's name
  box and choices, or in its contents where it lies inside it, such as the Yes and No of a
  question. It hides with the window that keeps it, such as with the message under *Hide Window*.
- **When.** A view shows while the game shows its window; a help window only with a text, and a
  strip only while its window draws something.
- **Ids.** A view's id is its patch's `id:`, else `mf_` and its class's name in lower case, such
  as `#mf_window_gold`; the frame of its window ends in `_window`. A box of a window another keeps
  takes that window's id and the end of the variable it is kept in, such as `#mf_message_name`
  for the message's `@name_window`.

`set` on a game window takes these besides the params [Patch](patch.md) lists:

| Param | Takes | Does |
|---|---|---|
| `draw:` | `:game` | leaves the window to the game's drawing |
| `id:` | a Symbol or a text | the view's id |
| `box:` | `:bottom`, `:art` | the game's whole screen at the bottom middle, or the window's place on the art |
| `zone:` | `{ at:, order:, name:, width: }` | the view alone in a zone of the screen, coming and going as the game shows the window, the pointer passing through it |
| `press:` | `{ click:, right_click:, wheel:, active: }` | the game's buttons a click or the wheel on the view presses, see [Contents](contents.md#keys-the-pointer-presses) |
| `z:` | a whole number | the view's depth among the views of its screen |
| `tabs:` | a lambda of the window, or its method's name, answering names | a [screen frame](redraw_scene.md#the-games-menu-screens-in-the-screen-frame) draws a window that lays its items in one row and is no command window as [tabs](tabs.md#a-game-windows-commands), one per name, such as the newest translation's tab row of Config |

## The room of the game's message

A box docked along an edge with `dock:` and `edges:` (see [HUD](hud.md#a-bar-docked-at-its-own-size)),
such as the [Bar](ui_additions.md) of UI Additions, claims the band along its whole edge. The game's
message, its name box, its choices, its number input and its gold window keep out of that band, in
both looks: each takes its place by the game's own rule in the room the bands leave, so a message
along the bottom stands on a bar at the bottom, and one in the middle moves aside from a bar at the
left. A message that shows never moves when a box moves; the next one takes the new room. With no
docked box the room is the whole screen and every window stands where the game puts it.

[`UI.free_rect`](component.md) tells that room, so a box of your own can keep to it too.

## The framework's own rows

The framework sets these itself, so mods can patch the views by their ids:

- **Map:** `#mf_message` (`#mf_message_window`, `_name`, `_gold`, `_choices`, `_ex_choices` (more
  than four choices), `_number`, `_items`, `_gifts`), `#mf_location` (as wide as the map's name
  needs), `#mf_medal`, `#mf_skill_name`, `#mf_hero_hp`, `#mf_rolling_text` (rolled over the whole
  screen). The item and gift choice opens right next to the message; the pointer on the number
  moves the cursor to a digit, the wheel turns it and a click takes the number. The places
  Location, Medal, Skill Name and Hero HP move with Alt.
- **Battle:** `#mf_battle_party_commands`, `#mf_battle_actor_commands`, `#mf_battle_auto`,
  `#mf_battle_status`, `#mf_battle_bench`, `#mf_battle_actor_targets`, `#mf_battle_enemy_targets`,
  `#mf_battle_help`, `#mf_battle_skills`, `#mf_battle_items`, `#mf_battle_items_used` (inside the
  skill list's corner), `#mf_battle_log`, `#mf_battle_message` (with the boxes of the map's
  message), `#mf_battle_question`, `#mf_battle_states` and `#mf_battle_log_list` (titled by their
  party command; on the untranslated game `#mf_battle_states_enemies` under Status),
  `#mf_battle_vitals_1` to `_4` (the pointer passes through them), `#mf_battle_actions` and
  `#mf_battle_popups` at the top left in the places Actions Remaining and Battle Popups.
- **Poker and Slot:** `#mf_poker_hands`, `#mf_poker_bet`, `#mf_poker_result`, `#mf_poker_rules`,
  `#mf_slot_prizes`, and in one band at the screen's foot `#mf_poker_help`, `#mf_poker_balance`,
  `#mf_slot_help`, `#mf_slot_coins`; the gambling skills' `#mf_battle_poker_help`,
  `#mf_battle_poker_hands` and `#mf_battle_slot_prizes` on the art. The wheel over the bet steps it,
  a click bets and a right click leaves; a click or a right click on the result goes on; a right
  click closes the rules; the wheel over the slot's coins adds or takes a line. Pointing at a card
  picks it, a click turns it and a right click draws, see
  [Art cells](map_characters.md#pictures-the-game-moves-a-cursor-over); a click on the slot stops
  its reels, in battle too.
- **Novel:** `#mf_novel_message` with the boxes of the map's message, and `#mf_novel_backlog`, a
  frame of the game's screen's size in the middle with the pages as the framework drew them, see
  [Contents](contents.md#the-pages-of-the-novels-backlog); the wheel scrolls it and a right click
  closes it.

<!-- nav -->
---

← [Replace window](replace_window.md) · [All components](README.md) · [Replace scene](replace_scene.md) →
<!-- /nav -->
